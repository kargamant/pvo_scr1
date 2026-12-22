// bpu_smc_btb_rvclo.S - D-02 variant: stale BTB target for a direct RVC c.j in
// the low half after self-modifying code + FENCE.I (target changed).
// BTB entry trained rvclo=1 (unsafe, Phase-1 steerable) with old target OLD;
// stale fetch steer sends execution to OLD while the new c.j computes NEW.
#include "riscv_macros.h"
    .option norvc
    .text
    .globl main
main:
    li   s1, 0
    li   t0, 0x2000
    jr   t0                       // train old c.j at W -> OLD -> after_train
after_train:
    la   t1, new_word
    lw   t2, 0(t1)
    li   t3, 0x2000
    sw   t2, 0(t3)                // self-modify W: new c.j -> NEW
    fence.i
    li   t1, 0x1FFC
    jr   t1
    .section .pre,"ax"
    nop                           // 0x1FFC
    .section .oldcode,"ax"
    .option rvc
old_word:                         // 0x2000: c.j +0x240 (OLD) | c.nop
    .half 0xa481                  // c.j +0x240 (RVC low-half branch, taken)
    c.nop
    .section .old,"ax"
    .option norvc
old_entry:                        // 0x2240
    beq  s1, x0, 1f
    li   a0, 1
    j    SIM_EXIT
1:
    li   s1, 1
    la   t1, after_train
    jr   t1
    .section .new,"ax"
new_entry:                        // 0x2340
    li   a0, 7
    addi a0, a0, -7
    j    SIM_EXIT
    .section .newcode,"ax"
    .option rvc
new_word:                         // copied to W: c.j NEW (offset 0x340) | c.nop
    c.j  . + 0x340
    c.nop
