// bpu_trap.S - directed trap/exception profile (T-C30).
//
// Takes one synchronous ecall from main. The trap entry (crt.S, mtvec reset value 0x1C0)
// saves state and calls handle_trap with a0=mcause, a1=mepc, a2=sp. The strong
// handle_trap below checks the cause (ecall from M-mode = 11) and that mepc points at
// the ecall instruction, then exits through SIM_EXIT with a0=0. If the trap is taken
// with the wrong cause/EPC, or the ecall does not trap at all, a0 ends non-zero.
#include "riscv_macros.h"

    .text
    .globl main
    .globl handle_trap

main:
    li   s0, 0x5A
trap_site:
    ecall
    // must not be reached: handle_trap exits directly
    li   a0, 2
    j    SIM_EXIT

    .balign 4
handle_trap:
    // a0 = mcause, a1 = mepc (from crt.S trap_entry)
    li   t0, 11                  // SCR1_EXC_CODE_ECALL_M
    bne  a0, t0, trap_fail
    la   t1, trap_site
    bne  a1, t1, trap_fail
    li   a0, 0
    j    SIM_EXIT

trap_fail:
    li   a0, 1
    j    SIM_EXIT
