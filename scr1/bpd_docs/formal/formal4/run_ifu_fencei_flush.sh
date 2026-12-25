#!/usr/bin/env bash
# FORMAL4: IFU-level proof of the D-02/OI-13 fix-A wiring:
#   exu2ifu_fencei_i (free input) -> scr1_pipe_ifu.i_btb.btb_flush_i
# Proves (bounded BMC) that after a FENCE.I pulse the BTB valid vector is empty
# at the IFU level.  Only temp harness/RTL copies are edited; committed RTL is
# untouched.  Negative control: IFU copy with i_btb.btb_flush_i tied to 0 must
# FAIL the new assertion.  Small config (BHT16/BTB8/IBTB8/RAS4), target config.
# Usage: ./run_ifu_fencei_flush.sh (env DEPTH=6 COV_DEPTH=8 TIMEOUT=180)
set -u
export PATH="$HOME/.local/bin:$PATH"
FORMAL="$(cd "$(dirname "$0")/.." && pwd)"
REPO="$(cd "$FORMAL/../../.." && pwd)"
RTL="$REPO/scr1/src"
DEPTH="${DEPTH:-6}"; COV_DEPTH="${COV_DEPTH:-8}"; TIMEOUT="${TIMEOUT:-180}"
WITH_COV="${WITH_COV:-1}"
OUT="${OUT:-/tmp/formal4_ifuflush}"; mkdir -p "$OUT"
WORK="$(mktemp -d /tmp/formal4_ifuflush_work.XXXXXX)"; trap 'rm -rf "$WORK"' EXIT
mkdir -p "$WORK/inc" "$WORK/inc_ifu" "$WORK/rtl" "$WORK/harness"
cp "$RTL"/includes/* "$WORK/inc/"
cp "$RTL"/includes/* "$WORK/inc_ifu/"
cp "$FORMAL/fv_ifu.sv" "$WORK/harness/fv_ifu.sv"
cp "$RTL/core/pipeline/scr1_pipe_bht.sv"   "$WORK/rtl/bht.sv"
cp "$RTL/core/pipeline/scr1_pipe_bpred.sv" "$WORK/rtl/bpred.sv"
python3 "$FORMAL/rtl_prepare.py" btb  "$RTL/core/pipeline/scr1_pipe_btb.sv"  "$WORK/rtl/btb.sv"
python3 "$FORMAL/rtl_prepare.py" ibtb "$RTL/core/pipeline/scr1_pipe_ibtb.sv" "$WORK/rtl/ibtb.sv"
python3 "$FORMAL/rtl_prepare.py" ras  "$RTL/core/pipeline/scr1_pipe_ras.sv"  "$WORK/rtl/ras.sv"
python3 "$FORMAL/rtl_prepare.py" ifu  "$RTL/core/pipeline/scr1_pipe_ifu.sv"  "$WORK/rtl/ifu.sv"
python3 "$FORMAL/rtl_prepare.py" ifu_inc "$WORK/inc/scr1_arch_description.svh" "$WORK/inc_ifu/scr1_arch_description.svh"
python3 - "$WORK/harness/fv_ifu.sv" <<'PY'
import sys
p = sys.argv[1]; s = open(p).read()
reps = [
 (".exu2ifu_fencei_i             (1'b0),   // D-02/OI-13: flush path is SMC-tested, not in this integration proof",
  ".exu2ifu_fencei_i             (exu2ifu_fencei_i), // FORMAL4: D-02/OI-13 flush path enabled (free input)"),
 ("    logic                  prev_rst_n;",
  "    logic                  prev_rst_n;\n    logic                  prev_fencei;   // FORMAL4: D-02 flush history\n    logic [7:0]            probe_btb_valid_q; // FORMAL4: i_btb.valid_q (BTB8 small config)"),
 ("        prev_rst_n                    <= rst_n;",
  "        prev_rst_n                    <= rst_n;\n        prev_fencei                   <= exu2ifu_fencei_i;"),
]
for old, new in reps:
    assert s.count(old) == 1, old[:50]
    s = s.replace(old, new)
block = r'''
    // FORMAL4: D-02/OI-13 fix-A wiring at the IFU level.  exu2ifu_fencei_i is a
    // free input; the IFU connects it to i_btb.btb_flush_i.  After a FENCE.I
    // pulse the BTB valid vector must be empty (no stale target can hit).
    always @(posedge clk) begin
        if (past_valid && rst_n && prev_rst_n && prev_fencei) begin
            assert (probe_btb_valid_q == 8'd0);
        end
    end

    always @(posedge clk) begin
        if (past_valid && rst_n) begin
            cover (exu2ifu_fencei_i && (probe_btb_valid_q != 8'd0));
            cover (prev_fencei && (probe_btb_valid_q == 8'd0));
        end
    end
'''
idx = s.rfind("endmodule")
assert idx != -1
s = s[:idx] + block + "\n" + s[idx:]
open(p, "w").write(s)
PY
eval "$(sed -n '/^PROBES=(/,/^)/p' "$FORMAL/run_integration.sh")"
PROBES+=("probe_btb_valid_q=dut.i_btb.valid_q")
CONNECT=""; for p in "${PROBES[@]}"; do CONNECT="$CONNECT; connect -set ${p%%=*} ${p##*=}"; done
COV_EXPECT=$(grep -cE '^[[:space:]]*cover \(' "$WORK/harness/fv_ifu.sv")
build() { # $1 ifu rtl basename, $2 out smt2
  ( cd "$WORK" && yosys -p "read_verilog -formal -sv -DSCR1_CFG_RV32IMC_MAX -Iinc_ifu rtl/bht.sv rtl/btb.sv rtl/ibtb.sv rtl/ras.sv rtl/bpred.sv rtl/$1 harness/fv_ifu.sv; hierarchy -top fv_ifu; proc; flatten$CONNECT; prep -top fv_ifu; async2sync; dffunmap; write_smt2 -wires $2" > "$OUT/$2.build.log" 2>&1 )
}
echo "== build IFU harness with exu2ifu_fencei_i free (BHT16/BTB8/IBTB8/RAS4; target config)"
t0=$(date +%s%3N); build ifu.sv ifuflush.smt2; brc=$?; t1=$(date +%s%3N)
if [ ! -s "$WORK/ifuflush.smt2" ]; then echo "BUILD FAILED rc=$brc"; tail -30 "$OUT/ifuflush.smt2.build.log"; exit 4; fi
echo "build rc=$brc wall_ms=$((t1-t0)) size=$(stat -c%s "$WORK/ifuflush.smt2") covers_expected=$COV_EXPECT"
echo "config check: instr_bypass_hits=$(grep -c instr_bypass "$WORK/ifuflush.smt2" || true) clkctrl_hits=$(grep -c ifu2pipe_imem_txns_pnd_o "$WORK/ifuflush.smt2" || true)"
t0=$(date +%s%3N); timeout "$TIMEOUT" yosys-smtbmc -s z3 -t "$DEPTH" "$WORK/ifuflush.smt2" > "$OUT/ifuflush.bmc.log" 2>&1; rc=$?; t1=$(date +%s%3N)
st=INCOMPLETE; grep -q 'Status: PASSED' "$OUT/ifuflush.bmc.log" && st=PASSED; grep -q 'Status: FAILED' "$OUT/ifuflush.bmc.log" && st=FAILED; [ "$rc" = 124 ] && st=TIMEOUT
echo "ifuflush.BMC depth=$DEPTH status=$st rc=$rc wall_ms=$((t1-t0)) log=$OUT/ifuflush.bmc.log"
if [ "$st" != PASSED ]; then grep -m10 -E 'Assert failed|Status|ERROR' "$OUT/ifuflush.bmc.log" || tail -10 "$OUT/ifuflush.bmc.log"; fi
if [ "$WITH_COV" = 1 ]; then
  t0=$(date +%s%3N); timeout "$TIMEOUT" yosys-smtbmc -s z3 -c -t "$COV_DEPTH" "$WORK/ifuflush.smt2" > "$OUT/ifuflush.cov.log" 2>&1; rc=$?; t1=$(date +%s%3N)
  hits=$(grep -c 'Reached cover statement' "$OUT/ifuflush.cov.log" || true)
  if grep -q 'Status: PASSED' "$OUT/ifuflush.cov.log" && [ "$hits" = "$COV_EXPECT" ]; then echo "ifuflush.COV HIT $hits/$COV_EXPECT depth=$COV_DEPTH wall_ms=$((t1-t0))"; else echo "ifuflush.COV FAIL/INCOMPLETE hits=$hits/$COV_EXPECT rc=$rc wall_ms=$((t1-t0)) log=$OUT/ifuflush.cov.log"; fi
else echo "ifuflush.COV skipped"; fi
echo "== negative control: i_btb.btb_flush_i tied to 0 (expect FAILED)"
python3 - "$WORK/rtl/ifu.sv" "$WORK/rtl/ifu_noflush.sv" <<'PY'
import sys
s = open(sys.argv[1]).read()
old = ".btb_flush_i      (exu2ifu_fencei_i             ),  // D-02/OI-13: FENCE.I invalidates all entries"
new = ".btb_flush_i      (1'b0),  // NEGATIVE CONTROL: flush disconnected"
assert s.count(old) == 1
open(sys.argv[2], "w").write(s.replace(old, new))
PY
build ifu_noflush.sv noflush.smt2
if [ ! -s "$WORK/noflush.smt2" ]; then echo "mut.build FAILED"; else
  timeout 120 yosys-smtbmc -s z3 -t "$DEPTH" "$WORK/noflush.smt2" > "$OUT/noflush.bmc.log" 2>&1; rc=$?
  if grep -q 'Status: FAILED' "$OUT/noflush.bmc.log"; then echo "mut.ifu_flush_disconnected CAUGHT $(grep -m1 'Assert failed' "$OUT/noflush.bmc.log" | sed 's/^##[[:space:]]*//')"; else echo "mut.ifu_flush_disconnected MISSED rc=$rc log=$OUT/noflush.bmc.log"; fi
fi
