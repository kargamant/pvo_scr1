// bpu_irq_ipic.S - C31/OI-03 follow-up: IPIC inputs, masking, level/edge and priority.
//
// SCR1_IPIC_EN builds route the 16 irq_lines[15:0] through scr1_ipic.sv. The TB drives
// all 16 lines from a single SIM register at 0xF0000100 (word write sets irq_lines,
// read returns it), so lines other than line 0 are reachable without RTL changes. This
// directed test keeps MIE=0 and exercises the IPIC register/status path through the
// CSR window 0xBF0..0xBF7, then takes one real interrupt from line 1:
//   * reset state: CISV=0x10(void), IPR/ISVR=0, ICSR PRV_M/line0, no MEIP;
//   * line 1 enable (IER) and level pending: IPR bit1, ICSR.IP=1, mip.MEIP=1, CICSR=0;
//   * IER masking: IE=0 removes MEIP but IPR stays set; re-enable restores MEIP;
//   * level mode (IMR=0): write-1-to-clear IPR while the line is high is suppressed;
//     dropping the line clears IPR automatically;
//   * edge mode (IMR=1): a rising edge sets sticky IPR; line low does not clear it;
//     IPR write clears it (also while the line is still high); a new rising edge re-arms;
//   * inversion (IINVR=1) makes a low line pending (line 2);
//   * priority/service: SOI starts the lowest-numbered pending enabled line (CISV/ISVR);
//     while line 1 is in service, raising line 0 asserts MEIP again and a second SOI
//     preempts to CISV=0 with both ISVR bits set; EOI advances CISV through the next
//     in-service vector (or to void 0x10) while MEIP follows pending priority;
//   * final: line 1 (not line 0) causes a real machine external interrupt at the csrsi
//     boundary; handler checks mcause=0x8000000B, mepc, mip.MEIP, mstatus and IPIC
//     IPR/ICSR (line 1, IE=1, IP=1), clears the line and mret's.
//
// Self-check: s1 == 1 real IRQ entry, final IPR=0/CISV=0x10/ISVR=0/mip.MEIP=0, a0 == 0.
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

.macro EXPECT_MIP imm, code
    csrr t1, mip
    li   t0, 0x800
    and  t1, t1, t0
    li   t0, \imm
    beq  t1, t0, 1f
    li   a0, \code
    j    SIM_EXIT
1:
.endm

// Wait long enough for the IPIC 2-flop line synchronizer and edge capture in RTL.
ipic_wait:
    li   t2, 8
1:  addi t2, t2, -1
    bnez t2, 1b
    ret

