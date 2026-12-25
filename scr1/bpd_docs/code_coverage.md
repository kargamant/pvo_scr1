# M6: Code Coverage (Verilator 5.055)

> **Baseline `171a073` (current, 2026-12-25; INT3):** integrated C31F (5 IRQ/WFI/reset tests
> + 4 ISS/TB files with `mtime`/IPIC-16 model) and WTESTS (T-1 `bpu_smc_ibtb_other`, T-3
> `bpu_ras_early_trained` + special `_mid`); **69 BPU tests**, **87 core runs** (62 plain +
> 25 special); RTL unchanged == `bpd@7781aa6`. Clean code-coverage re-run
> (`run_codecov.sh --with-isa`): **125/125 L2 PASS** (69 BPU + 56 ISA), Verilator 5.055
> provisional: BPU **95.45/95.24/92.86/51.98** (42/44, 40/42, 52/56, **2254/4336**), IFU
> **94.57/93.79/90.35/74.96** (87/92, 136/145, 309/342, 1928/2572), EXU
> **91.21/88.00/82.11/77.25** (83/91, 88/100, 234/285, 2560/3314), scope (BPU+IFU+EXU)
> **93.39/91.99/87.12/65.96** (212/227, 264/287, 595/683, 6742/10222); RTL
> **65.65% (1124/1712) / 59.04% (1162/1968) / 68.14% (1741/2555) / 55.21% (18575/33646)**;
> all instrumented 66.97/60.35/68.79/55.37. **Delta vs `f9eeb05` 118-test baseline:** RTL
> **+2.39 / +2.49 / +0.70 / +1.74 pp** (+41 line / +49 branch / +18 expr / +583 toggle);
> scope toggle **+0.97 pp** (+99: BPU +79, IFU +6, EXU +14); BPU toggle **+1.82** (50.16→51.98),
> IFU **+0.23** (74.73→74.96), EXU **+0.42** (76.83→77.25). `uncovered.txt` sha256
> `abdb8455…` (unchanged), `uncovered_toggle.txt` sha256 `d4588937…` (was `7d5f6ef2…`).
> **§5.3 targets not met**; **FSM/MC-DC not measured** (deferred, not waived); coverage-closing
> tests **not yet added**. Functional coverage: **709/962 = 73.70%**, Score **86.1011**,
> CG-13 37/38; **136 proposed waivers / 117 remaining**, adjusted **709/826 = 85.84%**;
> optional `-a` equivalent **712/962 = 74.01%**, Score 86.2763, CG-10 44/136, remaining 114,
> adjusted 86.20%; N-3 (`imem×yes`) candidate 137/116/85.94% **not approved**. Waiver review:
> [`proposals/WAIVERS_REVIEW.md`](proposals/WAIVERS_REVIEW.md) — W-35/W-37 covered (removed
> from proposed), W-33 keep with corrected rationale, T-2 config-scoped plan; **not approved**.
> Artifacts: `/tmp/int3_logs/codecov.log`, `/tmp/int3_codecov/work/`.

> **Interim xsim 2023.2 code coverage (current, baseline `171a073`, 2026-12-25):** flow
> `scr1/sim/run_xsim_codecov.sh` + `xsim_codecov_report.py` (`xelab --cc_type sbct`; `xcrg`
> merge/report); script test list synchronized with `run_cov.sh` (87 runs); durable
> [`proposals/XSIM_COV.md`](proposals/XSIM_COV.md). **87/87 PASS**, rc=0, **701 s**
> (`/tmp/int3_xsim_cc/work87/`). xsim SCOPE (BPU+IFU+EXU) **statement 94.36% / branch 91.86%
> / condition 94.67% / toggle bits 6.99%** (301/319, 237/258, 71/75, 3741/53488; xcrg per-file
> avg 35.29%); BPU 92.86/94.74/100/3.31; IFU 95.80/93.44/97.96/47.44; EXU
> 93.33/88.78/78.57/55.26; RTL 32 files 68.77/58.99/46.62/15.39; ALL 78.92/63.49/62.11/14.04.
> The previous xsim **77/77** run (`-a` **78/78**) and its numbers (SCOPE 94.36/91.86/93.33/6.35,
> BPU 92.86/94.74/100/2.77, IFU 95.80/93.44/97.96/47.44, EXU 93.33/88.78/71.43/51.29, RTL
> 66.52/55.86/45.20/14.07) are **historical**. xsim definitions differ from Verilator (toggle
> includes array bits; condition ≠ MC/DC; `scr1_pipe_ras.sv` conditions not instrumented);
> keep both sets separately. **FSM/MC-DC not measured** (tool later, deferred, not waived);
> §5.3 targets not met; coverage-closing tests not yet added; Verilator numbers below remain
> **provisional** (separate definition/flow). Waiver review:
> [`proposals/WAIVERS_REVIEW.md`](proposals/WAIVERS_REVIEW.md) — 136 proposed (W-35/W-37
> covered/removed; T-1/T-3 integrated in `171a073`), N-3 candidate not approved.


