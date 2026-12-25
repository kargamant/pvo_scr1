#!/usr/bin/env bash
# run_codecov.sh - M6 code-coverage flow (plan §5.3/§12.1 M6) using Verilator 5.055
# native coverage (line / toggle / branch / FSM; expression coverage optional).
#
# What it does (all results are real runs; repository RTL is never modified):
#   1. Builds the L2 lock-step testbench (sim/bpu_l2/build_l2.sh flags) from the
#      committed scr1/src with Verilator coverage instrumentation:
#        --coverage-line --coverage-toggle --coverage-branch --coverage-fsm
#      (add --coverage-expr when CODECOV_EXPR=1; --coverage-fsm is not usable, see
#      note below).
#   2. Runs every test through the strict L2 gate (run_l2.sh: full-trap ISS retire
#      stream compare, final memory compare, TB PASS, timeout). The simulator writes
#      coverage.dat in the build dir; it is moved to <WORK>/cov/<test>.dat after every
#      test so each test contributes a separate database (all BPU tests in
#      TESTS_DIR: 83; ISA tests can be added with --with-isa, 56 ISA tests ->
#      139-test L2 set).
#   2b. Wait-state coverage runs (COV_WAIT=1, default): the same L2 gate is re-run
#      on a small minimal BPU subset with IMEM_PATTERN wait states enabled
#      (COV_WAIT_PATTERNS default "FFFFFFF0 00000000"; COV_WAIT_TESTS default
#      "bpu_wfi_halt bpu_imem_err"). Dat files are stored as
#      <test>__imem<pattern>.dat and merged into the same database, so the
#      default 139-test L2 results are preserved and the wait-state runs add the
#      IFU discard / queue-stop coverage that needs non-zero I-side wait states.
#      COV_WAIT=0 disables these extra runs (then only the default set is run).
#   3. Merges databases with verilator_coverage (--write, --write-info, --annotate,
#      --report) into <WORK>/merged.dat, coverage.info, annotate/ and writes a
#      per-file summary (line/toggle/branch/FSM) + uncovered-line list by parsing
#      the merged database (sim/codecov_report.py).
#
# Usage: run_codecov.sh [-o <out_dir>] [-n "<test> ..."] [-t <test_dir>]
#                       [--with-isa] [--no-build] [--no-run]
#   -o OUT     output/build dir (default: scr1/build/codecov)
#   -n NAMES   space-separated test names (default: all *.hex in TESTS_DIR)
#   -t DIR     BPU test dir (default: scr1/build/bpu_tests)
#   --with-isa also run scr1/build/isa_tests (56 ISA tests) in the same database
#   --no-build reuse an existing instrumented binary under OUT
#   --no-run   only (re)merge existing <WORK>/cov/*.dat and regenerate reports
# Env: VERILATOR, RISCV_GCC, RISCV_OBJCOPY, CODECOV_EXPR=0 disables --coverage-expr
#      (enabled by default), CODECOV_FLAGS (override),
#      KEEP_COV=1 keeps per-test .dat files,
#      COV_WAIT=1 (default; 0 disables) enables the wait-state coverage runs,
#      COV_WAIT_PATTERNS="<hex> ..." IMEM_PATTERN values (default "FFFFFFF0 00000000"),
#      COV_WAIT_TESTS="<name> ...|all" BPU tests for those runs
#      (default "bpu_wfi_halt bpu_imem_err"; missing tests are skipped).
# Exit code: 0 only if every executed test passes the L2 gate and reports are built.
set -uo pipefail

HERE=$(cd "$(dirname "$0")" && pwd)
SCR1=$(cd "$HERE/.." && pwd)

if [ -z "${VERILATOR:-}" ]; then
  if [ -x /home/toast/pvo_scr1/repo/verilator-install/bin/verilator ]; then
    VERILATOR=/home/toast/pvo_scr1/repo/verilator-install/bin/verilator
  elif command -v verilator >/dev/null 2>&1; then VERILATOR=verilator
  else echo "run_codecov: verilator not found" >&2; exit 2; fi
