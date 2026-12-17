// bpu_reset_steered.S - mid-run reset with steered predictor state (CG-11).
// A taken conditional loop branch is BTB/BHT-trained and early-steered on its
// subsequent iterations (ever_steered=1). The TB injects +MID_RESET_AT_CYCLE=<n>
// while the loop is running; at assertion state_before=steered, stage=mid,
// reset_kind=warm. The program restarts after reset and exits with a0=0.
#include "riscv_macros.h"
    .option norvc
    .text
    .globl main
main:
    li   s0, 120
loop:
    addi s0, s0, -1
    bnez s0, loop
    li   a0, 0
    j    SIM_EXIT
