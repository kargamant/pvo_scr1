#!/usr/bin/env bash
# build_ddr.sh - CoreMark linked to run from RESERVED DDR (0x70000000) instead of boot BRAM.
# The output backend is selectable: mailbox (default) or the platform UART.
# Load with: tools/scr1load_ddr.sh (dd to /dev/mem @0x70000000 — fast, DDR is RAM).
#
# Usage:
#   ./build_ddr.sh                         # mailbox
#   ./build_ddr.sh --output mailbox
#   ./build_ddr.sh --output uart
#   ./build_ddr.sh --mailbox               # shorthand
#   ./build_ddr.sh --uart                  # shorthand
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)

OUTPUT=mailbox
usage() {
    cat <<'EOF'
Usage: build_ddr.sh [--output mailbox|uart] [--mailbox|--uart]

  mailbox  Write CoreMark text to 0xFFFFE008 and completion marker
           0xD09ED09E to 0xFFFFE004. This is the default.
  uart     Write CoreMark text through the SCR1 platform UART.
EOF
}

while (($#)); do
    case "$1" in
        --output)
            (($# >= 2)) || { echo "error: --output requires mailbox or uart" >&2; exit 2; }
            OUTPUT=$2
            shift 2
            ;;
        --output=*)
            OUTPUT=${1#*=}
            shift
            ;;
        --mailbox)
            OUTPUT=mailbox
            shift
            ;;
        --uart)
            OUTPUT=uart
            shift
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            echo "error: unknown argument: $1" >&2
            usage >&2
            exit 2
            ;;
    esac
done

case "$OUTPUT" in
    mailbox|uart) ;;
    *) echo "error: unsupported output backend: $OUTPUT" >&2; exit 2 ;;
esac

# CoreMark sources live in the sibling scr1_sber checkout; override via SCR1_SBER if elsewhere
SBER="${SCR1_SBER:-$(cd "$here/../../../../../.." && pwd)/scr1_sber}"
H=$SBER/tests/tests_common
SRC=$SBER/tests/coremark/src
PORT=$SBER/tests/coremark
LD=$here/../ddr_common/ddr70.ld
CC=riscv64-unknown-elf-gcc; M=rv32im_zicsr_zifencei; ITER="${ITERATIONS:-4000}"
cd "$here"
INC="-I$here -I$SRC -I$H -I$PORT"
CF="-static --specs=picolibc.specs -Wa,-march=$M -march=$M -mabi=ilp32 -std=gnu99 \
 -mstrict-align -msmall-data-limit=8 -ffunction-sections -fdata-sections -fno-common \
 -fno-builtin-printf -fno-pic -fno-pie -O2 -DITERATIONS=$ITER -DTOTAL_DATA_SIZE=2000 \
 -DPERFORMANCE_RUN=1 -DRTC_HZ=80000000 -DSYS_CLK=80000000 -DFLAGS_STR='\"scr1-ddr\"' -DMEM_LOCATION='\"DDR\"'"
OPTS="-static --specs=picolibc.specs -no-pie -march=$M -mabi=ilp32 -nostartfiles -nostdlib -Wl,--gc-sections"
rm -f core_portme.o mbox_syscalls.o syscalls.o uart.o
eval $CC $CF -D__ASSEMBLY__=1 $INC -c $H/crt-noreloc.S -o crt.o
if [[ "$OUTPUT" == mailbox ]]; then
    eval $CC $CF $INC -c core_portme.c   -o core_portme.o
    eval $CC $CF $INC -c mbox_syscalls.c -o mbox_syscalls.o
    OUTPUT_OBJECTS="mbox_syscalls.o"
else
    eval $CC $CF -DCOREMARK_OUTPUT_UART=1 $INC -c core_portme.c -o core_portme.o
    eval $CC $CF $INC -c "$PORT/syscalls.c" -o syscalls.o
    eval $CC $CF $INC -c "$H/uart.c"        -o uart.o
    OUTPUT_OBJECTS="syscalls.o uart.o"
fi
eval $CC $CF $INC -c $H/sc_print.c   -o sc_print.o
for f in core_list_join core_matrix core_main core_util core_state; do eval $CC $CF $INC -c $SRC/$f.c -o $f.o; done
$CC $OPTS crt.o core_portme.o $OUTPUT_OBJECTS sc_print.o \
    core_list_join.o core_matrix.o core_main.o core_state.o core_util.o \
    -T "$LD" -Wl,-Map=coremark_ddr.map -Wl,--start-group -lc -lgcc -Wl,--end-group \
    -o coremark_ddr.elf
riscv64-unknown-elf-size coremark_ddr.elf
riscv64-unknown-elf-objcopy -O binary coremark_ddr.elf coremark_ddr.bin
symbols=$(riscv64-unknown-elf-nm coremark_ddr.elf)
if [[ "$OUTPUT" == mailbox ]]; then
    grep -q ' mbox_init$' <<<"$symbols"
    grep -q ' mbox_finish$' <<<"$symbols"
else
    grep -q ' sc1f_uart_init$' <<<"$symbols"
    if grep -q ' mbox_\(init\|finish\)$' <<<"$symbols"; then
        echo "error: mailbox symbols leaked into the UART build" >&2
        exit 1
    fi
fi
echo "coremark_ddr.bin: $(wc -c < coremark_ddr.bin) B -> load at PS 0x70000000 (dd, fast)"
echo "output backend: $OUTPUT"
if [[ "$OUTPUT" == mailbox ]]; then
    echo "run: tools/scr1run.py --ddr tests/coremark_bram/coremark_ddr.bin   (or on-board scr1load_ddr.sh --mbox)"
else
    echo "run: load/start coremark_ddr.bin without mailbox polling; read the result from UART"
fi
