#!/usr/bin/env bash
# Reproducible formal harness runner for BPU-FV-010 (EXU training legality and
# BHT/BTB/IBTB index/field invariants) + EXU-side FV-009/F-016/F-018/F-019.
#
# Real RTL: scr1_pipe_exu.sv + scr1_pipe_idu.sv + scr1_pipe_ialu.sv +
# scr1_pipe_lsu.sv + scr1_pipe_btb.sv + scr1_pipe_ibtb.sv (target config
# -DSCR1_CFG_RV32IMC_MAX).  BTB/IBTB are instantiated small (P_SIZE=8) and
# driven by the real EXU training outputs; BHT is NOT instantiated (default
# 1024 entries is impractical for BMC) — the BHT update pulse/index/taken
# value are proved at the EXU boundary and BHT table semantics are covered by
# fv_bht.sv.
#
# Only representation/config copies: rtl_prepare.py btb/ibtb (unpacked ->
# packed for probes) and search_ms1 (Yosys-0.71 syntax rewrite of a dead
# include).  Committed RTL is never modified.
#
# Results (see REPORT.md): bounded BMC PASS at DEPTH=4; covers 32/32 at
# COV_DEPTH=5; 7/7 mutations caught.  These are BOUNDED results, NOT
# unbounded proofs.  k-induction is attempted only with WITH_IND=1.
#
# FV-016 (direct-BTB target coherence + limitation) is checked in the same
# harness: coherent training stores target == resolved jb_new_pc; a direct
# taken jump/branch with a matching BTB target has bp_mispredict == 0; and a
# corrupt/mismatching BTB target is NOT detected by the EXU (no target
# comparison is carried) — documented as design limitation BPU-A-025/F-016.
#
# Usage:
#   ./run_exu_formal.sh              # BMC depth 4 + covers depth 5 + 7 mutations (~1 min)
#   DEPTH=5 ./run_exu_formal.sh      # deeper BMC (may time out; see REPORT)
#   WITH_IND=1 ./run_exu_formal.sh   # additionally attempt k-induction (-i -t 2)
#   KEEP_WORK=1 ./run_exu_formal.sh  # keep the temporary work directory
set -u
export PATH="$HOME/.local/bin:$PATH"

FORMAL="$(cd "$(dirname "$0")" && pwd)"
REPO="$(cd "$FORMAL/../../.." && pwd)"
RTL="$REPO/scr1/src"

DEPTH="${DEPTH:-4}"
COV_DEPTH="${COV_DEPTH:-5}"
BMC_TIMEOUT="${BMC_TIMEOUT:-300}"
COV_TIMEOUT="${COV_TIMEOUT:-180}"
MUT_DEPTH="${MUT_DEPTH:-5}"
MUT_TIMEOUT="${MUT_TIMEOUT:-60}"
IND_TIMEOUT="${IND_TIMEOUT:-90}"

command -v yosys >/dev/null || { echo "ERROR: yosys not found"; exit 2; }
command -v yosys-smtbmc >/dev/null || { echo "ERROR: yosys-smtbmc not found"; exit 2; }
command -v z3 >/dev/null || { echo "ERROR: z3 not found"; exit 2; }

WORK="$(mktemp -d /tmp/bpu_formal_exu.XXXXXX)"
cleanup() { if [ "${KEEP_WORK:-0}" = "1" ]; then echo "work dir kept: $WORK"; else rm -rf "$WORK"; fi; }
trap cleanup EXIT

