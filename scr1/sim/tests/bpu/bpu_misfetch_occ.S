// bpu_misfetch_occ.S - steer-misfetch at multiple queue occupancies (CG-06
// x_reason_occ steer_misfetch x {q2,q3,q4}).
//
// Same overlapping word 0x2000 as bpu_misfetch_rvi: low half T = RVI branch
// beq s2,x0,-512, high half A = c.bnez s0,+2.  Phase 0 enters A at 0x2002
// (trains BTB for word 0x2000: safe=1, target 0x2004, stored bht_index bit1=1,
// BHT[1]=taken); a not-taken branch at 0x3000 trains BHT[0]=NT.  Each following
// phase jumps into the RVC-nop sled at 0x1FC0..0x1FFF at a different offset so
// that the sequential fetch reaches word 0x2000 with a growing IFU queue:
// BTB hit + fetch-side BHT[1]=taken steers the word; head T (RVI, head-side
// BHT[0]=NT) raises bp_steer_misfetch, redirecting to seq 0x2004.  The number
// of RVC nops before 0x2000 is 3,5,7,...,17 halfwords (odd offsets change the
// queue fill phase; q grows from q2/q3 up to q4).
// Self-check: s1 == 10 (training + 8 misfetch phases + extra post entry), a0=0.
#include "riscv_macros.h"

    .equ OV,    0x2000
    .equ PRE,   0x1FFA
    .equ NTB,   0x3000

    .option norvc
    .text
    .globl main
main:
    li   s0, 1                   // A (c.bnez s0) must be taken
    li   s1, 0
    li   s2, 1                   // T (beq s2,x0,-512) is architecturally NOT taken
    la   t0, OV+2
    jalr x0, t0, 0               // enter A at 0x2002 (high half) -> trains BTB/BHT

    .section .pre, "ax"
    .org 0
    .option rvc
pre_sled:
    .rept 32
    c.nop
    .endr
    .option norvc

    .section .ov, "ax"
    .org 0
    .word 0xE00900E3             // 0x2000: T = RVI branch; 0x2002 = A = c.bnez s0,+2

    .section .post, "ax"
    .org 0
post_entry:                      // 0x2004: A target and T's misfetch sequential PC
    addi s1, s1, 1
    li   t0, 1
    beq  s1, t0, ntb_path        // after training A -> set BHT[0]=NT
    li   t0, 10
    beq  s1, t0, pass            // 8 misfetch phases done
    addi t0, s1, -2              // phase p = s1-2 (0..7), pre target = 0x1FFA-4p
    slli t0, t0, 2
    li   t1, PRE
    sub  t0, t1, t0
    jr   t0
ntb_path:
    j    NTB
pass:
    li   t0, 1
    bne  s0, t0, fail
    li   a0, 0
    j    done
fail:
    li   a0, 1
done:
    j    SIM_EXIT

    .section .ntb, "ax"
    .org 0
ntb_site:                        // 0x3000: BHT index 0, not-taken branch -> BHT[0]=NT
    beq  s1, x0, ntb_bad
    j    post_entry
ntb_bad:
    li   a0, 3
    j    SIM_EXIT
