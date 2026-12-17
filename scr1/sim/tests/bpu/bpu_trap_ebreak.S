// bpu_trap_ebreak.S - breakpoint exception (CG-12 ebreak) (CG-12)
#include "riscv_macros.h"
    .option norvc
    .text
    .globl main
    .globl handle_trap

main:
    .balign 4
trap_site:
    ebreak
    // must not be reached: handle_trap exits via SIM_EXIT
    li   a0, 2
    j    SIM_EXIT

    .balign 4
handle_trap:
    // a0 = mcause, a1 = mepc (from crt trap_entry)
    li   t0, 3
    bne  a0, t0, trap_fail
    la   t1, trap_site
    bne  a1, t1, trap_fail

    li   a0, 0
    j    SIM_EXIT
trap_fail:
    li   a0, 1
    j    SIM_EXIT
