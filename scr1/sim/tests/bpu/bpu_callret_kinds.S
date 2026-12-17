// bpu_callret_kinds.S - directed call/return kind x depth matrix + high-half RVC
// control transfers + IBTB class/alias coverage (CG-05, CG-01/02/03/13, CG-07).
//
// Part 1: six 5-deep call towers. Chain c at depth d uses call kind (c+d)%6
//   (jal_x1, jal_x5, jalr_x1, jalr_x5, c.jal, c.jalr) and return kind (c+d)%4
//   (jalr x1, jalr x5, c.jr x1, c.jr x5). This covers every call_kind x depth and
//   ret_kind x depth combination (RAS depth_before 0..4).
// Part 2: RVC c.jal / c.jr / c.jalr placed in the HIGH halfword of a word and
//   entered via a jump to pc+2 (entered_high=1), plus c.jr x6 (non-return
//   indirect_cjr) and c.jalr executed twice (IBTB hit/miss for indirect_cjalr).
// Part 3: four indirect jalr sites with the same IBTB index (pc[6:1]==0), different
//   tags -> cp_ibtb_index_alias a3_4.
// Self-check: a0 == 0; s2 counts tower entries, s3/s4/s5 check the extra paths.
#include "riscv_macros.h"

    .option norvc
    .text
    .globl main
main:
    li   s2, 0
    li   s3, 0
    li   s4, 0
    li   s5, 0
    li   s6, 0
    // Drain the RAS entry pushed by crt's "call main" (if any) without leaving main:
    // ret to a local label pops it, so the tower starts at RAS depth 0.
    la   x1, tower_begin
    .option push
    .option norvc
    jalr x0, x1, 0
    .option pop
tower_begin:

    // chain 0: call to F_0_0 with jal_x1

    .option push
    .option norvc
    jal  x1, F_0_0
    .option pop

    // chain 1: call to F_1_0 with jal_x5

    .option push
    .option norvc
    jal  x5, F_1_0
    .option pop

    // chain 2: call to F_2_0 with jalr_x1

    la   x6, F_2_0
    .option push
    .option norvc
    jalr x1, x6, 0
    .option pop

    // chain 3: call to F_3_0 with jalr_x5

    la   x6, F_3_0
    .option push
    .option norvc
    jalr x5, x6, 0
    .option pop

    // chain 4: call to F_4_0 with cjal

    .option push
    .option rvc
    c.jal F_4_0
    .option pop

    // chain 5: call to F_5_0 with cjalr

    la   x6, F_5_0
    .option push
    .option rvc
    c.jalr x6
    .option pop
    j    part2_begin


// ---- chain 0, level 0: incoming link x1, ret jalr_x1
F_0_0:
    addi sp, sp, -16
    sw   x1, 12(sp)
    addi s2, s2, 1
    .option push
    .option norvc
    jal  x5, F_0_1
    .option pop

    lw   x1, 12(sp)
    addi sp, sp, 16
    .option push
    .option norvc
    jalr x0, x1, 0
    .option pop


// ---- chain 0, level 1: incoming link x5, ret jalr_x5
F_0_1:
    addi sp, sp, -16
    sw   x5, 12(sp)
    addi s2, s2, 1
    la   x6, F_0_2
    .option push
    .option norvc
    jalr x1, x6, 0
    .option pop

    lw   x5, 12(sp)
    addi sp, sp, 16
    .option push
    .option norvc
    jalr x0, x5, 0
    .option pop


// ---- chain 0, level 2: incoming link x1, ret cjr_x1
F_0_2:
    addi sp, sp, -16
    sw   x1, 12(sp)
    addi s2, s2, 1
    la   x6, F_0_3
    .option push
    .option norvc
    jalr x5, x6, 0
    .option pop

    lw   x1, 12(sp)
    addi sp, sp, 16
    .option push
    .option rvc
    c.jr x1
    .option pop


// ---- chain 0, level 3: incoming link x5, ret cjr_x5
F_0_3:
    addi sp, sp, -16
    sw   x5, 12(sp)
    addi s2, s2, 1
    .option push
    .option rvc
    c.jal F_0_4
    .option pop

    lw   x5, 12(sp)
    addi sp, sp, 16
    .option push
    .option rvc
    c.jr x5
    .option pop


// ---- chain 0, level 4: incoming link x1, ret jalr_x1
F_0_4:
    addi sp, sp, -16
    sw   x1, 12(sp)
    addi s2, s2, 1
    lw   x1, 12(sp)
    addi sp, sp, 16
    .option push
    .option norvc
    jalr x0, x1, 0
    .option pop


