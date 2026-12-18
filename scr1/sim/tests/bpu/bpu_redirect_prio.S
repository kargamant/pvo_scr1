// bpu_redirect_prio.S - EXU redirect vs simultaneous BPU intent (CG-06 x_reason_prio
// exu_and_bpu for exu_ret/trap/flush) and trap at PC+2 (CG-06 x_reason_pcoff
// trap x p2).
//
// 1) flush: FENCE.I is followed immediately by a JAL (BTFN predicted taken).  When
//    FENCE.I resolves in EXU with the JAL head-consumed and predicted taken, the
//    redirect is attributed to flush with both intents active (exu_and_bpu).
// 2) return: a first return drains crt's RAS entry; a second c.jr executes with an
//    empty RAS (predicted not-taken), is actually taken and mispredicts (return_m).
//    The high half of the same word is a c.j (predicted taken), head-consumed in the
//    redirect cycle -> exu_ret x exu_and_bpu.  The c.j is flushed.
// 3) trap (even): ecall followed immediately by a JAL (predicted taken) -> trap x
//    exu_and_bpu.  The trap handler verifies mcause/mepc, sets mepc to the
//    continuation after the JAL and returns; trap_entry's mret resumes there.
// (The odd-PC trap case is a separate test, bpu_trap_p2.S, because sb_l2 ends the
// reference comparison window at the first reference trap.)
// Self-check: s0 == 3 (flush, return, trap markers), a0 == 0.
#include "riscv_macros.h"

    .option push
    .option rvc
    .text
    .globl main
    .globl handle_trap
main:
    li   s0, 0

    // ---- 1) flush + predicted-taken head ----
    fence.i
    j    flush_cont
    li   a0, 2
    j    done
flush_cont:
    addi s0, s0, 1

    // ---- 2) mispredicting return with empty RAS + predicted-taken head ----
    la   x1, drain_target
    jalr x0, x1, 0               // ret class: pops crt's RAS entry; RAS predicts crt ret
drain_target:
    la   x1, after_ret
    .balign 4
    c.jr x1                      // return with empty RAS: predicted NT, actual taken
    c.j  ret_fail                // high half of the same word: predicted-taken head
after_ret:
    addi s0, s0, 1

    // ---- 3) trap at aligned PC + predicted-taken head ----
    .balign 4
trap1_site:
    ecall
    j    trap1_wrong
trap1_cont:
    addi s0, s0, 1

    li   t0, 3
    bne  s0, t0, fail
    li   a0, 0
    j    done

trap1_wrong:
    li   a0, 3
    j    done
ret_fail:
    li   a0, 5
    j    done
fail:
    li   a0, 1
done:
    j    SIM_EXIT

    .balign 4
handle_trap:
    li   t0, 11                  // mcause = ecall from M-mode
    bne  a0, t0, trap_fail
    la   t1, trap1_site
    beq  a1, t1, trap1_done
    j    trap_fail
trap1_done:
    la   t1, trap1_cont
    csrw mepc, t1
    ret
trap_fail:
    li   a0, 6
    j    done
    .option pop
