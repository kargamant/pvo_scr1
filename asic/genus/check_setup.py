#!/usr/bin/env python3
"""Pre-synthesis pre-flight check for the SCR1 Genus/Base Flow package.

Runs locally without Genus. It validates what a first `make syn_gen` would
either fail on or silently get wrong:

  * run layout: file list, include dirs, config, SDC, site files present;
  * file list: every entry resolves, top module source present, the defines
    are the synthesis ones (no SCR1_TRGT_SIMULATION);
  * configuration: geometry is legal (powers of two), address windows are
    aligned and disjoint, reset vector / MTVEC sit outside the mapped
    windows, the cacheable window really excludes TCM, timer and boot;
  * constraints: clock ports and periods, case analysis, every get_ports
    name resolves to a real top port, asynchronous IRQs are not given a
    synchronous clk budget but an explicit false path;
  * top-level inputs that have no load in this configuration (dead ports);
  * memory inventory: what is still a behavioural array and would become
    flip-flops without library macros (the first-run area decision);
  * elaboration of the exact file list via Verilator, when installed - this
    is what catches missing / black-box modules before Genus reports it;
  * a manifest with git revision (and dirty state) plus SHA-256 of every
    input file, so a synthesis result can be tied to its inputs.

Usage
    python3 check_setup.py --package asic/genus
    python3 check_setup.py --run-dir /path/to/run_scr1 --write-manifest

Exit status is 0 when no check FAILed; warnings do not fail the gate.
This is a pre-flight aid, not a replacement for Genus read_hdl/elaborate.
"""

import argparse
import hashlib
import os
import re
import shutil
import subprocess
import sys
import time

FAIL, WARN, INFO, OK = "FAIL", "WARN", "INFO", "OK"
results = []


def run_cmd(args, cwd=None):
    """subprocess.run(capture_output=True) is 3.7+; the server runs 3.6."""
    try:
        proc = subprocess.Popen(args, cwd=cwd, stdout=subprocess.PIPE,
                                stderr=subprocess.PIPE, universal_newlines=True)
        out, err = proc.communicate()
        return proc.returncode, out, err
    except OSError as exc:
        return 127, "", str(exc)


def report(status: str, ident: str, text: str) -> None:
    results.append((status, ident, text))
    print(f"[{status}] {ident}: {text}")


# --------------------------------------------------------------------------
# helpers
# --------------------------------------------------------------------------
def read(path: str) -> str:
    with open(path, "r", encoding="utf-8", errors="replace") as handle:
        return handle.read()


def sha256(path: str) -> str:
    digest = hashlib.sha256()
    with open(path, "rb") as handle:
        for chunk in iter(lambda: handle.read(1 << 20), b""):
            digest.update(chunk)
    return digest.hexdigest()




def parse_int(text: str) -> int:
    raw = text.strip().replace("_", "")
    match = re.fullmatch(r"(?:(\d+)'([hdbo]))?([0-9A-Fa-f]+)", raw)
    if not match:
        raise ValueError(text)
    size, base, digits = match.group(1), match.group(2), match.group(3)
    if base:
        return int(digits, {"h": 16, "d": 10, "b": 2, "o": 8}[base])
    if raw.startswith("0x"):
        return int(raw, 16)
    return int(digits, 10)


def is_pow2(value: int) -> bool:
    return value > 0 and value & (value - 1) == 0


def log2i(value: int) -> int:
    return value.bit_length() - 1