> **Historical — fixed-RTL baseline `f9eeb05` (2026-12-24, 118-test set):** the baseline was the **fixed RTL**
> (`bpd` `7c15546` D-01/OI-11 + `7781aa6` D-02/OI-13, merged by `b91cee9`; verification
> collateral in `f9eeb05`). Clean coverage re-run: **118/118 L2 PASS** (62 BPU + 56 ISA);
> BPU line/branch/expr/toggle **95.45/95.24/92.86/50.16**, IFU
> **94.57/93.79/90.35/74.73**, EXU **91.21/88.00/82.11/76.83**, scope (BPU+IFU+EXU)
> **93.39/91.99/87.12/64.99**; RTL vs the C31-baseline 114-test run: **+1 line/+1 branch/
> +6 expr/+28 toggle**; RTL totals (`scr1/src/**`) **63.26% (1083/1712) / 56.55%
> (1113/1968) / 67.44% (1723/2555) / 53.47% (17992/33646)**; uncovered sha256
> `abdb8455…` / `7d5f6ef2…`. These numbers are **Verilator 5.055 provisional**, not M6
> closure: **§5.3 targets are not met**; **FSM and MC/DC were not measured** (Verilator
> 5.055 has no MC/DC; `--coverage-fsm` aborts with an internal error; xsim 2023.2
> `xelab --cc_type sbct` supports statement/branch/condition/toggle only). **Owner
> decision:** interim tool is **xsim 2023.2** (`xelab --cc_type sbct` + `xcrg`);
> **FSM/MC-DC are deferred until a supporting tool arrives — not waived**; coverage gaps
> must be closed with **additional tests**; exceptions are a **separate, revised/minimized
> waiver list** (the 138 proposed / 117 remaining waivers are **not approved** yet).
> Artifacts: `/tmp/fixint_logs/codecov.log`, `/tmp/fixint_codecov/work/`.
> **Historical Round-25 addendum (2026-12-25, pre-integration):** waiver-closure tests implemented/analyzed in
> [`proposals/WTESTS.md`](proposals/WTESTS.md): T-1 closes CG-13 `other×hit`/`hit×btb_wins`
> (64-test run **709/962 = 73.70%**, Score 86.1011; if T-1 integrated proposed waivers 138→136, +N-3 →137; T-3 kept/removed → 64/80 or 63/78;
> baseline remains 62/77, 707/962, 138/117); T-3 (`early×trained`) unreachable due reset/model
> edge timing (W-33 corrected rationale); T-4 (`imem×yes`) structurally unreachable (N-3 RTL
> rationale); T-2 (CG-07) config-scoped plan. C31 follow-up tests/models: `proposals/C31F.md`
> (validated in isolation, not in baseline). Backend FPGA measurements: `proposals/BACKEND.md`.


> **Owner decision 2026-12-21 (updated for the `171a073` baseline):** **interim tool is xsim 2023.2** —
> `xelab --cc_type sbct` (statement, branch, condition, toggle) + `xcrg` report; a tool
> supporting **FSM and MC/DC will arrive later** (FSM/MC-DC deferred, not waived; interim
> condition coverage is not a substitute). Numbers below are the **provisional Verilator 5.055**
> measurements (line/branch/expr/toggle; no MC/DC; FSM experimental/internal error), kept as separate provisional/auxiliary numbers; the xsim flow is implemented/run (current 2026-12-25: baseline `171a073`, default **87/87**, 701 s, SCOPE 94.36/91.86/94.67/6.99%; historical 77/77, `-a` 78/78, SCOPE 94.36/91.86/93.33/6.35%); these Verilator numbers are not waiver-accepted and
> not final M6 closure. Coverage gaps must be closed with **additional tests**, and exceptions
> minimized and reviewed as a **separate list** (`owner_decisions.md`). Coverage-closing test
> plan: bit-toggle patterns for wide address/target/data buses and tables; uncovered
> line/branch/expression cases (EXU/IFU defensive branches, queue/steer corners); FSM
> transition/arc tests; MC/DC condition vectors; out-of-scope/exclusion list review and
> minimization.

> **Historical validation record — full integrated owner package validated on the
> C31-baseline** (`0e5f86b` + `integrated_c31.patch`, `INTEGRATED_C31.md` §3.7; the package
> is now applied/integrated on fixed-RTL `f9eeb05`, see the current note above):
> **118/118 L2 PASS** (62 BPU + 56 ISA), fixed-RTL+C31 totals: BPU line/branch/expr/toggle
> **95.45/95.24/92.86/50.16**, IFU **94.57/93.79/90.35/74.73**, EXU **91.21/88.00/82.11/76.83**,
> scope **93.39/91.99/87.12/64.99**; package vs C31-baseline: RTL +1 line/+1 branch/+6 expr/+28 toggle; §5.3 targets не met,
> FSM/MC-DC нет. Валидировано на `0e5f86b` + `integrated_c31.patch`; main baseline без пакета того
> времени — 114/114 (58 BPU; historical, см. ниже).

**Scope:** plan §5.3 / §12.1 M6 code coverage (line, branch, condition/expression,
toggle, FSM) for BPU predictor blocks + IFU/EXU predictor integration paths.
**Status (current, baseline `171a073`, fixed RTL):** flow implemented and executed on the
**current 125-test L2 set (69 BPU + 56 ISA)**: **125/125 L2 PASS** (`run_codecov.sh --with-isa`
exit 0; log `/tmp/int3_logs/codecov.log`, artifacts `/tmp/int3_codecov/work/`). **Code-coverage
targets of §5.3 are not fully met.** BPU predictor blocks are fully covered for
line/branch/expression once the structurally unreachable points are waived, but toggle is
**51.98%** (2254/4336); IFU is 94.57% line / 93.79% branch / 90.35% expr / **74.96%** toggle;
EXU 91.21% / 88.00% / **82.11%** expr / **77.25%** toggle; BPU+IFU+EXU scope 93.39% / 91.99% /
**87.12%** / **65.96%** toggle; RTL 65.65% / 59.04% / 68.14% / 55.21%. Historical (`f9eeb05`,
118-test L2 set, 62 BPU + 56 ISA): 118/118 PASS; BPU toggle 50.16% (2175/4336); IFU 74.73%;
EXU 76.83%; scope 64.99%. **Current** FSM
coverage was not measurable (Verilator internal error, see §3) and MC/DC is not available
in Verilator 5.055. **Historical detail (114-test C31-baseline run, 58 BPU, pre-fixed-RTL
package):** 114/114 L2 PASS; relative to the 55-BPU/111-test baseline, the 3 integrated C31
IRQ tests (`bpu_irq_soft/ext/timer`) closed **+23 RTL line (IPIC +14, CSR +9), +28 RTL
branch (IPIC +17, CSR +11), +25 RTL expr (IPIC +4, CSR +14, EXU +7)** and added **+283 RTL
toggle** (+50 IPIC, +63 CSR, +8 EXU, +128 timer, +24 top, +4 core_top, +2 BTB, +4 top_ahb);
TB +2 line/+2 branch/+12 toggle. The 5 cycle-4/5 tests (`bpu_redirect_occ`, `bpu_trap_q0`,
`bpu_trap_q4`, `bpu_misfetch_occ`, `bpu_overlap_rvi`) had closed **1 line point and 1
branch point** in `scr1_pipe_idu.sv` (illegal BRANCH `default`, line 358, via `bpu_trap_q0`),
and the 2 cycle-6 tests (`bpu_straddle_pair`, `bpu_misfetch_q4`) closed no new
line/branch/expr point and added +11 toggle in scope (historically). All uncovered points
are listed and triaged in §5 (historical 114-test line numbers; current lists/status are in
the fixed-RTL notes); closing them needs extra tests/TB hooks and/or waivers (§6).

