// bpu_imem_err.S - instruction fetch AHB ERROR injection (Q10 coverage closure).
//
// Run with the TB/ISS error range +IMEM_ERR_LO=9000 +IMEM_ERR_HI=9004
// (env IMEM_ERR_LO=9000 IMEM_ERR_HI=9004 for run_l2.sh; default off otherwise).
// Exercises the IMEM error paths of scr1_pipe_ifu / scr1_pipe_exu:
//   Phase 1: direct fetch from the error word 0x9000 -> instruction access fault
//            (mcause=1), mepc=mtval=0x9000, fault record length 4 (no decode from
//            an error response). Handler redirects mepc to recovery1.
//   Phase 2: RVI instruction at 0x8FFE whose high half is the error word 0x9000
//            (RVC C.NOP at 0x8FFC, then RVI addi a3,0,0x123 at 0x8FFE). The fault
//            is reported on the RVI with mcause=1, mepc=0x8FFE, mtval=0x9000
//            (inc_pc = pc+2, instr_fault_rvi_hi) and length 2; the instruction
//            must not execute (a3 stays 0). Handler redirects mepc to recovery2.
// The generic trap handler checks mcause/mepc/mtval against s3/s1/s2, counts
// traps in s7 and mret's to s4. a0=0 on success.
#include "riscv_macros.h"

    .text
    .option norvc
    .globl main

main:
    la   t0, trap_handler
    csrw mtvec, t0
    li   s7, 0                       // trap count
    li   s8, 0                       // phase-1 marker
    li   s9, 0                       // phase-2 marker
    li   a3, 0                       // must stay 0 (phase-2 instruction never runs)

    // Phase 1: jump directly into the error address.
    li   s3, 1                       // expected mcause = instruction access fault
    li   s1, 0x9000                  // expected mepc
    li   s2, 0x9000                  // expected mtval (pc)
    la   s4, recovery1               // resume address for mret
    li   t0, 0x9000
    jalr zero, 0(t0)
    // not reached
    li   a0, 2
    j    SIM_EXIT

recovery1:
    addi s8, s8, 1
    li   t0, 1
    bne  s7, t0, main_fail
    li   t0, 1
    bne  s8, t0, main_fail

    // Phase 2: place C.NOP + low half of RVI at 0x8FFC/0x8FFE; high half is at 0x9000.
    // RVI = addi x13, x0, 0x123 = 0x12300693 -> low half 0x0693, high half 0x1230.
    li   t0, 0x8FFC
    li   t1, 0x06930001              // {0x0693, C.NOP 0x0001}
    sw   t1, 0(t0)

    li   s3, 1                       // expected mcause = instruction access fault
    li   s1, 0x8FFE                  // expected mepc = RVI low-half address
    li   s2, 0x9000                  // expected mtval = inc_pc (high half address)
    la   s4, recovery2
    li   t0, 0x8FFC
    jalr zero, 0(t0)
    // not reached
    li   a0, 3
    j    SIM_EXIT

recovery2:
    addi s9, s9, 1
    li   t0, 2
    bne  s7, t0, main_fail
    li   t0, 1
    bne  s9, t0, main_fail
    bne  a3, zero, main_fail         // faulting RVI must not have executed

    li   a0, 0
    j    SIM_EXIT

main_fail:
    li   a0, 1
    j    SIM_EXIT

    // Generic handler: expects s3=mcause, s1=mepc, s2=mtval, resumes at s4.
    .balign 64
trap_handler:
    csrr t0, mcause
    bne  t0, s3, trap_bad
    csrr t0, mepc
    bne  t0, s1, trap_bad
    csrr t0, mtval
    bne  t0, s2, trap_bad
    addi s7, s7, 1
    csrw mepc, s4
    mret

trap_bad:
    li   a0, 7
    j    SIM_EXIT
