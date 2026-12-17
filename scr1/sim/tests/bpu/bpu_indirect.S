// bpu_indirect.S - computed control transfers (switch/table dispatch) with several
// distinct targets per site: a jump table (indirect jump) and function pointers used
// from several call sites (indirect call, so return targets differ), plus deep nesting.
#include "riscv_macros.h"

    .text
    .globl main

main:
    addi sp, sp, -24
    sw   ra, 20(sp)
    sw   s0, 16(sp)
    sw   s1, 12(sp)
    sw   s2, 8(sp)
    sw   s3, 4(sp)

    // --- jump table: 4 distinct targets for one indirect jump site ---
    li   s0, 0
    li   s1, 16
    li   s2, 0
    li   s3, 0
1:  andi t0, s0, 3
    la   t1, jtab
    slli t2, t0, 2
    add  t1, t1, t2
    lw   t1, 0(t1)
    jalr x0, t1, 0          // indirect jump, target varies
back:
    addi s0, s0, 1
    addi s1, s1, -1
    bnez s1, 1b

    // --- two-target indirect jump site ---
    li   s0, 0
    li   s1, 6
2:  andi t0, s0, 1
    la   t1, jtab2
    slli t2, t0, 2
    add  t1, t1, t2
    lw   t1, 0(t1)
    jalr x0, t1, 0          // indirect jump, target alternates between two addresses
back2:
    addi s0, s0, 1
    addi s1, s1, -1
    bnez s1, 2b

    // --- function pointer calls from three distinct call sites: the same return site
    //     (in f0) sees three different return addresses ---
    la   t3, f0
    jalr ra, t3, 0
    la   t3, f1
    jalr ra, t3, 0
    la   t3, f0
    jalr ra, t3, 0
    la   t3, f0
    jalr ra, t3, 0

    // --- nested call chain deeper than four ---
    jal  ra, d1

    // Self-check: jtab 16x(1+2+3+4 cycle)=40, jtab2 6x(5+6)=33, d1..d5=5 -> 78;
    // pointer calls f0/f1/f0/f0 -> s3=5.
    li   t0, 78
    bne  s2, t0, indirect_fail
    li   t0, 5
    bne  s3, t0, indirect_fail
    li   a0, 0
    j    indirect_done
indirect_fail:
    li   a0, 1
indirect_done:
    lw   ra, 20(sp)
    lw   s0, 16(sp)
    lw   s1, 12(sp)
    lw   s2, 8(sp)
    lw   s3, 4(sp)
    addi sp, sp, 24
    ret

    .balign 4
d1: addi sp, sp, -16
    sw   ra, 12(sp)
    addi s2, s2, 1
    jal  ra, d2
    lw   ra, 12(sp)
    addi sp, sp, 16
    ret
d2: addi sp, sp, -16
    sw   ra, 12(sp)
    addi s2, s2, 1
    jal  ra, d3
    lw   ra, 12(sp)
    addi sp, sp, 16
    ret
d3: addi sp, sp, -16
    sw   ra, 12(sp)
    addi s2, s2, 1
    jal  ra, d4
    lw   ra, 12(sp)
    addi sp, sp, 16
    ret
d4: addi sp, sp, -16
    sw   ra, 12(sp)
    addi s2, s2, 1
    jal  ra, d5
    lw   ra, 12(sp)
    addi sp, sp, 16
    ret
d5: addi s2, s2, 1
    ret

    .balign 4
jtab:
    .word j0, j1, j2, j3
j0: addi s2, s2, 1
    j back
j1: addi s2, s2, 2
    j back
j2: addi s2, s2, 3
    j back
j3: addi s2, s2, 4
    j back

    .balign 4
jtab2:
    .word k0, k1
k0: addi s2, s2, 5
    j back2
k1: addi s2, s2, 6
    j back2

    .balign 4
f0: addi s3, s3, 1
    ret
f1: addi s3, s3, 2
    ret
