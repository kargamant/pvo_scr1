// bpu_rvclo_odd.S - rvc_low steer with an odd (halfword-aligned) target (BPU-A-035
// directed gap: A035[unaligned]>0).
//
// The low-half compressed branch at `w` (word-aligned, RVC in the low half ->
// rvc_low class) is taken to `odd_tgt` = word+2 (target[1]=1).  First pass trains
// the BTB entry (rvclo=1, target odd) and the BHT.  Returning to `pre_w` makes the
// next fetch of `w` a sequential fetch (pc_new_req=0), so the BTB steer fires with
// btb_rvclo_fetch and btb_target[1]=1: the target word is entered at its high half
// (`entered_high=1`) and A35[unaligned] increments.  Second pass reaches odd_next
// with s0=2 and passes.
// Self-check: s0 == 2, a0 == 0.
#include "riscv_macros.h"

    .option push
    .option rvc
    .text
    .globl main
main:
    li   s0, 0
    li   s1, 1
    la   t0, pre_w
    jalr x0, t0, 0

    .balign 4
pre_w:
    .word 0x00000013             // RVI nop: 4 bytes so w is word-aligned
w:
    c.bnez s1, odd_tgt           // low-half RVC branch, target = word+2 (odd)
    c.nop
    j    fail

    .balign 4
    c.nop
odd_tgt:                         // pc[1] == 1
    c.addi s0, 1
    c.j  odd_next

    .balign 4
odd_next:
    li   t0, 1
    beq  s0, t0, back
    li   t0, 2
    bne  s0, t0, fail
    li   a0, 0
    j    done
back:
    j    pre_w
fail:
    li   a0, 1
done:
    j    SIM_EXIT
    .option pop
