#!/usr/bin/env bash
# run_xsim_codecov.sh - reproducible xsim 2023.2 code-coverage flow (sbct).
#
# Builds the core UVM tb_top snapshot with Vivado xsim code coverage
# (--cc_type sbct: statement, branch, condition, toggle), runs the same
# default test set as scr1/tb/uvm/core/run_cov.sh (71 plain + 30 special =
# 101 runs on the 83-test COVLINE+COVTOG set; -a adds wl_stress = 102 runs), saves a separate coverage DB per
# test (xsim overwrites its one DB per snapshot), merges them with
# xcrg -merge_cc and writes HTML + CSV/JSON/Markdown summaries.
#
# Usage: run_xsim_codecov.sh [-o <out_dir>] [-w <work_dir>] [-n "<entry> ..."]
#                           [-a|--all] [--no-build]
#   -o  build/output dir (default: scr1/build/xsim_codecov)
#   -w  work dir for logs/DBs/report (default: <out_dir>/work)
#   -n  quoted list of plain tests or label=test:ARG1,ARG2 entries
#   -a  add the long wl_stress run (bpu_stress; needs TEST_TIMEOUT_NS=4000000)
#   --no-build    reuse an existing snapshot in OUT (commit-checked)
#
# Env: TESTS_DIR (default scr1/build/bpu_tests), PERF_TESTS_DIR (default
#      scr1/build/perf/tests), SKIP_TESTS="t1 t2", COV_EXTRA_RUNS="...",
#      XSIM_TIMEOUT (default 900 s), ALLOW_COMMIT_MISMATCH=1,
#      VIVADO_SETTINGS (default /home/toast/Vivado_2023/Vivado/2023.2/settings64.sh).
#
# Prerequisites (same as run_cov.sh, not built by this script):
#   scr1/sim/build_bpu_tests.sh -o <TESTS_DIR>
#   build p0*.S + bpu_stress.S into <PERF_TESTS_DIR> (see XSIM_COV_REPORT.md);
#   without the perf images the default list is smaller (no wl_* runs).
#
# xsim 2023.2 limitations: only sbct is available; FSM and MC/DC are not
# measured.  xcrg -cc_report text is unsupported; HTML is parsed by
# xsim_codecov_report.py.  Merging >=2 per-test DBs is required for a complete
# xcrg HTML report in this flow (single-DB xcrg 2023.2 hit a toggle-report
# segfault; files.html is still written, detail pages are not).
set -uo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
SCR1=$(cd "$HERE/.." && pwd)
: "${VIVADO_SETTINGS:=/home/toast/Vivado_2023/Vivado/2023.2/settings64.sh}"
# shellcheck disable=SC1090
source "$VIVADO_SETTINGS" >/dev/null 2>&1
export LC_ALL=C
XIL=${XILINX_VIVADO:-/home/toast/Vivado_2023/Vivado/2023.2}

OUT=${OUT:-$SCR1/build/xsim_codecov}
WORK=""
ONLY=""
NOBUILD=0
INCLUDE_STRESS=${STRESS:-0}
while [ $# -gt 0 ]; do
  case "$1" in
    -o|--out) OUT=$2; shift 2 ;;
    -w|--work) WORK=$2; shift 2 ;;
    -n|--tests) ONLY=$2; shift 2 ;;
    -a|--all) INCLUDE_STRESS=1; shift ;;
    --no-build) NOBUILD=1; shift ;;
    -h|--help) sed -n '2,33p' "$0"; exit 0 ;;
    *) echo "run_xsim_codecov: unknown arg $1" >&2; exit 2 ;;
  esac
