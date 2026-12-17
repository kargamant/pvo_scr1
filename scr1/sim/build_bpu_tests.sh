#!/usr/bin/env bash
# build_bpu_tests.sh - build the directed branch-predictor tests (pure assembly, no libc)
# and optionally run them on the Verilator TB.
#
# The tests live in scr1/sim/tests/bpu/*.S. They provide `main`, which returns 0 on
# pass / non-zero on fail; the shared crt.S then jumps to sc_exit and the TB checks
# a0 == 0 at SIM_EXIT. No C library, no newlib: only the RISC-V GNU toolchain is needed.
#
# Usage:
#   scr1/sim/build_bpu_tests.sh [-o <out_dir>] [-b <build_dir>] [-r] [-k <name>]
#     -o  output dir for the ELF/HEX      (default: scr1/build/bpu_tests)
#     -b  Verilator build dir for -r      (default: newest scr1/build/verilator_AHB_*)
#     -r  run the built tests on the TB   (uses sim/run_prebuilt_isa.sh)
#     -k  keep going on build errors      (default: stop)
#
# Exit code: 0 if everything built (and, with -r, everything passed), 1 otherwise.
set -euo pipefail

HERE=$(cd "$(dirname "$0")" && pwd)
SCR1=$(cd "$HERE/.." && pwd)
SRC=$SCR1/sim/tests/bpu
COMMON=$SCR1/sim/tests/common
OUT=${OUT_DIR:-$SCR1/build/bpu_tests}
BUILD_DIR=""
RUN=0
KEEP=0

while getopts "o:b:rkh" opt; do
    case $opt in
        o) OUT=$OPTARG ;;
        b) BUILD_DIR=$OPTARG ;;
        r) RUN=1 ;;
        k) KEEP=1 ;;
        *) sed -n '2,20p' "$0"; exit 2 ;;
    esac
done

GCC=${RISCV_GCC:-riscv64-unknown-elf-gcc}
OBJCOPY=${RISCV_OBJCOPY:-riscv64-unknown-elf-objcopy}
command -v "$GCC" >/dev/null || { echo "build_bpu_tests: no $GCC" >&2; exit 2; }
mkdir -p "$OUT"

CFLAGS=(-march=rv32imc_zicsr_zifencei -mabi=ilp32 -nostartfiles -nostdlib -O2
        -I "$COMMON" -I "$SCR1/src/includes" -static)

built=0
for src in "$SRC"/*.S; do
    name=$(basename "$src" .S)
    case $name in bpu_common) continue ;; esac
    # a per-test linker script can place extra blocks (e.g. BTB aliasing tests)
    ldf=(-T "$COMMON/link.ld")   # a per-test script replaces the default
    [ -f "$SRC/$name.ld" ] && ldf=(-T "$SRC/$name.ld")
    if ! "$GCC" "${CFLAGS[@]}" "${ldf[@]}" -o "$OUT/$name.elf" "$COMMON/crt.S" "$src"; then
        echo "build_bpu_tests: FAILED to build $name" >&2
        [ "$KEEP" = 1 ] || exit 1
        continue
    fi
    "$OBJCOPY" -O verilog "$OUT/$name.elf" "$OUT/$name.hex"
    built=$((built+1))
done
echo "build_bpu_tests: built $built tests into $OUT"
[ "$built" -gt 0 ] || exit 1

if [ "$RUN" = 1 ]; then
    [ -n "$BUILD_DIR" ] || BUILD_DIR=$(ls -dt "$SCR1"/build/verilator_AHB_* 2>/dev/null | head -1 || true)
    [ -n "$BUILD_DIR" ] && [ -d "$BUILD_DIR" ] || { echo "build_bpu_tests: no TB build dir (-b)" >&2; exit 2; }
    exec "$HERE/run_prebuilt_isa.sh" -b "$BUILD_DIR" -t "$OUT"
fi
