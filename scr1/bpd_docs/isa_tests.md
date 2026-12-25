# SCR1 BPU — RISC-V ISA pretests (T-C26, M3): L2 lock-step DUT vs ISS

| | |
|---|---|
| **Scope** | 56 self-checking RISC-V ISA pretests (`rv32ui` / `rv32mi` / `rv32um` / `rv32uc`) |
| **Plan refs** | §4.3 T-C26, §12.1 M3; BPU-F-019/024 (L2 architectural equivalence) |
| **Result** | **56/56 PASS, 0 mismatches, 0 failed memory compares** on the **baseline `71a681a`** (clean run 2026-12-25: **14 592 instructions, 68 trap records, 56/56 memory images**; same 56 ISA tests and identical counts as before; log `/tmp/int4_logs/isa.log`; BPU L2 on the same tree **83/83**, imem **498/498**, dmem **498/498**, core UVM **101/101**). Historical: `171a073` (2026-12-25, log `/tmp/int3_logs/isa.log`): 56/56, BPU L2 69/69, imem/dmem 414/414, core 87/87; fixed-RTL `f9eeb05` (2026-12-24, log `/tmp/fixint_logs/isa.log`): 56/56, BPU L2 62/62, imem/dmem 372/372; C31-baseline 58-test/72-run re-run (2026-12-20, data commit `6382ef0`, log `/tmp/c31int_isa_run.log`): 56/56, 31 s, 14 592 instr, 68 trap, 56/56 memory; 48-test set — 48/48 (`0e6c52c`/`914889b`); 53-test set — 53/53 (`2a91266`; M6/C29 re-run `0d7c20a`); 58-test set — 58/58 (including the 3 C31 IRQ tests `bpu_irq_soft/ext/timer`; cycle 6 — 55/55 on data commit `e08ca8d`) |
| **Verified build** | Current: baseline `71a681a` (fixed RTL unchanged == `bpd@7781aa6`; integrated COVLINE + COVTOG: 14 new tests + TB-only memory-model fix `scr1_memory_tb_ahb.sv`), clean run 2026-12-25 on build `872b1f1` (RTL/TB identical; `71a681a` adds docs only). Historical: `171a073` (C31F + WTESTS), clean run 2026-12-25; fixed RTL `f9eeb05` (`bpd` `7c15546`/`7781aa6`, merge `b91cee9`), clean run 2026-12-24; ISS/scripts committed in `02f6327`; ISA 56/56 and BPU 41/41 verified at `484eee4`; C31-baseline re-run 2026-12-20 (`89154fe` + `c31.patch`: ISS IRQ model + 3 tests; RTL baseline unchanged) |
| **Toolchain** | `riscv-none-elf-gcc` 15.2.0 (xpack), riscv-tests at `5f8a4918c6482e65c67a2b7decd5c2af3e3fe0e5` |

**COV2/BINS2 note (2026-12-25; COV2 `6e5aba7`, BINS2 `0b76537`):** neither changes the ISA
baseline — **56/56 PASS**, 14 592 instructions, 68 trap records, 56/56 memory images, BPU
L2 83/83, core UVM 101/101, RTL/TB/tests unchanged. COV2 adds only 4 wait-state coverage
runs (`bpu_wfi_halt`, `bpu_imem_err` × `IMEM_PATTERN=FFFFFFF0/00000000`) to the Verilator
`run_codecov.sh` (same baseline tests, not ISA tests; 139 default + 4 wait = 143 L2); BINS2
adds functional-bin analysis only (diagnostics under `proposals/bins2_diag/`, not baseline).

## 1. What was added

