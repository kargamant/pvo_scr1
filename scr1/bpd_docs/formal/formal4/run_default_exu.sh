#!/usr/bin/env bash
# FORMAL4 experiment: EXU training harness with DEFAULT BTB/IBTB sizes
# (BTB 256, IBTB 64; BHT index width stays 10 = default 1024; the BHT table
# itself is not instantiated, as in the original EXU harness).
# Only a harness copy is edited (localparam BTB_P/IBTB_P/IDX_W); committed RTL
# is untouched (rtl_prepare.py representation copies as in run_exu_formal.sh).
# Usage: ./run_default_exu.sh  (env: DEPTHS="2 4" TIMEOUT=180)
set -u
export PATH="$HOME/.local/bin:$PATH"
FORMAL="$(cd "$(dirname "$0")/.." && pwd)"
REPO="$(cd "$FORMAL/../../.." && pwd)"
RTL="$REPO/scr1/src"
DEPTHS="${DEPTHS:-2}"
TIMEOUT="${TIMEOUT:-180}"
OUT="${OUT:-/tmp/formal4_exu}"
mkdir -p "$OUT"
WRAP="$(mktemp -d /tmp/formal4_z3wrap.XXXXXX)"
cat > "$WRAP/z3" <<'W'
#!/bin/sh
exec /usr/bin/time -f 'Z3_MAXRSS_KB=%M' -o "${Z3_RSS_LOG:-/dev/null}" /home/toast/.local/bin/z3 "$@"
W
chmod +x "$WRAP/z3"
export PATH="$WRAP:$PATH"
WORK="$(mktemp -d /tmp/formal4_exu_work.XXXXXX)"
trap 'rm -rf "$WORK" "$WRAP"' EXIT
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
 ("localparam int unsigned BTB_P      = 8;",  "localparam int unsigned BTB_P      = 256; // FORMAL4 default"),
 ("localparam int unsigned BTB_IDX_W  = 3;",  "localparam int unsigned BTB_IDX_W  = 8;   // FORMAL4 default"),
 ("localparam int unsigned IBTB_P     = 8;",  "localparam int unsigned IBTB_P     = 64;  // FORMAL4 default"),
 ("localparam int unsigned IBTB_IDX_W = 3;",  "localparam int unsigned IBTB_IDX_W = 6;   // FORMAL4 default"),
]
for old, new in reps:
    assert s.count(old) == 1, old
    s = s.replace(old, new)
open(p, "w").write(s)
PY
python3 "$FORMAL/rtl_prepare.py" search_ms1 "$WORK/inc/scr1_search_ms1.svh" "$WORK/inc/scr1_search_ms1.svh.new"
mv "$WORK/inc/scr1_search_ms1.svh.new" "$WORK/inc/scr1_search_ms1.svh"
python3 "$FORMAL/rtl_prepare.py" btb  "$RTL/core/pipeline/scr1_pipe_btb.sv"  "$WORK/rtl/btb.sv"
python3 "$FORMAL/rtl_prepare.py" ibtb "$RTL/core/pipeline/scr1_pipe_ibtb.sv" "$WORK/rtl/ibtb.sv"
eval "$(sed -n '/^PROBES=(/,/^)/p' "$FORMAL/run_exu_formal.sh")"
CONNECT=""
for p in "${PROBES[@]}"; do CONNECT="$CONNECT; connect -nomap -set ${p%%=*} ${p##*=}"; done
echo "== build EXU default (BTB256/IBTB64; BHT idx width 10)"
t0=$(date +%s%3N)
( cd "$WORK" && yosys -p "read_verilog -formal -sv -DSCR1_CFG_RV32IMC_MAX -Iinc rtl/idu.sv rtl/ialu.sv rtl/lsu.sv rtl/exu.sv rtl/btb.sv rtl/ibtb.sv harness/fv_exu.sv; hierarchy -top fv_exu; proc; flatten$CONNECT; prep -top fv_exu; async2sync; dffunmap; write_smt2 -wires exu_def.smt2" > "$OUT/build.log" 2>&1 )
BRC=$?; t1=$(date +%s%3N)
echo "build rc=$BRC wall_ms=$((t1-t0)) size=$(stat -c%s "$WORK/exu_def.smt2" 2>/dev/null) warnings=$(grep -c Warning "$OUT/build.log")"
if [ ! -s "$WORK/exu_def.smt2" ]; then echo "BUILD FAILED"; tail -30 "$OUT/build.log"; exit 4; fi
for d in $DEPTHS; do
  log="$OUT/exu_def.d${d}.bmc.log"
  t0=$(date +%s%3N)
  Z3_RSS_LOG="$log.z3time" /usr/bin/time -f 'MAXRSS_KB=%M' -o "$log.time" timeout "$TIMEOUT" yosys-smtbmc -s z3 -t "$d" "$WORK/exu_def.smt2" > "$log" 2>&1
  rc=$?; t1=$(date +%s%3N)
  st=INCOMPLETE; grep -q 'Status: PASSED' "$log" && st=PASSED; grep -q 'Status: FAILED' "$log" && st=FAILED; [ "$rc" = 124 ] && st=TIMEOUT
  echo "exu_def depth=$d status=$st rc=$rc wall_ms=$((t1-t0)) $(cat "$log.time" 2>/dev/null) $(cat "$log.z3time" 2>/dev/null) log=$log"
done
