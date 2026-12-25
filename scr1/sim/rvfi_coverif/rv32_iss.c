/* rv32_iss.c - compact RV32IMC + Zicsr instruction-set model (see rv32_iss.h).
 *
 * The decoder/executor is the one validated against SCR1 in simulation (hello, dhrystone,
 * rv32im and rv32imc) and on silicon; refmodel.c is a thin command-line front end over it.
 *
 * rv32_set_full_traps() adds the SCR1 M-mode CSR/trap subset used by the riscv-tests ISA
 * pretests (mstatus/misa/mie/mtvec/mscratch/mepc/mcause/mtval/mip/mcounten, exception entry,
 * mret and illegal CSR accesses). The CSR constants below mirror scr1/src/includes/scr1_csr.svh
 * and the read/write decode of scr1/src/core/pipeline/scr1_pipe_csr.sv for the RV32IMC build.
 */
#include "rv32_iss.h"

#define LD(a,n)   (s->env.load(s->env.ctx, (a), (n)))
#define ST(a,n,v) (s->env.store(s->env.ctx, (a), (n), (v)))

/* SCR1 RV32IMC build identification / reset values (scr1_arch_description.svh, scr1_csr.svh). */
#define SCR1_MISA_RV32IMC   0x40001104u  /* MXL=1, I, M, C */
#define SCR1_MVENDORID      0x00000000u
#define SCR1_MARCHID        0x00000008u
#define SCR1_MIMPID         0x22011200u
#define SCR1_MHARTID        0x00000000u
#define SCR1_MTVEC_RESET    0x000001C0u  /* SCR1_ARCH_MTVEC_BASE, direct mode */
#define SCR1_MSTATUS_MPP_M  0x00001800u  /* MPP is hardwired to machine mode */

int rv32_is_timing_csr(uint32_t csr){
    switch(csr){case 0xC00:case 0xC01:case 0xC02:case 0xC80:case 0xC81:case 0xC82:
                case 0xB00:case 0xB02:case 0xB80:case 0xB82: return 1; default: return 0;}
}

static inline int32_t sext(uint32_t v,int b){ int32_t m=1<<(b-1); return (v^m)-m; }

/* ---- RVC (compressed) -> 32-bit expansion. Reuses the tested 32-bit executor. ------------
 * Returns the equivalent 32-bit instruction, or 0 (illegal -> trap) for unsupported/illegal.
 * Encoders match the executor's field extraction exactly. rv32imc integer subset. */
#define RTYPE(f7,r2,r1,f3,rd,op) (((f7)<<25)|((r2)<<20)|((r1)<<15)|((f3)<<12)|((rd)<<7)|(op))
#define ITYPE(im,r1,f3,rd,op)    ((((im)&0xfff)<<20)|((r1)<<15)|((f3)<<12)|((rd)<<7)|(op))
#define STYPE(im,r2,r1,f3,op)    (((((im)>>5)&0x7f)<<25)|((r2)<<20)|((r1)<<15)|((f3)<<12)|(((im)&0x1f)<<7)|(op))
#define UTYPE(im,rd,op)          (((im)&0xfffff000)|((rd)<<7)|(op))
#define BTYPE(im,r2,r1,f3,op)    ((((im)>>12&1)<<31)|(((im)>>5&0x3f)<<25)|((r2)<<20)|((r1)<<15)|((f3)<<12)|(((im)>>1&0xf)<<8)|(((im)>>11&1)<<7)|(op))
#define JTYPE(im,rd,op)          ((((im)>>20&1)<<31)|(((im)>>1&0x3ff)<<21)|(((im)>>11&1)<<20)|(((im)>>12&0xff)<<12)|((rd)<<7)|(op))

