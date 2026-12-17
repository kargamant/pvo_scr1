// bpu_alias_loop.S - BHT/BTB alias loop with runtime mispredict/recovery (B08/TP-069).
//
// Loop: B(NT) -> decrement s0 -> direct jump to A -> A(taken) -> back to B.
// Layout with .option norvc (all 32-bit):
//   B at 0x1800 : bne x0,x0,..    (never taken; BHT index = PC[10:1] = 0)
//   dec 0x1804  : addi s0,s0,-1
//   jmp 0x1808  : jal x0, 0x1000  (direct jump, BTB-steerable)
//   A at 0x1000 : bne s0,zero,B   (taken while s0 != 0; same BHT index 0)
// B and A alias in BHT (PC[10:1]) and BTB (PC[9:2]) with different BTB tags
// (bit 11: 0x1800 vs 0x1000). B and A alternate on the shared BHT entry; the loop
// exercises alias updates, BTB training for both blocks, mispredict recovery and
// wrong-path fetch under real IFU/EXU timing. Self-check: the loop terminates
// (s0 == 0) through the exit path a0=0.
#include "riscv_macros.h"

    .option norvc
    .text
    .globl main
main:
    li   s0, 24
    j    a_entry

    .section .blka,"ax"
    .balign 4
a_entry:
    bne  s0, zero, b_entry
    li   a0, 0
    j    SIM_EXIT

    .section .blkb,"ax"
    .balign 4
b_entry:
    bne  zero, zero, a_entry
    addi s0, s0, -1
    jal  x0, a_entry
