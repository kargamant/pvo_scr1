#!/usr/bin/env bash
# build_isa_tests.sh - reproducibly build the 56 RISC-V ISA pretests (plan T-C26 / M3).
#
# Builds the rv32ui/rv32mi/rv32um/rv32uc tests listed in
# scr1/sim/tests/riscv_isa/rv32_tests.inc against an external riscv-tests checkout
# without editing the in-tree Makefile: all overrides are passed on the make command
# line (ARCH=imfc, inc_dir, bld_dir, RISCV_TESTS, toolchain variables).
#
# Usage:
#   scr1/sim/build_isa_tests.sh [-o <out_dir>] [-t <riscv-tests dir>] [-j <jobs>] [-h]
#     -o  output dir for .elf/.hex/.dump   (default: $ISA_TESTS_DIR or scr1/build/isa_tests)
#     -t  riscv-tests checkout root        (default: $RISCV_TESTS, else
#                                            scr1/dependencies/riscv-tests if populated,
#                                            else /home/toast/pvo_scr1/scr1/dependencies/riscv-tests)
#     -j  parallel make jobs               (default: nproc)
#
# Environment: RISCV_GCC, RISCV_OBJCOPY (must include "-O verilog"), RISCV_OBJDUMP,
#              RISCV_TESTS, ISA_TESTS_DIR. With unset toolchain variables the script uses
#              riscv-none-elf-* from PATH or the xpack toolchain under
#              /home/toast/pvo_scr1/ext/xpack-riscv-none-elf-gcc-15.2.0-1/bin, else
#              riscv64-unknown-elf-*.
#
# The expected riscv-tests commit is 5f8a4918c6482e65c67a2b7decd5c2af3e3fe0e5
# (the Makefile warns if the checkout differs; it does not fail).
set -euo pipefail

HERE=$(cd "$(dirname "$0")" && pwd)
SCR1=$(cd "$HERE/.." && pwd)
ISA_SRC=$SCR1/sim/tests/riscv_isa
INC_DIR=$SCR1/sim/tests/common
OUT=${ISA_TESTS_DIR:-$SCR1/build/isa_tests}
RISCV_TESTS_DIR=${RISCV_TESTS:-}
JOBS=$(nproc 2>/dev/null || echo 4)

usage() { sed -n '2,26p' "$0"; }
while getopts "o:t:j:h" o; do
  case $o in
    o) OUT=$OPTARG ;;
    t) RISCV_TESTS_DIR=$OPTARG ;;
    j) JOBS=$OPTARG ;;
    h) usage; exit 0 ;;
    *) usage; exit 2 ;;
  esac
done

# Locate the riscv-tests sources.
if [ -z "$RISCV_TESTS_DIR" ]; then
  if [ -d "$SCR1/dependencies/riscv-tests/isa/rv32ui" ]; then
    RISCV_TESTS_DIR=$SCR1/dependencies/riscv-tests
  elif [ -d /home/toast/pvo_scr1/scr1/dependencies/riscv-tests/isa/rv32ui ]; then
    RISCV_TESTS_DIR=/home/toast/pvo_scr1/scr1/dependencies/riscv-tests
  else
    echo "build_isa_tests: riscv-tests sources not found." >&2
    echo "  set RISCV_TESTS=<checkout root> or pass -t <dir> (needs isa/rv32ui/*.S)" >&2
    exit 2
  fi
fi
[ -f "$RISCV_TESTS_DIR/isa/rv32ui/add.S" ] || {
  echo "build_isa_tests: $RISCV_TESTS_DIR does not look like a riscv-tests checkout (missing isa/rv32ui/add.S)" >&2
  exit 2
}
RISCV_TESTS_DIR=$(cd "$RISCV_TESTS_DIR" && pwd)
mkdir -p "$OUT"
OUT=$(cd "$OUT" && pwd)

# Locate a RISC-V toolchain. The xpack riscv-none-elf toolchain is tried first.
XPACK_BIN=${XPACK_BIN:-/home/toast/pvo_scr1/ext/xpack-riscv-none-elf-gcc-15.2.0-1/bin}
if [ -z "${RISCV_GCC:-}" ]; then
  if command -v riscv-none-elf-gcc >/dev/null 2>&1; then
    RISCV_GCC=riscv-none-elf-gcc
  elif [ -x "$XPACK_BIN/riscv-none-elf-gcc" ]; then
    RISCV_GCC=$XPACK_BIN/riscv-none-elf-gcc
  elif command -v riscv64-unknown-elf-gcc >/dev/null 2>&1; then
    RISCV_GCC=riscv64-unknown-elf-gcc
  elif command -v riscv32-unknown-elf-gcc >/dev/null 2>&1; then
    RISCV_GCC=riscv32-unknown-elf-gcc
  else
    echo "build_isa_tests: no RISC-V GCC found; set RISCV_GCC (e.g. $XPACK_BIN/riscv-none-elf-gcc)" >&2
    exit 2
  fi
