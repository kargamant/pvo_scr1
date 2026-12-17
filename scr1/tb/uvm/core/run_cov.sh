#!/usr/bin/env bash
# run_cov.sh - core UVM coverage regression + xcrg merge (M2/M6 support).
#
# Runs the core predictor harness over a test list (default: all 27 BPU tests in
# scr1/build/bpu_tests), keeps each run's xsim.covdb, merges them with xcrg and
# prints the merged per-covergroup scores. Each run keeps its own log; the merged
# text report is saved under $WORK/report.
#
# Usage: run_cov.sh [-o <out_dir>] [-w <work_dir>] [-n "<test> ..."] [--no-build]
#   -o  build/output dir (default: scr1/build/uvm_cov)
#   -w  work dir for logs/covdbs/report (default: <out_dir>/cov_work)
#   -n  quoted list of test names (default: all bpu_tests/*.hex)
#   --no-build  reuse an existing build (must be commit-bound and current)
# Env: ALLOW_COMMIT_MISMATCH=1 forwarded to run.sh; TESTS_DIR overrides hex dir.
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
while [ $# -gt 0 ]; do
  case "$1" in
    -o) OUT=$2; shift 2 ;;
    -w) WORK=$2; shift 2 ;;
    -n) ONLY=$2; shift 2 ;;
    --no-build) NOBUILD=1; shift ;;
    *) echo "run_cov: unknown arg $1" >&2; exit 2 ;;
  esac
done
OUT=$(mkdir -p "$OUT" && cd "$OUT" && pwd)
[ -n "$WORK" ] || WORK=$OUT/cov_work
WORK=$(mkdir -p "$WORK" && cd "$WORK" && pwd)
TESTS_DIR=${TESTS_DIR:-$SCR1/build/bpu_tests}

if [ "$NOBUILD" = 0 ]; then
  echo "=== build core (OUT=$OUT) ==="
  OUT=$OUT "$HERE/run.sh" build || exit 2
fi

if [ -n "$ONLY" ]; then names=$ONLY; else
  names=""
  for f in "$TESTS_DIR"/*.hex; do [ -f "$f" ] && names="$names $(basename "$f" .hex)"; done
fi

mkdir -p "$WORK/logs" "$WORK/db" "$WORK/report"
rm -rf "$WORK/db"/* "$WORK/report"/* "$WORK/logs"/* "$WORK/covdbs.list"
: > "$WORK/covdbs.list"
pass=0; fail=0; failed=""
for t in $names; do
  hex="$TESTS_DIR/$t.hex"
  if [ ! -f "$hex" ]; then echo "run_cov: missing $hex" >&2; fail=$((fail+1)); failed="$failed $t"; continue; fi
  rm -rf "$OUT/xsim.covdb"
  OUT=$OUT timeout 900 "$HERE/run.sh" run "$hex" PRELOAD BPU_COV_VERBOSE > "$WORK/logs/$t.log" 2>&1
  rc=$?
  if [ "$rc" != 0 ] || [ ! -d "$OUT/xsim.covdb" ]; then
    echo "COV RUN FAIL $t rc=$rc $( [ -d "$OUT/xsim.covdb" ] || echo '(no covdb)')"
    fail=$((fail+1)); failed="$failed $t"
  else
    mkdir -p "$WORK/db/$t"
    cp -a "$OUT/xsim.covdb" "$WORK/db/$t/xsim.covdb"
    echo "$WORK/db/$t" >> "$WORK/covdbs.list"
    pass=$((pass+1))
    echo "COV RUN PASS $t: $(grep -E 'BPU_COV_SUMMARY' "$WORK/logs/$t.log" | sed 's/.*BPU_COV_SUMMARY //')"
  fi
done
echo "COV RUN summary: $pass passed, $fail failed${failed:+ (failed:$failed)}"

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
echo "--- per covergroup (merged) ---"
grep -E "^ *bp_cov_pkg::bp_pred_cov::cg_[a-z_]+ +," "$REPORT" | head -13 | \
  awk -F, '{gsub(/^ +| +$/,"",$1); gsub(/^ +| +$/,"",$2); printf "  %-34s %s%%\n", $1, $2}'
echo "merged report: $REPORT"
[ "$fail" = 0 ]
