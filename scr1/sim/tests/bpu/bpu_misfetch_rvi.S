// bpu_misfetch_rvi.S - RVI-low steer misfetch (CG-02 cond_rvi x steer_misfetch,
// CG-06 steer_misfetch x p0).
//
// Overlapping fetch word at 0x2000 (same word as bpu_misfetch, roles reversed):
//   0x2000 low half  = RVI B-type T  (word 0xE00900E3)
//   0x2002 high half = RVC c.bnez s0,+2 = A (taken while s0=1)
// Phase 1 enters 0x2002 directly (entered_high=1): A is taken, trains the BTB entry
// for word 0x2000 with safe=1, is_cond=1, stored bht_index=(0x2002>>1) bit1=1
// (BHT index 1 -> taken), target = 0x2004.
// A not-taken branch at 0x3000 (BHT index 0) sets BHT[0] valid-not-taken.
// Phase 2 jumps to pre_w (0x1FFC, NOP) and lets the fetch of word 0x2000 be
// sequential (pc_new_req=0): BTB hit + fetch-side BHT index 1 (taken) -> safe steer
// to 0x2004.  The head is now T at 0x2000 (RVI branch, RVC=0, head_pc[1]=0): its
// head-side BHT index is 0 (valid not-taken) -> BTFN not-taken while the word was
// steered taken -> bp_steer_misfetch, redirect to sequential 0x2004 (word-aligned).
// Self-check: s1 == 2 at post_entry, s0 == 1, a0 == 0.
#include "riscv_macros.h"

    .equ OV,    0x2000
    .equ PRE,   0x1FFC
    .equ NTB,   0x3000

    .option norvc
    .text
    .globl main
main:
    li   s0, 1                   // A (c.bnez s0) must be taken
    li   s1, 0
    li   s2, 1                   // T (beq s2,x0,-512) is architecturally NOT taken
    la   t0, OV+2
    jalr x0, t0, 0               // enter A at 0x2002 (high half) -> trains BTB/BHT

    .section .pre, "ax"
    .org 0
pre_entry:
    nop                          // 0x1FFC

    .section .ov, "ax"
    .org 0
    .word 0xE00900E3             // 0x2000: T = RVI branch; 0x2002 = A = c.bnez s0,+2

    .section .post, "ax"
    .org 0
post_entry:                      // 0x2004: A target and T's misfetch sequential PC
    addi s1, s1, 1
    li   t0, 2
    beq  s1, t0, pass
    j    NTB
back_post:
    j    PRE
pass:
    li   t0, 1
    bne  s0, t0, fail
    li   a0, 0
    j    done
fail:
    li   a0, 1
done:
    j    SIM_EXIT

    .section .ntb, "ax"
    .org 0
ntb_site:                        // 0x3000: BHT index 0, not-taken branch -> BHT[0]=NT
    beq  s1, x0, ntb_bad
    j    back_post
ntb_bad:
    li   a0, 3
    j    SIM_EXIT
