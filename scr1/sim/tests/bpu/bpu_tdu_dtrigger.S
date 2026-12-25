// bpu_tdu_dtrigger.S - directed TDU data load/store trigger (Q10 coverage closure).
//
// Arms TDU trigger 0 as a watchpoint on an aligned .data word (mcontrol: type=2,
// dmode=0, action=0, M=1) and checks both trigger directions:
//   Phase 1: load-only trigger (mcontrol=0x20000045): `lw` at the watched address
//            raises mcause=3 with mtval=address; handler disables the trigger and
//            mret's; the load then re-executes and returns the expected data.
//   Phase 2: store-only trigger (mcontrol=0x20000046): `sw` to the watched address
//            raises mcause=3 with mtval=address and must NOT update memory before
//            the trap (handler checks the old value, disarms, mret's); the store
//            then re-executes and the new value is visible.
// The handler checks mcause/mepc/mtval and the TDU hit bit, disables trigger 0
// and returns via mret; the program checks the load/store effects and exits 0.
#include "riscv_macros.h"

    .data
    .balign 4
watched:
    .word 0x11223344

    .text
    .option norvc
    .globl main

main:
    la   t0, trap_handler
    csrw mtvec, t0
    li   s0, 0                       // trap count
    la   s1, data_site1              // expected mepc (phase 1 load)
    la   s2, watched                 // expected mtval (watched address)
    la   s4, watched                 // data pointer

    // Arm trigger 0 as load-only watchpoint at `watched`.
    li   t0, 0
    csrw 0x7a0, t0
    mv   t1, s2
    csrw 0x7a2, t1
    li   t2, 0x20000041              // type=2, M=1, load=1, action=0
    csrw 0x7a1, t2

    // Phase 1: load from watched must trap once, then succeed on retry.
    .balign 4
data_site1:
    lw   s5, 0(s4)
    li   t0, 0x11223344
    bne  s5, t0, main_fail
    li   t0, 1
    bne  s0, t0, main_fail

    // Re-arm as store-only watchpoint at `watched`.
    li   s7, 2
    li   t0, 0
    csrw 0x7a0, t0
    mv   t1, s2
    csrw 0x7a2, t1
    li   t2, 0x20000042              // type=2, M=1, store=1, action=0
    csrw 0x7a1, t2

    // Phase 2: store must trap once (without modifying memory), retry writes.
    li   s6, 0xA5A5A5A5
    la   s1, data_site2
    .balign 4
data_site2:
    sw   s6, 0(s4)
    lw   t0, 0(s4)
    bne  t0, s6, main_fail
    li   t0, 2
    bne  s0, t0, main_fail

    // Trigger disabled after phase 2.
    csrr t1, 0x7a1                   // type field (2) remains, m/exec/load/store clear
    li   t2, 0x20000000
    bne  t1, t2, main_fail

    li   a0, 0
    j    SIM_EXIT

main_fail:
    li   a0, 1
    j    SIM_EXIT

    // Trap handler: checks breakpoint cause, mepc, mtval and hit bit; verifies
    // that the phase-2 store did not reach memory before the trap; disarms and
    // mret's to re-execute the trapping instruction.
    .balign 64
trap_handler:
    csrr t0, mcause
    li   t1, 3
    bne  t0, t1, trap_bad
    csrr t0, mepc
    bne  t0, s1, trap_bad
    csrr t0, mtval
    bne  t0, s2, trap_bad
    csrr t0, 0x7a1
    li   t1, 0x00100000
    and  t0, t0, t1
    bne  t0, t1, trap_bad
    // Phase 2 only: before the retried store executes, watched must still
    // hold 0x11223344 (the store-triggered instruction did not write memory).
    // Skipped in phase 1 because the load-only trigger would match this load.
    li   t1, 2
    bne  s7, t1, 1f
    lw   t0, 0(s4)
    li   t1, 0x11223344
    bne  t0, t1, trap_bad
1:
    addi s0, s0, 1
    li   t0, 0
    csrw 0x7a0, t0
    csrw 0x7a1, t0
    mret

trap_bad:
    li   a0, 7
    j    SIM_EXIT
