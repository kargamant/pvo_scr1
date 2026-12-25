#!/usr/bin/env bash
# FORMAL4 experiment: IFU integration miter with DEFAULT predictor sizes
# (BHT 1024, BTB 256, IBTB 64, RAS 4).  Target config -DSCR1_CFG_RV32IMC_MAX.
# Only harness/include copies are adjusted in the temporary work dir:
#   - include copy: default sizes (no small-config override)
#   - fv_ifu copy: BHT_IDX_W 4 -> 10
# Committed RTL untouched.  Usage: ./run_default_ifu.sh (env DEPTHS="1 2" TIMEOUT=180)
set -u
export PATH="$HOME/.local/bin:$PATH"
FORMAL="$(cd "$(dirname "$0")/.." && pwd)"
REPO="$(cd "$FORMAL/../../.." && pwd)"
RTL="$REPO/scr1/src"
DEPTHS="${DEPTHS:-1 2}"
TIMEOUT="${TIMEOUT:-180}"
OUT="${OUT:-/tmp/formal4_ifu}"
mkdir -p "$OUT"
WRAP="$(mktemp -d /tmp/formal4_z3wrap.XXXXXX)"
cat > "$WRAP/z3" <<'W'
#!/bin/sh
exec /usr/bin/time -f 'Z3_MAXRSS_KB=%M' -o "${Z3_RSS_LOG:-/dev/null}" /home/toast/.local/bin/z3 "$@"
W
chmod +x "$WRAP/z3"
export PATH="$WRAP:$PATH"
WORK="$(mktemp -d /tmp/formal4_ifu_work.XXXXXX)"
trap 'rm -rf "$WORK" "$WRAP"' EXIT
mkdir -p "$WORK/inc" "$WORK/rtl" "$WORK/harness"
cp "$RTL"/includes/* "$WORK/inc/"
cp "$FORMAL/fv_ifu.sv" "$WORK/harness/fv_ifu.sv"
python3 - "$WORK/harness/fv_ifu.sv" <<'PY'
import sys
p = sys.argv[1]; s = open(p).read()
old = "localparam int unsigned BHT_IDX_W  = 4;   // SCR1_BP_BHT_IDX_W for BHT=16"
new = "localparam int unsigned BHT_IDX_W  = 10;  // FORMAL4 default (BHT=1024)"
assert s.count(old) == 1
open(p, "w").write(s.replace(old, new))
PY
cp "$RTL/core/pipeline/scr1_pipe_bht.sv"   "$WORK/rtl/bht.sv"
cp "$RTL/core/pipeline/scr1_pipe_bpred.sv" "$WORK/rtl/bpred.sv"
python3 "$FORMAL/rtl_prepare.py" btb  "$RTL/core/pipeline/scr1_pipe_btb.sv"  "$WORK/rtl/btb.sv"
python3 "$FORMAL/rtl_prepare.py" ibtb "$RTL/core/pipeline/scr1_pipe_ibtb.sv" "$WORK/rtl/ibtb.sv"
python3 "$FORMAL/rtl_prepare.py" ras  "$RTL/core/pipeline/scr1_pipe_ras.sv"  "$WORK/rtl/ras.sv"
python3 "$FORMAL/rtl_prepare.py" ifu  "$RTL/core/pipeline/scr1_pipe_ifu.sv"  "$WORK/rtl/ifu.sv"
# default include: original sizes (BHT 1024 / BTB 256 / IBTB 64 / RAS 4); no ifu_inc override
eval "$(sed -n '/^PROBES=(/,/^)/p' "$FORMAL/run_integration.sh")"
CONNECT=""
for p in "${PROBES[@]}"; do CONNECT="$CONNECT; connect -set ${p%%=*} ${p##*=}"; done
echo "== build IFU default (BHT1024/BTB256/IBTB64/RAS4; target config RV32IMC_MAX)"
t0=$(date +%s%3N)
( cd "$WORK" && yosys -p "read_verilog -formal -sv -DSCR1_CFG_RV32IMC_MAX -Iinc rtl/bht.sv rtl/btb.sv rtl/ibtb.sv rtl/ras.sv rtl/bpred.sv rtl/ifu.sv harness/fv_ifu.sv; hierarchy -top fv_ifu; proc; flatten$CONNECT; prep -top fv_ifu; async2sync; dffunmap; write_smt2 -wires ifu_def.smt2" > "$OUT/build.log" 2>&1 )
BRC=$?; t1=$(date +%s%3N)
echo "build rc=$BRC wall_ms=$((t1-t0)) size=$(stat -c%s "$WORK/ifu_def.smt2" 2>/dev/null) warnings=$(grep -c Warning "$OUT/build.log")"
if [ ! -s "$WORK/ifu_def.smt2" ]; then echo "BUILD FAILED"; tail -30 "$OUT/build.log"; exit 4; fi
echo "config check: instr_bypass_hits=$(grep -c instr_bypass "$WORK/ifu_def.smt2" || true) clkctrl_hits=$(grep -c ifu2pipe_imem_txns_pnd_o "$WORK/ifu_def.smt2" || true)"
for d in $DEPTHS; do
  log="$OUT/ifu_def.d${d}.bmc.log"
  t0=$(date +%s%3N)
  Z3_RSS_LOG="$log.z3time" /usr/bin/time -f 'MAXRSS_KB=%M' -o "$log.time" timeout "$TIMEOUT" yosys-smtbmc -s z3 -t "$d" "$WORK/ifu_def.smt2" > "$log" 2>&1
  rc=$?; t1=$(date +%s%3N)
  st=INCOMPLETE; grep -q 'Status: PASSED' "$log" && st=PASSED; grep -q 'Status: FAILED' "$log" && st=FAILED; [ "$rc" = 124 ] && st=TIMEOUT
  echo "ifu_def depth=$d status=$st rc=$rc wall_ms=$((t1-t0)) $(cat "$log.time" 2>/dev/null) $(cat "$log.z3time" 2>/dev/null) log=$log"
done
