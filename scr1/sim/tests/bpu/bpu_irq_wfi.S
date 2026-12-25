// bpu_irq_wfi.S - C31/OI-03 follow-up: WFI with a pending locally-enabled interrupt.
//
// SCR1 implements WFI (scr1_pipe_exu.sv): it enters the WFI halted state only when no
// locally enabled interrupt is pending (csr2exu_ip_ie_i == 0); when an interrupt is
// already pending and enabled in mie, WFI completes without halting. NMI is not
// implemented by SCR1 (no NMI input; only the standard external/software/timer IRQs).
//
// The test enables MSIE, raises the software interrupt line with MIE=0, runs a
// predicted loop while it is pending, executes WFI (must retire immediately; the
// following addi must execute), and then enables MIE with csrsi: the pending software
// interrupt is taken at the csrsi boundary with mepc = next instruction. The handler
// checks mcause=0x80000003, mepc, mip.MSIP=1 and mstatus (MIE=0, MPIE=1), clears the
// line and mret's.
//
// Self-check: s1 == 1 entry, s0 == 2 calls, s8 == 1 (post-WFI instruction),
// s10 == 16 (post-mret loop), s6 == 24 (warm-up), a0 == 0.
#include "riscv_macros.h"

    .text
    .option norvc
    .globl main

main:
    la   t0, irq_handler
    csrw mtvec, t0

    li   s0, 0                     // helper call count
    li   s1, 0                     // IRQ entry count
    li   s2, 0x80000003            // expected mcause: machine software interrupt
    li   s3, 0                     // expected mepc (set before csrsi)
    li   s4, 0x8                   // expected mip bits (MSIP)
    li   s5, 0x8                   // mip mask
    li   s6, 0                     // warm-up loop counter
    li   s7, 24
    li   s8, 0                     // post-WFI marker
    li   s9, 16                    // post-mret loop bound
    li   s10, 0                    // pending/post loop counter
    li   s11, 16

    // Locally enable MSIE; global MIE stays 0.
    li   t0, 8
    csrs mie, t0

    // Predictor warm-up: taken-branch loop + call/return (RAS).
1:  addi s6, s6, 1
    .balign 4
    blt  s6, s7, 1b
    call helper_fn

    // Raise software interrupt while MIE=0, run a predicted loop with it pending.
    li   t0, 0xF0000200
    li   t1, 1
    sw   t1, 0(t0)
    li   s10, 0
1:  addi s10, s10, 1
    .balign 4
    blt  s10, s11, 1b

    // Pending and locally enabled: check mip then WFI (must not halt).
    csrr t0, mip
    andi t0, t0, 8
    li   t1, 8
    bne  t0, t1, main_fail
    wfi
    addi s8, s8, 1                 // must execute: WFI completed with IRQ pending

    // Enable global MIE: pending IRQ is taken at this csrsi boundary, mepc = 2f.
    li   s10, 0
    la   s3, 2f
    .balign 4
    csrsi mstatus, 8
2:  addi s10, s10, 1
    .balign 4
    blt  s10, s11, 2b

    call helper_fn
    csrci mstatus, 8
    li   t0, 1
    bne  s1, t0, main_fail
    li   t0, 2
    bne  s0, t0, main_fail
    li   t0, 1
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
    li   t1, 0x80                  // MIE=0, MPIE=1 on trap entry
    bne  t0, t1, irq_bad

    addi s1, s1, 1

    // Clear software interrupt line (and the other sources as a no-op).
    li   t0, 0xF0000200
    sw   zero, 0(t0)
    li   t0, 0xF0000100
    sw   zero, 0(t0)
    li   t0, 0x00490010
    li   t1, -1
    sw   t1, 0(t0)
    li   t0, 0x00490014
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
