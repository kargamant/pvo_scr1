// bpu_redirect_occ.S - queue-occupancy timing coverage for CG-06 x_reason_occ
// (no traps; single-trap variants are bpu_trap_q0.S / bpu_trap_q4.S because the
// core UVM scoreboard comparison window ends at the first reference trap):
//   A) exu_indirect x q4 : a 2-byte c.jr (fresh IBTB site -> indirect mispredict)
//      is consumed at q=8 in a saturated RVC stream -> redirect at q=7 (q4).
//   B) flush x q1 : fence.i at low queue occupancy.
//   C) flush x q3 : fence.i in a saturated RVC stream.
// Self-check: s0 == 3, a0 == 0.
#include "riscv_macros.h"

    .text
    .globl main

main:
    li   s0, 0

    // ---- A) indirect jump with queue full (saturated RVC stream, then c.jr) ----
    la   x9, ind_tgt
    .option norvc
    j    a_stream
    .option rvc
    .balign 4
a_stream:
    .rept 14
    c.nop
    .endr
    c.jr x9                       // 2-byte indirect (non-return), fresh IBTB site
    .option norvc
    nop
    nop
    nop
    .option rvc
    c.nop
    c.nop
    .option norvc
ind_tgt:
    addi s0, s0, 1
    j    partB

    // ---- B) fence.i at low occupancy -> flush x q1 ----
partB:
    j    d0_stream
    .option rvc
    .balign 4
d0_stream:
    fence.i
d0_cont:
    .option norvc
    addi s0, s0, 1
    j    partC

    // ---- C) fence.i at saturated occupancy -> flush x q3 ----
partC:
    j    e_stream
    .option rvc
    .balign 4
e_stream:
    .rept 14
    c.nop
    .endr
    fence.i
e_cont:
    .option norvc
    addi s0, s0, 1

    li   t0, 3
    bne  s0, t0, fail
    li   a0, 0
    j    done
fail:
    li   a0, 1
done:
    j    SIM_EXIT
