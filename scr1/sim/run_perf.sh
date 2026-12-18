#!/usr/bin/env bash
# run_perf.sh - M5 performance verification flow (P01-P05 microbenchmarks + P08
# no-BPU baseline, plus the existing bpu_stress synthetic workload).
#
# What it does:
#   1. Builds the P01-P05 self-checking assembly workloads (sim/tests/benchmarks/perf)
#      and the existing bpu_stress workload with the same fixed toolchain/flags.
#   2. Builds two Verilator L2 testbenches from the same RTL tree with the same TB,
#      flags and ISS/RVFI tap:
#        - l2_on  : committed baseline RTL (default predictor configuration)
#        - l2_off : a build-local copy of scr1/src with ONLY the BPU enable macros
#                   undefined in scr1_arch_description.svh (P08 no-BPU baseline)
#      The source copy and its diff are stored under OUT/src_off and OUT/src_off.patch;
#      the repository RTL is never modified.
#   3. Runs every workload twice with BPU-on and twice with BPU-off, checks a0 == 0
#      (TB PASS), checks the DUT retire stream against the independent ISS and the
#      final memory image, checks on/off retire streams are byte-identical, and checks
#      the two runs give identical counters (determinism).
#   4. Computes cycles/instret/IPC/IPKI and direction-branch statistics, writes
#      OUT/perf_runs.csv and OUT/perf_summary.md.
#
# Usage:
#   scr1/sim/run_perf.sh [-o <out_dir>] [-r] [-n <workload>]
#     -o OUT   output/build dir (default: scr1/build/perf)
#     -r       reuse existing Verilator builds in OUT if present (else rebuild)
#     -n NAME  run only one workload (default: all)
#
# Environment: VERILATOR, RISCV_GCC, RISCV_OBJCOPY, HOST_CC override the defaults.
# Exit code: 0 only if every workload passes all checks in both configurations.
set -uo pipefail

HERE=$(cd "$(dirname "$0")" && pwd)
SCR1=$(cd "$HERE/.." && pwd)

# Tool paths (repository environment defaults; PATH is respected if tools are found).
if [ -z "${VERILATOR:-}" ]; then
  # Prefer the repository's Verilator 5.055 build (the project PATH); fall back to PATH.
  if [ -x /home/toast/pvo_scr1/repo/verilator-install/bin/verilator ]; then
    VERILATOR=/home/toast/pvo_scr1/repo/verilator-install/bin/verilator
  elif command -v verilator >/dev/null 2>&1; then VERILATOR=verilator
  else echo "run_perf: verilator not found" >&2; exit 2; fi
fi
XPACK=/home/toast/pvo_scr1/ext/xpack-riscv-none-elf-gcc-15.2.0-1/bin
if [ -z "${RISCV_GCC:-}" ]; then
  if command -v riscv-none-elf-gcc >/dev/null 2>&1; then RISCV_GCC=riscv-none-elf-gcc
  elif [ -x "$XPACK/riscv-none-elf-gcc" ]; then RISCV_GCC="$XPACK/riscv-none-elf-gcc"
  elif command -v riscv64-unknown-elf-gcc >/dev/null 2>&1; then RISCV_GCC=riscv64-unknown-elf-gcc
  else echo "run_perf: no RISC-V gcc" >&2; exit 2; fi
fi
if [ -z "${RISCV_OBJCOPY:-}" ]; then
  case "$RISCV_GCC" in
    *xpack*|*none-elf*) RP=$(dirname "$RISCV_GCC"); [ -x "$RP/riscv-none-elf-objcopy" ] && RISCV_OBJCOPY="$RP/riscv-none-elf-objcopy" || RISCV_OBJCOPY=riscv-none-elf-objcopy ;;
    *) RISCV_OBJCOPY=riscv64-unknown-elf-objcopy ;;
  esac
fi
HOST_CC=${HOST_CC:-cc}

OUT=$SCR1/build/perf
REUSE=0
ONLY=""
while getopts "o:rn:h" o; do
  case $o in
    o) OUT=$OPTARG ;;
    r) REUSE=1 ;;
    n) ONLY=$OPTARG ;;
    *) sed -n '2,32p' "$0"; exit 2 ;;
  esac
done
mkdir -p "$OUT"; OUT=$(cd "$OUT" && pwd)
WORK=$OUT/work
TESTS=$OUT/tests
mkdir -p "$WORK" "$TESTS"

