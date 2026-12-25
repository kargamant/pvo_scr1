// bpu_ras_early_trained.S - CG-11 x_stage_before: early x trained (T-3).
//
// The RAS is pushed on head-consume (ras_push = ras_is_call & bp_instr_consumed
// & ~exu2ifu_pc_new_req_i, scr1_pipe_ifu.sv:1305), BEFORE retire updates the
// reference model's RAS.  With the normal crt0 the first `call main` happens
// after ~40 retired instructions, so a reset can never see state_before=trained
// at n_instret==0.  Here the first instruction at the reset vector 0x200 is
// `call body`: the IBTB/RAS check sees a push at head-consume while n_instret
// is still 0.  A mid-run reset injected in the head-consume -> retire window
// (+MID_RESET_AT_CYCLE) then samples stage_before=early, state_before=trained,
// reset_kind=warm (first reset was POR).  After reset release the program
// re-runs from 0x200 and exits with a0==0.
//
// Link layout: bpu_ras_early_trained.ld puts .nocrt at 0x200 and moves crt.S
// out of the way (its code is never executed); the reset vector is 0x200
// (scr1_arch_description.svh:217).  No crt0 code runs before the call.
#include "riscv_macros.h"

    .option norvc
    .section .nocrt,"ax"
    .globl reset_entry
reset_entry:                    // 0x200: reset vector, first instruction is a call
    call body                   // RAS push at head-consume (before retire)
    j    SIM_EXIT               // return address 0x204 (unused: body jumps to SIM_EXIT)
body:
    li   a0, 0
    j    SIM_EXIT

// crt.S (linked at 0x500, never executed) references `main`; provide it so the
// link succeeds. It is not reachable from the reset entry at 0x200.
    .text
    .globl main
main:
    j    SIM_EXIT
