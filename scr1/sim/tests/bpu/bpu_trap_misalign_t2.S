// bpu_trap_misalign_t2.S - misaligned load with trap_val[1:0]=2 (CG-12 target_2) (CG-12)
#include "riscv_macros.h"
    .option norvc
    .text
    .globl main
    .globl handle_trap

main:
    .balign 4
trap_site:
    lw   t0, 2(sp)
    // must not be reached: handle_trap exits via SIM_EXIT
    li   a0, 2
    j    SIM_EXIT

    .balign 4
handle_trap:
    // a0 = mcause, a1 = mepc (from crt trap_entry)
    li   t0, 4
    bne  a0, t0, trap_fail
    la   t1, trap_site
    bne  a1, t1, trap_fail
    csrr t2, mtval
    andi t2, t2, 3
    li   t3, 2
    bne  t2, t3, trap_fail
    li   a0, 0
    j    SIM_EXIT
trap_fail:
    li   a0, 1
    j    SIM_EXIT
