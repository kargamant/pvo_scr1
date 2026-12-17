// bpu_fencei.S - FENCE.I flush redirect (CG-12 fence_i, CG-06 reason=flush).
// FENCE.I triggers an EXU redirect (flush) without an exception. Self-check:
// a0 == 0 (any trap would exit through the default handler with a0=mcause != 0).
#include "riscv_macros.h"
    .option norvc
    .text
    .globl main
main:
    fence.i
    nop
    li   a0, 0
    j    SIM_EXIT
