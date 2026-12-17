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
    li   a1, 0
    li   a2, 0
1:  c.jal worker          // compressed call into a word-aligned block
    addi s0, s0, -1       // compressed
    c.bnez s0, 1b         // compressed
    // Self-check: 4000 compressed calls; worker increments a1 and mirrors it to a2.
    li   t0, 4000
    bne  a1, t0, rvc_fail
    bne  a2, t0, rvc_fail
    bne  s0, zero, rvc_fail
    li   a0, 0
    j    rvc_done
rvc_fail:
    li   a0, 1
rvc_done:
    lw   ra, 12(sp)
    lw   s0, 8(sp)
    addi sp, sp, 16
    ret

    .balign 4
worker:
    addi a1, a1, 1        // C1 compressed
    c.mv a2, a1
    ret                   // C2 compressed
