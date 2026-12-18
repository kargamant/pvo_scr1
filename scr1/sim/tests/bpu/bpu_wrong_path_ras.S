// bpu_wrong_path_ras.S - wrong-path RAS update (CG-05 cp_wrong_path_update.yes).
//
// One fetch word holds a low-half compressed branch and a high-half compressed call:
//   0xW+0: c.beqz s0, after   (s0==0 -> taken; BTFN forward predicts not-taken on the
//                              first execution -> direction mispredict)
//   0xW+2: c.jal wrong_fn     (high half; call -> RAS push, wrong path)
// The word is fetched as a whole.  The branch is head-consumed first; the c.jal in the
// high half is head-consumed in the next cycle (RAS push, exu_redirect=0 since the
// branch is still in IDU/EXU), and the branch then resolves in EXU and redirects to
// `after`: the pending RAS update is never retired and is observed as a wrong-path
// update.  wrong_fn must not execute (s0 stays 1).
// Self-check: s0 == 1, a0 == 0.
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