uint32_t rv32_rvc_expand(uint16_t c){
    uint32_t op=c&3, f3=(c>>13)&7;
    uint32_t rdp=8+((c>>2)&7), r1p=8+((c>>7)&7), r2p=8+((c>>2)&7);
    uint32_t rd=(c>>7)&0x1f, r2=(c>>2)&0x1f;
    if(c==0) return 0;
    if(op==0){
        if(f3==0){ uint32_t im=((c>>7)&0x30)|((c>>1)&0x3c0)|((c>>4)&4)|((c>>2)&8);
                   return im? ITYPE(im,2,0,rdp,0x13):0; }                 /* C.ADDI4SPN */
        if(f3==2){ uint32_t im=((c>>7)&0x38)|((c<<1)&0x40)|((c>>4)&4);
                   return ITYPE(im,r1p,2,rdp,0x03); }                     /* C.LW  */
        if(f3==6){ uint32_t im=((c>>7)&0x38)|((c<<1)&0x40)|((c>>4)&4);
                   return STYPE(im,r2p,r1p,2,0x23); }                     /* C.SW  */
        return 0;
    }
    if(op==1){
        if(f3==0){ int32_t im=sext(((c>>7)&0x20)|((c>>2)&0x1f),6);
                   return ITYPE((uint32_t)im,rd,0,rd,0x13); }             /* C.ADDI/C.NOP */
        if(f3==1||f3==5){ uint32_t im=((c>>1)&0x800)|((c>>7)&0x10)|((c>>1)&0x300)|((c<<2)&0x400)
                                    |((c>>1)&0x40)|((c<<1)&0x80)|((c>>2)&0xe)|((c<<3)&0x20);
                   int32_t s=sext(im,12); return JTYPE((uint32_t)s, f3==1?1:0, 0x6f); } /* C.JAL/C.J */
        if(f3==2){ int32_t im=sext(((c>>7)&0x20)|((c>>2)&0x1f),6);
                   return ITYPE((uint32_t)im,0,0,rd,0x13); }              /* C.LI */
        if(f3==3){ if(rd==2){ int32_t im=sext(((c>>3)&0x200)|((c>>2)&0x10)|((c<<1)&0x40)|((c<<4)&0x180)|((c<<3)&0x20),10);
                              return ITYPE((uint32_t)im,2,0,2,0x13); }     /* C.ADDI16SP */
                   int32_t s=sext(((c<<5)&0x20000)|((c<<10)&0x1f000),18);
                   return UTYPE((uint32_t)s&0xfffff000,rd,0x37); }        /* C.LUI */
        if(f3==4){ uint32_t sub=(c>>10)&3, sh=(c>>2)&0x1f;
                   if(sub==0) return ITYPE(sh,r1p,5,r1p,0x13);            /* C.SRLI */
                   if(sub==1) return ITYPE(0x400|sh,r1p,5,r1p,0x13);      /* C.SRAI */
                   if(sub==2){ int32_t im=sext(((c>>7)&0x20)|((c>>2)&0x1f),6);
                               return ITYPE((uint32_t)im,r1p,7,r1p,0x13); }/* C.ANDI */
                   switch((c>>5)&3){                                      /* C.SUB/XOR/OR/AND */
                     case 0: return RTYPE(0x20,r2p,r1p,0,r1p,0x33);
                     case 1: return RTYPE(0,r2p,r1p,4,r1p,0x33);
                     case 2: return RTYPE(0,r2p,r1p,6,r1p,0x33);
                     default:return RTYPE(0,r2p,r1p,7,r1p,0x33); } }
        if(f3==6||f3==7){ uint32_t im=((c>>4)&0x100)|((c>>7)&0x18)|((c<<1)&0xc0)|((c>>2)&0x6)|((c<<3)&0x20);
                   int32_t s=sext(im,9); return BTYPE((uint32_t)s,0,r1p,f3==6?0:1,0x63); } /* C.BEQZ/BNEZ */
        return 0;
    }
    if(op==2){
        if(f3==0){ uint32_t sh=(c>>2)&0x1f; return ITYPE(sh,rd,1,rd,0x13); }   /* C.SLLI */
        if(f3==2){ uint32_t im=((c>>7)&0x20)|((c>>2)&0x1c)|((c<<4)&0xc0);
                   return ITYPE(im,2,2,rd,0x03); }                        /* C.LWSP */
        if(f3==4){ uint32_t b12=(c>>12)&1;
                   if(!b12){ if(r2==0) return ITYPE(0,rd,0,0,0x67);       /* C.JR   */
                             return RTYPE(0,r2,0,0,rd,0x33); }            /* C.MV   */
                   if(rd==0&&r2==0) return 0x00100073;                    /* C.EBREAK */
                   if(r2==0) return ITYPE(0,rd,0,1,0x67);                 /* C.JALR */
                   return RTYPE(0,r2,rd,0,rd,0x33); }                     /* C.ADD  */
        if(f3==6){ uint32_t im=((c>>7)&0x3c)|((c>>1)&0xc0);
                   return STYPE(im,r2,2,2,0x23); }                        /* C.SWSP */
        return 0;
    }
    return 0;
}

void rv32_set_full_traps(rv32_iss_t *s, int enable){ s->full_traps = enable ? 1 : 0; }
void rv32_set_mem_err(rv32_iss_t *s, uint32_t imem_lo, uint32_t imem_hi,
                      uint32_t dmem_lo, uint32_t dmem_hi){
    s->imem_err_lo=imem_lo; s->imem_err_hi=imem_hi;
    s->dmem_err_lo=dmem_lo; s->dmem_err_hi=dmem_hi;
}
void rv32_set_irq(rv32_iss_t *s, uint32_t pending){ s->irq_pending = pending & 0x88u; }
void rv32_set_time(rv32_iss_t *s, uint64_t mtime){ s->mtime = mtime; }

/* ---- IPIC model (SCR1_IPIC_EN builds; mirrors scr1/src/core/pipeline/scr1_ipic.sv) ----
 * 16 lines -> level/edge detection -> IPR -> (IPR & IER) priority request -> MEIP.
 * The RTL synchronizer (2 flops) and the per-cycle edge sample are collapsed: the model
 * is timing-free, so a line change is sampled when rv32_set_irq_lines() is next called.
 * Tests that change a line wait long enough for the RTL synchronizer before reading. */
