// bpu_irq_ext.S - P2 / OI-03 / F-019: machine external interrupt during prediction,
// plus interrupt priority (external > software when both are pending).
//
// SCR1 baseline builds have SCR1_IPIC_EN: external irq_lines[0] reaches mip.MEIP through
// the IPIC (2-stage synchronizer + IPR + enable), so the external line is raised by a
// store of 1 to SIM_EXT_IRQ_ADDR (0xF0000100) while IPIC line 0 is enabled (IDX=0,
// ICSR.IE=1) and MIE=0; the predictor loop runs while the line propagates and MIE is
// then enabled with csrsi mstatus,8 right before a taken-branch loop, so the interrupt
// is taken deterministically at the csrsi boundary (mepc = loop head). The handler at
// mtvec checks mcause=0x8000000B, mepc, mip.MEIP=1 and mstatus (MIE=0, MPIE=1), counts
// the entry, clears the line and mret's.
//
// Phase 2 (priority): MIE=0, both MSIE and MEIE enabled, both soft (0xF0000200) and
// external (0xF0000100) lines written to 1; after a predictor loop, csrsi mstatus,8
// takes the interrupt. mcause must be external (0x8000000B), not software
// (0x80000003); mip must show both bits; mepc must be the instruction after csrsi
// (7f). The handler clears both lines before returning.
//
// Self-check: s1 == 2 entries, s0 == 2 calls, s8 == 16, s10 == 16, s6 == 24, a0 == 0.
#include "riscv_macros.h"

    .text
    .option norvc
    .globl main

main:
    la   t0, irq_handler
    csrw mtvec, t0

    // Enable IPIC line 0 (IDX=0, ICSR: IE=1, level mode) so irq_lines[0] drives MEIP.
    csrw 0xBF6, zero
    li   t0, 2
    csrw 0xBF7, t0

    li   s0, 0                    // helper call count (RAS)
    li   s1, 0                    // IRQ entry count (handler)
    li   s2, 0x8000000B           // expected mcause: machine external interrupt
    li   s3, 0                    // expected mepc (set before each csrsi)
    li   s4, 0x800                // expected mip bits (phase 1)
    li   s5, 0x808                // mip mask
    li   s6, 0                    // warm-up loop counter
    li   s7, 24                   // warm-up loop bound
    li   s8, 0                    // post-IRQ loop counter
    li   s9, 16                   // post-IRQ loop bound
    li   s10, 0                   // phase-2 pending-loop counter
    li   s11, 16                  // phase-1 pending-loop bound

    // Enable MEIE only (MSIE stays 0); MIE=0 during the predictor warm-up and while
    // the external line is raised and propagates through the IPIC.
    li   t0, 0x800
    csrs mie, t0

    // Predictor warm-up: taken-branch loop (BTB/BHT), call/return (RAS), indirect jump.
1:  addi s6, s6, 1
    .balign 4
    blt  s6, s7, 1b
    call helper_fn
    la   t1, 2f
    jalr x0, t1, 0
2:

    // Phase 1: raise external irq_lines[0] while MIE=0, then run a taken-branch loop
    // (prediction active) while the IPIC synchronizer/IPR settle.
    li   t0, 0xF0000100
    li   t1, 1
    sw   t1, 0(t0)
    li   s10, 0
3:  addi s10, s10, 1
    .balign 4
    blt  s10, s11, 3b

    // Enable global MIE: external IRQ is already pending, so it is taken immediately
    // at the csrsi boundary with mepc = 4f (loop head).
    la   s3, 4f
    .balign 4
    csrsi mstatus, 8
4:  addi s8, s8, 1
    .balign 4
    blt  s8, s9, 4b

    li   t0, 1
    bne  s1, t0, main_fail
    li   t0, 16
    bne  s8, t0, main_fail

    // ---- Phase 2: priority external > software when both lines are pending ----
    csrci mstatus, 8              // MIE=0 while arming both lines
    li   t0, 0x808
    csrs mie, t0                  // MEIE and MSIE enabled
    li   t0, 0xF0000200
    li   t1, 1
    sw   t1, 0(t0)                // software pending
    li   t0, 0xF0000100
    sw   t1, 0(t0)                // external pending (via IPIC)
    // Let the IPIC line propagate while prediction is active (MIE still 0).
    li   s10, 0
5:  addi s10, s10, 1
    .balign 4
    blt  s10, s11, 5b

    li   s2, 0x8000000B           // external must win over software
    li   s4, 0x808                // both mip bits set
    la   s3, 7f
    .balign 4
    csrsi mstatus, 8              // MIE=1 -> taken immediately, mepc=7f
7:  nop

    li   t0, 2
    bne  s1, t0, main_fail

    // Predictor activity after the IRQ, then another call/return (RAS).
    li   s8, 0
8:  addi s8, s8, 1
    .balign 4
    blt  s8, s9, 8b
    call helper_fn
    csrci mstatus, 8

    li   t0, 2
    bne  s0, t0, main_fail
    li   t0, 16
    bne  s8, t0, main_fail
    li   t0, 24
    bne  s6, t0, main_fail
    li   a0, 0
    j    SIM_EXIT

main_fail:
    li   a0, 1
    j    SIM_EXIT

    .balign 64
irq_handler:
    addi sp, sp, -16
    sw   t0, 0(sp)
    sw   t1, 4(sp)
    sw   t2, 8(sp)

    csrr t0, mcause
    bne  t0, s2, irq_bad
    csrr t0, mepc
    bne  t0, s3, irq_bad
    csrr t0, mip
    and  t0, t0, s5
    bne  t0, s4, irq_bad
    csrr t0, mstatus
    andi t0, t0, 0x88
    li   t1, 0x80                 // MIE=0, MPIE=1 on trap entry
    bne  t0, t1, irq_bad

    addi s1, s1, 1

    // Clear both software and external lines (and the timer line as a no-op).
    li   t0, 0xF0000200
    sw   zero, 0(t0)
    li   t0, 0xF0000100
    sw   zero, 0(t0)
    li   t0, 0x00490010
    li   t1, -1
    sw   t1, 0(t0)

    lw   t0, 0(sp)
    lw   t1, 4(sp)
    lw   t2, 8(sp)
    addi sp, sp, 16
    mret

irq_bad:
    li   a0, 7
    j    SIM_EXIT

helper_fn:
    addi s0, s0, 1
    ret