COMMON=$SCR1/sim/tests/common
BENCH=$SCR1/sim/tests/benchmarks/perf
BPU=$SCR1/sim/tests/bpu
CFLAGS=(-march=rv32imc_zicsr_zifencei -mabi=ilp32 -nostartfiles -nostdlib -O2
        -I "$COMMON" -I "$SCR1/src/includes" -static)

# ------------------------------------------------------------------ build tests
echo "=== build workloads ==="
declare -A WL_IMAGE
for src in "$BENCH"/p0*.S; do
  [ -f "$src" ] || continue
  n=$(basename "$src" .S)
  "$RISCV_GCC" "${CFLAGS[@]}" -T "$COMMON/link.ld" -o "$TESTS/$n.elf" \
      "$COMMON/crt.S" "$src" 2>/dev/null || { echo "run_perf: build failed: $src" >&2; exit 1; }
  "$RISCV_OBJCOPY" -O verilog "$TESTS/$n.elf" "$TESTS/$n.hex" || exit 1
done
# Existing long synthetic stress workload (not modified; compiled with same flags).
n=bpu_stress
"$RISCV_GCC" "${CFLAGS[@]}" -T "$COMMON/link.ld" -o "$TESTS/$n.elf" \
    "$COMMON/crt.S" "$BPU/bpu_stress.S" 2>/dev/null || { echo "run_perf: build failed: bpu_stress" >&2; exit 1; }
"$RISCV_OBJCOPY" -O verilog "$TESTS/$n.elf" "$TESTS/$n.hex" || exit 1

# workload name -> CG-10 +BPU_WORKLOAD name and image
# (resolved below by filename; p05_mix/p05_lfsr report as mix/lfsr)
wl_cg_name() { case "$1" in p01_loops) echo loops;; p02_pattern) echo pattern;;
  p03_callret) echo callret;; p04_sort) echo sort;; p05_mix) echo mix;;
  p05_lfsr) echo lfsr;; bpu_stress) echo stress;; *) echo "$1";; esac; }
WORKLOADS=""
for f in "$TESTS"/p0*.hex "$TESTS"/bpu_stress.hex; do
  [ -f "$f" ] || continue
  n=$(basename "$f" .hex); WORKLOADS="$WORKLOADS $n"; WL_IMAGE[$n]=$f
done
if [ -n "$ONLY" ]; then
  if [ -n "${WL_IMAGE[$ONLY]:-}" ]; then
    WORKLOADS=$ONLY
  else
    # also accept the CG-10 workload name (loops/pattern/callret/sort/mix/lfsr/stress)
    sel=""
    for n in $WORKLOADS; do
      [ "$(wl_cg_name "$n")" = "$ONLY" ] && sel=$n
    done
    [ -n "$sel" ] || { echo "run_perf: unknown workload $ONLY" >&2; exit 2; }
    WORKLOADS=$sel
  fi
fi

