// p01_loops.S - P01 performance microbenchmark: three nested counted loops.
//
// Independent workload to measure the predictor on loop branches (predictable taken
// loop-back branches and the final not-taken exits). No libc; PASS when a0 == 0.
// Self-check: the innermost body executes 40 * 25 * 8 = 8000 times.
#include "riscv_macros.h"

    .text
    .globl main

main:
    li   s0, 0                  // inner body count
    li   s1, 0                  // outer counter
    li   t0, 40                 // outer limit
outer:
    li   s2, 0                  // middle counter
    li   t1, 25                 // middle limit
mid:
    li   s3, 0                  // inner counter
    li   t2, 8                  // inner limit
inner:
    addi s0, s0, 1
    addi s3, s3, 1
    blt  s3, t2, inner
    addi s2, s2, 1
    blt  s2, t1, mid
    addi s1, s1, 1
    blt  s1, t0, outer

    li   t0, 8000
    bne  s0, t0, loops_fail
    li   a0, 0
    ret
loops_fail:
    li   a0, 1
    ret