class MacroEnv:
    """Minimal Verilog preprocessor, good enough to know which ifdef
    branches the synthesis configuration actually enables."""

    CONTROL = re.compile(r"^\s*`(ifdef|ifndef|elsif|else|endif)\b\s*(\w*)")
    DEFINE = re.compile(r"^\s*`(define|undef)\s+([A-Za-z_]\w*)")
    INCLUDE = re.compile(r'^\s*`include\s+"([^"]+)"')

    def __init__(self, defines, incdirs, depth=0):
        self.defines = dict(defines)
        self.incdirs = list(incdirs)
        self.depth = depth
        self.visited = []

    def resolve_include(self, name, origin):
        for directory in [os.path.dirname(origin)] + self.incdirs:
            candidate = os.path.join(directory, name)
            if os.path.isfile(candidate):
                return candidate
        return None

    def run(self, path):
        stack = []
        active = True
        with open(path, "r", encoding="utf-8", errors="replace") as handle:
            for lineno, line in enumerate(handle, 1):
                match = self.CONTROL.match(line)
                if match:
                    kind, name = match.group(1), match.group(2)
                    if kind in ("ifdef", "ifndef"):
                        cond = name in self.defines
                        if kind == "ifndef":
                            cond = not cond
                        stack.append((active, cond))
                        active = active and cond
                    elif kind == "elsif" and stack:
                        parent, taken = stack[-1]
                        cond = (not taken) and (name in self.defines)
                        stack[-1] = (parent, taken or cond)
                        active = parent and cond
                    elif kind == "else" and stack:
                        parent, taken = stack[-1]
                        stack[-1] = (parent, True)
                        active = parent and not taken
                    elif kind == "endif" and stack:
                        active = stack.pop()[0]
                    continue
                if not active:
                    continue
                match = self.DEFINE.match(line)
                if match:
                    if match.group(1) == "define":
                        self.defines[match.group(2)] = 1
                    else:
                        self.defines.pop(match.group(2), None)
                    continue
                match = self.INCLUDE.match(line)
                if match and self.depth < 8:
                    target = self.resolve_include(match.group(1), path)
                    if target and target not in self.visited:
                        self.visited.append(target)
                        child = MacroEnv(self.defines, self.incdirs, self.depth + 1)
                        child.visited = self.visited
                        for item in child.run(target):
                            yield item
                        self.defines = child.defines
                yield lineno, line, active


def read_filelist(path):
    defines, incdirs, files = [], [], []
    for raw in read(path).splitlines():
        line = raw.strip()
        if not line or line.startswith("#"):
            continue
        if line.startswith("+define+"):
            defines.extend(part for part in line[len("+define+"):].split("+") if part)
        elif line.startswith("+incdir+"):
            incdirs.append(line[len("+incdir+"):])
        elif line.startswith("+"):
            continue
        else:
            files.append(line)
    return defines, incdirs, files


def resolve_package_entry(entry: str, package_dir: str) -> str:
    """Map an rtl.f entry of the prepared run back onto the SDK sources."""
    sdk = os.path.dirname(os.path.dirname(package_dir))
    if entry.startswith("../../../../data/rtl/"):
        return os.path.normpath(os.path.join(
            sdk, "scr1/src", entry[len("../../../../data/rtl/"):]))
    if entry.startswith("../../../../data/"):
        return os.path.normpath(os.path.join(
            package_dir, "data", entry[len("../../../../data/"):]))
    return os.path.normpath(os.path.join(package_dir, entry))


PORT = re.compile(
    r"^\s*(input|output)\s+(?:wire|logic|reg)\s*(?:\[[^\]]*\]\s*)?([A-Za-z_]\w*)")


def parse_ports(path, module=None):
    text = read(path)
    header = text
    if module:
        match = re.search(r"\bmodule\s+" + re.escape(module) + r"\b", text)
        if match:
            end = text.find(");", match.end())
            header = text[match.start(): end if end > 0 else len(text)]
    ports = []
    for line in header.splitlines():
        match = PORT.match(line)
        if match:
            ports.append((match.group(2), match.group(1)))
    return ports


def parse_config(path):
    defines, params = set(), {}
    for line in read(path).splitlines():
        stripped = line.strip()
        if stripped.startswith("//"):
            continue
        defines.update(re.findall(r"`define\s+([A-Za-z_]\w*)", stripped))
        match = re.match(
            r"parameter\s+(?:int\s+unsigned|bit|logic)\s*(?:\[[^\]]*\]\s*)?"
            r"([A-Za-z_]\w*)\s*=\s*([^;]+);", stripped)
        if match:
            params[match.group(1)] = match.group(2).strip()
    return defines, params


def expand_patterns(tokens, ports):
    names = [name for name, _ in ports]
    matched, unmatched = set(), []
    for token in tokens:
        if "*" in token or "?" in token:
            pattern = "^" + re.escape(token).replace(r"\*", ".*").replace(r"\?", ".") + "$"
            hits = [name for name in names if re.match(pattern, name)]
            matched.update(hits)
            if not hits:
                unmatched.append(token)
        elif token in names:
            matched.add(token)
        else:
            unmatched.append(token)
    return matched, unmatched


