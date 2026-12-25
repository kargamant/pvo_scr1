// bpu_irq_timer_mtime.S - C31/OI-03 follow-up: real mtime/mtimecmp model.
//
// scr1_timer.sv implements the 64-bit mtime counter (MTIME_LO/HI at 0x0049_0008/0C,
// read through the time/timeh CSRs 0xC01/0xC81), the 64-bit mtimecmp (0x0049_0010/14)
// and a registered timer_irq = (mtime >= mtimecmp) comparator. timer_irq is set while 0
// as soon as the compare is true, and when it is already 1 it is only re-evaluated on a
// write to mtimecmp (a write to mtime alone does not clear it).
//
// This test stops the timer (MTIME_CTRL.EN=0) to make mtime deterministic in the
// timing-free ISS, then checks:
//   * control/divider/mtime/mtimecmp readback through the MMIO registers and time/timeh;
//   * mtime write/read (low and high halves, 64-bit boundary 0x00000001_00000000);
//   * compare semantics: mtimecmp < mtime -> MTIP=1; mtimecmp == mtime -> MTIP=1;
//     mtimecmp > mtime -> MTIP=0 (cleared by the mtimecmp write);
//   * the RTL sticky behaviour: mtime=0 written after pending does not clear MTIP;
//     writing mtimecmp=-1 does;
//   * an actual timer interrupt taken at the deterministic csrsi boundary with
//     mtime=0x2_00000000 > mtimecmp=0x1_FFFFFFFF, handler checks mcause=0x80000007,
//     mepc, mip.MTIP=1 and mstatus (MIE=0, MPIE=1), clears MTIP by mtimecmp=-1, mret's.
//
// Self-check: s1 == 1 entry, s0 == 1 call, a0 == 0.
#include "riscv_macros.h"

    .text
    .option norvc
    .globl main

.macro EXPECT_EQ reg, imm, code
    li   t0, \imm
    beq  \reg, t0, 1f
    li   a0, \code
    j    SIM_EXIT
1:
.endm

.macro EXPECT_MIP_MASKED imm, code
    li   t0, \imm
    and  t0, t0, s5
    beq  t0, s4, 1f
    li   a0, \code
    j    SIM_EXIT
1:
.endm

