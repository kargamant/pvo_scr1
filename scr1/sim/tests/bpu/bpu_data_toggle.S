// bpu_data_toggle.S - data/address/CSR/exception toggle coverage for the LSU, CSR
// read datapath and exception channels.
//
//  1. Load/store data patterns (0, all-ones, AAAAAAAA, 55555555, walking-1 and
//     walking-0 over all 32 bits) written with sw and checked with lw; halfword
//     (0000/FFFF/AAAA/5555) and byte (00/FF/AA/55) patterns via sh/sb and
//     lh/lhu/lb/lbu at offsets 0..3 (sets address bits 0 and 1 and sign extension).
//  2. Address-bit sweep: for each bit 2..19 the base address 0x60000 and
//     0x60000^(1<<bit) are written and read back (all inside the 1 MiB memory, so
//     the test is X-free in both Verilator L2 and the 4-state xsim UVM TB).
//  3. CSR read-datapath patterns: mscratch written with 0, all-ones, AAAAAAAA,
//     55555555, walking-1 and walking-0 and read back through csr2exu_r_data_i.
//  4. Timing-free MMIO reads (timer ctrl/div/mtimecmp, SIM IRQ lines) to toggle the
//     high address bits of the LSU address adder operand.
// Self-check: all compares pass, a0 == 0.
#include "riscv_macros.h"

    .text
    .globl main
    .globl handle_trap

main:
    .option norvc
    li   s0, 0x60000            // address-sweep base
    li   s1, 0x90000            // data scratch word
    li   s2, 0x12345678         // address-sweep pattern
    li   s3, 0x88000            // trap log base (count at +0, causes at +0x10)

    /* ---- 1. word data patterns ---- */
    li   t0, 0
    sw   t0, 0(s1)
    lw   t1, 0(s1)
    bne  t1, t0, fail
    li   t0, -1
    sw   t0, 0(s1)
    lw   t1, 0(s1)
    bne  t1, t0, fail
    li   t0, 0xAAAAAAAA
    sw   t0, 0(s1)
    lw   t1, 0(s1)
    bne  t1, t0, fail
    li   t0, 0x55555555
    sw   t0, 0(s1)
    lw   t1, 0(s1)
    bne  t1, t0, fail

    /* walking-1 */
    li   t0, 1
1:  sw   t0, 0(s1)
    lw   t1, 0(s1)
    bne  t1, t0, fail
    slli t0, t0, 1
    bnez t0, 1b
    /* walking-0 */
    li   t2, 1
2:  xori t0, t2, -1
    sw   t0, 0(s1)
    lw   t1, 0(s1)
    bne  t1, t0, fail
    slli t2, t2, 1
    bnez t2, 2b

    /* halfword patterns at offsets 0 and 2 (sh/lh/lhu) */
    li   t0, 0xFFFF
    sh   t0, 0(s1)
    lh   t1, 0(s1)
    li   t2, -1
    bne  t1, t2, fail
    lhu  t1, 0(s1)
    li   t2, 0xFFFF
    bne  t1, t2, fail
    li   t0, 0xAAAA
    sh   t0, 2(s1)
    lh   t1, 2(s1)
    li   t2, -21846
    bne  t1, t2, fail
    lhu  t1, 2(s1)
    bne  t1, t0, fail
    li   t0, 0x5555
    sh   t0, 0(s1)
    lhu  t1, 0(s1)
    bne  t1, t0, fail

    /* byte patterns at offsets 0..3 (sb/lb/lbu) */
    li   t0, 0xFF
    sb   t0, 1(s1)
    lb   t1, 1(s1)
    li   t2, -1
    bne  t1, t2, fail
    lbu  t1, 1(s1)
    bne  t1, t0, fail
    li   t0, 0xAA
    sb   t0, 2(s1)
    lbu  t1, 2(s1)
    bne  t1, t0, fail
    li   t0, 0x55
    sb   t0, 3(s1)
    lbu  t1, 3(s1)
    bne  t1, t0, fail
    li   t0, 0x00
    sb   t0, 0(s1)
    lbu  t1, 0(s1)
    bne  t1, t0, fail

    /* ---- 2. address-bit sweep (bits 2..31) ---- */
    li   t2, 4                  // walking mask starting at bit 2
    li   s4, 18                 // bits 2..19 (stay inside 1 MiB)
3:  sw   s2, 0(s0)
    lw   t1, 0(s0)
    bne  t1, s2, fail
    xor  t3, s0, t2             // same base with this bit flipped
    sw   s2, 0(t3)
    lw   t1, 0(t3)
    bne  t1, s2, fail
    slli t2, t2, 1
    addi s4, s4, -1
    bnez s4, 3b

    /* ---- 3. CSR read-datapath patterns on mscratch ---- */
    li   t0, 0
    csrw mscratch, t0
    csrr t1, mscratch
    bne  t1, t0, fail
    li   t0, -1
    csrw mscratch, t0
    csrr t1, mscratch
    bne  t1, t0, fail
    li   t0, 0xAAAAAAAA
    csrw mscratch, t0
    csrr t1, mscratch
    bne  t1, t0, fail
    li   t0, 0x55555555
    csrw mscratch, t0
    csrr t1, mscratch
    bne  t1, t0, fail
    li   t0, 1
4:  csrw mscratch, t0
    csrr t1, mscratch
    bne  t1, t0, fail
    slli t0, t0, 1
    bnez t0, 4b
    li   t2, 1
5:  xori t0, t2, -1
    csrw mscratch, t0
    csrr t1, mscratch
    bne  t1, t0, fail
    slli t2, t2, 1
    bnez t2, 5b

    /* ---- 4. timing-free memory-mapped reads for high address bits ---- */
    li   t0, 0x00490000
    lw   t1, 0(t0)              // timer ctrl (bits 22,19,16)
    lw   t1, 4(t0)              // timer div
    lw   t1, 0x10(t0)           // mtimecmp lo
    lw   t1, 0x14(t0)           // mtimecmp hi
    li   t0, 0xF0000100
    lw   t1, 0(t0)              // external IRQ lines (bits 28..31)
    li   t0, 0xF0000200
    lw   t1, 0(t0)              // software IRQ bit

    li   a0, 0
    j    done
fail:
    li   a0, 1
done:
    j    SIM_EXIT
