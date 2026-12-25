// bpu_smc_ibtb_other.S - CG-13 x_class_hit other x hit + x_hit_prio hit x btb_wins.
//
// IBTB has no flush port: FENCE.I invalidates the BTB (D-02 fix A) but leaves the
// I-BTB entry intact.  ibtb_hit_head is the raw valid & (tag == pc) query; the
// prediction itself is gated by ibtb_is_ind, so a stale I-BTB hit on a direct
// transfer is architecturally harmless and must not change the target.
//
// Scenario (legal SMC + FENCE.I):
//   1. W=0x2000 initially holds an indirect `jalr ra, t1, 0` (call).  Executing it
//      trains the I-BTB at PC 0x2000 -> old_entry (0x2240), then old_entry patches
//      W into a direct `jal x0, new_entry` (0x2340) and executes FENCE.I.
//   2. old_entry jumps to the NOP at 0x1FFC so W is reached sequentially and the
//      patched direct JAL is executed at its own PC.
//   3. At the head of W: CG-13 class = other (direct jump), raw IBTB hit = 1,
//      bp_any_taken = 1 (jumps are always predicted taken) -> priority = btb_wins.
//      The IBTB prediction is NOT used (ibtb_predict_vd = ibtb_is_ind & hit = 0),
//      so execution must follow the direct JAL to new_entry, not the stale I-BTB
//      target old_entry.
// Self-check: new_entry requires s1 == 1 (set by the training pass); a stale-target
// second visit to old_entry fails. a0 == 0 only on the architectural path; strict
// L2 full-trap + memory compare against the ISS is the primary oracle.
#include "riscv_macros.h"

    .option norvc
    .text
    .globl main
main:
    li   s1, 0                  // training pass not yet done
    li   s0, 0
    la   t1, old_entry          // indirect target for the training pass
    li   t0, 0x2000
    jr   t0                     // execute W as indirect call -> trains I-BTB[0x2000]
fail:
    li   a0, 4
    j    SIM_EXIT

    .section .pre,"ax"
    nop                         // 0x1FFC: sequential prefix before W

    .section .indirect,"ax"
ind_word:                       // 0x2000: initial indirect call at W
    jalr ra, t1, 0

    .section .old,"ax"
old_entry:                      // 0x2240: training target; second visit = stale target
    beq  s1, x0, 1f
    j    old_bad
1:
    li   s1, 1
    la   t2, new_word
    lw   t3, 0(t2)
    li   t4, 0x2000
    sw   t3, 0(t4)              // self-modify W: direct JAL -> new_entry
    fence.i                     // flushes BTB, NOT I-BTB
    li   t0, 0x1FFC
    jr   t0                     // fetch NOP then W at 0x2000 sequentially
old_bad:
    li   a0, 3
    j    SIM_EXIT

    .section .new,"ax"
new_entry:                      // 0x2340: architectural target of the direct JAL
    li   t0, 1
    bne  s1, t0, new_bad
    li   a0, 0
    j    SIM_EXIT
new_bad:
    li   a0, 2
    j    SIM_EXIT

    .section .newcode,"ax"
new_word:                       // copied to W: jal x0, new_entry (offset 0x340)
    jal  x0, . + 0x340
