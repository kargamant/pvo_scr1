#!/usr/bin/env bash
# run_cov.sh - core UVM coverage regression + xcrg merge (M2/M6 support).
#
# Default test set: every scr1/build/bpu_tests/*.hex EXCEPT bpu_stress. When the
# M5 performance images exist ($PERF_TESTS_DIR, default scr1/build/perf/tests,
# built by scr1/sim/run_perf.sh) the six fast CG-10 benchmark runs (P01-P05,
# lfsr) are added automatically; -a / --all (or STRESS=1) also adds the long
# bpu_stress run (needs TEST_TIMEOUT_NS=4000000; it times out at the 500 us
# default, so it is covered here with a 4 ms timeout; the six fast runs pass
# TEST_TIMEOUT_NS=900000/1200000). SKIP_TESTS="t1 t2" skips
# named tests. Some tests run with per-test plusargs (wait-state, mid-run reset,
# DUT-only trap tail, BPU-off base cycles); entries are "label=test:ARG1,ARG2"
# (default special runs are appended automatically when their hex exists;
# COV_EXTRA_RUNS adds more).
#
# Each run keeps its own log and xsim.covdb; xcrg merges them and writes
# $WORK/report/xcrg_func_cov_report.txt. The script prints and saves the exact
# merged per-CG *bin* coverage (Expected/Covered from the xcrg CP/cross tables)
# alongside the xcrg CP/cross "Coverage Score" (an average over CP/cross items,
# NOT a bin fraction).
#
# Usage: run_cov.sh [-o <out_dir>] [-w <work_dir>] [-n "<entry> ..."] [-a|--all] [--no-build]
#   -o  build/output dir (default: scr1/build/uvm_cov)
#   -w  work dir for logs/covdbs/report (default: <out_dir>/cov_work)
#   -n  quoted list of tests/entries (default: all bpu_tests/*.hex except stress)
#   -a  include bpu_stress in the default set (expect a timeout FAIL)
#   --no-build  reuse an existing build (must be commit-bound and current)
# Env: ALLOW_COMMIT_MISMATCH=1 forwarded to run.sh; TESTS_DIR overrides hex dir;
#      SKIP_TESTS="name ..." excluded tests; COV_EXTRA_RUNS="label=test:args ...".
set -uo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
SCR1=$(cd "$HERE/../../.." && pwd)
: "${VIVADO_SETTINGS:=/home/toast/Vivado_2023/Vivado/2023.2/settings64.sh}"
# shellcheck disable=SC1090
source "$VIVADO_SETTINGS" >/dev/null 2>&1
OUT=${OUT:-$SCR1/build/uvm_cov}
WORK=""
ONLY=""
NOBUILD=0
INCLUDE_STRESS=${STRESS:-0}
while [ $# -gt 0 ]; do
  case "$1" in
    -o) OUT=$2; shift 2 ;;
    -w) WORK=$2; shift 2 ;;
    -n) ONLY=$2; shift 2 ;;
    -a|--all) INCLUDE_STRESS=1; shift ;;
    --no-build) NOBUILD=1; shift ;;
    *) echo "run_cov: unknown arg $1" >&2; exit 2 ;;
  esac
done
OUT=$(mkdir -p "$OUT" && cd "$OUT" && pwd)
[ -n "$WORK" ] || WORK=$OUT/cov_work
WORK=$(mkdir -p "$WORK" && cd "$WORK" && pwd)
TESTS_DIR=${TESTS_DIR:-$SCR1/build/bpu_tests}
PERF_TESTS_DIR=${PERF_TESTS_DIR:-$SCR1/build/perf/tests}

if [ "$NOBUILD" = 0 ]; then
  echo "=== build core (OUT=$OUT) ==="
  OUT=$OUT "$HERE/run.sh" build || exit 2
fi

