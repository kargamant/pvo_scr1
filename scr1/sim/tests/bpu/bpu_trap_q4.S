// bpu_trap_q4.S - trap redirect with full IFU queue (CG-06 x_reason_occ trap x q4).
// A c.ebreak (2-byte breakpoint) is placed in a saturated RVC stream after a taken
// jump: at consumption q_ocpd_h=8; consuming 1 halfword leaves 7 at the EXU trap
// redirect cycle -> ceil(7/2)=4 (q4).  Handler verifies mcause==3 and mepc.
// Self-check: s0 == 1, a0 == 0.
#include "riscv_macros.h"

    .text
    .globl main
    .globl handle_trap
main:
    li   s0, 0
    .option norvc
    j    c_stream
    .option rvc
    .balign 4
c_stream:
    .rept 14
    c.nop
    .endr
cebrk_site:
    c.ebreak
c_cont:
    .option norvc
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
    li   t0, 3                    // mcause = breakpoint
    bne  a0, t0, h_fail
    la   t0, cebrk_site
    bne  a1, t0, h_fail
    la   t0, c_cont
    csrw mepc, t0
    ret
h_fail:
    li   a0, 9
    j    done