// ---- chain 1, level 0: incoming link x5, ret jalr_x5
F_1_0:
    addi sp, sp, -16
    sw   x5, 12(sp)
    addi s2, s2, 1
    la   x6, F_1_1
    .option push
    .option norvc
    jalr x1, x6, 0
    .option pop

    lw   x5, 12(sp)
    addi sp, sp, 16
    .option push
    .option norvc
    jalr x0, x5, 0
    .option pop


// ---- chain 1, level 1: incoming link x1, ret cjr_x1
F_1_1:
    addi sp, sp, -16
    sw   x1, 12(sp)
    addi s2, s2, 1
    la   x6, F_1_2
    .option push
    .option norvc
    jalr x5, x6, 0
    .option pop

    lw   x1, 12(sp)
    addi sp, sp, 16
    .option push
    .option rvc
    c.jr x1
    .option pop


// ---- chain 1, level 2: incoming link x5, ret cjr_x5
F_1_2:
    addi sp, sp, -16
    sw   x5, 12(sp)
    addi s2, s2, 1
    .option push
    .option rvc
    c.jal F_1_3
    .option pop

    lw   x5, 12(sp)
    addi sp, sp, 16
    .option push
    .option rvc
    c.jr x5
    .option pop


// ---- chain 1, level 3: incoming link x1, ret jalr_x1
F_1_3:
    addi sp, sp, -16
    sw   x1, 12(sp)
    addi s2, s2, 1
    la   x6, F_1_4
    .option push
    .option rvc
    c.jalr x6
    .option pop

    lw   x1, 12(sp)
    addi sp, sp, 16
    .option push
    .option norvc
    jalr x0, x1, 0
    .option pop


// ---- chain 1, level 4: incoming link x1, ret jalr_x5
F_1_4:
    addi sp, sp, -16
    sw   x1, 12(sp)
    addi s2, s2, 1
    lw   x5, 12(sp)
    addi sp, sp, 16
    .option push
    .option norvc
    jalr x0, x5, 0
    .option pop


// ---- chain 2, level 0: incoming link x1, ret cjr_x1
F_2_0:
    addi sp, sp, -16
    sw   x1, 12(sp)
    addi s2, s2, 1
    la   x6, F_2_1
    .option push
    .option norvc
    jalr x5, x6, 0
    .option pop

    lw   x1, 12(sp)
    addi sp, sp, 16
    .option push
    .option rvc
    c.jr x1
    .option pop


// ---- chain 2, level 1: incoming link x5, ret cjr_x5
F_2_1:
    addi sp, sp, -16
    sw   x5, 12(sp)
    addi s2, s2, 1
    .option push
    .option rvc
    c.jal F_2_2
    .option pop

    lw   x5, 12(sp)
    addi sp, sp, 16
    .option push
    .option rvc
    c.jr x5
    .option pop


// ---- chain 2, level 2: incoming link x1, ret jalr_x1
F_2_2:
    addi sp, sp, -16
    sw   x1, 12(sp)
    addi s2, s2, 1
    la   x6, F_2_3
    .option push
    .option rvc
    c.jalr x6
    .option pop

    lw   x1, 12(sp)
    addi sp, sp, 16
    .option push
    .option norvc
    jalr x0, x1, 0
    .option pop


// ---- chain 2, level 3: incoming link x1, ret jalr_x5
F_2_3:
    addi sp, sp, -16
    sw   x1, 12(sp)
    addi s2, s2, 1
    .option push
    .option norvc
    jal  x1, F_2_4
    .option pop

    lw   x5, 12(sp)
    addi sp, sp, 16
    .option push
    .option norvc
    jalr x0, x5, 0
    .option pop


// ---- chain 2, level 4: incoming link x1, ret cjr_x1
F_2_4:
    addi sp, sp, -16
    sw   x1, 12(sp)
    addi s2, s2, 1
    lw   x1, 12(sp)
    addi sp, sp, 16
    .option push
    .option rvc
    c.jr x1
    .option pop


// ---- chain 3, level 0: incoming link x5, ret cjr_x5
F_3_0:
    addi sp, sp, -16
    sw   x5, 12(sp)
    addi s2, s2, 1
    .option push
    .option rvc
    c.jal F_3_1
    .option pop

    lw   x5, 12(sp)
    addi sp, sp, 16
    .option push
    .option rvc
    c.jr x5
    .option pop