# Tests that need extra plusargs (replacing their plain run).
SPECIALS=(
  "bpu_ras_dmemwait=bpu_ras:DMEM_STALL=1"
  "bpu_ras_imemwait=bpu_ras:IMEM_STALL=55555555"
  "bpu_ras_imem_dmemwait=bpu_ras:IMEM_STALL=55555555,DMEM_STALL=1"
  "bpu_reset_trained_mid=bpu_reset_trained:MID_RESET_AT_CYCLE=100,MID_RESET_LEN=4"
  "bpu_reset_steered_mid=bpu_reset_steered:MID_RESET_AT_CYCLE=80,MID_RESET_LEN=4"
  "bpu_reset_early=bpu_safe:MID_RESET_AT_CYCLE=8,MID_RESET_LEN=4"
  "bpu_reset_midclean=bpu_safe:MID_RESET_AT_CYCLE=20,MID_RESET_LEN=4"
  "bpu_trap_misalign_t2=bpu_trap_misalign_t2:SB_ALLOW_DUT_TRAP"
  "bpu_trap_misalign_other=bpu_trap_misalign_other:SB_ALLOW_DUT_TRAP"
  "bpu_trap_store_misalign=bpu_trap_store_misalign:SB_ALLOW_DUT_TRAP"
  "bpu_late_trained=bpu_fencei:LATE_RESET_AT_END"
  "bpu_late_steered=bpu_safe:LATE_RESET_AT_END"
  # D-01/OI-11 follow-up (CG-08 x_occ_high q0|h1): with the fixed entered_high
  # redirect contract, q0|h1 requires a redirect to a halfword target without a
  # same-cycle imem handshake + sampling in an I-side wait; IMEM_STALL=00000000
  # (wait on every request) gives hit=5 on bpu_overlap_rvi (0 on baseline-like
  # wait phases).  Additional run: the plain bpu_overlap_rvi run is kept.
  "bpu_overlap_rvi_imemwait0=bpu_overlap_rvi:IMEM_STALL=00000000"
  # T-3 no-crt reset-vector test: first instruction at 0x200 is a call; mid-run reset
  # in the head-consume -> retire window (cycle 11) for CG-11 warm x mid x trained.
  "bpu_ras_early_trained_mid=bpu_ras_early_trained:MID_RESET_AT_CYCLE=11,MID_RESET_LEN=4"
  # C31F pending-IRQ mid/late reset (bpu_irq_reset_pending; plain run kept via PLAIN_ALSO).
  "bpu_irq_reset_pending_mid=bpu_irq_reset_pending:MID_RESET_AT_CYCLE=700,MID_RESET_LEN=4"
  "bpu_irq_reset_pending_late=bpu_irq_reset_pending:LATE_RESET_AT_END"
  # COVLINE trap/error tests (multi-trap / TDU / AHB error): the default envelope
  # scoreboard stops at the first reference trap, so these run with +SB_FULL_TRAPS
  # (whole trap/handler/mret stream compared).  The two AHB-error tests also need
  # the same error range in the TB (+IMEM_ERR_LO/HI or +DMEM_ERR_LO/HI plusargs)
  # and in the DPI ISS (IMEM_ERR_LO/HI / DMEM_ERR_LO/HI environment variables; the
  # run loop below exports them for xsim).  They are special-only: no plain run.
  "bpu_tdu_trigger=bpu_tdu_trigger:SB_FULL_TRAPS"
  "bpu_tdu_dtrigger=bpu_tdu_dtrigger:SB_FULL_TRAPS"
  "bpu_illegal_csr=bpu_illegal_csr:SB_FULL_TRAPS"
  "bpu_imem_err=bpu_imem_err:SB_FULL_TRAPS,IMEM_ERR_LO=9000,IMEM_ERR_HI=9004"
  "bpu_dmem_err=bpu_dmem_err:SB_FULL_TRAPS,DMEM_ERR_LO=9000,DMEM_ERR_HI=9004"
)
# Tests whose hex is also run in the plain loop (the special entry is an ADDITIONAL
# run, not a replacement).  Negative misaligned tests need +SB_ALLOW_DUT_TRAP and so
# are special-only.
PLAIN_ALSO=" bpu_safe bpu_ras bpu_reset_trained bpu_reset_steered bpu_fencei bpu_overlap_rvi bpu_ras_early_trained bpu_irq_reset_pending "

