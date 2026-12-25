// bpu_addr_toggle.S - PC/address-bit toggle coverage across the 1 MiB memory map.
//
// Executes code at addresses that cover bits 11..19 both as 0 and as 1 (main lives
// below 0x800 with those bits clear; one block sits at each walking-1 address
// 0x800, 0x2000, 0x4000, 0x8000, 0x10000, 0x20000, 0x40000, 0x80000), and runs a
// 2 KiB RVC NOP sled at 0x1000..0x17FF so every PC bit 2..10 is seen as both 0 and
// 1 along a sequential retire stream (bit 12 = 1 there; bits 2..10 walk the full
// 2 KiB range). Each block executes a 32-bit taken conditional branch at +4 (BHT/
// BTB train, BP PC/target) and a direct JAL to the next block; RVC instructions at
// even halfwords also produce PC bit1 = 1.
// Self-check: s0 == 9 (one increment per block/continuation; the 1024 NOPs do not
// touch it), a0 == 0.
#include "riscv_macros.h"

    .option rvc
    .text
    .globl main

main:
    li   s0, 0
    j    blk800

check:
    li   t0, 9
    bne  s0, t0, fail
    li   a0, 0
    j    done
fail:
    li   a0, 1
done:
    j    SIM_EXIT

    .macro WALKBLK name, next
    .section .\name, "ax"
    .org 0
\name:
    c.nop                       /* +0, even halfword (bit1 = 0) */
    c.nop                       /* +2, odd halfword  (bit1 = 1) */
    .option norvc
    beq  x0, x0, 1f             /* +4: taken direct branch */
    .option rvc
1:  c.addi s0, 1                /* +8: branch target */
    c.nop                       /* +10 */
    .option norvc
    jal  x0, \next              /* +12: direct JAL to the next block */
    .option rvc
    .endm

    WALKBLK blk800,   sled
    WALKBLK blk2000,  blk4000
    WALKBLK blk4000,  blk8000
    WALKBLK blk8000,  blk10000
    WALKBLK blk10000, blk20000
    WALKBLK blk20000, blk40000
    WALKBLK blk40000, blk80000

    .section .blk80000, "ax"
    .org 0
blk80000:
    c.nop
    c.nop
    .option norvc
    beq  x0, x0, 1f
    .option rvc
1:  c.addi s0, 1
    c.nop
    .option norvc
    jal  x0, check
    .option rvc

    /* 2 KiB RVC NOP sled at 0x1000..0x17FF: PCs cover bits 2..10 both ways. */
    .section .sled, "ax"
    .org 0
sled:
    .rept 1024
    c.nop
    .endr

    /* continuation at 0x1800 (bits 11 and 12 = 1) */
    .section .acont, "ax"
    .org 0
cont:
    c.addi s0, 1
    c.nop
    .option norvc
    jal  x0, blk2000
    .option rvc
