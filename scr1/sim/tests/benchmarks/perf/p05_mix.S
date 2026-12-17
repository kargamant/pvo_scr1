// p05_mix.S - P05 performance microbenchmark (mix): loop + indirect jump + calls +
// data-dependent branches on an LCG state. PASS when a0 == 0 after checksum checks.
#include "riscv_macros.h"

    .text
    .globl main

main:
    addi sp, sp, -32
    sw   ra, 28(sp)
    sw   s0, 24(sp)
    sw   s1, 20(sp)
    sw   s2, 16(sp)
    sw   s3, 12(sp)
    sw   s4, 8(sp)

    li   s0, 0x5A17             // LCG state
    li   s1, 1024               // iterations
    li   s2, 0                  // checksum
    li   s3, 0                  // switch sum
    la   s4, mtab

mix_loop:
    li   t0, 3
    mul  s0, s0, t0
    addi s0, s0, 1
    andi t1, s0, 3
    slli t2, t1, 2
    add  t2, t2, s4
    lw   t2, 0(t2)
    jalr x0, t2, 0
m0: addi s3, s3, 1
    j    ma
m1: addi s3, s3, 2
    j    ma
m2: addi s3, s3, 3
    j    ma
m3: addi s3, s3, 4
ma:
    andi t1, s0, 0x10
    beqz t1, mskip
    addi s2, s2, 5
    jal  ra, helper
mskip:
    andi t1, s0, 0x20
    beqz t1, mskip2
    addi s2, s2, 9
mskip2:
    add  s2, s2, s3
    addi s1, s1, -1
    bnez s1, mix_loop

    li   t0, 1847296
    bne  s2, t0, mix_fail
    li   a0, 0
    j    mix_done
mix_fail:
    li   a0, 1
mix_done:
    lw   s4, 8(sp)
    lw   s3, 12(sp)
    lw   s2, 16(sp)
    lw   s1, 20(sp)
    lw   s0, 24(sp)
    lw   ra, 28(sp)
    addi sp, sp, 32
    ret

helper:
    addi s2, s2, 7
    ret

    .balign 4
mtab:
    .word m0, m1, m2, m3