main:
    la   t0, irq_handler
    csrw mtvec, t0

    li   s0, 0                     // helper call count
    li   s1, 0                     // IRQ entry count

    // Stop the timer and check CONTROL/DIVIDER readback (crt.S set EN=1, DIV=99).
    li   t0, 0x00490000
    sw   zero, 0(t0)               // MTIME_CTRL = 0: EN=0, internal clock
    lw   s10, 0(t0)
    EXPECT_EQ s10, 0, 2
    li   t0, 0x00490004
    lw   s10, 0(t0)
    EXPECT_EQ s10, 99, 3

    // Program mtime = 0x00000000_00000040 (hi first, then lo).
    li   t0, 0x0049000C
    sw   zero, 0(t0)               // MTIMEHI = 0
    li   t0, 0x00490008
    li   t1, 0x40
    sw   t1, 0(t0)                 // MTIMELO = 0x40

    // Read back through MMIO and through time/timeh CSRs.
    li   t0, 0x00490008
    lw   s10, 0(t0)
    EXPECT_EQ s10, 0x40, 4
    li   t0, 0x0049000C
    lw   s10, 0(t0)
    EXPECT_EQ s10, 0, 5
    csrr s10, 0xC01                 // time
    EXPECT_EQ s10, 0x40, 6
    csrr s10, 0xC81                 // timeh
    EXPECT_EQ s10, 0, 7

    // Program mtime = 0x00000001_00000000 and read back.
    li   t0, 0x0049000C
    li   t1, 1
    sw   t1, 0(t0)                 // MTIMEHI = 1
    li   t0, 0x00490008
    sw   zero, 0(t0)               // MTIMELO = 0
    li   t0, 0x00490008
    lw   s10, 0(t0)
    EXPECT_EQ s10, 0, 8
    li   t0, 0x0049000C
    lw   s10, 0(t0)
    EXPECT_EQ s10, 1, 9
    csrr s10, 0xC01
    EXPECT_EQ s10, 0, 10
    csrr s10, 0xC81
    EXPECT_EQ s10, 1, 11

    // mtimecmp = 0x00000000_FFFFFFFF < mtime -> MTIP pending.
    li   t0, 0x00490014
    sw   zero, 0(t0)               // MTIMECMPHI = 0
    li   t0, 0x00490010
    li   t1, -1
    sw   t1, 0(t0)                 // MTIMECMPLO = 0xFFFFFFFF
    li   t0, 0x00490010
    lw   s10, 0(t0)
    EXPECT_EQ s10, -1, 12
    li   t0, 0x00490014
    lw   s10, 0(t0)
    EXPECT_EQ s10, 0, 13
    li   s4, 0x80
    li   s5, 0x80
    csrr t1, mip
    EXPECT_MIP_MASKED 0x80, 14

    // mtimecmp == mtime (0x00000001_00000000) -> MTIP stays pending.
    li   t0, 0x00490010
    sw   zero, 0(t0)               // MTIMECMPLO = 0 (hi still 0, cmp=0 <= mtime)
    li   t0, 0x00490014
    li   t1, 1
    sw   t1, 0(t0)                 // MTIMECMPHI = 1 -> cmp == mtime
    li   t0, 0x00490014
    lw   s10, 0(t0)
    EXPECT_EQ s10, 1, 15
    li   t0, 0x00490010
    lw   s10, 0(t0)
    EXPECT_EQ s10, 0, 16
    li   s4, 0x80
    li   s5, 0x80
    csrr t1, mip
    EXPECT_MIP_MASKED 0x80, 17

    // mtimecmp = mtime+1 (0x00000001_00000001) -> MTIP cleared by the cmp write.
    li   t0, 0x00490010
    li   t1, 1
    sw   t1, 0(t0)                 // MTIMECMPLO = 1 -> cmp > mtime
    li   s4, 0
    li   s5, 0x80
    csrr t1, mip
    EXPECT_MIP_MASKED 0, 18

    // Arm pending again with mtimecmp=0x00000000_FFFFFFFF, then write mtime=0:
    // timer_irq is sticky and must remain 1 until mtimecmp is written.
    li   t0, 0x00490014
    sw   zero, 0(t0)               // MTIMECMPHI = 0 (cmp=0x00000000_00000001 <= mtime)
    li   t0, 0x00490010
    li   t1, -1
    sw   t1, 0(t0)                 // MTIMECMPLO = 0xFFFFFFFF, cmp < mtime -> pending
    li   s4, 0x80
    li   s5, 0x80
    csrr t1, mip
    EXPECT_MIP_MASKED 0x80, 19
    li   t0, 0x0049000C
    sw   zero, 0(t0)               // mtime = 0: mtime write alone must not clear MTIP
    li   t0, 0x00490008
    sw   zero, 0(t0)
    li   s4, 0x80
    li   s5, 0x80
    csrr t1, mip
    EXPECT_MIP_MASKED 0x80, 20
    csrr s10, 0xC01
    EXPECT_EQ s10, 0, 21

    // Clear MTIP by writing a future mtimecmp = -1 (both halves).
    li   t0, 0x00490010
    li   t1, -1
    sw   t1, 0(t0)
    li   t0, 0x00490014
    sw   t1, 0(t0)
    li   s4, 0
    li   s5, 0x80
    csrr t1, mip
    EXPECT_MIP_MASKED 0, 22

    // Set mtime = 0x00000002_00000000, mtimecmp = 0x00000001_FFFFFFFF -> pending.
    li   t0, 0x0049000C
    li   t1, 2
    sw   t1, 0(t0)                 // MTIMEHI = 2
    li   t0, 0x00490008
    sw   zero, 0(t0)               // MTIMELO = 0
    li   t0, 0x00490014
    li   t1, 1
    sw   t1, 0(t0)                 // MTIMECMPHI = 1 (cmp < mtime -> pending)
    li   t0, 0x00490010
    li   t1, -1
    sw   t1, 0(t0)                 // MTIMECMPLO = 0xFFFFFFFF
    li   s4, 0x80
    li   s5, 0x80
    csrr t1, mip
    EXPECT_MIP_MASKED 0x80, 23

    // Enable MTIE (MIE stays 0) and take the timer IRQ at the csrsi boundary.
    li   t0, 0x80
    csrs mie, t0
    li   s2, 0x80000007           // expected mcause
    li   s4, 0x80                 // expected mip
    li   s5, 0x80                 // mip mask
    li   s8, 0
    li   s9, 16
    la   s3, 2f
    .balign 4
    csrsi mstatus, 8
2:  addi s8, s8, 1
    .balign 4
    blt  s8, s9, 2b
    csrci mstatus, 8

    // MTIP must be clear after the handler wrote mtimecmp=-1.
    li   s4, 0
    li   s5, 0x80
    csrr t1, mip
    EXPECT_MIP_MASKED 0, 24

    call helper_fn
    li   t0, 1
    bne  s1, t0, main_fail
    li   t0, 1
    bne  s0, t0, main_fail
    li   t0, 16
    bne  s8, t0, main_fail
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

    // Clear timer pending: mtimecmp = -1 (both halves).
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
