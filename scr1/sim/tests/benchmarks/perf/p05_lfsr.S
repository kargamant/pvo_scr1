// p05_lfsr.S - P05 performance microbenchmark (lfsr): xorshift32-driven data-dependent
// branches (50%, 87.5%, 50% taken) plus a conditional call. PASS when a0 == 0.
#include "riscv_macros.h"

    .text
    .globl main

main:
    addi sp, sp, -16
    sw   ra, 12(sp)
    sw   s0, 8(sp)
    sw   s1, 4(sp)

    li   s0, 0xACE1BEEF         // xorshift32 state
    li   s1, 2048               // iterations
    li   s2, 0                  // checksum

lfsr_loop:
    slli t0, s0, 13
    xor  s0, s0, t0
    srli t0, s0, 17
    xor  s0, s0, t0
    slli t0, s0, 5
    xor  s0, s0, t0

    andi t1, s0, 1
    beqz t1, lskip1
    addi s2, s2, 1
lskip1:
    andi t1, s0, 7
    beqz t1, lskip2
    addi s2, s2, 2
lskip2:
    andi t1, s0, 0x30
    beqz t1, lskip3
    addi s2, s2, 3
    jal  ra, lhelper
lskip3:
    andi t1, s0, 2
    bnez t1, lskip4
    addi s2, s2, 4
lskip4:
    addi s1, s1, -1
    bnez s1, lfsr_loop

    li   t0, 30388
    bne  s2, t0, lfsr_fail
    li   a0, 0
    j    lfsr_done
lfsr_fail:
    li   a0, 1
lfsr_done:
    lw   s1, 4(sp)
    lw   s0, 8(sp)
    lw   ra, 12(sp)
    addi sp, sp, 16
    ret

lhelper:
    addi s2, s2, 11
    ret