# CG-10 benchmark runs (M5 P01-P05/lfsr/stress): real benchmark images with
# +BPU_WORKLOAD=<name> and +BPU_BASE_CYCLES=<BPU-off cycles> from
# bpd_docs/performance.md section 4 (Verilator BPU-off L2 baseline; the core UVM
# counters are +1 cycle, delta changes by <0.01%). The six fast ones are added
# automatically when the images exist; stress is added by -a/--all/STRESS=1.
# Every benchmark needs an explicit TEST_TIMEOUT_NS: the core UVM default
# watchdog is 500 us = 50000 cycles, while sort (59509) and lfsr (52092) exceed
# it; use 1200000 for sort/lfsr (2x margin) and 900000 for the rest.
BENCH_RUNS=(
  "wl_loops=p01_loops:BPU_WORKLOAD=loops,BPU_BASE_CYCLES=44250,TEST_TIMEOUT_NS=900000"
  "wl_pattern=p02_pattern:BPU_WORKLOAD=pattern,BPU_BASE_CYCLES=32480,TEST_TIMEOUT_NS=900000"
  "wl_callret=p03_callret:BPU_WORKLOAD=callret,BPU_BASE_CYCLES=44764,TEST_TIMEOUT_NS=900000"
  "wl_sort=p04_sort:BPU_WORKLOAD=sort,BPU_BASE_CYCLES=73889,TEST_TIMEOUT_NS=1200000"
  "wl_lfsr=p05_lfsr:BPU_WORKLOAD=lfsr,BPU_BASE_CYCLES=61152,TEST_TIMEOUT_NS=1200000"
  "wl_mix=p05_mix:BPU_WORKLOAD=mix,BPU_BASE_CYCLES=30842,TEST_TIMEOUT_NS=900000"
)
BENCH_STRESS="wl_stress=bpu_stress:BPU_WORKLOAD=stress,BPU_BASE_CYCLES=482604,TEST_TIMEOUT_NS=4000000"
BENCH_TESTS=" p01_loops p02_pattern p03_callret p04_sort p05_lfsr p05_mix bpu_stress "
# Real BPU-off baseline cycles for three default ("isa"-labelled) runs, measured
# with the BPU-off core UVM build (build-local src copy, BPU enables undefined as
# in run_perf.sh P08): bpu_rvc_loop 48107, bpu_alias_loop 354, bpu_misfetch 121.
# They add the isa x delta crosses / middle delta bins; no extra runs (the plain
# run is replaced by the same run with +BPU_BASE_CYCLES).
ISA_BENCH_BASE=(
  "bpu_rvc_loop=bpu_rvc_loop:BPU_BASE_CYCLES=48107"
  "bpu_alias_loop=bpu_alias_loop:BPU_BASE_CYCLES=354"
  "bpu_misfetch=bpu_misfetch:BPU_BASE_CYCLES=121"
)
if [ -f "$PERF_TESTS_DIR/p01_loops.hex" ] || [ -f "$TESTS_DIR/p01_loops.hex" ]; then
  SPECIALS+=("${BENCH_RUNS[@]}")
fi
if [ "$INCLUDE_STRESS" = 1 ]; then
  SPECIALS+=("$BENCH_STRESS")