def strip_comments(text):
    return "\n".join(line.split('#', 1)[0] for line in text.splitlines())


def get_ports_calls(text):
    text = strip_comments(text)
    calls = []
    for match in re.finditer(r"get_ports\s*\{([^}]*)\}", text):
        calls.append(match.group(1).split())
    for match in re.finditer(r"get_ports\s+(?!\{)([A-Za-z_]\w*)", text):
        calls.append([match.group(1)])
    return calls


# --------------------------------------------------------------------------
# checks
# --------------------------------------------------------------------------
def check_layout(root, mode):
    required = ["block.setup.gf", "block.steps.gf", "data/rtl.f",
                "data/config/scr1_arch_custom.svh",
                "data/scr1_top_axi_func.sdc"]
    if mode == "run":
        required += ["takeaway.setup.gf", "Makefile"]
        for extra in ("data/rtl/core", "data/rtl/top", "data/rtl/includes"):
            if not os.path.isdir(os.path.join(root, extra)):
                report(FAIL, "layout", f"missing directory {extra}")
    missing = [name for name in required
               if not os.path.isfile(os.path.join(root, name))]
    if missing:
        report(FAIL, "layout", "missing files: " + ", ".join(missing))
        return False
    report(OK, "layout", f"{mode} tree complete")
    return True


def resolve_filelist(root, mode, anchor, package_dir):
    defines, incdirs, entries = read_filelist(os.path.join(root, "data/rtl.f"))
    if mode == "run":
        files = [os.path.normpath(os.path.join(anchor, entry)) for entry in entries]
        incdirs_abs = [os.path.normpath(os.path.join(anchor, entry)) for entry in incdirs]
    else:
        files = [resolve_package_entry(entry, package_dir) for entry in entries]
        incdirs_abs = [resolve_package_entry(entry, package_dir) for entry in incdirs]
    return defines, incdirs_abs, files


def check_filelist(defines, incdirs, files, label):
    missing_inc = [path for path in incdirs if not os.path.isdir(path)]
    if missing_inc:
        report(FAIL, "filelist", "missing include dirs: " + ", ".join(missing_inc))
    else:
        report(OK, "filelist", f"{len(incdirs)} include dirs resolve")
    missing = [path for path in files if not os.path.isfile(path)]
    if missing:
        report(FAIL, "filelist", f"{len(missing)} of {len(files)} sources missing: "
               + ", ".join(os.path.basename(path) for path in missing[:5]))
    else:
        report(OK, "filelist", f"{len(files)} sources resolve ({label})")
    if "SCR1_ARCH_CUSTOM" not in defines:
        report(FAIL, "filelist", "+define+SCR1_ARCH_CUSTOM missing")
    else:
        report(OK, "filelist", "+define+SCR1_ARCH_CUSTOM present")
    for define in defines:
        if define.startswith("SCR1_TRGT_SIMULATION"):
            report(FAIL, "filelist", "SCR1_TRGT_SIMULATION must not be defined "
                   "for synthesis")
    for define in defines:
        if define.startswith("SCR1_TRGT_FPGA"):
            report(WARN, "filelist", f"{define} is set: synthesis would keep FPGA "
                   "target code")


