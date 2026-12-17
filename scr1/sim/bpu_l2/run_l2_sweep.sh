#!/usr/bin/env bash
# run_l2_sweep.sh - L2 wait-state environment sweep (plan T-C27 / TP-072):
# 6 data-memory AHB wait-state patterns over the directed/random program set (41 tests).
# Each pattern runs the full strict lock-step gate (exact stream, trap/tail, TB PASS,
# timeout, commit check) via run_l2.sh; the architectural retire stream must be identical
# regardless of wait states.
#
# Usage: run_l2_sweep.sh [-b <build_dir>] [-t <test_dir>] [-n <name>]
#   -b/-t/-n are forwarded to run_l2.sh; -n limits to a single test for a quick check.
# Env: ALLOW_COMMIT_MISMATCH=1 bypasses build-vs-HEAD; IMEM_PATTERN (default FFFFFFFF);
#      SWEEP_PATTERNS overrides the dmem pattern list; SWEEP_IMEM=1 also sweeps imem
#      patterns (platform/ISA tests may need this for the I-side; default off per plan).
set -uo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
BUILD=""; TESTS=""; ONLY=""
while getopts "b:t:n:h" o; do case $o in
  b) BUILD=$OPTARG ;; t) TESTS=$OPTARG ;; n) ONLY=$OPTARG ;;
  *) sed -n '2,14p' "$0"; exit 2 ;; esac; done
args=()
[ -n "$BUILD" ] && args+=(-b "$BUILD")
[ -n "$TESTS" ] && args+=(-t "$TESTS")
[ -n "$ONLY" ]  && args+=(-n "$ONLY")

# Six dmem patterns: immediate-ack, 1010, 0101, long burst then one stall, one stall then
# burst, random ack (pattern==0 selects the TB random generator).
DMEM_PATTERNS=${SWEEP_PATTERNS:-"FFFFFFFF 55555555 AAAAAAAA 7FFFFFFF FFFFFEFE 00000000"}
if [ "${SWEEP_IMEM:-0}" = "1" ]; then
  IMEM_PATTERNS=${SWEEP_IMEM_PATTERNS:-"$DMEM_PATTERNS"}
else
  IMEM_PATTERNS=${IMEM_PATTERN:-FFFFFFFF}
fi

pass=0; fail=0; failed=""
for ip in $IMEM_PATTERNS; do
  for dp in $DMEM_PATTERNS; do
    echo "=== wait-state sweep: imem=$ip dmem=$dp ==="
    if IMEM_PATTERN=$ip DMEM_PATTERN=$dp bash "$HERE/run_l2.sh" "${args[@]}"; then
      pass=$((pass+1))
    else
      fail=$((fail+1)); failed="$failed [imem=$ip,dmem=$dp]"
    fi
  done
done
echo "L2 sweep summary: $pass pattern runs passed, $fail failed${failed:+ (failed:$failed)}"
[ "$fail" = 0 ]
