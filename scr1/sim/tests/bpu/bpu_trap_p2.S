// bpu_trap_p2.S - exception taken at PC+2 (CG-06 x_reason_pcoff trap x p2).
//
// An ECALL is placed in the high halfword of a fetch word (after a c.nop), so the
// trapping instruction's PC has bit1=1 (exu_pc[1]=1 -> cp_pc_offset p2) while the
// exception vector mtvec=0x1C0 is word-aligned.  handle_trap verifies mcause/mepc,
// advances mepc to an aligned continuation and returns; trap_entry restores state and
// mret resumes at the continuation.
// Self-check: s0 == 1, a0 == 0.
#include "riscv_macros.h"

    .option push
    .option rvc
    .text
    .globl main
    .globl handle_trap
main:
    li   s0, 0
    .balign 4
    c.nop
trap_site:
    ecall                         // PC = word + 2 (bit1 = 1)
    c.nop
    j    trap_wrong
trap_cont:
    addi s0, s0, 1
    li   t0, 1
    bne  s0, t0, fail
    li   a0, 0
    j    done
trap_wrong:
    li   a0, 3
    j    done
fail:
    li   a0, 1
done:
    j    SIM_EXIT

    .balign 4
handle_trap:
    li   t0, 11                  // mcause = ecall from M-mode
    bne  a0, t0, trap_fail
    la   t1, trap_site
    bne  a1, t1, trap_fail
    la   t1, trap_cont
    csrw mepc, t1
    ret
trap_fail:
    li   a0, 6
    j    done
    .option pop