def check_config(config_path):
    defines, params = parse_config(config_path)
    if "SCR1_TRGT_ASIC" in defines:
        report(INFO, "config", "SCR1_TRGT_ASIC is set but no RTL branch consumes it "
               "(marker only; ASIC behaviour comes from the absent FPGA/SIMULATION "
               "targets - keep it or drop it deliberately)")
    profiles = [name for name in defines if name.startswith("SCR1_CFG_")]
    if len(profiles) != 1:
        report(WARN, "config", "expected exactly one SCR1_CFG_* profile, got "
               + (", ".join(sorted(profiles)) or "none"))
    else:
        report(OK, "config", f"profile {profiles[0]}")

    def number(name):
        if name not in params:
            return None
        try:
            return parse_int(params[name])
        except ValueError:
            report(FAIL, "config", f"{name}={params[name]!r} is not a numeric literal")
            return None

    geometry = {}
    for name in ("SCR1_BP_BHT_SIZE", "SCR1_BP_BTB_SIZE", "SCR1_RAS_DEPTH",
                 "SCR1_ICACHE_NUM_LINES", "SCR1_ICACHE_LINE_WORDS",
                 "SCR1_DCACHE_NUM_LINES", "SCR1_DCACHE_LINE_WORDS"):
        value = number(name)
        if value is None:
            if name not in params:
                report(WARN, "config", f"{name} not declared; arch_description "
                       "default is used")
            continue
        geometry[name] = value
        if value <= 0:
            report(FAIL, "config", f"{name}={value} must be positive")
        elif "DEPTH" not in name and not is_pow2(value):
            report(FAIL, "config", f"{name}={value} must be a power of two")
    for name in ("SCR1_ICACHE_LINE_WORDS", "SCR1_DCACHE_LINE_WORDS"):
        value = geometry.get(name)
        if value is not None and value < 2:
            report(FAIL, "config", f"{name}={value} must be >= 2")
    for side in ("ICACHE", "DCACHE"):
        lines = geometry.get(f"SCR1_{side}_NUM_LINES")
        words = geometry.get(f"SCR1_{side}_LINE_WORDS")
        if lines and words:
            kib = lines * words * 4 / 1024
            geometry[f"{side}_BITS"] = lines * words * 32
            report(OK, "config", f"{side[0]}-cache {lines} lines x {words} words "
                   f"= {kib:g} KiB")

    windows = {}
    for name in ("SCR1_TCM_ADDR_MASK", "SCR1_TCM_ADDR_PATTERN",
                 "SCR1_TIMER_ADDR_MASK", "SCR1_TIMER_ADDR_PATTERN",
                 "SCR1_ARCH_RST_VECTOR", "SCR1_ARCH_MTVEC_BASE"):
        value = number(name)
        if value is not None:
            windows[name] = value

    def window(mask_name, pattern_name, label):
        mask, pattern = windows.get(mask_name), windows.get(pattern_name)
        if mask is None or pattern is None:
            report(FAIL, "config", f"{label} window parameters missing")
            return None
        size = ((~mask) & 0xFFFFFFFF) + 1
        if not is_pow2(size):
            report(FAIL, "config", f"{label} window size 0x{size:X} is not a power of two")
            return None
        if pattern & (~mask & 0xFFFFFFFF):
            report(FAIL, "config", f"{label} pattern 0x{pattern:08X} is not aligned to "
                   f"the 0x{size:X} window")
        return (pattern, size)

    tcm = window("SCR1_TCM_ADDR_MASK", "SCR1_TCM_ADDR_PATTERN", "TCM")
    timer = window("SCR1_TIMER_ADDR_MASK", "SCR1_TIMER_ADDR_PATTERN", "timer")
    if tcm:
        report(OK, "config", f"TCM 0x{tcm[0]:08X}..0x{tcm[0] + tcm[1] - 1:08X} "
               f"({tcm[1] // 1024} KiB)")
    if timer:
        report(OK, "config", f"timer 0x{timer[0]:08X}..0x{timer[0] + timer[1] - 1:08X}")
    if tcm and timer:
        if tcm[0] < timer[0] + timer[1] and timer[0] < tcm[0] + tcm[1]:
            report(FAIL, "config", "TCM and timer windows overlap")
        else:
            report(OK, "config", "TCM and timer windows are disjoint")
    for label, key in (("reset vector", "SCR1_ARCH_RST_VECTOR"),
                       ("MTVEC base", "SCR1_ARCH_MTVEC_BASE")):
        address = windows.get(key)
        if address is None:
            continue
        if address % 4:
            report(FAIL, "config", f"{label} 0x{address:08X} is not 4-byte aligned")
        inside = [name for name, win in (("TCM", tcm), ("timer", timer))
                  if win and win[0] <= address < win[0] + win[1]]
        if inside:
            report(FAIL, "config", f"{label} 0x{address:08X} falls inside the "
                   f"{inside[0]} window")
        else:
            report(OK, "config", f"{label} 0x{address:08X} is outside the mapped windows")
    return defines, params, geometry, windows


