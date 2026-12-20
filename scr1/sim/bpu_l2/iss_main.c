/* iss_main.c - L2 reference stream for the SCR1 RVFI tap.
 *
 * Loads a Verilog hex image ($readmemh format, byte addressed), executes it with the
 * compact RV32IMC ISS (rv32_iss.c) from the SCR1 reset vector and prints the same line
 * format as the TB tap:
 *     RVFI <order> <pc> <pc_next> <rd_addr> <rd_wdata> <trap>
 *
 * Usage: iss_main <image.hex> [--reset 0x200] [--max 20000000] [--stop 0xf8]
 *                 [--dump-mem <file>] [--full-traps]
 * Stops at --stop (default SCR1 SIM_EXIT 0xF8). By default it also stops at the first
 * trapping instruction (the legacy BPU L2 envelope mode). With --full-traps the SCR1
 * CSR/trap model is enabled: trap entry, handlers, mret and all subsequent instructions
 * are executed and emitted until --stop, so the whole stream can be compared.
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <ctype.h>
#include "rv32_iss.h"

#define MEM_BYTES (1u << 20)
static uint8_t mem[MEM_BYTES];

static uint32_t irq_pending = (1u << 7);   /* timer_irq is 1 right after reset */
static uint64_t mtimecmp = 0;              /* mtimecmp reset value */

static void update_mtip(void) {
    if (mtimecmp == 0) irq_pending |= (1u << 7);   /* mtime >= 0 -> pending */
    else               irq_pending &= ~(1u << 7);
}

static uint32_t ld(void *ctx, uint32_t a, int n) {
    (void)ctx; uint32_t v = 0;
    for (int i = n - 1; i >= 0; i--) v = (v << 8) | mem[(a + i) & (MEM_BYTES - 1)];
    return v;
}
static void st(void *ctx, uint32_t a, int n, uint32_t v) {
    (void)ctx;
    /* Simulation MMIO (SIM_PRINT/SOFT_IRQ/EXT_IRQ at 0xF000_0000..0xF000_02FF) and the
     * SCR1 timer registers (0x0049_0000..0x0049_0017) are handled by the TB/router, not
     * by RAM; do not mirror them into the memory image. Track the IRQ lines the way the
     * TB/timer update them: a store to SIM_SOFT_IRQ_ADDR/SIM_EXT_IRQ_ADDR sets the pending
     * bit to the written low bit; a write to MTIMECMPLO/HI updates mtimecmp (mtime itself
     * is not modelled) and MTIP is pending iff mtimecmp == 0 (mtime >= 0). */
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

static void usage(const char *p) {
    fprintf(stderr, "usage: %s <image.hex> [--reset 0x200] [--max N] [--stop 0xf8] "
                    "[--dump-mem file] [--full-traps]\n", p);
}

int main(int argc, char **argv) {
    if (argc < 2) { usage(argv[0]); return 2; }
    const char *image = NULL;
    const char *dump_mem = NULL;
    uint32_t reset = 0x200, stop = 0xf8;
    long max = 20000000;
    int full = 0;
    for (int i = 1; i < argc; i++) {
        if (argv[i][0] != '-' && !image) { image = argv[i]; continue; }
        if (!strcmp(argv[i], "--full-traps")) { full = 1; }
        else if (!strcmp(argv[i], "--reset") && i + 1 < argc) { reset = (uint32_t)strtoul(argv[++i], NULL, 0); }
        else if (!strcmp(argv[i], "--max") && i + 1 < argc) { max = strtol(argv[++i], NULL, 0); }
        else if (!strcmp(argv[i], "--stop") && i + 1 < argc) { stop = (uint32_t)strtoul(argv[++i], NULL, 0); }
        else if (!strcmp(argv[i], "--dump-mem") && i + 1 < argc) { dump_mem = argv[++i]; }
        else { fprintf(stderr, "unknown option %s\n", argv[i]); usage(argv[0]); return 2; }
    }
    if (!image) { usage(argv[0]); return 2; }
    memset(mem, 0, sizeof mem);
    FILE *f = fopen(image, "r");
    if (!f) { perror(image); return 1; }
    char line[4096]; uint32_t addr = 0;
    while (fgets(line, sizeof line, f)) {
        char *p = line;
        while (*p == ' ' || *p == '\t') p++;
        if (*p == '@') { addr = (uint32_t)strtoul(p + 1, NULL, 16); continue; }
        while (*p && *p != '\n') {
            while (*p == ' ' || *p == '\t') p++;
            if (!isxdigit((unsigned char)*p)) break;
            unsigned b; if (sscanf(p, "%2x", &b) != 1) break;
            mem[addr & (MEM_BYTES - 1)] = (uint8_t)b;
            addr++; p += 2;
        }
    }
    fclose(f);

    rv32_iss_t s; rv32_retire_t r;
    rv32_env_t env = { ld, st, tcsr, NULL };
    rv32_reset(&s, &env, reset);
    rv32_set_full_traps(&s, full);
    irq_pending = (1u << 7); mtimecmp = 0;   /* timer_irq=1 after reset (mtimecmp=0) */
    long n = 0;
    int stopped_trap = 0;
    while (s.pc != stop && n < max) {
        rv32_set_irq(&s, irq_pending);
        rv32_step(&s, &r);
        printf("RVFI %llu %u %u %u %u %u\n", (unsigned long long)r.order, r.pc, r.pc_next,
               r.rd_addr, r.rd_wdata, r.trap);
        n++;
        if (r.trap && !full) {
            fprintf(stderr, "iss: stop at trap (order %llu pc %u)\n",
                    (unsigned long long)r.order, r.pc);
            stopped_trap = 1;
            break;
        }
    }
    int rc = 0;
    if (!stopped_trap && s.pc != stop) {
        fprintf(stderr, "iss: did not reach stop pc 0x%x after %ld steps (pc=0x%x)\n",
                stop, n, s.pc);
        rc = 1;
    }
    if (dump_mem) {
        FILE *mf = fopen(dump_mem, "w");
        if (!mf) { perror(dump_mem); return 1; }
        for (uint32_t a = 0; a < MEM_BYTES; a += 4) {
            uint32_t w = (uint32_t)mem[a] | ((uint32_t)mem[a+1] << 8)
                       | ((uint32_t)mem[a+2] << 16) | ((uint32_t)mem[a+3] << 24);
            fprintf(mf, "%08x\n", w);
        }
        fclose(mf);
    }
    return rc;
}
