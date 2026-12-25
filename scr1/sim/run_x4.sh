#!/usr/bin/env bash
# run_x4.sh - reproducible 4-state X-injection + X-monitor sweep (C29 / CFG-14 / TP-057).
#
# Scope: xsim 2023.2 (4-state by default) runs for
#   * L1 : standalone leaf-block X-injection bench tb_bp_x_leaf
#          (scr1/tb/uvm/bp/bp_x_leaf_tb.sv + existing bp_assertions BPU-A-001..011,019,031,032)
#   * core ALL-ON (CFG-01/CFG-14 all-on): the default core X4 set (74 plain + 16 special =
#          90 runs on the 83-test COVLINE+COVTOG set: every TESTS_DIR/*.hex except bpu_stress,
#          which does not fit the core UVM 500 us timeout and is excluded by run_cov.sh as
#          well).  The 5 COVLINE multi-trap/TDU/AHB-error tests are special-only (they need
#          +SB_FULL_TRAPS, and the error tests the IMEM_ERR_*/DMEM_ERR_* TB plusargs + DPI
#          ISS env); the COVTOG plain tests, bpu_wfi_halt and bpu_trap_csr run plain.  The core build is made from
#          a /tmp copy of tb_top.sv with scr1/tb/uvm/bp/x4_core_hook.svh inserted before the
#          final `endmodule`; repository tb_top.sv and RTL are NOT modified.
#
# X-injection (+X_INJECT, core; always on for L1 bench):
#   X is forced on gated training payloads only while their qualifier is 0 (BHT update
#   index/taken, BTB update pc/target/safe/is_cond/rvclo, IBTB update pc/target, RAS data
#   input when neither push nor pop) and is released before any valid train/push.  The L1
#   bench additionally drives X on ALL inputs before/during reset, on unused lookup index
#   bits, and on BTFN instr/PC while vd=0.  X monitor: L1 $isunknown + A-004; core
#   X4_MONITOR hook (xfail must be 0) + RM-01 knownness + CG-11 x_free + SB strict 4-state.
#
# Gate: non-zero exit if any test fails, X monitor reports xfail!=0 / no X4_MONITOR,
#       BPU_SVA_SUMMARY ... failures!=0, UVM_ERROR/FATAL != 0, or injection evidence is
#       missing (inject=1 and inj_cycles>0 when --inject is active).
#
# Usage:
#   run_x4.sh [all|l1|core] [--build|--no-build] [--inject|--no-inject]
#             [--tests "t1[:ARG,ARG] t2 ..."] [--jobs N] [--out-base DIR]
#             [--timeout S] [--include-stress] [--reuse]
#   Default: all, build only if missing (use --build to force), --inject on, jobs=4,
#            out-base=/tmp/x4 -> core build /tmp/x4/uvm, L1 build /tmp/x4/l1,
#            logs /tmp/x4/logs, summary /tmp/x4/summary.txt.
#   --tests : explicit core test list (overrides the 69-run default; "name:ARG,ARG" runs
#             that hex with extra plusargs; bpu_stress is only allowed explicitly/--include-stress).
#   --reuse : reuse an existing core build in <out-base>/uvm without rebuilding (build
#             stamp must match the current verification commit or ALLOW_COMMIT_MISMATCH=1).
#   out-base must be under /tmp/x4* or */x4* (guard below; default /tmp/x4).  TESTS_DIR
#   must already contain the hex images (run build_bpu_tests.sh first).
#
# Environment: VIVADO_SETTINGS (default /home/toast/Vivado_2023/Vivado/2023.2/settings64.sh),
#              TESTS_DIR (default scr1/build/bpu_tests), JOBS, X4_TIMEOUT_S.
set -uo pipefail

