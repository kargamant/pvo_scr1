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
static uint32_t irq_pending = (1u << 7);   /* timer_irq is 1 right after reset */
static uint64_t mtimecmp = 0;              /* mtimecmp reset value */

static void update_mtip(void) {
    if (mtimecmp == 0) irq_pending |= (1u << 7);
    else               irq_pending &= ~(1u << 7);
}

static uint32_t ld(void *ctx, uint32_t a, int n) {
    (void)ctx; uint32_t v = 0;
    for (int i = n - 1; i >= 0; i--) v = (v << 8) | mem[(a + i) & (MEM_BYTES - 1)];
    return v;
}
static void st(void *ctx, uint32_t a, int n, uint32_t v) {
    (void)ctx;
    /* Do not mirror SIM MMIO or timer registers into RAM: 0xF0000200 masked to the
     * 1 MiB array would overwrite mem[0x200] (the reset vector). Track the IRQ lines
     * exactly like the TB/timer (see iss_main.c). */
    if ((a & 0xFFFFF000u) == 0xF0000000u) {
        if (a == 0xF0000200u) {
            if (v & 1u) irq_pending |= (1u << 3); else irq_pending &= ~(1u << 3);
        } else if (a == 0xF0000100u) {
            if (v & 1u) irq_pending |= (1u << 11); else irq_pending &= ~(1u << 11);
        }
        return;
    }
    if (a >= 0x00490000u && a < 0x00490020u) {
        if (a == 0x00490010u) {
            mtimecmp = (mtimecmp & 0xFFFFFFFF00000000ULL) | (uint64_t)v;
            update_mtip();
        } else if (a == 0x00490014u) {
            mtimecmp = (mtimecmp & 0x00000000FFFFFFFFULL) | ((uint64_t)v << 32);
            update_mtip();
        }
        return;
    }
    for (int i = 0; i < n; i++) { mem[(a + i) & (MEM_BYTES - 1)] = v & 0xff; v >>= 8; }
}
static int tcsr(void *ctx, uint32_t csr, uint64_t order, uint32_t *v) {
    (void)ctx; (void)csr; (void)order; (void)v; return 0;
}
static rv32_env_t env = { ld, st, tcsr, 0 };

void iss_init(int reset_pc) {
    memset(mem, 0, sizeof mem);
    rv32_reset(&iss, &env, (uint32_t)reset_pc);
    rv32_set_full_traps(&iss, 1);   /* full CSR/trap/IRQ model for lock-step */
    irq_pending = (1u << 7); mtimecmp = 0;
    last_pc = last_pc_next = last_rd_addr = last_rd_wdata = last_trap = 0;
}

void iss_reset(int reset_pc) {
    rv32_reset(&iss, &env, (uint32_t)reset_pc);   // keeps the loaded memory
    rv32_set_full_traps(&iss, 1);
    irq_pending = (1u << 7); mtimecmp = 0;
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
    rv32_set_irq(&iss, irq_pending);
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
