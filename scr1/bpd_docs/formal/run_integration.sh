#!/usr/bin/env bash
# Integration formal harness for scr1_pipe_ifu (BPU-FV-007, 008, 009-IFU,
# 011, 014-IFU and the IFU reset part of BPU-FV-012).
#
# Real RTL: scr1_pipe_ifu.sv + scr1_pipe_bpred.sv + leaf predictors
# scr1_pipe_{bht,btb,ibtb,ras}.sv.  Only representation/config copies are made
# by rtl_prepare.py (see its docstring and REPORT.md section 5).
# Target configuration flags (same as scr1/sim/bpu_l2/build_l2.sh and
# scr1/tb/uvm/core/run.sh): -DSCR1_CFG_RV32IMC_MAX  -> SCR1_NO_DEC_STAGE is
# undefined (the NO_DEC_STAGE+BPU combination is the excluded F18/OI-02 config;
# the script asserts that the bypass path / CLKCTRL port are NOT elaborated).
# Small predictor tables: BHT 16, BTB 8, IBTB 8, RAS 4 (via ifu_inc).
#
# BOUNDED BMC only: these results are NOT unbounded proofs.  K-induction is
# attempted only when WITH_IND=1 and its outcome is reported separately.
#
# Current result in target config (A-env-1..7, see fv_ifu.sv / REPORT.md §5):
#   BMC: DEPTH=6,7,8,9,10 all PASS (bounded); depth 10 takes ~216 s.
#   Covers: 17/17 reached at COV_DEPTH=10 (straddle-commit cover reached at
#   step 9, ~300 s for the cover pass; FV-014 extended covers: SAFE commit,
#   RVCLO commit +2, STRADDLE commit +3, EXU redirect priority over commit).
#   Mutations: 2/2 caught (rvclo_nosteer, safe_ends_position) at MUT_DEPTH=4.
#   (Before A-env-7, DEPTH=8 failed due to incoherent EXU->IFU training; see
#    RESULTS_extra.log DEPTH-8 TRIAGE.)
# The script exits 1 when an assertion fails, a cover is not reached, or a
# mutation is missed.
#
# Usage:
#   ./run_integration.sh                # BMC depth 8 + covers depth 10 + 2 mutations (~7 min) -> PASSED
#   DEPTH=6 ./run_integration.sh        # BMC depth 6 + covers depth 10
#   DEPTH=10 ./run_integration.sh       # BMC depth 10 (~216 s) + covers
#   COV_DEPTH=8 ./run_integration.sh    # faster cover pass (straddle-commit cover may be unreached)
#   WITH_IND=1 ./run_integration.sh     # additionally try k-induction (-i -t 2)
#   WITH_MUT=0 ./run_integration.sh     # skip the IFU mutation checks
#   WITH_COV=0 ./run_integration.sh     # BMC-only run (e.g. depth sweep 6..10)
#   KEEP_WORK=1 ./run_integration.sh    # keep the temporary work dir
set -u
export PATH="$HOME/.local/bin:$PATH"

FORMAL="$(cd "$(dirname "$0")" && pwd)"
REPO="$(cd "$FORMAL/../../.." && pwd)"
RTL="$REPO/scr1/src"
DEPTH="${DEPTH:-8}"
COV_DEPTH="${COV_DEPTH:-10}"
BMC_TIMEOUT="${BMC_TIMEOUT:-300}"
COV_TIMEOUT="${COV_TIMEOUT:-600}"
IND_TIMEOUT="${IND_TIMEOUT:-120}"
MUT_DEPTH="${MUT_DEPTH:-4}"
MUT_TIMEOUT="${MUT_TIMEOUT:-90}"
WITH_MUT="${WITH_MUT:-1}"
WITH_COV="${WITH_COV:-1}"
COV_EXPECT=$(grep -cE '^[[:space:]]*cover \(' "$FORMAL/fv_ifu.sv")

command -v yosys >/dev/null || { echo "ERROR: yosys not found"; exit 2; }
command -v yosys-smtbmc >/dev/null || { echo "ERROR: yosys-smtbmc not found"; exit 2; }
command -v z3 >/dev/null || { echo "ERROR: z3 not found"; exit 2; }