HERE=$(cd "$(dirname "$0")" && pwd)
SCR1=$(cd "$HERE/.." && pwd)
: "${VIVADO_SETTINGS:=/home/toast/Vivado_2023/Vivado/2023.2/settings64.sh}"
# shellcheck disable=SC1090
source "$VIVADO_SETTINGS" >/dev/null 2>&1
XIL=${XILINX_VIVADO:-/home/toast/Vivado_2023/Vivado/2023.2}

MODE=all
DO_BUILD=auto
INJECT=1
TESTS_ARG=""
JOBS=${JOBS:-4}
OUT_BASE=${X4_OUT_BASE:-/tmp/x4}
TIMEOUT_S=${X4_TIMEOUT_S:-900}
INCLUDE_STRESS=0
REUSE=0
TESTS_DIR=${TESTS_DIR:-$SCR1/build/bpu_tests}

while [ $# -gt 0 ]; do
    case "$1" in
        all|l1|core) MODE=$1; shift ;;
        --build) DO_BUILD=1; shift ;;
        --no-build) DO_BUILD=0; shift ;;
        --inject) INJECT=1; shift ;;
        --no-inject) INJECT=0; shift ;;
        --tests) TESTS_ARG=$2; shift 2 ;;
        --jobs) JOBS=$2; shift 2 ;;
        --out-base) OUT_BASE=$2; shift 2 ;;
        --timeout) TIMEOUT_S=$2; shift 2 ;;
        --include-stress) INCLUDE_STRESS=1; shift ;;
        --reuse) REUSE=1; DO_BUILD=0; shift ;;
        -h|--help) sed -n '2,48p' "$0"; exit 0 ;;
        *) echo "run_x4: unknown arg $1" >&2; exit 2 ;;
    esac
done
case "$OUT_BASE" in
    /tmp/x4*|*/x4*|*/x4_*) : ;;   # only our /tmp/x4_* / scr1/build/x4* zone
    *) echo "run_x4: refusing out-base outside /tmp/x4* or */x4*: $OUT_BASE" >&2; exit 2 ;;
esac
mkdir -p "$OUT_BASE"
OUT_BASE=$(cd "$OUT_BASE" && pwd)
LOGDIR="$OUT_BASE/logs"
mkdir -p "$LOGDIR"
SUMMARY="$OUT_BASE/summary.txt"
: > "$SUMMARY"
echo "run_x4: mode=$MODE inject=$INJECT jobs=$JOBS out=$OUT_BASE build=$DO_BUILD" | tee -a "$SUMMARY"

HEAD=$(git -C "$SCR1" rev-parse HEAD 2>/dev/null || echo unknown)
COMMIT_STAMP="$OUT_BASE/verification_commit.txt"

# ============================================================================ L1
L1_OUT="$OUT_BASE/l1"
build_l1() {
    mkdir -p "$L1_OUT"; cd "$L1_OUT"
    rm -rf xsim.dir *.log *.jou *.pb
    xvlog -sv --relax -d SCR1_CFG_RV32IMC_MAX \
        -i "$SCR1/src/includes" -i "$SCR1/tb/uvm/bp" \
        "$SCR1/src/core/pipeline/scr1_pipe_bht.sv" \
        "$SCR1/src/core/pipeline/scr1_pipe_btb.sv" \
        "$SCR1/src/core/pipeline/scr1_pipe_ibtb.sv" \
        "$SCR1/src/core/pipeline/scr1_pipe_ras.sv" \
        "$SCR1/src/core/pipeline/scr1_pipe_bpred.sv" \
        "$SCR1/tb/uvm/bp/bp_if.sv" "$SCR1/tb/uvm/bp/bp_state_if.sv" \
        "$SCR1/tb/uvm/bp/bp_assertions.sv" \
        "$SCR1/tb/uvm/bp/bp_x_leaf_tb.sv" \
        > xvlog.log 2>&1 || { echo "run_x4: L1 xvlog failed" >&2; tail -20 xvlog.log >&2; return 1; }
    xelab tb_bp_x_leaf -s tb --relax > xelab.log 2>&1 \
        || { echo "run_x4: L1 xelab failed" >&2; tail -25 xelab.log >&2; return 1; }
    git -C "$SCR1" rev-parse HEAD > "$L1_OUT/l1_commit.txt" 2>/dev/null || true
    echo "run_x4: built L1 $L1_OUT"
}