## 1. New files and repository state

| File | Purpose |
|---|---|
| `scr1/sim/run_codecov.sh` | reproducible flow: instrumented L2 build, per-test L2 runs, coverage merge, annotate/lcov/summary |
| `scr1/sim/codecov_report.py` | parses merged `coverage.dat` → `file_coverage.csv`, `coverage_summary.md`, `uncovered.txt`, `uncovered_toggle.txt` |
| `scr1/sim/scr1_ahb_wrapper_cov.c` | copy of the committed Verilator wrapper (`sim/verilator_wrap/scr1_ahb_wrapper.c`) plus `coveragep()->write()` at exit; the committed wrapper is not modified |
| `scr1/bpd_docs/code_coverage.md` | this report |

No RTL (`scr1/src/**`) and no tests were modified by this documentation sync or by the
current re-run. **Current run (fixed RTL `f9eeb05`, 2026-12-24):** RTL `bpd`
`7c15546`/`7781aa6` merged by `b91cee9`; collateral in `f9eeb05`. **118 tests = 62 BPU
tests (50 directed + 12 random, including the 4 new tests `bpu_smc_btb`,
`bpu_smc_btb_cond`, `bpu_smc_btb_rvclo`, `bpu_steer_rvc_misfetch`) + 56 ISA tests**
(50+12 = 62; the "50 directed" includes the 3 C31 IRQ tests, the 5 cycle-4/5 tests and the
2 cycle-6 tests), **118/118 L2 PASS** (logs in `/tmp/fixint_codecov/work/logs/`, one DB
per test). All 62 BPU and 56 ISA DBs are individually present in
`/tmp/fixint_codecov/work/cov/` (118 files). **Historical:** the **114-test C31-baseline
run** (58 BPU + 56 ISA, data commit `6382ef0`/HEAD `89154fe` + `c31.patch`, RTL baseline
`bpd@8b25359`; `/tmp/c31int_codecov/`) is described in §4/§5 below; the 111-test run
(55 BPU + 56 ISA, `c1f4793`/`e08ca8d`), 109-test run (53 BPU + 56 ISA, HEAD `20dada3`,
`0d7c20a`) and 104-test run (48 BPU + 56 ISA, HEAD `2af5a7b`, `9232b25`) are likewise
historical. The fixed-RTL delta in the top note compares against that 114-test
C31-baseline run.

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
* **Tests (current 125-test set, baseline `171a073`):** all **69 BPU tests** (62 previous
  + 5 C31F IRQ/WFI/reset tests `bpu_irq_vectored`, `bpu_irq_timer_mtime`, `bpu_irq_ipic`,
  `bpu_irq_wfi`, `bpu_irq_reset_pending` + 2 WTESTS `bpu_smc_ibtb_other`,
  `bpu_ras_early_trained`) and all **56 ISA tests** (`--with-isa`), each run through the
  unmodified strict `sim/bpu_l2/run_l2.sh` gate (full-trap ISS retire-stream compare,
  final 1 MiB memory compare, TB `OK PASS`, timeout): **125/125 L2 PASS** (logs in
  `/tmp/int3_codecov/work/logs/`). A separate coverage DB is kept per test
  (`work/cov/<test>.dat`), so tests are individually attributable; all 69 BPU and 56 ISA
  DBs are present (125 files). The previous 118-test fixed-RTL run (62 BPU + 56 ISA,
  `/tmp/fixint_codecov/work/`) and 114-test C31-baseline run (58 BPU + 56 ISA,
  `/tmp/c31int_codecov/`) are historical.
