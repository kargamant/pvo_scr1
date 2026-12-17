#!/usr/bin/env bash
# run.sh - build and run the L2 core UVM testbench on xsim 2023.2.
#   run.sh build
#   run.sh run <image.hex> [PRELOAD] [UVM_VERBOSITY=...] [UVM_TESTNAME=...]
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
SCR1=$(cd "$HERE/../../.." && pwd)
ROOT=$(cd "$SCR1/.." && pwd)
OUT=${OUT:-$SCR1/build/uvm_core}
: "${VIVADO_SETTINGS:=/home/toast/Vivado_2023/Vivado/2023.2/settings64.sh}"
# shellcheck disable=SC1090
source "$VIVADO_SETTINGS" >/dev/null 2>&1
XIL=${XILINX_VIVADO:-/home/toast/Vivado_2023/Vivado/2023.2}

build() {
    mkdir -p "$OUT"; cd "$OUT"
    gcc -fPIC -shared -O2 -I"$XIL/data/xsim/include" -I"$SCR1/sim/rvfi_coverif" \
        -o libiss.so "$HERE/dpi_iss.c" "$SCR1/sim/rvfi_coverif/rv32_iss.c"
    local files=()
    while read -r f; do files+=("$SCR1/src/$f"); done < <(cat "$SCR1/src/core.files" "$SCR1/src/ahb_top.files")
    files+=("$SCR1/src/core/pipeline/scr1_tracelog.sv"
            "$SCR1/src/tb/scr1_memory_tb_ahb.sv"
            "$SCR1/tb/uvm/core/prog_if.sv"
            "$SCR1/tb/uvm/core/rip_if.sv"
            "$SCR1/tb/uvm/bp/bp_ref_pkg.sv"
            "$SCR1/tb/uvm/bp/pred_if.sv"
            "$SCR1/tb/uvm/bp/bp_pred_pkg.sv"
            "$SCR1/tb/uvm/core/bpu_uvm_pkg.sv"
            "$SCR1/tb/uvm/core/tb_top.sv"
            "$SCR1/sim/bpu_l2/rvfi_tap.sv")
    rm -rf xsim.dir *.log
    xvlog -sv --relax -L uvm -d SCR1_CFG_RV32IMC_MAX -d SCR1_RVFI_TAP \
        -i "$SCR1/src/includes" -i "$SCR1/src/tb" -i "$HERE" -i "$SCR1/tb/uvm/bp" \
        "${files[@]}" > xvlog.log 2>&1 || { echo "xvlog failed"; tail -15 xvlog.log; exit 1; }
    xelab -L uvm tb_top -s tb --sv_root "$OUT" --sv_lib libiss > xelab.log 2>&1 \
        || { echo "xelab failed"; tail -20 xelab.log; exit 1; }
    echo "built: $OUT"
    git -C "$SCR1" rev-parse HEAD > "$OUT/verification_commit.txt" 2>/dev/null || true
}

run() {
    local hex=$1; shift
    cp "$hex" "$OUT/prog.hex"
    cd "$OUT"
    local args=(--testplusarg "PROG=prog.hex") has_test=0
    for a in "$@"; do
        args+=(--testplusarg "$a")
        case "$a" in UVM_TESTNAME=*) has_test=1 ;; esac
    done
    [ "$has_test" = 1 ] || args+=(--testplusarg "UVM_TESTNAME=bpu_l2_test")
    echo "baseline: design bpd@8b25359; verification commit $(git -C "$SCR1" rev-parse --short HEAD 2>/dev/null || echo n/a)"
    xsim tb -R "${args[@]}"
}

case ${1:-} in
    build) build ;;
    run)   shift; run "$@" ;;
    *) sed -n '2,7p' "$0"; exit 2 ;;
esac
