#!/usr/bin/env bash
# build_l2.sh - build the Verilator AHB testbench with the TB-side retire tap for the
# L2 lock-step flow (committed baseline RTL; no RTL changes).
#   build_l2.sh [-o <out_dir>]
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
SCR1=$(cd "$HERE/../.." && pwd)
OUT=${OUT:-$SCR1/build/l2}
V=${VERILATOR:-verilator}
while getopts "o:h" o; do case $o in
  o) OUT=$OPTARG ;; *) sed -n '2,6p' "$0"; exit 2 ;; esac; done
mkdir -p "$OUT"; OUT=$(cd "$OUT" && pwd)
rm -rf "$OUT/verilator"
{
  for f in $(cat "$SCR1/src/core.files") $(cat "$SCR1/src/ahb_top.files"); do
    echo "$SCR1/src/$f"
  done
  echo "$SCR1/src/core/pipeline/scr1_tracelog.sv"
  echo "$SCR1/tb/uvm/core/scr1_memory_tb_ahb.sv"
  echo "$HERE/tb_l2.sv"
  echo "$HERE/rvfi_tap.sv"
} > "$OUT/files.f"
( cd "$OUT" && "$V" -cc -sv +1800-2017ext+sv -Wno-fatal --no-timing \
    --top-module scr1_top_tb_ahb \
    -DSCR1_TRGT_SIMULATION -DSCR1_CFG_RV32IMC_MAX -DSCR1_RVFI_TAP \
    --clk clk --exe "$SCR1/sim/verilator_wrap/scr1_ahb_wrapper.c" \
    --Mdir verilator -I"$SCR1/src/includes" -I"$SCR1/src/tb" -f files.f \
    > build.log 2>&1 ) || { echo "verilator failed"; tail -10 "$OUT/build.log"; exit 1; }
make -C "$OUT/verilator" -f Vscr1_top_tb_ahb.mk -j"$(nproc)" > "$OUT/mk.log" 2>&1 \
    || { echo "make failed"; tail -10 "$OUT/mk.log"; exit 1; }
echo "built: $OUT/verilator/Vscr1_top_tb_ahb"
git -C "$SCR1" rev-parse HEAD > "$OUT/verification_commit.txt" 2>/dev/null || true
echo "baseline: design bpd@8b25359; verification commit $(git -C "$SCR1" rev-parse --short HEAD 2>/dev/null || echo n/a)"
