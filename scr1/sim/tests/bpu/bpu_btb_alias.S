// bpu_btb_alias.S - BTB tag/aliasing profile.
//
// Two taken branches live in words with the SAME BTB index (pc[9:2]) but different tags
// (pc[31:10]): one near the reset vector, one at 0x80000. They are executed alternately,
// so the directly-mapped entry is trained by the far branch when the near branch is
// fetched again. With a correct tag compare that is a miss (fall through); without it the
// core would steer to the far target.
#include "riscv_macros.h"

    .text
    .globl main

main:
    addi sp, sp, -16
    sw   ra, 12(sp)
    li   s0, 0                  // loop counter
    li   s1, 0                  // induction value

1:  la   t0, near_br           // near branch word (index = 0 for 0x000..0x3ff)
    jalr x0, t0, 0
back_near:
    la   t0, far_br             // far branch word (same index, different tag)
    jalr x0, t0, 0
back_far:
    addi s1, s1, 1
    li   t1, 8
    bne  s1, t1, 1b

    li   t3, 16                  // two taken branches per iteration
    bne  s0, t3, 2f
    li   a0, 0
    j    3f
2:  li   a0, 1
3:  lw   ra, 12(sp)
    addi sp, sp, 16
    ret

    /* ---- near block: a taken branch on a word with BTB index 0 (pc[9:2] == 0) ---- */
    .section .nearblk, "ax"
    .org 0
    .balign 4
near_br:
    beq  x0, x0, near_tgt       // always taken
    j    near_poison
near_tgt:
    addi s0, s0, 1
    j    back_near
near_poison:
    li   a0, 2
    ret

    /* ---- far block at 0x80000: same BTB index, different tag ---- */
    .section .farblk, "ax"
    .org 0
    .balign 4
far_br:
    beq  x0, x0, far_tgt        // always taken
    j    far_poison
far_tgt:
    addi s0, s0, 1
    j    back_far
far_poison:
    li   a0, 3
    ret
