// bpu_straddle.S - profile: a 32-bit TAKEN branch that straddles a fetch-word
// boundary (rvi_unaligned class: RVI on the odd halfword). Exercises the straddle
// steer: armed on word N, applied on word N+1 (three 2-byte instructions put the
// 4-byte branch on the odd half).
#include "riscv_macros.h"

    .text
    .globl main
    .option push
    .option rvc

main:
    li   s0, 200                // iterations
    li   s1, 0                  // accumulator

    .balign 4
1:  c.addi s1, 1                // even half, 2 bytes
    c.addi s0, -1               // odd half,  2 bytes
    c.nop                       // even half, 2 bytes
    blt  zero, s0, 1b           // odd half, 4 bytes: straddle class, taken while s0 > 0
    j    3f
2:  li   a0, 2                  // marker: must not be reached
    ret
3:  li   t3, 200
    bne  s1, t3, 4f
    li   a0, 0
    ret
4:  li   a0, 1
    ret
    .option pop
