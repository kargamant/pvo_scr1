// bpu_smc_btb_cond.S - D-02 variant: stale BTB target for a taken conditional
// branch after self-modifying code + FENCE.I (target changed).
//
// Layout: W=0x2000 initially holds "jal x0, OLD(0x2240)".  It is executed once
// (after a jalr, first fetch steer gated) so the BTB records word 0x2000 with
// target=OLD, safe=1, is_cond=0.  Then the program stores a new word at W:
// "jal x0, NEW(0x2340)", executes FENCE.I, and reaches W sequentially through
// the NOP at 0x1FFC (pc_new_req=0 on the fetch handshake).
//
// The stale BTB entry steers the fetch after W to OLD, while the new JAL at
// the head is a direct jump that the static predictor calls taken; EXU computes
// target=NEW but has no target-compare/mispredict for direct jumps, so it does
// not redirect.  DUT therefore runs OLD (a0=1), while the ISS runs NEW (a0=0).
// Architectural expectation: NEW.
// Self-check: a0==0 at SIM_EXIT; OLD marks a0=1/0xBAD on the stale path.
#include "riscv_macros.h"

    .option norvc
    .text
    .globl main
main:
    li   s1, 0
    li   s0, 0                    // s0==0 makes beq s0,x0 taken
    li   t0, 0x2000
    jr   t0                       // train old JAL at W -> OLD -> after_train

after_train:
    la   t1, new_word
    lw   t2, 0(t1)
    li   t3, 0x2000
    sw   t2, 0(t3)                // self-modify W: new JAL -> NEW
    fence.i
    li   t1, 0x1FFC               // sequential prefix before W
    jr   t1

    .section .pre,"ax"
    nop                           // 0x1FFC

    .section .oldcode,"ax"
    .option norvc
old_word:                         // 0x2000: old taken RVI beq -> OLD (s0==0)
    .word 0x24040063               // beq s0, x0, +0x240 (old_entry)

    .section .old,"ax"
old_entry:                        // 0x2240
    beq  s1, x0, 1f
    li   a0, 1                    // stale-path marker
    li   s0, 0xBAD
    j    SIM_EXIT
1:
    li   s1, 1
    la   t1, after_train
    jr   t1

    .section .new,"ax"
new_entry:                        // 0x2340: architectural target
    li   a0, 7
    addi a0, a0, -7               // skipped if DUT starts at 0x2344 -> a0=-7
    j    SIM_EXIT

    .section .newcode,"ax"
new_word:                         // copied to W: beq s0,x0, NEW (offset 0x340)
    beq  s0, x0, . + 0x340
