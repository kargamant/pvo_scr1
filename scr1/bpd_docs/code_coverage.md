# M6: Code Coverage (Verilator 5.055)

**Scope:** plan §5.3 / §12.1 M6 code coverage (line, branch, condition/expression,
toggle, FSM) for BPU predictor blocks + IFU/EXU predictor integration paths.
**Status:** flow implemented and executed at HEAD `c1f4793` (2026-12-18; new data/verification
commit `e08ca8d`) on the **current 111-test L2 set (55 BPU + 56 ISA)**: **111/111 L2
PASS**, 3m10s (`run_codecov.sh --with-isa` exit 0). **Code-coverage targets of §5.3 are
not fully met.** BPU predictor blocks are fully covered for line/branch/expression once
the structurally unreachable points are waived, but toggle is **49.65%**; IFU is 94.57%
line / 93.79% branch / **74.71%** toggle; EXU 91.21% / 88.00% / 76.57% toggle; BPU+IFU+EXU
scope 93.36% / 91.96% / 85.97% / **64.69%** toggle; FSM coverage was not measurable
(Verilator internal error, see §3). The 5 cycle-4/5 tests (`bpu_redirect_occ`,
`bpu_trap_q0`, `bpu_trap_q4`, `bpu_misfetch_occ`, `bpu_overlap_rvi`) closed **1 line
point and 1 branch point** in `scr1_pipe_idu.sv` — the `SCR1_OPCODE_BRANCH`
`default : rvi_illegal = 1'b1;` arm (illegal funct3=010, line 358), hit by
`bpu_trap_q0`'s `.word 0xFF002CE3`; the 2 cycle-6 tests (`bpu_straddle_pair`,
`bpu_misfetch_q4`) closed **no new line/branch/expr point** (the BPU/IFU/EXU uncovered
list `uncovered.txt`, sha256 `6e73a966…`, is byte-identical) and added toggle transitions
(+11 in BPU/IFU/EXU: BTB +10, IFU +1; +17 overall). All uncovered points are listed and
triaged in §5; closing them needs extra tests/TB hooks and/or waivers (§6).

## 1. New files and repository state

| File | Purpose |
|---|---|
| `scr1/sim/run_codecov.sh` | reproducible flow: instrumented L2 build, per-test L2 runs, coverage merge, annotate/lcov/summary |
| `scr1/sim/codecov_report.py` | parses merged `coverage.dat` → `file_coverage.csv`, `coverage_summary.md`, `uncovered.txt`, `uncovered_toggle.txt` |
| `scr1/sim/scr1_ahb_wrapper_cov.c` | copy of the committed Verilator wrapper (`sim/verilator_wrap/scr1_ahb_wrapper.c`) plus `coveragep()->write()` at exit; the committed wrapper is not modified |
| `scr1/bpd_docs/code_coverage.md` | this report |

No RTL (`scr1/src/**`), no tests and no code-coverage scripts were modified by this
re-run (`sim/run_codecov.sh` is comment-only: 55 BPU default). **Scope note:** all numbers
below are from the real run on the tree at HEAD `c1f4793` (2026-12-18, new data commit
`e08ca8d`): **111 tests = 55 BPU tests (43 directed + 12 random, including the 5
cycle-4/5 tests and the 2 cycle-6 tests `bpu_straddle_pair`, `bpu_misfetch_q4`) + 56 ISA
tests**, **111/111 L2 PASS** (logs in `build/codecov/work/logs/`, one DB per test). All
55 BPU and 56 ISA DBs are individually present in `work/cov/`. The previous 109-test run
(53 BPU + 56 ISA, HEAD `20dada3`, `0d7c20a`) and the 104-test run (48 BPU + 56 ISA, HEAD
`2af5a7b`, `9232b25`) are historical; the 48-BPU baseline used for the delta comparison
below was re-merged from the 109 per-test DBs minus the 5 cycle-4/5 tests (104 DBs) and
reproduces the documented 104-test numbers exactly.

## 2. Method

