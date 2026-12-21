# M6: Code Coverage (Verilator 5.055)

> **Owner decision 2026-12-21 (updated):** **interim tool is xsim 2023.2** —
> `xelab --cc_type sbct` (statement, branch, condition, toggle) + `xcrg` report; a tool
> supporting **FSM and MC/DC will arrive later** (FSM/MC-DC deferred, not waived; interim
> condition coverage is not a substitute). Numbers below are the **provisional Verilator 5.055**
> measurements (line/branch/expr/toggle; no MC/DC; FSM experimental/internal error), kept until
> the xsim flow is implemented/run when verification resumes; they are not waiver-accepted and
> not final M6 closure. Coverage gaps must be closed with **additional tests**, and exceptions
> minimized and reviewed as a **separate list** (`owner_decisions.md`). Coverage-closing test
> plan: bit-toggle patterns for wide address/target/data buses and tables; uncovered
> line/branch/expression cases (EXU/IFU defensive branches, queue/steer corners); FSM
> transition/arc tests; MC/DC condition vectors; out-of-scope/exclusion list review and
> minimization.

> **Full integrated owner package on C31-baseline (`integrated_c31.patch`, `INTEGRATED_C31.md` §3.7):**
> **118/118 L2 PASS** (62 BPU + 56 ISA), fixed-RTL+C31 totals: BPU line/branch/expr/toggle
> **95.45/95.24/92.86/50.16**, IFU **94.57/93.79/90.35/74.73**, EXU **91.21/88.00/82.11/76.83**,
> scope **93.39/91.99/87.12/64.99**; пакет vs C31-baseline: RTL +1 line/+1 branch/+6 expr/+28 toggle (C31 IRQ tests vs pre-C31 111-baseline: +23/+28/+25/+283); §5.3 targets не met,
> FSM/MC-DC нет. Валидировано на `0e5f86b` + `integrated_c31.patch`; main baseline без пакета —
> 114/114 (см. ниже).

**Scope:** plan §5.3 / §12.1 M6 code coverage (line, branch, condition/expression,
toggle, FSM) for BPU predictor blocks + IFU/EXU predictor integration paths.
**Status:** flow implemented and executed on the **current 114-test L2 set (58 BPU + 56
ISA)** at the C31-integrated baseline (data commit `6382ef0`, HEAD `89154fe` +
`c31.patch`; RTL `scr1/src/**` unchanged): **114/114 L2 PASS** (`run_codecov.sh --with-isa`
exit 0, 2m12s with `--no-build` after the instrumented build). **Code-coverage targets of
§5.3 are not fully met.** BPU predictor blocks are fully covered for line/branch/expression
once the structurally unreachable points are waived, but toggle is **49.70%**; IFU is 94.57%
line / 93.79% branch / **74.71%** toggle; EXU 91.21% / 88.00% / **81.91%** expr / **76.81%**
toggle; BPU+IFU+EXU scope 93.36% / 91.96% / **87.00%** / **64.78%** toggle; FSM coverage was
not measurable (Verilator internal error, see §3). Relative to the 55-BPU/111-test
baseline, the 3 integrated C31 IRQ tests (`bpu_irq_soft/ext/timer`) closed **+23 RTL line
(IPIC +14, CSR +9), +28 RTL branch (IPIC +17, CSR +11), +25 RTL expr (IPIC +4, CSR +14,
EXU +7)** and added **+283 RTL toggle** (+50 IPIC, +63 CSR, +8 EXU, +128 timer, +24 top,
+4 core_top, +2 BTB, +4 top_ahb); TB +2 line/+2 branch/+12 toggle. The 5 cycle-4/5 tests
(`bpu_redirect_occ`, `bpu_trap_q0`, `bpu_trap_q4`, `bpu_misfetch_occ`, `bpu_overlap_rvi`)
had closed **1 line point and 1 branch point** in `scr1_pipe_idu.sv` (illegal BRANCH
`default`, line 358, via `bpu_trap_q0`), and the 2 cycle-6 tests (`bpu_straddle_pair`,
`bpu_misfetch_q4`) closed no new line/branch/expr point and added +11 toggle in scope
(historically). All uncovered points are listed and triaged in §5; closing them needs
extra tests/TB hooks and/or waivers (§6).