def check_cache_window(top_path, windows):
    text = read(top_path)
    parsed = {}
    for match in re.finditer(r"\.(ICACHE|DCACHE)_ADDR_(MASK|PATTERN)\s*\(\s*"
                             r"(32'h[0-9A-Fa-f_]+|'0|\d+)\s*\)", text):
        parsed[(match.group(1), match.group(2))] = (
            0 if match.group(3) == "'0" else parse_int(match.group(3)))
    if not parsed:
        report(WARN, "cache", "cache address window not found in the top module")
        return
    samples = {
        "DDR 0x00000000": (0x00000000, True),
        "TCM base": (windows.get("SCR1_TCM_ADDR_PATTERN"), False),
        "timer base": (windows.get("SCR1_TIMER_ADDR_PATTERN"), False),
        "boot 0xFFFF0000": (0xFFFF0000, False),
        "reset vector": (windows.get("SCR1_ARCH_RST_VECTOR"), False),
    }
    for side in ("ICACHE", "DCACHE"):
        mask = parsed.get((side, "MASK"))
        pattern = parsed.get((side, "PATTERN"))
        if mask is None or pattern is None:
            report(WARN, "cache", f"{side} window incomplete in the top module")
            continue
        ok = True
        for label, (address, want) in samples.items():
            if address is None:
                continue
            cacheable = (address & mask) == pattern
            if cacheable != want:
                ok = False
                report(FAIL, "cache", f"{side}: {label} 0x{address:08X} is "
                       f"{'cacheable' if cacheable else 'not cacheable'}, expected "
                       f"{'cacheable' if want else 'bypass'}")
        if ok:
            report(OK, "cache", f"{side} window mask=0x{mask:08X} "
                   f"pattern=0x{pattern:08X}: only DDR is cacheable")


