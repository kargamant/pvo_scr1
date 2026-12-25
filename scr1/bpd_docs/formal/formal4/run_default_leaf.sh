#!/usr/bin/env bash
# FORMAL4 experiment: leaf harnesses at DEFAULT sizes (BHT 1024, BTB 256,
# IBTB 64, RAS 4).  Committed RTL is untouched: rtl_prepare.py copies/
# representation-only transforms are used exactly as in run_formal.sh.
# Usage: ./run_default_leaf.sh [config...]   (default: bht1024 btb256 ibtb64 ras4)
# Env: DEPTHS="2 4"; TIMEOUT=120 (per BMC/ind run, seconds)
set -u
export PATH="$HOME/.local/bin:$PATH"
FORMAL="$(cd "$(dirname "$0")/.." && pwd)"
REPO="$(cd "$FORMAL/../../.." && pwd)"
RTL="$REPO/scr1/src"
DEPTHS="${DEPTHS:-2 4}"
TIMEOUT="${TIMEOUT:-120}"
WITH_IND="${WITH_IND:-1}"
OUT="${OUT:-/tmp/formal4_leaf}"
mkdir -p "$OUT"
WRAP="$(mktemp -d /tmp/formal4_z3wrap.XXXXXX)"
cat > "$WRAP/z3" <<'W'
#!/bin/sh
exec /usr/bin/time -f 'Z3_MAXRSS_KB=%M' -o "${Z3_RSS_LOG:-/dev/null}" /home/toast/.local/bin/z3 "$@"
W
chmod +x "$WRAP/z3"
export PATH="$WRAP:$PATH"
WORK="$(mktemp -d /tmp/formal4_leaf_work.XXXXXX)"
trap 'rm -rf "$WORK" "$WRAP"' EXIT
mkdir -p "$WORK/inc" "$WORK/inc_ras" "$WORK/rtl" "$WORK/harness"
cp "$RTL"/includes/* "$WORK/inc/"
cp "$RTL"/includes/* "$WORK/inc_ras/"
cp "$FORMAL"/fv_bht.sv "$FORMAL"/fv_btb.sv "$FORMAL"/fv_ibtb.sv "$FORMAL"/fv_ras.sv "$WORK/harness/"
python3 "$FORMAL/rtl_prepare.py" bht  "$RTL/core/pipeline/scr1_pipe_bht.sv"  "$WORK/rtl/bht.sv"
python3 "$FORMAL/rtl_prepare.py" btb  "$RTL/core/pipeline/scr1_pipe_btb.sv"  "$WORK/rtl/btb.sv"
python3 "$FORMAL/rtl_prepare.py" ibtb "$RTL/core/pipeline/scr1_pipe_ibtb.sv" "$WORK/rtl/ibtb.sv"
python3 "$FORMAL/rtl_prepare.py" ras  "$RTL/core/pipeline/scr1_pipe_ras.sv"  "$WORK/rtl/ras.sv"
python3 "$FORMAL/rtl_prepare.py" ras_inc "$WORK/inc/scr1_arch_description.svh" "$WORK/inc_ras/scr1_arch_description.svh"

build_bht()  { ( cd "$WORK" && yosys -p "read_verilog -formal -sv -Iinc rtl/bht.sv harness/fv_bht.sv; chparam -set P_SIZE $1 fv_bht; hierarchy -top fv_bht; proc; flatten; connect -set probe_valid_q dut.valid_q; connect -set probe_sat_q dut.sat_q; prep -top fv_bht; async2sync; dffunmap; write_smt2 -wires $2" > "$2.yosys.log" 2>&1 ); }
build_ibtb() { ( cd "$WORK" && yosys -p "read_verilog -formal -sv -Iinc rtl/ibtb.sv harness/fv_ibtb.sv; chparam -set P_SIZE $1 fv_ibtb; hierarchy -top fv_ibtb; proc; flatten; connect -set probe_valid_q dut.valid_q; connect -set probe_tag_q dut.tag_q; connect -set probe_target_q dut.target_q; prep -top fv_ibtb; async2sync; dffunmap; write_smt2 -wires $2" > "$2.yosys.log" 2>&1 ); }
build_btb()  { ( cd "$WORK" && yosys -p "read_verilog -formal -sv -Iinc rtl/btb.sv harness/fv_btb.sv; chparam -set P_SIZE $1 fv_btb; hierarchy -top fv_btb; proc; flatten; connect -set probe_valid_q dut.valid_q; connect -set probe_tag_q dut.tag_q; connect -set probe_target_q dut.target_q; connect -set probe_safe_q dut.safe_q; connect -set probe_is_cond_q dut.is_cond_q; connect -set probe_rvclo_q dut.rvclo_q; connect -set probe_bht_index_q dut.bht_index_q; prep -top fv_btb; async2sync; dffunmap; write_smt2 -wires $2" > "$2.yosys.log" 2>&1 ); }
build_ras()  { ( cd "$WORK" && yosys -p "read_verilog -formal -sv -Iinc_ras rtl/ras.sv harness/fv_ras.sv; chparam -set P_DEPTH $1 fv_ras; hierarchy -top fv_ras; proc; flatten; connect -set probe_valid_q dut.stack_q_valid; connect -set probe_ra_q dut.stack_q_ra; prep -top fv_ras; async2sync; dffunmap; write_smt2 -wires $2" > "$2.yosys.log" 2>&1 ); }

run_one() { # name smt depth
  local name=$1 smt=$WORK/$2 d=$3
  local log="$OUT/${name}.d${d}.bmc.log"
  local t0 t1 rc rss
  t0=$(date +%s%3N)
  Z3_RSS_LOG="$log.z3time" /usr/bin/time -f 'MAXRSS_KB=%M' -o "$log.time" timeout "$TIMEOUT" yosys-smtbmc -s z3 -t "$d" "$smt" > "$log" 2>&1
  rc=$?; t1=$(date +%s%3N)
  status=INCOMPLETE
  grep -q 'Status: PASSED' "$log" && status=PASSED
  grep -q 'Status: FAILED' "$log" && status=FAILED
  [ "$rc" = 124 ] && status=TIMEOUT
  echo "$name depth=$d status=$status rc=$rc wall_ms=$((t1-t0)) $(cat "$log.time" 2>/dev/null) $(cat "$log.z3time" 2>/dev/null) smt2_bytes=$(stat -c%s "$smt" 2>/dev/null) log=$log"
}
run_ind() { # name smt
  local name=$1 smt=$WORK/$2
  local log="$OUT/${name}.ind.log"
  local t0 t1 rc
  t0=$(date +%s%3N)
  Z3_RSS_LOG="$log.z3time" /usr/bin/time -f 'MAXRSS_KB=%M' -o "$log.time" timeout "$TIMEOUT" yosys-smtbmc -s z3 -i -t 2 "$smt" > "$log" 2>&1
  rc=$?; t1=$(date +%s%3N)
  status=INCOMPLETE
  grep -q 'Status: PASSED' "$log" && status=PASSED
  grep -q 'Status: FAILED' "$log" && status=FAILED
  [ "$rc" = 124 ] && status=TIMEOUT
  echo "$name k-induction(-i -t 2) status=$status rc=$rc wall_ms=$((t1-t0)) $(cat "$log.time" 2>/dev/null) log=$log"
}

CFGS="${*:-bht1024 btb256 ibtb64 ras4}"
for cfg in $CFGS; do
  case $cfg in
    bht1024) echo "== build bht P_SIZE=1024"; t0=$(date +%s%3N); build_bht 1024 bht1024.smt2; t1=$(date +%s%3N); echo "build bht1024: $((t1-t0))ms size=$(stat -c%s "$WORK/bht1024.smt2" 2>/dev/null)"; for d in $DEPTHS; do run_one bht1024 bht1024.smt2 "$d"; done; [ "$WITH_IND" = 1 ] && run_ind bht1024 bht1024.smt2 ;;
    btb256)  echo "== build btb P_SIZE=256"; t0=$(date +%s%3N); build_btb 256 btb256.smt2; t1=$(date +%s%3N); echo "build btb256: $((t1-t0))ms size=$(stat -c%s "$WORK/btb256.smt2" 2>/dev/null)"; for d in $DEPTHS; do run_one btb256 btb256.smt2 "$d"; done; [ "$WITH_IND" = 1 ] && run_ind btb256 btb256.smt2 ;;
    ibtb64)  echo "== build ibtb P_SIZE=64"; t0=$(date +%s%3N); build_ibtb 64 ibtb64.smt2; t1=$(date +%s%3N); echo "build ibtb64: $((t1-t0))ms size=$(stat -c%s "$WORK/ibtb64.smt2" 2>/dev/null)"; for d in $DEPTHS; do run_one ibtb64 ibtb64.smt2 "$d"; done; [ "$WITH_IND" = 1 ] && run_ind ibtb64 ibtb64.smt2 ;;
    ras4)    echo "== build ras P_DEPTH=4 (default)"; t0=$(date +%s%3N); build_ras 4 ras4.smt2; t1=$(date +%s%3N); echo "build ras4: $((t1-t0))ms size=$(stat -c%s "$WORK/ras4.smt2" 2>/dev/null)"; run_one ras4 ras4.smt2 12; [ "$WITH_IND" = 1 ] && run_ind ras4 ras4.smt2 ;;
  esac
done