static uint32_t ipic_lowest(uint32_t v){
    uint32_t i = 0;
    while (i < 16u && !((v >> i) & 1u)) i++;
    return i;
}
static uint32_t ipic_req(const rv32_iss_t *s){
    return (s->ipic_ipr & s->ipic_ier) & 0xFFFFu;
}
static uint32_t ipic_m_req(const rv32_iss_t *s){
    uint32_t req = ipic_req(s);
    if (!req) return 0u;
    uint32_t idx = ipic_lowest(req);
    if (s->ipic_cisv >= 16u) return 1u;
    return idx < (s->ipic_cisv & 15u);
}
static void ipic_refresh(rv32_iss_t *s, uint32_t clr_req){
    uint32_t lines = s->ipic_lines & 0xFFFFu;
    uint32_t lvl   = (lines ^ (s->ipic_iinvr & 0xFFFFu)) & 0xFFFFu;
    uint32_t edge  = ((s->ipic_lines_prev ^ lines) & lvl) & 0xFFFFu;
    uint32_t next  = s->ipic_ipr & 0xFFFFu;
    for (uint32_t i = 0; i < 16u; i++) {
        uint32_t b = 1u << i;
        uint32_t clear = (clr_req & b) && (!(lvl & b) || (s->ipic_imr & b));
        if (clear) next &= ~b;
        else if (!(s->ipic_imr & b)) {
            if (lvl & b) next |= b; else next &= ~b;
        } else if (edge & b) next |= b;
    }
    s->ipic_ipr = next;
    s->ipic_lines_prev = lines;
}
void rv32_set_irq_lines(rv32_iss_t *s, uint32_t lines){
    s->ipic_lines = lines & 0xFFFFu;
    ipic_refresh(s, 0u);
}

/* IRQ lines visible in mip/IRQ entry. SCR1 baseline builds have SCR1_IPIC_EN, so the
 * external line reaches mip.MEIP through the IPIC output (IPR & IER, priority/service). */
static uint32_t irq_effective(const rv32_iss_t *s){
    uint32_t p = s->irq_pending & 0x88u;
    if (ipic_m_req(s)) p |= (1u << 11);
    return p;
}

/* ---- TDU trigger model (SCR1_TDU_EN: 4 mcontrol + icount) -------------------------- */
/* MCONTROL readback mirrors scr1_pipe_tdu.sv: type=2, dmode(27), hit(20), action(12),
 * M(6), execute(2), store(1), load(0); all other fields read 0. Writes to a trigger
 * whose dmode is already 1 are ignored (tdu_dsbl is 0 in normal run). */
static uint32_t tdu_tdata1_read(const rv32_iss_t *s){
    uint32_t i = s->tdu_tselect;
    if(i < 4u){
        return (2u << 28)
             | ((s->tdu_mc_dmode[i] & 1u) << 27)
             | ((s->tdu_mc_hit[i]   & 1u) << 20)
             | ((s->tdu_mc_action[i]& 1u) << 12)
             | ((s->tdu_mc_m[i]     & 1u) << 6)
             | ((s->tdu_mc_exec[i]  & 1u) << 2)
             | ((s->tdu_mc_store[i] & 1u) << 1)
             |  (s->tdu_mc_load[i]  & 1u);
    }
    if(i == 4u){
        return (3u << 28)
             | ((s->tdu_ic_dmode  & 1u) << 27)
             | ((s->tdu_ic_hit    & 1u) << 24)
             | ((s->tdu_ic_count & 0x3FFFu) << 10)
             | ((s->tdu_ic_m      & 1u) << 9)
             |  (s->tdu_ic_action & 1u);
    }
    return 0u;
}
static void tdu_tdata1_write(rv32_iss_t *s, uint32_t w){
    uint32_t i = s->tdu_tselect;
    if(i < 4u){
        if(s->tdu_mc_dmode[i]) return;          /* dmode=1 requires tdu_dsbl (0 here) */
        s->tdu_mc_dmode[i]  = (w >> 27) & 1u;
        s->tdu_mc_hit[i]    = (w >> 20) & 1u;
        s->tdu_mc_action[i] = (((w >> 12) & 0x3Fu) == 1u) ? 1u : 0u;
        s->tdu_mc_m[i]      = (w >> 6) & 1u;
        s->tdu_mc_exec[i]   = (w >> 2) & 1u;
        s->tdu_mc_store[i]  = (w >> 1) & 1u;
        s->tdu_mc_load[i]   = w & 1u;
    } else if(i == 4u){
        if(s->tdu_ic_dmode) return;
        s->tdu_ic_dmode  = (w >> 27) & 1u;
        s->tdu_ic_hit    = (w >> 24) & 1u;
        s->tdu_ic_count  = (w >> 10) & 0x3FFFu;
        s->tdu_ic_m      = (w >> 9) & 1u;
        s->tdu_ic_action = ((w & 0x3Fu) == 1u) ? 1u : 0u;
    }
}
/* M-mode execute trigger match on the current instruction address. */
static int tdu_exec_hit(rv32_iss_t *s, uint32_t pc){
    int any = 0;
    for(uint32_t i = 0; i < 4u; i++){
        if(s->tdu_mc_m[i] && s->tdu_mc_exec[i] && !s->tdu_mc_dmode[i]
           && !s->tdu_mc_action[i] && s->tdu_tdata2[i] == pc){
            s->tdu_mc_hit[i] = 1u;
            any = 1;
        }
    }
    return any;
}
/* M-mode data trigger match on a load/store effective address. */
static int tdu_data_hit(rv32_iss_t *s, uint32_t addr, int is_load){
    int any = 0;
    for(uint32_t i = 0; i < 4u; i++){
        int kind = is_load ? s->tdu_mc_load[i] : s->tdu_mc_store[i];
        if(s->tdu_mc_m[i] && kind && !s->tdu_mc_dmode[i]
           && !s->tdu_mc_action[i] && s->tdu_tdata2[i] == addr){
            s->tdu_mc_hit[i] = 1u;
            any = 1;
        }
    }
    return any;
}