run_l1() {
    cd "$L1_OUT"
    local log="$LOGDIR/l1_x_leaf.log"
    rm -rf xsim.jou
    xsim tb -R > "$log" 2>&1
    local rc=$?
    echo "run_x4: L1 x_leaf rc=$rc log=$log"
    grep -E '^(BPU_X_LEAF_SUMMARY|BPU_SVA_SUMMARY|BPU_X_LEAF_ERROR)' "$log" || true
    local ok=1 why=""
    [ "$rc" = 0 ] || { ok=0; why="$why rc=$rc"; }
    grep -q '^BPU_SVA_SUMMARY L1 failures=0' "$log" || { ok=0; why="$why sva_fail"; }
    grep -Eq '^BPU_X_LEAF_SUMMARY checks=[1-9][0-9]* fail=0 ' "$log" || { ok=0; why="$why xleaf_fail"; }
    grep -q '^BPU_X_LEAF_ERROR' "$log" && { ok=0; why="$why xleaf_error"; }
    # injection evidence: at least one injected cycle and gated X observed (proves 4-state)
    grep -Eq '^BPU_X_LEAF_SUMMARY .*inj_cycles=[1-9]' "$log" || { ok=0; why="$why no_inj"; }
    grep -Eq '^BPU_X_LEAF_SUMMARY .*gated_btb_x=[1-9]' "$log" || { ok=0; why="$why no_gated_btb_x"; }
    if [ "$ok" = 1 ]; then
        echo "X4 RESULT L1 PASS" | tee -a "$SUMMARY"
    else
        echo "X4 RESULT L1 FAIL ($why)" | tee -a "$SUMMARY"
    fi
    [ "$ok" = 1 ]
}

# ============================================================================ core
CORE_OUT="$OUT_BASE/uvm"
build_core() {
    mkdir -p "$CORE_OUT"; cd "$CORE_OUT"
    gcc -fPIC -shared -O2 -I"$XIL/data/xsim/include" -I"$SCR1/sim/rvfi_coverif" \
        -o libiss.so "$SCR1/tb/uvm/core/dpi_iss.c" "$SCR1/sim/rvfi_coverif/rv32_iss.c" \
        > gcc.log 2>&1 || { echo "run_x4: libiss gcc failed" >&2; tail -15 gcc.log >&2; return 1; }
    local files=()
    while read -r f; do files+=("$SCR1/src/$f"); done < <(cat "$SCR1/src/core.files" "$SCR1/src/ahb_top.files")
    files+=("$SCR1/src/core/pipeline/scr1_tracelog.sv"
            "$SCR1/tb/uvm/core/scr1_memory_tb_ahb.sv"
            "$SCR1/tb/uvm/core/prog_if.sv"
            "$SCR1/tb/uvm/core/rip_if.sv"
            "$SCR1/tb/uvm/bp/bp_ref_pkg.sv"
            "$SCR1/tb/uvm/bp/pred_if.sv"
            "$SCR1/tb/uvm/bp/bp_cov_pkg.sv"
            "$SCR1/tb/uvm/bp/bp_core_assertions.sv"
            "$SCR1/tb/uvm/bp/bp_pred_pkg.sv"
            "$SCR1/tb/uvm/core/bpu_uvm_pkg.sv"
            "$CORE_OUT/tb_top_x4.sv"
            "$SCR1/sim/bpu_l2/rvfi_tap.sv")
    # /tmp copy of tb_top with the X-injection/monitor hook inserted before final endmodule.
    awk 'BEGIN{last=0} {lines[NR]=$0; if ($0 ~ /^endmodule/) last=NR}
         END{for(i=1;i<=NR;i++){ if(i==last) print "    `include \"x4_core_hook.svh\""; print lines[i] }}' \
        "$SCR1/tb/uvm/core/tb_top.sv" > "$CORE_OUT/tb_top_x4.sv"
    grep -q 'x4_core_hook.svh' "$CORE_OUT/tb_top_x4.sv" || { echo "run_x4: hook insert failed" >&2; return 1; }
    rm -rf xsim.dir *.log *.jou *.pb
    xvlog -sv --relax -L uvm -d SCR1_CFG_RV32IMC_MAX -d SCR1_RVFI_TAP \
        -i "$SCR1/src/includes" -i "$SCR1/src/tb" -i "$SCR1/tb/uvm/core" -i "$SCR1/tb/uvm/bp" \
        "${files[@]}" > xvlog.log 2>&1 || { echo "run_x4: core xvlog failed" >&2; tail -25 xvlog.log >&2; return 1; }
    xelab -L uvm tb_top -s tb --sv_root "$CORE_OUT" --sv_lib libiss > xelab.log 2>&1 \
        || { echo "run_x4: core xelab failed" >&2; tail -30 xelab.log >&2; return 1; }
    echo "$HEAD" > "$COMMIT_STAMP"
    echo "run_x4: built core $CORE_OUT (tb_top_x4 + x4_core_hook.svh, commit ${HEAD:0:7})"
}

