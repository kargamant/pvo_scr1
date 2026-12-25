#!/usr/bin/env bash
# run_cfg.sh - M6 configuration-matrix / parameter-verification flow (plan §9, §4.3
# BPU-CFG-01..13/15, TP-055/056/060, CG-09 support).
#
# What it does (all results are real runs; repository RTL is never modified):
#   1. For every configuration in the matrix it makes a build-local copy of scr1/src
#      under <OUT>/<CFG_ID>/src and edits ONLY
#        - includes/scr1_arch_description.svh : the seven BPU enable macros, the
#          predictor sizes (BHT/BTB/IBTB/RAS/IFU queue), and (CFG-13) `undef
#          SCR1_RVC_EXT after the configuration block;
#      the exact unified diff is saved as <OUT>/<CFG_ID>/config.patch and its sha256
#      plus the header sha256 and repo commit are written to cfg_manifest.txt.
#   2. Builds the Verilator L2 testbench (same TB/flags as sim/bpu_l2/build_l2.sh plus
#      -DSCR1_BP_PROFILE for TB-side cycle/mispredict counters) from that copy.
#   3. Runs the strict L2 lock-step gate (run_l2.sh: full-trap ISS retire-stream
#      compare, final 1 MiB memory compare, TB PASS, timeout) on:
#        - CFG-01, CFG-02, CFG-09, CFG-12 : all BPU tests in TESTS_DIR (55: 43
#                                           directed + 12 random at cycle-6 rerun);
#        - CFG-13 (no RVC)               : all RVC-free BPU tests (25), rebuilt from
#                                           source with -march=rv32im;
#        - CFG-15-XX (37 enable combos)  : directed suite (6 tests incl. bpu_safe);
#        - every other predefined config : directed suite (10 tests incl. bpu_safe).
#   4. Runs the 7 performance workloads (p01..p05/lfsr + bpu_stress) on the key
#      configs CFG-01/02/09/10/11/12 and records cycles/instret/IPC/MPKI and delta vs
#      CFG-02 (parameter-sweep sweet-spot check, §8.5/TP-060).
#   5. Writes <OUT>/cfg_results.csv, <OUT>/metrics.csv, <OUT>/summary.md and
#      per-config logs/results. Re-running the same config is reproducible (same
#      cycles; bpu_safe cycles are checked twice per config).
#
# Usage: run_cfg.sh [-o <out_dir>] [-c "<id> ..."] [-p <parallel>] [-j <make jobs>]
#                   [--no-build] [--list]
#   -o OUT     output/build dir (default: scr1/build/cfg)
#   -c IDS     space-separated config ids (default: all predefined + CFG-15-00..36)
#   -p N       configs built/run in parallel (default: 4)
#   -j N       make -j jobs per Verilator build (default: 6)
#   --no-build reuse an existing binary under <OUT>/<ID>/verilator
#   --list     print the config table and exit
# Env: VERILATOR, RISCV_GCC, RISCV_OBJCOPY, TESTS_DIR (bpu_tests), PERF_TESTS_DIR.
# Exit code: 0 only if every requested config builds and every test run passes.
set -uo pipefail

HERE=$(cd "$(dirname "$0")" && pwd)
SCR1=$(cd "$HERE/.." && pwd)

if [ -z "${VERILATOR:-}" ]; then
  if [ -x /home/toast/pvo_scr1/repo/verilator-install/bin/verilator ]; then
    VERILATOR=/home/toast/pvo_scr1/repo/verilator-install/bin/verilator
  elif command -v verilator >/dev/null 2>&1; then VERILATOR=verilator
  else echo "run_cfg: verilator not found" >&2; exit 2; fi
fi
XPACK=/home/toast/pvo_scr1/ext/xpack-riscv-none-elf-gcc-15.2.0-1/bin
if [ -z "${RISCV_GCC:-}" ]; then
  if [ -x "$XPACK/riscv-none-elf-gcc" ]; then RISCV_GCC="$XPACK/riscv-none-elf-gcc"
  elif command -v riscv-none-elf-gcc >/dev/null 2>&1; then RISCV_GCC=riscv-none-elf-gcc
  elif command -v riscv64-unknown-elf-gcc >/dev/null 2>&1; then RISCV_GCC=riscv64-unknown-elf-gcc
  else echo "run_cfg: no RISC-V gcc" >&2; exit 2; fi
fi
if [ -z "${RISCV_OBJCOPY:-}" ]; then
  case "$RISCV_GCC" in
    *xpack*|*none-elf*) RP=$(dirname "$RISCV_GCC"); [ -x "$RP/riscv-none-elf-objcopy" ] && RISCV_OBJCOPY="$RP/riscv-none-elf-objcopy" || RISCV_OBJCOPY=riscv-none-elf-objcopy ;;
    *) RISCV_OBJCOPY=riscv64-unknown-elf-objcopy ;;
  esac
fi

