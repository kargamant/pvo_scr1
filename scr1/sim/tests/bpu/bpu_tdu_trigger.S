// bpu_tdu_trigger.S - directed TDU instruction-address trigger (Q10 coverage closure).
//
// SCR1 has the Trigger Debug Unit enabled (4 mcontrol triggers + icount).  A
// trigger can be armed from M-mode with mcontrol.M=1 and dmode=0; with action=0
// the match raises a breakpoint exception (mcause=3) instead of entering debug
// mode, so it is reachable from a bare-metal test without a JTAG/DM debugger.
//
// This test programs trigger 0 (tselect=0) to match the PC of `trigger_target`
// with execute=1, M=1, action=0 (mcontrol=0x20000044), verifies the CSRs read
// back (tdata1/tdata2 and tinfo bit2=1 for an mcontrol trigger), jumps into the
// target and checks that the trap handler sees mcause=3, mepc=mtval=target PC
// and that mcontrol.hit (bit20) is set.  The handler then disables the trigger
// and mret's; the target instruction must execute exactly once afterwards and
// the trigger must not fire again.  mret continuing is checked by the marker
// and by reaching SIM_EXIT with a0=0.
#include "riscv_macros.h"

    .text
    .option norvc
    .globl main

main:
    la   t0, trap_handler
    csrw mtvec, t0
    li   s0, 0                       // trap count
    la   s1, trigger_target          // expected mepc
    mv   s2, s1                      // expected mtval
    li   s3, 0                       // target-body marker

    // tselect = 0
    li   t0, 0
    csrw 0x7a0, t0
    // tdata2 = target PC
    la   t1, trigger_target
    csrw 0x7a2, t1
    // tdata1/mcontrol: type=2 (31:28), dmode=0(27), action=0(17:12),
    // chain=0(11), match=0(10:7), M=1(6), execute=1(2) -> 0x20000044
    li   t2, 0x20000044
    csrw 0x7a1, t2

    // CSR readback / info checks before the trigger fires.
    csrr t3, 0x7a1
    bne  t3, t2, main_fail
    csrr t3, 0x7a2
    bne  t3, t1, main_fail
    csrr t3, 0x7a4                   // tinfo: mcontrol type support at bit 2
    li   t4, 4
    bne  t3, t4, main_fail

    // Trigger target: must execute only on the post-mret retry.
    .balign 4
trigger_target:
    addi s3, s3, 1

    // One trap taken; target executed once; trigger now disabled.
    li   t0, 1
    bne  s0, t0, main_fail
    bne  s3, t0, main_fail
    csrr t1, 0x7a1                   // type field (2) remains, m/exec/load/store clear
    li   t2, 0x20000000
    bne  t1, t2, main_fail

    li   a0, 0
    j    SIM_EXIT

main_fail:
    li   a0, 1
    j    SIM_EXIT

    // Trap handler: verifies breakpoint cause/EPC/tval and the TDU hit bit,
    // disables the trigger, and mret's back to the trapping instruction.
    .balign 64
trap_handler:
    csrr t0, mcause
    li   t1, 3                       // SCR1_EXC_CODE_BREAKPOINT
    bne  t0, t1, trap_bad
    csrr t0, mepc
    bne  t0, s1, trap_bad
    csrr t0, mtval
    bne  t0, s2, trap_bad
    csrr t0, 0x7a1                   // tdata1: hit(20) must be set
    li   t1, 0x00100000
    and  t0, t0, t1
    bne  t0, t1, trap_bad
    addi s0, s0, 1
    li   t0, 0
    csrw 0x7a0, t0
    csrw 0x7a1, t0                   // disarm trigger 0
    mret

trap_bad:
    li   a0, 7
    j    SIM_EXIT
