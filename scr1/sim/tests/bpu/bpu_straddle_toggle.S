// bpu_straddle_toggle.S - straddle pending-target toggle coverage.
//
// 19 straddle loops (32-bit taken branch at an odd halfword, pc[1]=1 -> BTB entry
// safe=0, rvclo=0 = rvi_unaligned class) placed so that the branch's architectural
// target address (loop head = entry+2) covers bits 2..19 both as 0 and as 1:
//   0x70000 (bits 2..10 zero, 16..18 one), 0x74004/0x74028/0x74050 (bits 2/3/4 one),
//   0x70020..0x70400 (bits 5..10 one), 0x70800..0x78000 (bits 11..15 one),
//   0x60000/0x50000/0x30000 (bits 16/17/18 zero), 0x80000 (bit19 one).
// Each loop runs 4 iterations: the first taken branch trains the BTB entry, the
// following sequential fetches of the branch word hit it and arm the delayed
// straddle redirect with target[31:2], toggling straddle_pend_tgt_ff.
// Self-check: s1 == 76 (19 blocks * 4 iterations), a0 == 0.
#include "riscv_macros.h"

    .option rvc
    .text
    .globl main

main:
    li   s0, 0
    li   s1, 0
    j    t_70000

check:
    li   t0, 76
    bne  s1, t0, fail
    li   a0, 0
    j    done
fail:
    li   a0, 1
done:
    j    SIM_EXIT

    .section .t_70000, "ax"
    .org 0
t_70000:                         /* entry 0x70000 */
    c.li   s0, 4
t_70000_loop:
    c.addi s1, 1
    c.addi s0, -1
    .option norvc
    blt    zero, s0, t_70000_loop /* 32-bit branch at +6 (odd halfword), taken 3x */
    .option rvc
    c.nop
    .option norvc
    jal    x0, t_74004
    .option rvc

    .section .t_74004, "ax"
    .org 0
t_74004:                         /* entry 0x74004 */
    c.li   s0, 4
t_74004_loop:
    c.addi s1, 1
    c.addi s0, -1
    .option norvc
    blt    zero, s0, t_74004_loop /* 32-bit branch at +6 (odd halfword), taken 3x */
    .option rvc
    c.nop
    .option norvc
    jal    x0, t_74028
    .option rvc

    .section .t_74028, "ax"
    .org 0
t_74028:                         /* entry 0x74028 */
    c.li   s0, 4
t_74028_loop:
    c.addi s1, 1
    c.addi s0, -1
    .option norvc
    blt    zero, s0, t_74028_loop /* 32-bit branch at +6 (odd halfword), taken 3x */
    .option rvc
    c.nop
    .option norvc
    jal    x0, t_74050
    .option rvc

    .section .t_74050, "ax"
    .org 0
t_74050:                         /* entry 0x74050 */
    c.li   s0, 4
t_74050_loop:
    c.addi s1, 1
    c.addi s0, -1
    .option norvc
    blt    zero, s0, t_74050_loop /* 32-bit branch at +6 (odd halfword), taken 3x */
    .option rvc
    c.nop
    .option norvc
    jal    x0, t_74080
    .option rvc

    .section .t_74080, "ax"
    .org 0
t_74080:                         /* entry 0x74080 */
    c.li   s0, 4
t_74080_loop:
    c.addi s1, 1
    c.addi s0, -1
    .option norvc
    blt    zero, s0, t_74080_loop /* 32-bit branch at +6 (odd halfword), taken 3x */
    .option rvc
    c.nop
    .option norvc
    jal    x0, t_70020
    .option rvc

    .section .t_70020, "ax"
    .org 0
t_70020:                         /* entry 0x70020 */
    c.li   s0, 4
t_70020_loop:
    c.addi s1, 1
    c.addi s0, -1
    .option norvc
    blt    zero, s0, t_70020_loop /* 32-bit branch at +6 (odd halfword), taken 3x */
    .option rvc
    c.nop
    .option norvc
    jal    x0, t_70040
    .option rvc

    .section .t_70040, "ax"
    .org 0
t_70040:                         /* entry 0x70040 */
    c.li   s0, 4
t_70040_loop:
    c.addi s1, 1
    c.addi s0, -1
    .option norvc
    blt    zero, s0, t_70040_loop /* 32-bit branch at +6 (odd halfword), taken 3x */
    .option rvc
    c.nop
    .option norvc
    jal    x0, t_70080
    .option rvc

    .section .t_70080, "ax"
    .org 0
t_70080:                         /* entry 0x70080 */
    c.li   s0, 4
t_70080_loop:
    c.addi s1, 1
    c.addi s0, -1
    .option norvc
    blt    zero, s0, t_70080_loop /* 32-bit branch at +6 (odd halfword), taken 3x */
    .option rvc
    c.nop
    .option norvc
    jal    x0, t_70100
    .option rvc

    .section .t_70100, "ax"
    .org 0