## 1. New files and repository state

| File | Purpose |
|---|---|
| `scr1/sim/run_codecov.sh` | reproducible flow: instrumented L2 build, per-test L2 runs, coverage merge, annotate/lcov/summary |
| `scr1/sim/codecov_report.py` | parses merged `coverage.dat` → `file_coverage.csv`, `coverage_summary.md`, `uncovered.txt`, `uncovered_toggle.txt` |
| `scr1/sim/scr1_ahb_wrapper_cov.c` | copy of the committed Verilator wrapper (`sim/verilator_wrap/scr1_ahb_wrapper.c`) plus `coveragep()->write()` at exit; the committed wrapper is not modified |
| `scr1/bpd_docs/code_coverage.md` | this report |

No RTL (`scr1/src/**`) and no tests were modified by this re-run; the C31 integration
C31 integration data commit is `6382ef0` (from `89154fe` + applied `c31.patch`: ISS IRQ model
+ 3 directed tests, RTL identical). **Scope note:** all numbers below are from the real
run on that tree (2026-12-20): **114 tests = 58 BPU tests (46 directed + 12 random,
including the 5 cycle-4/5 tests, the 2 cycle-6 tests `bpu_straddle_pair`,
`bpu_misfetch_q4`, and the 3 C31 IRQ tests `bpu_irq_soft/ext/timer`) + 56 ISA tests**,
**114/114 L2 PASS** (logs in `/tmp/c31int_codecov/work/logs/`, one DB per test). All 58
BPU and 56 ISA DBs are individually present in `/tmp/c31int_codecov/work/cov/` (114
files). The previous 111-test run (55 BPU + 56 ISA, `c1f4793`/`e08ca8d`), 109-test run
(53 BPU + 56 ISA, HEAD `20dada3`, `0d7c20a`) and 104-test run (48 BPU + 56 ISA, HEAD
`2af5a7b`, `9232b25`) are historical; the per-file delta below compares against the
111-test baseline (`/tmp/int_codecov_base/work/file_coverage.csv`).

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
* **Tests (114-test set):** all **58 BPU tests** (46 directed + 12 random, incl. the
  5 cycle-4/5 tests `bpu_redirect_occ`, `bpu_trap_q0`, `bpu_trap_q4`,
  `bpu_misfetch_occ`, `bpu_overlap_rvi`, the 2 cycle-6 tests `bpu_straddle_pair`,
  `bpu_misfetch_q4` and the 3 C31 tests `bpu_irq_soft/ext/timer`) and all **56 ISA tests**
  (`--with-isa`), each run through the unmodified strict `sim/bpu_l2/run_l2.sh` gate
  (full-trap ISS retire-stream compare, final 1 MiB memory compare, TB `OK PASS`,
  timeout): **114/114 L2 PASS** (logs in `/tmp/c31int_codecov/work/logs/`). A separate
  coverage DB is kept per test (`work/cov/<test>.dat`), so tests are individually
  attributable; all 58 BPU and 56 ISA DBs are present (114 files).
* **Merge/annotate:**
  `verilator_coverage --write merged.dat cov/*.dat`,
  `--write-info coverage.info merged.dat` (lcov: 37 source files, 42 180 BRDA,
  6 291 DA), `--annotate work/annotate --annotate-all merged.dat`,
  `--report summary,hier merged.dat`.
* **Metrics extraction:** `coverage.dat` records carry `t` = `line` / `branch` /
  `expr` / `toggle` and a hit count. `codecov_report.py` counts hit/total points per
  file; the totals match `verilator_coverage --report summary` exactly (e.g. line
  1301/2006 = 64.86%). `verilator_coverage --report summary` also gives the same
  scope. `line` points are Verilator statement/block points (a line can have more
  than one point); `branch` points are if/case arms and ternary outcomes; `expr`
  points are condition/expression outcome permutations; `toggle` points are
  `0→1`/`1→0` per signal bit.
* **Not measured:** MC/DC; FSM state/arc coverage (see §3); cross-module
  functional coverage (separate CG model and reports).

### Commands

