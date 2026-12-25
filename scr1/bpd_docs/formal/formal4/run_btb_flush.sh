#!/usr/bin/env bash
# FORMAL4: leaf proof of scr1_pipe_btb WITH the D-02/OI-13 flush path active.
# btb_flush_i is a free input (bound to FENCE.I in the core); proves unbounded
# (BMC + k-induction) that flush clears all valid entries with priority over a
# same-cycle training write, suppresses that write's data, and leaves no stale
# hit; when flush=0 the original training/hit semantics hold.
# Also runs two RTL mutations ("teeth") in the temp copy only.
# Committed RTL is untouched (rtl_prepare.py btb representation copy).
# Usage: ./run_btb_flush.sh            (P_SIZE=8; env P_SIZE, TIMEOUT, OUT)
set -u
export PATH="$HOME/.local/bin:$PATH"
FORMAL="$(cd "$(dirname "$0")/.." && pwd)"
REPO="$(cd "$FORMAL/../../.." && pwd)"
RTL="$REPO/scr1/src"
P_SIZE="${P_SIZE:-8}"
TIMEOUT="${TIMEOUT:-120}"
COV_TIMEOUT="${COV_TIMEOUT:-90}"
BMC_DEPTH="${BMC_DEPTH:-4}"
WITH_IND="${WITH_IND:-1}"
WITH_COV="${WITH_COV:-1}"
WITH_MUT="${WITH_MUT:-1}"
OUT="${OUT:-/tmp/formal4_btbflush}"
mkdir -p "$OUT"
WORK="$(mktemp -d /tmp/formal4_btbflush_work.XXXXXX)"
trap 'rm -rf "$WORK"' EXIT
mkdir -p "$WORK/inc" "$WORK/rtl" "$WORK/harness"
cp "$RTL"/includes/* "$WORK/inc/"
cp "$FORMAL/formal4/fv_btb_flush.sv" "$WORK/harness/"
python3 "$FORMAL/rtl_prepare.py" btb "$RTL/core/pipeline/scr1_pipe_btb.sv" "$WORK/rtl/btb.sv"
COV_EXPECT=$(grep -cE '^[[:space:]]*cover \(' "$WORK/harness/fv_btb_flush.sv")
SUMMARY="$OUT/summary.tsv"; : > "$SUMMARY"
rec() { printf '%s\t%s\t%s\n' "$1" "$2" "$3" | tee -a "$SUMMARY"; }

build_btb_flush() { # $1 = rtl file basename, $2 = out smt2
  ( cd "$WORK" && yosys -p "read_verilog -formal -sv -Iinc rtl/$1 harness/fv_btb_flush.sv; chparam -set P_SIZE $P_SIZE fv_btb_flush; hierarchy -top fv_btb_flush; proc; flatten; connect -set probe_valid_q dut.valid_q; connect -set probe_tag_q dut.tag_q; connect -set probe_target_q dut.target_q; connect -set probe_safe_q dut.safe_q; connect -set probe_is_cond_q dut.is_cond_q; connect -set probe_rvclo_q dut.rvclo_q; connect -set probe_bht_index_q dut.bht_index_q; prep -top fv_btb_flush; async2sync; dffunmap; write_smt2 -wires $2" > "$2.yosys.log" 2>&1 )
}
run_bmc() { # $1 log $2 smt $3 depth $4 timeout
  local log=$1 smt=$2 d=$3 tmo=$4 t0 t1 rc st
  t0=$(date +%s%3N); timeout "$tmo" yosys-smtbmc -s z3 -t "$d" "$smt" > "$log" 2>&1; rc=$?; t1=$(date +%s%3N)
  st=INCOMPLETE; grep -q 'Status: PASSED' "$log" && st=PASSED; grep -q 'Status: FAILED' "$log" && st=FAILED; [ "$rc" = 124 ] && st=TIMEOUT
  echo "$st rc=$rc wall_ms=$((t1-t0)) log=$log"
}

echo "== D-02 flush leaf: P_SIZE=$P_SIZE (free btb_flush_i)"
t0=$(date +%s%3N); build_btb_flush btb.sv flush.smt2; brc=$?; t1=$(date +%s%3N)
if [ ! -s "$WORK/flush.smt2" ]; then echo "BUILD FAILED rc=$brc"; tail -20 "$WORK/flush.smt2.yosys.log"; exit 4; fi
echo "build rc=$brc wall_ms=$((t1-t0)) size=$(stat -c%s "$WORK/flush.smt2")"
r=$(run_bmc "$OUT/flush.bmc.log" "$WORK/flush.smt2" "$BMC_DEPTH" "$TIMEOUT"); rec "flush.BMC.d${BMC_DEPTH}" "${r%% *}" "$r"
if [ "$WITH_IND" = 1 ]; then
  t0=$(date +%s%3N); timeout "$TIMEOUT" yosys-smtbmc -s z3 -i -t 2 "$WORK/flush.smt2" > "$OUT/flush.ind.log" 2>&1; rc=$?; t1=$(date +%s%3N)
  if grep -q 'Temporal induction successful' "$OUT/flush.ind.log" && grep -q 'Status: PASSED' "$OUT/flush.ind.log"; then st=PROVEN_UNBOUNDED; else st=FAILED; [ "$rc" = 124 ] && st=TIMEOUT; fi
  rec "flush.IND" "$st" "rc=$rc wall_ms=$((t1-t0)) log=$OUT/flush.ind.log"
else
  echo "flush.IND skipped (WITH_IND=0)"
fi
if [ "$WITH_COV" = 1 ]; then
  t0=$(date +%s%3N); timeout "$COV_TIMEOUT" yosys-smtbmc -s z3 -c -t 8 "$WORK/flush.smt2" > "$OUT/flush.cov.log" 2>&1; rc=$?; t1=$(date +%s%3N)
  hits=$(grep -c 'Reached cover statement' "$OUT/flush.cov.log" || true)
  if grep -q 'Status: PASSED' "$OUT/flush.cov.log" && [ "$hits" = "$COV_EXPECT" ]; then rec "flush.COV" "HIT" "$hits/$COV_EXPECT wall_ms=$((t1-t0))"; else rec "flush.COV" "FAIL" "hits=$hits/$COV_EXPECT rc=$rc wall_ms=$((t1-t0))"; fi
else
  echo "flush.COV skipped (WITH_COV=0)"
fi

if [ "$WITH_MUT" = 1 ]; then
echo "== flush mutations (expected: FAIL / counterexample)"
python3 - "$WORK" <<'PY'
import sys, os
w = sys.argv[1]
src = open(os.path.join(w, "rtl/btb.sv")).read()
muts = [
 ("no_clear", "    end else if (btb_flush_i) begin\n        valid_q <= '0;",
  "    end else if (1'b0) begin\n        valid_q <= '0;"),
 ("wr_not_gated", "assign btb_wr_en = btb_upd_vd_i & ~btb_flush_i;",
  "assign btb_wr_en = btb_upd_vd_i;"),
]
for name, old, new in muts:
    if src.count(old) != 1:
        raise SystemExit(f"mutation {name}: pattern matched {src.count(old)} times")
    open(os.path.join(w, f"rtl/btb_{name}.sv"), "w").write(src.replace(old, new))
PY
for m in no_clear wr_not_gated; do
  build_btb_flush "btb_${m}.sv" "mut_${m}.smt2"
  if [ ! -s "$WORK/mut_${m}.smt2" ]; then rec "mut.$m" "BUILD_FAIL" "see log"; continue; fi
  timeout 60 yosys-smtbmc -s z3 -t 4 "$WORK/mut_${m}.smt2" > "$OUT/mut_${m}.log" 2>&1; rc=$?
  if grep -q 'Status: FAILED' "$OUT/mut_${m}.log"; then
    rec "mut.$m" "CAUGHT" "$(grep -m1 'Assert failed' "$OUT/mut_${m}.log" | sed 's/^##[[:space:]]*//')"
  else
    rec "mut.$m" "MISSED" "rc=$rc log=$OUT/mut_${m}.log"
  fi
done
else
  echo "flush mutations skipped (WITH_MUT=0)"
fi
echo "== summary =="; cat "$SUMMARY"
if grep -qE $'\t(FAIL|MISSED|BUILD_FAIL)\t' "$SUMMARY"; then echo "FORMAL4_BTBFLUSH: FAILURES"; exit 1; fi
echo "FORMAL4_BTBFLUSH: PASSED"