fi
if [ -x "$RISCV_GCC" ]; then GCC_PATH=$RISCV_GCC
else GCC_PATH=$(command -v "$RISCV_GCC" || true); fi
[ -n "$GCC_PATH" ] || { echo "build_isa_tests: RISCV_GCC '$RISCV_GCC' not found/executable" >&2; exit 2; }
GCC_DIR=$(cd "$(dirname "$GCC_PATH")" && pwd)
GCC_BASE=$(basename "$GCC_PATH")
GCC_PREFIX=${GCC_BASE%-gcc}
if [ -z "${RISCV_OBJCOPY:-}" ]; then
  if [ -x "$GCC_DIR/${GCC_PREFIX}-objcopy" ]; then
    RISCV_OBJCOPY="$GCC_DIR/${GCC_PREFIX}-objcopy -O verilog"
  elif command -v "${GCC_PREFIX}-objcopy" >/dev/null 2>&1; then
    RISCV_OBJCOPY="${GCC_PREFIX}-objcopy -O verilog"
  else
    echo "build_isa_tests: ${GCC_PREFIX}-objcopy not found; set RISCV_OBJCOPY=\"... -O verilog\"" >&2
    exit 2
  fi
fi
if [ -z "${RISCV_OBJDUMP:-}" ]; then
  if [ -x "$GCC_DIR/${GCC_PREFIX}-objdump" ]; then
    RISCV_OBJDUMP="$GCC_DIR/${GCC_PREFIX}-objdump -D"
  else
    RISCV_OBJDUMP="${GCC_PREFIX}-objdump -D"
  fi
fi

# Test list comes from rv32_tests.inc (56 entries for ARCH=imfc). Build with ARCH=imfc
# so all rv32ui/rv32mi/rv32um/rv32uc tests are selected.
mapfile -t tests < <(sed -n 's/.*isa\/rv32[a-z0-9]*\/\([A-Za-z0-9_]*\)\.S.*/\1/p' "$ISA_SRC/rv32_tests.inc")
[ "${#tests[@]}" -gt 0 ] || { echo "build_isa_tests: no tests parsed from rv32_tests.inc" >&2; exit 2; }

echo "build_isa_tests: riscv-tests = $RISCV_TESTS_DIR"
if git -C "$RISCV_TESTS_DIR" rev-parse --short HEAD >/dev/null 2>&1; then
  echo "build_isa_tests: riscv-tests commit = $(git -C "$RISCV_TESTS_DIR" rev-parse --short HEAD)"
fi
echo "build_isa_tests: gcc = $RISCV_GCC"
echo "build_isa_tests: objcopy = $RISCV_OBJCOPY"
echo "build_isa_tests: objdump = $RISCV_OBJDUMP"
echo "build_isa_tests: build ${#tests[@]} tests into $OUT"

# Clean only the artifacts owned by this test list and the test_info list so repeated
# runs are reproducible (the Makefile appends to test_info on every invocation).
rm -f "$OUT/test_info"
rm -rf -- "$OUT/riscv_objs"
for n in "${tests[@]}"; do
  rm -f -- "$OUT/$n.elf" "$OUT/$n.hex" "$OUT/$n.dump"
done

make -C "$ISA_SRC" -f Makefile -j"$JOBS" \
  ARCH=imfc \
  inc_dir="$INC_DIR" \
  bld_dir="$OUT" \
  RISCV_TESTS="$RISCV_TESTS_DIR" \
  RISCV_GCC="$RISCV_GCC" \
  RISCV_OBJCOPY="$RISCV_OBJCOPY" \
  RISCV_OBJDUMP="$RISCV_OBJDUMP" \
  default

built=0; missing=""
for n in "${tests[@]}"; do
  if [ -s "$OUT/$n.elf" ] && [ -s "$OUT/$n.hex" ] && [ -s "$OUT/$n.dump" ]; then
    # Guard against an ELF accidentally written as .hex (RISCV_OBJCOPY without -O verilog).
    if head -c 4 "$OUT/$n.hex" | od -An -tx1 | tr -d ' \n' | grep -q '^7f454c46$'; then
      echo "build_isa_tests: $OUT/$n.hex is an ELF, not Verilog hex; set RISCV_OBJCOPY=\"<objcopy> -O verilog\"" >&2
      exit 1
    fi
    built=$((built+1))
  else
    missing="$missing $n"
  fi
done
echo "build_isa_tests: built $built/${#tests[@]} tests into $OUT"
if [ "$built" -ne "${#tests[@]}" ]; then
  echo "build_isa_tests: missing artifacts:$missing" >&2
  exit 1
fi
