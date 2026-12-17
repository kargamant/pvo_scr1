#!/usr/bin/env bash
# Reproducible formal harness runner for BPU-FV-001..006, 012 (leaf part), 013.
# Configs: BHT=16, BTB=8, IBTB=8, RAS=2/4/8 (P_DEPTH); default sizes are NOT
# covered here (see WITH_DEFAULT=1 and REPORT.md section 6).
# Uses Yosys 0.71 (read_verilog -formal) + yosys-smtbmc + z3 5.4.1.
# The committed RTL under scr1/src/** is read-only: files are copied into a
# temporary work directory; rtl_prepare.py applies only representation-only
# transforms (documented in rtl_prepare.py / REPORT.md).
#
# Usage:
#   ./run_formal.sh                  # leaf proofs (small alias-friendly configs) + covers + mutations
#   WITH_DEFAULT=1 ./run_formal.sh   # additionally attempt default-size configs (may time out; see REPORT)
#   KEEP_WORK=1 ./run_formal.sh      # keep the temporary work directory
set -u
export PATH="$HOME/.local/bin:$PATH"

FORMAL="$(cd "$(dirname "$0")" && pwd)"
REPO="$(cd "$FORMAL/../../.." && pwd)"
RTL="$REPO/scr1/src"

TOOL_TIMEOUT="${TOOL_TIMEOUT:-120}"
DEFAULT_TIMEOUT="${DEFAULT_TIMEOUT:-90}"

command -v yosys >/dev/null || { echo "ERROR: yosys not found"; exit 2; }
command -v yosys-smtbmc >/dev/null || { echo "ERROR: yosys-smtbmc not found"; exit 2; }
command -v z3 >/dev/null || { echo "ERROR: z3 not found"; exit 2; }

WORK="$(mktemp -d /tmp/bpu_formal.XXXXXX)"
cleanup() { if [ "${KEEP_WORK:-0}" = "1" ]; then echo "work dir kept: $WORK"; else rm -rf "$WORK"; fi; }
trap cleanup EXIT