* **Model:** Verilator 5.055 (repo build), L2 testbench
  `sim/bpu_l2/tb_l2.sv` + `rvfi_tap.sv` built from the unmodified committed
  `scr1/src` with the `build_l2.sh` flags
  (`-DSCR1_TRGT_SIMULATION -DSCR1_CFG_RV32IMC_MAX -DSCR1_RVFI_TAP -DSCR1_BP_PROFILE`)
  plus coverage flags:
  `--coverage-line --coverage-toggle --coverage-branch --coverage-expr`.
* **Why a new wrapper:** Verilator coverage data is flushed only when the C++ main
  calls `VerilatedContext::coveragep()->write()`. The committed wrapper
  `sim/verilator_wrap/scr1_ahb_wrapper.c` (used by `build_l2.sh`) does not, so it
  produces no `coverage.dat`. `run_codecov.sh` compiles the new
  `sim/scr1_ahb_wrapper_cov.c` (identical loop + coverage write at exit), leaving the
  committed wrapper untouched.
* **Tests (111-test set):** all **55 BPU tests** (43 directed + 12 random, incl. the
  5 cycle-4/5 tests `bpu_redirect_occ`, `bpu_trap_q0`, `bpu_trap_q4`,
  `bpu_misfetch_occ`, `bpu_overlap_rvi` and the 2 cycle-6 tests `bpu_straddle_pair`,
  `bpu_misfetch_q4`) and all **56 ISA tests** (`--with-isa`), each
  run through the unmodified strict `sim/bpu_l2/run_l2.sh` gate (full-trap ISS
  retire-stream compare, final 1 MiB memory compare, TB `OK PASS`, timeout):
  **111/111 L2 PASS** (logs in `build/codecov/work/logs/`). A separate coverage DB is
  kept per test (`work/cov/<test>.dat`), so tests are individually attributable; all 55
  BPU and 56 ISA DBs are present (111 files).
* **Merge/annotate:**
  `verilator_coverage --write merged.dat cov/*.dat`,
  `--write-info coverage.info merged.dat` (lcov: 37 source files, 42 180 BRDA,
  6 290 DA), `--annotate work/annotate --annotate-all merged.dat`,
  `--report summary,hier merged.dat`.
* **Metrics extraction:** `coverage.dat` records carry `t` = `line` / `branch` /
  `expr` / `toggle` and a hit count. `codecov_report.py` counts hit/total points per
  file; the totals match `verilator_coverage --report summary` exactly (e.g. line
  1275/2006 = 63.56%). `verilator_coverage --report summary` also gives the same
  scope. `line` points are Verilator statement/block points (a line can have more
  than one point); `branch` points are if/case arms and ternary outcomes; `expr`
  points are condition/expression outcome permutations; `toggle` points are
  `0→1`/`1→0` per signal bit.
* **Not measured:** MC/DC; FSM state/arc coverage (see §3); cross-module
  functional coverage (separate CG model and reports).

### Commands

```bash
# build instrumented L2 + 55 BPU + 56 ISA (111 tests) through run_l2.sh + merge + report
bash scr1/sim/run_codecov.sh --with-isa
# expression coverage off (line/toggle/branch only), or custom test set
CODECOV_EXPR=0 bash scr1/sim/run_codecov.sh -n "bpu_safe bpu_ras bpu_ibtb"
# re-merge existing per-test databases and regenerate reports only
bash scr1/sim/run_codecov.sh --no-run --no-build
```

Artifacts (`scr1/build/codecov/work/`): `merged.dat`, `coverage.info`,
`annotate/` (per-line annotated RTL), `verilator_coverage_report.txt`,
`coverage_summary.md`, `file_coverage.csv`, `uncovered.txt`,
`uncovered_toggle.txt`, `logs/<test>.l2.log`, `cov/<test>.dat` (111 files);
`build_info.txt` records HEAD `c1f4793`, run time 2026-12-18T07:18:11Z, Verilator 5.055
and the coverage flags. `uncovered.txt` sha256 is `6e73a966…` (unchanged);
`uncovered_toggle.txt` sha256 is `db45c58b…`.

## 3. Tool limitation: FSM coverage

`--coverage-fsm` is **not usable** on this design with Verilator 5.055: elaboration
aborts with

```
%Error: Internal Error: src/tb/scr1_memory_tb_ahb.sv:55:27: ../V3Number.cpp:1194: toUQuad with 4-state 1'bx
```

