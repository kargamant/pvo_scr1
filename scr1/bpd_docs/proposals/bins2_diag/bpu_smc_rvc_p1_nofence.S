// DIAGNOSTIC ONLY (out-of-contract SMC without fence.i) - evidence for BINS2_REPORT.md;
// NOT part of the baseline test set (do not integrate without owner contract decision).
// bpu_smc_rvc_p1.S - CG-04 x_rvc_pc1_class: rvc x p1 x rviun_straddle.
//
// Reaches the bin by SELF-MODIFYING CODE WITHOUT fence.i (out-of-contract), keeping the architectural
// flow exact so the test is a valid PASS (no stale-target divergence):
//   1) Word W=0x2000 initially holds at 0x2002 an RVI JAL to T_old=0x2440
//      (the JAL straddles W+2..W+5).  Executing it once trains the per-word
//      BTB entry of W as safe=0, rvclo=0, is_cond=0, target=T_old (class
//      rviun_straddle; stored bht_index=(0x2002)[10:1]).
//   2) At T_old the code stores a new word at W: low half c.nop, high half
//      c.jr a2 (RVC indirect jump to T_old; a2 is held at T_old); NO FENCE.I is issued.
//   3) A two-execution helper J at 0x1F40 (RVI JAL to 0x2002, reached through
//      the NOP at 0x1F3C) first trains its own BTB entry, then on the second
//      pass is fetched sequentially and steers the fetch to 0x2002: word W is
//      fetched with entered_high=1 and pc_new_req=0.  The stale BTB entry for
//      W is still rviun_straddle (the new c.jr only trains I-BTB, not BTB), so
//      btb_straddle_arm fires while fetch_decode sees the RVC high half at
//      offset 2 -> rvc=1, pc1=1, class=rviun_straddle.
//   Architectural flow: the new c.jr a2 jumps to T_old, exactly the address
//   the stale straddle steer targets, so fetch and execute agree; on the 2nd
//   c.jr the trained I-BTB also predicts T_old.  T_old dispatches by s1:
//   1 = store (no fence), 2 = loop to helper, 3 = pass (a0=0, SIM_EXIT).
#include "riscv_macros.h"

    .option norvc
    .text
    .globl main
main:
    li   a2, 0x2440               // T_old: target of old JAL and of new c.jr a2
    li   s1, 0
    li   t0, 0x2002
    jr   t0                       // execute old RVI JAL at W+2 (training)

    // 0x1F3C: NOP; 0x1F40: helper RVI JAL -> 0x2002 (trained on 1st pass)
    .section .pre,"ax"
    .option norvc
    nop
    jal  x0, hi_entry

    // 0x2000: old word = c.nop | low16(JAL x0, T_old); 0x2004 = high16(JAL) | c.nop
    .section .oldhi,"ax"
    .option rvc
    c.nop
hi_entry:
    jal  x0, old_entry

    // 0x2400: template word copied to W: c.nop | c.jr a2
    .section .newcode,"ax"
    .option rvc
new_word:
    c.nop
    c.jr a2
    c.nop

    // 0x2440: T_old dispatcher / SMC site
    .section .old,"ax"
    .option norvc
old_entry:
    addi s1, s1, 1
    li   t1, 1
    beq  s1, t1, do_store
    li   t1, 2
    beq  s1, t1, go_pre
    li   t1, 3
    beq  s1, t1, pass
    li   a0, 2
    j    SIM_EXIT
do_store:
    la   t2, new_word
    lw   t3, 0(t2)
    li   t2, 0x2000
    sw   t3, 0(t2)                // overwrite W with c.nop | c.jr a2
go_pre:
    li   t1, 0x1F3C
    jr   t1
pass:
    li   a0, 0
    j    SIM_EXIT
