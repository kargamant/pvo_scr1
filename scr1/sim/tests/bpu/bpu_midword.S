// bpu_midword.S - profile: two compressed branches inside ONE fetch word.
// Phase A: low-half branch taken  -> the high half must be skipped (+2 squash path).
// Phase B: low-half branch not taken, high-half branch taken.
// The "poison" instructions must never execute; a wrong squash/steer makes them run.
#include "riscv_macros.h"

    .text
    .globl main
    .option push
    .option rvc

main:
    li   s0, 0                  // executed-lines accumulator
    li   s1, 0                  // poison accumulator
    li   a0, 0                  // phase A: low branch taken

    .balign 4
1:  c.beqz a0, 2f               // LOW half: taken -> skip the high half
    c.addi s1, 31               // HIGH half: poison if executed
2:  c.addi s0, 1

    li   a0, 1                  // phase B: low branch not taken
    li   a1, 1                  // high branch taken
    .balign 4
3:  c.beqz a0, 4f               // LOW half: not taken
    c.bnez a1, 4f               // HIGH half: taken -> skip the poison below
    c.addi s1, 31               // poison if both branches were skipped
4:  c.addi s0, 1

    li   t3, 2
    bne  s0, t3, 8f
    bnez s1, 8f
    li   a0, 0
    j    9f
8:  li   a0, 1
9:  ret
    .option pop
