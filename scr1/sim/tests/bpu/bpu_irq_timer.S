// bpu_irq_timer.S - P2 / OI-03 / F-019: machine timer interrupt during prediction.
//
// crt.S initialises the timer and sets mtimecmp=-1 (timer_irq=0). The test arms the
// timer by writing MTIMECMPHI=0 and MTIMECMPLO=0 (0x00490014 / 0x00490010): with the
// timer running (mtime >= 0) that sets timer_irq pending. MTIE is enabled while MIE=0,
// so pending is visible but not taken. The predictor is warmed with a taken-branch loop
// and a call/return (MIE=0). Then csrsi mstatus,8 enables MIE: the interrupt must be
// taken at the very next boundary with mepc = instruction immediately after csrsi,
// which is the head of a taken-branch loop. The handler at mtvec checks
// mcause=0x80000007, mepc, mip.MTIP=1 and mstatus (MIE=0, MPIE=1), clears the timer
// pending by writing 0xFFFFFFFF to MTIMECMPLO (hi=0, so mtimecmp != 0) and mret's.
// After the return the loop completes, another call/return and loop run, then the test
// checks counters and exits via SIM_EXIT with a0=0.
//
// Self-check: s1 == 1 entry, s0 == 2 calls, s8 == 16, s10 == 16, s6 == 24, a0 == 0.
#include "riscv_macros.h"

    .text
    .option norvc
    .globl main

main:
    la   t0, irq_handler
    csrw mtvec, t0

    li   s0, 0                    // helper call count (RAS)
    li   s1, 0                    // IRQ entry count (handler)
    li   s2, 0x80000007           // expected mcause: machine timer interrupt
    li   s3, 0                    // expected mepc (set before csrsi)
    li   s4, 0x80                 // expected mip bits (MTIP)
    li   s5, 0x80                 // mip mask
    li   s6, 0                    // warm-up loop counter
    li   s7, 24                   // warm-up loop bound
    li   s8, 0                    // post-mret loop counter
    li   s9, 16                   // post-mret loop bound
    li   s10, 0                   // second post-IRQ loop counter
    li   s11, 0                   // scratch

    // Predictor warm-up with MIE=0 and timer pending cleared by crt.S.
1:  addi s6, s6, 1
    .balign 4
    blt  s6, s7, 1b
    call helper_fn

    // Enable MTIE (bit 7) while global MIE is still 0.
    li   t0, 0x80
    csrs mie, t0

    // Arm the timer: mtimecmp = 0 -> timer_irq pending. Write hi first, then lo.
    li   t0, 0x00490014
    sw   zero, 0(t0)
    li   t0, 0x00490010
    sw   zero, 0(t0)

    // Enable global MIE; timer IRQ is already pending, so it must be taken at the
    // retire boundary of this csrsi with mepc = 2f.
    la   s3, 2f
    .balign 4
    csrsi mstatus, 8
2:  addi s8, s8, 1
    .balign 4
    blt  s8, s9, 2b

    // Predictor activity after the return: RAS call and a taken-branch loop.
    call helper_fn
    li   s11, 16
3:  addi s10, s10, 1
    .balign 4
    blt  s10, s11, 3b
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

    // Clear software/external (no-op here) and timer pending (mtimecmp=0xFFFFFFFF,
    // hi=0 -> non-zero; mtime is far below that during the test).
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
