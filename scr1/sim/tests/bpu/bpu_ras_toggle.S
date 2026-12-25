// bpu_ras_toggle.S - RAS stack-entry, return-address and call/return-kind toggle coverage.
//
// Eight chain blocks at addresses covering bits 6..19 both as 0 and 1
// (0x7E000, 0x7F040, 0x7F0C0, 0x7F140, 0x7F200, 0x7F400, 0x7F800, 0x80000).
// Each block executes an 8-deep nested call chain (RVC c.jal / c.jr, depth 8 >
// SCR1_RAS_DEPTH=4), so every stack entry (index 0..3) sees return addresses from
// several depths, and all four entries plus the combinational stack_d rotate through
// return addresses carrying the block address bits and the depth-dependent low bits
// (bit1 = 1 only for depth 0 since only its call site is at an even halfword).
// After the chains the test drains the stack and executes extra `ret`s with an empty
// RAS (underflow), and exercises RVI indirect call/return on link registers x1 and x5.
// Self-check: s0 == 8 (one increment per chain block), a0 == 0.
#include "riscv_macros.h"

    .option rvc
    .text
    .globl main

main:
    li   s0, 0
    j    c0

check:
    li   t0, 8
    bne  s0, t0, fail

    /* drain the RAS (crt's call main left one entry) and underflow: ret with empty stack */
    li   t2, 8
1:  la   ra, 2f
    ret
2:  addi t2, t2, -1
    bnez t2, 1b

    /* RVI indirect call/return on x1 and x5 link registers */
    la   t1, rfunc
    jalr ra, t1, 0
    la   t1, rfunc5
    jalr t0, t1, 0

    li   a0, 0
    j    done
fail:
    li   a0, 1
done:
    j    SIM_EXIT

rfunc:
    ret
    .balign 4
rfunc5:
    jalr x0, t0, 0

    .section .r0, "ax"
    .org 0
c0:
    c.jal f1_0              /* depth 0 call site at +0 (ret +2, bit1=1) */
    c.j   cend_0
cend_0:
    jal  x0, c1            /* after the 8-deep chain unwinds */
f1_0:
    c.mv  s1, ra
    c.addi s0, 1
    c.jal f2_0
    c.mv  ra, s1
    c.jr  ra
f2_0:
    c.mv  s2, ra
    c.jal f3_0
    c.mv  ra, s2
    c.jr  ra
f3_0:
    c.mv  s3, ra
    c.jal f4_0
    c.mv  ra, s3
    c.jr  ra
f4_0:
    c.mv  s4, ra
    c.jal f5_0
    c.mv  ra, s4
    c.jr  ra
f5_0:
    c.mv  s5, ra
    c.jal f6_0
    c.mv  ra, s5
    c.jr  ra
f6_0:
    c.mv  s6, ra
    c.jal f7_0
    c.mv  ra, s6
    c.jr  ra
f7_0:
    c.mv  s7, ra
    c.jal f8_0
    c.mv  ra, s7
    c.jr  ra
f8_0:
    c.jr  ra

    .section .r1, "ax"
    .org 0
c1:
    c.jal f1_1              /* depth 0 call site at +0 (ret +2, bit1=1) */
    c.j   cend_1
cend_1:
    jal  x0, c2            /* after the 8-deep chain unwinds */
f1_1:
    c.mv  s1, ra
    c.addi s0, 1
    c.jal f2_1
    c.mv  ra, s1
    c.jr  ra
f2_1:
    c.mv  s2, ra
    c.jal f3_1
    c.mv  ra, s2
    c.jr  ra
f3_1:
    c.mv  s3, ra
    c.jal f4_1
    c.mv  ra, s3
    c.jr  ra
f4_1:
    c.mv  s4, ra
    c.jal f5_1
    c.mv  ra, s4
    c.jr  ra
f5_1:
    c.mv  s5, ra
    c.jal f6_1
    c.mv  ra, s5
    c.jr  ra
f6_1:
    c.mv  s6, ra
    c.jal f7_1
    c.mv  ra, s6
    c.jr  ra
f7_1:
    c.mv  s7, ra
    c.jal f8_1
    c.mv  ra, s7
    c.jr  ra
f8_1:
    c.jr  ra

    .section .r2, "ax"
    .org 0
c2:
    c.jal f1_2              /* depth 0 call site at +0 (ret +2, bit1=1) */
    c.j   cend_2
cend_2:
    jal  x0, c3            /* after the 8-deep chain unwinds */
f1_2:
    c.mv  s1, ra
    c.addi s0, 1
    c.jal f2_2
    c.mv  ra, s1
    c.jr  ra
f2_2:
    c.mv  s2, ra
    c.jal f3_2
    c.mv  ra, s2
    c.jr  ra
f3_2:
    c.mv  s3, ra
    c.jal f4_2
    c.mv  ra, s3
    c.jr  ra
f4_2:
    c.mv  s4, ra
    c.jal f5_2
    c.mv  ra, s4
    c.jr  ra
f5_2:
    c.mv  s5, ra
    c.jal f6_2
    c.mv  ra, s5
    c.jr  ra
f6_2:
    c.mv  s6, ra
    c.jal f7_2
    c.mv  ra, s6
    c.jr  ra
f7_2:
    c.mv  s7, ra
    c.jal f8_2
    c.mv  ra, s7
    c.jr  ra
f8_2:
    c.jr  ra

    .section .r3, "ax"
    .org 0
c3:
    c.jal f1_3              /* depth 0 call site at +0 (ret +2, bit1=1) */
    c.j   cend_3
cend_3:
    jal  x0, c4            /* after the 8-deep chain unwinds */