OUT=$SCR1/build/cfg
ONLY=""
PAR=${CFG_PAR:-4}
JOBS=${CFG_JOBS:-6}
NOBUILD=0
LIST=0
ONE=""
while [ $# -gt 0 ]; do
  case "$1" in
    -o) OUT=$2; shift 2 ;;
    -c) ONLY=$2; shift 2 ;;
    -p) PAR=$2; shift 2 ;;
    -j) JOBS=$2; shift 2 ;;
    --no-build) NOBUILD=1; shift ;;
    --list) LIST=1; shift ;;
    --one) ONE=$2; shift 2 ;;
    *) echo "run_cfg: unknown arg $1" >&2; exit 2 ;;
  esac
done
mkdir -p "$OUT"; OUT=$(cd "$OUT" && pwd)
TESTS_DIR=${TESTS_DIR:-$SCR1/build/bpu_tests}
PERF_TESTS_DIR=${PERF_TESTS_DIR:-$SCR1/build/perf/tests}
COMMON=$SCR1/sim/tests/common
BPU_SRC=$SCR1/sim/tests/bpu
GIT_COMMIT=$(git -C "$SCR1" rev-parse HEAD 2>/dev/null || echo unknown)
HEADER_REL=includes/scr1_arch_description.svh

# ---------------------------------------------------------------- config table
# Fields (tab separated): id enables BHT BTB IBTB RAS queue RVC desc
CONFIGS_TSV=$OUT/configs.tsv
gen_configs() {
  python3 - "$CONFIGS_TSV" <<'PY'
import sys, os
out = sys.argv[1]
rows = []
# plan enables notation: BPRED/DYN/BTB/RAS/IBTB/RVIUN/RVCLO
pre = [
 ("CFG-01", "1/1/1/1/1/1/1", 1024, 256, 64, 4, 4, 1, "default (all on)"),
 ("CFG-02", "0/0/0/0/0/0/0", 1024, 256, 64, 4, 4, 1, "baseline (all off)"),
 ("CFG-03", "1/0/0/0/0/0/0", 1024, 256, 64, 4, 4, 1, "BTFN only"),
 ("CFG-04", "1/1/0/0/0/0/0", 1024, 256, 64, 4, 4, 1, "BTFN+BHT"),
 ("CFG-05", "1/1/0/1/0/0/0", 1024, 256, 64, 4, 4, 1, "BTFN+BHT+RAS"),
 ("CFG-06", "1/0/1/0/0/0/0", 1024, 256, 64, 4, 4, 1, "BTFN+BTB"),
 ("CFG-07", "1/0/1/0/1/0/0", 1024, 256, 64, 4, 4, 1, "BTFN+BTB+IBTB"),
 ("CFG-08", "1/0/1/0/0/1/1", 1024, 256, 64, 4, 4, 1, "BTFN+BTB+RVIUN+RVCLO"),
 ("CFG-09", "1/1/1/1/1/1/1", 128, 64, 64, 4, 4, 1, "recommended sizes (128/64/64/4)"),
 ("CFG-10", "1/1/1/1/1/1/1", 16, 16, 16, 2, 4, 1, "small/alias (16/16/16/2)"),
 ("CFG-11", "1/1/1/1/1/1/1", 4096, 256, 64, 4, 4, 1, "large (4096/256/64/4)"),
 ("CFG-12", "1/1/1/1/1/1/1", 1024, 256, 64, 4, 2, 1, "queue depth 2"),
 ("CFG-13", "1/1/1/1/1/1/1", 1024, 256, 64, 4, 4, 0, "RV32IM (no RVC), all on"),
 # matrix extension for §9.2/TP-056 RAS 2/4/8 (RAS=8 is not a separate row in §9.1)
 ("CFG-RAS8", "1/1/1/1/1/1/1", 1024, 256, 64, 8, 4, 1, "RAS depth 8 (all on, defaults)"),
 # triage baseline for the CFG-12 queue-2 performance anomaly (queue 2, BPU off)
 ("CFG-Q2OFF", "0/0/0/0/0/0/0", 1024, 256, 64, 4, 2, 1, "triage baseline: queue 2, all BPU off"),
]
for r in pre:
    rows.append(r)
# CFG-15: all 37 valid enable combinations. Dependencies (header): DYN, BTB, RAS
# require BPRED; IBTB, RVIUN, RVCLO require BTB. Enables order is as above.
combos = []
for bpred in (0, 1):
    if bpred == 0:
        combos.append((0, 0, 0, 0, 0, 0, 0))
        continue
    for dyn in (0, 1):
        for btb in (0, 1):
            for ras in (0, 1):
                dep = [0] if btb == 0 else [
                    (ibtb, rviun, rvclo)
                    for ibtb in (0, 1) for rviun in (0, 1) for rvclo in (0, 1)]
                for d in dep:
                    if btb == 0:
                        combos.append((1, dyn, 0, ras, 0, 0, 0))
                    else:
                        combos.append((1, dyn, 1, ras, d[0], d[1], d[2]))
assert len(combos) == 37, len(combos)
assert len(set(combos)) == 37
for i, c in enumerate(combos):
    rows.append(("CFG-15-%02d" % i, "/".join(str(x) for x in c),
                 1024, 256, 64, 4, 4, 1,
                 "combo " + "/".join(str(x) for x in c)))
tmp = out + ".tmp.%d" % os.getpid()
with open(tmp, "w") as f:
    for r in rows:
        f.write("\t".join(str(x) for x in r) + "\n")
os.replace(tmp, out)
PY
}
# Only the parent / --list process generates the shared table; --one workers
# must not rewrite it (a concurrent truncate would race with their grep).
if [ -n "$ONE" ]; then
  [ -f "$CONFIGS_TSV" ] || { echo "run_cfg: missing $CONFIGS_TSV for --one $ONE" >&2; exit 2; }