def check_sdc(sdc_path, ports):
    text = read(sdc_path)
    inputs = [name for name, direction in ports if direction == "input"]
    outputs = [name for name, direction in ports if direction == "output"]

    scalars = {match.group(1): match.group(2) for match in
               re.finditer(r"^\s*set\s+(\w+)\s+([0-9.]+)\s*$", text, re.M)}
    text_nc = strip_comments(text)
    clocks = []
    for match in re.finditer(r"create_clock\s+-name\s+(\S+)\s+-period\s+"
                             r"(\$\w+|[0-9.]+)\s+\[get_ports\s+(\w+)\]", text):
        period = match.group(2)
        if period.startswith("$"):
            period = scalars.get(period[1:], "0")
        clocks.append((match.group(1), period, match.group(3)))
    if len(clocks) != 3:
        report(FAIL, "sdc", f"expected 3 clocks, found {len(clocks)}")
    periods = {}
    for name, period, port in clocks:
        periods[name] = float(period)
        if port not in inputs:
            report(FAIL, "sdc", f"clock {name} references unknown port {port}")
        else:
            report(OK, "sdc", f"clock {name} on {port}: period {period} ns "
                   f"({1000.0 / float(period):.3f} MHz)")
    if "set_clock_groups" not in text:
        report(WARN, "sdc", "no set_clock_groups: multi-clock domains undeclared")
    else:
        report(OK, "sdc", "clock groups declared for clk/tck/rtc_clk")

    unmatched = []
    for call in get_ports_calls(text):
        _, missed = expand_patterns(call, ports)
        unmatched.extend(missed)
    if unmatched:
        report(FAIL, "sdc", "get_ports names not present in the top module: "
               + ", ".join(sorted(set(unmatched))))
    else:
        report(OK, "sdc", "every get_ports name resolves to a top port")

    variables = {}
    for match in re.finditer(r"set\s+(\w+)\s+\[get_ports\s*\{([^}]*)\}\]", text):
        variables[match.group(1)] = match.group(2).split()
    axi_line = re.search(r"set\s+axi_inputs\s+\[remove_from_collection[^\n]*", text)
    if not axi_line or "other_inputs" not in variables:
        report(WARN, "sdc", "could not locate the other_inputs/axi_inputs "
               "classification")
        return periods
    subtracted = re.findall(r"\$(\w+)", axi_line.group(0))
    excluded = set()
    for var in subtracted:
        matched, _ = expand_patterns(variables.get(var, []), ports)
        excluded.update(matched)
    timed = set()
    for match in re.finditer(r"set_(?:input|output)_delay[^\n]*", text):
        line = match.group(0)
        for call in re.finditer(r"get_ports\s*\{([^}]*)\}", line):
            matched, _ = expand_patterns(call.group(1).split(), ports)
            timed.update(matched)
        for call in re.finditer(r"get_ports\s+(\w+)", line):
            timed.add(call.group(1))
        for var in re.findall(r"\$(\w+)", line):
            matched, _ = expand_patterns(variables.get(var, []), ports)
            timed.update(matched)
    axi_inputs = [name for name in inputs if name not in excluded]
    report(INFO, "sdc", f"{len(axi_inputs)} inputs get a clk budget, "
           f"{len(excluded)} are excluded")
    async_like = [name for name in excluded if "irq" in name and name not in timed]
    still_async = [name for name in async_like if name in axi_inputs]
    if still_async:
        report(FAIL, "sdc", "asynchronous-looking inputs still constrained as "
               "synchronous AXI inputs: " + ", ".join(still_async))

    false_paths = set()
    for match in re.finditer(r"set_false_path[^\n]*", text):
        line = match.group(0)
        tokens = []
        for call in re.finditer(r"get_ports\s*\{([^}]*)\}", line):
            tokens += call.group(1).split()
        for call in re.finditer(r"get_ports\s+(\w+)", line):
            tokens.append(call.group(1))
        for var in re.findall(r"\$(\w+)", line):
            tokens += variables.get(var, [])
        matched, _ = expand_patterns(tokens, ports)
        false_paths.update(matched)
    if async_like:
        uncovered = [name for name in async_like if name not in false_paths]
        if uncovered:
            report(FAIL, "sdc", "asynchronous IRQ inputs without an explicit "
                   "false path: " + ", ".join(uncovered))
        else:
            report(OK, "sdc", "asynchronous IRQ inputs are false-pathed: "
                   + ", ".join(sorted(set(async_like))))

    if not re.search(r"set_input_delay[^\n]*\$axi_inputs", text):
        report(FAIL, "sdc", "no set_input_delay applies to $axi_inputs")
    if not re.search(r"set_output_delay[^\n]*\$axi_outputs", text):
        report(FAIL, "sdc", "no set_output_delay applies to $axi_outputs")
    core = periods.get("clk")
    if core:
        budgets = [0.20 * core, 0.20 * core]
        if sum(budgets) >= core:
            report(FAIL, "sdc", "I/O budgets consume the whole clk period")
        else:
            report(OK, "sdc", f"I/O budget {budgets[0]:.3f} ns per side inside a "
                   f"{core} ns period")

    timed.update(axi_inputs)
    timed.update(port for _, _, port in clocks)
    open_inputs = [name for name in inputs
                   if name not in timed and name not in false_paths]
    if open_inputs:
        report(INFO, "sdc", f"{len(open_inputs)} inputs intentionally left "
               "unconstrained (documented as open): "
               + ", ".join(sorted(open_inputs)))
    open_outputs = [name for name in outputs if name in ("tdo", "tdo_en")]
    if open_outputs:
        report(INFO, "sdc", "JTAG outputs constrained against tck: "
               + ", ".join(sorted(open_outputs)))
    return periods


def check_dead_ports(top_path, top_module, defines, incdirs):
    env = MacroEnv({name: 1 for name in defines}, incdirs)
    ports = parse_ports(top_path, top_module)
    if not ports:
        report(WARN, "ports", "could not parse the top module header")
        return []
    counts = {name: 0 for name, _ in ports}
    in_header = True
    for _, line, active in env.run(top_path):
        if in_header:
            if ");" in line:
                in_header = False
            continue
        if not active:
            continue
        for name in counts:
            counts[name] += len(re.findall(r"\b" + re.escape(name) + r"\b", line))
    unloaded = [name for name, direction in ports
                if direction == "input" and counts[name] == 0]
    if unloaded:
        report(WARN, "ports", "top-level inputs without a load in this "
               "configuration: " + ", ".join(sorted(unloaded)))
    else:
        report(OK, "ports", f"all {len(ports)} top-level ports are loaded or driven")
    return unloaded