fi
for s in "${ISA_BENCH_BASE[@]}"; do
  t=${s#*=}; t=${t%%:*}
  [ -f "$TESTS_DIR/$t.hex" ] && SPECIALS+=("$s")
done
SPECIAL_TESTS=""
for s in "${SPECIALS[@]}"; do
  t=${s#*=}; t=${t%%:*}
  case "$PLAIN_ALSO" in *" $t "*) continue ;; esac
  { [ -f "$TESTS_DIR/$t.hex" ] || [ -f "$PERF_TESTS_DIR/$t.hex" ]; } && SPECIAL_TESTS="$SPECIAL_TESTS $t"
done
for s in ${COV_EXTRA_RUNS:-}; do SPECIALS+=("$s"); done

if [ -n "$ONLY" ]; then names=$ONLY; else
  names=""
  for f in "$TESTS_DIR"/*.hex; do
    [ -f "$f" ] || continue
    t=$(basename "$f" .hex)
    case " $SPECIAL_TESTS " in *" $t "*) continue ;; esac
    case "$BENCH_TESTS" in *" $t "*) continue ;; esac
    names="$names $t"
  done
  for s in "${SPECIALS[@]}"; do
    t=${s#*=}; t=${t%%:*}
    { [ -f "$TESTS_DIR/$t.hex" ] || [ -f "$PERF_TESTS_DIR/$t.hex" ]; } && names="$names $s"
  done
fi
# Apply SKIP_TESTS (matches the plain test name or the label).
if [ -n "${SKIP_TESTS:-}" ]; then
  kept=""
  for e in $names; do
    lbl=${e%%=*}; t=${e#*=}; t=${t%%:*}
    skip=0
    for sk in $SKIP_TESTS; do
      [ "$sk" = "$lbl" ] || [ "$sk" = "$t" ] && skip=1
    done
    [ "$skip" = 0 ] && kept="$kept $e"
  done
  names=$kept
fi

mkdir -p "$WORK/logs" "$WORK/db" "$WORK/report"
rm -rf "$WORK/db"/* "$WORK/report"/* "$WORK/logs"/* "$WORK/covdbs.list" "$WORK/tests.list"
: > "$WORK/covdbs.list"
: > "$WORK/tests.list"
pass=0; fail=0; failed=""
for e in $names; do
  label=${e%%=*}
  rest=${e#*=}
  test=$(printf '%s' "$rest" | cut -d: -f1)
  args=""
  case "$rest" in *:*) args=${rest#*:} ;; esac
  args=$(printf '%s' "$args" | tr ',' ' ')
  echo "$label $test $args" >> "$WORK/tests.list"
  hex="$TESTS_DIR/$test.hex"
  [ -f "$hex" ] || hex="$PERF_TESTS_DIR/$test.hex"
  if [ ! -f "$hex" ]; then echo "run_cov: missing $TESTS_DIR/$test.hex (or in $PERF_TESTS_DIR)" >&2; fail=$((fail+1)); failed="$failed $label"; continue; fi
  rm -rf "$OUT/xsim.covdb"
  # AHB error injection: +IMEM_ERR_LO/HI, +DMEM_ERR_LO/HI are passed to the TB as
  # plusargs (via run.sh) and must also be visible in the environment of xsim for
  # the DPI ISS (dpi_iss.c reads the same variables).  Only special entries that
  # name them get the env; all other runs inherit none.
  err_env=()
  for a in $args; do
    case "$a" in
      IMEM_ERR_LO=*|IMEM_ERR_HI=*|DMEM_ERR_LO=*|DMEM_ERR_HI=*) err_env+=("$a") ;;
    esac
  done
  # shellcheck disable=SC2086
  OUT=$OUT timeout 900 env "${err_env[@]}" "$HERE/run.sh" run "$hex" PRELOAD $args BPU_COV_VERBOSE > "$WORK/logs/$label.log" 2>&1
  rc=$?
  if [ "$rc" != 0 ] || [ ! -d "$OUT/xsim.covdb" ]; then
    echo "COV RUN FAIL $label rc=$rc $( [ -d "$OUT/xsim.covdb" ] || echo '(no covdb)')"
    fail=$((fail+1)); failed="$failed $label"
  else
    mkdir -p "$WORK/db/$label"
    cp -a "$OUT/xsim.covdb" "$WORK/db/$label/xsim.covdb"
    echo "$WORK/db/$label" >> "$WORK/covdbs.list"
    pass=$((pass+1))
    echo "COV RUN PASS $label: $(grep -E 'BPU_COV_SUMMARY' "$WORK/logs/$label.log" | sed 's/.*BPU_COV_SUMMARY //')"
  fi
done
echo "COV RUN summary: $pass passed, $fail failed${failed:+ (failed:$failed)}"
echo "tests run: $(wc -l < "$WORK/tests.list") (list: $WORK/tests.list)"

if [ "$pass" = 0 ]; then exit 1; fi

# Merge all per-test functional coverage DBs (xcrg writes merged DB under -merge_dir).
( cd "$WORK" && xcrg -file "$WORK/covdbs.list" -report_format text \
    -merge_dir "$WORK/merged" -merge_db_name merged \
    -report_dir "$WORK/report" -log "$WORK/xcrg.log" >/dev/null 2>&1 )
xrcg_rc=$?
if [ "$xrcg_rc" != 0 ] || [ ! -f "$WORK/report/xcrg_func_cov_report.txt" ]; then
  echo "run_cov: xcrg merge failed rc=$xrcg_rc (see $WORK/xcrg.log)" >&2
  exit 2
fi
REPORT=$WORK/report/xcrg_func_cov_report.txt
echo "=== merged functional coverage (xcrg, $pass tests) ==="
grep -E "^ *(Number of Tests|Coverage Score|Total no of Cover Groups|Total no of Instances)" "$REPORT" | sed 's/^ *//'
echo "--- per covergroup (merged): bins from xcrg Expected/Covered; score = CP/cross average ---"
python3 - "$REPORT" "$WORK/report/cov_summary.txt" <<'PY'
import re,sys
rep,outp=sys.argv[1],sys.argv[2]
lines=open(rep).read().splitlines()
cg=None
bins={}; score={}
for l in lines:
    m=re.match(r'^ *bp_cov_pkg::bp_pred_cov::(cg_\w+) *, *([0-9.]+) *,',l)
    if m: score[m.group(1)]=float(m.group(2)); continue
    m=re.match(r'^ *Instance cov\.(cg_\w+) (Cover|Cross) Point Details',l)
    if m: cg=m.group(1); continue
    if cg:
        f=[x.strip() for x in l.split(',')]
        if len(f)>=5 and f[1].startswith('cg_') and f[2].isdigit() and f[4].isdigit():
            e,c=int(f[2]),int(f[4]); bins.setdefault(cg,[0,0])
            bins[cg][0]+=e; bins[cg][1]+=c
print(f"{'CG':<22}{'covered/total':>15}{'bin%':>8}{'score%':>9}")
out=[]; tot=0; cov=0
for cg in sorted(bins):
    e,c=bins[cg]; tot+=e; cov+=c
    pct=100.0*c/e if e else 0.0
    row=f"{cg:<22}{c:>7}/{e:<7}{pct:>7.2f}{score.get(cg,0.0):>9.2f}"
    print(row); out.append(row)
row=f"{'TOTAL':<22}{cov:>7}/{tot:<7}{100.0*cov/tot:>7.2f}{'':>9}"
print(row); out.append(row)
open(outp,'w').write('\n'.join(out)+'\n')
PY
echo "merged report: $REPORT"
echo "bin summary:   $WORK/report/cov_summary.txt"
[ "$fail" = 0 ]
