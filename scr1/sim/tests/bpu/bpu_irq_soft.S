// bpu_irq_soft.S - P2 / OI-03 / F-019: machine software interrupt during prediction.
//
// The test enables MSIE (MIE stays 0), warms the branch predictor with a taken-branch
// loop (BTB/BHT), a call/return (RAS) and an indirect jump, then raises the software
// interrupt with a store of 1 to SIM_SOFT_IRQ_ADDR (0xF0000200) while MIE=0 and runs a
// taken-branch loop with the interrupt pending (prediction active). The trigger is
// then csrsi mstatus,8 immediately before another taken-branch loop: the interrupt is
// taken deterministically at the csrsi retire boundary with mepc = loop head (5f), while
// the branch at 5b is being fetched/predicted.
//
// Note on timing: raising SIM_SOFT_IRQ with MIE already 1 has a microarchitectural
// boundary (the DUT may take the IRQ before or after the instruction following the
// store, depending on whether that instruction is already in EXU when the registered
// line becomes visible; the wait-state sweep shows both). Arming with MIE=0 and
// enabling MIE via csrsi gives a deterministic architectural boundary that holds across
// all imem/dmem wait-state patterns. The handler at mtvec (direct mode, 64-byte aligned)
// checks mcause=0x80000003, mepc, mip.MSIP=1 and mstatus (MIE=0, MPIE=1), counts the
// entry, clears the line through SIM_SOFT_IRQ_ADDR and returns with mret. The SIM store
// must not alias into RAM (0xF0000200 & 1MiB-1 == 0x200).
//
// Self-check: s1 == 1 handler entry, s0 == 2 calls, s8 == 16, s10 == 16, s6 == 24,
// a0 == 0.
#include "riscv_macros.h"

    .text
    .option norvc
    .globl main

main:
    la   t0, irq_handler
    csrw mtvec, t0

    li   s0, 0                    // helper call count (RAS)
    li   s1, 0                    // IRQ entry count (handler)
    li   s2, 0x80000003           // expected mcause: machine software interrupt
    li   s3, 0                    // expected mepc (set before csrsi)
    li   s4, 0x8                  // expected mip bits (MSIP)
    li   s5, 0x8                  // mip mask checked by handler
    li   s6, 0                    // warm-up loop counter
    li   s7, 24                   // warm-up loop bound
    li   s8, 0                    // post-mret loop counter
    li   s9, 16                   // post-mret loop bound
    li   s10, 0                   // pending/post loop counter
    li   s11, 16                  // pending/post loop bound

    // Enable machine software interrupt locally; global MIE stays 0 for the warm-up.
    li   t0, 8
    csrs mie, t0

    // Predictor warm-up: taken-branch loop (BTB/BHT), call/return (RAS), indirect jump.
1:  addi s6, s6, 1
    .balign 4
    blt  s6, s7, 1b
    call helper_fn
    la   t1, 2f
    jalr x0, t1, 0
2:

    // Raise the software interrupt with MIE=0, then run a taken-branch loop while the
    // interrupt is pending (MIE still 0) so prediction is active around the arming.
    li   t0, 0xF0000200
    li   t1, 1
    sw   t1, 0(t0)
    li   s10, 0
3:  addi s10, s10, 1
    .balign 4
    blt  s10, s11, 3b

    // Trigger: enable global MIE. The pending software interrupt is taken at the csrsi
    // retire boundary with mepc = 5f (loop head).
    la   s3, 5f
    .balign 4
    csrsi mstatus, 8
5:  addi s8, s8, 1
    .balign 4
    blt  s8, s9, 5b

    // Predictor activity after the return: RAS call and another taken-branch loop.
    call helper_fn
    li   s10, 0
4:  addi s10, s10, 1
    .balign 4
    blt  s10, s11, 4b

    csrci mstatus, 8
    li   t0, 1
    bne  s1, t0, main_fail
    li   t0, 2
    bne  s0, t0, main_fail
    li   t0, 16
    bne  s8, t0, main_fail
    li   t0, 16
    bne  s10, t0, main_fail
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

    // Clear software, external (no-op) and timer (no-op here) pending lines.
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
