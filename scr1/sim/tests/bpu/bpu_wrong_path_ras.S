// bpu_wrong_path_ras.S - observational test for the RAS wrong-path gate
// (CG-05 cp_wrong_path_update.yes / proposed waiver, see bp_coverage.md).
//
// One fetch word holds a low-half compressed branch and a high-half compressed call:
//   0xW+0: c.beqz s0, after   (s0==0 -> taken; BTFN forward predicts not-taken on the
//                              first execution -> direction mispredict)
//   0xW+2: c.jal wrong_fn     (high half; call on the wrong path)
// The word is fetched as a whole.  The branch is head-consumed first; the c.jal in the
// high half is NOT head-consumed while the branch's EXU redirect is pending, because
// ras_push/ras_pop are gated by ~exu2ifu_pc_new_req_i (and a consumed call/return is
// itself in EXU on the next cycle and either retires or redirects before any pending
// RAS update could be observed as wrong-path).  Actual run: RAS events = 1 (only crt's
// `call main`), A020[call=1 ret=0], cp_wrong_path_update.yes hit=0.  Thus this test
// checks that wrong_fn does not execute and that the gate suppresses the speculative
// high-half push; it is not expected to produce a wrong-path RAS update.
// Self-check: s0 == 1 (wrong_fn not executed), a0 == 0.
#include "riscv_macros.h"

    .option push
    .option rvc
    .text
    .globl main
main:
    li   s0, 0
    .balign 4
    c.beqz s0, after             // low half: taken (s0==0), BTFN forward NT -> mispredict
    c.jal wrong_fn               // high half: call on the wrong path (RAS push)
after:
    addi s0, s0, 1
    li   t0, 1
    bne  s0, t0, fail
    li   a0, 0
    j    done
wrong_fn:
    addi s0, s0, 10
    ret
fail:
    li   a0, 1
done:
    j    SIM_EXIT
    .option pop