// ---- chain 3, level 1: incoming link x1, ret jalr_x1
F_3_1:
    addi sp, sp, -16
    sw   x1, 12(sp)
    addi s2, s2, 1
    la   x6, F_3_2
    .option push
    .option rvc
    c.jalr x6
    .option pop

    lw   x1, 12(sp)
    addi sp, sp, 16
    .option push
    .option norvc
    jalr x0, x1, 0
    .option pop


// ---- chain 3, level 2: incoming link x1, ret jalr_x5
F_3_2:
    addi sp, sp, -16
    sw   x1, 12(sp)
    addi s2, s2, 1
    .option push
    .option norvc
    jal  x1, F_3_3
    .option pop

    lw   x5, 12(sp)
    addi sp, sp, 16
    .option push
    .option norvc
    jalr x0, x5, 0
    .option pop


// ---- chain 3, level 3: incoming link x1, ret cjr_x1
F_3_3:
    addi sp, sp, -16
    sw   x1, 12(sp)
    addi s2, s2, 1
    .option push
    .option norvc
    jal  x5, F_3_4
    .option pop

    lw   x1, 12(sp)
    addi sp, sp, 16
    .option push
    .option rvc
    c.jr x1
    .option pop


// ---- chain 3, level 4: incoming link x5, ret cjr_x5
F_3_4:
    addi sp, sp, -16
    sw   x5, 12(sp)
    addi s2, s2, 1
    lw   x5, 12(sp)
    addi sp, sp, 16
    .option push
    .option rvc
    c.jr x5
    .option pop


// ---- chain 4, level 0: incoming link x1, ret jalr_x1
F_4_0:
    addi sp, sp, -16
    sw   x1, 12(sp)
    addi s2, s2, 1
    la   x6, F_4_1
    .option push
    .option rvc
    c.jalr x6
    .option pop

    lw   x1, 12(sp)
    addi sp, sp, 16
    .option push
    .option norvc
    jalr x0, x1, 0
    .option pop


// ---- chain 4, level 1: incoming link x1, ret jalr_x5
F_4_1:
    addi sp, sp, -16
    sw   x1, 12(sp)
    addi s2, s2, 1
    .option push
    .option norvc
    jal  x1, F_4_2
    .option pop

    lw   x5, 12(sp)
    addi sp, sp, 16
    .option push
    .option norvc
    jalr x0, x5, 0
    .option pop


// ---- chain 4, level 2: incoming link x1, ret cjr_x1
F_4_2:
    addi sp, sp, -16
    sw   x1, 12(sp)
    addi s2, s2, 1
    .option push
    .option norvc
    jal  x5, F_4_3
    .option pop

    lw   x1, 12(sp)
    addi sp, sp, 16
    .option push
    .option rvc
    c.jr x1
    .option pop


// ---- chain 4, level 3: incoming link x5, ret cjr_x5
F_4_3:
    addi sp, sp, -16
    sw   x5, 12(sp)
    addi s2, s2, 1
    la   x6, F_4_4
    .option push
    .option norvc
    jalr x1, x6, 0
    .option pop

    lw   x5, 12(sp)
    addi sp, sp, 16
    .option push
    .option rvc
    c.jr x5
    .option pop


// ---- chain 4, level 4: incoming link x1, ret jalr_x1
F_4_4:
    addi sp, sp, -16
    sw   x1, 12(sp)
    addi s2, s2, 1
    lw   x1, 12(sp)
    addi sp, sp, 16
    .option push
    .option norvc
    jalr x0, x1, 0
    .option pop


// ---- chain 5, level 0: incoming link x1, ret jalr_x5
F_5_0:
    addi sp, sp, -16
    sw   x1, 12(sp)
    addi s2, s2, 1
    .option push
    .option norvc
    jal  x1, F_5_1
    .option pop

    lw   x5, 12(sp)
    addi sp, sp, 16
    .option push
    .option norvc
    jalr x0, x5, 0
    .option pop


// ---- chain 5, level 1: incoming link x1, ret cjr_x1
F_5_1:
    addi sp, sp, -16
    sw   x1, 12(sp)
    addi s2, s2, 1
    .option push
    .option norvc
    jal  x5, F_5_2
    .option pop

    lw   x1, 12(sp)
    addi sp, sp, 16
    .option push
    .option rvc
    c.jr x1
    .option pop