else
  gen_configs
fi

if [ "$LIST" = 1 ]; then
  column -t -s$'\t' "$CONFIGS_TSV"; exit 0
fi

DIRECTED="bpu_safe bpu_misfetch bpu_ras bpu_indirect bpu_ibtb bpu_rvc_loop bpu_straddle bpu_btb_alias bpu_bht_weak bpu_trap"
COMBO="bpu_safe bpu_misfetch bpu_ras bpu_indirect bpu_ibtb bpu_rvc_loop"
KEY="CFG-01 CFG-02 CFG-09 CFG-10 CFG-11 CFG-12 CFG-Q2OFF"
MICRO="p01_loops p02_pattern p03_callret p04_sort p05_mix p05_lfsr bpu_stress"

is_in() { case " $2 " in *" $1 "*) return 0 ;; *) return 1 ;; esac; }

# ------------------------------------------------------------ patch + manifest
patch_header() { # $1=header $2=enables $3=bht $4=btb $5=ibtb $6=ras $7=queue $8=rvc
  python3 - "$@" <<'PY'
import re, sys
p, en, bht, btb, ibtb, ras, q, rvc = sys.argv[1], sys.argv[2], *map(int, sys.argv[3:9])
s = open(p).read()
names = ["SCR1_BPRED_EN", "SCR1_BP_DYNAMIC", "SCR1_BP_BTB", "SCR1_BP_RAS_EN",
         "SCR1_BP_IBTB", "SCR1_BP_RVIUN", "SCR1_BP_RVCLO"]
bits = [int(x) for x in en.split("/")]
assert len(bits) == 7, en
for name, on in zip(names, bits):
    if on:
        s, n = re.subn(r'(?m)^//\s*`define ' + name + r'\b', '`define ' + name, s)
        if n == 0:
            assert re.search(r'(?m)^`define ' + name + r'\b', s), ("missing", name)
    else:
        s, n = re.subn(r'(?m)^`define ' + name + r'\b', '//`define ' + name, s)
        assert n == 1, (name, n)
for pat, val in [
    (r'(parameter int unsigned SCR1_BP_BHT_SIZE\s*=\s*)\d+', bht),
    (r'(parameter int unsigned SCR1_BP_BTB_SIZE\s*=\s*)\d+', btb),
    (r'(parameter int unsigned SCR1_BP_IBTB_SIZE\s*=\s*)\d+', ibtb),
    (r'(parameter int unsigned SCR1_RAS_DEPTH\s*=\s*)\d+', ras),
    (r'(parameter int unsigned SCR1_IFU_QUEUE_SIZE_WORD\s*=\s*)\d+', q),
]:
    s, n = re.subn(pat, lambda m, v=val: m.group(1) + str(v), s)
    assert n == 1, (pat, n)
if rvc == 0:
    s, n = re.subn(r'(?m)^(`endif // end custom configuration section)',
                   r'\1\n`undef SCR1_RVC_EXT', s)
    assert n == 1, "rvc undef anchor"
open(p, "w").write(s)
PY
}

# ------------------------------------------------------------------- build one
build_config() { # $1=work $2=enables ... $8=rvc
  local work=$1; shift
  local src=$work/src
  rm -rf "$src"; cp -a "$SCR1/src" "$src"
  patch_header "$src/$HEADER_REL" "$@" || { echo "run_cfg: patch failed for $work" >&2; return 1; }
  diff -u "$SCR1/src/$HEADER_REL" "$src/$HEADER_REL" > "$work/config.patch" || true
  {
    echo "config_id=$(basename "$work")"
    echo "repo_commit=$GIT_COMMIT"
    echo "rtl_baseline=bpd@8b25359 (build-local copy of scr1/src, header patched only)"
    echo "config=$(printf '%s|' "$@")"
    echo "src_header_sha256=$(sha256sum "$src/$HEADER_REL" | awk '{print $1}')"
    echo "repo_header_sha256=$(sha256sum "$SCR1/src/$HEADER_REL" | awk '{print $1}')"
    echo "patch_sha256=$(sha256sum "$work/config.patch" | awk '{print $1}')"
    echo "verilator=$("$VERILATOR" --version 2>&1 | head -1)"
    echo "flags=-DSCR1_TRGT_SIMULATION -DSCR1_CFG_RV32IMC_MAX -DSCR1_RVFI_TAP -DSCR1_BP_PROFILE"
  } > "$work/cfg_manifest.txt"
  {
    for f in $(cat "$src/core.files") $(cat "$src/ahb_top.files"); do echo "$src/$f"; done
    echo "$src/core/pipeline/scr1_tracelog.sv"
    echo "$SCR1/tb/uvm/core/scr1_memory_tb_ahb.sv"
    echo "$SCR1/sim/bpu_l2/tb_l2.sv"
    echo "$SCR1/sim/bpu_l2/rvfi_tap.sv"
  } > "$work/files.f"
  local t0=$SECONDS
  rm -rf "$work/verilator"   # always a clean build (no stale objects from a prior config copy)
  if ! ( cd "$work" && "$VERILATOR" -cc -sv +1800-2017ext+sv -Wno-fatal --no-timing \
      --top-module scr1_top_tb_ahb \
      -DSCR1_TRGT_SIMULATION -DSCR1_CFG_RV32IMC_MAX -DSCR1_RVFI_TAP -DSCR1_BP_PROFILE \
      --clk clk --exe "$SCR1/sim/verilator_wrap/scr1_ahb_wrapper.c" --Mdir verilator \
      -I"$src/includes" -I"$src/tb" -f files.f > build.log 2>&1 ); then
    echo "run_cfg: verilator failed for $work" >&2; tail -15 "$work/build.log" >&2; return 1
  fi
  if ! make -C "$work/verilator" -f Vscr1_top_tb_ahb.mk -j"$JOBS" > "$work/mk.log" 2>&1; then
    echo "run_cfg: make failed for $work" >&2; tail -15 "$work/mk.log" >&2; return 1
  fi
  # temp-copy build: mark clearly so run_l2's commit check is bypassed transparently
  echo "cfg-local:$(basename "$work")@$GIT_COMMIT" > "$work/verification_commit.txt"
  echo "$((SECONDS - t0))" > "$work/build_sec.txt"
  return 0
}

