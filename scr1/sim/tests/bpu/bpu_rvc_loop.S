// bpu_rvc_loop.S - tight RVC loop that re-executes the same word many times.
//
// Mimics the access pattern around the CoreMark trap: a small all-compressed function is
// called from a compressed jump and returns, so the same fetch word is consumed again and
// again through the queue (fresh fetch, steer flag, entered-high state).
#include "riscv_macros.h"

    .text
    .globl main

main:
    addi sp, sp, -16
    sw   ra, 12(sp)       // the compressed calls below clobber ra
    sw   s0, 8(sp)
    li   s0, 4000
1:  c.jal worker          // compressed call into a word-aligned block
    addi s0, s0, -1       // compressed
    c.bnez s0, 1b         // compressed
    li   a0, 0
    lw   ra, 12(sp)
    lw   s0, 8(sp)
    addi sp, sp, 16
    ret

    .balign 4
worker:
    addi a1, a1, 1        // C1 compressed
    c.mv a2, a1
    ret                   // C2 compressed