// ---- chain 5, level 2: incoming link x5, ret cjr_x5
F_5_2:
    addi sp, sp, -16
    sw   x5, 12(sp)
    addi s2, s2, 1
    la   x6, F_5_3
    .option push
    .option norvc
    jalr x1, x6, 0
    .option pop

    lw   x5, 12(sp)
    addi sp, sp, 16
    .option push
    .option rvc
    c.jr x5
    .option pop


// ---- chain 5, level 3: incoming link x1, ret jalr_x1
F_5_3:
    addi sp, sp, -16
    sw   x1, 12(sp)
    addi s2, s2, 1
    la   x6, F_5_4
    .option push
    .option norvc
    jalr x5, x6, 0
    .option pop

    lw   x1, 12(sp)
    addi sp, sp, 16
    .option push
    .option norvc
    jalr x0, x1, 0
    .option pop


// ---- chain 5, level 4: incoming link x5, ret jalr_x5
F_5_4:
    addi sp, sp, -16
    sw   x5, 12(sp)
    addi s2, s2, 1
    lw   x5, 12(sp)
    addi sp, sp, 16
    .option push
    .option norvc
    jalr x0, x5, 0
    .option pop


part2_begin:
// ================= Part 2: high-half RVC control transfers =================
    // c.jal in the high halfword: entered via jump to word+2, link = word+4
    la   x6, hh_word1+2
    .option push
    .option norvc
    jalr x0, x6, 0
    .option pop
    .balign 4
hh_word1:
    .option push
    .option rvc
    c.nop
    .option pop
    .option push
    .option rvc
    c.jal hh_fn1
    .option pop
hh_after1:
    // c.jr x1 in the high halfword: jump to word+2; x1 points to continuation
    la   x1, hh_after2
    la   x6, hh_word2+2
    .option push
    .option norvc
    jalr x0, x6, 0
    .option pop
    .balign 4
hh_word2:
    .option push
    .option rvc
    c.nop
    .option pop
    .option push
    .option rvc
    c.jr x1
    .option pop
hh_after2:
    // c.jalr x6 in the high halfword: x6 = target, link x1 = word+4
    la   x6, hh_fn2
    la   x7, hh_word3+2
    .option push
    .option norvc
    jalr x0, x7, 0
    .option pop
    .balign 4
hh_word3:
    .option push
    .option rvc
    c.nop
    .option pop
    .option push
    .option rvc
    c.jalr x6
    .option pop
hh_after3:
    // c.jalr executed twice at the SAME pc -> IBTB miss then hit (indirect_cjalr)
    la   x6, hh_fn3
    li   s6, 0
cjalr_site:
    .option push
    .option rvc
    c.jalr x6
    .option pop
    addi s6, s6, 1
    li   t0, 2
    bne  s6, t0, cjalr_site
    // c.jr x6 (non-return indirect_cjr) executed twice -> IBTB miss then hit
    la   x6, cjr_dst
cjr_site:
    .option push
    .option rvc
    c.jr x6
    .option pop
cjr_dst:
    addi s4, s4, 1
    li   t0, 2
    bne  s4, t0, cjr_site

    // ================= Part 3: IBTB index alias a3_4 =================
    // Four indirect jalr sites at pc[6:0]==0 (same IBTB index 0, different tags).
    la   x6, ib0_cont
    j    ib0
    .balign 128
ib0:
    jalr x0, x6, 0
ib0_cont:
    addi s5, s5, 1
    la   x6, ib1_cont
    j    ib1
    .balign 128
ib1:
    jalr x0, x6, 0
ib1_cont:
    addi s5, s5, 1
    la   x6, ib2_cont
    j    ib2
    .balign 128
ib2:
    jalr x0, x6, 0
ib2_cont:
    addi s5, s5, 1
    la   x6, ib3_cont
    j    ib3
    .balign 128
ib3:
    jalr x0, x6, 0
ib3_cont:
    addi s5, s5, 1

    // ================= self-check =================
    li   t0, 30
    bne  s2, t0, fail
    li   t0, 4
    bne  s3, t0, fail
    li   t0, 2
    bne  s4, t0, fail
    li   t0, 4
    bne  s5, t0, fail
    li   a0, 0
    j    done
fail:
    li   a0, 1
done:
    j    SIM_EXIT

    .balign 4
hh_fn1:
    addi s3, s3, 1
    .option push
    .option rvc
    c.jr x1
    .option pop
hh_fn2:
    addi s3, s3, 1
    .option push
    .option rvc
    c.jr x1
    .option pop
hh_fn3:
    addi s3, s3, 1
    .option push
    .option rvc
    c.jr x1
    .option pop

