// bpu_mret_toggle.S - MRET new-PC (csr2exu_new_pc_i) and redirect toggle coverage.
//
// A trap-free loop writes mepc from a table and executes MRET: the EXU redirects to
// csr2exu_new_pc_i (= mepc). The 20 table entries are continuation blocks placed to
// cover bits 1..19 of the new PC both as 0 and 1 (0x70000, 0x70004/08/10/20/40/80,
// 0x70100..0x78000 walking-1, 0x60000/0x50000/0x30000 for bits 16/17/18 zero,
// 0x80000 for bit19 one, and the halfword 0x70016 for bit1=1 via c.j). Each block
// jumps back to the loop; a zero table entry ends the loop.
// Self-check: s0 == 21 (20 targets + sentinel), a0 == 0.
#include "riscv_macros.h"

    .option rvc
    .text
    .globl main

main:
    li   s0, 0
mret_loop:
    la   t1, mret_table
    slli t2, s0, 2
    add  t1, t1, t2
    lw   t0, 0(t1)
    addi s0, s0, 1
    beqz t0, check
    csrw mepc, t0
    mret

check:
    li   t0, 21
    bne  s0, t0, fail
    li   a0, 0
    j    done
fail:
    li   a0, 1
done:
    j    SIM_EXIT

    .balign 4
mret_table:
    .word tr00, tr02, tr03, tr04, tr05, tr06, tr07, tr08, tr09, tr10
    .word tr11, tr12, tr13, tr14, tr15, tr16, tr17, tr18, tr19, trb1, 0

    .section .tr00, "ax"
    .org 0
tr00:
    .option norvc
    jal  x0, mret_loop
    .option rvc

    .section .tr02, "ax"
    .org 0
tr02:
    .option norvc
    jal  x0, mret_loop
    .option rvc

    .section .tr03, "ax"
    .org 0
tr03:
    .option norvc
    jal  x0, mret_loop
    .option rvc

    .section .tr04, "ax"
    .org 0
tr04:
    .option norvc
    jal  x0, mret_loop
    .option rvc

    .section .tr05, "ax"
    .org 0
tr05:
    .option norvc
    jal  x0, mret_loop
    .option rvc

    .section .tr06, "ax"
    .org 0
tr06:
    .option norvc
    jal  x0, mret_loop
    .option rvc

    .section .tr07, "ax"
    .org 0
tr07:
    .option norvc
    jal  x0, mret_loop
    .option rvc

    .section .tr08, "ax"
    .org 0
tr08:
    .option norvc
    jal  x0, mret_loop
    .option rvc

    .section .tr09, "ax"
    .org 0
tr09:
    .option norvc
    jal  x0, mret_loop
    .option rvc

    .section .tr10, "ax"
    .org 0
tr10:
    .option norvc
    jal  x0, mret_loop
    .option rvc

    .section .tr11, "ax"
    .org 0
tr11:
    .option norvc
    jal  x0, mret_loop
    .option rvc

    .section .tr12, "ax"
    .org 0
tr12:
    .option norvc
    jal  x0, mret_loop
    .option rvc

    .section .tr13, "ax"
    .org 0
tr13:
    .option norvc
    jal  x0, mret_loop
    .option rvc

    .section .tr14, "ax"
    .org 0
tr14:
    .option norvc
    jal  x0, mret_loop
    .option rvc

    .section .tr15, "ax"
    .org 0
tr15:
    .option norvc
    jal  x0, mret_loop
    .option rvc

    .section .tr16, "ax"
    .org 0
tr16:
    .option norvc
    jal  x0, mret_loop
    .option rvc

    .section .tr17, "ax"
    .org 0
tr17:
    .option norvc
    jal  x0, mret_loop
    .option rvc

    .section .tr18, "ax"
    .org 0
tr18:
    .option norvc
    jal  x0, mret_loop
    .option rvc

    .section .tr19, "ax"
    .org 0
tr19:
    .option norvc
    jal  x0, mret_loop
    .option rvc

    .section .trb1, "ax"
    .org 0
trb1:
    .2byte 0xA029               /* c.j +10 -> 0x70020 */