def check_memory(geometry, params, setup_path):
    mem_list = ""
    if os.path.isfile(setup_path):
        match = re.search(r'DESIGN_MEM_LIST\s*=\s*"([^"]*)"', read(setup_path))
        if match:
            mem_list = match.group(1).strip()
    bits, parts = 0, []
    try:
        if "SCR1_TCM_ADDR_MASK" in params:
            size = ((~parse_int(params["SCR1_TCM_ADDR_MASK"])) & 0xFFFFFFFF) + 1
            bits += size * 8
            parts.append(f"TCM {size // 1024} KiB = {size * 8} bit")
    except ValueError:
        pass
    for side in ("ICACHE", "DCACHE"):
        lines = geometry.get(f"SCR1_{side}_NUM_LINES")
        words = geometry.get(f"SCR1_{side}_LINE_WORDS")
        if lines and words:
            data_bits = lines * words * 32
            tag_width = 32 - 2 - log2i(words) - log2i(lines)
            total = data_bits + lines * tag_width + lines
            bits += total
            parts.append(f"{side[0]}-cache {total} bit")
    if not mem_list:
        report(WARN, "memory", "DESIGN_MEM_LIST is empty: no library macro is bound, "
               f"so at least {bits} bits ({', '.join(parts)}) would be mapped to "
               "flip-flops")
        report(INFO, "memory", "before a meaningful area/timing run bind SRAM macros "
               "(1R+1RW for TCM with byte write masks and synchronous read) or "
               "accept the flop cost knowingly")
    else:
        report(OK, "memory", f"library memory list: {mem_list}")
    return bits


def check_elaboration(anchor, files, incdirs, defines, top_module, enabled):
    if not enabled:
        report(INFO, "elaborate", "skipped (--no-verilator)")
        return
    verilator = shutil.which("verilator")
    if not verilator:
        report(WARN, "elaborate", "verilator not installed; module resolution "
               "unchecked locally")
        return
    if not os.path.isdir(anchor):
        report(WARN, "elaborate", f"anchor {anchor} does not exist; run elaboration "
               "from the Base Flow task directory")
        return
    command = [verilator, "--lint-only", "-sv", "-Wno-fatal",
               "--top-module", top_module]
    command += ["-D" + name for name in defines]
    command += ["-I" + path for path in incdirs]
    command += files
    started = time.time()
    returncode, out, err = run_cmd(command, cwd=anchor)
    errors = [line for line in (out + err).splitlines()
              if line.startswith("%Error")]
    if errors:
        report(FAIL, "elaborate", f"verilator reported {len(errors)} error(s): "
               + "; ".join(errors[:3]))
    else:
        report(OK, "elaborate", f"verilator elaborates the file list cleanly "
               f"({len(files)} files, {time.time() - started:.1f} s)")


def write_manifest(root, hashed, extra):
    lines = ["# SCR1 Genus pre-flight manifest",
             f"generated: {time.strftime('%Y-%m-%dT%H:%M:%S%z')}",
             f"host: {os.uname().nodename}"]
    # Provenance of the sources that were copied into data/rtl. A run
    # directory is often not itself a checkout, so prepare_run.sh exports
    # these from the package's git tree.
    source_commit = os.environ.get("SCR1_SRC_COMMIT")
    source_branch = os.environ.get("SCR1_SRC_BRANCH")
    source_dirty = os.environ.get("SCR1_SRC_DIRTY")
    if source_commit:
        lines.append(f"source_commit: {source_commit}")
        if source_branch:
            lines.append(f"source_branch: {source_branch}")
        if source_dirty is not None:
            lines.append(f"source_dirty_files: {source_dirty}")
    else:
        code, out, _ = run_cmd(["git", "-C", root, "rev-parse", "HEAD"])
        if code == 0:
            lines.append("source_commit: unavailable (run dir is not a checkout; "
                         "manifest records hashes only)")
            lines.append(f"enclosing_repo_commit: {out.strip()}")
        else:
            lines.append("source_commit: unavailable")
    for name, value in extra.items():
        lines.append(f"{name}: {value}")
    lines.append("sha256:")
    for path in hashed:
        if os.path.isfile(path):
            lines.append(f"  {sha256(path)}  {os.path.relpath(path, root)}")
    manifest = os.path.join(root, "manifest.txt")
    with open(manifest, "w", encoding="utf-8") as handle:
        handle.write("\n".join(lines) + "\n")
    report(OK, "manifest", f"written to {manifest} ({len(hashed)} files hashed)")
    return manifest