```bash
# build instrumented L2 + 58 BPU + 56 ISA (114 tests) through run_l2.sh + merge + report
bash scr1/sim/run_codecov.sh --with-isa
# expression coverage off (line/toggle/branch only), or custom test set
CODECOV_EXPR=0 bash scr1/sim/run_codecov.sh -n "bpu_safe bpu_ras bpu_ibtb"
# re-merge existing per-test databases and regenerate reports only
bash scr1/sim/run_codecov.sh --no-run --no-build
```

Artifacts for the C31-baseline run (`/tmp/c31int_codecov/work/`): `merged.dat`,
`coverage.info` (37 source files, 42 180 BRDA, 6 291 DA), `annotate/` (per-line annotated
RTL), `verilator_coverage_report.txt`, `coverage_summary.md`, `file_coverage.csv`,
`uncovered.txt`, `uncovered_toggle.txt`, `logs/<test>.l2.log`, `cov/<test>.dat` (114
files); `build_info.txt` records HEAD `89154fe`, run time 2026-12-20T14:59:52Z, Verilator
5.055 and the coverage flags. `uncovered.txt` sha256 is `22d4aa32…` (C31 delta: EXU expr
-7 points); `uncovered_toggle.txt` sha256 is `bb082249…`.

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
| All instrumented points (RTL+TB) | 64.86% (1301/2006) | 58.07% (1284/2211) | 68.06% (1841/2705) | 53.67% (19888/37056) |
| RTL only (`scr1/src/**`) | 63.24% (1082/1711) | 56.53% (1112/1967) | 67.36% (1717/2549) | 53.41% (17964/33636) |
| BPU predictor blocks (bpred+bht+btb+ibtb+ras) | 95.35% (41/43) | 95.12% (39/41) | 92.45% (49/53) | 49.70% (2153/4332) |
| IFU (`scr1_pipe_ifu.sv`) | 94.57% (87/92) | 93.79% (136/145) | 90.35% (309/342) | 74.71% (1920/2570) |
| EXU (`scr1_pipe_exu.sv`) | 91.21% (83/91) | 88.00% (88/100) | 81.91% (231/282) | 76.81% (2544/3312) |
| BPU+IFU+EXU (plan §5.3 predictor+integration scope) | 93.36% (211/226) | 91.96% (263/286) | 87.00% (589/677) | 64.78% (6617/10214) |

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
**Effect of the 2 cycle-6 tests (55 BPU vs 53 BPU, historical):** line/branch/expr counts are
unchanged (`uncovered.txt` sha256 `6e73a966…` identical; per-file `/148` etc. unchanged).
Toggle grew by **+11 in the §5.3 scope** (6596→6607): BPU **+10** (BTB 967→977/2464,
39.65%; others unchanged), IFU **+1** (1919→1920/2570, 74.71%), EXU +0 (2536/3312,
76.57%); plus +6 in other RTL files (`scr1_pipe_top.sv` etc.), total **+17** all-points
(19576→19593) and RTL (17664→17681); TB points unchanged (1912). The whole-SoC
line/branch/toggle numbers are low because the 114 BPU/ISA tests do not exercise TCM,
debug subsystem (DM/TAPC/SCU), the full CSR/trap/IRQ matrix, etc.; timers/IPIC/IRQ paths
are only partially exercised (C31 adds +1 CSR/IPIC/timer/EXU coverage). Those blocks are
outside the predictor §5.3 scope.

### 4.2 Per-file (BPU predictor, IFU, EXU)

| File | Line % (hit/total) | Branch % (hit/total) | Expr % (hit/total) | Toggle % (hit/total) |
|---|---|---|---|---|
| `scr1_pipe_bpred.sv` | 100.00% (6/6) | 100.00% (9/9) | 90.62% (29/32) | 92.55% (559/604) |
| `scr1_pipe_bht.sv` | 100.00% (11/11) | 100.00% (12/12) | 100.00% (6/6) | 98.75% (79/80) |
| `scr1_pipe_btb.sv` | 100.00% (7/7) | 100.00% (5/5) | 100.00% (5/5) | 39.73% (979/2464) |
| `scr1_pipe_ibtb.sv` | 100.00% (7/7) | 100.00% (5/5) | 100.00% (5/5) | 55.23% (285/516) |
| `scr1_pipe_ras.sv` | 83.33% (10/12) | 80.00% (8/10) | 80.00% (4/5) | 37.57% (251/668) |
| `scr1_pipe_ifu.sv` | 94.57% (87/92) | 93.79% (136/145) | 90.35% (309/342) | 74.71% (1920/2570) |
| `scr1_pipe_exu.sv` | 91.21% (83/91) | 88.00% (88/100) | 81.91% (231/282) | 76.81% (2544/3312) |