(`SCR1_AHB_STATE_ERR = 1'bx`). The same design elaborates and runs cleanly with
`--coverage-line --coverage-toggle --coverage-branch` (+ `--coverage-expr`), so FSM
state/arc coverage is reported as **not measured** rather than 0%. Alternative for
the FSM target: xsim code coverage (`xsim -cc` / xcrg `-cov_db`), or a Verilator
version/flag workaround; neither was run here.

## 4. Results

### 4.1 Totals

| Scope | Line | Branch | Expr | Toggle |
|---|---|---|---|---|
| All instrumented points (RTL+TB) | 63.61% (1276/2006) | 56.72% (1254/2211) | 67.13% (1816/2705) | 52.87% (19593/37056) |
| RTL only (`scr1/src/**`) | 61.89% (1059/1711) | 55.11% (1084/1967) | 66.38% (1692/2549) | 52.57% (17681/33636) |
| BPU predictor blocks (bpred+bht+btb+ibtb+ras) | 95.35% (41/43) | 95.12% (39/41) | 92.45% (49/53) | 49.65% (2151/4332) |
| IFU (`scr1_pipe_ifu.sv`) | 94.57% (87/92) | 93.79% (136/145) | 90.35% (309/342) | 74.71% (1920/2570) |
| EXU (`scr1_pipe_exu.sv`) | 91.21% (83/91) | 88.00% (88/100) | 79.43% (224/282) | 76.57% (2536/3312) |
| BPU+IFU+EXU (plan §5.3 predictor+integration scope) | 93.36% (211/226) | 91.96% (263/286) | 85.97% (582/677) | 64.69% (6607/10214) |

**Effect of the 5 cycle-4/5 tests (53 BPU vs 48 BPU, historical):** line and branch each
gained one point in `scr1_pipe_idu.sv` (coverage counts line 130→131/148 = 87.84%→88.51%,
branch 131→132/149 = 87.92%→88.59%): the `SCR1_OPCODE_BRANCH` `default : rvi_illegal =
1'b1;` arm for illegal funct3 (line 358; 0→1 hit) — hit by `bpu_trap_q0`, whose illegal
word `.word 0xFF002CE3` has BRANCH opcode with funct3=010. `bpu_redirect_occ` executes
`fence.i` at q1/q3 occupancy but only raises hits on the already-covered FENCE.I path
(7→10) and adds toggle. All other files' line/branch/expr counts are unchanged: expr stays 1692/2549 RTL (1816/2705 all);
`uncovered.txt` for BPU/IFU/EXU is byte-identical (sha256 `6e73a966…`). Toggle from 48 to
53 BPU grew by +26 all-points (19550→19576), +26 RTL (17638→17664): +24 in §5.3 scope
(6572→6596) — BPU +14, IFU +4, EXU +6 — plus 2 in `scr1_pipe_top.sv`.
**Effect of the 2 cycle-6 tests (55 BPU vs 53 BPU):** line/branch/expr counts are
unchanged (`uncovered.txt` sha256 `6e73a966…` identical; per-file `/148` etc. unchanged).
Toggle grew by **+11 in the §5.3 scope** (6596→6607): BPU **+10** (BTB 967→977/2464,
39.65%; others unchanged), IFU **+1** (1919→1920/2570, 74.71%), EXU +0 (2536/3312,
76.57%); plus +6 in other RTL files (`scr1_pipe_top.sv` etc.), total **+17** all-points
(19576→19593) and RTL (17664→17681); TB points unchanged (1912). The whole-SoC
line/branch/toggle numbers are low because the 111 BPU/ISA tests do not exercise TCM,
debug subsystem (DM/TAPC/SCU), timers/IPIC, full CSR/trap/IRQ matrix, etc.; those blocks
are outside the predictor §5.3 scope.

### 4.2 Per-file (BPU predictor, IFU, EXU)

