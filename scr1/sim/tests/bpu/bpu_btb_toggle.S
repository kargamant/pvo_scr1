// bpu_btb_toggle.S - BTB packed-array and address toggle coverage.
//
// Fills every one of the 256 directly-mapped BTB entries (index = pc[9:2]) with
// three different classes of taken direct transfer, so that for each entry the
// packed arrays (valid/safe/is_cond/rvclo) and the address/tag slices toggle in
// both directions:
//   P1 at 0x7FC00: 256 taken RVC conditional branches in the low halfword
//                  (c.beqz s0, +2): is_cond=1, safe=0, rvclo=1, valid=1.
//                  PCs cover bits 10..18 = 1, bit19 = 0.
//   FENCE.I (stub1): clears valid_q for all entries (1->0).
//   P2 at 0x80010: 256 taken direct 32-bit JALs (jal x0, +4): is_cond=0,
//                  safe=1, rvclo=0, valid=1. PCs cover bit19=1, bits10..18=0.
//   P3 at 0x80410: same RVC branch pattern as P1: is_cond=1, safe=0, rvclo=1.
//   FENCE.I (stub2): clears valid_q again.
// Stub2 returns to the main self-check: s2 == 510 (255 high-half increments per
// RVC pass), s3 == 2 (both stubs), a0 == 0.
#include "riscv_macros.h"

    .text
    .globl main

main:
    li   s0, 0                  // c.beqz predicate: always taken
    li   s2, 0                  // high-half increment counter
    li   s3, 0                  // post-FENCE.I stub counter
    j    p1_start

check:
    li   t0, 510
    bne  s2, t0, fail
    li   t0, 2
    bne  s3, t0, fail
    li   a0, 0
    j    done
fail:
    li   a0, 1
done:
    j    SIM_EXIT

    /* 256 BTB-index words at 0x7FC00: 256 RVC conditional branches (low half)
       with the taken target at the high half of the same word. The final word
       branches to stub1 at 0x80000. */
    .section .p1, "ax"
    .org 0
    .option push
    .option rvc
p1_start:
    .rept 255
    c.beqz s0, 1f
1:  c.addi s2, 1
    .endr
    .2byte 0xC011                /* c.beqz s0, +4 -> stub1 at 0x80000 */
    c.addi s2, 1
    .option pop

    /* stub1 at 0x80000: flush BTB, then enter P2 at 0x80010. */
    .section .stub, "ax"
    .org 0
    .option push
    .option norvc
stub1:
    fence.i
    addi s3, s3, 1
    j    p2_start

    /* P2 at 0x80010 (256 words, indices 4..255,0..3): 256 taken 32-bit JALs. */
    .section .p2, "ax"
    .org 0
p2_start:
    .rept 256
    jal  x0, .+4
    .endr
    .option pop

    /* P3 at 0x80410: same as P1, last word branches to stub2 at 0x80810. */
    .section .p3, "ax"
    .org 0
    .option push
    .option rvc
p3_start:
    .rept 255
    c.beqz s0, 2f
2:  c.addi s2, 1
    .endr
    .2byte 0xC011                /* c.beqz s0, +4 -> stub2 at 0x80810 */
    c.addi s2, 1
    .option pop

    /* stub2 at 0x80810: flush BTB again and return to check. */
    .section .stub2, "ax"
    .org 0
    .option push
    .option norvc
stub2:
    fence.i
    addi s3, s3, 1
    j    check
    .option pop
