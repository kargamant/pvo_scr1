#!/usr/bin/env python3
"""codecov_report.py - summarise Verilator 5.055 coverage data for M6.

Input : merged.dat written by `verilator_coverage --write` (format
        `C '<fields>' <count>`, fields separated by \\x01 with key\\x02value:
        f=file l=line n=column t=type page=o=comment h=hierarchy).
Outputs under <workdir>:
  file_coverage.csv       per-file line/branch/expr/toggle points hit/total/%
  coverage_summary.md     totals + table for BPU/IFU/EXU files
  uncovered.txt           uncovered/partial lines, branches, expr for BPU/IFU/EXU
  uncovered_toggle.txt    untoggled signal groups for BPU/IFU/EXU
Usage: codecov_report.py <merged.dat> <workdir> <scr1_root>
"""
import collections
import csv
import os
import re
import sys

merged, work, scr1 = sys.argv[1], sys.argv[2], os.path.abspath(sys.argv[3])

# predictor blocks + IFU/EXU integration paths (plan §5.3 targets)
BPU_FILES = [
    "src/core/pipeline/scr1_pipe_bpred.sv",
    "src/core/pipeline/scr1_pipe_bht.sv",
    "src/core/pipeline/scr1_pipe_btb.sv",
    "src/core/pipeline/scr1_pipe_ibtb.sv",
    "src/core/pipeline/scr1_pipe_ras.sv",
]
IFU_FILES = ["src/core/pipeline/scr1_pipe_ifu.sv"]
EXU_FILES = ["src/core/pipeline/scr1_pipe_exu.sv"]
SELECTED = BPU_FILES + IFU_FILES + EXU_FILES

TYPES = ["line", "branch", "expr", "toggle"]


def norm(path):
    p = os.path.abspath(path)
    if p.startswith(scr1 + os.sep):
        return os.path.relpath(p, scr1)
    return p


# stats[relfile][type] = [hit, total]
stats = collections.defaultdict(lambda: collections.defaultdict(lambda: [0, 0]))
# detail per selected file
line_pts = collections.defaultdict(list)      # relfile -> [(line, col, covered, extra)]
branch_pts = collections.defaultdict(list)    # relfile -> [(line, desc, covered)]
expr_pts = collections.defaultdict(list)      # relfile -> [(line, desc, covered)]
# toggle: relfile -> (base_signal) -> [hit, total]
tog = collections.defaultdict(lambda: collections.defaultdict(lambda: [0, 0]))

for raw in open(merged, errors="replace"):
    if not raw.startswith("C '"):
        continue
    end = raw.rfind("'")
    if end < 0:
        continue
    try:
        cnt = int(raw[end + 1:].strip())
    except ValueError:
        continue
    f = {}
    for part in raw[3:end].split("\x01"):
        if "\x02" in part:
            k, v = part.split("\x02", 1)
            f[k] = v
    if "f" not in f or "t" not in f:
        continue
    rel = norm(f["f"])
    t = f["t"]
    if t == "fsm_state" or t == "fsm_arc":
        pass
    if t not in TYPES:
        TYPES.append(t) if t not in TYPES else None
    stats[rel][t][1] += 1
    if cnt > 0:
        stats[rel][t][0] += 1
    if rel not in SELECTED:
        continue
    ln = int(f.get("l", "0"))
    col = int(f.get("n", "0"))
    desc = f.get("o", "")
    if t == "line":
        extra = f.get("S", "")
        line_pts[rel].append((ln, col, cnt > 0, extra))
    elif t == "branch":
        branch_pts[rel].append((ln, desc, cnt > 0))
    elif t == "expr":
        expr_pts[rel].append((ln, desc, cnt > 0))
    elif t == "toggle":
        sig = desc.split(":", 1)[0]
        sig = re.sub(r"\[[0-9:]+\]", "[]", sig)
        tog[rel][sig][1] += 1
        if cnt > 0:
            tog[rel][sig][0] += 1

pct = lambda h, t: (100.0 * h / t) if t else float("nan")


def fmt_pct(h, t):
    return f"{100.0 * h / t:.2f}" if t else "n/a"


# ------------------------------------------------------------ file_coverage.csv
all_files = sorted(stats)
with open(os.path.join(work, "file_coverage.csv"), "w", newline="") as fh:
    w = csv.writer(fh)
    w.writerow(["file", "category", "line_hit", "line_total", "line_pct",
                "branch_hit", "branch_total", "branch_pct",
                "expr_hit", "expr_total", "expr_pct",
                "toggle_hit", "toggle_total", "toggle_pct"])
    for rel in all_files:
        d = stats[rel]
        cat = "rtl" if rel.startswith("src/") else ("tb" if rel.startswith(("sim/", "tb/")) else "other")
        row = [rel, cat]
        for t in TYPES:
            h, n = d.get(t, [0, 0])
            row += [h, n, fmt_pct(h, n)]
        w.writerow(row)