| File | Line % (hit/total) | Branch % (hit/total) | Expr % (hit/total) | Toggle % (hit/total) |
|---|---|---|---|---|
| `scr1_pipe_bpred.sv` | 100.00% (6/6) | 100.00% (9/9) | 90.62% (29/32) | 92.55% (559/604) |
| `scr1_pipe_bht.sv` | 100.00% (11/11) | 100.00% (12/12) | 100.00% (6/6) | 98.75% (79/80) |
| `scr1_pipe_btb.sv` | 100.00% (7/7) | 100.00% (5/5) | 100.00% (5/5) | 39.65% (977/2464) |
| `scr1_pipe_ibtb.sv` | 100.00% (7/7) | 100.00% (5/5) | 100.00% (5/5) | 55.23% (285/516) |
| `scr1_pipe_ras.sv` | 83.33% (10/12) | 80.00% (8/10) | 80.00% (4/5) | 37.57% (251/668) |
| `scr1_pipe_ifu.sv` | 94.57% (87/92) | 93.79% (136/145) | 90.35% (309/342) | 74.71% (1920/2570) |
| `scr1_pipe_exu.sv` | 91.21% (83/91) | 88.00% (88/100) | 79.43% (224/282) | 76.57% (2536/3312) |

### 4.3 Target assessment (plan §5.3: line ≥99%, branch ≥98%, condition ≥95%, toggle ≥90%, FSM 100%)

| Scope | Line | Branch | Expr | Toggle | FSM | Verdict |
|---|---|---|---|---|---|---|
| BPU predictor blocks | 95.35 → 100% after waiving 2 unreachable RAS lines | 95.12 → 100% after waiving 2 unreachable RAS branches | 92.45 → 100% after waiving 4 unreachable expr points | 49.65% | n/a | line/branch/expr closable by unreachable waiver; **toggle not met** |
| IFU | 94.57% | 93.79% | 90.35% | 74.71% | n/a | **not met** (reasons §5) |
| EXU | 91.21% | 88.00% | 79.43% | 76.57% | n/a | **not met** (debug/WFI/TDU/IRQ/error paths, §5) |
| BPU+IFU+EXU | 93.36% | 91.96% | 85.97% | 64.69% | n/a | **not met** |

## 5. Uncovered / partially covered points and analysis

Full machine-readable lists: `work/uncovered.txt` (lines, branches, expressions) and
`work/uncovered_toggle.txt` (untoggled signal groups); annotated RTL under
`work/annotate/`. Line numbers refer to the committed `scr1/src` files. **For the
BPU/IFU/EXU files the 111-test run produced a byte-identical `uncovered.txt` to the
104-test run** (sha256 `6e73a966…`): the 5 cycle-4/5 and 2 cycle-6 directed tests
covered no previously uncovered line/branch/expr point in those files (their one line +
one branch point are in `scr1_pipe_idu.sv`, §4.1); only `uncovered_toggle.txt` moved
(see each block).

### 5.1 BPU predictor blocks

* **`scr1_pipe_ras.sv` lines 54 and 61** (2 line points, 2 branches, 1 expr):
  `if (ras_pop_i && ras_push_i)` — simultaneous pop+push replace-top case.
  **Structurally unreachable in the IFU integration:** `ras_push` and `ras_pop`
  (`scr1_pipe_ifu.sv:1295-1296`) come from `ras_is_call` and `ras_is_return`, which
  are mutually exclusive by decode (`call`: JAL/JALR with rd∈{1,5}, c.jal,
  c.jalr; `return`: JALR with rs1∈{1,5} and rd∉{1,5}, c.jr with rd∈{1,5}; the
  `rd_link`/`~rd_link` terms and the RVC quadrant/bit12 encodings cannot both be
  true), and both are gated by `bp_instr_consumed & ~exu2ifu_pc_new_req_i`.
  The leaf RAS model **does** handle pop+push, and formal FV-006 proves it
  unbounded (`bpd_docs/formal/REPORT.md`). → **waiver candidate (unreachable in
  integration)**, not missing stimulus.
* **`scr1_pipe_bpred.sv` expr 3/32** (lines 76, 81, 83): the `SCR1_BP_PREDICT_BRANCHES
  == 0` / `SCR1_BP_PREDICT_RVC == 0` outcomes. The IFU instantiates the block with
  both parameters tied to `1'b1` (`scr1_pipe_ifu.sv:1195-1196`), so these outcomes
  are constant-unreachable. → **waiver candidate**.
