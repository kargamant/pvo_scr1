// bpu_ras.S - RAS profile: a call chain five deep (deeper than SCR1_RAS_DEPTH=4),
// executed twice. Exercises RAS push/pop, wrap, and the return-target prediction.
// Note: the predictor never flushes the RAS on mispredicts, so the second pass also
// re-trains the stack after the wrap.
#include "riscv_macros.h"

    .text
    .globl main

main:
    addi sp, sp, -16
    sw   ra, 12(sp)
    li   s0, 0                  // accumulator
    jal  ra, f1
    jal  ra, f1                 // second pass
    li   t3, 30                 // 2 * (1+2+3+4+5)
    bne  s0, t3, 9f
    li   a0, 0
    j    8f
9:  li   a0, 1
8:  lw   ra, 12(sp)
    addi sp, sp, 16
    ret

f1: addi s0, s0, 1
    addi sp, sp, -16
    sw   ra, 12(sp)
    jal  ra, f2
    lw   ra, 12(sp)
    addi sp, sp, 16
    ret

f2: addi s0, s0, 2
    addi sp, sp, -16
    sw   ra, 12(sp)
    jal  ra, f3
    lw   ra, 12(sp)
    addi sp, sp, 16
    ret

f3: addi s0, s0, 3
    addi sp, sp, -16
    sw   ra, 12(sp)
    jal  ra, f4
    lw   ra, 12(sp)
    addi sp, sp, 16
    ret

f4: addi s0, s0, 4
    addi sp, sp, -16
    sw   ra, 12(sp)
    jal  ra, f5
    lw   ra, 12(sp)
    addi sp, sp, 16
    ret

f5: addi s0, s0, 5
    ret