| File | Change |
|---|---|
| [`../sim/rvfi_coverif/rv32_iss.h`](../sim/rvfi_coverif/rv32_iss.h), [`../sim/rvfi_coverif/rv32_iss.c`](../sim/rvfi_coverif/rv32_iss.c) | Opt-in `rv32_set_full_traps()` SCR1 M-mode CSR/trap model. Legacy (default) retire-only behaviour is preserved for existing UVM/reference-model users. |
| [`../sim/bpu_l2/iss_main.c`](../sim/bpu_l2/iss_main.c) | New `--full-traps` flag: continue through trap handlers/`mret` until `--stop`; returns non-zero if the stop PC is not reached. Default mode still stops at the first trap. |
| [`../sim/bpu_l2/l2_compare.py`](../sim/bpu_l2/l2_compare.py) | New `--full-traps` mode: strict all-record comparison (including every trap entry and handler instruction), exact length, both streams must end at `SIM_EXIT`. Default envelope mode is unchanged. |
| [`../sim/bpu_l2/run_l2.sh`](../sim/bpu_l2/run_l2.sh) | Only the ISS binary is now recompiled when `iss_main.c` / `rv32_iss.c/.h` are newer than `$BUILD/iss_main`; comparison and trap-tail rules are unchanged. |
| [`../sim/build_isa_tests.sh`](../sim/build_isa_tests.sh) | Reproducible build of the 56 tests without editing the in-tree Makefile (make command-line overrides, toolchain auto-detect, clean artifacts/`test_info`, ELF-as-hex guard). |
| [`../sim/bpu_l2/run_isa.sh`](../sim/bpu_l2/run_isa.sh) | Full-trap lock-step runner for the 56 ISA tests with TB PASS + memory-image compare. |

No RTL, UVM, formal or BPU test/expectation files were modified.

## 2. Build and run

```bash
cd <repo-root>/pvo_verif_bpd

# 1) Build the 56 ISA tests (default: scr1/build/isa_tests)
./scr1/sim/build_isa_tests.sh
# Overrides:
# RISCV_TESTS=/path/to/riscv-tests ./scr1/sim/build_isa_tests.sh -o /tmp/isa_tests

# 2) Build the L2 Verilator TB at the current HEAD (only needed once / after RTL changes)
./scr1/sim/bpu_l2/build_l2.sh

# 3) Run the 56 ISA tests (full-trap lock-step + memory compare)
./scr1/sim/bpu_l2/run_isa.sh

# Optional: single test / list
./scr1/sim/bpu_l2/run_isa.sh -n "ma_addr add"

# 4) BPU L2 regression (unchanged envelope mode)
./scr1/sim/bpu_l2/run_l2.sh
```

Defaults and environment:

- `build_isa_tests.sh` looks for `RISCV_TESTS` (or `-t <dir>`), else `scr1/dependencies/riscv-tests` if populated, else
  `/home/toast/pvo_scr1/scr1/dependencies/riscv-tests`. It passes `ARCH=imfc`, `inc_dir=scr1/sim/tests/common`,
  `bld_dir=<out>` and toolchain variables on the `make` command line, so the in-tree
  [`../sim/tests/riscv_isa/Makefile`](../sim/tests/riscv_isa/Makefile) is not edited.
- Toolchain auto-detection: `RISCV_GCC` / `RISCV_OBJCOPY` / `RISCV_OBJDUMP` if set, else `riscv-none-elf-*` in
  `PATH`, else the xpack toolchain prefix (auto-detected under `ext/`), else
  `riscv64-unknown-elf-*`. `RISCV_OBJCOPY` **must** include `-O verilog`; the script sets this by default and
  rejects a `.hex` that is actually ELF.
- `run_isa.sh` runs `.hex` images from `scr1/build/isa_tests` (auto-builds that directory if empty). It reuses
  `$BUILD/iss_main` and recompiles it if the ISS sources are newer.
- Evidence binding (same as `run_l2.sh`): the build commit in `$BUILD/verification_commit.txt` must equal the
  worktree HEAD. `ALLOW_COMMIT_MISMATCH=1` bypasses it for docs-only commits; the historical final run used a fresh
  `build_l2.sh` build at `63d875c`; the current clean run uses a fresh build at `872b1f1`
  (RTL/TB identical to `71a681a`, which adds docs only; `/tmp/int4_l2b`, log `/tmp/int4_logs/isa.log`,
  no override needed); the historical `171a073` clean run used a fresh build at `171a073`
  (`/tmp/int3_l2`, log `/tmp/int3_logs/isa.log`); the historical fixed-RTL
  clean run used a fresh build at `f9eeb05` (log `/tmp/fixint_logs/isa.log`). The verification
  edits themselves were initially uncommitted working-tree changes (no commits were made in that task).

