// bpu_straddle_pair.S - CG-04 x_rvc_pc1_class rvi/rvc x p0 x rviun_straddle.
//
// The BTB stores one entry per fetch word (idx pc[9:2], tag pc[31:10]), trained by
// an RVI branch/jump at the ODD half (pc[1]=1): safe=0, rvclo=0 -> rviun_straddle.
// Fetching that same word can still decode a *different* control transfer at its
// low half (pc[1]=0), because the BTB key does not include pc[1]:
//
//   Phase A (rvc x p0 x rviun_straddle), word 0x2000:
//     0x2000 low half  = c.bnez s0,+8            (RVC control transfer, s0=0 -> NT)
//     0x2002 high half = low 16 of an RVI JAL    (target 0x2200)
//     T1 is the RVI JAL at 0x2002 (0x1FE0006F): executing it trains word 0x2000's
//     BTB entry as rviun_straddle (target 0x2200).  Sequential fetch of word 0x2000
//     later hits that entry: btb_straddle_arm=1, fetch_decode sees the RVC c.bnez at
//     offset 0 -> fetch sample rvc=1, pc1=0, class=rviun_straddle.  At the head the
//     RVC c.bnez is NT (no steer term: bp_ends_on_word=0, q_steered_rvclo=0), then
//     the RVI JAL at 0x2002 is head and commits the straddle steer to 0x2200.
//
//   Phase B (rvi x p0 x rviun_straddle), word 0x2100:
//     0x2100 low half  = RVI beq x30,x6,+8       (0x006F0463; x30==x6 -> taken)
//     0x2102 high half = low 16 of an RVI JAL    (0x0FE0006F, target 0x2200)
//     T1b at 0x2102 trains word 0x2100 as rviun_straddle.  Sequential fetch of
//     0x2100: fetch_decode sees the RVI beq at offset 0 -> rvi=0, pc1=0,
//     class=rviun_straddle (the bug-prone bin: earlier reasoning thought the
//     high-half branch could not coexist with an RVI low half).  BHT[0x80] was
//     pre-trained taken at 0x2900 (same PC[10:1]), so the head beq is predicted
//     taken and redirects to 0x2108, flushing the speculative straddle path.
//
// Self-check: s1 == 4 at .fin, a0 == 0, SIM_EXIT.  L2 full-trap / core UVM verify
// the architectural stream (only a0==0 + lock-step).
#include "riscv_macros.h"

    .option norvc
    .text
    .globl main
main:
    li   s0, 0
    li   s1, 0
    li   x6, 0
    li   x30, 0
    la   t0, bht_train
    jr   t0

// 0x2900: BHT trainer for PC[10:1]=0x80 (aliases 0x2100), taken branch -> BHT[0x80]=10.
    .section .btrain, "ax"
    .org 0
bht_train:                       // 0x2900
    beq  x6, x30, bht_next       // taken, PC[10:1]=0x80
bht_next:                        // 0x2904
    la   t0, 0x2002
    jr   t0                      // enter T1a at 0x2002 -> trains word 0x2000, JAL to 0x2200

// Phase A word 0x2000: c.bnez s0,+8 (0xE401) | low16 of JAL T1a (0x006F).
    .section .ov_rvc, "ax"
    .org 0
    .word 0x006FE401             // 0x2000: c.bnez s0,+8 ; 0x2002: 0x006F (T1a low)

// 0x2004: low half = high16 of T1a JAL 0x1FE0006F (target 0x2200); high half = c.nop.
    .section .mid_rvc, "ax"
    .org 0
    .word 0x00011FE0

// Pre-word for phase B: two RVC nops so sequential fetch reaches 0x2100 at pc_new_req=0.
    .section .pre_rvi, "ax"
    .org 0
    .word 0x00010001             // 0x20FC: c.nop ; c.nop

// Phase B word 0x2100: beq x30,x6,+8 (0x006F0463) | low16 of JAL T1b (0x006F).
    .section .ov_rvi, "ax"
    .org 0
    .word 0x006F0463             // 0x2100: beq x30,x6,+8 ; 0x2102: 0x006F (T1b low)

// 0x2104: low half = high16 of T1b JAL 0x0FE0006F (target 0x2200); high half = c.nop.
    .section .mid_rvi, "ax"
    .org 0
    .word 0x00010FE0

// 0x2108: T0b target (beq x30,x6,+8).  Finish and pass.
    .section .fin, "ax"
    .org 0
fin_entry:
    addi s1, s1, 1               // s1: 3 -> 4
    li   t0, 4
    beq  s1, t0, pass
    li   a0, 1
    j    SIM_EXIT

// 0x20FC pre-word for phase A: two RVC nops (sequential fetch into 0x2000).
    .section .pre_rvc, "ax"
    .org 0
    .word 0x00010001

// 0x2200: T1a/T1b target; phase dispatcher.
    .section .hdl, "ax"
    .org 0
hdl_entry:
    addi s1, s1, 1
    li   t0, 1
    beq  s1, t0, go_pre_rvc      // phase A: sequential fetch 0x2000
    li   t0, 2
    beq  s1, t0, go_train_rvi    // train T1b at 0x2102
    li   t0, 3
    beq  s1, t0, go_pre_rvi      // phase B: sequential fetch 0x2100
    li   t0, 5
    beq  s1, t0, pass            // safety
    li   a0, 2
    j    SIM_EXIT
go_pre_rvc:
    la   t0, 0x1FFC              // .pre_rvc
    jr   t0
go_train_rvi:
    la   t0, 0x2102              // T1b (RVI JAL at the odd half)
    jr   t0
go_pre_rvi:
    la   t0, 0x20FC              // .pre_rvi
    jr   t0
pass:
    li   t0, 4
    bne  s1, t0, fail
    li   a0, 0
    j    SIM_EXIT
fail:
    li   a0, 3
    j    SIM_EXIT
