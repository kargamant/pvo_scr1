// bpu_entered_high.S - profile: entering a fetch word on its HIGH half.
// Phase 1 falls into the word from the low half and takes the compressed branch, which
// trains the BTB for that word (rvc_low, taken, target = phase2).
// Phase 2 jumps back into the SAME word at its high half: with the entered_high gate the
// rvclo steer must be suppressed, so the high-half instruction runs and control reaches
// the check. Without the gate the core steers to the trained target and re-enters phase2
// (s2 > 1) - either an explicit failure or a watchdog timeout.
#include "riscv_macros.h"

    .text
    .globl main
    .option push
    .option rvc

main:
    li   s0, 0                  // high-half side effect: must end at 31
    li   s1, 1                  // keeps the low-half branch taken
    li   s2, 0                  // how many times phase2 was entered: must stay 1

    .balign 4
w:  c.bnez s1, phase2           // LOW half: taken in phase 1, trains the BTB entry
    c.addi s0, 31               // HIGH half: the phase-2 entry point
    j    check

phase2:
    c.addi s2, 1
    la   t0, w+2
    jalr x0, t0, 0              // re-enter the word at its high half

check:
    li   t3, 1
    bne  s2, t3, fail
    li   t3, 31
    bne  s0, t3, fail
    li   a0, 0
    j    done
fail:
    li   a0, 1
done:
    ret
    .option pop
