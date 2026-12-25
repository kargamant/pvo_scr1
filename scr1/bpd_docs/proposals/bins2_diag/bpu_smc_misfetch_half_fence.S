// bpu_smc_misfetch_half_fence.S - DIAGNOSTIC ONLY (in-contract SMC WITH fence.i; control: BTB flushed, target bin stays 0):
// probes CG-06 x_reason_align steer_misfetch x halfword.
//
// Word 0x2000 first holds an RVC c.j (jump, is_cond=0, rvc_low) to 0x1E00: taken
// retire trains BTB entry word 0x2000 as rvclo_low (safe=0, rvclo=1, is_cond=0,
// target 0x1E00); BHT is NOT trained (jump).
// At 0x1E00: store word 0x0001C009 at 0x2000 (low half c.beqz s0,+2 = conditional,
// forward/NT; high half c.nop), WITH fence.i (BTB flushed; stale entry removed).  s0=1 so c.beqz is not taken.
// Jump to 0x1FFC (RVI nop); sequential fetch of word 0x2000 sees the stale BTB
// entry with is_cond=0 -> btb_dir_ok=1 -> rvclo steer issued; head is the patched
// c.beqz at 0x2000 (pc[1]=0, RVC): bp_rvclo_pos=1; head BHT index 0 invalid ->
// BTFN forward not-taken -> bp_predict_taken=0 -> bp_steer_misfetch=1, redirect
// to bp_seq_pc=0x2002 (halfword target -> x_reason_align halfword). Architectural
// flow is exact (branch NT -> 0x2002 -> 0x2004); s0 stays 1.
#include "riscv_macros.h"
    .option norvc
    .text
    .globl main
main:
    li   s0, 1
    j    0x2000
    li   a0, 3
    j    SIM_EXIT

    .section .pre,"ax"
    .option norvc
pre_w:
    nop                         // 0x1FFC: 4-byte NOP; next PC 0x2000

    .section .tramp,"ax"
    .option norvc
tramp:
    li   t0, 0x2000
    li   t1, 0x0001C009         // {c.nop, c.beqz s0,+2}
    sw   t1, 0(t0)
    fence.i
    li   s0, 1
    li   t2, 0x1FFC
    jr   t2

    .section .old,"ax"
    .option rvc
old_word:
    .word 0x0001B501            // c.j 0x1E00 (offset -512), high c.nop

    .section .post,"ax"
    .option norvc
post:
    li   t3, 1
    bne  s0, t3, fail
    li   a0, 0
    j    SIM_EXIT
fail:
    li   a0, 1
    j    SIM_EXIT
