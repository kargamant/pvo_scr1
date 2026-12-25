#!/usr/bin/env bash
# run_l2.sh - L2 architectural equivalence: DUT retire stream vs the ISS reference.
#
# For every test (a .hex in the TB build dir or an .elf image) it
#   1) runs the DUT with -DSCR1_RVFI_TAP, logging the rvfi-lite retire stream,
#   2) runs the ISS on the same image,
#   3) strictly compares the two streams (all fields incl. trap, exact length, trap tail),
#   4) requires the TB result file to report PASS (a0 == 0) and the simulator to exit 0
#      (timeout is a failure);
#   5) compares the final 1 MiB memory image with the ISS image (non-trap programs).
#
# Usage: run_l2.sh [-b <build_dir>] [-t <test_dir>] [-n <name>] [-k]
#   -b  Verilator build dir (must be built with -DSCR1_RVFI_TAP)
#   -t  dir with .hex or .elf images (default: scr1/build/bpu_tests)
#   -n  run a single test name
#   -k  accepted for compatibility (failures never abort the loop)
# Env: ALLOW_COMMIT_MISMATCH=1 (or L2_ALLOW_COMMIT_MISMATCH=1) bypasses the build-vs-HEAD check.
#      IMEM_PATTERN / DMEM_PATTERN = 32-bit AHB wait-state patterns (default FFFFFFFF).
set -uo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
SCR1=$(cd "$HERE/../.." && pwd)
GCC=${HOST_CC:-cc}

BUILD=""; TESTS=""; ONLY=""
while getopts "b:t:n:kh" o; do case $o in
  b) BUILD=$OPTARG ;; t) TESTS=$OPTARG ;; n) ONLY=$OPTARG ;;
  k) ;; *) sed -n '2,18p' "$0"; exit 2 ;; esac; done
[ -n "$BUILD" ] || BUILD=$(ls -dt "$SCR1"/build/l2 2>/dev/null | head -1)
BUILD=$(cd "$BUILD" && pwd)
[ -x "$BUILD/verilator/Vscr1_top_tb_ahb" ] || { echo "run_l2: no simulator in $BUILD" >&2; exit 2; }
[ -n "$TESTS" ] || TESTS=$SCR1/build/bpu_tests
TESTS=$(cd "$TESTS" && pwd)

# Evidence binding: the binary must be built from the current tree.
build_commit=$(cat "$BUILD/verification_commit.txt" 2>/dev/null || echo unknown)
head_commit=$(git -C "$SCR1" rev-parse HEAD 2>/dev/null || echo unknown)
echo "baseline: design bpd@8b25359; verification commit (build) ${build_commit:0:7}, HEAD ${head_commit:0:7}"
if [ "$build_commit" != "$head_commit" ] && [ "${ALLOW_COMMIT_MISMATCH:-${L2_ALLOW_COMMIT_MISMATCH:-0}}" != "1" ]; then
  echo "run_l2: build commit ${build_commit:0:7} != HEAD ${head_commit:0:7}; rebuild with build_l2.sh (or set ALLOW_COMMIT_MISMATCH=1)" >&2
  exit 2
fi

OBJCOPY=${RISCV_OBJCOPY:-riscv64-unknown-elf-objcopy}
IMEM_PATTERN=${IMEM_PATTERN:-FFFFFFFF}
DMEM_PATTERN=${DMEM_PATTERN:-FFFFFFFF}
FULL_TRAPS=${FULL_TRAPS:-1}   # default: full CSR/trap compare (closes envelope limitation); FULL_TRAPS=0 = legacy envelope
ISS=$BUILD/iss_main
if [ ! -x "$ISS" ] || [ "$HERE/iss_main.c" -nt "$ISS" ] || \
   [ "$SCR1/sim/rvfi_coverif/rv32_iss.c" -nt "$ISS" ] || [ "$SCR1/sim/rvfi_coverif/rv32_iss.h" -nt "$ISS" ]; then
  "$GCC" -O2 -I"$SCR1/sim/rvfi_coverif" -o "$ISS" "$HERE/iss_main.c" "$SCR1/sim/rvfi_coverif/rv32_iss.c" || exit 2
fi

