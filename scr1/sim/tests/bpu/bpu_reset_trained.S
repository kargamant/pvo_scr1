// bpu_reset_trained.S - mid-run reset with trained (not steered) predictor state (CG-11).
// A single taken branch trains BHT/BTB, then a long NOP slide executes with no
// further BTB hit/steer. The TB injects +MID_RESET_AT_CYCLE=<n> during the slide;
// at assertion state_before=trained, stage=mid, reset_kind=warm. The program then
// re-runs from the reset vector and exits with a0=0.
#include "riscv_macros.h"
    .option norvc
    .text
    .globl main
main:
    beq  x0, x0, 1f
1:
    .rept 480
    nop
    .endr
    li   a0, 0
    j    SIM_EXIT