main:
    la   t0, irq_handler
    csrw mtvec, t0
    li   s1, 0                     // real IRQ entry count
    li   s7, 0xF0000100            // SIM external IRQ lines register

    // ---- reset state ----
    csrr s10, 0xBF0                // CISV
    EXPECT_EQ s10, 0x10, 2
    csrr s10, 0xBF2                // IPR
    EXPECT_EQ s10, 0, 3
    csrr s10, 0xBF3                // ISVR
    EXPECT_EQ s10, 0, 4
    csrr s10, 0xBF6                // IDX
    EXPECT_EQ s10, 0, 5
    csrr s10, 0xBF7                // ICSR: PRV_M (bits 9:8=3), line 0
    EXPECT_EQ s10, 0x300, 6
    csrr s10, 0xBF1                // CICSR: no vector in service
    EXPECT_EQ s10, 0, 7
    EXPECT_MIP 0, 8

    // ---- line 1, level mode: IER enable / IPR / ICSR / MEIP ----
    li   t0, 1
    csrw 0xBF6, t0                 // IDX = 1
    li   t0, 2
    csrw 0xBF7, t0                 // ICSR: IE=1, IM=0 (level)
    csrr s10, 0xBF7
    EXPECT_EQ s10, 0x1302, 9       // line1 | PRV_M | IE, IP=0
    csrr s10, 0xBF1
    EXPECT_EQ s10, 0, 10
    EXPECT_MIP 0, 11

    li   t1, 2
    sw   t1, 0(s7)                 // irq_lines[1] = 1
    call ipic_wait
    lw   s10, 0(s7)                // read back raw lines
    EXPECT_EQ s10, 2, 12
    csrr s10, 0xBF2
    EXPECT_EQ s10, 2, 13
    csrr s10, 0xBF3
    EXPECT_EQ s10, 0, 14
    csrr s10, 0xBF7
    EXPECT_EQ s10, 0x1303, 15      // IP=1, IE=1, line=1
    csrr s10, 0xBF1
    EXPECT_EQ s10, 0, 16
    EXPECT_MIP 0x800, 17

    // IER mask: IE=0 removes MEIP, IPR stays pending; re-enable restores MEIP.
    csrw 0xBF7, zero
    csrr s10, 0xBF7
    EXPECT_EQ s10, 0x1301, 19      // IP=1, IE=0
    EXPECT_MIP 0, 20
    csrr s10, 0xBF2
    EXPECT_EQ s10, 2, 21
    li   t0, 2
    csrw 0xBF7, t0
    EXPECT_MIP 0x800, 22
    csrr s10, 0xBF7
    EXPECT_EQ s10, 0x1303, 23

    // Level clear is suppressed while the line is high.
    li   t0, 2
    csrw 0xBF2, t0                 // write 1 to IPR bit 1
    csrr s10, 0xBF2
    EXPECT_EQ s10, 2, 24
    EXPECT_MIP 0x800, 25

    // Dropping the line clears level IPR automatically.
    sw   zero, 0(s7)
    call ipic_wait
    csrr s10, 0xBF2
    EXPECT_EQ s10, 0, 26
    EXPECT_MIP 0, 27
    csrr s10, 0xBF7
    EXPECT_EQ s10, 0x1302, 28

    // ---- edge mode on line 1 (IMR=1): sticky pending, clear by IPR write ----
    li   t0, 6                     // IE=1, IM=1 (edge)
    csrw 0xBF7, t0
    csrr s10, 0xBF7
    EXPECT_EQ s10, 0x1306, 29
    li   t1, 2
    sw   t1, 0(s7)                 // rising edge
    call ipic_wait
    csrr s10, 0xBF2
    EXPECT_EQ s10, 2, 30
    sw   zero, 0(s7)               // line low: edge IPR must stay set
    call ipic_wait
    csrr s10, 0xBF2
    EXPECT_EQ s10, 2, 31
    EXPECT_MIP 0x800, 32
    csrr s10, 0xBF7
    EXPECT_EQ s10, 0x1307, 34      // IP=1, IE=1, IM=1
    li   t0, 2
    csrw 0xBF2, t0                 // write-1-to-clear
    call ipic_wait
    csrr s10, 0xBF2
    EXPECT_EQ s10, 0, 35
    EXPECT_MIP 0, 36
    csrr s10, 0xBF7
    EXPECT_EQ s10, 0x1306, 37

    // Edge clear also works while the line is high; a new rising edge re-arms.
    li   t1, 2
    sw   t1, 0(s7)
    call ipic_wait
    csrr s10, 0xBF2
    EXPECT_EQ s10, 2, 38
    li   t0, 2
    csrw 0xBF2, t0                 // clear while line still high
    call ipic_wait
    csrr s10, 0xBF2
    EXPECT_EQ s10, 0, 39
    EXPECT_MIP 0, 40
    sw   zero, 0(s7)               // line low
    call ipic_wait
    li   t1, 2
    sw   t1, 0(s7)                 // new rising edge
    call ipic_wait
    csrr s10, 0xBF2
    EXPECT_EQ s10, 2, 41
    EXPECT_MIP 0x800, 42
    li   t0, 2
    csrw 0xBF2, t0                 // clear
    call ipic_wait
    sw   zero, 0(s7)               // line low
    call ipic_wait

    // ---- inversion on line 2 (IINVR=1: low line is pending) ----
    li   t0, 2
    csrw 0xBF6, t0                 // IDX = 2
    li   t0, 0xA                   // IE=1, INV=1
    csrw 0xBF7, t0
    call ipic_wait
    csrr s10, 0xBF7
    EXPECT_EQ s10, 0x230B, 44      // IP=1 IE=1 INV=1 line=2 PRV_M
    csrr s10, 0xBF2
    li   t0, 4
    and  s10, s10, t0
    EXPECT_EQ s10, 4, 45
    EXPECT_MIP 0x800, 46
    li   t1, 4
    sw   t1, 0(s7)                 // drive line 2 high -> inverted level low
    call ipic_wait
    csrr s10, 0xBF2
    li   t0, 4
    and  s10, s10, t0
    EXPECT_EQ s10, 0, 47
    EXPECT_MIP 0, 48
    sw   zero, 0(s7)               // line 2 low again
    call ipic_wait
    csrr s10, 0xBF2
    li   t0, 4
    and  s10, s10, t0
    EXPECT_EQ s10, 4, 49
    EXPECT_MIP 0x800, 50
    li   t0, 2
    csrw 0xBF6, t0
    csrw 0xBF7, zero               // disable line 2 (IE=0, INV=0); IPR clears (level low)
    call ipic_wait
    csrr s10, 0xBF2
    EXPECT_EQ s10, 0, 51
    EXPECT_MIP 0, 52

    // ---- priority / service: lines 0, 1, 3 enabled level ----
    li   t0, 1
    csrw 0xBF6, t0
    li   t0, 2
    csrw 0xBF7, t0                 // line 1: IE=1, level
    li   t0, 3
    csrw 0xBF6, t0
    li   t0, 2
    csrw 0xBF7, t0                 // line 3: IE=1, level
    li   t0, 0
    csrw 0xBF6, t0
    li   t0, 2
    csrw 0xBF7, t0                 // line 0: IE=1, level
    sw   zero, 0(s7)
    call ipic_wait
    csrr s10, 0xBF2
    EXPECT_EQ s10, 0, 53

    // Raise lines 1 and 3: lowest pending line (1) is selected on SOI.
    li   t1, 0xA                   // bits 1 and 3
    sw   t1, 0(s7)
    call ipic_wait
    csrr s10, 0xBF2
    EXPECT_EQ s10, 0xA, 54
    EXPECT_MIP 0x800, 55
    csrw 0xBF5, zero               // SOI
    call ipic_wait
    csrr s10, 0xBF0
    EXPECT_EQ s10, 1, 56           // CISV = 1
    csrr s10, 0xBF3
    EXPECT_EQ s10, 2, 57           // ISVR = bit 1
    csrr s10, 0xBF1
    EXPECT_EQ s10, 3, 58           // CICSR for serv line1: IP=1, IE=1
    csrr s10, 0xBF7                // IDX is still 0 here; switch to line 1 below
    li   t0, 1
    csrw 0xBF6, t0
    csrr s10, 0xBF7
    EXPECT_EQ s10, 0x1313, 59      // IP=1 IE=1 IS=1 line=1 PRV_M
    EXPECT_MIP 0, 60               // same-priority pending line 1 does not re-request

    // Higher-priority line 0 arrives: MEIP asserts; SOI preempts to CISV=0.
    li   t1, 0xB                   // bits 0, 1, 3
    sw   t1, 0(s7)
    call ipic_wait
    csrr s10, 0xBF2
    EXPECT_EQ s10, 0xB, 61
    EXPECT_MIP 0x800, 62
    csrw 0xBF5, zero               // SOI -> preempt
    call ipic_wait
    csrr s10, 0xBF0
    EXPECT_EQ s10, 0, 63           // CISV = 0
    csrr s10, 0xBF3
    EXPECT_EQ s10, 3, 64           // ISVR = bits 0 and 1
    csrr s10, 0xBF1
    EXPECT_EQ s10, 3, 65           // serv line0: IP=1, IE=1
    EXPECT_MIP 0, 66               // lowest pending line 0 is in service

    // Drop line 0 and line 1, keep only line 3 pending.
    li   t1, 0xA
    sw   t1, 0(s7)                 // lines 1 and 3
    call ipic_wait
    csrr s10, 0xBF2
    EXPECT_EQ s10, 0xA, 67
    EXPECT_MIP 0, 68               // line 1 (index 1) is not higher than serv 0
    li   t1, 8
    sw   t1, 0(s7)                 // only line 3
    call ipic_wait
    csrr s10, 0xBF2
    EXPECT_EQ s10, 8, 69
    EXPECT_MIP 0, 70

    // EOI line 0 -> CISV advances to the next in-service vector (line 1).
    csrw 0xBF4, zero               // EOI
    call ipic_wait
    csrr s10, 0xBF0
    EXPECT_EQ s10, 1, 71
    csrr s10, 0xBF3
    EXPECT_EQ s10, 2, 72
    EXPECT_MIP 0, 73
    // EOI line 1 -> ISVR empty -> CISV void; pending line 3 now requests MEIP.
    csrw 0xBF4, zero
    call ipic_wait
    csrr s10, 0xBF0
    EXPECT_EQ s10, 0x10, 74
    csrr s10, 0xBF3
    EXPECT_EQ s10, 0, 75
    EXPECT_MIP 0x800, 76
    // SOI starts line 3; dropping line 3 leaves service active until EOI.
    csrw 0xBF5, zero
    call ipic_wait
    csrr s10, 0xBF0
    EXPECT_EQ s10, 3, 77
    csrr s10, 0xBF3
    EXPECT_EQ s10, 8, 78
    EXPECT_MIP 0, 79
    sw   zero, 0(s7)
    call ipic_wait
    csrr s10, 0xBF2
    EXPECT_EQ s10, 0, 80
    csrw 0xBF4, zero               // EOI line 3
    call ipic_wait
    csrr s10, 0xBF0
    EXPECT_EQ s10, 0x10, 81
    csrr s10, 0xBF3
    EXPECT_EQ s10, 0, 82
    EXPECT_MIP 0, 83

    // ---- real interrupt from line 1 (not line 0) ----
    li   t0, 1
    csrw 0xBF6, t0                 // IDX = 1
    csrr s10, 0xBF7
    EXPECT_EQ s10, 0x1302, 84      // IE=1, level, IP=0
    li   t1, 2
    sw   t1, 0(s7)
    call ipic_wait
    csrr s10, 0xBF2
    EXPECT_EQ s10, 2, 85
    EXPECT_MIP 0x800, 86

    li   t0, 0x800
    csrs mie, t0                   // enable MEIE locally; global MIE still 0
    li   s2, 0x8000000B            // expected mcause
    li   s4, 0x800                 // expected mip
    li   s5, 0x800                 // mip mask
    li   s8, 0
    li   s9, 16
    la   s3, 2f
    .balign 4
    csrsi mstatus, 8