# Per-test verdict written by run_core_one to $CORE_OUT/runs/<label>/verdict.
run_core_one() {
    local label=$1 test=$2 args=$3
    local rd="$CORE_OUT/runs/$label"
    local log="$LOGDIR/core_$label.log"
    rm -rf "$rd"; mkdir -p "$rd"; cd "$rd"
    # Per-run snapshot of xsim.dir: xsim rewrites xsim.dir/tb/xsim_script.tcl with the
    # current command line; a shared symlink races under --jobs>1 and can run a test
    # with another run's plusargs. 14 MB copy per run; libiss.so stays read-only shared.
    cp -a "$CORE_OUT/xsim.dir" xsim.dir
    ln -sfn "$CORE_OUT/libiss.so" libiss.so
    cp "$TESTS_DIR/$test.hex" prog.hex
    local tp=(--testplusarg PROG=prog.hex --testplusarg PRELOAD
              --testplusarg UVM_TESTNAME=bpu_l2_test --testplusarg BPU_COV_VERBOSE)
    [ "$INJECT" = 1 ] && tp+=(--testplusarg X_INJECT)
    local a
    # AHB error injection env for the DPI ISS (dpi_iss.c reads IMEM_ERR_LO/HI and
    # DMEM_ERR_LO/HI from the environment; the TB reads the same values as
    # plusargs).  Only runs whose args name them get the env.
    local err_env=()
    if [ "$args" != "-" ]; then
        for a in $args; do
            tp+=(--testplusarg "$a")
            case "$a" in
                IMEM_ERR_LO=*|IMEM_ERR_HI=*|DMEM_ERR_LO=*|DMEM_ERR_HI=*) err_env+=("$a") ;;
            esac
        done
    fi
    env "${err_env[@]}" timeout "$TIMEOUT_S" xsim tb -R "${tp[@]}" > run.log 2>&1
    local rc=$?
    local ok=1 why=""
    [ "$rc" = 0 ] || { ok=0; why="$why rc=$rc"; }
    # Plusargs provenance gate: the actual xsim command line in run.log must contain
    # every expected plusarg and no unexpected special plusarg (catches relaunch/race).
    local cmdline
    cmdline=$(grep -m1 '^# xsim ' run.log || true)
    [ -n "$cmdline" ] || { ok=0; why="$why no_xsim_cmdline"; }
    local want
    for want in PROG=prog.hex PRELOAD UVM_TESTNAME=bpu_l2_test BPU_COV_VERBOSE; do
        case "$cmdline" in *"-testplusarg $want"*) ;; *) ok=0; why="$why missing:$want" ;; esac
    done
    if [ "$INJECT" = 1 ]; then
        case "$cmdline" in *"-testplusarg X_INJECT"*) ;; *) ok=0; why="$why missing:X_INJECT" ;; esac
    else
        case "$cmdline" in *"-testplusarg X_INJECT"*) ok=0; why="$why unexpected:X_INJECT" ;; esac
    fi
    if [ "$args" != "-" ]; then
        for a in $args; do
            case "$cmdline" in *"-testplusarg $a"*) ;; *) ok=0; why="$why missing_arg:$a" ;; esac
        done
    fi
    local key
    for key in MID_RESET_AT_CYCLE MID_RESET_LEN DMEM_STALL IMEM_STALL LATE_RESET_AT_END SB_ALLOW_DUT_TRAP \
               SB_FULL_TRAPS IMEM_ERR_LO IMEM_ERR_HI DMEM_ERR_LO DMEM_ERR_HI; do
        if printf '%s\n' "$cmdline" | grep -q -- "-testplusarg $key"; then
            case " $args " in *" $key"*) ;; *) ok=0; why="$why unexpected:$key" ;; esac
        fi
    done
    # Error-injection evidence: the TB must report the configured range in the log.
    case " $args " in
        *" IMEM_ERR_LO="*) grep -q '^MEM_ERR: IMEM error range' run.log || { ok=0; why="$why no_imem_err_range"; } ;;
    esac
    case " $args " in
        *" DMEM_ERR_LO="*) grep -q '^MEM_ERR: DMEM error range' run.log || { ok=0; why="$why no_dmem_err_range"; } ;;
    esac
    grep -q '^X4_MONITOR ' run.log || { ok=0; why="$why no_X4_MONITOR"; }
    grep -Eq '^X4_MONITOR .*xfail=0( |$)' run.log || { ok=0; why="$why xfail"; }
    grep -q '^BPU_SVA_SUMMARY CORE failures=0' run.log || { ok=0; why="$why sva_fail"; }
    grep -q '^UVM_ERROR *: *0' run.log || { ok=0; why="$why uvm_error"; }
    grep -q '^UVM_FATAL *: *0' run.log || { ok=0; why="$why uvm_fatal"; }
    grep -q '\[TEST\] PASS:' run.log || { ok=0; why="$why no_pass"; }
    grep -q '[0-9]* mismatches' run.log || true
    if [ "$INJECT" = 1 ]; then
        grep -Eq '^X4_MONITOR .*inject=1' run.log || { ok=0; why="$why inject_off"; }
        grep -Eq '^X4_MONITOR .*inj_cycles=[1-9]' run.log || { ok=0; why="$why no_inj_cycles"; }
        grep -Eq '^X4_MONITOR .*inj\[bht=[1-9][0-9]* btb=[1-9][0-9]* ibtb=[1-9][0-9]* ras=[1-9][0-9]*\]' run.log \
            || { ok=0; why="$why inj_field_missing"; }
    fi
    local mon sva pass
    mon=$(grep -m1 '^X4_MONITOR ' run.log | sed 's/^X4_MONITOR //')
    sva=$(grep -m1 '^BPU_SVA_SUMMARY CORE ' run.log | sed 's/^BPU_SVA_SUMMARY CORE //')
    pass=$(grep -m1 '\[TEST\] PASS:' run.log | sed 's/.*\[TEST\] //')
    local l2
    l2=$(grep -m1 '\[L2\] [0-9]* instructions compared' run.log | sed 's/.*\[L2\] //')
    if [ "$ok" = 1 ]; then
        printf 'PASS %s | %s | SVA %s | %s | %s\n' "$label" "$pass" "$sva" "$mon" "$l2" > verdict
    else
        printf 'FAIL %s |%s | %s\n' "$label" "$why" "$(grep -m1 '^X4_MONITOR ' run.log || echo 'no X4_MONITOR')" > verdict
    fi
    cp run.log "$log" 2>/dev/null || true
}