* `scr1_pipe_bht.sv`, `scr1_pipe_btb.sv`, `scr1_pipe_ibtb.sv`: 100% line/branch/expr.
* **Toggle (BPU 49.65%, 2151/4332; was 49.42% on the 53-BPU set):** the 5 cycle-4/5
  tests added +14 BPU toggle points (BTB `rvclo_q[]` 65→67/512, `safe_q[]`
  191→198/512, `is_cond_q[]` 217→219/512, `valid_q[]` 229→230/512; IBTB 283→285:
  `ibtb_target_o[]` 26→28/64); the 2 cycle-6 tests added **+10** (BTB 967→977/2464;
  the new overlap words exercise additional `safe_q[]`/`is_cond_q[]`/`rvclo_q[]`/
  `valid_q[]`/`bht_index_q[]` bit patterns; `bpu_straddle_pair` also exercises
  `rvc`-low/high-half entry). All untoggled points are wide storage/data/address bits
  not exercised by the short tests: BTB arrays `safe_q[]` 198/512, `is_cond_q[]`
  219/512, `rvclo_q[]` 67/512, `valid_q[]` 230/512; IBTB `valid_q[]` 60/128,
  `ibtb_target_o[]` 28/64, tag/pc buses; RAS `stack_q/d[].ra[]` 86/256 each,
  `ras_flush_i` 0/2 (tied `1'b0` in IFU, line 1303); high address bits of PC/target
  buses (small programs live in low 64 KiB); `rst_n` 1/2 (reset only pulled once).
  `gshare_hash[]` is 0/20 because gshare is compiled out (`SCR1_BP_GSHARE`
  commented, A-09). → toggle cannot reach 90% without long/random programs covering
  the full address space and more table entries, or explicit exclusions for storage
  arrays and tied/config nets (plan §5.3 allows high-fanout config/ifdef nets and
  exclusions with justification).

### 5.2 IFU (`scr1_pipe_ifu.sv`) — 5 line points, 9 branches, 33 expr points

The 111-test run leaves all 5 line / 9 branch / 33 expr IFU points uncovered
(unchanged); the cycle-4/5/6 directed tests exercise no wait-state, IMEM-error, WFI or
debug-pbuf path. IFU toggle rose from 74.51% (48-BPU set) to 74.67% at 53 BPU (+4 points:
`ibtb_target[]` and `ifu2exu_bp_ibtb_target_o[]` 26→28/64) and **74.71%** at 55 BPU
(+1 point; 1920/2570); `imem_resp_discard_cnt[]`
stays 0/6, `hdu2ifu_pbuf_*` and `pipe2ifu_stop_fetch_i` stay untoggled.

| Point | Reason / classification |
|---|---|
| line 469 (0/1) + case branch | `SCR1_IFU_INSTR_NONE : q_wr_size = NONE` in the non-NO_DEC queue-write decoder. Under `imem_resp_ok & ~imem_resp_discard_req`, `instr_type` (lines 388-407) is always assigned one of RVC_NV / RVI_LO_NV / RVI_* — `NONE` is impossible. **Dead/unreachable line.** |
| branch 553 `default` | `case (q_wr_size)` in the queue-write `always_ff`; `q_wr_en = imem_resp_vd & ~q_flush_req` (line 539) implies `imem_resp_ok & ~discard_req`, so `q_wr_size` is only HI or FULL; `NONE`/default cannot occur. **Unreachable.** |
| line 448 else (1/2) + branch | `if (~imem_resp_discard_req)` else: `imem_resp_discard_req` never became 1 in this run because the L2 TB used `IMEM_PATTERN=FFFFFFFF` (zero-wait IMEM): with immediate responses and redirects, no pending IMEM transaction is ever left to discard (`imem_resp_discard_cnt[]` 0/6 toggled). **Missing stimulus: wait-state pattern run** (the existing `run_l2_sweep.sh` uses 6 wait patterns; the coverage run did not). |
| line 475 + branch + expr 654/655/743/… | `else if (imem_resp_er)`: instruction-memory error response path. The L2 memory TB **never drives `imem_hresp=ERROR`** (`scr1_memory_tb_ahb.sv:317,326` always `SCR1_HRESP_OKAY`), so `imem_resp_er` is unachievable in this environment. **Unreachable in this TB** (needs an error-injection hook or a directed TB test). |
| branch 755 cond_then, line 755 | `imem_resp_er_discard_pnd` (error path, same as above). **Unreachable in this TB.** |
| branch 628 cond_then | `ifu_stop_req` in `FETCH` = `pipe2ifu_stop_fetch_i | imem_resp_er_discard_pnd`; `pipe2ifu_stop_fetch_i` is driven only by `wfi_run2halt` (`scr1_pipe_top.sv:304`). **No WFI test in the set** (also explains EXU WFI lines). |
| branch 903 cond_then | `q_err_head ? 1'b1 : ...` — error-queue head never set (no IMEM error). **Unreachable in this TB.** |
| lines 908, 922 + branches | `if (hdu2ifu_pbuf_fetch_i)` in the debug-program-buffer fetch path (`SCR1_DBG_EN` is defined in `CFG_RV32IMC_MAX`); **no debug/pbuf test** (`hdu2ifu_pbuf_*` toggle 0/64). **Missing debug test.** |
| expr 33 points | Dominated by the same classes: discard/zero-wait (`391, 448, 611, 654, 655, 657, 743, 764, 771`), error (`743, 755, 899, 903, 904`), WFI/debug (`487, 609, 628, 771`), and constant/unreachable conditions (`1047` `btb_bht_valid_fetch==0` on `btb_is_cond_fetch`, `1233` IBTB non-link target (`rs2` not link) — the tests only use linked/known targets, `1291` RAS with non-link c.jr). `gshare_hash`/gshare expressions are not compiled (`SCR1_BP_GSHARE` off, A-09). |