## 3. ISS model added for the ISA tests

`rv32_step()` keeps its legacy default after `rv32_reset()`. `iss_main --full-traps` calls
`rv32_set_full_traps(&s, 1)`. The model mirrors the RV32IMC build (`SCR1_CFG_RV32IMC_MAX`) of
`scr1_pipe_csr.sv` / `scr1_pipe_exu.sv` / `scr1_pipe_idu.sv`.

### 3.1 CSRs

| CSR | Address | Behaviour modelled |
|---|---|---|
| `mvendorid` | `0xF11` | read-only, `0x00000000` |
| `marchid` | `0xF12` | read-only, `0x00000008` |
| `mimpid` | `0xF13` | read-only, `0x22011200` |
| `mhartid` | `0xF14` | read-only, `0` (TB `fuse_mhartid = 0`) |
| `mstatus` | `0x300` | read `0x1800 \| MIE<<3 \| MPIE<<7` (MPP hardwired M); reset MIE=0, MPIE=1; write updates MIE/MPIE; exceptions set `MPIE←MIE, MIE←0`; `mret` sets `MIE←MPIE, MPIE←1` |
| `misa` | `0x301` | read `0x40001104` (MXL=1, I, M, C); write accepted and ignored (same as RTL) |
| `mie` | `0x304` | bits 3, 7, 11 stored/read, reset 0 |
| `mtvec` | `0x305` | base bits `[31:6]`, mode bit 0; reset `0x1C0`; exceptions always redirect to base; mode stored/readable |
| `mscratch` | `0x340` | full 32-bit read/write |
| `mepc` | `0x341` | bits `[31:1]`, bit 0 zero (RVC `PC_LSB=1`); trap entry writes `pc & ~1` |
| `mcause` | `0x342` | bit 31 (interrupt) + bits `[3:0]` exception code; trap entry writes code with bit 31 = 0 |
| `mtval` | `0x343` | full 32-bit; trap value per RTL (see 3.2) |
| `mip` | `0x344` | read 0 (IRQ lines idle in these tests), write accepted and ignored |
| `mcounten` | `0x7E0` | bits 0 (CY) and 2 (IR), reset `5` |
| user HPM counters | `0xC00..0xC1F`, `0xC80..0xC9F` | read-only; `instret` = retired order; `cycle`/`time` only via `env.timing_csr` callback (else 0); others 0; write → illegal |
| machine HPM counters | `0xB00..0xB1F`, `0xB80..0xB9F` | read/write; `mcycle`/`minstret` reads as above, write legal (counter write effect not modelled); index 1 (`mtime`/`mtimeh`, `0xB01`/`0xB81`) read and write → illegal |
| `mhpmevent` | `0x320..0x33F` | read 0; writes to `0x320..0x322` illegal, others accepted/ignored |
| anything else | — | illegal instruction (read and/or write), including `medeleg` (`0x302`), S/U CSRs (`0x100..`, `0x180`), `mideleg`, etc. |

CSR instruction semantics follow the EXU request rules: `csrrw/i` reads only when `rd != 0` and always writes;
`csrrs/c` reads always and writes only when the `rs1`/`uimm` field is non-zero. A CSR exception raises
`mcause=2` with `mtval` = the instruction word, suppresses the `rd` write and leaves the CSR unchanged.

Not modelled (reported illegal by the ISS, not accessed by the 56 tests): RTL's IPIC/HDU/TDU CSRs, interrupts and
vectored `mtvec` dispatch, `WFI` wake-up (full mode treats `wfi` as a no-op; it is not reached in these tests),
and write effects on `mcycle`/`minstret`.

### 3.2 Exceptions and RVFI convention

| Event | `mcause` | `mtval` | Notes |
|---|---:|---|---|
| Illegal instruction (bad opcode/funct3/funct7/funct12, shift `shamt[5]`, illegal CSR access) | 2 | instruction word | matches `SCR1_MTVAL_ILLEGAL_INSTR_EN` |
| `ebreak` / `sbreak` / `c.ebreak` | 3 | 0 | |
| Load address misaligned (`lh/lhu` addr&1, `lw` addr&3) | 4 | effective address | trap before memory access and no `rd` write |
| Store address misaligned (`sh` addr&1, `sw` addr&3) | 6 | effective address | trap before memory access, memory unchanged |
| `ecall` (M-mode) | 11 | 0 | SCR1 always reports ECALL from M (no U/S modes) |
| `mret` | — | — | `pc ← mepc`, `MIE←MPIE`, `MPIE←1`, no trap |

