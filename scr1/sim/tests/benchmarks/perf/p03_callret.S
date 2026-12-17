// p03_callret.S - P03 performance microbenchmark: call/return heavy (fib + call chain).
//
// Recursive fib(15) exercises the RAS and return prediction under deep recursion;
// 128 iterations of a 4-level call chain exercise push/pop nesting; 96 indirect calls
// through a function pointer exercise I-BTB/RAS interplay from one call site.
// PASS when a0 == 0 after all expected-value checks.
#include "riscv_macros.h"

    .text
    .globl main

main:
    addi sp, sp, -16
    sw   ra, 12(sp)
    sw   s0, 8(sp)
    sw   s1, 4(sp)

    li   a0, 15
    jal  ra, fib
    mv   s0, a0                 // fib(15) = 610

    li   s1, 0
    li   t0, 128
chain_loop:
    jal  ra, c1
    add  s1, s1, a0
    addi t0, t0, -1
    bnez t0, chain_loop

    la   t1, fp_func
    li   t2, 96
    li   s2, 0
ind_loop:
    jalr ra, t1, 0
    add  s2, s2, a0
    addi t2, t2, -1
    bnez t2, ind_loop

    li   t0, 610
    bne  s0, t0, callret_fail
    li   t0, 1280               // 128 * (1+2+3+4)
    bne  s1, t0, callret_fail
    li   t0, 288                // 96 * 3
    bne  s2, t0, callret_fail
    li   a0, 0
    j    callret_done
callret_fail:
    li   a0, 1
callret_done:
    lw   s1, 4(sp)
    lw   s0, 8(sp)
    lw   ra, 12(sp)
    addi sp, sp, 16
    ret

// --- recursive Fibonacci ---
fib:
    li   t0, 2
    blt  a0, t0, fib_base
    addi sp, sp, -16
    sw   ra, 12(sp)
    sw   s0, 8(sp)
    sw   s1, 4(sp)
    mv   s0, a0
    addi a0, s0, -1
    jal  ra, fib
    mv   s1, a0
    addi a0, s0, -2
    jal  ra, fib
    add  a0, a0, s1
    lw   s1, 4(sp)
    lw   s0, 8(sp)
    lw   ra, 12(sp)
    addi sp, sp, 16
    ret
fib_base:
    ret

// --- 4-level call chain, returns 1+2+3+4 = 10 ---
c1: addi sp, sp, -16
    sw   ra, 12(sp)
    li   a0, 1
    jal  ra, c2
    addi a0, a0, 1
    lw   ra, 12(sp)
    addi sp, sp, 16
    ret
c2: addi sp, sp, -16
    sw   ra, 12(sp)
    li   a0, 2
    jal  ra, c3
    addi a0, a0, 2
    lw   ra, 12(sp)
    addi sp, sp, 16
    ret
c3: addi sp, sp, -16
    sw   ra, 12(sp)
    li   a0, 3
    jal  ra, c4
    addi a0, a0, 3
    lw   ra, 12(sp)
    addi sp, sp, 16
    ret
c4: li   a0, 4
    ret

// --- indirect-call target ---
fp_func:
    li   a0, 3
    ret