f1_3:
    c.mv  s1, ra
    c.addi s0, 1
    c.jal f2_3
    c.mv  ra, s1
    c.jr  ra
f2_3:
    c.mv  s2, ra
    c.jal f3_3
    c.mv  ra, s2
    c.jr  ra
f3_3:
    c.mv  s3, ra
    c.jal f4_3
    c.mv  ra, s3
    c.jr  ra
f4_3:
    c.mv  s4, ra
    c.jal f5_3
    c.mv  ra, s4
    c.jr  ra
f5_3:
    c.mv  s5, ra
    c.jal f6_3
    c.mv  ra, s5
    c.jr  ra
f6_3:
    c.mv  s6, ra
    c.jal f7_3
    c.mv  ra, s6
    c.jr  ra
f7_3:
    c.mv  s7, ra
    c.jal f8_3
    c.mv  ra, s7
    c.jr  ra
f8_3:
    c.jr  ra

    .section .r4, "ax"
    .org 0
c4:
    c.jal f1_4              /* depth 0 call site at +0 (ret +2, bit1=1) */
    c.j   cend_4
cend_4:
    jal  x0, c5            /* after the 8-deep chain unwinds */
f1_4:
    c.mv  s1, ra
    c.addi s0, 1
    c.jal f2_4
    c.mv  ra, s1
    c.jr  ra
f2_4:
    c.mv  s2, ra
    c.jal f3_4
    c.mv  ra, s2
    c.jr  ra
f3_4:
    c.mv  s3, ra
    c.jal f4_4
    c.mv  ra, s3
    c.jr  ra
f4_4:
    c.mv  s4, ra
    c.jal f5_4
    c.mv  ra, s4
    c.jr  ra
f5_4:
    c.mv  s5, ra
    c.jal f6_4
    c.mv  ra, s5
    c.jr  ra
f6_4:
    c.mv  s6, ra
    c.jal f7_4
    c.mv  ra, s6
    c.jr  ra
f7_4:
    c.mv  s7, ra
    c.jal f8_4
    c.mv  ra, s7
    c.jr  ra
f8_4:
    c.jr  ra

    .section .r5, "ax"
    .org 0
c5:
    c.jal f1_5              /* depth 0 call site at +0 (ret +2, bit1=1) */
    c.j   cend_5
cend_5:
    jal  x0, c6            /* after the 8-deep chain unwinds */
f1_5:
    c.mv  s1, ra
    c.addi s0, 1
    c.jal f2_5
    c.mv  ra, s1
    c.jr  ra
f2_5:
    c.mv  s2, ra
    c.jal f3_5
    c.mv  ra, s2
    c.jr  ra
f3_5:
    c.mv  s3, ra
    c.jal f4_5
    c.mv  ra, s3
    c.jr  ra
f4_5:
    c.mv  s4, ra
    c.jal f5_5
    c.mv  ra, s4
    c.jr  ra
f5_5:
    c.mv  s5, ra
    c.jal f6_5
    c.mv  ra, s5
    c.jr  ra
f6_5:
    c.mv  s6, ra
    c.jal f7_5
    c.mv  ra, s6
    c.jr  ra
f7_5:
    c.mv  s7, ra
    c.jal f8_5
    c.mv  ra, s7
    c.jr  ra
f8_5:
    c.jr  ra

    .section .r6, "ax"
    .org 0
c6:
    c.jal f1_6              /* depth 0 call site at +0 (ret +2, bit1=1) */
    c.j   cend_6
cend_6:
    jal  x0, c7            /* after the 8-deep chain unwinds */
f1_6:
    c.mv  s1, ra
    c.addi s0, 1
    c.jal f2_6
    c.mv  ra, s1
    c.jr  ra
f2_6:
    c.mv  s2, ra
    c.jal f3_6
    c.mv  ra, s2
    c.jr  ra
f3_6:
    c.mv  s3, ra
    c.jal f4_6
    c.mv  ra, s3
    c.jr  ra
f4_6:
    c.mv  s4, ra
    c.jal f5_6
    c.mv  ra, s4
    c.jr  ra
f5_6:
    c.mv  s5, ra
    c.jal f6_6
    c.mv  ra, s5
    c.jr  ra
f6_6:
    c.mv  s6, ra
    c.jal f7_6
    c.mv  ra, s6
    c.jr  ra
f7_6:
    c.mv  s7, ra
    c.jal f8_6
    c.mv  ra, s7
    c.jr  ra
f8_6:
    c.jr  ra

    .section .r7, "ax"
    .org 0
c7:
    c.jal f1_7              /* depth 0 call site at +0 (ret +2, bit1=1) */
    c.j   cend_7
cend_7:
    jal  x0, check            /* after the 8-deep chain unwinds */
f1_7:
    c.mv  s1, ra
    c.addi s0, 1
    c.jal f2_7
    c.mv  ra, s1
    c.jr  ra
f2_7:
    c.mv  s2, ra
    c.jal f3_7
    c.mv  ra, s2
    c.jr  ra
f3_7:
    c.mv  s3, ra
    c.jal f4_7
    c.mv  ra, s3
    c.jr  ra
f4_7:
    c.mv  s4, ra
    c.jal f5_7
    c.mv  ra, s4
    c.jr  ra
f5_7:
    c.mv  s5, ra
    c.jal f6_7
    c.mv  ra, s5
    c.jr  ra
f6_7:
    c.mv  s6, ra
    c.jal f7_7
    c.mv  ra, s6
    c.jr  ra
f7_7:
    c.mv  s7, ra
    c.jal f8_7
    c.mv  ra, s7
    c.jr  ra
f8_7:
    c.jr  ra
