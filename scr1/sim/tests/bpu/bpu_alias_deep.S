// bpu_alias_deep.S - deep BTB/BHT index aliasing (CG-07).
//
// Five taken conditional-branch sites A..E at 0x2000,0x2800,0x3000,0x3800,0x4000:
// all are multiples of 0x800, so pc[10:0]==0 -> the same BTB index (pc[9:2]==0)
// AND the same BHT index (pc[10:1]==0), with five different BTB tags.
// A,B,D execute once; C and E execute twice through a loop-back branch located at
// another BTB/BHT index.  This yields:
//   - cp_btb_same_idx_branches n3 (at C) and n4plus (at D/E);
//   - cp_bht_same_idx n3_4 (at C/D) and n5plus (at E);
//   - x_btb_n_tag n3xmiss (first C), n3xhit (second C), n4plusxmiss (D/E first),
//     n4plusxhit (second E).
// Self-check: a0 == 0 and s0 == 7 (A1+B1+C2+D1+E2).
#include "riscv_macros.h"

    .option norvc
    .text
    .globl main
main:
    li   s0, 0
    li   s1, 0
    li   s2, 0
    j    a_site

check:
    li   t0, 7
    bne  s0, t0, fail
    li   a0, 0
    j    done
fail:
    li   a0, 1
done:
    j    SIM_EXIT

    .section .sa, "ax"
    .org 0
a_site:
    beq  x0, x0, a_next        // site A (pc[9:2]==0, tag 0x8)
a_next:
    addi s0, s0, 1
    j    b_site

    .section .sb, "ax"
    .org 0
b_site:
    beq  x0, x0, b_next        // site B (tag 0xa)
b_next:
    addi s0, s0, 1
    j    c_site

    .section .sc, "ax"
    .org 0
c_site:
    beq  x0, x0, c_next        // site C (tag 0xc)
c_next:
    addi s0, s0, 1
    addi s1, s1, 1
    li   t0, 2
    bne  s1, t0, c_site        // loop back once: second C read hits the BTB tag
    j    d_site

    .section .sd, "ax"
    .org 0
d_site:
    beq  x0, x0, d_next        // site D (tag 0xe)
d_next:
    addi s0, s0, 1
    j    e_site

    .section .se, "ax"
    .org 0
e_site:
    beq  x0, x0, e_next        // site E (tag 0x10)
e_next:
    addi s0, s0, 1
    addi s2, s2, 1
    li   t0, 2
    bne  s2, t0, e_site        // loop back once: second E read hits the BTB tag
    j    check
