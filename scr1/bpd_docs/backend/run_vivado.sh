#!/usr/bin/env bash
# run_vivado.sh - run the SCR1 core-cluster Vivado backend flow (see
# vivado_backend.tcl).  Writes logs/reports under OUT_DIR and a copy of the
# Vivado log to /tmp/backend_vivado_<label>.log.
#
# Usage: run_vivado.sh <fixed|prefix> [out_dir]
#   RTL_DIR defaults to <repo>/scr1/src (fixed) or /tmp/backend_prefix/scr1/src
#           (prefix, created with: git archive 8b25359 scr1/src | tar -x -C /tmp/backend_prefix)
# Env: VIVADO_SETTINGS (default /home/toast/Vivado_2023/Vivado/2023.2/settings64.sh),
#      JOBS (default 8), TOP (scr1_top_axi), PART (xc7a100tcsg324-1),
#      RUN_IMPL (1), XDC, RTL_DIR, FPGA_INC, OUT_DIR.
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
REPO=$(cd "$HERE/../../.." && pwd)
LABEL=${1:-fixed}
case "$LABEL" in
  fixed)  DEF_RTL="$REPO/scr1/src" ;;
  prefix) DEF_RTL="/tmp/backend_prefix/scr1/src" ;;
  *) echo "run_vivado: expected label fixed|prefix, got '$LABEL'" >&2; exit 2 ;;
esac
RTL_DIR=${RTL_DIR:-$DEF_RTL}
FPGA_INC=${FPGA_INC:-$REPO/fpga/nexys4ddr/scr1/src}
OUT_DIR=${2:-${OUT_DIR:-$REPO/scr1/build/backend/vivado_$LABEL}}
VIVADO_SETTINGS=${VIVADO_SETTINGS:-/home/toast/Vivado_2023/Vivado/2023.2/settings64.sh}
TOP=${TOP:-scr1_top_axi}
PART=${PART:-xc7a100tcsg324-1}
JOBS=${JOBS:-8}
RUN_IMPL=${RUN_IMPL:-1}
XDC=${XDC:-$HERE/core_clk.xdc}

[ -d "$RTL_DIR" ] || { echo "run_vivado: RTL_DIR not found: $RTL_DIR" >&2; exit 2; }
[ -f "$FPGA_INC/scr1_arch_custom.svh" ] || { echo "run_vivado: missing $FPGA_INC/scr1_arch_custom.svh" >&2; exit 2; }
# shellcheck disable=SC1090
source "$VIVADO_SETTINGS" >/dev/null 2>&1
export LC_ALL=C
mkdir -p "$OUT_DIR"
LOG="/tmp/backend_vivado_${LABEL}.log"
RTL_DIR="$RTL_DIR" FPGA_INC="$FPGA_INC" OUT_DIR="$OUT_DIR" TOP="$TOP" PART="$PART" \
  JOBS="$JOBS" RUN_IMPL="$RUN_IMPL" XDC="$XDC" \
  vivado -mode batch -nojournal -log "$LOG" -source "$HERE/vivado_backend.tcl" 2>&1 | tee "$OUT_DIR/vivado_console.log"
rc=${PIPESTATUS[0]}
echo "run_vivado: $LABEL rc=$rc out=$OUT_DIR log=$LOG"
exit $rc