For every trapping instruction the RVFI record keeps the DUT convention `pc_next = pc + ilen` (sequential), and
the following step executes at the trap vector. `mret` also reports `pc_next = pc + 4` while the next step is at
`mepc` (matching the tap's `jb_taken=0` path). `fence`/`fence.i` are valid no-ops for exec (legality mirrors IDU;
stores are immediately visible to the ISS fetch, so the self-modifying `fence_i` test matches).

## 4. Comparator and runner rules

- **`run_isa.sh` (`l2_compare.py --full-traps`)**: compares every record of DUT and ISS on all five fields
  (`pc`, `pc_next`, `rd_addr`, `rd_wdata`, `trap`), requires exactly equal stream lengths (after stripping the
  DUT's trailing `SIM_STOP` self-loop), requires both streams to end at `SIM_EXIT` (`0xF4`, `pc_next=0xF8`), and
  always runs the full 1 MiB memory-image compare (`mem_compare.py`). It also requires the TB result line
  `<name>.hex OK PASS` (`a0 == 0` at `SIM_EXIT`) and simulator exit 0.
- **`run_l2.sh` (default envelope, 27 BPU tests)**: unchanged. For non-trapping tests exact length/fields and memory
  compare are enforced. For `bpu_trap` the first trapping record must match and the DUT tail must start at
  `0x1C0`, contain no further trap, and reach `SIM_EXIT`; memory compare is skipped there because the legacy ISS
  stops at the first trap (same as before this change).
- **Self-checking ISA tests**: pass/fail is gated by the TB (`a0` at `SIM_EXIT`) *and* by the full-trap stream/memory
  compare, so handler-side checks (`mcause`, `mepc`, `mtval`) and the trap-vector path are also compared instruction
  by instruction.

## 5. Results (final run, build commit `63d875c`; revalidated on baseline `71a681a`)

Command: `./scr1/sim/bpu_l2/run_isa.sh` — **56 passed, 0 failed**, 14,592 instructions compared, 0 mismatches,
56/56 memory images identical (262,144 words each). **Revalidated clean on baseline `71a681a`**
(2026-12-25, `/tmp/int4_l2b` build, log `/tmp/int4_logs/isa.log`): **56/56 PASS, 14,592 instructions, 68 trap
records, 56/56 memory images — identical totals.** Historical: `171a073` revalidation (2026-12-25,
log `/tmp/int3_logs/isa.log`) and fixed-RTL `f9eeb05` revalidation (2026-12-24,
log `/tmp/fixint_logs/isa.log`) gave the same totals. Per-test numbers in the tables below are from the
original `63d875c` run and are unchanged by the revalidations. Totals by trap activity: `ma_addr` 10 trap records
(9 misaligned load/store traps + final pass `ecall`); `illegal`, `sbreak`, `shamt` 2 each (exception + final pass
`ecall`); every other test 1 (final pass `ecall`).

### rv32ui (39 tests)

| Test | Instructions compared | Trap records | Mismatches | Memory image | Result |
|---|---:|---:|---:|---|---|
| `add` | 457 | 1 | 0 | PASS | PASS |
| `addi` | 234 | 1 | 0 | PASS | PASS |
| `and` | 477 | 1 | 0 | PASS | PASS |
| `andi` | 190 | 1 | 0 | PASS | PASS |
| `auipc` | 52 | 1 | 0 | PASS | PASS |
| `beq` | 283 | 1 | 0 | PASS | PASS |
| `bge` | 301 | 1 | 0 | PASS | PASS |
| `bgeu` | 326 | 1 | 0 | PASS | PASS |
| `blt` | 283 | 1 | 0 | PASS | PASS |
| `bltu` | 308 | 1 | 0 | PASS | PASS |
| `bne` | 283 | 1 | 0 | PASS | PASS |
| `fence_i` | 276 | 1 | 0 | PASS | PASS |
| `jal` | 47 | 1 | 0 | PASS | PASS |
| `jalr` | 107 | 1 | 0 | PASS | PASS |
| `lb` | 213 | 1 | 0 | PASS | PASS |
| `lbu` | 213 | 1 | 0 | PASS | PASS |
| `lh` | 225 | 1 | 0 | PASS | PASS |
| `lhu` | 232 | 1 | 0 | PASS | PASS |
| `lui` | 57 | 1 | 0 | PASS | PASS |
| `lw` | 235 | 1 | 0 | PASS | PASS |
| `or` | 480 | 1 | 0 | PASS | PASS |
| `ori` | 197 | 1 | 0 | PASS | PASS |
| `sb` | 386 | 1 | 0 | PASS | PASS |
| `sh` | 439 | 1 | 0 | PASS | PASS |
| `simple` | 33 | 1 | 0 | PASS | PASS |
| `sll` | 485 | 1 | 0 | PASS | PASS |
| `slli` | 233 | 1 | 0 | PASS | PASS |
| `slt` | 451 | 1 | 0 | PASS | PASS |
| `slti` | 229 | 1 | 0 | PASS | PASS |
| `sltiu` | 229 | 1 | 0 | PASS | PASS |
| `sltu` | 451 | 1 | 0 | PASS | PASS |
| `sra` | 504 | 1 | 0 | PASS | PASS |
| `srai` | 248 | 1 | 0 | PASS | PASS |
| `srl` | 498 | 1 | 0 | PASS | PASS |
| `srli` | 242 | 1 | 0 | PASS | PASS |
| `sub` | 449 | 1 | 0 | PASS | PASS |
| `sw` | 447 | 1 | 0 | PASS | PASS |
| `xor` | 479 | 1 | 0 | PASS | PASS |
| `xori` | 199 | 1 | 0 | PASS | PASS |

### rv32mi (8 tests)

| Test | Instructions compared | Trap records | Mismatches | Memory image | Result |
|---|---:|---:|---:|---|---|
| `csr` | 114 | 1 | 0 | PASS | PASS |
| `illegal` | 71 | 2 | 0 | PASS | PASS |
| `ma_addr` | 256 | 10 | 0 | PASS | PASS |
| `ma_fetch` | 87 | 1 | 0 | PASS | PASS |
| `mcsr` | 52 | 1 | 0 | PASS | PASS |
| `sbreak` | 57 | 2 | 0 | PASS | PASS |
| `scall` | 50 | 1 | 0 | PASS | PASS |
| `shamt` | 59 | 2 | 0 | PASS | PASS |

### rv32um (8 tests)

| Test | Instructions compared | Trap records | Mismatches | Memory image | Result |
|---|---:|---:|---:|---|---|
| `div` | 88 | 1 | 0 | PASS | PASS |
| `divu` | 89 | 1 | 0 | PASS | PASS |
| `mul` | 451 | 1 | 0 | PASS | PASS |
| `mulh` | 451 | 1 | 0 | PASS | PASS |
| `mulhsu` | 451 | 1 | 0 | PASS | PASS |
| `mulhu` | 451 | 1 | 0 | PASS | PASS |
| `rem` | 88 | 1 | 0 | PASS | PASS |
| `remu` | 88 | 1 | 0 | PASS | PASS |

### rv32uc (1 test)

| Test | Instructions compared | Trap records | Mismatches | Memory image | Result |
|---|---:|---:|---:|---|---|
| `rvc` | 211 | 1 | 0 | PASS | PASS |

### BPU L2 regression

Current baseline (`71a681a`, 83 BPU tests): `./scr1/sim/bpu_l2/run_l2.sh` — **83/83 PASS**
(full-trap + 1 MiB memory; log `/tmp/int4_logs/l2_full.log`), including the 14 new tests
(6 COVLINE `bpu_tdu_trigger`, `bpu_tdu_dtrigger`, `bpu_illegal_csr`, `bpu_wfi_halt`,
`bpu_imem_err`, `bpu_dmem_err` + 8 COVTOG `bpu_btb_toggle`, `bpu_ibtb_toggle`,
`bpu_addr_toggle`, `bpu_ras_toggle`, `bpu_data_toggle`, `bpu_straddle_toggle`,
`bpu_mret_toggle`, `bpu_trap_csr`); I-side wait sweep **498/498** (6 patterns × 83) and
D-side sweep **498/498** (logs `/tmp/int4_logs/sweep_imem.log`,
`/tmp/int4_logs/sweep_dmem.log`). Historical `171a073` (69 BPU tests): 69/69, imem/dmem
414/414; fixed-RTL `f9eeb05` (62 BPU tests): 62/62, imem/dmem 372/372; C31-baseline 58/58
(imem 345/348 then because D-01 was open); original run **41 passed, 0 failed**; 48-test
set 48/48, 53-test set 53/53. No BPU test or expectation was changed. Note: the first
imem-sweep log `/tmp/int3_logs/sweep_imem.log` is a bad-run artifact (wrong nested 6×6
command + concurrent workdir race); the canonical `171a073` clean rerun is
`sweep_imem_clean.log` (**414/414**, `IMEM_RC=0`). On the current baseline the canonical
sweep logs are `/tmp/int4_logs/sweep_imem.log` and `sweep_dmem.log` (**498/498** each).

## 6. Negative controls ("teeth") executed on the final logs

All synthetic corruptions below were detected (non-zero comparator exit):

| Stream/mode | Corruption | Detection |
|---|---|---|
| ISA full-trap (`ma_addr`, 10 traps) | flip `rd_wdata` of a normal record | `MISMATCH #3 field rd_wdata` |
| ISA full-trap | change `pc_next` of a trap record | `MISMATCH #26 field pc_next` |
| ISA full-trap | drop `trap` flag on a trap record | `MISMATCH #26 field trap` |
| ISA full-trap | truncate stream after last trap | `stream length mismatch: dut=254 ref=256` |
| ISA full-trap | flip handler `mcause` read result | `MISMATCH #27 field rd_wdata` |
| BPU envelope (`bpu_trap`) | corrupt trap record field | `MISMATCH #55 ... trap=1` |
| BPU envelope | remove DUT trap tail | `DUT trap tail is empty` |
| BPU envelope | wrong trap-tail start PC | `trap tail starts at pc=0x1c4, expected 0x1c0` |
| BPU envelope | inject second trap in tail | `trap tail contains 1 further trap record(s)` |
| BPU envelope | truncate tail before `SIM_EXIT` | `trap tail does not reach SIM_EXIT` |
| BPU non-trap (`bpu_safe`) | remove last executed record | `stream length mismatch` |
| Memory image (`ma_addr`) | flip one word in `.mem` | `MEM MISMATCH word 100` |

## 7. Coverage notes and limitations (honest exclusions)

These are properties of the standard 56-test set under this RV32IMC configuration, not comparator relaxations:

- **`ma_fetch` does not take a misaligned-fetch trap.** With RVC enabled, `jalr`/`jal`/branches to 2-byte-aligned
  targets are legal, so tests 2/4/5/6 run through without trapping; test 8 reads `misa.C`, sees it is not writable
  (`csrci misa` is ignored by RTL), and branches to `pass`. The 87 compared records cover target masking and
  control flow, and the only trap is the final `ecall`. No RVC-disabled misaligned-fetch configuration was run.
- **`csr` only covers the M-mode/machine-alias part.** The `rv32mi` test includes `rv64si/csr.S` with S-mode symbols
  renamed to M-mode. Because `misa.U = 0` and `mstatus.MPP` is hardwired to M, the test takes the early `finish`
  path after the `mscratch` CSRRW/CSRRS/CSRRC/CSRRWI/CSRRSI/CSRRCI cases (tests 2–12, 20–21); the user-mode,
  FP/`mstatus.FS`, `cycle` write and privileged `sstatus` cases (13–15) are not executed. Consequently illegal CSR
  access and privilege traps are implemented in the ISS per RTL but are **not exercised** by these 56 tests.
- **`illegal` covers `.word 0` only.** The S-mode-specific `wfi`/`sfence.vma`/`sptbr`/`sret`/`TW`/`TVM`/`TSR`
  exception cases are skipped because clearing `mstatus.MPP` has no effect (MPP is hardwired M). `mtval` is accepted
  by the handler as 0 or the instruction word; RTL supplies the instruction word and the ISS matches it.
- **`scall` reaches `_report` directly.** The M-mode `ecall` (cause 11) is caught by `trap_vector` before its
  `mtvec_handler` dispatch, so the test's own handler is not entered; the full-trap compare still verifies the trap
  record and the `mcause` value read by `trap_vector` (11), while `mepc` for this ecall is not read by the test.
- **`ma_addr` covers RV32 misaligned accesses only**: tests 2–6 loads and 22–25 stores (RV64 `lwu`/`ld`/`sd` cases
  are compiled out). All 9 traps are compared and the handler checks cause/epc/mtval.
- **`mcsr`** checks `misa`, `mhartid`, read-only info CSRs, and accepted writes to `mtvec`/`mepc`; it does not test
  illegal CSR writes or `mcycle`/`minstret` writes.
- **CSR read timing**: `cycle`/`time` and writes to `mcycle`/`minstret` are not modelled deterministically (the ISS
  exposes `env.timing_csr` as before); none of the executed paths in these 56 tests read or write them.
- **Compressed-instruction corner cases**: the RV32C expansion covers the standard RV32C integer subset exercised by
  `rvc`; reserved encodings (e.g. compressed shift with `shamt[5]=1`, `rd=0` hints) are not specially trapped.
- **Memory compare**: all 56 tests only touch RAM (no MMIO stores), so the full 1 MiB image matches exactly. The
  ISS memory model excludes the simulation MMIO page (`0xF000_0000`) and the timer block (`0x0049_0000`) as before;
  future tests writing MMIO would require excluding those addresses from memory compare.
- **Wait-state sweep**: the ISA run used `imem_pattern=dmem_pattern=FFFFFFFF`. A wait-state sweep of the ISA set
  was not performed: the existing `run_l2_sweep.sh` calls `run_l2.sh` in envelope mode, so sweeping the ISA tests
  would need a full-trap-aware sweep wrapper. (The BPU set was swept 6×6 on the current baseline: imem 498/498,
  dmem 498/498; `171a073` 414/414 each; C31F reported its 5 new tests passed a 6×6 sweep in isolation.)
- **New BPU directed tests (outside the 56 ISA pretests):** COVLINE adds
  `bpu_illegal_csr`, `bpu_tdu_trigger`, `bpu_tdu_dtrigger`, `bpu_wfi_halt`, `bpu_imem_err`,
  `bpu_dmem_err`, and COVTOG adds 8 toggle tests; they exercise some of the classes listed
  above (illegal CSR access, TDU triggers, WFI halt/wake, access faults) at the BPU-test
  level, but they are not part of this 56-test ISA pretest set and do not change its
  exclusions.
- **UVM core scoreboard** still uses the legacy ISS mode/envelope logic (out of this task's edit scope:
  `scr1/tb/uvm/**`); its ISS is source-compatible and unchanged in behaviour unless it calls
  `rv32_set_full_traps`.

## 8. Remaining work

1. Lead/owner to review and commit the verification changes above (historical: not committed at the time of
   the original task; the fixed-RTL verification collateral is committed in `f9eeb05`, C31F/WTESTS in
   `171a073`, and COVLINE/COVTOG + TB-only memory-model fix in `71a681a`).
2. Optional: extend the standard set or add directed tests for CSR illegal/privilege accesses (`csrrw cycle`,
   `sstatus` from U, `medeleg`/unimplemented CSRs), RVC-disabled misaligned fetch, and `mcycle`/`minstret` writes to
   close the coverage gaps listed in §7.
3. Optional: add a full-trap-aware wait-state sweep for the ISA tests, and consider running the UVM core tests with
   `rv32_set_full_traps` if full handler comparison is wanted there (requires changes in the UVM owner's zone).
4. Re-run `build_l2.sh`, `run_l2.sh`, `run_isa.sh` after any RTL or ISS change; keep the build-vs-HEAD binding current.