mkdir -p "$WORK/inc" "$WORK/inc_ras" "$WORK/rtl" "$WORK/harness"
cp "$RTL"/includes/* "$WORK/inc/"
cp "$RTL"/includes/* "$WORK/inc_ras/"
cp "$FORMAL"/fv_bht.sv "$FORMAL"/fv_btb.sv "$FORMAL"/fv_ibtb.sv "$FORMAL"/fv_ras.sv "$WORK/harness/"

# --- prepare read-only copies (representation-only transforms) -------------
python3 "$FORMAL/rtl_prepare.py" bht  "$RTL/core/pipeline/scr1_pipe_bht.sv"  "$WORK/rtl/bht.sv"
python3 "$FORMAL/rtl_prepare.py" btb  "$RTL/core/pipeline/scr1_pipe_btb.sv"  "$WORK/rtl/btb.sv"
python3 "$FORMAL/rtl_prepare.py" ibtb "$RTL/core/pipeline/scr1_pipe_ibtb.sv" "$WORK/rtl/ibtb.sv"
python3 "$FORMAL/rtl_prepare.py" ras  "$RTL/core/pipeline/scr1_pipe_ras.sv"  "$WORK/rtl/ras.sv"
# RAS build uses an include copy without the unit-scope SCR1_RAS_DEPTH parameter
# (it shadows the module parameter of the same name in Yosys 0.71; see REPORT §6).
python3 "$FORMAL/rtl_prepare.py" ras_inc "$WORK/inc/scr1_arch_description.svh" "$WORK/inc_ras/scr1_arch_description.svh"

# record provenance / tool versions
{
  echo "date_utc=$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  echo "repo_head=$(git -C "$REPO" rev-parse HEAD 2>/dev/null || echo unknown)"
  echo "yosys_version=$(yosys -V 2>/dev/null | head -1)"
  echo "z3_version=$(z3 --version 2>/dev/null | head -1)"
  echo "python3_version=$(python3 --version 2>&1)"
  echo "--- sha256 committed RTL ---"
  sha256sum "$RTL/core/pipeline/scr1_pipe_bht.sv" "$RTL/core/pipeline/scr1_pipe_btb.sv" \
            "$RTL/core/pipeline/scr1_pipe_ibtb.sv" "$RTL/core/pipeline/scr1_pipe_ras.sv"
  echo "--- diff of prepared copies vs committed (expected: representation only) ---"
  diff -u "$RTL/core/pipeline/scr1_pipe_bht.sv"  "$WORK/rtl/bht.sv"  || true
  diff -u "$RTL/core/pipeline/scr1_pipe_btb.sv"  "$WORK/rtl/btb.sv"  || true
  diff -u "$RTL/core/pipeline/scr1_pipe_ibtb.sv" "$WORK/rtl/ibtb.sv" || true
  diff -u "$RTL/core/pipeline/scr1_pipe_ras.sv"  "$WORK/rtl/ras.sv"  || true
  echo "--- diff of prepared RAS include copy (unit-scope SCR1_RAS_DEPTH removed) ---"
  diff -u "$RTL/includes/scr1_arch_description.svh" "$WORK/inc_ras/scr1_arch_description.svh" || true
} > "$WORK/provenance.txt" 2>&1

SUMMARY="$WORK/summary.tsv"
: > "$SUMMARY"
record() { # id  status  detail
  printf '%s\t%s\t%s\n' "$1" "$2" "$3" >> "$SUMMARY"
  printf '%-22s %-10s %s\n' "$1" "$2" "$3"
}

now_ms() { date +%s%3N; }
elapsed() { local a=$1 b=$2; echo $((b-a))ms; }

# --- smt2 build helpers ----------------------------------------------------
build_bht() { # $1=P_SIZE $2=out
  ( cd "$WORK" && yosys -p "read_verilog -formal -sv -Iinc rtl/bht.sv harness/fv_bht.sv; chparam -set P_SIZE $1 fv_bht; hierarchy -top fv_bht; proc; flatten; connect -set probe_valid_q dut.valid_q; connect -set probe_sat_q dut.sat_q; prep -top fv_bht; async2sync; dffunmap; write_smt2 -wires $2" > "$2.yosys.log" 2>&1 )
}
build_ibtb() {
  ( cd "$WORK" && yosys -p "read_verilog -formal -sv -Iinc rtl/ibtb.sv harness/fv_ibtb.sv; chparam -set P_SIZE $1 fv_ibtb; hierarchy -top fv_ibtb; proc; flatten; connect -set probe_valid_q dut.valid_q; connect -set probe_tag_q dut.tag_q; connect -set probe_target_q dut.target_q; prep -top fv_ibtb; async2sync; dffunmap; write_smt2 -wires $2" > "$2.yosys.log" 2>&1 )
}
build_btb() {
  ( cd "$WORK" && yosys -p "read_verilog -formal -sv -Iinc rtl/btb.sv harness/fv_btb.sv; chparam -set P_SIZE $1 fv_btb; hierarchy -top fv_btb; proc; flatten; connect -set probe_valid_q dut.valid_q; connect -set probe_tag_q dut.tag_q; connect -set probe_target_q dut.target_q; connect -set probe_safe_q dut.safe_q; connect -set probe_is_cond_q dut.is_cond_q; connect -set probe_rvclo_q dut.rvclo_q; connect -set probe_bht_index_q dut.bht_index_q; prep -top fv_btb; async2sync; dffunmap; write_smt2 -wires $2" > "$2.yosys.log" 2>&1 )
}
build_ras() {
  ( cd "$WORK" && yosys -p "read_verilog -formal -sv -Iinc_ras rtl/ras.sv harness/fv_ras.sv; chparam -set P_DEPTH $1 fv_ras; hierarchy -top fv_ras; proc; flatten; connect -set probe_valid_q dut.stack_q_valid; connect -set probe_ra_q dut.stack_q_ra; prep -top fv_ras; async2sync; dffunmap; write_smt2 -wires $2" > "$2.yosys.log" 2>&1 )
}

smt_cmd() { # $1=log $2=timeout $3...=smtbmc args
  local log=$1 tmo=$2; shift 2
  timeout "$tmo" yosys-smtbmc -s z3 "$@" > "$log" 2>&1
}

run_one() { # id smt bmc_depth cov_depth bmc_timeout ind_timeout cov_timeout
  local id=$1 smt=$2 bd=$3 cd=$4 bt=$5 it=$6 ct=$7
  local t0 t1 rc
  t0=$(now_ms); smt_cmd "$WORK/$id.bmc.log" "$bt" -t "$bd" "$WORK/$smt"; rc=$?; t1=$(now_ms)
  if grep -q "Status: PASSED" "$WORK/$id.bmc.log"; then
    record "$id.BMC" "PROVEN" "base depth $bd; $(elapsed "$t0" "$t1")"
  else
    record "$id.BMC" "FAIL" "rc=$rc; $(elapsed "$t0" "$t1"); see $WORK/$id.bmc.log"
  fi
  t0=$(now_ms); smt_cmd "$WORK/$id.ind.log" "$it" -i -t 2 "$WORK/$smt"; rc=$?; t1=$(now_ms)
  if grep -q "Temporal induction successful" "$WORK/$id.ind.log" && grep -q "Status: PASSED" "$WORK/$id.ind.log"; then
    record "$id.IND" "PROVEN" "unbounded (k-induction, smtbmc -i -t 2); $(elapsed "$t0" "$t1")"
  else
    record "$id.IND" "FAIL" "rc=$rc; $(elapsed "$t0" "$t1"); see $WORK/$id.ind.log"
  fi
  t0=$(now_ms); smt_cmd "$WORK/$id.cov.log" "$ct" -c -t "$cd" "$WORK/$smt"; rc=$?; t1=$(now_ms)
  local hits; hits=$(grep -c "Reached cover statement" "$WORK/$id.cov.log" || true)
  if grep -q "Status: PASSED" "$WORK/$id.cov.log"; then
    record "$id.COV" "HIT" "$hits cover(s) reached; $(elapsed "$t0" "$t1")"
  else
    record "$id.COV" "FAIL" "hits=$hits rc=$rc; $(elapsed "$t0" "$t1"); see $WORK/$id.cov.log"
  fi
}

# --- builds for small/config sets -----------------------------------------
build_bht  16 bht16.smt2
build_btb  8  btb8.smt2
build_ibtb 8  ibtb8.smt2
build_ras  2  ras2.smt2
build_ras  4  ras4.smt2
build_ras  8  ras8.smt2
for s in bht16 btb8 ibtb8 ras2 ras4 ras8; do
  [ -s "$WORK/$s.smt2" ] || { echo "ERROR: failed to build $s.smt2"; tail -20 "$WORK/$s.smt2.yosys.log"; exit 3; }
done

echo "== Leaf proofs (configs: BHT=16 entries, BTB=8, IBTB=8, RAS=2/4/8) =="
run_one bht16  bht16.smt2  12  12 30 60 30
run_one btb8   btb8.smt2    4   8 40 120 60
run_one ibtb8  ibtb8.smt2   4   8 30 90 60
run_one ras2   ras2.smt2   12  12 30 60 30
run_one ras4   ras4.smt2   12  12 30 60 30
run_one ras8   ras8.smt2   12  12 90 60 30

# --- mutation checks ("teeth"): mutated RTL copies in $WORK only -----------
echo "== Mutation checks (expected: FAIL / counterexample) =="
cp "$WORK/rtl/bht.sv"  "$WORK/rtl/bht_mut.sv"
cp "$WORK/rtl/btb.sv"  "$WORK/rtl/btb_mut.sv"
cp "$WORK/rtl/ibtb.sv" "$WORK/rtl/ibtb_mut.sv"
cp "$WORK/rtl/ras.sv"  "$WORK/rtl/ras_mut.sv"
python3 - "$WORK" <<'PY'
import sys, os
w = sys.argv[1]
def rep(p, old, new, tag):
    s = open(p).read()
    if s.count(old) != 1:
        raise SystemExit(f"mutation {tag}: pattern matched {s.count(old)} times")
    open(p, "w").write(s.replace(old, new))
rep(os.path.join(w, "rtl/bht_mut.sv"),
    "if (sat_cur != 2'b11) sat_q[bht_upd_index_i] <= sat_cur + 2'b01;",
    "sat_q[bht_upd_index_i] <= sat_cur + 2'b01;", "bht-sat")   # remove saturation guard
rep(os.path.join(w, "rtl/btb_mut.sv"),
    "assign btb_hit_o       = valid_q[rd_idx] & (tag_q[rd_idx] == rd_tag);",
    "assign btb_hit_o       = valid_q[rd_idx];", "btb-tag")    # ignore tag on hit
rep(os.path.join(w, "rtl/ibtb_mut.sv"),
    "assign ibtb_hit_o    = valid_q[rd_idx] & (tag_q[rd_idx] == rd_tag);",
    "assign ibtb_hit_o    = valid_q[rd_idx];", "ibtb-tag")     # ignore tag on hit
rep(os.path.join(w, "rtl/ras_mut.sv"),
    "        stack_d_valid[SCR1_RAS_DEPTH-1:1] = stack_q_valid[SCR1_RAS_DEPTH-2:0];\n        stack_d_ra[SCR1_RAS_DEPTH-1:1]    = stack_q_ra[SCR1_RAS_DEPTH-2:0];",
    "        // MUTATION: push does not shift older entries down", "ras-push")
PY
build_bht_mut()  { ( cd "$WORK" && yosys -p "read_verilog -formal -sv -Iinc rtl/bht_mut.sv harness/fv_bht.sv; chparam -set P_SIZE 16 fv_bht; hierarchy -top fv_bht; proc; flatten; connect -set probe_valid_q dut.valid_q; connect -set probe_sat_q dut.sat_q; prep -top fv_bht; async2sync; dffunmap; write_smt2 -wires bht_mut.smt2" > bht_mut.smt2.yosys.log 2>&1 ); }
build_btb_mut()  { ( cd "$WORK" && yosys -p "read_verilog -formal -sv -Iinc rtl/btb_mut.sv harness/fv_btb.sv; chparam -set P_SIZE 8 fv_btb; hierarchy -top fv_btb; proc; flatten; connect -set probe_valid_q dut.valid_q; connect -set probe_tag_q dut.tag_q; connect -set probe_target_q dut.target_q; connect -set probe_safe_q dut.safe_q; connect -set probe_is_cond_q dut.is_cond_q; connect -set probe_rvclo_q dut.rvclo_q; connect -set probe_bht_index_q dut.bht_index_q; prep -top fv_btb; async2sync; dffunmap; write_smt2 -wires btb_mut.smt2" > btb_mut.smt2.yosys.log 2>&1 ); }
build_ibtb_mut() { ( cd "$WORK" && yosys -p "read_verilog -formal -sv -Iinc rtl/ibtb_mut.sv harness/fv_ibtb.sv; chparam -set P_SIZE 8 fv_ibtb; hierarchy -top fv_ibtb; proc; flatten; connect -set probe_valid_q dut.valid_q; connect -set probe_tag_q dut.tag_q; connect -set probe_target_q dut.target_q; prep -top fv_ibtb; async2sync; dffunmap; write_smt2 -wires ibtb_mut.smt2" > ibtb_mut.smt2.yosys.log 2>&1 ); }
build_ras_mut()  { ( cd "$WORK" && yosys -p "read_verilog -formal -sv -Iinc_ras rtl/ras_mut.sv harness/fv_ras.sv; chparam -set P_DEPTH 4 fv_ras; hierarchy -top fv_ras; proc; flatten; connect -set probe_valid_q dut.stack_q_valid; connect -set probe_ra_q dut.stack_q_ra; prep -top fv_ras; async2sync; dffunmap; write_smt2 -wires ras_mut.smt2" > ras_mut.smt2.yosys.log 2>&1 ); }
build_bht_mut; build_btb_mut; build_ibtb_mut; build_ras_mut
for pair in "bht_mut:8" "btb_mut:4" "ibtb_mut:4" "ras_mut:8"; do
  m=${pair%%:*}; d=${pair##*:}
  timeout 60 yosys-smtbmc -s z3 -t "$d" "$WORK/$m.smt2" > "$WORK/$m.log" 2>&1; rc=$?
  if grep -q "Status: FAILED" "$WORK/$m.log"; then
    line=$(grep -m1 "Assert failed" "$WORK/$m.log" | sed 's/^##[[:space:]]*//')
    record "mut.$m" "CAUGHT" "$line"
  else
    record "mut.$m" "MISSED" "rc=$rc; see $WORK/$m.log"
  fi