WORK="$(mktemp -d /tmp/bpu_formal_ifu.XXXXXX)"
cleanup() { if [ "${KEEP_WORK:-0}" = "1" ]; then echo "work dir kept: $WORK"; else rm -rf "$WORK"; fi; }
trap cleanup EXIT

mkdir -p "$WORK/inc" "$WORK/inc_ifu" "$WORK/rtl" "$WORK/harness"
cp "$RTL"/includes/* "$WORK/inc/"
cp "$RTL"/includes/* "$WORK/inc_ifu/"
cp "$FORMAL/fv_ifu.sv" "$WORK/harness/"
cp "$RTL/core/pipeline/scr1_pipe_bht.sv"   "$WORK/rtl/bht.sv"
cp "$RTL/core/pipeline/scr1_pipe_bpred.sv" "$WORK/rtl/bpred.sv"

# Representation / configuration copies (committed RTL is never modified)
python3 "$FORMAL/rtl_prepare.py" btb  "$RTL/core/pipeline/scr1_pipe_btb.sv"  "$WORK/rtl/btb.sv"
python3 "$FORMAL/rtl_prepare.py" ibtb "$RTL/core/pipeline/scr1_pipe_ibtb.sv" "$WORK/rtl/ibtb.sv"
python3 "$FORMAL/rtl_prepare.py" ras  "$RTL/core/pipeline/scr1_pipe_ras.sv"  "$WORK/rtl/ras.sv"
python3 "$FORMAL/rtl_prepare.py" ifu  "$RTL/core/pipeline/scr1_pipe_ifu.sv"  "$WORK/rtl/ifu.sv"
python3 "$FORMAL/rtl_prepare.py" ifu_inc "$WORK/inc/scr1_arch_description.svh" "$WORK/inc_ifu/scr1_arch_description.svh"
if [ ! -s "$WORK/inc_ifu/scr1_arch_description.svh" ] || [ ! -s "$WORK/rtl/ifu.sv" ]; then
  echo "ERROR: rtl_prepare failed"; exit 3
fi

# Observation probes: "probe=dut.signal" pairs connected after flatten.
PROBES=(
  probe_bp_redirect_req=dut.bp_redirect_req
  probe_bp_steer_misfetch=dut.bp_steer_misfetch
  probe_bp_steer_commit=dut.bp_steer_commit
  probe_btb_steer_req=dut.btb_steer_req
  probe_btb_straddle_arm=dut.btb_straddle_arm
  probe_straddle_pend_ff=dut.straddle_pend_ff
  probe_straddle_apply=dut.straddle_apply
  probe_bp_rvclo_squash=dut.bp_rvclo_squash
  probe_bp_straddle_squash=dut.bp_straddle_squash
  probe_pc_new_req_i2=dut.pc_new_req_i2
  probe_pc_new_i2=dut.pc_new_i2
  probe_ifu_head_pc=dut.ifu_head_pc
  probe_bp_seq_pc=dut.bp_seq_pc
  probe_bp_any_target=dut.bp_any_target
  probe_bp_predict_pc=dut.bp_predict_pc
  probe_btb_hit_fetch=dut.btb_hit_fetch
  probe_btb_rvclo_fetch=dut.btb_rvclo_fetch
  probe_btb_safe_fetch=dut.btb_safe_fetch
  probe_btb_is_cond_fetch=dut.btb_is_cond_fetch
  probe_btb_dir_ok=dut.btb_dir_ok
  probe_entered_high_ff=dut.entered_high_ff
  probe_imem_handshake_done=dut.imem_handshake_done
  probe_imem_resp_received=dut.imem_resp_received
  probe_ifu_fsm_fetch=dut.ifu_fsm_fetch
  probe_q_ocpd_h=dut.q_ocpd_h
  probe_q_wptr=dut.q_wptr
  probe_q_rptr=dut.q_rptr
  probe_q_rptr_next=dut.q_rptr_next
  probe_q_wptr_next=dut.q_wptr_next
  probe_q_is_empty=dut.q_is_empty
  probe_q_flush_req=dut.q_flush_req
  probe_q_wr_en=dut.q_wr_en
  probe_q_wr_full=dut.q_wr_full
  probe_q_rd_vd=dut.q_rd_vd
  probe_q_rd_hword=dut.q_rd_hword
  probe_q_head_is_rvc=dut.q_head_is_rvc
  probe_q_head_is_rvi=dut.q_head_is_rvi
  probe_bp_instr_consumed=dut.bp_instr_consumed
  probe_ifu_head_pc_upd=dut.ifu_head_pc_upd
  probe_steer_resp=dut.steer_resp
  probe_steer_rvclo_resp=dut.steer_rvclo_resp
  probe_steer_straddle_resp=dut.steer_straddle_resp
  probe_steer_fifo=dut.steer_fifo
  probe_steer_fifo_rvclo=dut.steer_fifo_rvclo
  probe_steer_fifo_straddle=dut.steer_fifo_straddle
  probe_steer_fifo_wptr=dut.steer_fifo_wptr
  probe_q_steered_head=dut.q_steered_head
  probe_q_steered_rvclo_head=dut.q_steered_rvclo_head
  probe_q_steered_straddle_head=dut.q_steered_straddle_head
  probe_bp_rvclo_pos=dut.bp_rvclo_pos
  probe_bp_straddle_pos=dut.bp_straddle_pos
  probe_bp_steer_hit=dut.bp_steer_hit
  probe_bp_is_branch=dut.bp_is_branch
  probe_bp_predict_taken=dut.bp_predict_taken
  probe_bp_ends_on_word=dut.bp_ends_on_word
  probe_btb_target_fetch=dut.btb_target_fetch
  probe_straddle_pend_tgt_ff=dut.straddle_pend_tgt_ff
  probe_straddle_pend_unal_ff=dut.straddle_pend_unal_ff
  probe_imem_addr_ff=dut.imem_addr_ff
  probe_imem_pnd_txns_cnt=dut.imem_pnd_txns_cnt
  probe_imem_resp_discard_cnt=dut.imem_resp_discard_cnt
  probe_new_pc_unaligned_ff=dut.new_pc_unaligned_ff
)
CONNECT=""
for p in "${PROBES[@]}"; do
  CONNECT="$CONNECT; connect -set ${p%%=*} ${p##*=}"
done

# Provenance
{
  echo "date_utc=$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  echo "repo_head=$(git -C "$REPO" rev-parse HEAD 2>/dev/null || echo unknown)"
  echo "yosys_version=$(yosys -V 2>/dev/null | head -1)"
  echo "z3_version=$(z3 --version 2>/dev/null | head -1)"
  echo "config=BHT16/BTB8/IBTB8/RAS4; DEPTH=$DEPTH COV_DEPTH=$COV_DEPTH"
  echo "target_cfg=-DSCR1_CFG_RV32IMC_MAX (SCR1_NO_DEC_STAGE undefined; F18/OI-02 excluded config not built)"
  echo "--- sha256 committed RTL ---"
  sha256sum "$RTL/core/pipeline/scr1_pipe_ifu.sv" "$RTL/core/pipeline/scr1_pipe_bpred.sv" \
            "$RTL/core/pipeline/scr1_pipe_bht.sv" "$RTL/core/pipeline/scr1_pipe_btb.sv" \
            "$RTL/core/pipeline/scr1_pipe_ibtb.sv" "$RTL/core/pipeline/scr1_pipe_ras.sv" \
            "$RTL/includes/scr1_arch_description.svh"
  echo "--- diff of prepared IFU include copy (small table config) ---"
  diff -u "$RTL/includes/scr1_arch_description.svh" "$WORK/inc_ifu/scr1_arch_description.svh" || true
} > "$WORK/provenance.txt" 2>&1

echo "== Building IFU integration miter (BHT16/BTB8/IBTB8/RAS4) =="
( cd "$WORK" && yosys -p "read_verilog -formal -sv -DSCR1_CFG_RV32IMC_MAX -Iinc_ifu rtl/bht.sv rtl/btb.sv rtl/ibtb.sv rtl/ras.sv rtl/bpred.sv rtl/ifu.sv harness/fv_ifu.sv; hierarchy -top fv_ifu; proc; flatten$CONNECT; prep -top fv_ifu; async2sync; dffunmap; write_smt2 -wires ifu.smt2" > ifu.build.log 2>&1 )
BUILD_RC=$?
if [ ! -s "$WORK/ifu.smt2" ]; then
  echo "ERROR: build failed (rc=$BUILD_RC)"; grep -n -E "ERROR|Warning: .*width" "$WORK/ifu.build.log" | head -20; tail -20 "$WORK/ifu.build.log"; exit 3
fi
echo "build ok: $(stat -c%s "$WORK/ifu.smt2") bytes smt2; rc=$BUILD_RC"
grep -c "Warning" "$WORK/ifu.build.log" | sed 's/^/yosys warnings: /'
grep -n -i "width" "$WORK/ifu.build.log" | head -10 || true
# Config sanity: target RV32IMC_MAX must NOT elaborate the NO_DEC_STAGE bypass
# path or the CLKCTRL_EN port; a bypass hit here means the config flag was lost.
BYPASS_HITS=$(grep -c "instr_bypass" "$WORK/ifu.smt2" || true)
CLKCTRL_HITS=$(grep -c "ifu2pipe_imem_txns_pnd_o" "$WORK/ifu.smt2" || true)
echo "config check: instr_bypass_hits=$BYPASS_HITS (expect 0) ifu2pipe_imem_txns_pnd_hits=$CLKCTRL_HITS (expect 0)"
if [ "$BYPASS_HITS" != "0" ] || [ "$CLKCTRL_HITS" != "0" ]; then
  echo "ERROR: target config not applied (NO_DEC_STAGE / CLKCTRL_EN path present)"; exit 4
fi

FAIL=0
t0=$(date +%s%3N)
timeout "$BMC_TIMEOUT" yosys-smtbmc -s z3 -t "$DEPTH" "$WORK/ifu.smt2" > "$WORK/ifu.bmc.log" 2>&1
RC=$?
t1=$(date +%s%3N)
if grep -q "Status: PASSED" "$WORK/ifu.bmc.log"; then
  echo "ifu.BMC  PROVEN(bounded) depth $DEPTH; $((t1-t0))ms"
else
  echo "ifu.BMC  FAIL/INCOMPLETE rc=$RC; $((t1-t0))ms"
  grep -m 20 -E "Assert failed|Status|ERROR" "$WORK/ifu.bmc.log" || tail -10 "$WORK/ifu.bmc.log"
  FAIL=1
fi
if [ "${KEEP_WORK:-0}" = "1" ] || [ "$FAIL" = "1" ]; then cp "$WORK/ifu.bmc.log" /tmp/fv_ifu_bmc.log; fi

if [ "$WITH_COV" = "1" ]; then
  t0=$(date +%s%3N)
  timeout "$COV_TIMEOUT" yosys-smtbmc -s z3 -c -t "$COV_DEPTH" "$WORK/ifu.smt2" > "$WORK/ifu.cov.log" 2>&1
  RC=$?
  t1=$(date +%s%3N)
  HITS=$(grep -c "Reached cover statement" "$WORK/ifu.cov.log" || true)
  if grep -q "Status: PASSED" "$WORK/ifu.cov.log" && [ "$HITS" = "$COV_EXPECT" ]; then
    echo "ifu.COV  HIT $HITS/$COV_EXPECT cover(s) reached depth $COV_DEPTH; $((t1-t0))ms"
  else
    echo "ifu.COV  FAIL/INCOMPLETE hits=$HITS/$COV_EXPECT rc=$RC; $((t1-t0))ms"
    cp "$WORK/ifu.cov.log" /tmp/fv_ifu_cov.log
    FAIL=1
  fi
else
  echo "ifu.COV  skipped (WITH_COV=0; BMC-only run)"
fi

if [ "${WITH_IND:-0}" = "1" ]; then
  t0=$(date +%s%3N)
  timeout "$IND_TIMEOUT" yosys-smtbmc -s z3 -i -t 2 "$WORK/ifu.smt2" > "$WORK/ifu.ind.log" 2>&1
  RC=$?
  t1=$(date +%s%3N)
  if grep -q "Temporal induction successful" "$WORK/ifu.ind.log" && grep -q "Status: PASSED" "$WORK/ifu.ind.log"; then
    echo "ifu.IND  PROVEN(unbounded) k-induction; $((t1-t0))ms"
  else
    echo "ifu.IND  FAIL/TIMEOUT rc=$RC; $((t1-t0))ms (bounded BMC result stands)"
  fi
fi

# --- IFU mutations ("teeth") for FV-014 safe/rvclo class gating ------------
if [ "$WITH_MUT" = "1" ]; then
  echo "== IFU mutation checks (expected: FAIL / counterexample) =="
  python3 - "$WORK" <<'PY'
import sys, os
w = sys.argv[1]
src = open(os.path.join(w, "rtl/ifu.sv")).read()
muts = [
 # rvc_low squash ignores that THIS word was steered for an rvc_low branch
 # -> any RVC branch in the low half commits/squashes (safe-class gating teeth).
 ("rvclo_nosteer",
  "assign bp_rvclo_pos       = q_steered_rvclo_head & q_head_is_rvc & ~ifu_head_pc[1];",
  "assign bp_rvclo_pos       = q_head_is_rvc & ~ifu_head_pc[1];"),
 # ends-on-word classification wrong for RVC at the odd half (safe class teeth).
 ("safe_ends_position",
  "assign bp_ends_on_word    = ~(ifu_head_pc[1] ^ q_head_is_rvc);",
  "assign bp_ends_on_word    = ~(ifu_head_pc[1] | q_head_is_rvc);"),
]
for name, old, new in muts:
    if src.count(old) != 1:
        raise SystemExit(f"mutation {name}: pattern matched {src.count(old)} times")
    open(os.path.join(w, f"rtl/ifu_{name}.sv"), "w").write(src.replace(old, new))
PY
  for m in rvclo_nosteer safe_ends_position; do
    ( cd "$WORK" && yosys -p "read_verilog -formal -sv -DSCR1_CFG_RV32IMC_MAX -Iinc_ifu rtl/bht.sv rtl/btb.sv rtl/ibtb.sv rtl/ras.sv rtl/bpred.sv rtl/ifu_${m}.sv harness/fv_ifu.sv; hierarchy -top fv_ifu; proc; flatten$CONNECT; prep -top fv_ifu; async2sync; dffunmap; write_smt2 -wires mut_${m}.smt2" > "mut_${m}.build.log" 2>&1 )
    if [ ! -s "$WORK/mut_${m}.smt2" ]; then
      echo "mut.$m  BUILD_FAIL  see mut_${m}.build.log"; FAIL=1; continue
    fi
    timeout "$MUT_TIMEOUT" yosys-smtbmc -s z3 -t "$MUT_DEPTH" "$WORK/mut_${m}.smt2" > "$WORK/mut_${m}.log" 2>&1
    RC=$?
    if grep -q "Status: FAILED" "$WORK/mut_${m}.log"; then
      line=$(grep -m1 "Assert failed" "$WORK/mut_${m}.log" | sed 's/^##[[:space:]]*//')
      echo "mut.$m  CAUGHT  $line"
    else
      echo "mut.$m  MISSED  rc=$RC; see log"
      cp "$WORK/mut_${m}.log" /tmp/fv_ifu_mut_${m}.log
      FAIL=1
    fi
  done
else
  echo "== IFU mutation checks skipped (WITH_MUT=0) =="
fi

echo "== Provenance =="
grep -E "^(date_utc|repo_head|yosys_version|z3_version|config)=" "$WORK/provenance.txt"
if [ "$FAIL" = "0" ]; then
  echo "FORMAL_INTEGRATION: PASSED (bounded BMC depth $DEPTH; covers=$WITH_COV mutations=$WITH_MUT; NOT unbounded)"
  exit 0
else
  echo "FORMAL_INTEGRATION: FAILURES PRESENT"
  exit 1
fi
