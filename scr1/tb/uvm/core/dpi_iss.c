/* dpi_iss.c - DPI bridge to the rv32imc ISA model (rv32_iss.c) for the UVM scoreboard.
 *
 * One instruction per iss_step(); the retired fields are fetched through getters so no
 * output-argument marshalling is needed (safer across simulators/Verilator versions). */
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <ctype.h>
#include <stdlib.h>
#include "rv32_iss.h"

// The simulator wrapper calls these by their C names, so keep C linkage even though
// Verilator compiles the file as C++.
#ifdef __cplusplus
extern "C" {
#endif

#define MEM_BYTES (1u << 20)
static uint8_t  mem[MEM_BYTES];
static rv32_iss_t  iss;
static rv32_retire_t ret;
static uint32_t last_pc, last_pc_next, last_rd_addr, last_rd_wdata, last_trap;
/* Timer / IPIC state observed through the TB MMIO windows (SCR1 timer at 0x0049_0000
 * and the simulation page at 0xF000_0000). mtime is modelled as programming-visible
 * state: writes/reads and the mtime>=mtimecmp comparator follow scr1_timer.sv; the
 * per-cycle increment/divider is not modelled by this timing-free ISS, so tests that
 * need an exact mtime value stop the timer (MTIME_CTRL.EN=0) before programming it. */
static uint32_t irq_lines = 0;             /* raw external IRQ lines (SIM_EXT_IRQ_ADDR) */
static uint32_t soft_irq = 0;              /* SIM_SOFT_IRQ_ADDR bit 0 */
static uint32_t timer_irq = 1;             /* timer_irq is 1 after reset (mtimecmp=0) */
static uint64_t mtime = 0, mtimecmp = 0;
static uint32_t timer_en = 1, timer_clksrc = 0, timer_div = 0;

static void timer_reset(void) {
    irq_lines = 0; soft_irq = 0; timer_irq = 1;
    mtime = 0; mtimecmp = 0; timer_en = 1; timer_clksrc = 0; timer_div = 0;
}
/* scr1_timer.sv: timer_irq is set when mtime>=mtimecmp while 0; when it is already 1
 * it is only re-evaluated on a write to mtimecmp (sticky otherwise). */
static void update_timer_irq(int cmp_written) {
    int cmp = (mtime >= mtimecmp);
    if (!timer_irq || cmp_written) timer_irq = cmp ? 1u : 0u;
}
static uint32_t irq_pending_bits(void) {
    return (soft_irq ? (1u << 3) : 0u) | (timer_irq ? (1u << 7) : 0u);
}

static uint32_t ld(void *ctx, uint32_t a, int n) {
    (void)ctx; uint32_t v = 0;
    if (n == 4 && !(a & 3u)) {
        if (a == 0xF0000200u) return soft_irq & 1u;
        if (a == 0xF0000100u) return irq_lines & 0xFFFFu;
        if (a >= 0x00490000u && a < 0x00490020u) {
            switch (a) {
                case 0x00490000u: return (timer_clksrc << 1) | (timer_en & 1u);
                case 0x00490004u: return timer_div & 0x3FFu;
                case 0x00490008u: return (uint32_t)mtime;
                case 0x0049000Cu: return (uint32_t)(mtime >> 32);
                case 0x00490010u: return (uint32_t)mtimecmp;
                case 0x00490014u: return (uint32_t)(mtimecmp >> 32);
                default: return 0u;
            }
        }
    }
    for (int i = n - 1; i >= 0; i--) v = (v << 8) | mem[(a + i) & (MEM_BYTES - 1)];
    return v;
}
static void st(void *ctx, uint32_t a, int n, uint32_t v) {
    (void)ctx;
    /* Simulation MMIO (SIM_PRINT/SOFT_IRQ/EXT_IRQ) and timer registers are not RAM;
     * do not mirror them into the 1 MiB memory image. */
    if ((a & 0xFFFFF000u) == 0xF0000000u) {
        if (a == 0xF0000200u) soft_irq = v & 1u;
        else if (a == 0xF0000100u) irq_lines = v & 0xFFFFu;
        return;
    }
    if (n == 4 && !(a & 3u) && a >= 0x00490000u && a < 0x00490020u) {
        switch (a) {
            case 0x00490000u: timer_en = v & 1u; timer_clksrc = (v >> 1) & 1u; break;
            case 0x00490004u: timer_div = v & 0x3FFu; break;
            case 0x00490008u: mtime = (mtime & 0xFFFFFFFF00000000ULL) | (uint64_t)v;
                              update_timer_irq(0); break;
            case 0x0049000Cu: mtime = (mtime & 0x00000000FFFFFFFFULL) | ((uint64_t)v << 32);
                              update_timer_irq(0); break;
            case 0x00490010u: mtimecmp = (mtimecmp & 0xFFFFFFFF00000000ULL) | (uint64_t)v;
                              update_timer_irq(1); break;
            case 0x00490014u: mtimecmp = (mtimecmp & 0x00000000FFFFFFFFULL) | ((uint64_t)v << 32);
                              update_timer_irq(1); break;
            default: break;
        }
        return;
    }
    for (int i = 0; i < n; i++) { mem[(a + i) & (MEM_BYTES - 1)] = v & 0xff; v >>= 8; }
}
static int tcsr(void *ctx, uint32_t csr, uint64_t order, uint32_t *v) {
    (void)ctx; (void)csr; (void)order; (void)v; return 0;
}
static rv32_env_t env = { ld, st, tcsr, 0 };

static void apply_mem_err_env(void) {
    const char *e; uint32_t ilo=0, ihi=0, dlo=0, dhi=0;
    if ((e = getenv("IMEM_ERR_LO")) != NULL) {
        ilo = (uint32_t)strtoul(e, NULL, 16);
        e = getenv("IMEM_ERR_HI");
        ihi = (e != NULL) ? (uint32_t)strtoul(e, NULL, 16) : ilo + 4u;
    }
    if ((e = getenv("DMEM_ERR_LO")) != NULL) {
        dlo = (uint32_t)strtoul(e, NULL, 16);
        e = getenv("DMEM_ERR_HI");
        dhi = (e != NULL) ? (uint32_t)strtoul(e, NULL, 16) : dlo + 4u;
    }
    rv32_set_mem_err(&iss, ilo, ihi, dlo, dhi);
}

void iss_init(int reset_pc) {
    memset(mem, 0, sizeof mem);
    rv32_reset(&iss, &env, (uint32_t)reset_pc);
    rv32_set_full_traps(&iss, 1);   /* full CSR/trap/IRQ model for lock-step */
    apply_mem_err_env();
    timer_reset();
    last_pc = last_pc_next = last_rd_addr = last_rd_wdata = last_trap = 0;
}

void iss_reset(int reset_pc) {
    rv32_reset(&iss, &env, (uint32_t)reset_pc);   // keeps the loaded memory
    rv32_set_full_traps(&iss, 1);
    apply_mem_err_env();
    timer_reset();
}

void iss_load(int addr, int data) {
    st(0, (uint32_t)addr, 4, (uint32_t)data);
}

/* Load a Verilog hex image ($readmemh format with @records and 2-digit byte tokens)
 * straight into the ISS memory. Parsing in C avoids relying on $readmemh's element
 * granularity for a byte array, which differs between simulators. */
int iss_load_file(const char *path) {
    FILE *f = fopen(path, "r");
    if (!f) return 0;
    char line[4096];
    uint32_t addr = 0;
    while (fgets(line, sizeof line, f)) {
        char *p = line;
        while (*p == ' ' || *p == '\t') p++;
        if (*p == '@') { addr = (uint32_t)strtoul(p + 1, NULL, 16); continue; }
        while (*p && *p != '\n') {
            while (*p == ' ' || *p == '\t') p++;
            if (!isxdigit((unsigned char)*p)) break;
            unsigned b;
            if (sscanf(p, "%2x", &b) != 1) break;
            mem[addr & (MEM_BYTES - 1)] = (uint8_t)b;
            addr++; p += 2;
        }
    }
    fclose(f);
    return 1;
}

void iss_step(void) {
    rv32_set_irq(&iss, irq_pending_bits());
    rv32_set_irq_lines(&iss, irq_lines);
    rv32_set_time(&iss, mtime);
    rv32_step(&iss, &ret);
    last_pc      = ret.pc;
    last_pc_next = ret.pc_next;
    last_rd_addr = ret.rd_addr;
    last_rd_wdata= ret.rd_wdata;
    last_trap    = ret.trap;
}

int iss_pc(void)      { return (int)last_pc; }
int iss_pc_next(void) { return (int)last_pc_next; }
int iss_rd_addr(void) { return (int)last_rd_addr; }
int iss_rd_wdata(void){ return (int)last_rd_wdata; }
int iss_trap(void)    { return (int)last_trap; }
#ifdef __cplusplus
}
#endif
