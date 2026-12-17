// p04_sort.S - P04 performance microbenchmark: bubble sort with data-dependent
// branches (48 unique byte values generated from an LCG-like formula, 4 repetitions
// with different seeds). Self-check: strictly increasing order and a polynomial hash
// of each sorted array, accumulated over the 4 repetitions (a0 == 0 on PASS).
#include "riscv_macros.h"

    .text
    .globl main

main:
    addi sp, sp, -288
    sw   ra, 284(sp)
    sw   s0, 280(sp)
    sw   s1, 276(sp)
    sw   s2, 272(sp)
    sw   s3, 268(sp)
    sw   s4, 264(sp)
    sw   s5, 260(sp)
    sw   s6, 256(sp)
    sw   s7, 252(sp)
    mv   s4, sp                 // array base (48 words = 192 bytes)
    li   s5, 0                  // aggregate hash
    li   s7, 0                  // repetition index
    li   s6, 4                  // repetitions

rep_loop:
    // seed = 11 + 7*rep
    li   t0, 7
    mul  s0, s7, t0
    addi s0, s0, 11
    li   t0, 0
    li   t1, 48
init_loop:
    li   t2, 37
    mul  t3, t0, t2
    add  t3, t3, s0
    andi t3, t3, 63             // unique for 48 entries since gcd(37,64)=1
    slli t4, t0, 2
    add  t4, t4, s4
    sw   t3, 0(t4)
    addi t0, t0, 1
    blt  t0, t1, init_loop

    // --- bubble sort ascending; early exit when a pass makes no swap ---
    li   s1, 47                 // pass upper bound (comparisons 0..s1-1)
outer_sort:
    li   t0, 0                  // j
    li   s2, 0                  // swapped flag
inner_sort:
    slli t2, t0, 2
    add  t2, t2, s4
    lw   t3, 0(t2)
    lw   t4, 4(t2)
    ble  t3, t4, no_swap
    sw   t4, 0(t2)
    sw   t3, 4(t2)
    li   s2, 1
no_swap:
    addi t0, t0, 1
    blt  t0, s1, inner_sort
    beqz s2, sort_done
    addi s1, s1, -1
    bgtz s1, outer_sort
sort_done:

    // --- verify strictly increasing and hash: h = h*31 + a[i] ---
    lw   t3, 0(s4)
    mv   s3, t3                 // h = a[0]
    li   t0, 1
    li   t1, 48
verify_loop:
    slli t2, t0, 2
    add  t2, t2, s4
    lw   t4, 0(t2)
    bge  t3, t4, sort_fail      // duplicate or out of order
    li   t5, 31
    mul  s3, s3, t5
    add  s3, s3, t4
    mv   t3, t4
    addi t0, t0, 1
    blt  t0, t1, verify_loop
    add  s5, s5, s3

    addi s7, s7, 1
    blt  s7, s6, rep_loop

    li   t0, 0xcaf85b7c         // expected aggregate hash (mod 2^32)
    bne  s5, t0, sort_fail
    li   a0, 0
    j    sort_exit
sort_fail:
    li   a0, 1
sort_exit:
    lw   s7, 252(sp)
    lw   s6, 256(sp)
    lw   s5, 260(sp)
    lw   s4, 264(sp)
    lw   s3, 268(sp)
    lw   s2, 272(sp)
    lw   s1, 276(sp)
    lw   s0, 280(sp)
    lw   ra, 284(sp)
    addi sp, sp, 288
    ret
