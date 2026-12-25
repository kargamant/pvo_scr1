#!/usr/bin/env bash
# FORMAL4: FV-016 variant-B (EXU target compare) SHADOW-MONITOR proof.
# Does NOT change RTL: a copy of fv_exu.sv gets a monitor block that defines
# the proposed comparator on the real RTL signals (BTB hit/target at the EXU
# PC vs the resolved target) and proves its contract at bounded depth:
#   - no mismatch  -> variant B == baseline mispredict/redirect (no regression)
#   - mismatch     -> variant B raises mispredict + redirect; baseline misses
#                     it (direct jump) or is direction-only (branch)
#   - coherent hit / non-direct transfers -> no false mismatch
# Also runs the existing covers (mismatch witness reachable).
# Usage: ./run_fv016_variantB.sh  (env DEPTH=4 COV_DEPTH=5 TIMEOUT=180)
set -u
export PATH="$HOME/.local/bin:$PATH"
FORMAL="$(cd "$(dirname "$0")/.." && pwd)"
REPO="$(cd "$FORMAL/../../.." && pwd)"
RTL="$REPO/scr1/src"
DEPTH="${DEPTH:-4}"; COV_DEPTH="${COV_DEPTH:-5}"; TIMEOUT="${TIMEOUT:-180}"
WITH_COV="${WITH_COV:-1}"
OUT="${OUT:-/tmp/formal4_variantB}"; mkdir -p "$OUT"
WORK="$(mktemp -d /tmp/formal4_variantB_work.XXXXXX)"; trap 'rm -rf "$WORK"' EXIT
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
block = r'''
    // ------------------------------------------------------------------
    // FORMAL4: variant-B (EXU target compare) SHADOW MONITOR — SPEC ONLY.
    // The baseline EXU carries no BTB target; this monitor defines the
    // proposed comparator on the real RTL signals (BTB hit/target at the EXU
    // PC and the resolved target) and proves its contract.  NOT an RTL change.
    // ------------------------------------------------------------------
    wire varB_target_mismatch  = direct_taken_vd && btb_hit && (btb_target != jb_new_pc_ref);
    wire varB_mispredict       = probe_bp_mispredict | varB_target_mismatch;
    wire varB_redirect_mispred = probe_queue_vd && varB_mispredict;

    always @(posedge clk) begin
        if (past_valid && rst_n) begin
            // (1) no mismatch -> variant B is bit-identical to baseline
            if (!varB_target_mismatch) begin
                assert (varB_mispredict == probe_bp_mispredict);
                assert (varB_redirect_mispred == redirect_mispred);
            end
            // (2) mismatch on a direct taken transfer -> variant B raises a
            //     mispredict; baseline does not (direct jump) or only on
            //     direction (branch).  The redirect target is the resolved
            //     target jb_new_pc_ref (taken transfer).
            if (varB_target_mismatch) begin
                assert (varB_mispredict);
                assert (varB_redirect_mispred);
                if (is_direct_jump) begin
                    assert (!probe_bp_mispredict);
                    assert (!redirect_mispred);
                end else begin
                    assert (probe_bp_mispredict == !probe_exu_bp_predicted_taken);
                end
                assert (jb_new_pc_ref == direct_target_ref);
            end
            // (3) coherent BTB hit (target == resolved) or no hit: no mismatch
            if (direct_taken_vd && btb_hit && (btb_target == jb_new_pc_ref))
                assert (!varB_target_mismatch);
            if (!direct_taken_vd)
                assert (!varB_target_mismatch);
            // (4) non-direct transfers are unaffected by the comparator
            if (probe_queue_vd && !(is_direct_jump || q_branch))
                assert (!varB_target_mismatch);
        end
    end

    always @(posedge clk) begin
        if (past_valid && rst_n) begin
            cover (varB_target_mismatch);
            cover (varB_target_mismatch && is_direct_jump);
            cover (varB_target_mismatch && q_branch);
            cover (varB_target_mismatch && !probe_bp_mispredict);
            cover (varB_target_mismatch && probe_exu_rdy);
            cover (direct_taken_vd && btb_hit && (btb_target == jb_new_pc_ref));
        end
    end
'''
idx = s.rfind("endmodule")
assert idx != -1
s = s[:idx] + block + "\n" + s[idx:]
open(p, "w").write(s)
PY
python3 "$FORMAL/rtl_prepare.py" search_ms1 "$WORK/inc/scr1_search_ms1.svh" "$WORK/inc/scr1_search_ms1.svh.new"
mv "$WORK/inc/scr1_search_ms1.svh.new" "$WORK/inc/scr1_search_ms1.svh"
python3 "$FORMAL/rtl_prepare.py" btb  "$RTL/core/pipeline/scr1_pipe_btb.sv"  "$WORK/rtl/btb.sv"
python3 "$FORMAL/rtl_prepare.py" ibtb "$RTL/core/pipeline/scr1_pipe_ibtb.sv" "$WORK/rtl/ibtb.sv"
eval "$(sed -n '/^PROBES=(/,/^)/p' "$FORMAL/run_exu_formal.sh")"
CONNECT=""; for p in "${PROBES[@]}"; do CONNECT="$CONNECT; connect -nomap -set ${p%%=*} ${p##*=}"; done
COV_EXPECT=$(grep -cE '^[[:space:]]*cover \(' "$WORK/harness/fv_exu.sv")
echo "== build variant-B shadow monitor (EXU small config BTB8/IBTB8; BHT idx 10)"
t0=$(date +%s%3N)
( cd "$WORK" && yosys -p "read_verilog -formal -sv -DSCR1_CFG_RV32IMC_MAX -Iinc rtl/idu.sv rtl/ialu.sv rtl/lsu.sv rtl/exu.sv rtl/btb.sv rtl/ibtb.sv harness/fv_exu.sv; hierarchy -top fv_exu; proc; flatten$CONNECT; prep -top fv_exu; async2sync; dffunmap; write_smt2 -wires varB.smt2" > "$OUT/build.log" 2>&1 )
brc=$?; t1=$(date +%s%3N)
if [ ! -s "$WORK/varB.smt2" ]; then echo "BUILD FAILED rc=$brc"; tail -30 "$OUT/build.log"; exit 4; fi
echo "build rc=$brc wall_ms=$((t1-t0)) size=$(stat -c%s "$WORK/varB.smt2") covers_expected=$COV_EXPECT"
t0=$(date +%s%3N); timeout "$TIMEOUT" yosys-smtbmc -s z3 -t "$DEPTH" "$WORK/varB.smt2" > "$OUT/varB.bmc.log" 2>&1; rc=$?; t1=$(date +%s%3N)
st=INCOMPLETE; grep -q 'Status: PASSED' "$OUT/varB.bmc.log" && st=PASSED; grep -q 'Status: FAILED' "$OUT/varB.bmc.log" && st=FAILED; [ "$rc" = 124 ] && st=TIMEOUT
echo "varB.BMC depth=$DEPTH status=$st rc=$rc wall_ms=$((t1-t0)) log=$OUT/varB.bmc.log"
if [ "$st" != PASSED ]; then grep -m10 -E 'Assert failed|Status|ERROR' "$OUT/varB.bmc.log" || tail -10 "$OUT/varB.bmc.log"; fi
if [ "$WITH_COV" = 1 ]; then
  t0=$(date +%s%3N); timeout "$TIMEOUT" yosys-smtbmc -s z3 -c -t "$COV_DEPTH" "$WORK/varB.smt2" > "$OUT/varB.cov.log" 2>&1; rc=$?; t1=$(date +%s%3N)
  hits=$(grep -c 'Reached cover statement' "$OUT/varB.cov.log" || true)
  if grep -q 'Status: PASSED' "$OUT/varB.cov.log" && [ "$hits" = "$COV_EXPECT" ]; then echo "varB.COV HIT $hits/$COV_EXPECT depth=$COV_DEPTH wall_ms=$((t1-t0))"; else echo "varB.COV FAIL/INCOMPLETE hits=$hits/$COV_EXPECT rc=$rc wall_ms=$((t1-t0)) log=$OUT/varB.cov.log"; fi
else
  echo "varB.COV skipped (WITH_COV=0)"
fi
