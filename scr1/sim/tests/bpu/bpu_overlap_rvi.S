// bpu_overlap_rvi.S - CG-03 x_btb_action_class: BTB update by cond_rvi / jal / call.
//
// A word at 0x2000 (and copies at 0x2100/0x2200) holds two overlapping RVI
// instructions at halfword-aligned PCs base and base+2 (the same overlap trick
// as bpu_misfetch): the low/high halves decode as different control transfers
// sharing the same BTB idx/tag (pc[9:2], pc[31:10]) but different safe/
// bht_index/target, so both retire taken and perform BTB update for the same
// entry.  The pair sections exercise cond RVI branch, JAL, and call (jal x1)
// updates.  Checked by strict L2 lock-step (full-trap + 1 MiB memory) and core
// UVM scoreboard; self-check = architectural stream identical to ISS.
#include "riscv_macros.h"
    .option norvc
    .text
    .globl main
main:
    li   x6, 0
    li   x14, 0
    li   x30, 0
    li   t0, 0x2000
    jalr x0, t0, 0
    j    SIM_EXIT
.section .pair_cond_rvi,"ax"
  .word 0x00630463  /* 0x2000 */
  .word 0x00010403  /* 0x2004 */
  .word 0xffbff06f  /* 0x2008 */
  .word 0x00000013  /* 0x200c */
  .word 0x00000013  /* 0x2010 */
  .word 0x00000013  /* 0x2014 */
  .word 0x00000013  /* 0x2018 */
  .word 0x00000013  /* 0x201c */
  .word 0x00000013  /* 0x2020 */
  .word 0x00000013  /* 0x2024 */
  .word 0x00000013  /* 0x2028 */
  .word 0x00000013  /* 0x202c */
  .word 0x00000013  /* 0x2030 */
  .word 0x00000013  /* 0x2034 */
  .word 0x00000013  /* 0x2038 */
  .word 0x00000013  /* 0x203c */
  .word 0x00010001  /* 0x2040 */
  .word 0x0bc0006f  /* 0x2044 */
  .word 0x00000013  /* 0x2048 */

.section .pair_jal,"ax"
  .word 0x006f0463  /* 0x2100 */
  .word 0x00010400  /* 0x2104 */
  .word 0xffbff06f  /* 0x2108 */
  .word 0x00000013  /* 0x210c */
  .word 0x00000013  /* 0x2110 */
  .word 0x00000013  /* 0x2114 */
  .word 0x00000013  /* 0x2118 */
  .word 0x00000013  /* 0x211c */
  .word 0x00000013  /* 0x2120 */
  .word 0x00000013  /* 0x2124 */
  .word 0x00000013  /* 0x2128 */
  .word 0x00000013  /* 0x212c */
  .word 0x00000013  /* 0x2130 */
  .word 0x00000013  /* 0x2134 */
  .word 0x00000013  /* 0x2138 */
  .word 0x00000013  /* 0x213c */
  .word 0x00010001  /* 0x2140 */
  .word 0x0bc0006f  /* 0x2144 */
  .word 0x00000013  /* 0x2148 */

.section .pair_call,"ax"
  .word 0x02ef0063  /* 0x2200 */
  .word 0x00010400  /* 0x2204 */
  .word 0x00000013  /* 0x2208 */
  .word 0x00000013  /* 0x220c */
  .word 0x00000013  /* 0x2210 */
  .word 0x00000013  /* 0x2214 */
  .word 0x00000013  /* 0x2218 */
  .word 0x00000013  /* 0x221c */
  .word 0xfe3ff06f  /* 0x2220 */
  .word 0x00000013  /* 0x2224 */
  .word 0x00000013  /* 0x2228 */
  .word 0x00000013  /* 0x222c */
  .word 0x00000013  /* 0x2230 */
  .word 0x00000013  /* 0x2234 */
  .word 0x00000013  /* 0x2238 */
  .word 0x00000013  /* 0x223c */
  .word 0x00010001  /* 0x2240 */
  j    SIM_EXIT             /* 0x2244: was .word 0xeb5fd06f -> SIM_STOP; fixed to SIM_EXIT */
  .word 0x00000013  /* 0x2248 */


