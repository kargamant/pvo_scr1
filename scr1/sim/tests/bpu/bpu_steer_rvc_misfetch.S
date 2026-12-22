// bpu_steer_rvc_misfetch.S - legal D-01 directed test for CG-02
// x_head_class_action cond_rvc|steer_misfetch and CG-06 x_reason_pcoff
// steer_misfetch|p2 (same event: head_pc = 0x2002, RVC-high cond branch).
//
// Mechanism (all under the fixed D-01 contract: safe steer only when the
// fetched word is entered at its LOW half, entered_high=0):
//   0x1FFC word = c.nop (0x1FFC) | low16 of a 32-bit LUI at 0x1FFE (0x0037)
//   0x2000 word = 0xE00900E3
//        low half  T = RVI beq s2,x0,-512   (safe class: RVI at pc[1]=0)
//        high half A = RVC c.bnez s0,+2      (cond_rvc head, pc[1]=1 -> p2)
//   0x1FFE instruction = {word2000.lo=0x00E3, word1FFC.hi=0x0037} = 0x00E30037
//        = LUI x0, 0x00E30 (harmless, consumes 4 bytes across the word
//        boundary), so after 0x1FFE the next head is 0x2002 even though the
//        fetch of word 0x2000 was entered at its LOW half (sequential after
//        0x1FFC).  This replaces the D-01-buggy high-half entry used by the
//        old bpu_misfetch test.
//   Training pass: jump to 0x2000 with s2=0 -> T taken to 0x1E00; trains the
//        BTB entry for word 0x2000 as safe=1, is_cond=1, stored bht_index =
//        (0x2000)[10:1] = 0, target=0x1E00, and BHT[0]=taken.
//   0x1E00 trampoline JAL x0,0x1FFC -> sequential fetch of 0x1FFC then 0x2000
//        (pc_new_req_i2=0, entered_high=0): BTB hit, fetch-side BHT read is
//        stored index 0 (taken) -> safe steer fires and marks word 0x2000
//        steered.  Head 0x1FFC (c.nop) then 0x1FFE (LUI, +4) then 0x2002.
//   A at 0x2002: q_steered_head=1, ends_on_word=1 (RVC high), head-side BHT
//        index = (0x2002)[10:1] = 1 (untrained, BTFN forward = not-taken),
//        s0=0 (A architecturally not-taken, target +2 = fall-through 0x2004):
//        bp_steer_misfetch=1 redirects to sequence 0x2004 = correct path.
//        Event: CG-02 cond_rvc x steer_misfetch, CG-06 steer_misfetch x p2.
// Self-check: a0 == 0 via ret.
#include "riscv_macros.h"

    .option norvc
    .text
    .globl main
main:
    li   s0, 0                   // A (c.bnez s0,+2) is not-taken
    li   s2, 0                   // T (beq s2,x0,-512) is taken during training
    li   t0, 0x2000
    jalr x0, t0, 0               // enter T at 0x2000 (low half) to train BTB/BHT
    li   a0, 1                   // must never be reached
    j    SIM_EXIT

    .section .tramp, "ax"
    .org 0
tramp:                           // 0x1E00 = T target: JAL x0, 0x1FFC (0x1FC)
    .word 0x1FC0006F

    .section .pre, "ax"
    .org 0
    .word 0x00370001             // 0x1FFC: c.nop ; 0x1FFE: low16 of LUI

    .section .ov, "ax"
    .org 0
    .word 0xE00900E3             // 0x2000: T = beq s2,x0,-512 ; 0x2002: A = c.bnez s0,+2

    .section .post, "ax"
    .org 0
post_entry:                      // 0x2004: correct sequential/fall-through path
    li   a0, 0
    ret