### 4.3 Target assessment (plan §5.3: line ≥99%, branch ≥98%, condition ≥95%, toggle ≥90%, FSM 100%)

| Scope | Line | Branch | Expr | Toggle | FSM | Verdict |
|---|---|---|---|---|---|---|
| BPU predictor blocks | 95.35 → 100% after waiving 2 unreachable RAS lines | 95.12 → 100% after waiving 2 unreachable RAS branches | 92.45 → 100% after waiving 4 unreachable expr points | 49.70% | n/a | line/branch/expr closable by unreachable waiver; **toggle not met** |
| IFU | 94.57% | 93.79% | 90.35% | 74.71% | n/a | **not met** (reasons §5) |
| EXU | 91.21% | 88.00% | 81.91% | 76.81% | n/a | **not met** (debug/WFI/TDU/error paths, §5; IRQ paths now exercised) |
| BPU+IFU+EXU | 93.36% | 91.96% | 87.00% | 64.78% | n/a | **not met** |

## 5. Uncovered / partially covered points and analysis

Full machine-readable lists: `work/uncovered.txt` (lines, branches, expressions) and
`work/uncovered_toggle.txt` (untoggled signal groups); annotated RTL under
`work/annotate/`. Line numbers refer to the committed `scr1/src` files. **For the
BPU/IFU/EXU files the C31-baseline 114-test run changes `uncovered.txt` (sha256
`22d4aa32…` vs `6e73a966…` at the 55-BPU baseline): the 3 C31 IRQ tests closed **7 EXU
expr points** (IRQ/trap-related expression outcomes) in `scr1_pipe_exu.sv`, and added
new line/branch/expr hits in `scr1_ipic.sv` and `scr1_pipe_csr.sv`; IFU and BPU
line/branch/expr points are unchanged. `uncovered_toggle.txt` sha256 is `bb082249…`
(C31 adds BPU +2, EXU +8 toggle; IFU unchanged).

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
* **Toggle (BPU 49.70%, 2153/4332; was 49.42% on the 53-BPU set):** the 5 cycle-4/5
  tests added +14 BPU toggle points (BTB `rvclo_q[]` 65→67/512, `safe_q[]`
  191→198/512, `is_cond_q[]` 217→219/512, `valid_q[]` 229→230/512; IBTB 283→285:
  `ibtb_target_o[]` 26→28/64); the 2 cycle-6 tests added **+10** (BTB 967→977/2464);
  C31 adds **+2** (BTB 977→979/2464); IBTB/RAS/bpred unchanged. All untoggled points are
  wide storage/data/address bits not exercised by the short tests: BTB arrays
  `safe_q[]` 198/512, `is_cond_q[]` 219/512, `rvclo_q[]` 67/512, `valid_q[]` 230/512
  (counts at the 55-BPU baseline; +2 bit transitions from C31 in the same arrays);
  IBTB `valid_q[]` 60/128, `ibtb_target_o[]` 28/64, tag/pc buses; RAS
  `stack_q/d[].ra[]` 86/256 each, `ras_flush_i` 0/2 (tied `1'b0` in IFU, line 1303);
  high address bits of PC/target buses (small programs live in low 64 KiB); `rst_n`
  1/2 (reset only pulled once). `gshare_hash[]` is 0/20 because gshare is compiled out
  (`SCR1_BP_GSHARE` commented, A-09). → toggle cannot reach 90% without long/random programs covering
  the full address space and more table entries, or explicit exclusions for storage
  arrays and tied/config nets (plan §5.3 allows high-fanout config/ifdef nets and
  exclusions with justification).

### 5.2 IFU (`scr1_pipe_ifu.sv`) — 5 line points, 9 branches, 33 expr points