2:  addi s8, s8, 1
    .balign 4
    blt  s8, s9, 2b
    csrci mstatus, 8
    li   t0, 16
    bne  s8, t0, main_fail

    call ipic_wait
    EXPECT_MIP 0, 90
    csrr s10, 0xBF2
    EXPECT_EQ s10, 0, 91
    csrr s10, 0xBF0
    EXPECT_EQ s10, 0x10, 92
    csrr s10, 0xBF3
    EXPECT_EQ s10, 0, 93

    li   t0, 1
    bne  s1, t0, main_fail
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

    // IPIC status while the line is still high: IPR bit1 set, ICSR line 1 IP=1 IE=1.
    li   t0, 1
    csrw 0xBF6, t0                 // IDX = 1
    csrr t0, 0xBF2
    andi t0, t0, 2
    li   t1, 2
    bne  t0, t1, irq_bad
    csrr t0, 0xBF7
    li   t1, 0x1303
    bne  t0, t1, irq_bad

    addi s1, s1, 1

    // Clear the line and wait for the synchronizer before returning.
    li   t0, 0xF0000100
    sw   zero, 0(t0)
    li   t2, 8
1:  addi t2, t2, -1
    bnez t2, 1b

    lw   t0, 0(sp)
    lw   t1, 4(sp)
    lw   t2, 8(sp)
    addi sp, sp, 16
    mret

irq_bad:
    li   a0, 7
    j    SIM_EXIT