* **Merge/annotate:**
  `verilator_coverage --write merged.dat cov/*.dat`,
  `--write-info coverage.info merged.dat` (lcov, current run: 37 source files,
  42 197 BRDA, 6 300 DA), `--annotate work/annotate --annotate-all merged.dat`,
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
# build instrumented L2 + 69 BPU + 56 ISA (125 tests) through run_l2.sh + merge + report
bash scr1/sim/run_codecov.sh --with-isa
# expression coverage off (line/toggle/branch only), or custom test set
CODECOV_EXPR=0 bash scr1/sim/run_codecov.sh -n "bpu_safe bpu_ras bpu_ibtb"
# re-merge existing per-test databases and regenerate reports only
bash scr1/sim/run_codecov.sh --no-run --no-build
```

Artifacts for the current `171a073` run (`/tmp/int3_codecov/work/`): `merged.dat`,
`coverage.info` (37 source files), `annotate/` (per-line annotated RTL),
`verilator_coverage_report.txt`, `coverage_summary.md`, `file_coverage.csv`,
`uncovered.txt`, `uncovered_toggle.txt`, `logs/<test>.l2.log`, `cov/<test>.dat` (125
files); `build_info.txt` records the build HEAD, run time, Verilator 5.055 and the
coverage flags. `uncovered.txt` sha256 is `abdb8455…` (unchanged vs 118-test baseline);
`uncovered_toggle.txt` sha256 is `d4588937…` (118-test baseline was `7d5f6ef2…`).
**Historical fixed-RTL 118-test run** (`/tmp/fixint_codecov/work/`, HEAD `f9eeb05`):
`uncovered_toggle.txt` sha256 `7d5f6ef2…`; **historical C31-baseline run**
(`/tmp/c31int_codecov/work/`, 114 tests, HEAD `89154fe`): `uncovered.txt` sha256
`22d4aa32…` (C31 delta: EXU expr −7 points), `uncovered_toggle.txt` sha256 `bb082249…`,
`coverage.info` 42 180 BRDA / 6 291 DA.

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

**Current — baseline `171a073`, 125 tests (69 BPU + 56 ISA), Verilator 5.055 provisional:**

| Scope | Line | Branch | Expr | Toggle |
|---|---|---|---|---|
| All instrumented points (RTL+TB) | 66.97% (1344/2007) | 60.35% (1335/2212) | 68.79% (1865/2711) | 55.37% (20525/37066) |
| RTL only (`scr1/src/**`) | 65.65% (1124/1712) | 59.04% (1162/1968) | 68.14% (1741/2555) | 55.21% (18575/33646) |
| BPU predictor blocks (bpred+bht+btb+ibtb+ras) | 95.45% (42/44) | 95.24% (40/42) | 92.86% (52/56) | 51.98% (2254/4336) |
| IFU (`scr1_pipe_ifu.sv`) | 94.57% (87/92) | 93.79% (136/145) | 90.35% (309/342) | 74.96% (1928/2572) |
| EXU (`scr1_pipe_exu.sv`) | 91.21% (83/91) | 88.00% (88/100) | 82.11% (234/285) | 77.25% (2560/3314) |
| BPU+IFU+EXU (plan §5.3 predictor+integration scope) | 93.39% (212/227) | 91.99% (264/287) | 87.12% (595/683) | 65.96% (6742/10222) |

**Historical — fixed RTL `f9eeb05`, 118 tests (62 BPU + 56 ISA); superseded by `171a073`:**

| Scope | Line | Branch | Expr | Toggle |
|---|---|---|---|---|
| All instrumented points (RTL+TB) | 64.87% (1302/2007) | 58.09% (1285/2212) | 68.13% (1847/2711) | 53.75% (19922/37066) |
| RTL only (`scr1/src/**`) | 63.26% (1083/1712) | 56.55% (1113/1968) | 67.44% (1723/2555) | 53.47% (17992/33646) |
| BPU predictor blocks (bpred+bht+btb+ibtb+ras) | 95.45% (42/44) | 95.24% (40/42) | 92.86% (52/56) | 50.16% (2175/4336) |
| IFU (`scr1_pipe_ifu.sv`) | 94.57% (87/92) | 93.79% (136/145) | 90.35% (309/342) | 74.73% (1922/2572) |
| EXU (`scr1_pipe_exu.sv`) | 91.21% (83/91) | 88.00% (88/100) | 82.11% (234/285) | 76.83% (2546/3314) |
| BPU+IFU+EXU (plan §5.3 predictor+integration scope) | 93.39% (212/227) | 91.99% (264/287) | 87.12% (595/683) | 64.99% (6643/10222) |

**Historical — C31-baseline 114 tests (58 BPU + 56 ISA), pre-fixed-RTL package:**

| Scope | Line | Branch | Expr | Toggle |
|---|---|---|---|---|
| All instrumented points (RTL+TB) | 64.86% (1301/2006) | 58.07% (1284/2211) | 68.06% (1841/2705) | 53.67% (19888/37056) |
| RTL only (`scr1/src/**`) | 63.24% (1082/1711) | 56.53% (1112/1967) | 67.36% (1717/2549) | 53.41% (17964/33636) |
| BPU predictor blocks (bpred+bht+btb+ibtb+ras) | 95.35% (41/43) | 95.12% (39/41) | 92.45% (49/53) | 49.70% (2153/4332) |
| IFU (`scr1_pipe_ifu.sv`) | 94.57% (87/92) | 93.79% (136/145) | 90.35% (309/342) | 74.71% (1920/2570) |
| EXU (`scr1_pipe_exu.sv`) | 91.21% (83/91) | 88.00% (88/100) | 81.91% (231/282) | 76.81% (2544/3312) |
| BPU+IFU+EXU (plan §5.3 predictor+integration scope) | 93.36% (211/226) | 91.96% (263/286) | 87.00% (589/677) | 64.78% (6617/10214) |

**Delta vs the 118-test baseline (`f9eeb05`):** RTL **+2.39 / +2.49 / +0.70 / +1.74 pp**
(+41 line / +49 branch / +18 expr / +583 toggle); all-points +2.10 / +2.26 / +0.66 / +1.62 pp;
BPU **+0/+0/+0/+1.82 pp** (+79 toggle, 2175→2254); IFU **+0/+0/+0/+0.23 pp** (+6 toggle,
1922→1928); EXU **+0/+0/+0/+0.42 pp** (+14 toggle, 2546→2560); scope **+0/+0/+0/+0.97 pp**
(+99 toggle, 6643→6742). RTL line/branch/expr gains come from the new C31F/WTESTS tests
(IRQ/IPIC/mtime/WFI/reset, SMC-IBTB, early-trained); RTL itself was unchanged (== `bpd@7781aa6`).
No targets become met (see §4.3). Historical fixed-RTL delta vs the 114-test C31-baseline
(+1 line/+1 branch/+6 expr/+28 toggle) is retained in the historical notes below.

**Historical 114-test notes — effect of the 5 cycle-4/5 tests (53 BPU vs 48 BPU):** line and branch each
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
line/branch/toggle numbers are low because the 114/118-test BPU/ISA sets do not exercise TCM,
debug subsystem (DM/TAPC/SCU), the full CSR/trap/IRQ matrix, etc.; timers/IPIC/IRQ paths
are only partially exercised (C31 adds +1 CSR/IPIC/timer/EXU coverage). Those blocks are
outside the predictor §5.3 scope.

### 4.2 Per-file (BPU predictor, IFU, EXU)

**Current — baseline `171a073`, 125 tests:**

| File | Line % (hit/total) | Branch % (hit/total) | Expr % (hit/total) | Toggle % (hit/total) |
|---|---|---|---|---|
| `scr1_pipe_bpred.sv` | 100.00% (6/6) | 100.00% (9/9) | 90.62% (29/32) | 92.55% (559/604) |
| `scr1_pipe_bht.sv` | 100.00% (11/11) | 100.00% (12/12) | 100.00% (6/6) | 98.75% (79/80) |
| `scr1_pipe_btb.sv` | 100.00% (8/8) | 100.00% (6/6) | 100.00% (8/8) | 43.31% (1069/2468) |
| `scr1_pipe_ibtb.sv` | 100.00% (7/7) | 100.00% (5/5) | 100.00% (5/5) | 55.62% (287/516) |
| `scr1_pipe_ras.sv` | 83.33% (10/12) | 80.00% (8/10) | 80.00% (4/5) | 38.92% (260/668) |
| `scr1_pipe_ifu.sv` | 94.57% (87/92) | 93.79% (136/145) | 90.35% (309/342) | 74.96% (1928/2572) |
| `scr1_pipe_exu.sv` | 91.21% (83/91) | 88.00% (88/100) | 82.11% (234/285) | 77.25% (2560/3314) |

**Historical — fixed RTL `f9eeb05`, 118 tests:**

| File | Line % (hit/total) | Branch % (hit/total) | Expr % (hit/total) | Toggle % (hit/total) |
|---|---|---|---|---|
| `scr1_pipe_bpred.sv` | 100.00% (6/6) | 100.00% (9/9) | 90.62% (29/32) | 92.55% (559/604) |
| `scr1_pipe_bht.sv` | 100.00% (11/11) | 100.00% (12/12) | 100.00% (6/6) | 98.75% (79/80) |
| `scr1_pipe_btb.sv` | 100.00% (8/8) | 100.00% (6/6) | 100.00% (8/8) | 40.52% (1000/2468) |
| `scr1_pipe_ibtb.sv` | 100.00% (7/7) | 100.00% (5/5) | 100.00% (5/5) | 55.43% (286/516) |
| `scr1_pipe_ras.sv` | 83.33% (10/12) | 80.00% (8/10) | 80.00% (4/5) | 37.57% (251/668) |
| `scr1_pipe_ifu.sv` | 94.57% (87/92) | 93.79% (136/145) | 90.35% (309/342) | 74.73% (1922/2572) |
| `scr1_pipe_exu.sv` | 91.21% (83/91) | 88.00% (88/100) | 82.11% (234/285) | 76.83% (2546/3314) |

**Historical — C31-baseline 114 tests:**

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

**Current — baseline `171a073`, 125 tests:**

| Scope | Line | Branch | Expr | Toggle | FSM | Verdict |
|---|---|---|---|---|---|---|
| BPU predictor blocks | 95.45 → 100% after waiving 2 unreachable RAS lines | 95.24 → 100% after waiving 2 unreachable RAS branches | 92.86 → 100% after waiving 4 unreachable expr points | **51.98%** | n/a | line/branch/expr closable by unreachable waiver; **toggle not met** |
| IFU | 94.57% | 93.79% | 90.35% | **74.96%** | n/a | **not met** (reasons §5) |
| EXU | 91.21% | 88.00% | 82.11% | **77.25%** | n/a | **not met** (debug/WFI/TDU/error paths, §5; IRQ paths now exercised) |
| BPU+IFU+EXU | 93.39% | 91.99% | 87.12% | **65.96%** | n/a | **not met** |

Historical assessments: fixed-RTL 118-test BPU 95.45/95.24/92.86/50.16, IFU 94.57/93.79/90.35/74.73,
EXU 91.21/88.00/82.11/76.83, scope 93.39/91.99/87.12/64.99; 114-test BPU 95.35/95.12/92.45/49.70,
IFU 94.57/93.79/90.35/74.71, EXU 91.21/88.00/81.91/76.81, scope 93.36/91.96/87.00/64.78 — **not met**
as well. FSM and MC/DC were not measured in any run.

## 5. Uncovered / partially covered points and analysis

Full machine-readable lists: `work/uncovered.txt` (lines, branches, expressions) and
`work/uncovered_toggle.txt` (untoggled signal groups); annotated RTL under
`work/annotate/`. **Current `171a073` 125-test lists** (`/tmp/int3_codecov/work/`):
`uncovered.txt` sha256 `abdb8455…` (164 lines, BPU/IFU/EXU only; unchanged),
`uncovered_toggle.txt` sha256 `d4588937…` (154 signal groups). **Historical fixed-RTL
118-test lists** (`/tmp/fixint_codecov/work/`): same `uncovered.txt` sha256 `abdb8455…`,
`uncovered_toggle.txt` sha256 `7d5f6ef2…` (156 groups). **Historical C31-baseline 114-test run:**
`uncovered.txt` sha256 `22d4aa32…` (vs `6e73a966…` at the 55-BPU baseline): the 3 C31 IRQ
tests closed **7 EXU expr points** (IRQ/trap-related expression outcomes) in
`scr1_pipe_exu.sv`, and added new line/branch/expr hits in `scr1_ipic.sv` and
`scr1_pipe_csr.sv`; IFU and BPU line/branch/expr points were unchanged;
`uncovered_toggle.txt` sha256 `bb082249…` (C31 adds BPU +2, EXU +8 toggle; IFU unchanged).
**The point-level line numbers in §5.1–§5.4 are from that pre-fix C31-baseline RTL and the
114-test run and are retained as historical analysis.** After the fixed RTL (BTB flush on
`fence.i`, D-01 early-steer change) line numbers shifted and BPU BTB gained 1 line/1
branch/3 expr points; the classes of uncovered points are unchanged (BPU: RAS pop+push,
bpred constant parameters; IFU: discard/IMEM-error/WFI/debug-pbuf; EXU: TDU/debug/WFI/
illegal-CSR/IMEM-error). Current mapping from `uncovered.txt` (`f9eeb05`): IFU lines
450/471/477/555/630/760/908/913/927; EXU lines 597/607/612/639/640/644/652/653/725/803/805;
RAS 54/61 and bpred expr 76/81/83 are unchanged.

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
* **Toggle (current baseline `171a073`, 125 tests: BPU 51.98%, 2254/4336; BTB 43.31%,
  1069/2468; IBTB 55.62%, 287/516; RAS 38.92%, 260/668; bpred 559/604; BHT 79/80):**
  All untoggled points are wide storage/data/address bits not exercised by the short
  tests: BTB arrays `safe_q[]` 230/512, `is_cond_q[]` 243/512, `rvclo_q[]` 81/512,
  `valid_q[]` 258/512; IBTB `valid_q[]` 62/128, `ibtb_target_o[]` 28/64, tag/pc buses;
  RAS `stack_q/d[].ra[]` 89/256 each, `ras_flush_i` 0/2 (still tied `1'b0` in IFU, line
  1313); high address bits of PC/target buses (small programs live in low 64 KiB);
  `rst_n` 1/2 (reset only pulled once). `gshare_hash[]` is 0/20 because gshare is
  compiled out (`SCR1_BP_GSHARE` commented, A-09). `btb_flush_i` (D-02 fix) is fully
  toggled by the SMC tests. → toggle cannot reach 90% without long/random programs
  covering the full address space and more table entries, or explicit exclusions for
  storage arrays and tied/config nets (plan §5.3 allows high-fanout config/ifdef nets
  and exclusions with justification).
  **Historical fixed-RTL 118-test run:** BPU 50.16% (2175/4336), BTB 40.52% (1000/2468),
  IBTB 55.43% (286/516), RAS 251/668; **historical C31-baseline 114-test run, BPU 49.70%, 2153/4332:** the 5 cycle-4/5
  tests added +14 BPU toggle points (BTB `rvclo_q[]` 65→67/512, `safe_q[]`
  191→198/512, `is_cond_q[]` 217→219/512, `valid_q[]` 229→230/512; IBTB 283→285:
  `ibtb_target_o[]` 26→28/64); the 2 cycle-6 tests added **+10** (BTB 967→977/2464);
  C31 adds **+2** (BTB 977→979/2464); IBTB/RAS/bpred unchanged.

### 5.2 IFU (`scr1_pipe_ifu.sv`) — 5 line points, 9 branches, 33 expr points

The current `171a073` 125-test run leaves **5 line / 9 branch / 33 expr** IFU points
uncovered (same counts as the 114/118-test runs; fixed-RTL line numbers 450/471/477/555/630/
760/908/913/927 — see the §5 intro mapping); the directed tests exercise no wait-state,
IMEM-error, WFI or debug-pbuf path (note: `bpu_irq_wfi` exercises WFI at core/UVM level,
not the IFU discard/IMEM-error paths). IFU toggle is **74.96%** (1928/2572) on the current
run; historical: 74.73% (118-test), 74.51% (48-BPU set) → 74.67% at 53 BPU → 74.71% at
55 BPU (unchanged at 58 BPU; 1920/2570). `imem_resp_discard_cnt[]` stays 0/6,
`hdu2ifu_pbuf_*` and `pipe2ifu_stop_fetch_i` stay untoggled.

| Point | Reason / classification |
|---|---|
| line 469 (0/1) + case branch | `SCR1_IFU_INSTR_NONE : q_wr_size = NONE` in the non-NO_DEC queue-write decoder. Under `imem_resp_ok & ~imem_resp_discard_req`, `instr_type` (lines 388-407) is always assigned one of RVC_NV / RVI_LO_NV / RVI_* — `NONE` is impossible. **Dead/unreachable line.** |
| branch 553 `default` | `case (q_wr_size)` in the queue-write `always_ff`; `q_wr_en = imem_resp_vd & ~q_flush_req` (line 539) implies `imem_resp_ok & ~discard_req`, so `q_wr_size` is only HI or FULL; `NONE`/default cannot occur. **Unreachable.** |
| line 448 else (1/2) + branch | `if (~imem_resp_discard_req)` else: `imem_resp_discard_req` never became 1 in this run because the L2 TB used `IMEM_PATTERN=FFFFFFFF` (zero-wait IMEM): with immediate responses and redirects, no pending IMEM transaction is ever left to discard (`imem_resp_discard_cnt[]` 0/6 toggled). **Missing stimulus: wait-state pattern run** (the existing `run_l2_sweep.sh` uses 6 wait patterns; the coverage run did not). |
| line 475 + branch + expr 654/655/743/… | `else if (imem_resp_er)`: instruction-memory error response path. The L2 memory TB **never drives `imem_hresp=ERROR`** (`scr1_memory_tb_ahb.sv:317,326` always `SCR1_HRESP_OKAY`), so `imem_resp_er` is unachievable in this environment. **Unreachable in this TB** (needs an error-injection hook or a directed TB test). |
| branch 755 cond_then, line 755 | `imem_resp_er_discard_pnd` (error path, same as above). **Unreachable in this TB.** |
| branch 628 cond_then | `ifu_stop_req` in `FETCH` = `pipe2ifu_stop_fetch_i | imem_resp_er_discard_pnd`; `pipe2ifu_stop_fetch_i` is driven only by `wfi_run2halt` (`scr1_pipe_top.sv:304`). **The set now includes `bpu_irq_wfi`**, but it exercises WFI with an already-pending locally-enabled IRQ (no halt); the `wfi_run2halt`/sleep path is not taken, so this line stays uncovered (also explains EXU WFI lines). |
| branch 903 cond_then | `q_err_head ? 1'b1 : ...` — error-queue head never set (no IMEM error). **Unreachable in this TB.** |
| lines 908, 922 + branches | `if (hdu2ifu_pbuf_fetch_i)` in the debug-program-buffer fetch path (`SCR1_DBG_EN` is defined in `CFG_RV32IMC_MAX`); **no debug/pbuf test** (`hdu2ifu_pbuf_*` toggle 0/64). **Missing debug test.** |
| expr 33 points | Dominated by the same classes: discard/zero-wait (`391, 448, 611, 654, 655, 657, 743, 764, 771`), error (`743, 755, 899, 903, 904`), WFI/debug (`487, 609, 628, 771`), and constant/unreachable conditions (`1047` `btb_bht_valid_fetch==0` on `btb_is_cond_fetch`, `1233` IBTB non-link target (`rs2` not link) — the tests only use linked/known targets, `1291` RAS with non-link c.jr). `gshare_hash`/gshare expressions are not compiled (`SCR1_BP_GSHARE` off, A-09). |

**F18 / no-decode:** `SCR1_CFG_RV32IMC_MAX` does not define `SCR1_NO_DEC_STAGE`
(this is the custom-config branch only), so the no-decode-stage RTL
(`ifdef SCR1_NO_DEC_STAGE` blocks, e.g. IFU lines 450-466) is **not compiled**
into the coverage model and contributes nothing to the denominator. CFG-16
(no-decode) is excluded by F18; it is not covered by this report.

### 5.3 EXU (`scr1_pipe_exu.sv`) — 8 line points, 12 branches, 51 expr points

The current `171a073` 125-test run leaves **8 line / 12 branch / 51 expr** EXU points
uncovered (same counts as the 114/118-test runs; fixed-RTL line numbers 597/607/612/639/640/
644/652/653/725/803/805 — see the §5 intro mapping). The 3 C31 IRQ tests had closed
**7 EXU expr points** (IRQ entry / `exu2csr_take_irq_o` / `csr2exu_ip_ie_i` /
trap-vector expressions); on the current run EXU toggle is **77.25%** (2560/3314), up
+14 toggle points from the 118-test run (76.83%, 2546/3314); debug/TDU/WFI signals remain
untoggled (WFI is exercised by `bpu_irq_wfi` but not the EXU halt/run toggles in this
coverage build's path, see §5.3 table). The table below keeps the pre-fix line numbers
(historical). All remaining EXU misses are non-predictor features that the BPU/ISA/IRQ
set does not exercise; the predictor train/mispredict/redirect paths
(`bp_mispredict`, `bp_recover_seq`, `bp_mispred_*`) are covered (they are exercised
by the BPU tests and appear hit in the branch/expr data).

| Point | Reason / classification |
|---|---|
| lines 604, 649, 650 (+ branches) | Hardware breakpoint/trap value: `exu2hdu_ibrkpt_hw_o`, `tdu2exu_ibrkpt_exc_req_i`, `tdu2lsu_dbrkpt_exc_req_i` — TDU trigger breakpoints not exercised (no trigger test). |
| line 609 (+ branch) | `csr2exu_rw_exc_i` → `ILLEGAL_INSTR`; illegal CSR access exception not exercised (the 4 illegal-instruction tests trap via `exu_queue.exc_req` instead, 18 hits). |
| lines 636-637 (+ branches; line 641 cond_else) | `INSTR_ACCESS_FAULT` trap value and the `exu_illegal_instr` (CSR/illegal rs1) mtval branch; instruction access fault requires `imem_resp_er`, **unreachable in the L2 TB** (always OKAY). |
| line 594 branch cond_then | `hdu2exu_dbg_halt2run_i` debug halt→run; no debug test. |
| line 722 (1/2) + branch | `wfi_halted_ff <= wfi_halted_next` (`wfi_halted_upd`); `bpu_irq_wfi` does not enter the sleep/halt path (pending IRQ), so these WFI lines remain uncovered. |
| lines 800, 802 (+ branches) | New-PC mux arms `dbg_run_start_npbuf` (debug) and `wfi_run_start_ff` (WFI). |
| expr 51 points | Debug/trigger (`hdu2exu_*`, `tdu2exu_ibrkpt`, `tdu2lsu_dbrkpt`, `hdu2exu_pbuf_fetch`), WFI (`wfi_halted_ff`, `wfi_halt_req`, `wfi_run_req`, `wfi_run_start_ff`), `hdu2exu_irq_dsbl_i` (debug IRQ-disable; IRQ entry itself is now exercised), illegal instruction mtval (`640/641`), and the `SCR1_NO_DEC_STAGE`-inactive combinations. |

### 5.4 Reset-only and tied signals

`rst_n` toggle points are 1/2 for every block because reset is asserted only at time
0 (a 1→0 reset pulse is not part of the L2 program flow; `bpu_reset_*` tests use the
core reset via the TB only for the core, not the per-block signal `rst_n` in this
coverage model — the reset behavior itself is verified functionally and formally
FV-012). `ras_flush_i` is tied to `1'b0` in the IFU instance (fixed-RTL line 1313) and
never toggles. The new `btb_flush_i` (D-02 fix) is driven by `exu2ifu_fencei_i` and is
fully toggled by the SMC tests. These reset/tied points are unchanged in both the
114-test and the current 118-test runs.

## 6. Conclusion for M6 and remaining work

1. **Coverage flow is reproducible** (`run_codecov.sh`), and the current **125-test run**
   (69 BPU + 56 ISA) completed on the **`171a073`** tree (integrated C31F + WTESTS, RTL
   unchanged == `bpd@7781aa6`; log `/tmp/int3_logs/codecov.log`, artifacts
   `/tmp/int3_codecov/work/`): **125/125 L2 PASS**, exit 0, 125 per-test DBs merged,
   Verilator 5.055 line/branch/expr/toggle instrumentation, lcov/annotated sources and
   per-file/uncovered reports written. The committed wrapper was not modified (new
   `scr1_ahb_wrapper_cov.c` is used). RTL totals are 65.65%/59.04%/68.14%/55.21%
   (line/branch/expr/toggle); BPU+IFU+EXU scope 93.39%/91.99%/87.12%/65.96%; BPU
   95.45/95.24/92.86/51.98, IFU 94.57/93.79/90.35/74.96, EXU 91.21/88.00/82.11/77.25.
   Delta vs the historical 118-test fixed-RTL run: RTL +2.39/+2.49/+0.70/+1.74 pp,
   scope toggle +0.97 pp (BPU toggle +1.82, IFU +0.23, EXU +0.42). Historical runs:
   118-test fixed-RTL (62 BPU + 56 ISA, `f9eeb05`: RTL 63.26/56.55/67.44/53.47, scope
   64.99 toggle; `/tmp/fixint_logs/codecov.log`) and 114-test C31-baseline (58 BPU + 56 ISA,
   `6382ef0` = `89154fe` + `c31.patch`) — both PASS; C31 added +23 line/+28 branch/+25
   expr/+283 toggle in RTL.
2. **§5.3 targets are not fully met** with the current tests:
   * BPU predictor blocks: after unreachable waivers (RAS simultaneous pop+push 2
     lines/2 branches/1 expr; bpred constant-parameter expr 3), line/branch/expr are
     100%; **toggle is 51.98%** (storage arrays, wide buses, tied `ras_flush_i`,
     `rst_n`, gshare-out signals) and does not meet 90%.
   * IFU: 94.57% line / 93.79% branch / 90.35% expr / **74.96%** toggle. Remaining
     points are: dead/unreachable (`SCR1_IFU_INSTR_NONE` case and `q_wr_size` default),
     IMEM error paths unreachable in the TB, discard paths needing a wait-state
     pattern, WFI stop-fetch, debug pbuf.
   * EXU: 91.21% line / 88.00% branch / **82.11%** expr / **77.25%** toggle — TDU
     trigger, debug, WFI, illegal CSR and IMEM error paths not exercised (IRQ entry
     covered by C31).
   * **FSM coverage not measured** (`--coverage-fsm` internal error; see §3) and
     **MC/DC not available** in Verilator 5.055. Per owner decision these are
     **deferred until a tool supporting FSM and MC/DC arrives — not waived**.
   * Verilator coverage is not a 100% equivalent of xsim `-cc` coverage. Toggle/expr
     points include TB and whole-SoC signals; FSM/cover integration with functional
     coverage (CG) is separate.
   * **The current numbers are provisional Verilator 5.055 measurements**; the agreed
     interim tool is **xsim 2023.2** (`xelab --cc_type sbct` + `xcrg`, statement/
     branch/condition/toggle only); **xsim flow implemented and run 2026-12-25** on baseline
     `171a073` (`proposals/XSIM_COV.md`: default **87/87**, 701 s; SCOPE 94.36/91.86/94.67/6.99%;
     FSM/MC-DC not measured; historical 77/77, `-a` 78/78, SCOPE 94.36/91.86/93.33/6.35%).
3. **To close M6 code coverage** (recommended, in order):
   * interim **xsim 2023.2** code-coverage flow (`xelab --cc_type sbct` + `xcrg`) is
     implemented and was run 2026-12-25 on the current 69-test/87-run core suite (default
     **87/87**, 701 s; SCOPE 94.36/91.86/94.67/6.99%; `proposals/XSIM_COV.md`); keep FSM/MC-DC
     explicitly deferred until a supporting tool is available (not a waiver);
   * add a wait-state coverage run (`IMEM_PATTERN`/`DMEM_PATTERN` sweep, e.g.
     `55555555`/`7FFFFFFF`) to cover the IFU discard path;
   * add/execute tests for WFI sleep/wake (current `bpu_irq_wfi` covers WFI with an
     already-pending locally-enabled IRQ; the sleep/timer-wake path, debug
     program-buffer fetch, TDU triggers and illegal CSR access remain uncovered); add an
     IMEM error-injection hook to the L2 TB for `imem_resp_er` (currently impossible:
     `imem_hresp` always OKAY);
   * prepare a **separate, revised and minimized waiver/exclusion list** with
     justification for unreachable points (RAS pop+push in IFU, `SCR1_IFU_INSTR_NONE`/
     `q_wr_size` default, constant-parameter bpred expr) and toggle exclusions for
     storage arrays/tied/config nets, per plan §5.3/§5.5; the **136 proposed / 117
     remaining waivers are not approved** and must be reviewed/reduced by the owner
     (W-35/W-37 covered and removed from proposed; N-3 candidate 137/116/85.94% optional,
     not approved; T-2 config-scoped plan; W-33 keep corrected);
   * for FSM and as a cross-check, run xsim code coverage (`xelab --cc_type sbct` +
     xcrg) on the core UVM suite; do not treat Verilator `--coverage-fsm` (broken
     `scr1_memory_tb_ahb.sv:55` 4-state `1'bx` internal error) as closure.
