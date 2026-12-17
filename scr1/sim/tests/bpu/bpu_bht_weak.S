// bpu_bht_weak.S - BHT weak-state profile.
//
// A conditional branch that is NOT taken the first two times it executes and taken on
// the third: the first observation trains the entry to the weak state 01, the second
// update is "01 + not-taken" (the counter must move to 00 without wrapping), the third is
// "state before update 01 + taken". Together with the always-taken loops of the other
// tests this covers the weak-state bins of the BHT coverage model.
#include "riscv_macros.h"

    .text
    .globl main

main:
    li   s0, 0                  // counter
    li   t1, 3                  // taken on the third iteration

1:  addi s0, s0, 1
    beq  s0, t1, 2f             // nt, nt, taken
    j    1b
2:  li   t3, 3
    bne  s0, t3, 3f

    // second branch: not-taken once (trains 01), then taken (state 01 + taken)
    li   s1, 0
    li   t2, 2
5:  addi s1, s1, 1
    beq  s1, t2, 6f
    j    5b
6:  li   a0, 0
    j    4f
3:  li   a0, 1
4:  ret
