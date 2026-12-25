#!/usr/bin/env bash
# run_yosys.sh - Yosys 0.71 cross-check / area-breakdown flow for SCR1.
#
# Yosys 0.71 cannot read the baseline RTL as-is (see README.md); yosys_prep.py
# makes a temporary semantics-preserving copy, then this script synthesizes
#   top = scr1_core_top   (core + debug/SCU/IPIC/TDU; excludes TCM/timer/AXI
#                          bridges and the top-level cluster wrapper)
# with:
#   parse       : read_verilog -sv; hierarchy; proc; opt; stat (fast sanity)
#   generic     : synth -top scr1_core_top; stat             (generic gates)
#   xilinx      : synth_xilinx -family xc7 -top scr1_core_top; stat (LUT/FF)
#
# Note: the full scr1_top_axi cannot be mapped by Yosys 0.71 because
# scr1_mem_axi.sv uses arrays of packed structs indexed by a variable
# (req_status[ptr].field); the core-only top avoids that file.  Vivado measures
# the full scr1_top_axi cluster; Yosys is the cross-check / BPU breakdown.
#
# Usage: run_yosys.sh <fixed|prefix> [out_dir]
#   prefix RTL is taken from commit 8b25359 (git archive 8b25359 scr1/src).
# Env: STEPS="parse generic xilinx" (space-separated), YOSYS (default yosys),
#      YOSYS_TIMEOUT (default 900 s per step), YOSYS_BIN (default yosys)
set -uo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
REPO=$(cd "$HERE/../../.." && pwd)
LABEL=${1:-fixed}
case "$LABEL" in
  fixed)  RTL_SRC="$REPO/scr1/src" ;;
  prefix)
    RTL_SRC="/tmp/backend_prefix/scr1/src"
    if [ ! -d "$RTL_SRC" ]; then
      mkdir -p /tmp/backend_prefix
      git -C "$REPO" archive 8b25359 scr1/src | tar -x -C /tmp/backend_prefix
    fi
    ;;
  *) echo "run_yosys: expected label fixed|prefix, got '$LABEL'" >&2; exit 2 ;;
esac
OUT_DIR=${2:-${OUT_DIR:-$REPO/scr1/build/backend/yosys_$LABEL}}
STEPS=${STEPS:-"parse generic xilinx"}
YOSYS=${YOSYS:-yosys}
YOSYS_TIMEOUT=${YOSYS_TIMEOUT:-900}
WORK="/tmp/backend_yosys_${LABEL}_work"
FPGA_INC="$REPO/fpga/nexys4ddr/scr1/src"

mkdir -p "$OUT_DIR"
rm -rf "$WORK"
python3 "$HERE/yosys_prep.py" "$RTL_SRC" "$FPGA_INC/scr1_arch_custom.svh" "$WORK" \
  > "$OUT_DIR/prep.log" 2>&1 || { cat "$OUT_DIR/prep.log"; exit 2; }
cd "$WORK" || exit 2
# One compilation unit (header include guards then apply once; Yosys 0.71
# otherwise reports duplicate enum items from headers across files).
cat $(cat core.files) > core.sv

run_step() {
  local name=$1 script=$2
  local log="/tmp/backend_yosys_${name}_${LABEL}.log"
  printf '%s\n' "$script" > "$WORK/$name.ys"
  local t0 t1
  t0=$(date +%s)
  timeout "$YOSYS_TIMEOUT" "$YOSYS" -s "$name.ys" > "$log" 2>&1
  local rc=$?
  t1=$(date +%s)
  cp "$log" "$OUT_DIR/$name.log"
  echo "run_yosys: $LABEL/$name rc=$rc seconds=$((t1 - t0)) log=$log"
  return $rc
}

rc_all=0
for step in $STEPS; do
  case "$step" in
    parse)
      run_step parse "read_verilog -sv -DSCR1_ARCH_CUSTOM -Iincludes core.sv
hierarchy -check -top scr1_core_top
proc
opt
stat" || rc_all=1
      ;;
    generic)
      run_step generic "read_verilog -sv -DSCR1_ARCH_CUSTOM -Iincludes core.sv
synth -top scr1_core_top
stat
stat -top scr1_core_top" || rc_all=1
      ;;
    xilinx)
      run_step xilinx "read_verilog -sv -DSCR1_ARCH_CUSTOM -Iincludes core.sv
synth_xilinx -family xc7 -top scr1_core_top
stat" || rc_all=1
      ;;
    *) echo "run_yosys: unknown step '$step'" >&2; rc_all=1 ;;
  esac
done
echo "run_yosys: $LABEL done rc=$rc_all out=$OUT_DIR"
exit $rc_all