fi
VCOV=$(dirname "$VERILATOR")/verilator_coverage
[ -x "$VCOV" ] || VCOV=$(command -v verilator_coverage || true)
[ -x "$VCOV" ] || { echo "run_codecov: verilator_coverage not found" >&2; exit 2; }

OUT=$SCR1/build/codecov
WORK=""
ONLY=""
TESTS_DIR=${TESTS_DIR:-$SCR1/build/bpu_tests}
ISA_DIR=${ISA_DIR:-$SCR1/build/isa_tests}
WITH_ISA=0
NOBUILD=0
NORUN=0
COV_WAIT=${COV_WAIT:-1}
COV_WAIT_PATTERNS=${COV_WAIT_PATTERNS:-"FFFFFFF0 00000000"}
COV_WAIT_TESTS=${COV_WAIT_TESTS:-"bpu_wfi_halt bpu_imem_err"}
while [ $# -gt 0 ]; do
  case "$1" in
    -o) OUT=$2; shift 2 ;;
    -w) WORK=$2; shift 2 ;;
    -n) ONLY=$2; shift 2 ;;
    -t) TESTS_DIR=$2; shift 2 ;;
    --with-isa) WITH_ISA=1; shift ;;
    --no-build) NOBUILD=1; shift ;;
    --no-run) NORUN=1; shift ;;
    *) echo "run_codecov: unknown arg $1" >&2; exit 2 ;;
  esac
done
mkdir -p "$OUT"; OUT=$(cd "$OUT" && pwd)
[ -n "$WORK" ] || WORK=$OUT/work
mkdir -p "$WORK"; WORK=$(cd "$WORK" && pwd)
COV_DIR=$WORK/cov; mkdir -p "$COV_DIR"
GIT_COMMIT=$(git -C "$SCR1" rev-parse HEAD 2>/dev/null || echo unknown)

# NOTE: --coverage-fsm is NOT usable with this design on Verilator 5.055: it hits an
# internal error "toUQuad with 4-state 1'bx" at scr1_memory_tb_ahb.sv:55 during
# elaboration. --coverage-line/--coverage-toggle/--coverage-branch (and --coverage-expr)
# elaborate and run cleanly.
COV_FLAGS=${CODECOV_FLAGS:-"--coverage-line --coverage-toggle --coverage-branch"}
if [ "${CODECOV_EXPR:-1}" = "1" ]; then COV_FLAGS="$COV_FLAGS --coverage-expr"; fi

# ------------------------------------------------------------------- build
build_cov() {
  rm -rf "$OUT/verilator"
  {
    for f in $(cat "$SCR1/src/core.files") $(cat "$SCR1/src/ahb_top.files"); do
      echo "$SCR1/src/$f"
    done
    echo "$SCR1/src/core/pipeline/scr1_tracelog.sv"
    echo "$SCR1/tb/uvm/core/scr1_memory_tb_ahb.sv"
    echo "$SCR1/sim/bpu_l2/tb_l2.sv"
    echo "$SCR1/sim/bpu_l2/rvfi_tap.sv"
  } > "$OUT/files.f"
  echo "=== build instrumented L2 (OUT=$OUT) ==="
  echo "coverage flags: $COV_FLAGS"
  if ! ( cd "$OUT" && "$VERILATOR" -cc -sv +1800-2017ext+sv -Wno-fatal --no-timing \
      --top-module scr1_top_tb_ahb \
      -DSCR1_TRGT_SIMULATION -DSCR1_CFG_RV32IMC_MAX -DSCR1_RVFI_TAP -DSCR1_BP_PROFILE \
      $COV_FLAGS \
      --clk clk --exe "$SCR1/sim/scr1_ahb_wrapper_cov.c" --Mdir verilator \
      -I"$SCR1/src/includes" -I"$SCR1/src/tb" -f files.f > build.log 2>&1 ); then
    echo "run_codecov: verilator failed"; tail -20 "$OUT/build.log"; exit 1
  fi
  if ! make -C "$OUT/verilator" -f Vscr1_top_tb_ahb.mk -j"$(nproc)" > "$OUT/mk.log" 2>&1; then
    echo "run_codecov: make failed"; tail -20 "$OUT/mk.log"; exit 1
  fi
  echo "built: $OUT/verilator/Vscr1_top_tb_ahb"
  echo "$GIT_COMMIT" > "$OUT/verification_commit.txt"
}