t_70100:                         /* entry 0x70100 */
    c.li   s0, 4
t_70100_loop:
    c.addi s1, 1
    c.addi s0, -1
    .option norvc
    blt    zero, s0, t_70100_loop /* 32-bit branch at +6 (odd halfword), taken 3x */
    .option rvc
    c.nop
    .option norvc
    jal    x0, t_70200
    .option rvc

    .section .t_70200, "ax"
    .org 0
t_70200:                         /* entry 0x70200 */
    c.li   s0, 4
t_70200_loop:
    c.addi s1, 1
    c.addi s0, -1
    .option norvc
    blt    zero, s0, t_70200_loop /* 32-bit branch at +6 (odd halfword), taken 3x */
    .option rvc
    c.nop
    .option norvc
    jal    x0, t_70400
    .option rvc

    .section .t_70400, "ax"
    .org 0
t_70400:                         /* entry 0x70400 */
    c.li   s0, 4
t_70400_loop:
    c.addi s1, 1
    c.addi s0, -1
    .option norvc
    blt    zero, s0, t_70400_loop /* 32-bit branch at +6 (odd halfword), taken 3x */
    .option rvc
    c.nop
    .option norvc
    jal    x0, t_70800
    .option rvc

    .section .t_70800, "ax"
    .org 0
t_70800:                         /* entry 0x70800 */
    c.li   s0, 4
t_70800_loop:
    c.addi s1, 1
    c.addi s0, -1
    .option norvc
    blt    zero, s0, t_70800_loop /* 32-bit branch at +6 (odd halfword), taken 3x */
    .option rvc
    c.nop
    .option norvc
    jal    x0, t_71000
    .option rvc

    .section .t_71000, "ax"
    .org 0
t_71000:                         /* entry 0x71000 */
    c.li   s0, 4
t_71000_loop:
    c.addi s1, 1
    c.addi s0, -1
    .option norvc
    blt    zero, s0, t_71000_loop /* 32-bit branch at +6 (odd halfword), taken 3x */
    .option rvc
    c.nop
    .option norvc
    jal    x0, t_72000
    .option rvc

    .section .t_72000, "ax"
    .org 0
t_72000:                         /* entry 0x72000 */
    c.li   s0, 4
t_72000_loop:
    c.addi s1, 1
    c.addi s0, -1
    .option norvc
    blt    zero, s0, t_72000_loop /* 32-bit branch at +6 (odd halfword), taken 3x */
    .option rvc
    c.nop
    .option norvc
    jal    x0, t_78000
    .option rvc

    .section .t_78000, "ax"
    .org 0
t_78000:                         /* entry 0x78000 */
    c.li   s0, 4
t_78000_loop:
    c.addi s1, 1
    c.addi s0, -1
    .option norvc
    blt    zero, s0, t_78000_loop /* 32-bit branch at +6 (odd halfword), taken 3x */
    .option rvc
    c.nop
    .option norvc
    jal    x0, t_80000
    .option rvc

    .section .t_80000, "ax"
    .org 0
t_80000:                         /* entry 0x80000 */
    c.li   s0, 4
t_80000_loop:
    c.addi s1, 1
    c.addi s0, -1
    .option norvc
    blt    zero, s0, t_80000_loop /* 32-bit branch at +6 (odd halfword), taken 3x */
    .option rvc
    c.nop
    .option norvc
    jal    x0, t_60000
    .option rvc

    .section .t_60000, "ax"
    .org 0
t_60000:                         /* entry 0x60000 */
    c.li   s0, 4
t_60000_loop:
    c.addi s1, 1
    c.addi s0, -1
    .option norvc
    blt    zero, s0, t_60000_loop /* 32-bit branch at +6 (odd halfword), taken 3x */
    .option rvc
    c.nop
    .option norvc
    jal    x0, t_50000
    .option rvc

    .section .t_50000, "ax"
    .org 0
t_50000:                         /* entry 0x50000 */
    c.li   s0, 4
t_50000_loop:
    c.addi s1, 1
    c.addi s0, -1
    .option norvc
    blt    zero, s0, t_50000_loop /* 32-bit branch at +6 (odd halfword), taken 3x */
    .option rvc
    c.nop
    .option norvc
    jal    x0, t_30000
    .option rvc

    .section .t_30000, "ax"
    .org 0
t_30000:                         /* entry 0x30000 */
    c.li   s0, 4
t_30000_loop:
    c.addi s1, 1
    c.addi s0, -1
    .option norvc
    blt    zero, s0, t_30000_loop /* 32-bit branch at +6 (odd halfword), taken 3x */
    .option rvc
    c.nop
    .option norvc
    jal    x0, check
    .option rvc
