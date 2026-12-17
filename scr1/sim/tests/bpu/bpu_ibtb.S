// bpu_ibtb.S - I-BTB profile: indirect calls through a table of three targets, two
// passes. The same call site sees a changing (polymorphic) target in the first pass
// (I-BTB miss/mispredict, recovered) and a repeating target in the second (I-BTB hit).
#include "riscv_macros.h"

    .text
    .globl main

main:
    addi sp, sp, -16
    sw   ra, 12(sp)
    li   s0, 0                  // accumulator
    li   s1, 2                  // passes over the table

1:  la   t0, table
    li   s2, 3                  // table entries
2:  lw   t1, 0(t0)
    jalr ra, t1, 0              // indirect call: I-BTB target + RAS push
    addi t0, t0, 4
    addi s2, s2, -1
    bnez s2, 2b
    addi s1, s1, -1
    bnez s1, 1b

    li   t3, 24                 // 2 passes * (1+2+3) * 2? no: 2*(1+2+3)=12
    li   t3, 12
    bne  s0, t3, 9f
    li   a0, 0
    j    8f
9:  li   a0, 1
8:  lw   ra, 12(sp)
    addi sp, sp, 16
    ret

f1: addi s0, s0, 1
    ret
f2: addi s0, s0, 2
    ret
f3: addi s0, s0, 3
    ret

    .balign 4
table:
    .word f1
    .word f2
    .word f3