done
OUT=$(mkdir -p "$OUT" && cd "$OUT" && pwd)
[ -n "$WORK" ] || WORK=$OUT/work
WORK=$(mkdir -p "$WORK" && cd "$WORK" && pwd)
case "$WORK" in /|"") echo "run_xsim_codecov: refusing WORK=$WORK" >&2; exit 2 ;; esac
TESTS_DIR=${TESTS_DIR:-$SCR1/build/bpu_tests}
PERF_TESTS_DIR=${PERF_TESTS_DIR:-$SCR1/build/perf/tests}
CORE=$SCR1/tb/uvm/core
REPORT_PY=$HERE/xsim_codecov_report.py
START_TS=$(date +%s)

build() {
  mkdir -p "$OUT"
  cd "$OUT"
  local t0 t1
  t0=$(date +%s)
  gcc -fPIC -shared -O2 -I"$XIL/data/xsim/include" -I"$SCR1/sim/rvfi_coverif" \
      -o libiss.so "$CORE/dpi_iss.c" "$SCR1/sim/rvfi_coverif/rv32_iss.c" \
      || { echo "run_xsim_codecov: libiss build failed" >&2; exit 2; }
  local files=()
  while read -r f; do files+=("$SCR1/src/$f"); done < <(cat "$SCR1/src/core.files" "$SCR1/src/ahb_top.files")
  files+=("$SCR1/src/core/pipeline/scr1_tracelog.sv"
          "$SCR1/tb/uvm/core/scr1_memory_tb_ahb.sv"
          "$SCR1/tb/uvm/core/prog_if.sv"
          "$SCR1/tb/uvm/core/rip_if.sv"
          "$SCR1/tb/uvm/bp/bp_ref_pkg.sv"
          "$SCR1/tb/uvm/bp/pred_if.sv"
          "$SCR1/tb/uvm/bp/bp_cov_pkg.sv"
          "$SCR1/tb/uvm/bp/bp_core_assertions.sv"
          "$SCR1/tb/uvm/bp/bp_pred_pkg.sv"
          "$SCR1/tb/uvm/core/bpu_uvm_pkg.sv"
          "$SCR1/tb/uvm/core/tb_top.sv"
          "$SCR1/sim/bpu_l2/rvfi_tap.sv")
  rm -rf xsim.dir xsim_cc xsim_cc_seed xsim.covdb
  xvlog -sv --relax -L uvm -d SCR1_CFG_RV32IMC_MAX -d SCR1_RVFI_TAP \
      -i "$SCR1/src/includes" -i "$SCR1/src/tb" -i "$CORE" -i "$SCR1/tb/uvm/bp" \
      "${files[@]}" > xvlog.log 2>&1 \
      || { echo "xvlog failed"; tail -15 xvlog.log; exit 2; }
  xelab -L uvm tb_top -s tb --sv_root "$OUT" --sv_lib libiss \
      --cc_type sbct --cc_dir "$OUT/xsim_cc" --cc_db tb > xelab.log 2>&1 \
      || { echo "xelab failed"; tail -20 xelab.log; exit 2; }
  [ -f "$OUT/xsim_cc/xsim.codeCov/tb/xsim.CCInfo" ] \
      || { echo "xelab did not create the code-coverage seed DB in $OUT/xsim_cc" >&2; exit 2; }
  # xsim updates the DB that xelab seeds in --cc_dir; reset to this seed before
  # every test so each saved DB is attributable to exactly one test.
  rm -rf "$OUT/xsim_cc_seed"
  mkdir -p "$OUT/xsim_cc_seed"
  cp -a "$OUT/xsim_cc/xsim.codeCov" "$OUT/xsim_cc_seed/xsim.codeCov"
  git -C "$SCR1" rev-parse HEAD > verification_commit.txt 2>/dev/null || echo unknown > verification_commit.txt
  t1=$(date +%s)
  cat > build_info.txt <<EOF
commit=$(cat verification_commit.txt)
cc_type=sbct
cc_dir=$OUT/xsim_cc
cc_db=tb
cc_seed=$OUT/xsim_cc_seed/xsim.codeCov
build_seconds=$((t1 - t0))
EOF
  echo "built: $OUT (xvlog+xelab $((t1 - t0))s)"
}

