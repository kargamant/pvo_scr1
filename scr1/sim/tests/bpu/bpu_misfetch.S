// bpu_misfetch.S - directed test for BPU-A-016 (steer misfetch, TP-023/F-012).
//
// Goal: make a BTB-steered head whose *head-side* BHT prediction is not-taken,
// so IFU asserts bp_steer_misfetch and redirects to the sequential PC.
//
// Why a simple alias/loop does not work: the fetch-side steer gate and the
// head-side predictor read the BHT at PC[10:1] of the *same* instruction word;
// a BTB hit compares the full word (idx PC[9:2], tag PC[31:10]).  The BHT MSB
// of an entry can only change through a mispredicting branch, and an EXU
// mispredict flushes the queue in the same cycle its BHT write lands.  The
// usable mismatch is therefore a *halfword mismatch inside one fetch word*:
//
//   0x2000: word 0xE00900E3 = RVI  beq s2,x0,-512  (T, safe class: RVI low half)
//   0x2002: high half 0xE009 = RVC  c.bnez s0,+2   (A, high half, BTFN not-taken)
//
// T is executed first: it trains BTB entry for word 0x2000 with
// safe=1, is_cond=1, target=0x1E00, stored bht_index=PC[10:1] of 0x2000
// (index bit1=0) and BHT[index 0] = taken.
//
// Then we need word 0x2000 to be fetched entering at its high half (0x2002)
// with pc_new_req_i2=0 (a redirect target fetched in the redirect cycle has
// btb_steer_req gated off).  We get this with a steered chain:
//   - J at 0x1E04 is an RVI JAL (safe, is_cond=0, target=0x2002).  On the
//     first execution it is a normal head redirect; it trains its own BTB
//     entry.  On the second execution J is fetched sequentially after the
//     NOP at 0x1E00, so its BTB entry fires btb_steer_req: next fetch word is
//     0x2000 with entered_high=1 (target[1]=1), new_pc_unaligned=1, and
//     pc_new_req=0.
//   - Fetch of word 0x2000 then hits T's BTB entry.  fetch-side BHT reads
//     stored index 0 (taken) -> btb_steer_req fires; word 0x2000 is written
//     WR_HI (high half only) and marked q_steered.
//   - J at the head commits its steer (JAL predicted taken, q_steered), so
//     ifu_head_pc becomes 0x2002 without flushing.  A is now the head:
//     q_steered_head=1, RVC high half -> bp_ends_on_word=1, branch;
//     head-side BHT index is (0x2002)[10:1]=1 (untrained, BTFN forward ->
//     not-taken), so bp_steer_misfetch=1 and IFU redirects to seq 0x2004.
//
// The first pass through A (after J's first, non-steered execution) reaches
// 0x2004 with s1=1 and loops back to 0x1E00 to run J a second time; the second
// pass reaches 0x2004 with s1=2 and returns a0=0.  L2 execution is identical
// in both passes (A's target and fall-through are both 0x2004), so the score-
// board sees a clean architectural stream; the cover is BPU-A-016.
//
// Self-check: a0 == 0 via ret.  Required cover: BPU-A-016 hits > 0.

#include "riscv_macros.h"

    .equ TGT,   0x1E00
    .equ TRICK, 0x2000

    .option norvc
    .text
    .globl main
main:
    li   s2, 0
    li   s0, 0
    li   s1, 0
    li   t0, TRICK
    jalr x0, t0, 0            // enter T at 0x2000 (trains BTB/BHT for word 0x2000)

    // 0x1E00: NOP word so that J at 0x1E04 can be fetched sequentially
    // (redirect-target first words have btb_steer_req suppressed).
    .section .tgt,"ax"
    .balign 4
tgt_word:
    nop                       // 0x1E00
    jal  x0, TRICK+2          // 0x1E04: J, RVI JAL (safe), target 0x2002

    // 0x2000: overlapping T (RVI beq -512 -> 0x1E00) / A (RVC c.bnez +2).
    .section .trick,"ax"
    .balign 4
    .word 0xE00900E3
cont:
    addi s1, s1, 1
    li   t1, 2
    beq  s1, t1, pass
    jal  x0, TGT
pass:
    li   a0, 0
    ret