**F18 / no-decode:** `SCR1_CFG_RV32IMC_MAX` does not define `SCR1_NO_DEC_STAGE`
(this is the custom-config branch only), so the no-decode-stage RTL
(`ifdef SCR1_NO_DEC_STAGE` blocks, e.g. IFU lines 450-466) is **not compiled**
into the coverage model and contributes nothing to the denominator. CFG-16
(no-decode) is excluded by F18; it is not covered by this report.

### 5.3 EXU (`scr1_pipe_exu.sv`) — 8 line points, 12 branches, 58 expr points

The 111-test run leaves all 8 line / 12 branch / 58 expr EXU points uncovered
(unchanged); the new tests did not close any EXU line/branch/expr point and added no
EXU toggle point (76.57% at 53 and 55 BPU; +6 vs 48-BPU set); debug/TDU/WFI/IRQ signals
remain untoggled. All EXU misses are in non-predictor features that the
BPU/ISA set does not exercise; the predictor train/mispredict/redirect paths
(`bp_mispredict`, `bp_recover_seq`, `bp_mispred_*`) are covered (they are exercised
by the 53 BPU tests and appear hit in the branch/expr data).

| Point | Reason / classification |
|---|---|
| lines 604, 649, 650 (+ branches) | Hardware breakpoint/trap value: `exu2hdu_ibrkpt_hw_o`, `tdu2exu_ibrkpt_exc_req_i`, `tdu2lsu_dbrkpt_exc_req_i` — TDU trigger breakpoints not exercised (no trigger test). |
| line 609 (+ branch) | `csr2exu_rw_exc_i` → `ILLEGAL_INSTR`; illegal CSR access exception not exercised (the 4 illegal-instruction tests trap via `exu_queue.exc_req` instead, 18 hits). |
| lines 636-637 (+ branches; line 641 cond_else) | `INSTR_ACCESS_FAULT` trap value and the `exu_illegal_instr` (CSR/illegal rs1) mtval branch; instruction access fault requires `imem_resp_er`, **unreachable in the L2 TB** (always OKAY). |
| line 594 branch cond_then | `hdu2exu_dbg_halt2run_i` debug halt→run; no debug test. |
| line 722 (1/2) + branch | `wfi_halted_ff <= wfi_halted_next` (`wfi_halted_upd`); WFI not exercised. |
| lines 800, 802 (+ branches) | New-PC mux arms `dbg_run_start_npbuf` (debug) and `wfi_run_start_ff` (WFI). |
| expr 58 points | Debug/trigger (`hdu2exu_*`, `tdu2exu_ibrkpt`, `tdu2lsu_dbrkpt`, `hdu2exu_pbuf_fetch`), WFI (`wfi_halted_ff`, `wfi_halt_req`, `wfi_run_req`, `wfi_run_start_ff`), IRQ (`exu2csr_take_irq_o`, `csr2exu_ip_ie_i`, `hdu2exu_irq_dsbl_i`), illegal instruction mtval (`640/641`), and the `SCR1_NO_DEC_STAGE`-inactive combinations. |

