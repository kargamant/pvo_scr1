/* rv32_iss.h - compact RV32IMC + Zicsr instruction-set model, as a library.
 *
 * Golden semantics, no timing: one rv32_step() executes one instruction and reports it the way
 * the SCR1 RVFI-lite tap does (pc, pc_next, rd_addr, rd_wdata, trap). Memory and the values of
 * non-deterministic CSRs (cycle/time/instret and their m-/h- variants) come from the caller, so
 * the same model serves the stand-alone refmodel tool and OCV reference models.
 *
 * Legacy mode (default after rv32_reset) is the retire-only model used by existing co-sim
 * flows: ecall/ebreak/illegal retire with trap=1 and execution stops; misaligned accesses are
 * performed as unaligned memory operations and CSR reads return 0/counters.
 *
 * Full trap mode (rv32_set_full_traps(s, 1)) models the SCR1 M-mode CSR/trap subset needed by
 * the riscv-tests ISA pretests: mstatus/misa/mie/mtvec/mscratch/mepc/mcause/mtval/mip,
 * mcounten, M-mode counters; exception entry (illegal=2, ebreak=3, load misalign=4, store
 * misalign=6, ecall=11), mepc/mcause/mtval/mstatus updates, direct-mode mtvec redirect, mret,
 * and illegal CSR accesses. Trapping records keep the DUT RVFI convention pc_next=pc+ilen
 * (sequential), with the following step executing at the trap vector / mepc.
 *
 * Portable C99, no dependencies.
 */
#ifndef RV32_ISS_H
#define RV32_ISS_H

#include <stdint.h>

typedef struct {
    /* Little-endian load/store of 1, 2 or 4 bytes; addr need not be aligned. */
    uint32_t (*load)(void *ctx, uint32_t addr, int size);
    void     (*store)(void *ctx, uint32_t addr, int size, uint32_t value);
    /* Optional: value read by a timing CSR (rv32_is_timing_csr) at retire `order`. Return 1 and
     * set *value to supply it; return 0 to use the model's own value. */
    int      (*timing_csr)(void *ctx, uint32_t csr, uint64_t order, uint32_t *value);
    void     *ctx;
} rv32_env_t;

typedef struct {
    uint32_t   x[32];
    uint32_t   pc;
    uint64_t   order;   /* instructions retired so far */
    rv32_env_t env;
    /* Full CSR/trap state (only used when full_traps != 0; see rv32_set_full_traps). */
    int        full_traps;
    uint32_t   csr_mstatus_mie, csr_mstatus_mpie; /* MPP is hardwired to M (0b11) on SCR1 */
    uint32_t   csr_mtvec_base;   /* bits [31:6], bits [5:0] zero */
    uint32_t   csr_mtvec_mode;   /* bit 0 (0=direct, 1=vectored) */
    uint32_t   csr_mie;          /* bits 3, 7, 11 */
    uint32_t   csr_mscratch;
    uint32_t   csr_mepc;         /* bits [31:1], bit 0 zero */
    uint32_t   csr_mcause;       /* bit 31 interrupt, bits [3:0] exception code */
    uint32_t   csr_mtval;
    uint32_t   csr_mcounten;     /* bits 0 and 2 */
    uint32_t   irq_pending;      /* pending bits: MSIP=1<<3, MTIP=1<<7 (MEIP is derived from IPIC) */
    /* Machine timer value visible through the read-only time/timeh CSRs (0xC01/0xC81). */
    uint64_t   mtime;
    /* IPIC model (SCR1_IPIC_EN builds): 16 raw IRQ lines, IPR/IER/IMR/IINVR, IDX, ISVR and
     * the current vector in service (0..15, 16 = void). MEIP = IPIC request output. */
    uint32_t   ipic_lines;
    uint32_t   ipic_lines_prev;
    uint32_t   ipic_ipr, ipic_ier, ipic_imr, ipic_iinvr, ipic_idxr;
    uint32_t   ipic_isvr;
    uint32_t   ipic_cisv;
    /* TDU (SCR1_TDU_EN): 4 mcontrol triggers + icount. M-mode permits dmode=0
     * triggers with action=0 to raise a breakpoint exception (mcause=3). */
    uint32_t   tdu_tselect;
    uint32_t   tdu_tdata2[4];
    uint32_t   tdu_mc_dmode[4], tdu_mc_m[4], tdu_mc_exec[4];
    uint32_t   tdu_mc_load[4], tdu_mc_store[4], tdu_mc_action[4], tdu_mc_hit[4];
    uint32_t   tdu_ic_dmode, tdu_ic_m, tdu_ic_action, tdu_ic_hit;
    uint32_t   tdu_ic_count;
    /* Optional AHB error injection ranges, half-open [lo,hi); lo>=hi = disabled.
     * imem errors raise instruction access fault (cause 1); dmem errors raise load/store
     * access fault (cause 5/7), mirroring the TB model plusargs IMEM_ERR_LO/HI, DMEM_ERR_LO/HI. */
    uint32_t   imem_err_lo, imem_err_hi;
    uint32_t   dmem_err_lo, dmem_err_hi;
} rv32_iss_t;

