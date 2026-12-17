// bpu_stress.S - long branch-heavy workload for predictor metrics (not a functional test).
//
// An LFSR drives data-dependent branches, a periodic call exercises the RAS, and the loop
// runs long enough (~300k instructions) to give meaningful MPKI/IPC numbers and to compare
// the predictor against the no-predictor baseline. Result: a0 = 0 when the checksum matches.
#include "riscv_macros.h"

    .text
    .globl main

main:
    addi sp, sp, -16
    sw   ra, 12(sp)
    li   s0, 0x1234          // LFSR state
    li   s1, 20000           // iterations
    li   s2, 0               // checksum
    li   s3, 0               // helper calls

loop:
    li   t0, 3
    mul  s0, s0, t0
    addi s0, s0, 1
    andi t1, s0, 0x10
    beqz t1, L1
    addi s2, s2, 1
    j    L2
L1: addi s2, s2, 2
L2: andi t1, s0, 0x20
    beqz t1, L3
    addi s2, s2, 3
    j    L4
L3: addi s2, s2, 4
L4: andi t1, s0, 0x1F
    bnez t1, L5
    jal  ra, helper
    addi s3, s3, 1
L5: addi s1, s1, -1
    bnez s1, loop

    // Real self-check: deterministic LFSR + checksum (s2) and helper-call count (s3).
    li   t0, 108750
    bne  s2, t0, stress_fail
    li   t0, 1250
    bne  s3, t0, stress_fail
    li   a0, 0
    j    stress_done
stress_fail:
    li   a0, 1
stress_done:
    lw   ra, 12(sp)
    addi sp, sp, 16
    ret

helper:
    li   t2, 0
    li   t3, 4
h1: addi t2, t2, 1
    li   t3, 4
    blt  t2, t3, h1      // 4 iterations
    addi s2, s2, 7
    ret
