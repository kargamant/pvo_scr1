// bpu_trap_csr.S - unimplemented CSR access: illegal-instruction exception through
// the CSR decode path (csr2exu_rw_exc_i) and the EXU illegal-instruction trap value.
// Reads CSR 0xFFF (no such CSR): mcause must be 2 (illegal instruction) and mepc the
// trapping instruction. Single trap; handle_trap verifies and exits (L2 full-trap and
// core UVM trap-tail compatible).
#include "riscv_macros.h"
    .option norvc
    .text
    .globl main
    .globl handle_trap
main:
    .balign 4
trap_site:
    csrr t0, 0xFFF
    li   a0, 2
    j    SIM_EXIT
    .balign 4
handle_trap:
    li   t0, 2
    bne  a0, t0, trap_fail
    la   t1, trap_site
    bne  a1, t1, trap_fail
    li   a0, 0
    j    SIM_EXIT
trap_fail:
    li   a0, 1
    j    SIM_EXIT
