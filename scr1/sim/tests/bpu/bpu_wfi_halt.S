// bpu_wfi_halt.S - WFI halt and interrupt wake-up in M-mode with MIE=0.
//
// bpu_irq_wfi covers WFI when an interrupt is already pending and locally
// enabled (WFI completes without halting).  This test covers the complementary
// path in scr1_pipe_exu.sv: WFI enters the halted state when no locally enabled
// interrupt is pending, then wakes on a timer interrupt that arrives while
// halted.  MIE stays 0, so the interrupt is not taken: execution resumes at the
// instruction after WFI (mepc is not used) and the handler is never entered.
//
// The test resets mtime to 0 and programs mtimecmp=8 with the timer running
// (divider 99 from crt.S) while MIE=0, sets mie.MTIE=1, executes WFI (halts),
// the timer counter reaches 8, MTIP becomes pending and wakes the hart.  The
// next instruction marks s8=1.  The test then disarms the timer (mtimecmp=-1)
// and clears mie.MTIE; mip.MTIP must read 0 afterwards.  No mtime/mip value is
// read while the IRQ is pending, so the timing-free ISS stays in lock-step.
//
// Self-check: s8 == 1 (post-WFI instruction executed), s9 == 1 (post-WFI path),
// mip after disarm == 0, a0 == 0.
#include "riscv_macros.h"

    .text
    .option norvc
    .globl main

main:
    li   s8, 0
    li   s9, 0

    // Timer is already enabled by crt.S (EN=1, DIV=99, mtimecmp=-1).
    // Reset mtime to 0, then program mtimecmp=8 (hi first? low write while hi=0).
    li   t0, 0x0049000C
    sw   zero, 0(t0)                 // MTIMEHI = 0
    li   t0, 0x00490008
    sw   zero, 0(t0)                 // MTIMELO = 0

    li   t0, 0x00490010
    li   t1, 8
    sw   t1, 0(t0)                   // MTIMECMPLO = 8
    li   t0, 0x00490014
    sw   zero, 0(t0)                 // MTIMECMPHI = 0 -> compare not yet true

    // Locally enable the timer interrupt (mie.MTIE), keep global MIE=0.
    li   t0, 0x80
    csrs mie, t0

    // Must halt here until mtime reaches mtimecmp; then wake without trapping.
    wfi
    addi s8, s8, 1                   // executed after wake-up
    addi s9, s9, 1

    // Disarm timer: writing mtimecmp re-evaluates and clears timer_irq.
    li   t0, 0x00490010
    li   t1, -1
    sw   t1, 0(t0)
    li   t0, 0x00490014
    sw   t1, 0(t0)
    li   t0, 0x80
    csrc mie, t0

    // mip.MTIP must now be clear in both DUT and ISS.
    csrr t0, mip
    andi t0, t0, 0x80
    bne  t0, zero, main_fail

    li   t0, 1
    bne  s8, t0, main_fail
    bne  s9, t0, main_fail

    li   a0, 0
    j    SIM_EXIT

main_fail:
    li   a0, 1
    j    SIM_EXIT
