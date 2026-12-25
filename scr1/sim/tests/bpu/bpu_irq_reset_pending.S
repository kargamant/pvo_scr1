// bpu_irq_reset_pending.S - C31/OI-03 follow-up: reset while interrupts are pending.
//
// After every reset (mid-run via +MID_RESET_AT_CYCLE=<n> or late via
// +LATE_RESET_AT_END), MIE/mie/IPIC/timer state must be back at reset values: mip must
// read 0 once crt.S has cleared the timer (mtimecmp=-1). The test then arms all three
// sources with MIE=0 (IPIC line 0 enabled + SIM_EXT_IRQ_ADDR=1, SIM_SOFT_IRQ_ADDR=1,
// MTIMECMP=0), verifies mip == 0x888 (MEIP|MTIP|MSIP pending), trains the predictor in
// a long taken-branch loop while the interrupts stay pending, and exits (MIE=0) leaving
// them pending. The TB therefore asserts mid-run reset while they are pending (or late
// reset after the first SIM_EXIT with them pending); the restarted program's mip==0
// check proves reset cleared the pending state and no interrupt was taken illegally.
//
// Self-check (each boot): mip==0 at entry, mip&0x888==0x888 after arming, loop count
// 512, a0 == 0.
#include "riscv_macros.h"

    .text
    .option norvc
    .globl main

main:
    // After reset (and after crt.S cleared the timer) nothing may be pending.
    csrr t0, mip
    li   t1, 0x888
    and  t0, t0, t1
    bnez t0, main_fail

    // Keep MIE=0; enable local interrupt bits so "pending and enabled" is real.
    li   t0, 0x888
    csrs mie, t0

    // IPIC line 0 enabled (level).
    csrw 0xBF6, zero
    li   t0, 2
    csrw 0xBF7, t0

    // Arm software, external and timer interrupts while MIE=0.
    li   t0, 0xF0000200
    li   t1, 1
    sw   t1, 0(t0)                 // MSIP pending
    li   t0, 0xF0000100
    sw   t1, 0(t0)                 // irq_lines[0] -> IPIC line 0 pending
    li   t0, 0x00490014
    sw   zero, 0(t0)               // MTIMECMPHI = 0
    li   t0, 0x00490010
    sw   zero, 0(t0)               // MTIMECMPLO = 0 -> MTIP pending

    // Let the IPIC synchronizer settle, then verify all three pending bits.
    li   t2, 16
1:  addi t2, t2, -1
    bnez t2, 1b
    csrr t0, mip
    li   t1, 0x888
    and  t0, t0, t1
    li   t1, 0x888
    bne  t0, t1, main_fail

    // Long predicted taken-branch loop while pending with MIE=0: the mid-run reset
    // opportunity (and predictor activity around the pending lines).
    li   s10, 0
    li   s11, 512
1:  addi s10, s10, 1
    .balign 4
    blt  s10, s11, 1b

    li   t0, 512
    bne  s10, t0, main_fail
    li   a0, 0
    j    SIM_EXIT

main_fail:
    li   a0, 1
    j    SIM_EXIT
