// bpu_irq_vectored.S - C31/OI-03 follow-up: vectored mtvec machine interrupts.
//
// SCR1 implements the vectored mode (SCR1_MTVEC_MODE_EN, scr1_pipe_csr.sv): mtvec[0]=1
// selects vectored mode, mtvec.base is 64-byte aligned (bits [5:0] read-only zero), and
// an interrupt redirects to base + 4*code with code 3 (software), 7 (timer), 11 (external),
// while synchronous exceptions always go to base. This test installs a 64-byte vector
// table at a 64-byte-aligned base, checks mtvec readback (base|1), and takes each of the
// three interrupts with MIE=0 arming followed by csrsi mstatus,8 (deterministic boundary):
//   soft:    SIM_SOFT_IRQ_ADDR <- 1
//   timer:   MTIMECMPLO <- 0 (MTIMECMPHI already 0) -> mtime>=mtimecmp
//   external: IPIC line 0 enabled (IDX=0, ICSR.IE=1) and SIM_EXT_IRQ_ADDR <- 1
// Each vector entry records the code in s7 and jumps to the common handler, which checks
// mcause, mepc, mip (mask 0x888), mstatus (MIE=0, MPIE=1) and that the executed vector
// entry matches the expected code (s6), clears all sources and mret's.
//
// Self-check: s1 == 3 handler entries, s0 == 2 calls, s8 == 16, s10 == 16, t3 == 24,
// s7 == s6 for every entry, a0 == 0.
#include "riscv_macros.h"

    .text
    .option norvc
    .globl main

main:
    la   t0, vec_table
    ori  t0, t0, 1                 // vectored mode (bit 0)
    csrw mtvec, t0
    csrr t1, mtvec
    la   t2, vec_table
    ori  t2, t2, 1
    bne  t1, t2, main_fail

    // IPIC line 0 enabled (level) so SIM_EXT_IRQ_ADDR drives MEIP.
    csrw 0xBF6, zero               // IDX = 0
    li   t0, 2                     // ICSR.IE = 1, IMR = 0 (level)
    csrw 0xBF7, t0

    li   s0, 0                     // helper call count
    li   s1, 0                     // IRQ entry count
    li   s2, 0                     // expected mcause (set per phase)
    li   s3, 0                     // expected mepc (set per phase)
    li   s4, 0                     // expected mip (set per phase)
    li   s5, 0x888                 // mip mask
    li   s6, 0                     // expected vector code (set per phase)
    li   s7, 0                     // actual vector code (set by the entry stub)
    li   s8, 0                     // post-mret loop counter
    li   s9, 16
    li   s10, 0                    // pending-loop counter
    li   s11, 16
    li   t3, 0                    // warm-up loop counter
    li   t4, 24

    // Enable MSIE, MTIE, MEIE locally; MIE stays 0 while arming each source.
    li   t0, 0x888
    csrs mie, t0

    // Predictor warm-up: taken-branch loop + call/return (RAS).
1:  addi t3, t3, 1
    .balign 4
    blt  t3, t4, 1b
    call helper_fn

    // ---------------- Phase 1: software interrupt -> vector base + 4*3 ----------------
    li   t0, 0xF0000200
    li   t1, 1
    sw   t1, 0(t0)                 // MSIP pending while MIE=0
    li   s10, 0
1:  addi s10, s10, 1
    .balign 4
    blt  s10, s11, 1b
    li   s2, 0x80000003
    li   s4, 0x8                    // mip.MSIP only
    li   s6, 3                      // vector code 3
    li   s8, 0
    la   s3, 2f
    .balign 4
    csrsi mstatus, 8
2:  addi s8, s8, 1
    .balign 4
    blt  s8, s9, 2b
    csrci mstatus, 8
    li   t0, 16
    bne  s8, t0, main_fail

    // ---------------- Phase 2: timer interrupt -> vector base + 4*7 -------------------
    li   t0, 0x00490014
    sw   zero, 0(t0)               // MTIMECMPHI = 0
    li   t0, 0x00490010
    sw   zero, 0(t0)               // MTIMECMPLO = 0 -> mtime>=mtimecmp, MTIP pending
    li   s10, 0