/* ---- SCR1 CSR read/write subset for the full trap mode ------------------------------ */
/* Returns 1 and *val when the read is legal, 0 when it raises illegal instruction. */
static int csr_read_val(rv32_iss_t *s, uint32_t csr, uint32_t *val, int *timing){
    uint32_t v=0, idx=csr&0x1fu;
    int ok=1, is_cnt=0, is_hi=0, tm=0;
    switch(csr){
        case 0xF11: v=SCR1_MVENDORID; break;
        case 0xF12: v=SCR1_MARCHID;   break;
        case 0xF13: v=SCR1_MIMPID;    break;
        case 0xF14: v=SCR1_MHARTID;   break;
        case 0x300: v=SCR1_MSTATUS_MPP_M | ((s->csr_mstatus_mie&1u)<<3)
                                          | ((s->csr_mstatus_mpie&1u)<<7); break;
        case 0x301: v=SCR1_MISA_RV32IMC; break;
        case 0x304: v=s->csr_mie & 0x888u; break;
        case 0x305: v=s->csr_mtvec_base | (s->csr_mtvec_mode & 1u); break;
        case 0x340: v=s->csr_mscratch; break;
        case 0x341: v=s->csr_mepc & ~1u; break;
        case 0x342: v=s->csr_mcause & 0x8000000Fu; break;
        case 0x343: v=s->csr_mtval; break;
        case 0x344: v=irq_effective(s); break;   /* mip: pending IRQ lines (IPIC-driven MEIP) */
        case 0x7E0: v=s->csr_mcounten & 0x5u; break;
        /* TDU (0x7A0..0x7A7): tselect/tdata1/tdata2/tinfo (mcontrol + icount) */
        case 0x7A0: v=s->tdu_tselect; break;
        case 0x7A1: v=tdu_tdata1_read(s); break;
        case 0x7A2: v=(s->tdu_tselect < 4u) ? s->tdu_tdata2[s->tdu_tselect] : 0u; break;
        case 0x7A4: v=(s->tdu_tselect < 4u) ? 4u : ((s->tdu_tselect == 4u) ? 8u : 0u); break;
        /* IPIC (0xBF0..0xBF7): full 16-line model (see rv32_set_irq_lines) */
        case 0xBF0: v=(s->ipic_cisv < 16u) ? s->ipic_cisv : 0x10u; break; /* CISV */
        case 0xBF1: { /* CICSR: {IE, IP} of the interrupt currently in service */
            uint32_t i=s->ipic_cisv;
            v=(i<16u) ? ((((s->ipic_ipr>>i)&1u)) | (((s->ipic_ier>>i)&1u)<<1)) : 0u;
            break; }
        case 0xBF2: v=s->ipic_ipr & 0xFFFFu; break;       /* IPR */
        case 0xBF3: v=s->ipic_isvr & 0xFFFFu; break;      /* ISVR */
        case 0xBF4: case 0xBF5: v=0u; break;              /* EOI / SOI */
        case 0xBF6: v=s->ipic_idxr & 0xFu; break;         /* IDX */
        case 0xBF7: { uint32_t i=s->ipic_idxr&0xFu;
            v=(((s->ipic_ipr>>i)&1u)<<0)
             |(((s->ipic_ier>>i)&1u)<<1) | (((s->ipic_imr>>i)&1u)<<2)
             |(((s->ipic_iinvr>>i)&1u)<<3) | (((s->ipic_isvr>>i)&1u)<<4)
             | (3u<<8) | (i<<12); break; } /* ICSR */
        default:
            if(csr>=0xC00 && csr<=0xC1F){ is_cnt=1; is_hi=0; }             /* user HPM counters */
            else if(csr>=0xC80 && csr<=0xC9F){ is_cnt=1; is_hi=1; }
            else if(csr>=0xB00 && csr<=0xB1F){ is_cnt=1; is_hi=0; if(idx==1) ok=0; } /* machine HPM */
            else if(csr>=0xB80 && csr<=0xB9F){ is_cnt=1; is_hi=1; if(idx==1) ok=0; }
            else if(csr>=0x320 && csr<=0x33F){ if(idx<=2) ok=0; }            /* mhpmevent */
            else ok=0;   /* unimplemented (incl. medeleg, s* CSRs, debug/TDU/IPIC) */
            break;
    }
    if(ok && is_cnt){
        uint32_t supplied=0;
        int have=0;
        if(idx==1){   /* time/timeh: the value of the machine timer (soc2csr_mtimer_val_i) */
            v = is_hi ? (uint32_t)(s->mtime>>32) : (uint32_t)s->mtime;
            tm = 0;
        } else {
            tm = rv32_is_timing_csr(csr);
            if(tm && s->env.timing_csr && s->env.timing_csr(s->env.ctx, csr, s->order, &supplied)) have=1;
            if(have) v=supplied;
            else if(idx==2) v = is_hi ? (uint32_t)(s->order>>32) : (uint32_t)s->order; /* minstret/instret */
            else v=0;   /* mcycle/cycle are cycle-dependent; supplied via env.timing_csr when needed */
        }
    }
    *val=v; if(timing) *timing=tm;
    return ok;
}

