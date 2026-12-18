// bpu_jalr_static.S - static single-target JALR executed twice (CG-03 x_class_mispred
// jalr x none).
//
// `jalr x0, t1, 0` at a single PC with rd=x0 and rs1=t1 (not a link register / not a
// return) is the RVI class `jalr`.  First execution: IBTB miss -> indirect mispredict,
// training the IBTB entry with target j_tgt.  Second execution of the same PC with the
// same target: IBTB hit with the correct target and direction -> mispredict none.
// Self-check: s0 == 2, a0 == 0.
#include "riscv_macros.h"

    .option norvc
    .text
    .globl main
main:
    li   s0, 0
    la   t1, j_tgt
j_site:
    jalr x0, t1, 0               // class jalr; static target; IBTB miss then hit
j_tgt:
    addi s0, s0, 1
    li   t0, 2
    bne  s0, t0, back
    li   a0, 0
    j    done
back:
    j    j_site
fail:
    li   a0, 1
done:
    j    SIM_EXIT