if [ "$NORUN" = 0 ]; then
  if [ "$NOBUILD" = 1 ] && [ -x "$OUT/verilator/Vscr1_top_tb_ahb" ]; then
    echo "reuse $OUT/verilator/Vscr1_top_tb_ahb"
  else
    build_cov
  fi
  {
    echo "run_utc=$(date -u +%Y-%m-%dT%H:%M:%SZ)"
    echo "commit=$GIT_COMMIT"
    echo "verilator=$("$VERILATOR" --version 2>&1 | head -1)"
    echo "coverage_flags=$COV_FLAGS"
    echo "config_flags=-DSCR1_TRGT_SIMULATION -DSCR1_CFG_RV32IMC_MAX -DSCR1_RVFI_TAP -DSCR1_BP_PROFILE"
    echo "default_imem_pattern=${IMEM_PATTERN:-FFFFFFFF}"
    echo "cov_wait=$COV_WAIT wait_patterns=\"$COV_WAIT_PATTERNS\" wait_tests=\"$COV_WAIT_TESTS\""
    echo "rtl=committed scr1/src (unmodified)"
  } > "$WORK/build_info.txt"

  # ---------------------------------------------------------------- run tests
  declare -A TEST_IMG
  tlist=""
  if [ -n "$ONLY" ]; then
    for t in $ONLY; do
      if [ -f "$TESTS_DIR/$t.hex" ]; then TEST_IMG[$t]=$TESTS_DIR/$t.hex
      elif [ -f "$ISA_DIR/$t.hex" ]; then TEST_IMG[$t]=$ISA_DIR/$t.hex
      else echo "run_codecov: missing test $t" >&2; exit 2; fi
      tlist="$tlist $t"
    done
  else
    for f in "$TESTS_DIR"/*.hex; do
      [ -f "$f" ] || continue
      t=$(basename "$f" .hex); TEST_IMG[$t]=$f; tlist="$tlist $t"
    done
    if [ "$WITH_ISA" = 1 ]; then
      for f in "$ISA_DIR"/*.hex; do
        [ -f "$f" ] || continue
        t=$(basename "$f" .hex); TEST_IMG[$t]=$f; tlist="$tlist $t"
      done
    fi
  fi
  mkdir -p "$WORK/logs"
  rm -f "$COV_DIR"/*.dat "$WORK/logs"/*.log
  pass=0; fail=0; failed=""
  for t in $tlist; do
    rm -f "$OUT/coverage.dat"
    if ALLOW_COMMIT_MISMATCH=0 bash "$HERE/bpu_l2/run_l2.sh" -b "$OUT" -t "$(dirname "${TEST_IMG[$t]}")" -n "$t" \
        > "$WORK/logs/$t.l2.log" 2>&1 && grep -q "L2 PASS $t" "$WORK/logs/$t.l2.log"; then
      pass=$((pass+1))
      if [ -f "$OUT/coverage.dat" ]; then
        mv "$OUT/coverage.dat" "$COV_DIR/$t.dat"
      else
        echo "run_codecov: WARN no coverage.dat for $t" >&2
      fi
      printf 'L2 PASS %s\n' "$t"
    else
      fail=$((fail+1)); failed="$failed $t"
      echo "L2 FAIL $t (see $WORK/logs/$t.l2.log)"
    fi
  done
  echo "run_codecov: L2 tests: $pass passed, $fail failed${failed:+ (failed:$failed)}"
  [ "$fail" = 0 ] || exit 1

  # ------------------------------------------------ wait-state coverage runs
  # I-side wait states are needed to exercise the IFU redirect-while-pending
  # (imem_resp_discard_req) and fetch-stop-while-queue-full paths; the default
  # FFFFFFFF run never leaves a pending transaction to discard.  These runs are
  # additive to the default L2 set above and go through the same strict L2 gate.
  if [ "$COV_WAIT" = 1 ]; then
    w_tests=$COV_WAIT_TESTS
    [ "$w_tests" = "all" ] && w_tests=$tlist
    w_pass=0; w_fail=0; w_failed=""; w_att=0
    for wp in $COV_WAIT_PATTERNS; do
      for wt in $w_tests; do
        case " $tlist " in *" $wt "*) ;; *) continue ;; esac
        wimg=${TEST_IMG[$wt]:-}
        [ -n "$wimg" ] || continue
        w_att=$((w_att+1))
        wtag="${wt}__imem${wp}"
        rm -f "$OUT/coverage.dat"
        if IMEM_PATTERN="$wp" ALLOW_COMMIT_MISMATCH=0 bash "$HERE/bpu_l2/run_l2.sh" \
             -b "$OUT" -t "$(dirname "$wimg")" -n "$wt" \
             > "$WORK/logs/$wtag.l2.log" 2>&1 && grep -q "L2 PASS $wt" "$WORK/logs/$wtag.l2.log"; then
          w_pass=$((w_pass+1))
          if [ -f "$OUT/coverage.dat" ]; then
            mv "$OUT/coverage.dat" "$COV_DIR/$wtag.dat"
          else
            echo "run_codecov: WARN no coverage.dat for $wtag" >&2
          fi
          printf 'L2 PASS %s [imem=%s]\n' "$wt" "$wp"
        else
          w_fail=$((w_fail+1)); w_failed="$w_failed $wtag"
          echo "L2 FAIL $wtag (see $WORK/logs/$wtag.l2.log)"
        fi
      done
    done
    if [ "$w_att" -gt 0 ]; then
      echo "run_codecov: wait-state L2 tests: $w_pass passed, $w_fail failed${w_failed:+ (failed:$w_failed)}"
    fi
    [ "$w_fail" = 0 ] || exit 1
  fi
fi

# --------------------------------------------------------------- merge/report
ls "$COV_DIR"/*.dat >/dev/null 2>&1 || { echo "run_codecov: no per-test .dat in $COV_DIR" >&2; exit 2; }
echo "=== merge $(ls "$COV_DIR"/*.dat | wc -l) coverage databases ==="
"$VCOV" --write "$WORK/merged.dat" "$COV_DIR"/*.dat > "$WORK/verilator_coverage_write.log" 2>&1 \
  || { echo "run_codecov: verilator_coverage --write failed"; tail -10 "$WORK/verilator_coverage_write.log"; exit 2; }
"$VCOV" --write-info "$WORK/coverage.info" "$WORK/merged.dat" > "$WORK/verilator_coverage_info.log" 2>&1 || true
"$VCOV" --annotate "$WORK/annotate" --annotate-all "$WORK/merged.dat" > "$WORK/verilator_coverage_annotate.log" 2>&1 || true
"$VCOV" --report summary,hier "$WORK/merged.dat" > "$WORK/verilator_coverage_report.txt" 2>&1 || true
echo "merged: $WORK/merged.dat ($(wc -c < "$WORK/merged.dat") bytes)"
echo "info:   $WORK/coverage.info ($(wc -l < "$WORK/coverage.info" 2>/dev/null || echo 0) lines)"
echo "annotate dir: $WORK/annotate"

# per-file line/toggle/branch/FSM summary + uncovered BPU/IFU detail
python3 "$HERE/codecov_report.py" "$WORK/merged.dat" "$WORK" "$SCR1" \
  > "$WORK/report.log" 2>&1
rc=$?
cat "$WORK/report.log" | tail -60
[ "$rc" = 0 ] || { echo "run_codecov: report failed (see $WORK/report.log)" >&2; exit 2; }
echo "run_codecov: PASS (summary: $WORK/file_coverage.csv, uncovered: $WORK/uncovered.txt, annotate: $WORK/annotate)"