if [ "$NOBUILD" = 0 ]; then
  echo "=== build core with xsim code coverage (OUT=$OUT) ==="
  build
else
  [ -d "$OUT/xsim.dir" ] || { echo "run_xsim_codecov: no snapshot in $OUT (drop --no-build)" >&2; exit 2; }
  [ -f "$OUT/xsim_cc_seed/xsim.codeCov/tb/xsim.CCInfo" ] || { echo "run_xsim_codecov: no coverage seed in $OUT/xsim_cc_seed (rebuild)" >&2; exit 2; }
  [ -f "$OUT/build_info.txt" ] || { echo "run_xsim_codecov: --no-build requires $OUT/build_info.txt (rebuild)" >&2; exit 2; }
  bi_cc_dir=$(sed -n 's/^cc_dir=//p' "$OUT/build_info.txt" | head -1)
  if [ "$bi_cc_dir" != "$OUT/xsim_cc" ]; then
    echo "run_xsim_codecov: --no-build reuse is not portable: build_info.txt cc_dir=$bi_cc_dir != $OUT/xsim_cc (xelab bakes cc_dir into the snapshot; rebuild in this OUT)" >&2
    exit 2
  fi
  echo "reusing build in $OUT"
fi
build_commit=$(cat "$OUT/verification_commit.txt" 2>/dev/null || echo unknown)
head_commit=$(git -C "$SCR1" rev-parse HEAD 2>/dev/null || echo unknown)
if [ "$build_commit" != "$head_commit" ] && [ "${ALLOW_COMMIT_MISMATCH:-0}" != "1" ]; then
  echo "run_xsim_codecov: build commit ${build_commit:0:7} != HEAD ${head_commit:0:7}; rebuild (ALLOW_COMMIT_MISMATCH=1 bypasses)" >&2
  exit 2
fi
head_commit_for_meta=$head_commit

