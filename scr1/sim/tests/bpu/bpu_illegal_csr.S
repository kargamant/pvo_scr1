// bpu_illegal_csr.S - directed illegal-CSR exception profile (Q10 coverage closure).
//
// Exercises the CSR-access exception path of scr1_pipe_csr/scr1_pipe_exu that the
// illegal-opcode tests never reach (csr2exu_rw_exc_i):
//   1. csrr t0, 0xFFF            - read of an unimplemented CSR (csr_r_exc)
//   2. csrw 0xFFF, t0            - write of an unimplemented CSR (csr_w_exc)
//   3. csrw mvendorid, t0        - write of a read-only CSR (0xF11, csr_w_exc)
//   4. csrrc t0, 0xFFF, zero     - read of an unimplemented CSR via CSRRC
//   5. csrrw s2, 0xFFF, t0       - CSRRW with rd in x16..x31 (rd_addr[4]=1)
//   6. csrrs t0, 0xFFF, s2       - CSRRS with rs1 in x16..x31 (rs1_addr[4]=1)
// Each must trap with mcause=2 (illegal instruction) and mepc = faulting PC;
// SCR1_MTVAL_ILLEGAL_INSTR_EN is set, so mtval must carry the faulting CSR
// instruction word. A local trap handler checks mcause/mepc/mtval, advances mepc
// by 4 and returns with mret; the program then continues to the next phase and
// finally exits with a0=0.
#include "riscv_macros.h"

    .text
    .option norvc
    .globl main

main:
    la   t0, trap_handler
    csrw mtvec, t0
    li   s2, 0                       // number of handled traps

    // Phase 1: csrr t0, 0xFFF  (csrrs t0, 0xFFF, x0)
    la   s1, site1
    li   s0, 0xFFF022F3
site1:
    .word 0xFFF022F3
    li   t0, 1
    bne  s2, t0, main_fail

    // Phase 2: csrw 0xFFF, t0  (csrrw x0, 0xFFF, t0)
    la   s1, site2
    li   s0, 0xFFF29073
site2:
    .word 0xFFF29073
    li   t0, 2
    bne  s2, t0, main_fail

    // Phase 3: csrw mvendorid, t0  (csrrw x0, 0xF11, t0; read-only CSR write)
    la   s1, site3
    li   s0, 0xF1129073
site3:
    .word 0xF1129073
    li   t0, 3
    bne  s2, t0, main_fail

    // Phase 4: csrrc t0, 0xFFF, zero  (csrrc t0, 0xFFF, x0)
    la   s1, site4
    li   s0, 0xFFF032F3
site4:
    .word 0xFFF032F3
    li   t0, 4
    bne  s2, t0, main_fail

    // Phase 5: csrrw s2, 0xFFF, t0  (rd=18 -> rd_addr[4]=1; trapping write does
    // not update s2, so the trap counter survives)
    la   s1, site5
    li   s0, 0xFFF29973
site5:
    .word 0xFFF29973
    li   t0, 5
    bne  s2, t0, main_fail

    // Phase 6: csrrs t0, 0xFFF, s2  (rs1=18 -> rs1_addr[4]=1 on the set/write path)
    la   s1, site6
    li   s0, 0xFFF922F3
site6:
    .word 0xFFF922F3
    li   t0, 6
    bne  s2, t0, main_fail

    li   a0, 0
    j    SIM_EXIT

main_fail:
    li   a0, 1
    j    SIM_EXIT

    // Local trap handler: checks mcause=2, mepc/expected(s1), mtval/expected(s0),
    // advances mepc past the 4-byte faulting instruction and returns via mret.
    .balign 64
trap_handler:
    csrr t0, mcause
    li   t1, 2                       // SCR1_EXC_CODE_ILLEGAL_INSTR
    bne  t0, t1, trap_bad
    csrr t0, mepc
    bne  t0, s1, trap_bad
    csrr t0, mtval
    bne  t0, s0, trap_bad
    addi s2, s2, 1
    addi t0, s1, 4
    csrw mepc, t0
    mret

trap_bad:
    li   a0, 7
    j    SIM_EXIT