typedef struct {
    uint64_t order;
    uint32_t pc, pc_next;
    uint32_t rd_addr, rd_wdata;   /* 0/0 when nothing (or x0) is written */
    uint32_t trap;                /* ecall/ebreak or illegal instruction */
    uint32_t insn;                /* executed instruction, 32-bit form (compressed ones expanded) */
    uint32_t timing_csr;          /* 1 if it read a timing CSR (rd_wdata is non-deterministic) */
    /* what else it wrote (as RVFI's rvfi_mem_* / rvfi_csr_*), all 0 when nothing: */
    uint32_t mem_we, mem_wmask;   /* a store; bytes from mem_addr: 0x1 / 0x3 / 0xF */
    uint32_t mem_addr, mem_wdata; /* byte address; data, bytes outside the mask 0 */
    uint32_t csr_we, csr_wcmd;    /* a CSR write (csrrw; csrrs/csrrc with rs1/uimm != 0); 0 write, 1 set, 2 clear */
    uint32_t csr_waddr, csr_wdata;/* the CSR; the operand (rs1's value or uimm) */
} rv32_retire_t;

void rv32_reset(rv32_iss_t *s, const rv32_env_t *env, uint32_t reset_pc);
/* Enable (1) or disable (0) the SCR1 CSR/trap model. Disabled after rv32_reset. */
void rv32_set_full_traps(rv32_iss_t *s, int enable);
/* Configure AHB error injection ranges (half-open [lo,hi); pass lo=hi=0 to disable). */
void rv32_set_mem_err(rv32_iss_t *s, uint32_t imem_lo, uint32_t imem_hi,
                      uint32_t dmem_lo, uint32_t dmem_hi);
/* Set the directly modelled pending interrupt bits (MSIP=1<<3, MTIP=1<<7; other bits
 * ignored). MEIP (1<<11) is derived from the IPIC model and set via rv32_set_irq_lines. */
void rv32_set_irq(rv32_iss_t *s, uint32_t pending);
/* Set the 16 raw external IRQ lines feeding the IPIC (updates IPR/edge/IPR priority). */
void rv32_set_irq_lines(rv32_iss_t *s, uint32_t lines);
/* Set the machine timer value returned by the time/timeh CSRs (0xC01/0xC81). */
void rv32_set_time(rv32_iss_t *s, uint64_t mtime);
void rv32_step(rv32_iss_t *s, rv32_retire_t *r);
int  rv32_is_timing_csr(uint32_t csr);
/* 32-bit equivalent of a 16-bit compressed instruction, 0 if illegal/unsupported. */
uint32_t rv32_rvc_expand(uint16_t c);

#endif /* RV32_ISS_H */
