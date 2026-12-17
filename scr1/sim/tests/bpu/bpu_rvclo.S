// bpu_rvclo.S - profile: a compressed branch in the LOW half of a fetch word
// (rvc_low class). Exercises the rvclo predecode steer + entered_high gating.
// Compressed instructions can only use x8..x15, hence the s0/s1 counters.
#include "riscv_macros.h"

    .text
    .globl main
    .option push
    .option rvc

main:
    li   s0, 200                // iterations
    li   s1, 0                  // accumulator

    .balign 4                   // word-aligned: the c.bnez below sits on the even half
1:  c.addi s1, 1                // 2 bytes
    c.addi s0, -1               // 2 bytes  -> next instruction starts on the even half
    c.bnez s0, 1b               // compressed taken branch, rvc_low class
    j    3f
2:  li   a0, 2
    ret
3:  li   t3, 200
    bne  s1, t3, 4f
    li   a0, 0
    ret
4:  li   a0, 1
    ret
    .option pop
