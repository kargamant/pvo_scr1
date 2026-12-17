// p02_pattern.S - P02 performance microbenchmark: periodic branch outcome patterns.
//
// Four periodic patterns of 1024 iterations each exercise bimodal 2-bit counters:
//   A: NT,T alternating        (period 2, 50% taken)  -> 512 not-taken
//   B: T,T,T,NT                (period 4, 75% taken)  -> 256 not-taken
//   C: T x7, NT                (period 8, 87.5% taken)-> 128 not-taken
//   D: T,T,NT,NT               (period 4, 50% taken)  -> 512 not-taken
// The branch skips a single additive instruction; the skipped-path counters are the
// self-check (a wrong direction only changes performance, not correctness, so the
// arithmetic check validates the executed path).
#include "riscv_macros.h"

    .text
    .globl main

main:
    li   s0, 0
    li   s1, 1024

    // Pattern A: branch taken when s0 is odd (alternating NT/T)
    li   s2, 0
    li   s0, 0
pa:
    andi t1, s0, 1
    bnez t1, pa_skip
    addi s2, s2, 1
pa_skip:
    addi s0, s0, 1
    blt  s0, s1, pa
    li   t0, 512
    bne  s2, t0, pattern_fail

    // Pattern B: T,T,T,NT (taken when s0[1:0] != 0)
    li   s3, 0
    li   s0, 0
pb:
    andi t1, s0, 3
    bnez t1, pb_skip
    addi s3, s3, 1
pb_skip:
    addi s0, s0, 1
    blt  s0, s1, pb
    li   t0, 256
    bne  s3, t0, pattern_fail

    // Pattern C: T x7, NT (taken when s0[2:0] != 0)
    li   s4, 0
    li   s0, 0
pc:
    andi t1, s0, 7
    bnez t1, pc_skip
    addi s4, s4, 1
pc_skip:
    addi s0, s0, 1
    blt  s0, s1, pc
    li   t0, 128
    bne  s4, t0, pattern_fail

    // Pattern D: T,T,NT,NT (taken when s0[1:0] < 2)
    li   s5, 0
    li   s0, 0
pd:
    andi t1, s0, 3
    li   t2, 2
    blt  t1, t2, pd_skip
    addi s5, s5, 1
pd_skip:
    addi s0, s0, 1
    blt  s0, s1, pd
    li   t0, 512
    bne  s5, t0, pattern_fail

    li   a0, 0
    ret
pattern_fail:
    li   a0, 1
    ret
