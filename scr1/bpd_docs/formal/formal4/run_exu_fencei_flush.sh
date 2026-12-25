#!/usr/bin/env bash
# FORMAL4: EXU-level proof of the D-02/OI-13 fix-A path: tie the BTB flush
# input of the EXU harness to the real FENCE.I retire pulse (exu_fencei) and
# prove that after FENCE.I the BTB valid vector is empty and no stale BTB hit
# is possible.  Only a temp harness copy is edited; committed RTL untouched.
# Negative control: a copy with btb_flush_i tied off must FAIL the new assertion.
# Usage: ./run_exu_fencei_flush.sh  (env DEPTH=4 COV_DEPTH=5 TIMEOUT=180)
set -u
export PATH="$HOME/.local/bin:$PATH"
FORMAL="$(cd "$(dirname "$0")/.." && pwd)"
REPO="$(cd "$FORMAL/../../.." && pwd)"
RTL="$REPO/scr1/src"
DEPTH="${DEPTH:-4}"; COV_DEPTH="${COV_DEPTH:-5}"; TIMEOUT="${TIMEOUT:-180}"
WITH_COV="${WITH_COV:-1}"; NEG_DEPTH="${NEG_DEPTH:-5}"; NEG_TIMEOUT="${NEG_TIMEOUT:-120}"; ONLY_NEG="${ONLY_NEG:-0}"
OUT="${OUT:-/tmp/formal4_exuflush}"; mkdir -p "$OUT"
WORK="$(mktemp -d /tmp/formal4_exuflush_work.XXXXXX)"; trap 'rm -rf "$WORK"' EXIT
mkdir -p "$WORK/inc" "$WORK/rtl" "$WORK/harness"
cp "$RTL"/includes/* "$WORK/inc/"
cp "$RTL/core/pipeline/scr1_pipe_exu.sv"  "$WORK/rtl/exu.sv"
cp "$RTL/core/pipeline/scr1_pipe_idu.sv"  "$WORK/rtl/idu.sv"
cp "$RTL/core/pipeline/scr1_pipe_ialu.sv" "$WORK/rtl/ialu.sv"
cp "$RTL/core/pipeline/scr1_pipe_lsu.sv"  "$WORK/rtl/lsu.sv"
cp "$FORMAL/fv_exu.sv" "$WORK/harness/fv_exu.sv"
python3 - "$WORK/harness/fv_exu.sv" <<'PY'
import sys
p = sys.argv[1]; s = open(p).read()
reps = [
 # 1) tie the BTB flush input to the real FENCE.I retire pulse
 (".btb_flush_i       (1'b0),   // D-02/OI-13 leaf state proof: flush behaviour is SMC-tested",
  ".btb_flush_i       (exu_fencei), // FORMAL4: D-02/OI-13 flush tied to FENCE.I retire"),
 # 2) capture prev_fencei
 ("    logic                      prev_rst_n;\n    logic                      prev_btb_upd, prev_ibtb_upd;",
  "    logic                      prev_rst_n;\n    logic                      prev_fencei;   // FORMAL4: D-02 flush history\n    logic                      prev_btb_upd, prev_ibtb_upd;"),
 ("        prev_rst_n      <= rst_n;\n        prev_btb_upd    <= exu_btb_upd_vd;",
  "        prev_rst_n      <= rst_n;\n        prev_fencei     <= exu_fencei;\n        prev_btb_upd    <= exu_btb_upd_vd;"),
 # 3) model: flush clears valid with priority over a same-cycle training write
 ("        if (prev_btb_upd) begin\n            exp_btb_valid[prev_btb_idx] = 1'b1;",
  "        if (prev_fencei) begin\n            exp_btb_valid = '0;   // FORMAL4: D-02 flush wins over write\n        end else if (prev_btb_upd) begin\n            exp_btb_valid[prev_btb_idx] = 1'b1;"),
 # 4) stored-state update assertions only when not flushed
 ("            if (prev_btb_upd) begin\n                assert (probe_btb_valid_q[prev_btb_idx] == 1'b1);",
  "            if (prev_fencei) begin\n                // FORMAL4: D-02/OI-13 -- after FENCE.I the BTB is empty and\n                // no stale entry can hit on the following cycle.\n                assert (probe_btb_valid_q == '0);\n                assert (!btb_hit);\n            end\n            if (prev_btb_upd && !prev_fencei) begin\n                assert (probe_btb_valid_q[prev_btb_idx] == 1'b1);"),
 # 5) covers for the flush path
 ("            cover (probe_ibtb_valid_q[prev_ibtb_idx] && prev_ibtb_upd);",
  "            cover (probe_ibtb_valid_q[prev_ibtb_idx] && prev_ibtb_upd);\n            // FORMAL4 D-02 flush covers: FENCE.I while BTB non-empty; empty after.\n            cover (exu_fencei && (probe_btb_valid_q != '0));\n            cover (prev_fencei && (probe_btb_valid_q == '0));\n            cover (prev_fencei && !btb_hit);"),
]
for old, new in reps:
    assert s.count(old) == 1, old[:60]
    s = s.replace(old, new)
open(p, "w").write(s)
PY
python3 "$FORMAL/rtl_prepare.py" search_ms1 "$WORK/inc/scr1_search_ms1.svh" "$WORK/inc/scr1_search_ms1.svh.new"
mv "$WORK/inc/scr1_search_ms1.svh.new" "$WORK/inc/scr1_search_ms1.svh"
python3 "$FORMAL/rtl_prepare.py" btb  "$RTL/core/pipeline/scr1_pipe_btb.sv"  "$WORK/rtl/btb.sv"
python3 "$FORMAL/rtl_prepare.py" ibtb "$RTL/core/pipeline/scr1_pipe_ibtb.sv" "$WORK/rtl/ibtb.sv"
eval "$(sed -n '/^PROBES=(/,/^)/p' "$FORMAL/run_exu_formal.sh")"
CONNECT=""; for p in "${PROBES[@]}"; do CONNECT="$CONNECT; connect -nomap -set ${p%%=*} ${p##*=}"; done
COV_EXPECT=$(grep -cE '^[[:space:]]*cover \(' "$WORK/harness/fv_exu.sv")
build() { # $1 harness file, $2 out smt2
  ( cd "$WORK" && yosys -p "read_verilog -formal -sv -DSCR1_CFG_RV32IMC_MAX -Iinc rtl/idu.sv rtl/ialu.sv rtl/lsu.sv rtl/exu.sv rtl/btb.sv rtl/ibtb.sv harness/$1; hierarchy -top fv_exu; proc; flatten$CONNECT; prep -top fv_exu; async2sync; dffunmap; write_smt2 -wires $2" > "$OUT/$2.build.log" 2>&1 )
}
if [ "$ONLY_NEG" != 1 ]; then
echo "== build EXU harness with btb_flush_i = exu_fencei (BTB8/IBTB8)"
t0=$(date +%s%3N); build fv_exu.sv flush.smt2; brc=$?; t1=$(date +%s%3N)
if [ ! -s "$WORK/flush.smt2" ]; then echo "BUILD FAILED rc=$brc"; tail -30 "$OUT/flush.smt2.build.log"; exit 4; fi
echo "build rc=$brc wall_ms=$((t1-t0)) size=$(stat -c%s "$WORK/flush.smt2") covers_expected=$COV_EXPECT"
t0=$(date +%s%3N); timeout "$TIMEOUT" yosys-smtbmc -s z3 -t "$DEPTH" "$WORK/flush.smt2" > "$OUT/flush.bmc.log" 2>&1; rc=$?; t1=$(date +%s%3N)
st=INCOMPLETE; grep -q 'Status: PASSED' "$OUT/flush.bmc.log" && st=PASSED; grep -q 'Status: FAILED' "$OUT/flush.bmc.log" && st=FAILED; [ "$rc" = 124 ] && st=TIMEOUT
echo "exuflush.BMC depth=$DEPTH status=$st rc=$rc wall_ms=$((t1-t0)) log=$OUT/flush.bmc.log"
if [ "$st" != PASSED ]; then grep -m10 -E 'Assert failed|Status|ERROR' "$OUT/flush.bmc.log" || tail -10 "$OUT/flush.bmc.log"; fi
if [ "$WITH_COV" = 1 ]; then
  t0=$(date +%s%3N); timeout "$TIMEOUT" yosys-smtbmc -s z3 -c -t "$COV_DEPTH" "$WORK/flush.smt2" > "$OUT/flush.cov.log" 2>&1; rc=$?; t1=$(date +%s%3N)
  hits=$(grep -c 'Reached cover statement' "$OUT/flush.cov.log" || true)
  if grep -q 'Status: PASSED' "$OUT/flush.cov.log" && [ "$hits" = "$COV_EXPECT" ]; then echo "exuflush.COV HIT $hits/$COV_EXPECT depth=$COV_DEPTH wall_ms=$((t1-t0))"; else echo "exuflush.COV FAIL/INCOMPLETE hits=$hits/$COV_EXPECT rc=$rc wall_ms=$((t1-t0)) log=$OUT/flush.cov.log"; fi
else
  echo "exuflush.COV skipped (WITH_COV=0)"
fi
fi
echo "== negative control: btb_flush_i tied off (expect FAILED)"
sed 's/\.btb_flush_i       (exu_fencei), \/\/ FORMAL4: D-02\/OI-13 flush tied to FENCE.I retire/.btb_flush_i       (1'"'"'b0), \/\/ NEGATIVE CONTROL/' "$WORK/harness/fv_exu.sv" > "$WORK/harness/fv_exu_noflush.sv"
build fv_exu_noflush.sv noflush.smt2
if [ ! -s "$WORK/noflush.smt2" ]; then echo "mut.build FAILED"; else
  timeout "$NEG_TIMEOUT" yosys-smtbmc -s z3 -t "$NEG_DEPTH" "$WORK/noflush.smt2" > "$OUT/noflush.bmc.log" 2>&1; rc=$?
  if grep -q 'Status: FAILED' "$OUT/noflush.bmc.log"; then echo "mut.flush_tied_off CAUGHT $(grep -m1 'Assert failed' "$OUT/noflush.bmc.log" | sed 's/^##[[:space:]]*//')"; else echo "mut.flush_tied_off MISSED rc=$rc log=$OUT/noflush.bmc.log"; fi
fi
