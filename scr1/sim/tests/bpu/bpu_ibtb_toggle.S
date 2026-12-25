// bpu_ibtb_toggle.S - I-BTB entry/tag/target and return-address toggle coverage.
//
// Two dense blocks of 64 compressed indirect calls (c.jalr t0, one per halfword,
// covering all 64 I-BTB indices pc[6:1]) at 0x7FF80 (tag bits 7..18 = 1, bit19 = 0)
// and 0x80000 (bit19 = 1, bits 7..18 = 0). Each call targets a 2-byte `ret` whose
// address is 0x7FF00 (target bits 8..18 = 1, bits 1..7 = 0, bit19 = 0) or 0x800FE
// (bit19 = 1, bits 1..7 = 1, bits 8..18 = 0); the ret returns to the next halfword
// call site, so the chain runs through both blocks and returns to 0x80080.
// Three passes (target A, B, A) toggle every reachable bit (1..19) of the cached
// target and every reachable tag bit in both directions; each c.jalr also pushes
// RAS and each ret pops it.
// Self-check: s0 == 3 returns through the continuation and s1 == 3 passes,
// a0 == 0.
#include "riscv_macros.h"

    .text
    .globl main

main:
    li   s0, 0                  // continuation counter
    li   s1, 0                  // completed passes
    .option push
    .option norvc
pass:
    la   t0, tgt_a
    j    sites1
ret1:
    addi s1, s1, 1
    la   t0, tgt_b
    j    sites1
ret2:
    addi s1, s1, 1
    la   t0, tgt_a
    j    sites1
ret3:
    addi s1, s1, 1
    li   t0, 3
    bne  s1, t0, fail
    li   a0, 0
    j    done
fail:
    li   a0, 1
done:
    j    SIM_EXIT
    .option pop

    /* target A at 0x7FF00: a single 2-byte return */
    .section .tga, "ax"
    .org 0
    .option push
    .option rvc
tgt_a:
    ret
    .option pop

    /* 64 c.jalr t0 calls at 0x7FF80..0x7FFFF (all indices 0..63, tag high) */
    .section .site1, "ax"
    .org 0
    .option push
    .option rvc
sites1:
    .rept 64
    c.jalr t0
    .endr
    .option pop

    /* 64 c.jalr t0 calls at 0x80000..0x8007F (all indices 0..63, tag bit19) */
    .section .site2, "ax"
    .org 0
    .option push
    .option rvc
sites2:
    .rept 64
    c.jalr t0
    .endr
    .option pop

    /* continuation at 0x80080: dispatch back to main for the pass counter */
    .section .cont, "ax"
    .org 0
    .option push
    .option norvc
cont:
    /* s0 counts returns; branch to ret1/ret2/ret3 via compare */
    addi s0, s0, 1
    li   t2, 1
    beq  s0, t2, back1
    li   t2, 2
    beq  s0, t2, back2
    j    back3
back1:
    j    ret1
back2:
    j    ret2
back3:
    j    ret3
    .option pop

    /* target B at 0x800FE: a single 2-byte return */
    .section .tgb, "ax"
    .org 0
    .option push
    .option rvc
tgt_b:
    ret
    .option pop
