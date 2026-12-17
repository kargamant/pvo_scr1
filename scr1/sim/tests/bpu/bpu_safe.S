// bpu_safe.S - profile: a taken direct branch that ends on a fetch-word boundary
// ("safe" class: RVI on the even halfword). Exercises BTB early steer + BHT.
// Pass: the loop counter and the accumulator are exact; the fall-through marker
// is never executed (a wrong steer into the fall-through would set a0=2).
#include "riscv_macros.h"

    .text
    .globl main

main:
    li   t0, 0                  // iterations
    li   t1, 200                // loop count
    li   t2, 0                  // accumulator

    .balign 4
1:  addi t2, t2, 1
    addi t0, t0, 1
    .balign 4
    blt  t0, t1, 1b             // taken branch, ends on a word boundary (safe)
    j    3f                     // fall-through of the branch: must never run
2:  li   a0, 2                  // marker: fell through a taken branch
    ret
3:  li   t3, 200
    bne  t2, t3, 4f
    li   a0, 0
    ret
4:  li   a0, 1
    ret