/* Returns 1 when the write is legal (and applies it), 0 on illegal CSRs / read-only CSRs. */
static int csr_write_val(rv32_iss_t *s, uint32_t csr, uint32_t w){
    switch(csr){
        case 0x300: s->csr_mstatus_mie=(w>>3)&1u; s->csr_mstatus_mpie=(w>>7)&1u; return 1;
        case 0x301: return 1;   /* misa is read-only in SCR1: write ignored, no exception */
        case 0x304: s->csr_mie=w & 0x888u; return 1;
        case 0x305: s->csr_mtvec_base=w & ~0x3Fu; s->csr_mtvec_mode=w & 1u; return 1;
        case 0x340: s->csr_mscratch=w; return 1;
        case 0x341: s->csr_mepc=w & ~1u; return 1;
        case 0x342: s->csr_mcause=w & 0x8000000Fu; return 1;
        case 0x343: s->csr_mtval=w; return 1;
        case 0x344: return 1;   /* mip is derived from IRQ lines: write ignored, no exception */
        case 0x7E0: s->csr_mcounten=w & 0x5u; return 1;
        case 0x7A0: if((w & 7u) < 5u) s->tdu_tselect = w & 7u; return 1;
        case 0x7A1: tdu_tdata1_write(s, w); return 1;
        case 0x7A2: if(s->tdu_tselect < 4u && !s->tdu_mc_dmode[s->tdu_tselect])
                        s->tdu_tdata2[s->tdu_tselect] = w;
                    return 1;
        case 0x7A4: return 1;   /* tinfo is read-only */
        /* IPIC writes (all 8 registers are legal; CISV/ISVR are read-only/ignored) */
        case 0xBF0: return 1;                             /* CISV: RO */
        case 0xBF1: { /* CICSR: set IE of the in-service vector, optional IP clear */
            uint32_t i=s->ipic_cisv, clr=0;
            if(i<16u){
                uint32_t b=1u<<i;
                if(w&2u) s->ipic_ier|=b; else s->ipic_ier&=~b;
                if(w&1u) clr=b;
                ipic_refresh(s, clr);
            }
            return 1; }
        case 0xBF2: ipic_refresh(s, w & 0xFFFFu); return 1; /* IPR: write-1-to-clear */
        case 0xBF3: return 1;                             /* ISVR: RO */
        case 0xBF4: { /* EOI: end current in-service interrupt, advance CISV to next ISVR */
            uint32_t i=s->ipic_cisv;
            if(i<16u){
                s->ipic_isvr &= ~(1u<<i);
                s->ipic_cisv = s->ipic_isvr ? ipic_lowest(s->ipic_isvr) : 16u;
            }
            return 1; }
        case 0xBF5: { /* SOI: start lowest pending+enabled if request is active */
            uint32_t req=ipic_req(s);
            if(req){
                uint32_t idx=ipic_lowest(req), mreq=ipic_m_req(s);
                if(mreq){ s->ipic_isvr |= (1u<<idx); s->ipic_cisv=idx; }
                ipic_refresh(s, 1u<<idx);
            }
            return 1; }
        case 0xBF6: s->ipic_idxr=w & 0xFu; return 1;
        case 0xBF7: { uint32_t i=s->ipic_idxr&0xFu, b=1u<<i;
            if(w&2u) s->ipic_ier|=b; else s->ipic_ier&=~b;
            if(w&4u) s->ipic_imr|=b; else s->ipic_imr&=~b;
            if(w&8u) s->ipic_iinvr|=b; else s->ipic_iinvr&=~b;
            ipic_refresh(s, (w&1u) ? b : 0u);
            return 1; }
        default:
            if(csr>=0xB00 && csr<=0xB1F) return (csr&0x1fu)==1 ? 0 : 1; /* mcycle/minstret writable */
            if(csr>=0xB80 && csr<=0xB9F) return (csr&0x1fu)==1 ? 0 : 1;
            if(csr>=0x320 && csr<=0x33F) return (csr&0x1fu)<=2 ? 0 : 1; /* mhpmevent 0..2 read-only */
            return 0;
    }
}

void rv32_reset(rv32_iss_t *s, const rv32_env_t *env, uint32_t reset_pc){
    for(int i=0;i<32;i++) s->x[i]=0;
    s->pc=reset_pc; s->order=0; s->env=*env;
    s->full_traps=0;
    s->csr_mstatus_mie=0; s->csr_mstatus_mpie=1;   /* SCR1 reset: MIE=0, MPIE=1 */
    s->csr_mtvec_base=SCR1_MTVEC_RESET; s->csr_mtvec_mode=0;
    s->csr_mie=0; s->csr_mscratch=0; s->csr_mepc=0;
    s->csr_mcause=0; s->csr_mtval=0; s->csr_mcounten=5; /* CY=1, IR=1 */
    s->irq_pending=0;
    s->mtime=0;
    s->ipic_lines=0; s->ipic_lines_prev=0;
    s->ipic_ipr=0; s->ipic_ier=0; s->ipic_imr=0; s->ipic_iinvr=0;
    s->ipic_idxr=0; s->ipic_isvr=0; s->ipic_cisv=16u;
    s->tdu_tselect=0;
    for(int i=0;i<4;i++){ s->tdu_tdata2[i]=0; s->tdu_mc_dmode[i]=0; s->tdu_mc_m[i]=0;
        s->tdu_mc_exec[i]=0; s->tdu_mc_load[i]=0; s->tdu_mc_store[i]=0;
        s->tdu_mc_action[i]=0; s->tdu_mc_hit[i]=0; }
    s->tdu_ic_dmode=0; s->tdu_ic_m=0; s->tdu_ic_action=0; s->tdu_ic_hit=0; s->tdu_ic_count=0;
    s->imem_err_lo=0; s->imem_err_hi=0; s->dmem_err_lo=0; s->dmem_err_hi=0;
}