work=$BUILD/l2; mkdir -p "$work"
names=""
if [ -n "$ONLY" ]; then names=$ONLY; else
  for f in "$TESTS"/*.elf; do [ -f "$f" ] && names="$names $(basename "$f" .elf)"; done
  for f in "$TESTS"/*.hex; do n=$(basename "$f" .hex); case " $names " in *" $n "*) ;; *) names="$names $n" ;; esac; done
fi

pass=0; fail=0; failed=""
for n in $names; do
  hex=""
  if [ -f "$TESTS/$n.hex" ]; then hex=$TESTS/$n.hex
  elif [ -f "$TESTS/$n.elf" ]; then hex=$work/$n.hex; "$OBJCOPY" -O verilog "$TESTS/$n.elf" "$hex" || { failed="$failed $n"; fail=$((fail+1)); continue; }; fi
  [ -n "$hex" ] || { failed="$failed $n"; fail=$((fail+1)); continue; }
  echo "$n.hex" > "$work/ti.txt"; cp "$hex" "$BUILD/$n.hex"
  rm -f "$work/res.txt" "$work/$n.dut.log" "$work/$n.ref.log" "$work/$n.ref.err" \
        "$work/$n.dut.mem" "$work/$n.ref.mem"
  # Optional AHB error injection (default off). The two error directed tests get
  # their documented range automatically when no explicit env is supplied; any
  # test can be pointed at a range with IMEM_ERR_LO/HI or DMEM_ERR_LO/HI.
  env_imem_lo=${IMEM_ERR_LO:-}; env_imem_hi=${IMEM_ERR_HI:-}
  env_dmem_lo=${DMEM_ERR_LO:-}; env_dmem_hi=${DMEM_ERR_HI:-}
  case "$n" in
    bpu_imem_err) [ -z "$env_imem_lo" ] && { env_imem_lo=9000; env_imem_hi=9004; } ;;
    bpu_dmem_err) [ -z "$env_dmem_lo" ] && { env_dmem_lo=9000; env_dmem_hi=9004; } ;;
  esac
  err_args=()
  if [ -n "$env_imem_lo" ]; then
    err_args+=("+IMEM_ERR_LO=${env_imem_lo#0x}")
    [ -n "$env_imem_hi" ] && err_args+=("+IMEM_ERR_HI=${env_imem_hi#0x}")
  fi
  if [ -n "$env_dmem_lo" ]; then
    err_args+=("+DMEM_ERR_LO=${env_dmem_lo#0x}")
    [ -n "$env_dmem_hi" ] && err_args+=("+DMEM_ERR_HI=${env_dmem_hi#0x}")
  fi
  ( cd "$BUILD" && timeout 900 ./verilator/Vscr1_top_tb_ahb \
        +test_info="$work/ti.txt" +test_results="$work/res.txt" \
        +imem_pattern=$IMEM_PATTERN +dmem_pattern=$DMEM_PATTERN \
        +rvfi_log="$work/$n.dut.log" +mem_dump="$work/$n.dut.mem" \
        "${err_args[@]}" >/dev/null 2>&1 )
  simrc=$?
  iss_extra=""; cmp_extra=""
  if [ "$FULL_TRAPS" = 1 ]; then iss_extra="--full-traps"; cmp_extra="--full-traps"; fi
  IMEM_ERR_LO="$env_imem_lo" IMEM_ERR_HI="$env_imem_hi" \
  DMEM_ERR_LO="$env_dmem_lo" DMEM_ERR_HI="$env_dmem_hi" \
  "$ISS" "$hex" --reset 0x200 --stop 0xf8 --dump-mem "$work/$n.ref.mem" $iss_extra \
        > "$work/$n.ref.log" 2> "$work/$n.ref.err"
  issrc=$?
  cmp_out=$(python3 "$HERE/l2_compare.py" $cmp_extra "$work/$n.dut.log" "$work/$n.ref.log" 2>&1)
  cmp_rc=$?
  mem_out=""; mem_rc=0
  if [ "$FULL_TRAPS" != 1 ] && grep -q "iss: stop at trap" "$work/$n.ref.err" 2>/dev/null; then
    mem_out="MEM: skipped (trap tail is not modelled by the ISS)"
  else
    mem_out=$(python3 "$HERE/mem_compare.py" "$work/$n.dut.mem" "$work/$n.ref.mem" 2>&1)
    mem_rc=$?
  fi
  tb_ok=0
  if [ -f "$work/res.txt" ] && grep -q "$n\.hex[[:space:]]\+OK[[:space:]]\+PASS" "$work/res.txt"; then tb_ok=1; fi
  if [ "$simrc" = 0 ] && [ "$issrc" = 0 ] && [ "$cmp_rc" = 0 ] && [ "$tb_ok" = 1 ] && [ "$mem_rc" = 0 ]; then
    pass=$((pass+1)); echo "L2 PASS $n [imem=$IMEM_PATTERN dmem=$DMEM_PATTERN]: $(echo "$cmp_out" | head -2); $mem_out"
  else
    fail=$((fail+1)); failed="$failed $n"
    echo "L2 FAIL $n [imem=$IMEM_PATTERN dmem=$DMEM_PATTERN]: simrc=$simrc issrc=$issrc cmp_rc=$cmp_rc mem_rc=$mem_rc tb_pass=$tb_ok"
    echo "$cmp_out" | sed 's/^/    /'
    [ -n "$mem_out" ] && echo "$mem_out" | sed 's/^/    /'
    [ -s "$work/$n.ref.err" ] && sed 's/^/    iss: /' "$work/$n.ref.err" | tail -3
    [ -f "$work/res.txt" ] && sed 's/^/    res: /' "$work/res.txt" | tail -2
  fi
done
echo "L2 summary: $pass passed, $fail failed${failed:+ (failed:$failed)}"
[ "$fail" = 0 ]