# ------------------------------------------------------ direct BP_PROFILE run
run_metrics() { # $1=work $2=hexabs $3=workload $4=tag $5=outrow
  local work=$1 hex=$2 wl=$3 tag=$4 out=$5
  local d=$work/metrics/$tag; mkdir -p "$d"
  cp "$hex" "$d/$wl.hex"
  echo "$wl.hex" > "$d/ti.txt"
  rm -f "$d/res.txt" "$d/sim.log"
  ( cd "$d" && timeout 300 "$work/verilator/Vscr1_top_tb_ahb" \
      +test_info="$d/ti.txt" +test_results="$d/res.txt" \
      +imem_pattern=FFFFFFFF +dmem_pattern=FFFFFFFF > "$d/sim.log" 2>&1 )
  local rc=$?
  local prof split
  prof=$(grep -E '^BP_PROFILE ' "$d/sim.log" | tail -1)
  split=$(grep -E '^BP_MISPRED_SPLIT ' "$d/sim.log" | tail -1)
  local cyc ins br mis feb dir ind ret pass=0
  cyc=$(sed -n 's/.*cycles=\([0-9]*\).*/\1/p' <<<"$prof")
  ins=$(sed -n 's/.*instret=\([0-9]*\).*/\1/p' <<<"$prof")
  br=$(sed -n 's/.*branches=\([0-9]*\).*/\1/p' <<<"$prof")
  mis=$(sed -n 's/.*mispred=\([0-9]*\).*/\1/p' <<<"$prof")
  feb=$(sed -n 's/.*fe_bubble=\([0-9]*\).*/\1/p' <<<"$prof")
  dir=$(sed -n 's/.*dir=\([0-9]*\).*/\1/p' <<<"$split")
  ind=$(sed -n 's/.*indirect=\([0-9]*\).*/\1/p' <<<"$split")
  ret=$(sed -n 's/.*ras_miss=\([0-9]*\).*/\1/p' <<<"$split")
  if [ "$rc" = 0 ] && [ -f "$d/res.txt" ] && grep -q "OK[[:space:]]*PASS" "$d/res.txt"; then pass=1; fi
  local ipc mpki
  ipc=$(python3 -c "print(f'{float(${ins:-0})/float(${cyc:-1}):.4f}')")
  mpki=$(python3 -c "print(f'{1000.0*float(${mis:-0})/float(${ins:-1}):.3f}')")
  echo -e "$tag\t$wl\t$rc\t$pass\t${cyc:-0}\t${ins:-0}\t$ipc\t${br:-0}\t${mis:-0}\t$mpki\t${dir:-0}\t${ind:-0}\t${ret:-0}\t${feb:-0}" >> "$out"
  echo "${cyc:-0}"
}

