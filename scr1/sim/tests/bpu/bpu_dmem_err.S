// bpu_dmem_err.S - data access AHB ERROR injection (Q10 coverage closure).
//
// Run with the TB/ISS error range +DMEM_ERR_LO=9000 +DMEM_ERR_HI=9004
// (env DMEM_ERR_LO=9000 DMEM_ERR_HI=9004 for run_l2.sh; default off otherwise).
// Exercises the DMEM error path of scr1_pipe_lsu / scr1_pipe_exu:
//   Phase 1: lw from 0x9000 -> load access fault (mcause=5), mepc=site,
//            mtval=0x9000; the destination s5 must keep its old value.
//   Phase 2: sw to 0x9000 -> store access fault (mcause=7), mepc=site,
//            mtval=0x9000; the write must be suppressed (verified by the L2 final
//            memory compare; ISS and DUT leave 0x9000 unchanged).
//   Phase 3: lb from 0x9002 -> load access fault (mcause=5), mtval=0x9002
//            (sub-word address passes through the AHB bridge unchanged).
// The generic handler checks mcause/mepc/mtval against s3/s1/s2, counts traps
// in s7 and mret's to s4. a0=0 on success.
#include "riscv_macros.h"

    .text
    .option norvc
    .globl main

main:
    la   t0, trap_handler
    csrw mtvec, t0
    li   s0, 0x9000                  // error address
    li   s7, 0                       // trap count
    li   s6, 0xA5A5A5A5

    // Phase 1: word load from the error address.
    li   s5, 0x55
    li   s3, 5                       // expected mcause = load access fault
    la   s1, load_site               // expected mepc
    li   s2, 0x9000                  // expected mtval
    la   s4, recovery1
    .balign 4
load_site:
    lw   s5, 0(s0)
recovery1:
    li   t0, 1
    bne  s7, t0, main_fail
    li   t0, 0x55
    bne  s5, t0, main_fail           // destination must not be written on fault

    // Phase 2: word store to the error address.
    li   s3, 7                       // expected mcause = store access fault
    la   s1, store_site
    li   s2, 0x9000
    la   s4, recovery2
    .balign 4
store_site:
    sw   s6, 0(s0)
recovery2:
    li   t0, 2
    bne  s7, t0, main_fail

    // Phase 3: byte load at offset 2 inside the error word.
    li   s3, 5
    la   s1, bload_site
    li   s2, 0x9002
    la   s4, recovery3
    .balign 4
bload_site:
    lb   s5, 2(s0)
recovery3:
    li   t0, 3
    bne  s7, t0, main_fail
    li   t0, 0x55
    bne  s5, t0, main_fail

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