### 5.4 Reset-only and tied signals

`rst_n` toggle points are 1/2 for every block because reset is asserted only at time
0 (a 1→0 reset pulse is not part of the L2 program flow; `bpu_reset_*` tests use the
core reset via the TB only for the core, not the per-block signal `rst_n` in this
coverage model — the reset behavior itself is verified functionally and formally
FV-012). `ras_flush_i` is tied to `1'b0` in the IFU instance (line 1303) and never
toggles. These reset/tied points are unchanged by the 111-test run.

## 6. Conclusion for M6 and remaining work

1. **Coverage flow is reproducible** (`run_codecov.sh`), and the 111-test run
   (55 BPU + 56 ISA) completed on the tree at HEAD `c1f4793` (2026-12-18, new data
   commit `e08ca8d`, 3m10s): **111/111 L2 PASS**, exit 0, 111 per-test DBs merged,
   Verilator 5.055 line/branch/expr/toggle instrumentation, lcov/annotated sources
   and per-file/uncovered reports written. The committed wrapper was not modified (new
   `scr1_ahb_wrapper_cov.c` is used). The 5 cycle-4/5 tests closed 1 line + 1 branch
   point in `scr1_pipe_idu.sv` (BRANCH illegal/default decode, line 358, via
   `bpu_trap_q0`) and added +26 toggle points overall (+24 in BPU+IFU+EXU); the 2
   cycle-6 tests added +17 toggle overall (+11 in BPU+IFU+EXU: BTB +10, IFU +1);
   BPU/IFU/EXU line/branch/expr and `uncovered.txt` are unchanged.
2. **§5.3 targets are not fully met** with the current tests:
   * BPU predictor blocks: after unreachable waivers (RAS simultaneous pop+push 2
     lines/2 branches/1 expr; bpred constant-parameter expr 3), line/branch/expr are
     100%; **toggle is 49.65%** (storage arrays, wide buses, tied `ras_flush_i`,
     `rst_n`, gshare-out signals) and does not meet 90%.
   * IFU: 94.57% line / 93.79% branch / 90.35% expr / 74.71% toggle. Remaining
     points are: dead/unreachable (line 469, branch 553), IMEM error paths
     unreachable in the TB (475/755/903, expr), discard paths needing a wait-state
     pattern (448, expr), WFI stop-fetch (628), debug pbuf (908/922).
   * EXU: 91.21% line / 88.00% branch / 79.43% expr / 76.57% toggle — TDU trigger,
     debug, WFI, IRQ, illegal CSR and IMEM error paths not exercised.
   * **FSM coverage not measured** (`--coverage-fsm` internal error; see §3).
   * MC/DC not measured; Verilator coverage is not a 100% equivalent of xsim `-cc`
     coverage. Toggle/expr points include TB and whole-SoC signals; FSM/cover
     integration with functional coverage (CG) is separate.
3. **To close M6 code coverage** (recommended, in order):
   * add a wait-state coverage run (`IMEM_PATTERN`/`DMEM_PATTERN` sweep, e.g.
     `55555555`/`7FFFFFFF`) to cover the IFU discard path (line 448, expr 391/448/…);
   * add/execute tests for WFI, debug program-buffer fetch, TDU triggers, illegal
     CSR access; add an IMEM error-injection hook to the L2 TB for `imem_resp_er`
     (currently impossible: `imem_hresp` always OKAY);
   * record approved waivers for unreachable points (RAS pop+push in IFU, IFU
     line 469/553, constant-parameter bpred expr) and toggle exclusions for storage
     arrays/tied/config nets, per plan §5.3/§5.5 (waiver log);
   * for FSM and as a cross-check, run xsim code coverage (`xsim -cc` + xcrg) on the
     core UVM suite, or retry Verilator `--coverage-fsm` after checking the
     `scr1_memory_tb_ahb.sv:55` 4-state `1'bx` internal-error workaround.