# --------------------------------------------------------- build Verilator models
build_l2() { # $1 = on|off
  local cfg=$1
  local outdir
  if [ "$cfg" = on ]; then
    local src=$SCR1/src
    outdir=$OUT/l2_on
  else
    local src=$OUT/src_off
    outdir=$OUT/l2_off
    rm -rf "$src"
    cp -a "$SCR1/src" "$src"
    python3 - "$src/includes/scr1_arch_description.svh" <<'PYEOF'
import re, sys
p = sys.argv[1]
s = open(p).read()
# Undefine exactly the BPU enable switches (BPRED_EN and the dependent enables).
# Everything else in the RTL/header/TB is byte-identical to the baseline tree.
for m in ["SCR1_BPRED_EN", "SCR1_BP_RAS_EN", "SCR1_BP_DYNAMIC", "SCR1_BP_BTB",
          "SCR1_BP_RVIUN", "SCR1_BP_RVCLO", "SCR1_BP_IBTB"]:
    s, n = re.subn(r'(?m)^`define ' + m + r'\b', '//`define ' + m, s)
    assert n == 1, (m, n)
open(p, 'w').write(s)
PYEOF
    diff -u "$SCR1/src/includes/scr1_arch_description.svh" \
            "$src/includes/scr1_arch_description.svh" > "$OUT/src_off.patch" || true
  fi
  mkdir -p "$outdir"; cd "$outdir"
  {
    for f in $(cat "$src/core.files") $(cat "$src/ahb_top.files"); do echo "$src/$f"; done
    echo "$src/core/pipeline/scr1_tracelog.sv"
    echo "$SCR1/tb/uvm/core/scr1_memory_tb_ahb.sv"
    echo "$SCR1/sim/bpu_l2/tb_l2.sv"
    echo "$SCR1/sim/bpu_l2/rvfi_tap.sv"
  } > files.f
  if [ "$REUSE" = 1 ] && [ -x "$outdir/verilator/Vscr1_top_tb_ahb" ]; then
    echo "reuse $outdir/verilator/Vscr1_top_tb_ahb"
    [ "$cfg" = on ] && git -C "$SCR1" rev-parse HEAD > "$outdir/verification_commit.txt" 2>/dev/null || true
    return 0
  fi
  rm -rf verilator
  "$VERILATOR" -cc -sv +1800-2017ext+sv -Wno-fatal --no-timing \
    --top-module scr1_top_tb_ahb \
    -DSCR1_TRGT_SIMULATION -DSCR1_CFG_RV32IMC_MAX -DSCR1_RVFI_TAP -DSCR1_BP_PROFILE \
    --clk clk --exe "$SCR1/sim/verilator_wrap/scr1_ahb_wrapper.c" --Mdir verilator \
    -I"$src/includes" -I"$src/tb" -f files.f > build.log 2>&1 \
    || { echo "run_perf: verilator failed ($cfg)"; tail -20 build.log; exit 1; }
  make -C verilator -f Vscr1_top_tb_ahb.mk -j"$(nproc)" > mk.log 2>&1 \
    || { echo "run_perf: make failed ($cfg)"; tail -20 mk.log; exit 1; }
  echo "built $outdir/verilator/Vscr1_top_tb_ahb"
  [ "$cfg" = on ] && git -C "$SCR1" rev-parse HEAD > "$outdir/verification_commit.txt" 2>/dev/null || true
}

echo "=== build BPU-on and BPU-off Verilator models ==="
build_l2 on
build_l2 off

echo "=== build ISS ==="
ISS=$OUT/iss_main
if [ "$REUSE" != 1 ] || [ ! -x "$ISS" ]; then
  "$HOST_CC" -O2 -I"$SCR1/sim/rvfi_coverif" -o "$ISS" \
      "$SCR1/sim/bpu_l2/iss_main.c" "$SCR1/sim/rvfi_coverif/rv32_iss.c" || exit 1
fi

date_utc=$(date -u +%Y-%m-%dT%H:%M:%SZ)
commit=$(git -C "$SCR1" rev-parse HEAD 2>/dev/null || echo unknown)
dirty=$(git -C "$SCR1" status --porcelain 2>/dev/null | wc -l | tr -d ' ')
{
  echo "run_utc=$date_utc"
  echo "commit=$commit dirty_files=$dirty"
  echo "verilator=$("$VERILATOR" --version 2>&1 | head -1)"
  echo "riscv_gcc=$("$RISCV_GCC" --version 2>&1 | head -1)"
  echo "config_flags=-DSCR1_TRGT_SIMULATION -DSCR1_CFG_RV32IMC_MAX -DSCR1_RVFI_TAP -DSCR1_BP_PROFILE"
  echo "imem_pattern=FFFFFFFF dmem_pattern=FFFFFFFF"
  echo "off_baseline=build-local copy of scr1/src with BPU enables undefined (see src_off.patch)"
} > "$OUT/build_info.txt"

# --------------------------------------------------------------- run measurements
CSV=$OUT/perf_runs.csv
echo "run_utc,commit,config,workload,run_index,cycles,instret,branches,mispred,mispred_dir,mispred_ind,mispred_ret,fe_bubble,cond_branches,cond_taken,pass,rvfi_ok,mem_ok,on_off_identical,image_sha256" > "$CSV"
fail=0