The 114-test run leaves all 5 line / 9 branch / 33 expr IFU points uncovered
(unchanged); the cycle-4/5/6 and C31 directed tests exercise no wait-state, IMEM-error,
WFI or debug-pbuf path. IFU toggle rose from 74.51% (48-BPU set) to 74.67% at 53 BPU
(+4 points: `ibtb_target[]` and `ifu2exu_bp_ibtb_target_o[]` 26→28/64) and **74.71%**
at 55 BPU (cycle 6; unchanged at 58 BPU; 1920/2570); `imem_resp_discard_cnt[]`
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

### 5.3 EXU (`scr1_pipe_exu.sv`) — 8 line points, 12 branches, 51 expr points

The 114-test run leaves 8 line / 12 branch / **51 expr** EXU points uncovered
(was 58 expr at the 55-BPU baseline): the 3 C31 IRQ tests closed **7 EXU expr points**
(IRQ entry / `exu2csr_take_irq_o` / `csr2exu_ip_ie_i` / trap-vector expressions) and
added **+8 EXU toggle** (76.57% → **76.81%**, 2544/3312); debug/TDU/WFI signals remain
untoggled. All remaining EXU misses are non-predictor features that the BPU/ISA/IRQ
set does not exercise; the predictor train/mispredict/redirect paths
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
| expr 51 points | Debug/trigger (`hdu2exu_*`, `tdu2exu_ibrkpt`, `tdu2lsu_dbrkpt`, `hdu2exu_pbuf_fetch`), WFI (`wfi_halted_ff`, `wfi_halt_req`, `wfi_run_req`, `wfi_run_start_ff`), `hdu2exu_irq_dsbl_i` (debug IRQ-disable; IRQ entry itself is now exercised), illegal instruction mtval (`640/641`), and the `SCR1_NO_DEC_STAGE`-inactive combinations. |

### 5.4 Reset-only and tied signals

`rst_n` toggle points are 1/2 for every block because reset is asserted only at time
0 (a 1→0 reset pulse is not part of the L2 program flow; `bpu_reset_*` tests use the
core reset via the TB only for the core, not the per-block signal `rst_n` in this
coverage model — the reset behavior itself is verified functionally and formally
FV-012). `ras_flush_i` is tied to `1'b0` in the IFU instance (line 1303) and never
toggles. These reset/tied points are unchanged by the 114-test run.

## 6. Conclusion for M6 and remaining work

1. **Coverage flow is reproducible** (`run_codecov.sh`), and the 114-test run
   (58 BPU + 56 ISA) completed on the C31-integrated tree (дерево
   `6382ef0` (from `89154fe` + `c31.patch`); RTL identical; 2m12s with
   `--no-build`): **114/114 L2 PASS**, exit 0, 114 per-test DBs merged, Verilator 5.055
   line/branch/expr/toggle instrumentation, lcov/annotated sources and
   per-file/uncovered reports written. The committed wrapper was not modified (new
   `scr1_ahb_wrapper_cov.c` is used). C31 added +23 line/+28 branch/+25 expr/+283 toggle
   in RTL (IPIC/CSR/EXU/TOP/timer) and +2 line/+2 branch/+12 toggle in TB; BPU/IFU
   line/branch/expr and IFU toggle are unchanged, EXU closed 7 expr and +8 toggle.
2. **§5.3 targets are not fully met** with the current tests:
   * BPU predictor blocks: after unreachable waivers (RAS simultaneous pop+push 2
     lines/2 branches/1 expr; bpred constant-parameter expr 3), line/branch/expr are
     100%; **toggle is 49.70%** (storage arrays, wide buses, tied `ras_flush_i`,
     `rst_n`, gshare-out signals) and does not meet 90%.
   * IFU: 94.57% line / 93.79% branch / 90.35% expr / 74.71% toggle. Remaining
     points are: dead/unreachable (line 469, branch 553), IMEM error paths
     unreachable in the TB (475/755/903, expr), discard paths needing a wait-state
     pattern (448, expr), WFI stop-fetch (628), debug pbuf (908/922).
   * EXU: 91.21% line / 88.00% branch / 81.91% expr / 76.81% toggle — TDU trigger,
     debug, WFI, illegal CSR and IMEM error paths not exercised (IRQ entry now covered
     by C31).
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
