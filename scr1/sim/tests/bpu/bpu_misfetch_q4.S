// bpu_misfetch_q4.S - CG-06 x_reason_occ steer_misfetch x q4 (q_ocpd_h=8).
//
// Overlapping fetch word 0x2000 (same pair as bpu_misfetch_occ):
//   0x2000 low half  = T = RVI beq s2,x0,-512   (s2=1 -> not taken; BHT[0]=NT)
//   0x2002 high half = A = RVC c.bnez s0,+2     (s0=1 -> taken to 0x2004)
// Training: entering A at 0x2002 trains the BTB entry for word 0x2000 as
// safe=1, is_cond=1, target=0x2004, stored bht_index=0x2002[10:1]=1 (BHT[1]
// taken; the taken A retires on its first execution).  The not-taken branch
// at 0x3000 sets BHT[0]=NT before T is ever fetched.
//
// Loop (16 phases): four RVI DIVs at 0x1FF0/0x1FF4/0x1FF8/0x1FFC execute ahead
// of word 0x2000 and hold EXU busy (exu_rdy=0 -> idu2ifu_rdy=0).  While the
// queued DIVs run, the front-end fetches on: word 0x2000 is safe-steered to
// 0x2004 and words 0x2004/0x2008/0x200C fill the 4-word (8 halfword) queue.
// When the second DIV retires, T is at the IFU head and is consumed with
// q_ocpd_h=8 (q4): head-side BHT[0]=NT vs the taken steer raises
// bp_steer_misfetch to sequential 0x2004.  The 16 iterations also give the
// I-side wait special run (+IMEM_STALL=...) repeated full-queue redirect
// cycles at different bus phases (CG-08 x_stall_flush imem x yes).
// Self-check: s1 reaches 18, a0 == 0, SIM_EXIT.
#include "riscv_macros.h"

    .equ OV,   0x2000
    .equ PRE,  0x1FF0
    .equ NTB,  0x3000
    .equ NPH,  16

    .option norvc
    .text
    .globl main
main:
    li   s0, 1                   // A (c.bnez s0) taken
    li   s2, 1                   // T (beq s2,x0) not taken
    li   s1, 1                   // loop counter
    li   x6, 1
    li   x7, 1
    j    NTB                     // train BHT[0]=NT, then enter A at 0x2002

    .section .ntb, "ax"
    .org 0
ntb_site:                        // 0x3000: BHT index 0, not-taken branch -> BHT[0]=NT
    beq  s1, x0, ntb_bad
    la   t0, OV+2
    jr   t0                      // enter A at 0x2002 (trains BTB/BHT for word 0x2000)
ntb_bad:
    li   a0, 3
    j    SIM_EXIT

    .section .pre, "ax"
    .org 0
pre_entry:                       // 0x1FF0: four-slot pre block (DIVs hold EXU busy)
    .word 0x027342b3             // 0x1FF0: DIV #1
    .word 0x027342b3             // 0x1FF4: DIV #2
    .word 0x027342b3             // 0x1FF8: DIV #3
    .word 0x027342b3             // 0x1FFC: DIV #4

    .section .ov, "ax"
    .org 0
    .word 0xE00900E3             // 0x2000: T = RVI branch; 0x2002 = A = c.bnez s0,+2

    .section .post, "ax"
    .org 0
post_entry:                      // 0x2004: A target and T misfetch sequential PC
    addi s1, s1, 1               // 2 after training, 3..18 after 1..16 phases
    li   t0, NPH+2
    beq  s1, t0, pass
    j    pre_entry               // next DIV-stalled misfetch phase
pass:
    li   a0, 0
    j    SIM_EXIT
