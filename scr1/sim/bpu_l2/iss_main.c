/* iss_main.c - L2 reference stream for the SCR1 RVFI tap.
 *
 * Loads a Verilog hex image ($readmemh format, byte addressed), executes it with the
 * compact RV32IMC ISS (rv32_iss.c) from the SCR1 reset vector and prints the same line
 * format as the TB tap:
 *     RVFI <order> <pc> <pc_next> <rd_addr> <rd_wdata> <trap>
 *
 * Usage: iss_main <image.hex> [--reset 0x200] [--max 20000000] [--stop 0xf8]
 * Stops at --stop (default SCR1 SIM_EXIT 0xF8) or at the first trapping instruction.
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <ctype.h>
#include "rv32_iss.h"

#define MEM_BYTES (1u << 20)
static uint8_t mem[MEM_BYTES];

static uint32_t ld(void *ctx, uint32_t a, int n) {
    (void)ctx; uint32_t v = 0;
    for (int i = n - 1; i >= 0; i--) v = (v << 8) | mem[(a + i) & (MEM_BYTES - 1)];
    return v;
}
static void st(void *ctx, uint32_t a, int n, uint32_t v) {
    (void)ctx;
    /* Simulation MMIO (SIM_PRINT/SOFT_IRQ/EXT_IRQ at 0xF000_0000..0xF000_02FF) and the
     * SCR1 timer registers (0x0049_0000..0x0049_0017) are handled by the TB/router, not
     * by RAM; do not mirror them into the memory image. */
    if ((a & 0xFFFFF000u) == 0xF0000000u) return;
    if (a >= 0x00490000u && a < 0x00490020u) return;
    for (int i = 0; i < n; i++) { mem[(a + i) & (MEM_BYTES - 1)] = v & 0xff; v >>= 8; }
}
static int tcsr(void *ctx, uint32_t csr, uint64_t order, uint32_t *v) {
    (void)ctx; (void)csr; (void)order; (void)v; return 0;
}

int main(int argc, char **argv) {
    if (argc < 2) { fprintf(stderr, "usage: %s <image.hex> [--reset 0x200] [--max N] [--stop 0xf8]\n", argv[0]); return 2; }
    uint32_t reset = 0x200, stop = 0xf8; long max = 20000000;
    const char *dump_mem = NULL;
    for (int i = 2; i + 1 < argc; i += 2) {
        if (!strcmp(argv[i], "--reset")) reset = (uint32_t)strtoul(argv[i+1], NULL, 0);
        else if (!strcmp(argv[i], "--max")) max = strtol(argv[i+1], NULL, 0);
        else if (!strcmp(argv[i], "--stop")) stop = (uint32_t)strtoul(argv[i+1], NULL, 0);
        else if (!strcmp(argv[i], "--dump-mem")) dump_mem = argv[i+1];
        else { fprintf(stderr, "unknown option %s\n", argv[i]); return 2; }
    }
    memset(mem, 0, sizeof mem);
    FILE *f = fopen(argv[1], "r");
    if (!f) { perror(argv[1]); return 1; }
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
    long n = 0;
    while (s.pc != stop && n < max) {
        rv32_step(&s, &r);
        printf("RVFI %llu %u %u %u %u %u\n", (unsigned long long)r.order, r.pc, r.pc_next,
               r.rd_addr, r.rd_wdata, r.trap);
        n++;
        if (r.trap) { fprintf(stderr, "iss: stop at trap (order %llu pc %u)\n",
                              (unsigned long long)r.order, r.pc); break; }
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
    return 0;
}