mkdir -p "$WORK/inc" "$WORK/rtl" "$WORK/harness"
cp "$RTL"/includes/* "$WORK/inc/"
cp "$FORMAL/fv_exu.sv" "$WORK/harness/"
cp "$RTL/core/pipeline/scr1_pipe_exu.sv"  "$WORK/rtl/exu.sv"
cp "$RTL/core/pipeline/scr1_pipe_idu.sv"  "$WORK/rtl/idu.sv"
cp "$RTL/core/pipeline/scr1_pipe_ialu.sv" "$WORK/rtl/ialu.sv"
cp "$RTL/core/pipeline/scr1_pipe_lsu.sv"  "$WORK/rtl/lsu.sv"

# Representation-only copies (committed RTL is never modified).
python3 "$FORMAL/rtl_prepare.py" search_ms1 "$WORK/inc/scr1_search_ms1.svh" "$WORK/inc/scr1_search_ms1.svh.new"
mv "$WORK/inc/scr1_search_ms1.svh.new" "$WORK/inc/scr1_search_ms1.svh"
# Expected cover count is read from the harness (kept in sync automatically).
COV_EXPECT=$(grep -cE '^[[:space:]]*cover \(' "$FORMAL/fv_exu.sv")
python3 "$FORMAL/rtl_prepare.py" btb  "$RTL/core/pipeline/scr1_pipe_btb.sv"  "$WORK/rtl/btb.sv"
python3 "$FORMAL/rtl_prepare.py" ibtb "$RTL/core/pipeline/scr1_pipe_ibtb.sv" "$WORK/rtl/ibtb.sv"

# --- config sanity: target config, default BHT index width, gshare off -----
CFG_OK=1
# Target configuration is selected on the yosys command line with
# -DSCR1_CFG_RV32IMC_MAX (same as run_integration.sh); the include itself has
# the recommended-config defines commented out.  Check the default BHT index
# width and gshare-off state used by the index invariant.
grep -q "parameter int unsigned SCR1_BP_BHT_SIZE  = 1024;" "$WORK/inc/scr1_arch_description.svh" || { echo "ERROR: default BHT size is not 1024"; CFG_OK=0; }
if grep -qE "^[[:space:]]*\`define[[:space:]]+SCR1_BP_GSHARE" "$WORK/inc/scr1_arch_description.svh"; then
  echo "ERROR: SCR1_BP_GSHARE is defined; index invariant assumes gshare off"; CFG_OK=0
fi
[ "$CFG_OK" = "1" ] || exit 3

# Observation probes: "probe=dut.signal" pairs connected after flatten with
# -nomap (keeps the probe's pre-existing readers attached to the newly driven
# net; default name mapping otherwise drops the connects for aliased wires).
PROBES=(
  probe_queue=dut.exu_queue
  probe_queue_vd=dut.exu_queue_vd
  probe_exu_rdy=dut.exu_rdy
  probe_exu_exc_req=dut.exu_exc_req
  probe_pc_curr_ff=dut.pc_curr_ff
  probe_bp_index_ff=dut.bp_index_ff
  probe_ialu_cmp=dut.ialu_cmp
  probe_branch_taken=dut.branch_taken
  probe_jb_taken=dut.jb_taken
  probe_jb_new_pc=dut.jb_new_pc
  probe_bp_mispredict=dut.bp_mispredict
  probe_bp_dir_pred=dut.bp_dir_pred
  probe_ras_hit=dut.ras_hit
  probe_ibtb_hit=dut.ibtb_hit
  probe_bp_recover_seq=dut.bp_recover_seq
  probe_pc_curr_transfer=dut.pc_curr_transfer
  probe_pc_curr_next=dut.pc_curr_next
  probe_inc_pc=dut.inc_pc
  probe_init_pc=dut.init_pc
  probe_exu_queue_en=dut.exu_queue_en
  probe_exu_queue_vd_next=dut.exu_queue_vd_next
  probe_exu_bp_ras_vd=dut.exu_bp_ras_vd
  probe_exu_bp_ras_target=dut.exu_bp_ras_target
  probe_exu_bp_ibtb_vd=dut.exu_bp_ibtb_vd
  probe_exu_bp_ibtb_target=dut.exu_bp_ibtb_target
  probe_exu_bp_predicted_taken=dut.exu_bp_predicted_taken
  probe_lsu_exc_req=dut.lsu_exc_req
  probe_lsu_busy=dut.i_lsu.lsu_fsm_curr
  probe_wfi_run_start_ff=dut.wfi_run_start_ff
  probe_btb_valid_q=u_btb.valid_q
  probe_btb_tag_q=u_btb.tag_q
  probe_btb_target_q=u_btb.target_q
  probe_btb_safe_q=u_btb.safe_q
  probe_btb_is_cond_q=u_btb.is_cond_q
  probe_btb_rvclo_q=u_btb.rvclo_q
  probe_btb_bht_index_q=u_btb.bht_index_q
  probe_ibtb_valid_q=u_ibtb.valid_q
  probe_ibtb_tag_q=u_ibtb.tag_q
  probe_ibtb_target_q=u_ibtb.target_q
)
CONNECT=""
for p in "${PROBES[@]}"; do
  CONNECT="$CONNECT; connect -nomap -set ${p%%=*} ${p##*=}"
done

# Provenance
{
  echo "date_utc=$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  echo "repo_head=$(git -C "$REPO" rev-parse HEAD 2>/dev/null || echo unknown)"
  echo "yosys_version=$(yosys -V 2>/dev/null | head -1)"
  echo "z3_version=$(z3 --version 2>/dev/null | head -1)"
  echo "python3_version=$(python3 --version 2>&1)"
  echo "config=-DSCR1_CFG_RV32IMC_MAX; default include BHT=1024 (IDX_W=10), gshare off; BTB/IBTB instantiated P_SIZE=8 (IDX_W=3)"
  echo "--- sha256 committed RTL ---"
  sha256sum "$RTL/core/pipeline/scr1_pipe_exu.sv" "$RTL/core/pipeline/scr1_pipe_idu.sv" \
            "$RTL/core/pipeline/scr1_pipe_ialu.sv" "$RTL/core/pipeline/scr1_pipe_lsu.sv" \
            "$RTL/core/pipeline/scr1_pipe_btb.sv" "$RTL/core/pipeline/scr1_pipe_ibtb.sv" \
            "$RTL/includes/scr1_arch_description.svh" "$RTL/includes/scr1_search_ms1.svh"
  echo "--- diff of prepared search_ms1 include (Yosys-0.71 syntax rewrite of dead helpers) ---"
  diff -u "$RTL/includes/scr1_search_ms1.svh" "$WORK/inc/scr1_search_ms1.svh" || true
  echo "--- diff of prepared btb/ibtb copies (unpacked -> packed only) ---"
  diff -u "$RTL/core/pipeline/scr1_pipe_btb.sv"  "$WORK/rtl/btb.sv"  || true
  diff -u "$RTL/core/pipeline/scr1_pipe_ibtb.sv" "$WORK/rtl/ibtb.sv" || true
} > "$WORK/provenance.txt" 2>&1

# --- build helper ----------------------------------------------------------
build_exu() { # $1=exu rtl basename (in rtl/) $2=out smt2
  ( cd "$WORK" && yosys -p "read_verilog -formal -sv -DSCR1_CFG_RV32IMC_MAX -Iinc rtl/idu.sv rtl/ialu.sv rtl/lsu.sv rtl/$1 rtl/btb.sv rtl/ibtb.sv harness/fv_exu.sv; hierarchy -top fv_exu; proc; flatten$CONNECT; prep -top fv_exu; async2sync; dffunmap; write_smt2 -wires $2" > "$2.build.log" 2>&1 )
}

SUMMARY="$WORK/summary.tsv"
: > "$SUMMARY"
record() { printf '%s\t%s\t%s\n' "$1" "$2" "$3" >> "$SUMMARY"; printf '%-18s %-10s %s\n' "$1" "$2" "$3"; }
now_ms() { date +%s%3N; }
elapsed() { local a=$1 b=$2; echo $((b-a))ms; }

echo "== Building EXU training harness (BHT idx width 10; BTB8/IBTB8) =="
t0=$(now_ms)
build_exu exu.sv exu.smt2
BUILD_RC=$?
t1=$(now_ms)
if [ ! -s "$WORK/exu.smt2" ]; then
  echo "ERROR: build failed (rc=$BUILD_RC); see $WORK/exu.smt2.build.log"; tail -20 "$WORK/exu.smt2.build.log"; exit 4
fi
if grep -q "implicitly declared" "$WORK/exu.smt2.build.log"; then
  echo "ERROR: implicit identifier in harness (typo); see build log"; grep "implicitly declared" "$WORK/exu.smt2.build.log"; exit 4
fi
# Config check: BHT index width is 10; BTB bht_index stored width 10.
echo "build ok: $(stat -c%s "$WORK/exu.smt2") bytes smt2; $(elapsed "$t0" "$t1")"
grep -c "Warning" "$WORK/exu.smt2.build.log" | sed 's/^/yosys warnings: /'

# --- bounded BMC -----------------------------------------------------------
echo "== BMC (bounded, depth $DEPTH; NOT unbounded) =="
t0=$(now_ms)
timeout "$BMC_TIMEOUT" yosys-smtbmc -s z3 -t "$DEPTH" "$WORK/exu.smt2" > "$WORK/exu.bmc.log" 2>&1
RC=$?; t1=$(now_ms)
if grep -q "Status: PASSED" "$WORK/exu.bmc.log"; then
  record "exu.BMC" "PROVEN(B)" "bounded BMC depth $DEPTH; $(elapsed "$t0" "$t1")"
else
  record "exu.BMC" "FAIL" "rc=$RC; $(elapsed "$t0" "$t1"); see log"
  grep -m20 -E "Assert failed|Status|ERROR" "$WORK/exu.bmc.log" || tail -10 "$WORK/exu.bmc.log"
  cp "$WORK/exu.bmc.log" /tmp/fv_exu_bmc.log
fi

# --- covers ----------------------------------------------------------------
echo "== Covers (depth $COV_DEPTH) =="
t0=$(now_ms)
timeout "$COV_TIMEOUT" yosys-smtbmc -s z3 -c -t "$COV_DEPTH" "$WORK/exu.smt2" > "$WORK/exu.cov.log" 2>&1
RC=$?; t1=$(now_ms)
HITS=$(grep -c "Reached cover statement" "$WORK/exu.cov.log" || true)
if grep -q "Status: PASSED" "$WORK/exu.cov.log" && [ "$HITS" = "$COV_EXPECT" ]; then
  record "exu.COV" "HIT" "$HITS/$COV_EXPECT cover(s) reached depth $COV_DEPTH; $(elapsed "$t0" "$t1")"
else
  record "exu.COV" "FAIL" "hits=$HITS/$COV_EXPECT rc=$RC; $(elapsed "$t0" "$t1"); see log"
  cp "$WORK/exu.cov.log" /tmp/fv_exu_cov.log
fi

# --- optional k-induction --------------------------------------------------
if [ "${WITH_IND:-0}" = "1" ]; then
  echo "== k-induction attempt (-i -t 2) =="
  t0=$(now_ms)
  timeout "$IND_TIMEOUT" yosys-smtbmc -s z3 -i -t 2 "$WORK/exu.smt2" > "$WORK/exu.ind.log" 2>&1
  RC=$?; t1=$(now_ms)
  if grep -q "Temporal induction successful" "$WORK/exu.ind.log" && grep -q "Status: PASSED" "$WORK/exu.ind.log"; then
    record "exu.IND" "PROVEN" "unbounded k-induction; $(elapsed "$t0" "$t1")"
  else
    record "exu.IND" "INCOMPLETE" "rc=$RC; $(elapsed "$t0" "$t1") (bounded BMC result stands)"
  fi
else
  echo "== k-induction not attempted (WITH_IND=1 to try; -i -t 2) =="
fi

# --- mutations ("teeth"): mutated EXU copies in $WORK only ------------------
echo "== Mutation checks (expected: FAIL / counterexample) =="
python3 - "$WORK" <<'PY'
import sys, os
w = sys.argv[1]
src = open(os.path.join(w, "rtl/exu.sv")).read()
muts = [
 ("bht_index", "assign exu2ifu_bp_upd_index_o = exu_bp_index;",
  "assign exu2ifu_bp_upd_index_o = exu_bp_index ^ {{(SCR1_BP_BHT_IDX_W-1){1'b0}}, 1'b1};"),
 ("bht_taken", "assign exu2ifu_bp_upd_taken_o = branch_taken;",
  "assign exu2ifu_bp_upd_taken_o = ~branch_taken;"),
 ("btb_nt", "assign btb_train_taken = branch_taken",
  "assign btb_train_taken = exu_queue.branch_req"),
 ("ibtb_direct", "                                    & exu_queue.jump_req\n                                    & (exu_queue.sum2_op == SCR1_SUM2_OP_REG_IMM);",
  "                                    & exu_queue.jump_req\n                                    & 1'b1;"),
 ("bht_nonctrl", "assign exu2ifu_bp_upd_vd_o    = exu_queue_vd & exu_queue.branch_req & exu_rdy;",
  "assign exu2ifu_bp_upd_vd_o    = exu_queue_vd & exu_rdy;"),
 # FV-016 negative controls: corrupt the direct-jump BTB training target, and
 # force a spurious mispredict on direct jumps (target/direction teeth).
 ("btb_target_direct", "assign exu2ifu_bp_btb_upd_target_o = jb_new_pc;",
  "assign exu2ifu_bp_btb_upd_target_o = jb_new_pc ^ (exu_queue.jump_req ? 32'h0000_0004 : 32'h0000_0000);"),
 ("direct_mispredict", "assign bp_mispredict  = (jb_taken ^ bp_dir_pred) & ~ras_hit & ~ibtb_hit;",
  "assign bp_mispredict  = ((jb_taken ^ bp_dir_pred) | (exu_queue.jump_req & (exu_queue.sum2_op == SCR1_SUM2_OP_PC_IMM))) & ~ras_hit & ~ibtb_hit;"),
]
for name, old, new in muts:
    if src.count(old) != 1:
        raise SystemExit(f"mutation {name}: pattern matched {src.count(old)} times")
    # target mutation is on the rtl/exu.sv copy; pbtb is unchanged
    open(os.path.join(w, f"rtl/exu_{name}.sv"), "w").write(src.replace(old, new))
PY
for m in bht_index bht_taken btb_nt ibtb_direct bht_nonctrl btb_target_direct direct_mispredict; do
  build_exu "exu_${m}.sv" "mut_${m}.smt2"
  if [ ! -s "$WORK/mut_${m}.smt2" ]; then record "mut.$m" "BUILD_FAIL" "see mut_${m}.smt2.build.log"; continue; fi
  timeout "$MUT_TIMEOUT" yosys-smtbmc -s z3 -t "$MUT_DEPTH" "$WORK/mut_${m}.smt2" > "$WORK/mut_${m}.log" 2>&1
  RC=$?
  if grep -q "Status: FAILED" "$WORK/mut_${m}.log"; then
    line=$(grep -m1 "Assert failed" "$WORK/mut_${m}.log" | sed 's/^##[[:space:]]*//')
    record "mut.$m" "CAUGHT" "$line"
  else
    record "mut.$m" "MISSED" "rc=$RC; see log"
  fi
done

echo
echo "== Provenance =="
grep -E "^(date_utc|repo_head|yosys_version|z3_version|python3_version|config)=" "$WORK/provenance.txt"
echo "== Result =="
if grep -qE $'\t(FAIL|MISSED|BUILD_FAIL)\t' "$SUMMARY"; then
  echo "RUN_EXU_FORMAL: FAILURES PRESENT"
  exit 1
else
  echo "RUN_EXU_FORMAL: PASSED (bounded BMC, covers, mutations; NOT unbounded)"
  exit 0
fi
