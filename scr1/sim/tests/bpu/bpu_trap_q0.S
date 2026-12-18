// bpu_trap_q0.S - trap redirect with empty IFU queue (CG-06 x_reason_occ trap x q0).
// An illegal word whose opcode/funct3/imm look like a backward B-type branch is
// predicted taken by BTFN (instr_b, imm sign=1): on head consumption the IFU takes
// a predictor redirect and flushes the queue; the next cycle the EXU raises the
// illegal-instruction trap while q_ocpd_h=0.  The handler verifies mcause==2 and
// mepc==ill_site, advances mepc to ill_cont and returns.
// Self-check: s0 == 1, a0 == 0.
#include "riscv_macros.h"

    .text
    .globl main
    .globl handle_trap
main:
    li   s0, 0
    .option norvc
    .balign 4
ill_site:
    .word 0xFF002CE3              // opcode BRANCH, funct3=010 (illegal), imm=-8
    nop
ill_cont:
    addi s0, s0, 1
    li   t0, 1
    bne  s0, t0, fail
    li   a0, 0
    j    done
fail:
    li   a0, 1
done:
    j    SIM_EXIT

    .balign 4
handle_trap:
    li   t0, 2                    // mcause = illegal instruction
    bne  a0, t0, h_fail
    la   t0, ill_site
    bne  a1, t0, h_fail
    la   t0, ill_cont
    csrw mepc, t0
    ret
h_fail:
    li   a0, 9
    j    done
