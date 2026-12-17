#!/usr/bin/env bash
# run_isa.sh - full lock-step run of the 56 RISC-V ISA pretests (plan T-C26 / M3).
#
# For every ISA test (.hex/.elf from scr1/build/isa_tests) it
#   1) runs the DUT (Verilator build with -DSCR1_RVFI_TAP), logging the retire stream,
#   2) runs the ISS in --full-traps mode (SCR1 CSR/trap model: trap entry, handlers, MRET),
#   3) compares ALL records field-by-field (pc, pc_next, rd_addr, rd_wdata, trap), exact
#      length, including every trap entry and handler instruction,
#   4) requires the TB result file to report PASS (a0 == 0) and simulator exit 0,
#   5) compares the final 1 MiB memory image word-by-word with the ISS image.
#
# This is stricter than the BPU L2 envelope mode used by run_l2.sh (which keeps its
# first-trap + reset-vector trap-tail check for the 41 bpu tests when FULL_TRAPS=0; FULL_TRAPS=1 is the default).
#
# Usage: run_isa.sh [-b <build_dir>] [-t <isa_dir>] [-n <name>] [-k]
#   -b  Verilator build dir (default: scr1/build/l2, built with build_l2.sh)
#   -t  dir with .hex/.elf images (default: scr1/build/isa_tests)
#   -n  run a single test name (space-separated names also work)
#   -k  accepted for compatibility (failures never abort the loop)
# If the default test dir is missing/empty, build_isa_tests.sh is run first.
# Env: ALLOW_COMMIT_MISMATCH=1 bypasses the build-vs-HEAD check.
#      IMEM_PATTERN / DMEM_PATTERN = 32-bit AHB wait-state patterns (default FFFFFFFF).
set -uo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
SCR1=$(cd "$HERE/../.." && pwd)
GCC=${HOST_CC:-cc}

BUILD=""; TESTS=""; ONLY=""; TESTS_GIVEN=0
while getopts "b:t:n:kh" o; do case $o in
  b) BUILD=$OPTARG ;; t) TESTS=$OPTARG; TESTS_GIVEN=1 ;; n) ONLY=$OPTARG ;;
  k) ;; *) sed -n '2,24p' "$0"; exit 2 ;; esac; done
[ -n "$BUILD" ] || BUILD=$(ls -dt "$SCR1"/build/l2 2>/dev/null | head -1)
[ -n "$BUILD" ] && [ -d "$BUILD" ] || { echo "run_isa: no build dir (pass -b <dir>, build with build_l2.sh)" >&2; exit 2; }
BUILD=$(cd "$BUILD" && pwd)
[ -x "$BUILD/verilator/Vscr1_top_tb_ahb" ] || { echo "run_isa: no simulator in $BUILD" >&2; exit 2; }
[ -n "$TESTS" ] || TESTS=$SCR1/build/isa_tests
if [ "$TESTS_GIVEN" = 0 ] && { [ ! -d "$TESTS" ] || ! compgen -G "$TESTS/*.hex" >/dev/null; }; then
  echo "run_isa: building ISA tests into $TESTS"
  "$HERE/../build_isa_tests.sh" -o "$TESTS" || exit 2
fi
[ -d "$TESTS" ] || { echo "run_isa: test dir $TESTS not found" >&2; exit 2; }
TESTS=$(cd "$TESTS" && pwd)

# Evidence binding: the simulator binary must be built from the current tree (same rule
# as run_l2.sh). The RTL and sim sources can be checked with ALLOW_COMMIT_MISMATCH=1 when
# only docs/tests changed; rebuilding with build_l2.sh clears the warning.
build_commit=$(cat "$BUILD/verification_commit.txt" 2>/dev/null || echo unknown)
head_commit=$(git -C "$SCR1" rev-parse HEAD 2>/dev/null || echo unknown)
echo "baseline: design bpd@8b25359; verification commit (build) ${build_commit:0:7}, HEAD ${head_commit:0:7}"
if [ "$build_commit" != "$head_commit" ] && [ "${ALLOW_COMMIT_MISMATCH:-${L2_ALLOW_COMMIT_MISMATCH:-0}}" != "1" ]; then
  echo "run_isa: build commit ${build_commit:0:7} != HEAD ${head_commit:0:7}; rebuild with build_l2.sh (or set ALLOW_COMMIT_MISMATCH=1)" >&2
  exit 2
fi

# Toolchain for the .elf -> .hex fallback.
XPACK_BIN=${XPACK_BIN:-/home/toast/pvo_scr1/ext/xpack-riscv-none-elf-gcc-15.2.0-1/bin}
if [ -z "${RISCV_OBJCOPY:-}" ]; then
  if command -v riscv-none-elf-objcopy >/dev/null 2>&1; then RISCV_OBJCOPY="riscv-none-elf-objcopy -O verilog"
  elif [ -x "$XPACK_BIN/riscv-none-elf-objcopy" ]; then RISCV_OBJCOPY="$XPACK_BIN/riscv-none-elf-objcopy -O verilog"
  else RISCV_OBJCOPY="riscv64-unknown-elf-objcopy -O verilog"; fi