void rv32_step(rv32_iss_t *s, rv32_retire_t *r){
    uint32_t *x=s->x, pc=s->pc;
    uint64_t order=s->order;
    int full=s->full_traps;
    /* Interrupt entry is modelled as an architectural redirect at the start of a step,
     * exactly like the SCR1 EXU (which redirects on the retiring edge; the RVFI tap emits
     * no record for the IRQ entry itself). MIE/MPIE are updated, mepc = interrupted PC,
     * mcause = 0x80000000|code, mtval = 0, and the instruction at mtvec (direct) or
     * mtvec+4*code (vectored) is fetched and executed in this step. Priority matches
     * scr1_pipe_csr: external (11) > software (3) > timer (7). */
    if(full && s->csr_mstatus_mie){
        uint32_t act = s->csr_mie & irq_effective(s);
        if(act){
            uint32_t code = (act & (1u<<11)) ? 11u : (act & (1u<<3)) ? 3u : 7u;
            s->csr_mepc = pc & ~1u;
            s->csr_mcause = 0x80000000u | code;
            s->csr_mtval = 0;
            s->csr_mstatus_mpie = s->csr_mstatus_mie;
            s->csr_mstatus_mie = 0;
            pc = s->csr_mtvec_base + ((s->csr_mtvec_mode & 1u) ? (4u * code) : 0u);
        }
    }
    uint32_t raw=LD(pc,2), insn, ilen;
    if((raw&3)!=3){ insn=rv32_rvc_expand((uint16_t)raw); ilen=2; }  /* compressed -> expand */
    else          { insn=LD(pc,4);                       ilen=4; }
    /* AHB instruction-fetch error injection (mirrors the TB IMEM error range):
     *  - a fetch word in the error range faults with cause 1, tval=pc, length 4
     *    (IDU cannot decode a length from an error response -> RVI fault record);
     *  - an RVI instruction at halfword offset 2 whose high half lies in an error
     *    word faults with cause 1, tval=pc+2 (inc_pc), length 2 (err_rvi_hi). */
    int fetch_fault=0; uint32_t fetch_tval=0;
    if(full && s->imem_err_lo < s->imem_err_hi){
        uint32_t wa = pc & ~3u;
        if(wa >= s->imem_err_lo && wa < s->imem_err_hi){
            fetch_fault=1; fetch_tval=pc; ilen=4u;
        } else if((pc & 2u) && ((raw & 3u) == 3u)){
            uint32_t whi = (pc + 2u) & ~3u;
            if(whi >= s->imem_err_lo && whi < s->imem_err_hi){
                fetch_fault=1; fetch_tval=pc+2u; ilen=2u;
            }
        }
    }
    uint32_t opcode=insn&0x7f, rd=(insn>>7)&0x1f, f3=(insn>>12)&7, rs1=(insn>>15)&0x1f, rs2=(insn>>20)&0x1f, f7=(insn>>25)&0x7f;
    uint32_t a=x[rs1], b=x[rs2];
    uint32_t seq=pc+ilen, next=seq, rfi_next=seq, wv=0; int wen=0, trap=0, mask_rdd=0;
    uint32_t trap_cause=0, trap_tval=0;
    uint32_t mwe=0, mmask=0, maddr=0, mdata=0, cwe=0, ccmd=0, caddr=0, cdata=0;

    /* TDU execute trigger: a matching PC raises a breakpoint exception before the
     * instruction executes (mepc=pc, mcause=3, mtval=pc); the instruction is
     * re-executed if the handler disables the trigger and mret's. */
    if(fetch_fault){
        trap=1; trap_cause=1; trap_tval=fetch_tval;
    } else if(full && tdu_exec_hit(s, pc)){
        trap=1; trap_cause=3; trap_tval=pc;
    } else
        switch(opcode){
        case 0x37: wv=insn&0xfffff000; wen=1; break;                       /* LUI  */
        case 0x17: wv=pc+(insn&0xfffff000); wen=1; break;                  /* AUIPC*/
        case 0x6f:{ int32_t imm=(sext(((insn>>31)&1),1)<<20)|((insn&0xff000))|(((insn>>20)&1)<<11)|(((insn>>21)&0x3ff)<<1);
                    wv=pc+ilen; wen=1; next=pc+imm; rfi_next=next; } break; /* JAL  */
        case 0x67:{ int32_t imm=sext(insn>>20,12);
                    if(f3!=0){ trap=1; trap_cause=2; trap_tval=insn; }
                    else { wv=pc+ilen; wen=1; next=(a+imm)&~1u; rfi_next=next; } } break; /* JALR */
        case 0x63:{ int32_t imm=(sext((insn>>31)&1,1)<<12)|(((insn>>7)&1)<<11)|(((insn>>25)&0x3f)<<5)|(((insn>>8)&0xf)<<1);
                    int t=0, ill=0;
                    switch(f3){case 0:t=a==b;break;case 1:t=a!=b;break;case 4:t=(int32_t)a<(int32_t)b;break;
                      case 5:t=(int32_t)a>=(int32_t)b;break;case 6:t=a<b;break;case 7:t=a>=b;break;default:ill=1;}
                    if(ill){ trap=1; trap_cause=2; trap_tval=insn; }
                    else if(t){ next=pc+imm; rfi_next=next; } } break;      /* BRANCH */
        case 0x03:{ int32_t imm=sext(insn>>20,12); uint32_t ad=a+imm; int ill=0, mis=0;
                    switch(f3){case 0:case 4:break;case 1:case 5:mis=(ad&1u)!=0;break;
                      case 2:mis=(ad&3u)!=0;break;default:ill=1;break;}
                    if(ill){ trap=1; trap_cause=2; trap_tval=insn; }
                    else if(full && !mis && tdu_data_hit(s, ad, 1)){ trap=1; trap_cause=3; trap_tval=ad; }
                    else if(full && !mis && s->dmem_err_lo < s->dmem_err_hi
                            && ad >= s->dmem_err_lo && ad < s->dmem_err_hi){ trap=1; trap_cause=5; trap_tval=ad; }
                    else if(mis && full){ trap=1; trap_cause=4; trap_tval=ad; }
                    else { wen=1;
                      switch(f3){case 0:wv=(int32_t)(int8_t)LD(ad,1);break;case 1:wv=(int32_t)(int16_t)LD(ad,2);break;
                        case 2:wv=LD(ad,4);break;case 4:wv=LD(ad,1);break;case 5:wv=LD(ad,2);break;} } } break; /* LOAD */
        case 0x23:{ int32_t imm=(sext(insn>>25,7)<<5)|((insn>>7)&0x1f); uint32_t ad=a+imm; int ill=0, mis=0;
                    switch(f3){case 0:break;case 1:mis=(ad&1u)!=0;break;case 2:mis=(ad&3u)!=0;break;default:ill=1;break;}
                    if(ill){ trap=1; trap_cause=2; trap_tval=insn; }
                    else if(full && !mis && tdu_data_hit(s, ad, 0)){ trap=1; trap_cause=3; trap_tval=ad; }
                    else if(full && !mis && s->dmem_err_lo < s->dmem_err_hi
                            && ad >= s->dmem_err_lo && ad < s->dmem_err_hi){ trap=1; trap_cause=7; trap_tval=ad; }
                    else if(mis && full){ trap=1; trap_cause=6; trap_tval=ad; }
                    else { switch(f3){case 0:ST(ad,1,b);break;case 1:ST(ad,2,b);break;case 2:ST(ad,4,b);break;}
                      mwe=1; mmask=(1u<<(1u<<f3))-1; maddr=ad; mdata=b&(f3==2?0xffffffffu:(1u<<(8u<<f3))-1); } } break; /* STORE */
        case 0x13:{ int32_t imm=sext(insn>>20,12); uint32_t sh=(insn>>20)&0x1f; int ill=0;
                    switch(f3){case 0:wv=a+imm;break;case 2:wv=((int32_t)a<imm);break;case 3:wv=(a<(uint32_t)imm);break;
                      case 4:wv=a^imm;break;case 6:wv=a|imm;break;case 7:wv=a&imm;break;
                      case 1: if(f7==0) wv=a<<sh; else ill=1; break;
                      case 5: if(f7==0) wv=a>>sh; else if(f7==0x20) wv=(uint32_t)((int32_t)a>>sh); else ill=1; break; }
                    if(ill){ trap=1; trap_cause=2; trap_tval=insn; } else wen=1; } break; /* OP-IMM */
        case 0x33:{ int ill=0;
                    if(f7==1){ /* M-ext */
                      int64_t sa=(int32_t)a,sb=(int32_t)b; uint64_t ua=a,ub=b;
                      switch(f3){
                        case 0:wv=(uint32_t)(a*b);break;
                        case 1:wv=(uint32_t)(((int64_t)sa*sb)>>32);break;
                        case 2:wv=(uint32_t)(((int64_t)sa*(uint64_t)ub)>>32);break;
                        case 3:wv=(uint32_t)((ua*ub)>>32);break;
                        case 4:wv=(b==0)?0xffffffff:(uint32_t)((int32_t)a==(int32_t)0x80000000&&(int32_t)b==-1?0x80000000:sa/sb);break;
                        case 5:wv=(b==0)?0xffffffff:(uint32_t)(ua/ub);break;
                        case 6:wv=(b==0)?a:(uint32_t)((int32_t)a==(int32_t)0x80000000&&(int32_t)b==-1?0:sa%sb);break;
                        case 7:wv=(b==0)?a:(uint32_t)(ua%ub);break; }
                    } else if(f7==0 || f7==0x20){
                      if(f7==0x20 && !(f3==0 || f3==5)) ill=1;
                      else { uint32_t sh=b&0x1f;
                        switch(f3){case 0:wv=(f7&0x20)?(a-b):(a+b);break;case 1:wv=a<<sh;break;
                          case 2:wv=((int32_t)a<(int32_t)b);break;case 3:wv=(a<b);break;case 4:wv=a^b;break;
                          case 5:wv=(f7&0x20)?(uint32_t)((int32_t)a>>sh):(a>>sh);break;case 6:wv=a|b;break;case 7:wv=a&b;break;} }
                    } else ill=1;
                    if(ill){ trap=1; trap_cause=2; trap_tval=insn; } else wen=1; } break; /* OP */
        case 0x0f:{ int ill=0;                                            /* FENCE / FENCE.I */
                    if(f3==0){ if((insn>>28)!=0 || rs1!=0 || rd!=0) ill=1; }
                    else if(f3==1){ if((insn>>15)!=0 || rd!=0) ill=1; }
                    else ill=1;
                    if(ill){ trap=1; trap_cause=2; trap_tval=insn; } } break;
        case 0x73:{ /* SYSTEM: CSR + ECALL/EBREAK/MRET/WFI */
                    if(f3==0){
                        uint32_t f12=insn>>20;
                        if(rd==0 && rs1==0 && f12==0x000u){ /* ECALL: M-mode cause 11 */
                            trap=1; if(full){ trap_cause=11; trap_tval=0; }
                        } else if(rd==0 && rs1==0 && f12==0x001u){ /* EBREAK */
                            trap=1; if(full){ trap_cause=3; trap_tval=0; }
                        } else if(rd==0 && rs1==0 && f12==0x302u){ /* MRET */
                            if(full){ next=s->csr_mepc & ~1u;      /* rfi_next stays seq */
                                      uint32_t mpie=s->csr_mstatus_mpie&1u;
                                      s->csr_mstatus_mie=mpie; s->csr_mstatus_mpie=1u; }
                            else trap=1;                        /* legacy: trap-stop */
                        } else if(rd==0 && rs1==0 && f12==0x105u){ /* WFI */
                            if(!full) trap=1;                   /* full: no-op (IRQs idle in tests) */
                        } else {
                            trap=1; if(full){ trap_cause=2; trap_tval=insn; }
                        }
                    } else if(f3==4){
                        trap=1; if(full){ trap_cause=2; trap_tval=insn; }
                    } else {
                        uint32_t csr=insn>>20;
                        if(full){
                            int is_imm=(f3&4)!=0, cmd=f3&3;
                            int r_req, w_req;
                            if(cmd==1){ r_req=(rd!=0); w_req=1; }       /* csrrw/i: read only if rd!=0 */
                            else      { r_req=1; w_req=(rs1!=0); }      /* csrrs/c: write only if rs1/uimm!=0 */
                            uint32_t old=0, src=is_imm ? (uint32_t)rs1 : a, newv=0;
                            int ok=1, timing=0;
                            if(r_req){ if(!csr_read_val(s,csr,&old,&timing)) ok=0; }
                            if(ok && w_req){
                                if(cmd==1) newv=src;
                                else if(cmd==2) newv=old|src;
                                else newv=old & ~src;
                                if(!csr_write_val(s,csr,newv)) ok=0;
                            }
                            if(!ok){ trap=1; trap_cause=2; trap_tval=insn; }
                            else {
                                mask_rdd=timing;
                                if(rd){ wv=old; wen=1; }
                                if(w_req){ cwe=1; ccmd=(cmd==1)?0:((cmd==2)?1:2); caddr=csr; cdata=src; }
                            }
                        } else {
                            /* legacy retire-only CSR behavior: no CSR state, no CSR exceptions */
                            uint32_t old=0;
                            mask_rdd = rv32_is_timing_csr(csr);
                            if(mask_rdd && s->env.timing_csr && s->env.timing_csr(s->env.ctx, csr, order, &old)){
                                /* value supplied by the caller (e.g. the DUT's, for injection) */
                            } else if(csr==0xB02||csr==0xC02) old=(uint32_t)order;   /* minstret/instret */
                            else if(csr==0xB82||csr==0xC82) old=(uint32_t)(order>>32);
                            else old=0;
                            uint32_t src=(f3&4)?rs1:a; /* immediate forms use rs1 field as uimm */
                            if((f3&3)==1 || rs1){ cwe=1; ccmd=(f3&3)-1; caddr=csr; cdata=src; }
                            if(rd){ wv=old; wen=1; }
                        }
                    } } break;
        default: trap=1; if(full){ trap_cause=2; trap_tval=insn; } break;  /* illegal */
        }

        if(full && trap){
            /* SCR1 exception entry: mepc=pc, mcause, mtval, MPIE<-MIE, MIE<-0, MPP stays M;
             * synchronous exceptions always jump to mtvec.base (direct/vectored-independent). */
            s->csr_mepc=pc & ~1u;
            s->csr_mcause=trap_cause & 0xFu;
            s->csr_mtval=trap_tval;
            s->csr_mstatus_mpie=s->csr_mstatus_mie;
            s->csr_mstatus_mie=0;
            next=s->csr_mtvec_base; rfi_next=seq;
            wen=0; wv=0; mwe=0; mmask=0; maddr=0; mdata=0;
            cwe=0; ccmd=0; caddr=0; cdata=0; mask_rdd=0;
        }

        if(rd==0) wen=0;               /* x0 never written */
    r->order=order; r->pc=pc; r->pc_next=rfi_next;
    r->rd_addr = wen?rd:0; r->rd_wdata = wen?wv:0;
    r->trap=(uint32_t)trap; r->insn=insn; r->timing_csr=(uint32_t)mask_rdd;
    r->mem_we=mwe; r->mem_wmask=mmask; r->mem_addr=maddr; r->mem_wdata=mdata;
    r->csr_we=cwe; r->csr_wcmd=ccmd; r->csr_waddr=caddr; r->csr_wdata=cdata;
    if(wen) x[rd]=wv;
    x[0]=0;
    s->order=order+1;
    s->pc=next;
}
