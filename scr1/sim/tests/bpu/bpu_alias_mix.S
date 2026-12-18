// bpu_alias_mix.S - mixed BTB/BHT aliasing (CG-07 x_bht_n_btb_n).
//
// Five taken conditional-branch sites all share BTB index 0 (pc[9:2]==0) but differ
// in BHT index bits (pc[10:1]): bit10 (0x400) and bit1 are outside the BTB index.
// Word-aligned sites:
//   A = 0x8000, B = 0x8800, C = 0x9000 : bit10=0 -> BHT index 0     (same BTB index 0)
//   X = 0x8400, D = 0x8C00             : bit10=1 -> BHT index 0x200 (same BTB index 0)
// Executed in order X, A, B, X, C, X, D (X runs three times; the coverage model
// samples the *retiring* site, so the unique-BHT site X must retire again once the
// BTB-index site count has grown):
//   X: btb_n=1, bht_n=1
//   A: btb_n=2, bht_n=2
//   B: btb_n=3, bht_n=2 (A,B)   -> n2 x n3
//   X: btb_n=3, bht_n=1         -> n1 x n3
//   C: btb_n=4, bht_n=3 (A,B,C) -> n3_4 x n4plus
//   X: btb_n=4, bht_n=1         -> n1 x n4plus
//   D: btb_n=4, bht_n=2 (X,D)   -> n2 x n4plus
// All five remaining x_bht_n_btb_n bins: n1xn3, n1xn4plus, n2xn3, n2xn4plus, n3_4xn4plus.
// Self-check: s0 == 7 (3*X + A + B + C + D).
#include "riscv_macros.h"

    .option norvc
    .text
    .globl main
main:
    li   s0, 0
    j    x_site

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
    beq  x0, x0, a_next          // A: 0x8000, BHT index 0
a_next:
    addi s0, s0, 1
    j    b_site

    .section .sx, "ax"
    .org 0
x_site:
    beq  x0, x0, x_next          // X: 0x8400, BHT index 0x200
x_next:
    addi s0, s0, 1
    li   t0, 1
    beq  s0, t0, x_go_a
    li   t0, 4
    beq  s0, t0, x_go_c
    j    d_site
x_go_a:
    j    a_site
x_go_c:
    j    c_site

    .section .sb, "ax"
    .org 0
b_site:
    beq  x0, x0, b_next          // B: 0x8800, BHT index 0
b_next:
    addi s0, s0, 1
    j    x_site

    .section .sc, "ax"
    .org 0
c_site:
    beq  x0, x0, c_next          // C: 0x9000, BHT index 0
c_next:
    addi s0, s0, 1
    j    x_site

    .section .sd, "ax"
    .org 0
d_site:
    beq  x0, x0, d_next          // D: 0x8C00, BHT index 0x200
d_next:
    addi s0, s0, 1
    j    check