# Default core run list: 69 runs = 58 plain + 11 special (all scr1/build/bpu_tests/*.hex
# except bpu_stress; no benchmark/imem-wait coverage specials).
build_default_list() {
    local specials=(
        "bpu_ras_dmemwait bpu_ras DMEM_STALL=1"
        "bpu_reset_trained_mid bpu_reset_trained MID_RESET_AT_CYCLE=100 MID_RESET_LEN=4"
        "bpu_reset_steered_mid bpu_reset_steered MID_RESET_AT_CYCLE=80 MID_RESET_LEN=4"
        "bpu_reset_early bpu_safe MID_RESET_AT_CYCLE=8 MID_RESET_LEN=4"
        "bpu_reset_midclean bpu_safe MID_RESET_AT_CYCLE=20 MID_RESET_LEN=4"
        "bpu_trap_misalign_t2 bpu_trap_misalign_t2 SB_ALLOW_DUT_TRAP"
        "bpu_trap_misalign_other bpu_trap_misalign_other SB_ALLOW_DUT_TRAP"
        "bpu_trap_store_misalign bpu_trap_store_misalign SB_ALLOW_DUT_TRAP"
        "bpu_late_trained bpu_fencei LATE_RESET_AT_END"
        "bpu_late_steered bpu_safe LATE_RESET_AT_END"
        "bpu_overlap_rvi_imemwait0 bpu_overlap_rvi IMEM_STALL=00000000"
        # COVLINE trap/error tests: multi-trap/TDU/error need +SB_FULL_TRAPS (the
        # default envelope scoreboard stops at the first trap); the two AHB error
        # tests also need the error range as TB plusargs AND in the DPI ISS
        # environment (exported in run_core_one).  Special-only, never plain.
        "bpu_tdu_trigger bpu_tdu_trigger SB_FULL_TRAPS"
        "bpu_tdu_dtrigger bpu_tdu_dtrigger SB_FULL_TRAPS"
        "bpu_illegal_csr bpu_illegal_csr SB_FULL_TRAPS"
        "bpu_imem_err bpu_imem_err SB_FULL_TRAPS IMEM_ERR_LO=9000 IMEM_ERR_HI=9004"
        "bpu_dmem_err bpu_dmem_err SB_FULL_TRAPS DMEM_ERR_LO=9000 DMEM_ERR_HI=9004"
    )
    local special_only=" bpu_trap_misalign_t2 bpu_trap_misalign_other bpu_trap_store_misalign bpu_tdu_trigger bpu_tdu_dtrigger bpu_illegal_csr bpu_imem_err bpu_dmem_err "
    local s t; local -a plan=()
    local tn
    for s in "${specials[@]}"; do
        tn=$(printf '%s' "$s" | awk '{print $2}')
        case "$special_only" in *" $tn "*) continue ;; esac
        [ -f "$TESTS_DIR/$tn.hex" ] && plan+=("$s")
    done
    local f t
    for f in "$TESTS_DIR"/*.hex; do
        [ -f "$f" ] || continue
        t=$(basename "$f" .hex)
        [ "$t" = "bpu_stress" ] && [ "$INCLUDE_STRESS" != 1 ] && continue
        case "$special_only" in *" $t "*) continue ;; esac
        plan+=("$t $t -")
    done
    for s in "${specials[@]}"; do
        t=${s%% *}
        case "$special_only" in *" $t "*) plan+=("$s");; esac
    done
    printf '%s\n' "${plan[@]}"
}

write_plan() {
    : > "$OUT_BASE/tests.list"
    if [ -n "$TESTS_ARG" ]; then
        local e label rest test args
        for e in $TESTS_ARG; do
            label=${e%%:*}; rest=${e#*:}
            if [ "$label" = "$rest" ]; then test=$label; args="-"; else test=$label; args=$(printf '%s' "$rest" | tr ',' ' '); fi
            [ -f "$TESTS_DIR/$test.hex" ] || { echo "run_x4: missing $TESTS_DIR/$test.hex" >&2; return 1; }
            echo "$label $test $args" >> "$OUT_BASE/tests.list"
        done
    else
        build_default_list >> "$OUT_BASE/tests.list"
    fi
    local dup
    dup=$(awk '{print $1}' "$OUT_BASE/tests.list" | sort | uniq -d)
    [ -z "$dup" ] || { echo "run_x4: duplicate labels in --tests: $dup" >&2; return 1; }
    local n; n=$(wc -l < "$OUT_BASE/tests.list")
    echo "run_x4: core plan $n runs (list: $OUT_BASE/tests.list)"
}

run_core() {
    if ! ls "$TESTS_DIR"/*.hex >/dev/null 2>&1; then
        echo "run_x4: no test hex in $TESTS_DIR (run build_bpu_tests.sh first)" >&2
        return 2
    fi
    if [ ! -d "$CORE_OUT/xsim.dir" ]; then echo "run_x4: no core build in $CORE_OUT" >&2; return 1; fi
    local build_commit; build_commit=$(cat "$COMMIT_STAMP" 2>/dev/null || echo unknown)
    if [ "$build_commit" != "$HEAD" ] && [ "${ALLOW_COMMIT_MISMATCH:-0}" != 1 ]; then
        echo "run_x4: core build commit ${build_commit:0:7} != HEAD ${HEAD:0:7}; rebuild (ALLOW_COMMIT_MISMATCH=1 bypasses)" >&2
        return 2
    fi
    write_plan || return 1
    rm -rf "$CORE_OUT/runs"; mkdir -p "$CORE_OUT/runs"
    local label test args
    while read -r label test args; do
        [ -n "$label" ] || continue
        while [ "$(jobs -rp | wc -l)" -ge "$JOBS" ]; do wait -n; done
        run_core_one "$label" "$test" "$args" &
    done < "$OUT_BASE/tests.list"
    wait
    # aggregate verdicts
    local vfiles=("$CORE_OUT/runs"/*/verdict)
    local pass=0 fail=0 failed=""
    local v
    for v in "${vfiles[@]}"; do
        [ -f "$v" ] || continue
        if grep -q '^PASS ' "$v"; then
            pass=$((pass+1))
            sed 's/^PASS /PASS /' "$v" >> "$SUMMARY"
        else
            fail=$((fail+1)); failed="$failed $(sed 's/^FAIL \([^ ]*\).*/\1/' "$v")"
            cat "$v" >> "$SUMMARY"
        fi
    done
    echo "X4 RESULT CORE: pass=$pass fail=$fail${failed:+ failed:$failed}" | tee -a "$SUMMARY"
    [ "$fail" = 0 ] && [ "$pass" -gt 0 ]
}

rc=0
if [ "$MODE" = all ] || [ "$MODE" = l1 ]; then
    l1_build=0
    [ -d "$L1_OUT/xsim.dir" ] || l1_build=1
    [ "$DO_BUILD" = 1 ] && l1_build=1
    if [ "$l1_build" = 1 ]; then build_l1 || rc=1; fi
    if [ "$rc" = 0 ]; then run_l1 || rc=1; fi
fi
if [ "$MODE" = all ] || [ "$MODE" = core ]; then
    core_build=0
    [ -d "$CORE_OUT/xsim.dir" ] || core_build=1
    [ "$DO_BUILD" = 1 ] && core_build=1
    if [ "$REUSE" = 1 ]; then core_build=0; fi
    if [ "$core_build" = 1 ]; then build_core || rc=1; fi
    if [ "$rc" = 0 ]; then run_core || rc=1; fi
fi
echo "run_x4: done rc=$rc summary=$SUMMARY" | tee -a "$SUMMARY"
exit "$rc"