mkdir -p "$WORK/logs" "$WORK/db" "$WORK/report" "$WORK/merged" "$WORK/tests"
rm -rf "$WORK/logs"/* "$WORK/db"/* "$WORK/report"/* "$WORK/merged"/* \
       "$WORK/covdbs.list" "$WORK/tests.list" "$WORK/timings.tsv" "$WORK/run_meta.json"
: > "$WORK/covdbs.list"
: > "$WORK/tests.list"
: > "$WORK/timings.tsv"

# ---- Test list: same rules as scr1/tb/uvm/core/run_cov.sh (fixed baseline
# f4f4864): 55 plain + 22 special = 77 runs by default.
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
  "bpu_overlap_rvi_imemwait0=bpu_overlap_rvi:IMEM_STALL=00000000"
  "bpu_ras_early_trained_mid=bpu_ras_early_trained:MID_RESET_AT_CYCLE=11,MID_RESET_LEN=4"
  "bpu_irq_reset_pending_mid=bpu_irq_reset_pending:MID_RESET_AT_CYCLE=700,MID_RESET_LEN=4"
  "bpu_irq_reset_pending_late=bpu_irq_reset_pending:LATE_RESET_AT_END"
  # COVLINE trap/error specials (kept in sync with run_cov.sh): multi-trap/TDU/error
  # tests need +SB_FULL_TRAPS; the AHB error tests also need the error range in the
  # TB plusargs and the DPI ISS environment (exported below before xsim starts).
  "bpu_tdu_trigger=bpu_tdu_trigger:SB_FULL_TRAPS"
  "bpu_tdu_dtrigger=bpu_tdu_dtrigger:SB_FULL_TRAPS"
  "bpu_illegal_csr=bpu_illegal_csr:SB_FULL_TRAPS"
  "bpu_imem_err=bpu_imem_err:SB_FULL_TRAPS,IMEM_ERR_LO=9000,IMEM_ERR_HI=9004"
  "bpu_dmem_err=bpu_dmem_err:SB_FULL_TRAPS,DMEM_ERR_LO=9000,DMEM_ERR_HI=9004"
)
PLAIN_ALSO=" bpu_safe bpu_ras bpu_reset_trained bpu_reset_steered bpu_fencei bpu_overlap_rvi bpu_ras_early_trained bpu_irq_reset_pending "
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

if [ -n "$ONLY" ]; then
  names=$ONLY
else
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

# ---- Run tests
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
  log="$WORK/logs/$label.log"
  if [ ! -f "$hex" ]; then
    echo "run_xsim_codecov: missing $TESTS_DIR/$test.hex (or in $PERF_TESTS_DIR)" >&2
    fail=$((fail+1)); failed="$failed $label"
    printf '%s\t0\tmissing\tFAIL\n' "$label" >> "$WORK/timings.tsv"
    continue
  fi
  # xsim keeps one code-coverage DB per snapshot and overwrites it; isolate it
  # by deleting before each run and copying immediately after the run.
  rm -rf "$OUT/xsim_cc/xsim.codeCov" "$OUT/xsim.covdb"
  cp -a "$OUT/xsim_cc_seed/xsim.codeCov" "$OUT/xsim_cc/xsim.codeCov"
  seed_md5=$(md5sum "$OUT/xsim_cc_seed/xsim.codeCov/tb/xsim.CCInfo" 2>/dev/null | awk '{print $1}')
  cp "$hex" "$OUT/prog.hex"
  local_args=()
  err_env=()
  has_test=0
  for a in $args; do
    local_args+=(--testplusarg "$a")
    case "$a" in
      UVM_TESTNAME=*) has_test=1 ;;
      IMEM_ERR_LO=*|IMEM_ERR_HI=*|DMEM_ERR_LO=*|DMEM_ERR_HI=*) err_env+=("$a") ;;
    esac
  done
  test_arg=()
  [ "$has_test" = 1 ] || test_arg=(--testplusarg "UVM_TESTNAME=bpu_l2_test")
  t0=$(date +%s)
  (
    cd "$OUT" || exit 2
    env "${err_env[@]}" timeout "${XSIM_TIMEOUT:-900}" xsim tb -R \
      --testplusarg "PROG=prog.hex" --testplusarg "PRELOAD" \
      "${local_args[@]}" --testplusarg "BPU_COV_VERBOSE" "${test_arg[@]}" \
      > "$log" 2>&1
  )
  rc=$?
  t1=$(date +%s)
  elapsed=$((t1 - t0))
  bad=0
  [ "$rc" = 0 ] || bad=1
  grep -Eq '^BPU_SVA_SUMMARY .*failures=[1-9]' "$log" && bad=1
  grep -Eq '^UVM_ERROR *: *[1-9]' "$log" && bad=1
  grep -Eq '^UVM_FATAL *: *[1-9]' "$log" && bad=1
  [ -f "$OUT/xsim_cc/xsim.codeCov/tb/xsim.CCInfo" ] || bad=1
  run_md5=$(md5sum "$OUT/xsim_cc/xsim.codeCov/tb/xsim.CCInfo" 2>/dev/null | awk '{print $1}')
  if [ -z "$run_md5" ] || [ "$run_md5" = "$seed_md5" ]; then
    bad=1
    echo "CODECOV RUN: $label coverage DB was not updated (seed md5 $seed_md5, run md5 ${run_md5:-none}); snapshot/cc_dir mismatch?" >&2
  fi
  if [ "$bad" != 0 ]; then
    echo "CODECOV RUN FAIL $label rc=$rc ($( [ -f "$OUT/xsim_cc/xsim.codeCov/tb/xsim.CCInfo" ] && echo 'db present' || echo 'no db'))"
    fail=$((fail+1)); failed="$failed $label"
    printf '%s\t%s\t%s\tFAIL\n' "$label" "$elapsed" "$rc" >> "$WORK/timings.tsv"
  else
    mkdir -p "$WORK/db/$label/xsim.codeCov"
    cp -a "$OUT/xsim_cc/xsim.codeCov/tb" "$WORK/db/$label/xsim.codeCov/tb"
    echo "$WORK/db/$label" >> "$WORK/covdbs.list"
    pass=$((pass+1))
    perf=$(grep -E '^BPU_SVA_PERF' "$log" | tail -1 | sed 's/^BPU_SVA_PERF //')
    echo "CODECOV RUN PASS $label (${elapsed}s)${perf:+: $perf}"
    printf '%s\t%s\t%s\tPASS\n' "$label" "$elapsed" "$rc" >> "$WORK/timings.tsv"
  fi
done
planned=$(wc -l < "$WORK/tests.list")
echo "CODECOV RUN summary: $pass passed, $fail failed${failed:+ (failed:$failed)}"
echo "tests run: $planned (list: $WORK/tests.list)"

if [ "$pass" = 0 ]; then
  echo "run_xsim_codecov: no passing tests, nothing to merge" >&2
  exit 1
fi

# ---- Merge per-test DBs and generate HTML + machine-readable summaries
ccargs=()
while IFS= read -r d; do
  [ -n "$d" ] && ccargs+=(-cc_dir "$d" -cc_db tb)
done < "$WORK/covdbs.list"
(
  cd "$WORK" || exit 2
  xcrg -merge_cc "${ccargs[@]}" -cc_merge_dir "$WORK/merged" -cc_merge_db merged \
       -cc_report "$WORK/report" -log "$WORK/xcrg.log"
) > "$WORK/xcrg.stdout.log" 2>&1
xcrg_rc=$?
if [ "$xcrg_rc" != 0 ] || [ ! -f "$WORK/report/files.html" ]; then
  echo "run_xsim_codecov: xcrg merge/report failed rc=$xcrg_rc (see $WORK/xcrg.log, $WORK/xcrg.stdout.log)" >&2
  tail -15 "$WORK/xcrg.stdout.log" >&2 || true
  [ -f "$WORK/report/files.html" ] || exit 2
fi
if [ "$xcrg_rc" != 0 ]; then
  echo "run_xsim_codecov: warning: xcrg returned $xcrg_rc but report/files.html exists; parsing available pages" >&2
fi
if [ ! -f "$WORK/merged/xsim.codeCov/merged/xsim.CCInfo" ]; then
  echo "run_xsim_codecov: merged DB missing" >&2
  exit 2
fi

end_ts=$(date +%s)
cat > "$WORK/run_meta.json" <<EOF
{
  "commit": "${head_commit_for_meta:-unknown}",
  "cc_type": "sbct",
  "xcrg_rc": ${xcrg_rc},
  "planned": ${planned},
  "passed": ${pass},
  "failed": ${fail},
  "elapsed_seconds": $((end_ts - START_TS)),
  "tests_list": "$WORK/tests.list"
}
EOF
python3 "$REPORT_PY" "$WORK/report" --scr1 "$SCR1" --meta "$WORK/run_meta.json" \
  > "$WORK/report/codecov_summary.txt" || { echo "summary parser failed" >&2; exit 2; }
cat "$WORK/report/codecov_summary.txt"
echo "HTML report:    $WORK/report/dashboard.html"
echo "summary CSV:    $WORK/report/codecov_summary.csv"
echo "per-file CSV:   $WORK/report/codecov_files.csv"
echo "summary JSON:   $WORK/report/codecov_summary.json"
echo "summary MD:     $WORK/report/codecov_summary.md"
echo "merged DB:      $WORK/merged/xsim.codeCov/merged/xsim.CCInfo"
echo "run metadata:   $WORK/run_meta.json"

[ "$fail" = 0 ] && [ "$xcrg_rc" = 0 ]