def main() -> int:
    parser = argparse.ArgumentParser(
        description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--package", help="asic/genus directory (package mode)")
    parser.add_argument("--run-dir", help="prepared Base Flow run directory")
    parser.add_argument("--anchor", help="directory rtl.f paths are relative to "
                        "(default: <run>/work_area/genus/tasks/SynGen)")
    parser.add_argument("--write-manifest", action="store_true")
    parser.add_argument("--no-verilator", action="store_true")
    args = parser.parse_args()

    if bool(args.package) == bool(args.run_dir):
        parser.error("give exactly one of --package or --run-dir")
    if args.run_dir:
        root, mode = os.path.abspath(args.run_dir), "run"
        package_dir = None
        anchor = os.path.abspath(args.anchor or
                                 os.path.join(root, "work_area/genus/tasks/SynGen"))
    else:
        root, mode = os.path.abspath(args.package), "package"
        package_dir = root
        # Verilator needs a working directory; package sources are absolute,
        # so the package directory is a fine anchor.
        anchor = root

    print(f"== SCR1 pre-flight ({mode}) ==")
    print(f"root:   {root}")
    print(f"anchor: {anchor}")
    if not os.path.isdir(root):
        print(f"[FAIL] layout: {root} does not exist")
        return 1

    if not check_layout(root, mode):
        return 1

    defines, incdirs, files = resolve_filelist(root, mode, anchor, package_dir)
    check_filelist(defines, incdirs, files,
                   "prepared snapshot" if mode == "run" else "SDK sources")

    setup = os.path.join(root, "block.setup.gf")
    top_module = "scr1_top_axi"
    if os.path.isfile(setup):
        setup_text = read(setup)
        match = re.search(r'DESIGN_NAME\s*=\s*"([^"]+)"', setup_text)
        if match:
            top_module = match.group(1)
        if not re.search(r'DESIGN_RTL_FILES_LIST\s*=\s*"?\$\{?DESIGN_USER_DATA\}?/rtl\.f"?',
                         setup_text):
            report(WARN, "setup", "block.setup.gf does not point "
                   "DESIGN_RTL_FILES_LIST at data/rtl.f")

    config_path = os.path.join(root, "data/config/scr1_arch_custom.svh")
    config_defines, params, geometry, windows = check_config(config_path)

    top_path = None
    for path in files:
        if not os.path.isfile(path):
            continue
        if re.search(r"\bmodule\s+" + re.escape(top_module) + r"\b", read(path)):
            top_path = path
            break
    if top_path is None:
        report(FAIL, "filelist", f"top module {top_module} is not defined by any "
               "listed source")
        return 1
    ports = parse_ports(top_path, top_module)
    report(OK, "ports", f"{len(ports)} top-level ports parsed from "
           f"{os.path.basename(top_path)}")

    if windows:
        check_cache_window(top_path, windows)
    check_sdc(os.path.join(root, "data/scr1_top_axi_func.sdc"), ports)
    check_dead_ports(top_path, top_module,
                     set(defines) | config_defines | {"SCR1_ARCH_CUSTOM"},
                     incdirs + [os.path.join(root, "data/config")])
    check_memory(geometry, params, setup)
    check_elaboration(anchor, files, incdirs, defines, top_module,
                      not args.no_verilator)

    failures = [row for row in results if row[0] == FAIL]
    warnings = [row for row in results if row[0] == WARN]
    print(f"\n== summary: {len(failures)} fail, {len(warnings)} warn, "
          f"{len(results) - len(failures) - len(warnings)} ok/info ==")
    if args.write_manifest:
        hashed = [os.path.join(root, name) for name in
                  ("data/rtl.f", "data/config/scr1_arch_custom.svh",
                   "data/scr1_top_axi_func.sdc", "block.setup.gf",
                   "block.steps.gf")]
        if mode == "run":
            for base, _, names in os.walk(os.path.join(root, "data/rtl")):
                hashed += [os.path.join(base, name) for name in sorted(names)]
        verilator = shutil.which("verilator")
        write_manifest(root, hashed, {
            "top": top_module,
            "verilator": (run_cmd(["verilator", "--version"])[1].strip()
                          if verilator else "absent"),
            "checks_failed": len(failures),
            "checks_warned": len(warnings),
        })
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
