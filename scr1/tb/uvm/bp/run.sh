#!/usr/bin/env bash
# run.sh - build and run the L1 block-level UVM predictor environment on xsim 2023.2.
#   run.sh build
#   run.sh run [UVM_TESTNAME=bp_smoke] [UVM_VERBOSITY=...] [extra plusargs]
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
SCR1=$(cd "$HERE/../../.." && pwd)
OUT=${OUT:-$SCR1/build/uvm_bp}
: "${VIVADO_SETTINGS:=/home/toast/Vivado_2023/Vivado/2023.2/settings64.sh}"
# shellcheck disable=SC1090
source "$VIVADO_SETTINGS" >/dev/null 2>&1

build() {
    mkdir -p "$OUT"; cd "$OUT"
    rm -rf xsim.dir *.log
    xvlog -sv --relax -L uvm -d SCR1_CFG_RV32IMC_MAX \
        -i "$SCR1/src/includes" -i "$HERE" \
        "$SCR1/src/core/pipeline/scr1_pipe_bht.sv" \
        "$SCR1/src/core/pipeline/scr1_pipe_btb.sv" \
        "$SCR1/src/core/pipeline/scr1_pipe_ibtb.sv" \
        "$SCR1/src/core/pipeline/scr1_pipe_ras.sv" \
        "$SCR1/src/core/pipeline/scr1_pipe_bpred.sv" \
        "$HERE/bp_if.sv" "$HERE/bp_state_if.sv" "$HERE/bp_assertions.sv" \
        "$HERE/bp_ref_pkg.sv" "$HERE/bp_pkg.sv" "$HERE/bp_sva_pkg.sv" "$HERE/bp_tests_pkg.sv" \
        "$HERE/bp_trace_pkg.sv" "$HERE/tb_bp_top.sv" \
        > xvlog.log 2>&1 || { echo "xvlog failed"; tail -20 xvlog.log; exit 1; }
    xelab -L uvm tb_bp_top -s tb --relax > xelab.log 2>&1 \
        || { echo "xelab failed"; tail -25 xelab.log; exit 1; }
    echo "built: $OUT"
    git -C "$SCR1" rev-parse HEAD > "$OUT/verification_commit.txt" 2>/dev/null || true
}

run() {
    cd "$OUT"
    local args=() has_test=0
    for a in "$@"; do
        args+=(--testplusarg "$a")
        case "$a" in UVM_TESTNAME=*) has_test=1 ;; esac
    done
    [ "$has_test" = 1 ] || args+=(--testplusarg "UVM_TESTNAME=bp_smoke")
    local build_commit head_commit
    build_commit=$(cat "$OUT/verification_commit.txt" 2>/dev/null || echo unknown)
    head_commit=$(git -C "$SCR1" rev-parse HEAD 2>/dev/null || echo unknown)
    echo "baseline: design bpd@8b25359; verification commit (build) ${build_commit:0:7}, HEAD ${head_commit:0:7}"
    if [ "$build_commit" != "$head_commit" ] && [ "${ALLOW_COMMIT_MISMATCH:-0}" != "1" ]; then
        echo "run.sh: build commit ${build_commit:0:7} != HEAD ${head_commit:0:7}; rebuild (ALLOW_COMMIT_MISMATCH=1 bypasses)" >&2
        return 2
    fi
    local log="$OUT/run.log"
    xsim tb -R "${args[@]}" 2>&1 | tee "$log"
    if grep -Eq '^BPU_SVA_SUMMARY .*failures=[1-9]' "$log"; then
        echo "BPU_SVA: assertion failures detected (see $log)" >&2
        return 1
    fi
    if grep -Eq '^UVM_ERROR *: *[1-9]' "$log" || grep -Eq '^UVM_FATAL *: *[1-9]' "$log"; then
        echo "UVM errors/fatals detected (see $log)" >&2
        return 1
    fi
}

case ${1:-} in
    build) build ;;
    run)   shift; run "$@" ;;
    *) sed -n '2,6p' "$0"; exit 2 ;;
esac
