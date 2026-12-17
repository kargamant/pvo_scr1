// bpu_print.S - checks the simulation console path: store 'A' to SCR1_SIM_PRINT_ADDR.
#include "riscv_macros.h"

    .text
    .globl main
main:
    li   t0, 0xF0000000
    li   t1, 'A'
    sb   t1, 0(t0)
    li   t1, '\n'
    sb   t1, 0(t0)
    li   a0, 0
    ret