done

# --- optional default-config attempts -------------------------------------
if [ "${WITH_DEFAULT:-0}" = "1" ]; then
  echo "== Default-config attempts (may time out; timeout=${DEFAULT_TIMEOUT}s) =="
  build_bht  1024 bht_def.smt2
  build_ibtb 64   ibtb_def.smt2
  build_btb  256  btb_def.smt2
  for spec in "bht_def.smt2:8" "ibtb_def.smt2:4" "btb_def.smt2:4"; do
    s=${spec%%:*}; d=${spec##*:}
    timeout "$DEFAULT_TIMEOUT" yosys-smtbmc -s z3 -t "$d" "$WORK/$s" > "$WORK/$s.bmc.log" 2>&1; rc=$?
    if grep -q "Status: PASSED" "$WORK/$s.bmc.log"; then record "default.$s" "BOUNDED" "depth $d"; else record "default.$s" "TIMEOUT/INCOMPLETE" "depth $d rc=$rc"; fi
  done
fi

echo
echo "== Provenance =="
grep -E "^(date_utc|repo_head|yosys_version|z3_version|python3_version)=" "$WORK/provenance.txt"
echo "== Summary file =="
echo "$SUMMARY"
echo "== Result =="
if grep -qE $'\t(FAIL|MISSED)\t' "$SUMMARY"; then
  echo "FORMAL_RUN: FAILURES PRESENT"
  exit 1
else
  echo "FORMAL_RUN: PASSED (leaf proofs, covers, mutations)"
  exit 0
fi