fi
IMEM_PATTERN=${IMEM_PATTERN:-FFFFFFFF}
DMEM_PATTERN=${DMEM_PATTERN:-FFFFFFFF}

# Build the ISS binary if missing or older than its sources (rv32_iss.c/h or iss_main.c).
ISS=$BUILD/iss_main
if [ ! -x "$ISS" ] || [ "$HERE/iss_main.c" -nt "$ISS" ] || \
   [ "$SCR1/sim/rvfi_coverif/rv32_iss.c" -nt "$ISS" ] || [ "$SCR1/sim/rvfi_coverif/rv32_iss.h" -nt "$ISS" ]; then
  "$GCC" -O2 -I"$SCR1/sim/rvfi_coverif" -o "$ISS" "$HERE/iss_main.c" "$SCR1/sim/rvfi_coverif/rv32_iss.c" || exit 2
fi

work=$BUILD/isa_l2; mkdir -p "$work"
names=""
if [ -n "$ONLY" ]; then names=$ONLY; else
  for f in "$TESTS"/*.elf; do [ -f "$f" ] && names="$names $(basename "$f" .elf)"; done
  for f in "$TESTS"/*.hex; do n=$(basename "$f" .hex); case " $names " in *" $n "*) ;; *) names="$names $n" ;; esac; done
fi
[ -n "$names" ] || { echo "run_isa: no tests found in $TESTS" >&2; exit 2; }

pass=0; fail=0; failed=""
for n in $names; do
  hex=""
  if [ -f "$TESTS/$n.hex" ]; then hex=$TESTS/$n.hex
  elif [ -f "$TESTS/$n.elf" ]; then
    hex=$work/$n.hex
    if ! $RISCV_OBJCOPY "$TESTS/$n.elf" "$hex"; then failed="$failed $n"; fail=$((fail+1)); continue; fi
  fi
  [ -n "$hex" ] || { failed="$failed $n"; fail=$((fail+1)); continue; }
  echo "$n.hex" > "$work/ti.txt"; cp "$hex" "$BUILD/$n.hex"
  rm -f "$work/res.txt" "$work/$n.dut.log" "$work/$n.ref.log" "$work/$n.ref.err" \
        "$work/$n.dut.mem" "$work/$n.ref.mem"
  ( cd "$BUILD" && timeout 900 ./verilator/Vscr1_top_tb_ahb \
        +test_info="$work/ti.txt" +test_results="$work/res.txt" \
        +imem_pattern=$IMEM_PATTERN +dmem_pattern=$DMEM_PATTERN \
        +rvfi_log="$work/$n.dut.log" +mem_dump="$work/$n.dut.mem" >/dev/null 2>&1 )
  simrc=$?
  "$ISS" "$hex" --reset 0x200 --stop 0xf8 --full-traps --dump-mem "$work/$n.ref.mem" \
        > "$work/$n.ref.log" 2> "$work/$n.ref.err"
  issrc=$?
  cmp_out=$(python3 "$HERE/l2_compare.py" --full-traps "$work/$n.dut.log" "$work/$n.ref.log" 2>&1)
  cmp_rc=$?
  mem_out=$(python3 "$HERE/mem_compare.py" "$work/$n.dut.mem" "$work/$n.ref.mem" 2>&1)
  mem_rc=$?
  tb_ok=0
  if [ -f "$work/res.txt" ] && grep -q "$n\.hex[[:space:]]\+OK[[:space:]]\+PASS" "$work/res.txt"; then tb_ok=1; fi
  if [ "$simrc" = 0 ] && [ "$issrc" = 0 ] && [ "$cmp_rc" = 0 ] && [ "$tb_ok" = 1 ] && [ "$mem_rc" = 0 ]; then
    pass=$((pass+1)); echo "ISA PASS $n [imem=$IMEM_PATTERN dmem=$DMEM_PATTERN]: $(echo "$cmp_out" | tail -1); $(echo "$mem_out" | head -1)"
  else
    fail=$((fail+1)); failed="$failed $n"
    echo "ISA FAIL $n [imem=$IMEM_PATTERN dmem=$DMEM_PATTERN]: simrc=$simrc issrc=$issrc cmp_rc=$cmp_rc mem_rc=$mem_rc tb_pass=$tb_ok"
    echo "$cmp_out" | sed 's/^/    /'
    [ -n "$mem_out" ] && echo "$mem_out" | sed 's/^/    /'
    [ -s "$work/$n.ref.err" ] && sed 's/^/    iss: /' "$work/$n.ref.err" | tail -3
    [ -f "$work/res.txt" ] && sed 's/^/    res: /' "$work/res.txt" | tail -2
  fi
done
echo "ISA summary: $pass passed, $fail failed${failed:+ (failed:$failed)}"
[ "$fail" = 0 ]