run_one() { # $1=config(on|off) $2=workload $3=image $4=run_idx $5=with_trace(0|1)
  local cfg=$1 wl=$2 img=$3 ri=$4 trace=$5
  local dir=$WORK/$wl/${cfg}_r$ri
  local bin=$OUT/l2_$cfg/verilator/Vscr1_top_tb_ahb
  mkdir -p "$dir"
  # tb_l2 stores the current test name in a 256-bit (32-byte) register; pass only
  # the short image basename, with the image copied into the TB working directory.
  cp "$img" "$OUT/l2_$cfg/$wl.hex"
  echo "$wl.hex" > "$dir/ti.txt"
  rm -f "$dir/res.txt" "$dir/sim.log" "$dir/rvfi.log" "$dir/mem.dump"
  local args=(+test_info="$dir/ti.txt" +test_results="$dir/res.txt"
              +imem_pattern=FFFFFFFF +dmem_pattern=FFFFFFFF)
  [ "$trace" = 1 ] && args+=(+rvfi_log="$dir/rvfi.log" +mem_dump="$dir/mem.dump")
  ( cd "$OUT/l2_$cfg" && timeout 300 ./verilator/Vscr1_top_tb_ahb "${args[@]}" ) \
      > "$dir/sim.log" 2>&1
  local rc=$?
  # parse BP_PROFILE / BP_MISPRED_SPLIT
  local prof split
  prof=$(grep -E '^BP_PROFILE ' "$dir/sim.log" | tail -1)
  split=$(grep -E '^BP_MISPRED_SPLIT ' "$dir/sim.log" | tail -1)
  local cyc ins br mis mdir mind mret feb
  cyc=$(sed -n 's/.*cycles=\([0-9]*\).*/\1/p' <<<"$prof")
  ins=$(sed -n 's/.*instret=\([0-9]*\).*/\1/p' <<<"$prof")
  br=$(sed -n 's/.*branches=\([0-9]*\).*/\1/p' <<<"$prof")
  mis=$(sed -n 's/.*mispred=\([0-9]*\).*/\1/p' <<<"$prof")
  feb=$(sed -n 's/.*fe_bubble=\([0-9]*\).*/\1/p' <<<"$prof")
  mdir=$(sed -n 's/.*dir=\([0-9]*\).*/\1/p' <<<"$split")
  mind=$(sed -n 's/.*indirect=\([0-9]*\).*/\1/p' <<<"$split")
  mret=$(sed -n 's/.*ras_miss=\([0-9]*\).*/\1/p' <<<"$split")
  local pass=0
  if [ "$rc" = 0 ] && [ -f "$dir/res.txt" ] && grep -q "OK[[:space:]]*PASS" "$dir/res.txt"; then pass=1; fi
  local key="$cfg|$wl|$ri"
  RUN_DIR["$key"]=$dir
  RUN_CYC["$key"]=${cyc:-0}; RUN_INS["$key"]=${ins:-0}
  RUN_BR["$key"]=${br:-0}; RUN_MIS["$key"]=${mis:-0}
  RUN_MDIR["$key"]=${mdir:-0}; RUN_MIND["$key"]=${mind:-0}
  RUN_MRET["$key"]=${mret:-0}; RUN_FEB["$key"]=${feb:-0}
  RUN_PASS["$key"]=$pass
  echo "  $wl $cfg run$ri: rc=$rc pass=$pass cycles=${cyc:-?} instret=${ins:-?} mispred=${mis:-?}"
  [ "$pass" = 1 ] || fail=$((fail+1))
}

declare -A RUN_DIR RUN_CYC RUN_INS RUN_BR RUN_MIS RUN_MDIR RUN_MIND RUN_MRET RUN_FEB RUN_PASS
echo "=== run workloads (2 runs per config, BPU-on and BPU-off) ==="
for wl in $WORKLOADS; do
  img=${WL_IMAGE[$wl]}
  for cfg in on off; do
    run_one "$cfg" "$wl" "$img" 1 1
    run_one "$cfg" "$wl" "$img" 2 0
  done
done