def agg(rel_list):
    tot = {t: [0, 0] for t in TYPES}
    for rel in rel_list:
        for t in TYPES:
            h, n = stats.get(rel, {}).get(t, [0, 0])
            tot[t][0] += h
            tot[t][1] += n
    return tot


rtl_files = [r for r in all_files if r.startswith("src/")]
groups = [
    ("All instrumented points (RTL+TB)", all_files),
    ("RTL only (scr1/src/**)", rtl_files),
    ("BPU predictor blocks (bpred+bht+btb+ibtb+ras)", BPU_FILES),
    ("IFU (scr1_pipe_ifu.sv)", IFU_FILES),
    ("EXU (scr1_pipe_exu.sv)", EXU_FILES),
    ("BPU+IFU+EXU (plan §5.3 scope)", SELECTED),
]

md = ["## Auto-generated coverage summary\n",
      "| Scope | Line | Branch | Expr | Toggle |",
      "|---|---|---|---|---|"]
for name, fl in groups:
    t = agg(fl)
    cells = [f"{fmt_pct(t[x][0], t[x][1])}% ({t[x][0]}/{t[x][1]})" for x in TYPES]
    md.append(f"| {name} | " + " | ".join(cells) + " |")

md += ["", "## Per-file (BPU predictor, IFU, EXU)\n",
       "| File | Line % (hit/total) | Branch % (hit/total) | Expr % (hit/total) | Toggle % (hit/total) |",
       "|---|---|---|---|---|"]
for rel in SELECTED:
    d = stats.get(rel, {})
    cells = []
    for t in TYPES:
        h, n = d.get(t, [0, 0])
        cells.append(f"{fmt_pct(h, n)}% ({h}/{n})")
    md.append(f"| {os.path.basename(rel)} | " + " | ".join(cells) + " |")
open(os.path.join(work, "coverage_summary.md"), "w").write("\n".join(md) + "\n")

# ------------------------------------------------------------ uncovered detail
unc = []
unc.append("Uncovered / partially covered points in BPU/IFU/EXU files")
unc.append("(line points = Verilator statement/block points; a line can have >1 point)")
unc.append("=" * 78)
for rel in SELECTED:
    lines = line_pts.get(rel, [])
    brs = branch_pts.get(rel, [])
    exs = expr_pts.get(rel, [])
    byline = collections.defaultdict(lambda: [0, 0])
    for ln, col, cov, extra in lines:
        byline[ln][1] += 1
        if cov:
            byline[ln][0] += 1
    bad_lines = sorted((ln, v) for ln, v in byline.items() if v[0] != v[1])
    ub = sorted([(ln, d) for ln, d, c in brs if not c])
    ue = sorted([(ln, d) for ln, d, c in exs if not c])
    unc.append("")
    unc.append(f"== {rel} ==")
    unc.append(f"line points: {sum(1 for _,_,c,_ in lines if c)}/{len(lines)}; "
               f"lines with uncovered points: {len(bad_lines)}/{len(byline)}")
    for ln, (h, n) in bad_lines:
        pts = [f"{col}" for l2, col, c, _ in lines if l2 == ln and not c]
        unc.append(f"  line {ln}: {h}/{n} points covered (uncovered cols: {', '.join(pts)})")
    unc.append(f"branch points uncovered: {len(ub)}/{len(brs)}")
    for ln, d in ub:
        unc.append(f"  branch line {ln}: {d}")
    unc.append(f"expr points uncovered: {len(ue)}/{len(exs)}")
    for ln, d in ue:
        unc.append(f"  expr line {ln}: {d}")
open(os.path.join(work, "uncovered.txt"), "w").write("\n".join(unc) + "\n")

# toggle detail: group by signal, list untoggled groups
tog_out = ["Untoggled toggle points in BPU/IFU/EXU files (grouped by signal)",
           "columns: file signal hit/total_points (each point = one direction 0->1 or 1->0)"]
for rel in SELECTED:
    d = tog.get(rel, {})
    if not d:
        continue
    all_c = sum(v[1] for v in d.values())
    all_h = sum(v[0] for v in d.values())
    tog_out.append("")
    tog_out.append(f"== {rel}: {all_h}/{all_c} toggle points ==")
    for sig, (h, n) in sorted(d.items(), key=lambda kv: (-(kv[1][1] - kv[1][0]), kv[0])):
        if h == n:
            continue
        tog_out.append(f"  {sig}: {h}/{n} ({n - h} untoggled)")
open(os.path.join(work, "uncovered_toggle.txt"), "w").write("\n".join(tog_out) + "\n")

print("=== summary ===")
print("\n".join(md[:12]))
print(f"\nfile_coverage.csv: {len(all_files)} files")
print(f"uncovered.txt: {sum(1 for l in open(os.path.join(work, 'uncovered.txt')))} lines")
print(f"uncovered_toggle.txt: {sum(1 for l in open(os.path.join(work, 'uncovered_toggle.txt')))} lines")