1:  addi s10, s10, 1
    .balign 4
    blt  s10, s11, 1b
    li   s2, 0x80000007
    li   s4, 0x80                   // mip.MTIP only
    li   s6, 7                      // vector code 7
    li   s8, 0
    la   s3, 2f
    .balign 4
    csrsi mstatus, 8
2:  addi s8, s8, 1
    .balign 4
    blt  s8, s9, 2b
    csrci mstatus, 8
    li   t0, 16
    bne  s8, t0, main_fail

    // ---------------- Phase 3: external interrupt -> vector base + 4*11 --------------
    li   t0, 0xF0000100
    li   t1, 1
    sw   t1, 0(t0)                 // irq_lines[0]=1 -> IPIC line 0 (level) pending
    li   s10, 0
1:  addi s10, s10, 1
    .balign 4
    blt  s10, s11, 1b
    li   s2, 0x8000000B
    li   s4, 0x800                  // mip.MEIP only
    li   s6, 11                     // vector code 11
    li   s8, 0
    la   s3, 2f
    .balign 4
    csrsi mstatus, 8
2:  addi s8, s8, 1
    .balign 4
    blt  s8, s9, 2b
    csrci mstatus, 8
    li   t0, 16
    bne  s8, t0, main_fail

    // Predictor activity after the three interrupts (RAS call + taken-branch loop).
    call helper_fn
    li   s8, 0
3:  addi s8, s8, 1
    .balign 4
    blt  s8, s9, 3b

    li   t0, 3
    bne  s1, t0, main_fail
    li   t0, 2
    bne  s0, t0, main_fail
    li   t0, 16
    bne  s8, t0, main_fail
    li   t0, 16
    bne  s10, t0, main_fail
    li   t0, 24
    bne  t3, t0, main_fail
    li   a0, 0
    j    SIM_EXIT

main_fail:
    li   a0, 1
    j    SIM_EXIT

// 64-byte vector table: entry i at base+4*i. Interrupt codes: soft=3, timer=7, ext=11.
    .balign 64
vec_table:
    j    vec_unexpected            // code 0
    j    vec_unexpected            // code 1
    j    vec_unexpected            // code 2
    j    vec_soft                  // code 3
    j    vec_unexpected            // code 4
    j    vec_unexpected            // code 5
    j    vec_unexpected            // code 6
    j    vec_timer                 // code 7
    j    vec_unexpected            // code 8
    j    vec_unexpected            // code 9
    j    vec_unexpected            // code 10
    j    vec_ext                   // code 11
    j    vec_unexpected            // code 12
    j    vec_unexpected            // code 13
    j    vec_unexpected            // code 14
    j    vec_unexpected            // code 15

vec_unexpected:
    li   s7, 0
    j    irq_handler
vec_soft:
    li   s7, 3
    j    irq_handler
vec_timer:
    li   s7, 7
    j    irq_handler
vec_ext:
    li   s7, 11
    j    irq_handler

    .balign 64
irq_handler:
    addi sp, sp, -16
    sw   t0, 0(sp)
    sw   t1, 4(sp)
    sw   t2, 8(sp)

    csrr t0, mcause
    bne  t0, s2, irq_bad
    csrr t0, mepc
    bne  t0, s3, irq_bad
    csrr t0, mip
    and  t0, t0, s5
    bne  t0, s4, irq_bad
    csrr t0, mstatus
    andi t0, t0, 0x88
    li   t1, 0x80                  // MIE=0, MPIE=1 on trap entry
    bne  t0, t1, irq_bad
    bne  s7, s6, irq_bad           // must have come through base + 4*code

    addi s1, s1, 1

    // Clear all three sources before returning.
    li   t0, 0xF0000200
    sw   zero, 0(t0)
    li   t0, 0xF0000100
    sw   zero, 0(t0)
    li   t0, 0x00490010
    li   t1, -1
    sw   t1, 0(t0)                 // MTIMECMPLO = -1
    li   t0, 0x00490014
    sw   t1, 0(t0)                 // MTIMECMPHI = -1

    lw   t0, 0(sp)
    lw   t1, 4(sp)
    lw   t2, 8(sp)
    addi sp, sp, 16
    mret

irq_bad:
    li   a0, 7
    j    SIM_EXIT

helper_fn:
    addi s0, s0, 1
    ret