# ------------------------------------------------------------------ worker
run_one() { # $1=id
  local id=$1
  local line; line=$(grep -P "^$id\t" "$CONFIGS_TSV" | head -1)
  [ -n "$line" ] || { echo "run_cfg: unknown config $id" >&2; return 2; }
  local en bht btb ibtb ras q rvc desc
  IFS=$'\t' read -r id en bht btb ibtb ras q rvc desc <<<"$line"
  local work=$OUT/$id
  # Fresh per-run artifacts: test lists are dynamic (53 BPU / 25 RV32IM), so stale
  # logs, streams, metrics or RV32IM images from an earlier run must not survive.
  rm -rf "$work/logs" "$work/streams" "$work/metrics" "$work/tests_rv32im" "$work/l2"
  rm -f "$work/micro_l2.tsv"
  mkdir -p "$work/logs" "$work/streams" "$work/metrics" "$work/tests_rv32im"
  local build_ok=1 build_sec=0
  if [ "$NOBUILD" = 1 ] && [ -x "$work/verilator/Vscr1_top_tb_ahb" ]; then
    build_ok=1; build_sec=$(cat "$work/build_sec.txt" 2>/dev/null || echo 0)
  else
    if build_config "$work" "$en" "$bht" "$btb" "$ibtb" "$ras" "$q" "$rvc" > "$work/logs/build.log" 2>&1; then
      build_ok=1; build_sec=$(cat "$work/build_sec.txt" 2>/dev/null || echo 0)
    else
      build_ok=0
    fi
  fi
  local tests_run=0 tests_pass=0 smoke=PASS
  local tdir=$TESTS_DIR
  local tlist=""
  if [ "$build_ok" = 1 ]; then
    if [ "$id" = "CFG-13" ]; then
      tdir=$work/tests_rv32im
      # rebuild RVC-free tests with -march=rv32im (no compressed instructions)
      local tc=0
      for src in "$BPU_SRC"/*.S; do
        local n; n=$(basename "$src" .S)
        [ "$n" = "bpu_common" ] && continue
        # RVC-dependent tests excluded in RV32IM (RVC off):
        #  - sources using c.* instructions (25 of 55, incl. bpu_redirect_occ and
        #    bpu_trap_q4 added for CG-06 x_reason_occ);
        #  - bpu_misfetch.S, bpu_misfetch_rvi.S, bpu_misfetch_occ.S and
        #    bpu_misfetch_q4.S (cycle 6), which embed an RVC halfword via
        #    `.word 0xE00900E3` and enter the overlapped word at +2 (0x2002);
        #    with RVC off that is not a valid RV32IM program (bpu_misfetch_occ
        #    also uses c.*; the other three are caught by this .word check);
        #  - bpu_overlap_rvi.S: `.option norvc` only keeps the assembler from
        #    emitting compressed instructions; the program still executes
        #    halfword-aligned RVI instructions at base+2 (JAL at 0x2008/0x2108/
        #    0x2220 targets 0x2002/0x2102/0x2202).  With IALIGN=32 those targets
        #    are misaligned and the test cannot exercise the overlap it is built
        #    for; rv32im L2 FAILs vs ISS (mismatches, dut=117 vs ref=92);
        #  - bpu_straddle_pair.S (cycle 6): `.option norvc` only forbids *auto*
        #    compression; its RVC halves (c.bnez 0xE401 at 0x2000, c.nop pairs)
        #    are embedded via `.word`.  With RVC off the low half 0xE401 is not a
        #    valid RV32IM instruction (illegal/divergent fetch); rv32im L2 FAILs
        #    vs ISS (star_pc diff / memory mismatch).  RVC halves are the point
        #    of the test, so it cannot be "RVC-free".
        #    Excluded total: 25 c.* + 3 .word 0xE009-only (bpu_misfetch,
        #    bpu_misfetch_rvi, bpu_misfetch_q4) + 2 overlap/straddle_pair = 30;
        #    the remaining RVC-free set is 55 - 30 = 25 tests.
        if grep -qE '^[[:space:]]*c\.[a-z]' "$src"; then continue; fi
        if grep -qE '\.word[[:space:]]+0xE009' "$src"; then continue; fi
        if [ "$n" = "bpu_overlap_rvi" ]; then continue; fi
        if [ "$n" = "bpu_straddle_pair" ]; then continue; fi
        # COVLINE/COVTOG tests that are RVC-dependent by semantics even though
        # they have no c.* line and no .word 0xE009:
        #  - bpu_imem_err phase 2 executes an RVI at 0x8FFE whose high half is
        #    the error word 0x9000 (needs RVC / IALIGN=16; with IALIGN=32 the
        #    target is misaligned and DUT/ISS diverge);
        #  - bpu_mret_toggle returns via mret to the halfword target 0x70016
        #    holding a raw c.j (0x2byte 0xA029); with RVC off it traps.
        # Excluding them keeps the RVC-free CFG-13 set valid: 46 - 2 = 44.
        if [ "$n" = "bpu_imem_err" ]; then continue; fi
        if [ "$n" = "bpu_mret_toggle" ]; then continue; fi
        local ldf=(-T "$COMMON/link.ld"); [ -f "$BPU_SRC/$n.ld" ] && ldf=(-T "$BPU_SRC/$n.ld")
        if "$RISCV_GCC" -march=rv32im_zicsr_zifencei -mabi=ilp32 -nostartfiles -nostdlib -O2 \
            -I "$COMMON" -I "$SCR1/src/includes" -static "${ldf[@]}" \
            -o "$tdir/$n.elf" "$COMMON/crt.S" "$src" > "$work/logs/cc_$n.log" 2>&1; then
          "$RISCV_OBJCOPY" -O verilog "$tdir/$n.elf" "$tdir/$n.hex" || continue
          tc=$((tc+1))
        else
          echo "run_cfg: CFG-13 test build failed: $n" >> "$work/logs/cfgbuild_err.log"
        fi
      done
      echo "$tc" > "$work/tests_rv32im/count.txt"
      for f in "$tdir"/*.hex; do [ -f "$f" ] && tlist="$tlist $(basename "$f" .hex)"; done
    elif is_in "$id" "CFG-01 CFG-02 CFG-09 CFG-12"; then
      for f in "$TESTS_DIR"/*.hex; do [ -f "$f" ] && tlist="$tlist $(basename "$f" .hex)"; done
    elif [[ "$id" == CFG-15-* ]]; then
      tlist=$COMBO
    else
      tlist=$DIRECTED
    fi
    for t in $tlist; do
      tests_run=$((tests_run+1))
      ALLOW_COMMIT_MISMATCH=1 bash "$HERE/bpu_l2/run_l2.sh" -b "$work" -t "$tdir" -n "$t" \
          > "$work/logs/$t.l2.log" 2>&1
      local rc=$?
      if [ "$rc" = 0 ] && grep -q "L2 PASS $t" "$work/logs/$t.l2.log"; then
        tests_pass=$((tests_pass+1))
        [ -f "$work/l2/$t.dut.log" ] && cp "$work/l2/$t.dut.log" "$work/streams/$t.log"
      else
        [ "$t" = "bpu_safe" ] && smoke=FAIL
        cp "$work/logs/$t.l2.log" "$work/logs/FAIL_$t.log" 2>/dev/null || true
      fi
      [ "$t" = "bpu_safe" ] || true
    done
    [ "$tests_run" -gt 0 ] && [ "$tests_pass" = "$tests_run" ] || smoke=FAIL
  else
    smoke=FAIL
  fi
  local cyc=0 ins=0 br=0 mis=0 dir=0 ind=0 ret=0 feb=0 ipc=0 mpki=0
  local stream_sha="" repeat_match="n/a"
  local mfile=$work/metrics.tsv; : > "$mfile"
  local hex=$TESTS_DIR/bpu_safe.hex
  local micro_bad=0
  [ "$id" = "CFG-13" ] && hex=$work/tests_rv32im/bpu_safe.hex
  if [ "$build_ok" = 1 ] && [ -f "$hex" ]; then
    # smoke metrics on bpu_safe; two runs to confirm deterministic cycles
    run_metrics "$work" "$hex" bpu_safe bpu_safe "$mfile" > /dev/null
    local c1; c1=$(awk -F'\t' '$2=="bpu_safe"{print $5}' "$mfile" | tail -1)
    run_metrics "$work" "$hex" bpu_safe bpu_safe_r2 "$mfile" > /dev/null
    local c2; c2=$(awk -F'\t' '$2=="bpu_safe"{print $5}' "$mfile" | tail -1)
    [ "$c1" = "$c2" ] && [ "$c1" != "0" ] && repeat_match="yes" || repeat_match="NO"
    local row; row=$(awk -F'\t' '$1=="bpu_safe"{print; exit}' "$mfile")
    cyc=$(echo "$row" | cut -f5); ins=$(echo "$row" | cut -f6); ipc=$(echo "$row" | cut -f7)
    br=$(echo "$row" | cut -f8); mis=$(echo "$row" | cut -f9); mpki=$(echo "$row" | cut -f10)
    dir=$(echo "$row" | cut -f11); ind=$(echo "$row" | cut -f12); ret=$(echo "$row" | cut -f13)
    feb=$(echo "$row" | cut -f14)
    if [ -f "$work/streams/bpu_safe.log" ]; then
      stream_sha=$(sha256sum "$work/streams/bpu_safe.log" | awk '{print $1}')
    fi
    if is_in "$id" "$KEY"; then
      local wl hexp
      if [ ! -d "$PERF_TESTS_DIR" ]; then
        echo "run_cfg: $id requires PERF_TESTS_DIR=$PERF_TESTS_DIR (run sim/run_perf.sh or build perf tests first)" >&2
        micro_bad=$((micro_bad+1))
      else
        for wl in $MICRO; do
          if [ "$wl" = "bpu_stress" ]; then hexp=$TESTS_DIR/$wl.hex; local tdir2=$TESTS_DIR
          else hexp=$PERF_TESTS_DIR/$wl.hex; local tdir2=$PERF_TESTS_DIR; fi
          if [ ! -f "$hexp" ]; then
            echo "run_cfg: $id missing micro benchmark $hexp" >&2
            micro_bad=$((micro_bad+1)); continue
          fi
          ALLOW_COMMIT_MISMATCH=1 bash "$HERE/bpu_l2/run_l2.sh" -b "$work" -t "$tdir2" -n "$wl" \
              > "$work/logs/$wl.l2.log" 2>&1
          local rrc=$?
          run_metrics "$work" "$hexp" "$wl" "$wl" "$mfile" > /dev/null
          local l2p=0; [ "$rrc" = 0 ] && grep -q "L2 PASS $wl" "$work/logs/$wl.l2.log" && l2p=1
          [ "$l2p" = 1 ] || { echo "run_cfg: $id micro L2 FAIL $wl (rc=$rrc)" >&2; micro_bad=$((micro_bad+1)); }
          # annotate last row with l2 pass flag via a separate file
          echo -e "$id\t$wl\t$l2p" >> "$work/micro_l2.tsv"
        done
      fi
    fi
  fi
  local patch_sha; patch_sha=$(sha256sum "$work/config.patch" 2>/dev/null | awk '{print $1}')
  local header_sha; header_sha=$(sha256sum "$work/src/$HEADER_REL" 2>/dev/null | awk '{print $1}')
  {
    echo "id=$id"
    echo "enables=$en"
    echo "bht=$bht"; echo "btb=$btb"; echo "ibtb=$ibtb"; echo "ras=$ras"
    echo "queue=$q"; echo "rvc=$rvc"; echo "desc=$desc"
    echo "build_ok=$build_ok"; echo "build_sec=$build_sec"
    echo "tests_run=$tests_run"; echo "tests_pass=$tests_pass"; echo "smoke=$smoke"
    echo "micro_bad=$micro_bad"
    echo "cycles=$cyc"; echo "instret=$ins"; echo "ipc=$ipc"; echo "branches=$br"
    echo "mispred=$mis"; echo "mpki=$mpki"; echo "mispred_dir=$dir"
    echo "mispred_ind=$ind"; echo "mispred_ret=$ret"; echo "fe_bubble=$feb"
    echo "repeat_match=$repeat_match"; echo "stream_sha=$stream_sha"
    echo "patch_sha=$patch_sha"; echo "header_sha=$header_sha"
    echo "tests_dir=$tdir"
  } > "$work/result.txt"
  echo "run_cfg: $id build_ok=$build_ok tests=$tests_pass/$tests_run cycles=$cyc mispred=$mis smoke=$smoke"
  return 0
}

if [ -n "$ONE" ]; then
  run_one "$ONE"
  exit $?
fi

# ------------------------------------------------------------------ main
if [ -n "$ONLY" ]; then IDS=$ONLY; else
  IDS=$(cut -f1 "$CONFIGS_TSV" | tr '\n' ' ')
fi
mkdir -p "$OUT/results" "$OUT/metrics"
: > "$OUT/run.log"
echo "run_cfg: configs: $(echo "$IDS" | wc -w), parallel=$PAR, make -j$JOBS, out=$OUT"
t0=$SECONDS
export OUT TESTS_DIR PERF_TESTS_DIR COMMON BPU_SRC GIT_COMMIT CONFIGS_TSV NOBUILD JOBS VERILATOR RISCV_GCC RISCV_OBJCOPY
# run workers via xargs; re-invoke this script per config since it is self-contained
printf '%s\n' $IDS | xargs -P "$PAR" -I{} bash -c '
  OUT="$OUT" TESTS_DIR="$TESTS_DIR" PERF_TESTS_DIR="$PERF_TESTS_DIR" COMMON="$COMMON" \
  BPU_SRC="$BPU_SRC" GIT_COMMIT="$GIT_COMMIT" CONFIGS_TSV="$CONFIGS_TSV" \
  NOBUILD="$NOBUILD" JOBS="$JOBS" VERILATOR="$VERILATOR" RISCV_GCC="$RISCV_GCC" \
  RISCV_OBJCOPY="$RISCV_OBJCOPY" bash "$0" --one "{}" -o "$OUT" -j "$JOBS"
' "$0" 2>&1 | tee -a "$OUT/run.log"
elapsed=$((SECONDS - t0))

# ------------------------------------------------------------- aggregate
python3 - "$OUT" "$KEY" "$MICRO" <<'PY'
import csv, glob, os, re, sys
out, key, micro = sys.argv[1], sys.argv[2].split(), sys.argv[3].split()
ids = [l.split("\t")[0] for l in open(os.path.join(out, "configs.tsv"))]
res = {}
for i in ids:
    p = os.path.join(out, i, "result.txt")
    if not os.path.exists(p):
        continue
    d = {}
    for l in open(p):
        if "=" in l:
            k, v = l.rstrip("\n").split("=", 1)
            d[k] = v
    res[i] = d
base_stream = res.get("CFG-01", {}).get("stream_sha", "")
rows = []
for i in ids:
    if i not in res:
        continue
    d = res[i]
    stream_cmp = "n/a"
    if d.get("rvc") == "1" and base_stream:
        stream_cmp = "identical" if d.get("stream_sha") == base_stream else "DIFF"
    rows.append((i, d, stream_cmp))
with open(os.path.join(out, "cfg_results.csv"), "w", newline="") as f:
    w = csv.writer(f)
    w.writerow(["id", "enables", "bht", "btb", "ibtb", "ras", "queue", "rvc",
                "desc", "build_ok", "build_sec", "tests_run", "tests_pass",
                "smoke", "cycles", "instret", "ipc", "branches", "mispred",
                "mpki", "mispred_dir", "mispred_ind", "mispred_ret", "fe_bubble",
                "repeat_match", "stream_sha", "stream_vs_cfg01", "patch_sha"])
    for i, d, sc in rows:
        w.writerow([i, d.get("enables"), d.get("bht"), d.get("btb"), d.get("ibtb"),
                    d.get("ras"), d.get("queue"), d.get("rvc"), d.get("desc"),
                    d.get("build_ok"), d.get("build_sec"), d.get("tests_run"),
                    d.get("tests_pass"), d.get("smoke"), d.get("cycles"),
                    d.get("instret"), d.get("ipc"), d.get("branches"),
                    d.get("mispred"), d.get("mpki"), d.get("mispred_dir"),
                    d.get("mispred_ind"), d.get("mispred_ret"), d.get("fe_bubble"),
                    d.get("repeat_match"), d.get("stream_sha"), sc, d.get("patch_sha")])

# metrics.csv: only bpu_safe + micro rows (skip repeat runs)
mrows = []
for i in ids:
    pf = os.path.join(out, i, "metrics.tsv")
    if not os.path.exists(pf):
        continue
    for l in open(pf):
        f = l.rstrip("\n").split("\t")
        if len(f) < 14 or f[0] == "bpu_safe_r2":
            continue
        mrows.append([i] + f)
with open(os.path.join(out, "metrics.csv"), "w", newline="") as f:
    w = csv.writer(f)
    w.writerow(["id", "label", "workload", "rc", "pass", "cycles", "instret", "ipc",
                "branches", "mispred", "mpki", "mispred_dir", "mispred_ind",
                "mispred_ret", "fe_bubble"])
    w.writerows(mrows)

# aggregate microbenchmark delta vs CFG-02
agg = {}
for r in mrows:
    i, label, wl = r[0], r[1], r[2]
    if label in ("bpu_safe", "bpu_safe_r2"):
        continue
    try:
        cyc = int(r[5])
    except Exception:
        continue
    agg.setdefault(i, {})[wl] = cyc
base = agg.get("CFG-02", {})
with open(os.path.join(out, "micro_summary.csv"), "w", newline="") as f:
    w = csv.writer(f)
    w.writerow(["id", "workload", "cycles", "delta_vs_cfg02_pct"])
    for i in key:
        if i not in agg:
            continue
        for wl in micro:
            if wl not in agg[i] or wl not in base:
                continue
            c, b = agg[i][wl], base[wl]
            w.writerow([i, wl, c, f"{100.0*(c-b)/b:+.3f}" if b else "n/a"])
    # aggregate over six p0* workloads (exclude bpu_stress) and all seven
    p0 = [w for w in micro if w != "bpu_stress"]
    for i in key:
        if i not in agg:
            continue
        for tag, wls in (("p0_agg", p0), ("all_agg", micro)):
            if not all(w in agg[i] and w in base for w in wls):
                continue
            ci = sum(agg[i][w] for w in wls); cb = sum(base[w] for w in wls)
            w.writerow([i, tag, ci, f"{100.0*(ci-cb)/cb:+.3f}" if cb else "n/a"])

# markdown summary
lines = []
lines.append("# run_cfg summary (auto-generated)\n")
lines.append("| ID | Enables B/D/BT/R/IB/RU/RC | BHT/BTB/IBTB/RAS/Q | RVC | Build s | Tests | Cycles | IPC | MPKI | vs CFG-01 stream | Repeat |")
lines.append("|---|---|---|---|---:|---|---:|---:|---:|---|---|")
for i, d, sc in rows:
    lines.append("| {id} | {en} | {sz} | {rvc} | {bs} | {tp}/{tr} | {cyc} | {ipc} | {mpki} | {sc} | {rp} |".format(
        id=i, en=d.get("enables"), sz="/".join([d.get("bht"), d.get("btb"), d.get("ibtb"), d.get("ras"), d.get("queue")]),
        rvc=d.get("rvc"), bs=d.get("build_sec"), tp=d.get("tests_pass"), tr=d.get("tests_run"),
        cyc=d.get("cycles"), ipc=d.get("ipc"), mpki=d.get("mpki"), sc=sc, rp=d.get("repeat_match")))
if agg and base:
    lines.append("\n## microbenchmark aggregate (cycles, delta vs CFG-02)\n")
    lines.append("| ID | " + " | ".join(micro) + " | p0 agg | all agg |")
    lines.append("|---|" + "---|" * (len(micro) + 2))
    p0 = [w for w in micro if w != "bpu_stress"]
    for i in key:
        if i not in agg:
            continue
        cells = []
        for wl in micro:
            c, b = agg[i].get(wl), base.get(wl)
            cells.append(f"{c} ({100.0*(c-b)/b:+.2f}%)" if c is not None and b else "-")
        c0 = sum(agg[i][w] for w in p0 if w in agg[i]); b0 = sum(base[w] for w in p0 if w in base)
        ca = sum(agg[i][w] for w in micro if w in agg[i]); ba = sum(base[w] for w in micro if w in base)
        cells.append(f"{c0} ({100.0*(c0-b0)/b0:+.2f}%)")
        cells.append(f"{ca} ({100.0*(ca-ba)/ba:+.2f}%)")
        lines.append("| " + i + " | " + " | ".join(cells) + " |")
open(os.path.join(out, "summary.md"), "w").write("\n".join(lines) + "\n")
print("\n".join(lines))
PY
rc=$?
fail=0
for id in $IDS; do
  [ -f "$OUT/$id/result.txt" ] || fail=$((fail+1))
  if [ -f "$OUT/$id/result.txt" ]; then
    grep -q "build_ok=1" "$OUT/$id/result.txt" || fail=$((fail+1))
    grep -q "smoke=PASS" "$OUT/$id/result.txt" || fail=$((fail+1))
    if is_in "$id" "$KEY"; then
      grep -q "^micro_bad=0$" "$OUT/$id/result.txt" || fail=$((fail+1))
    fi
  fi
done
echo "run_cfg: elapsed=${elapsed}s configs=$(echo "$IDS" | wc -w) failures=$fail"
[ "$rc" = 0 ] && [ "$fail" = 0 ]