# --------------------------------------------------- ISS lock-step / memory / determinism
echo "=== architectural checks (ISS lock-step, memory, on/off stream, determinism) ==="
for wl in $WORKLOADS; do
  img=${WL_IMAGE[$wl]}
  iwork=$WORK/$wl/iss
  mkdir -p "$iwork"
  "$ISS" "$img" --reset 0x200 --stop 0xf8 > "$iwork/ref.log" 2> "$iwork/ref.err"
  issrc=$?
  "$ISS" "$img" --reset 0x200 --stop 0xf8 --dump-mem "$iwork/ref.mem" > /dev/null 2>&1
  cond="0"; taken="0"
  bs=$(python3 "$HERE/perf_metrics.py" branch_stats "$img" "$iwork/ref.log")
  cond=$(sed -n 's/.*cond=\([0-9]*\).*/\1/p' <<<"$bs")
  taken=$(sed -n 's/.*taken=\([0-9]*\).*/\1/p' <<<"$bs")
  rvfi_ok=0; mem_ok=0; onoff=0
  onlog=$WORK/$wl/on_r1/rvfi.log; offlog=$WORK/$wl/off_r1/rvfi.log
  if [ "$issrc" = 0 ] && [ -f "$onlog" ] && [ -f "$offlog" ] && \
     python3 "$SCR1/sim/bpu_l2/l2_compare.py" "$onlog" "$iwork/ref.log" >/dev/null 2>&1 && \
     python3 "$SCR1/sim/bpu_l2/l2_compare.py" "$offlog" "$iwork/ref.log" >/dev/null 2>&1; then
    rvfi_ok=1
  fi
  if [ "$issrc" = 0 ] && [ -f "$iwork/ref.mem" ] && \
     python3 "$SCR1/sim/bpu_l2/mem_compare.py" "$WORK/$wl/on_r1/mem.dump" "$iwork/ref.mem" >/dev/null 2>&1 && \
     python3 "$SCR1/sim/bpu_l2/mem_compare.py" "$WORK/$wl/off_r1/mem.dump" "$iwork/ref.mem" >/dev/null 2>&1; then
    mem_ok=1
  fi
  if [ -f "$onlog" ] && [ -f "$offlog" ] && cmp -s "$onlog" "$offlog"; then onoff=1; fi
  echo "  $wl: ISS rc=$issrc rvfi_ok=$rvfi_ok mem_ok=$mem_ok on_off_stream_identical=$onoff cond=$cond taken=$taken"
  [ "$rvfi_ok" = 1 ] && [ "$mem_ok" = 1 ] && [ "$onoff" = 1 ] || fail=$((fail+1))
  for cfg in on off; do
    # determinism: compare all counters of run1 and run2
    det=1
    k1="$cfg|$wl|1"; k2="$cfg|$wl|2"
    [ "${RUN_CYC["$k1"]}" = "${RUN_CYC["$k2"]}" ] || det=0
    [ "${RUN_INS["$k1"]}" = "${RUN_INS["$k2"]}" ] || det=0
    [ "${RUN_BR["$k1"]}" = "${RUN_BR["$k2"]}" ] || det=0
    [ "${RUN_MIS["$k1"]}" = "${RUN_MIS["$k2"]}" ] || det=0
    [ "${RUN_MDIR["$k1"]}" = "${RUN_MDIR["$k2"]}" ] || det=0
    [ "${RUN_MIND["$k1"]}" = "${RUN_MIND["$k2"]}" ] || det=0
    [ "${RUN_MRET["$k1"]}" = "${RUN_MRET["$k2"]}" ] || det=0
    [ "${RUN_FEB["$k1"]}" = "${RUN_FEB["$k2"]}" ] || det=0
    [ "$det" = 1 ] || { echo "  $wl/$cfg: DETERMINISM FAIL"; fail=$((fail+1)); }
    sha=$(sha256sum "$img" | awk '{print $1}')
    k1="$cfg|$wl|1"; k2="$cfg|$wl|2"
    echo "$date_utc,$commit,$cfg,$(wl_cg_name "$wl"),1,${RUN_CYC["$k1"]},${RUN_INS["$k1"]},${RUN_BR["$k1"]},${RUN_MIS["$k1"]},${RUN_MDIR["$k1"]},${RUN_MIND["$k1"]},${RUN_MRET["$k1"]},${RUN_FEB["$k1"]},$cond,$taken,${RUN_PASS["$k1"]},$rvfi_ok,$mem_ok,$onoff,$sha" >> "$CSV"
    # keep run2 in CSV too (same counters; trace checks are run1-only)
    echo "$date_utc,$commit,$cfg,$(wl_cg_name "$wl"),2,${RUN_CYC["$k2"]},${RUN_INS["$k2"]},${RUN_BR["$k2"]},${RUN_MIS["$k2"]},${RUN_MDIR["$k2"]},${RUN_MIND["$k2"]},${RUN_MRET["$k2"]},${RUN_FEB["$k2"]},$cond,$taken,${RUN_PASS["$k2"]},$rvfi_ok,$mem_ok,$onoff,$sha" >> "$CSV"
  done
done

# -------------------------------------------------------------------- report
echo "=== summary ==="
python3 "$HERE/perf_metrics.py" report "$CSV" --out "$OUT/perf_summary.md" || fail=$((fail+1))
[ "$fail" = 0 ] || { echo "run_perf: FAILURES=$fail" >&2; exit 1; }
echo "run_perf: PASS (CSV: $CSV, summary: $OUT/perf_summary.md)"
