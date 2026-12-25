# M6: Code Coverage (Verilator 5.055)

> **Baseline `0b76537` (current, 2026-12-25; COV2 integrated in `6e5aba7`, BINS2 analysis in `0b76537`):**
> the current tree adds **wait-state coverage runs** to the Verilator flow
> ([`proposals/COV2.md`](proposals/COV2.md), [`proposals/cov2.patch`](proposals/cov2.patch)):
> `run_codecov.sh` now runs the **139 default L2 tests** (83 BPU + 56 ISA) **plus 4
> additive wait-state L2 runs** by default (`COV_WAIT=1`): `bpu_wfi_halt` and
> `bpu_imem_err` under `IMEM_PATTERN=FFFFFFF0` and `IMEM_PATTERN=00000000`; `COV_WAIT=0`
> disables them and restores the 139-test flow. Clean run: **143/143 L2 PASS** (139
> default + 4 wait; ~2m40s; log `/tmp/cov2_codecov_final.log`, artifacts
> `/tmp/cov2_codecov/work/`). **RTL, TB and tests are unchanged** (`git diff -- scr1/src`
> empty; only `scr1/sim/run_codecov.sh` changed, +59/−3); baseline remains **83 BPU
> tests / 101 core runs**; functional coverage **709/962** and waivers **136/117**
> unchanged ([`proposals/BINS2.md`](proposals/BINS2.md)). **Verilator 5.055 provisional,
> 139 default + 4 wait:** BPU **95.45/95.24/92.86/85.54** (42/44, 40/42, 52/56,
> 3709/4336; unchanged), IFU **96.74/97.24/96.49/80.91** (89/92, 141/145, 330/342,
> 2081/2572), EXU **98.90/98.00/91.23/83.04** (90/91, 98/100, 260/285, 2752/3314;
> unchanged), scope (BPU+IFU+EXU) **97.36/97.21/94.00/83.56** (221/227, 279/287,
> 642/683, 8542/10222); RTL **69.51/62.80/71.31/62.55** (1190/1712, 1236/1968,
> 1822/2555, 21045/33646); all instrumented **70.56/64.00/71.86/61.94** (1426/2021,
> 1424/2225, 1956/2722, 23120/37326). **Delta vs the 139-default run:** IFU
> **+1.09/+0.69/+2.05/+0.16 pp** (+1 line / +1 branch / +7 expr / +4 toggle), scope
> **+0.44/+0.35/+1.03/+0.03 pp** (+1/+1/+7/+4), RTL **+0.35/+0.30/+0.27/+0.02 pp**
> (+6/+6/+7/+6), BPU/EXU **0**; all-points **+0.50/+0.45/+0.29/+0.11 pp**.
> `uncovered.txt` sha256 `41e33a26ad918d456354c207d8cb7a5613419083a37135c9e69bab8612bc2314`
> (was `41c543c7…`), `uncovered_toggle.txt` sha256
> `19a06684b6450ccdbf09bf0588998f57cdefecaa60cc5c1464cf541e373a807a` (was `b3340fca…`).
> **Closed:** IFU line **450** (else `imem_resp_discard_req=1`), branch **450 else**, and
> **7 expr** (393, 450, 656, 657, 748, 769[0], 776 `stop_fetch && !q_has_free_slots`); 4
> IFU toggle points (`imem_resp_discard_cnt[0]`, `imem_resp_discard_req`). **Structural
> proofs:** `q_full` (`imem_pnd_txns_cnt==7`) and `discard_cnt[1:2]` are unreachable —
> the router FSM serialises IFU requests, so `imem_pnd_txns_cnt∈{0,1}`; expr 1243 and
> 1301 are contradictory predicates; expr 1053 is warm-reset-only (no mid-run reset in
> the L2 TB); expr 776 `stop_fetch && ifu_fsm_fetch==0` is debug/WFI-open. **Upper bounds
> — §5.3 targets unreachable in the current scope:** line remaining 6 (3 debug + 3
> structural) → M-mode max **97.36%**, even with debug **98.68%** (<99); branch remaining
> 8 (4 debug + 4 structural) → M-mode **97.21%**, debug max **98.60%**; expr remaining 41
> (19 debug + 20 structural + 1 reset-only + 1 WFI-open) → M-mode max **94.14%**,
> debug+warm reset **97.07%**; toggle remaining 1680 (structural ~1469 + debug 152 + open
> 59) → M-mode max **84.14%**, debug max **85.63%** (<90); FSM not measured (no tool;
> deferred). **§5.3 targets (line≥99, branch≥98, expr≥95, toggle≥90, FSM 100%) are not met
> and are unreachable in the current scope without exclusions / scope revision / debug /
> TB.** **xsim 2023.2 coverage: 101/101 unchanged (890 s), not re-run after COV2;
> COV_WAIT wait-state runs exist only in the Verilator `run_codecov.sh` (xsim flow not
> updated); COV2 numbers above are Verilator-only.** FSM/MC-DC deferred, not waived.
> Functional coverage: **709/962 = 73.70%**, Score **86.1011**, **136 proposed / 117
> remaining**, adjusted **709/826 = 85.84%** — unchanged; [`proposals/BINS2.md`](proposals/BINS2.md)
> proves N-1/N-2 structurally unreachable in-contract (outside-contract
> SMC-without-`fence.i` diagnostics hit=1/2) and recommends reclassifying them
> remaining→waiver (not approved; conditional N-1+N-2 → 138/115/86.04%, +N-3 →
> 139/114/86.15%). Historical 139-default (`71a681a`), 125-test (`171a073`) and 118-test
> (`f9eeb05`) runs are retained below. Artifacts: `/tmp/cov2_codecov/work/`; report
> [`proposals/COV2.md`](proposals/COV2.md); integration context
> [`proposals/INT4.md`](proposals/INT4.md).

> **Historical — baseline `71a681a` (139 default tests, 2026-12-25; INT4 — COVLINE + COVTOG integrated; superseded by COV2 `6e5aba7`):** the
> tree integrated COVLINE + COVTOG coverage-closure tests and the TB-only memory-model
> fix ([`proposals/INT4.md`](proposals/INT4.md), [`proposals/COVLINE.md`](proposals/COVLINE.md),
> [`proposals/COVTOG.md`](proposals/COVTOG.md)): **14 new tests → 83 BPU tests** (69 + 6
> COVLINE `bpu_tdu_trigger`, `bpu_tdu_dtrigger`, `bpu_illegal_csr`, `bpu_wfi_halt`,
> `bpu_imem_err`, `bpu_dmem_err` + 8 COVTOG `bpu_btb_toggle`, `bpu_ibtb_toggle`,
> `bpu_addr_toggle`, `bpu_ras_toggle`, `bpu_data_toggle`, `bpu_straddle_toggle`,
> `bpu_mret_toggle`, `bpu_trap_csr`); **101 core runs** (71 plain + 30 special); RTL
> unchanged == `bpd@7781aa6` (`git diff -- scr1/src` empty). Clean code-coverage re-run
> (`run_codecov.sh --with-isa`): **139/139 L2 PASS** (83 BPU + 56 ISA), Verilator 5.055
> provisional: BPU **95.45/95.24/92.86/85.54** (42/44, 40/42, 52/56, **3709/4336**), IFU
> **95.65/96.55/94.44/80.75** (88/92, 140/145, 323/342, 2077/2572), EXU
> **98.90/98.00/91.23/83.04** (90/91, 98/100, 260/285, 2752/3314), scope (BPU+IFU+EXU)
> **96.92/96.86/92.97/83.53** (220/227, 278/287, 635/683, 8538/10222); RTL
> **69.16% (1184/1712) / 62.50% (1230/1968) / 71.04% (1815/2555) / 62.53% (21039/33646)**;
> all instrumented **70.06/63.55/71.57/61.83** (1416/2021, 1414/2225, 1948/2722, 23077/37326).
> **Delta vs the 125-test `171a073` baseline:** RTL **+3.51 / +3.46 / +2.90 / +7.32 pp**
> (+60 line / +68 branch / +74 expr / +2464 toggle); BPU toggle **+33.56 pp**
> (2254→3709, +1455); IFU **+1.08 / +2.76 / +4.09 / +5.79 pp**; EXU
> **+7.69 / +10.00 / +9.12 / +5.79 pp**; scope **+3.53 / +4.87 / +5.85 / +17.57 pp**
> (+8 line / +14 branch / +40 expr / +1796 toggle). `uncovered.txt` sha256
> `41c543c72852f8b65029de750cc810fc56d4cd6d8be57a5c8ba0ad60747252b8`; `uncovered_toggle.txt`
> sha256 `b3340fcabfad86d80e5488ee0ae727a094acb0e8afdc00ab0ea90028f448208e` (was
> `abdb8455…` / `d4588937…`). **Closed (line/branch/expr):** IFU line 477 + branches
> 477/630/760/908 + 14 expr outcomes; EXU lines 607/612/639/652/653/725/805 + 9 branches +
> 26 expr outcomes; TDU/LSU/CSR/IDU/top/AHB/RAS toggle (TDU, LSU 100% line, CSR, pipe_top,
> imem/dmem AHB+router); **closed toggle:** BPU BTB/RAS/IBTB/bpred, IFU/EXU wide PC/data
> buses and error/trap/TDU/WFI points. **Remaining:** debug/HDU-only paths, IFU discard /
> `q_full` (needs IMEM wait states; `IMEM_PATTERN=FFFFFFFF`), RAS flush/pop+push structural,
> BPU toggle residual **627 bits structurally unreachable** (COVTOG §5); IFU 495 / EXU 562
> toggle bits remain. **§5.3 targets not met** (line 96.92<99, branch 96.86<98,
> expr 92.97<95, toggle 83.53<90); **FSM/MC-DC not measured** (deferred, not waived).
> Functional coverage: **709/962 = 73.70%**, Score **86.1011**, **136 proposed / 117
> remaining**, adjusted **709/826 = 85.84%** — **unchanged** (0 closed/0 new bins; the new
> COVLINE/COVTOG tests add no functional bins, see [`proposals/WAIVERS_REVIEW.md`](proposals/WAIVERS_REVIEW.md)
> addendum); optional `-a` equivalent **712/962 = 74.01%**, Score 86.2763, CG-10 44/136,
> remaining 114, adjusted 86.20%. Artifacts: `/tmp/int4_logs/codecov.log`,
> `/tmp/int4_codecov/work/`; report [`proposals/INT4.md`](proposals/INT4.md) §4, 4.1–4.3.
> **Historical — baseline `171a073` (2026-12-25; INT3, 125-test set; superseded by `71a681a`):** integrated C31F (5 IRQ/WFI/reset tests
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

> **Interim xsim 2023.2 code coverage (current, baseline `71a681a`, 2026-12-25):** flow
> `scr1/sim/run_xsim_codecov.sh` + `xsim_codecov_report.py` (`xelab --cc_type sbct`; `xcrg`
> merge/report); script test list synchronized with `run_cov.sh` (101 runs); durable
> [`proposals/XSIM_COV.md`](proposals/XSIM_COV.md). **101/101 PASS**, rc=0, **890 s**
> (`/tmp/int4_xsim_cc/work101/`). xsim SCOPE (BPU+IFU+EXU) **statement 96.87% / branch 96.90%
> / condition 96.00% / toggle bits 32.16%** (309/319, 250/258, 72/75, 17202/53488; xcrg per-file
> avg 50.42%); BPU 92.86/94.74/100/30.17; IFU 96.50/96.72/100/49.68; EXU
> 99.17/97.96/78.57/63.05; RTL 32 files 75.04/63.64/56.23/34.61; ALL
> 81.44/66.41/66.88/27.94. Detail: [`proposals/XSIM_COV.md`](proposals/XSIM_COV.md).
> The previous xsim **87/87** run (baseline `171a073`; SCOPE 94.36/91.86/94.67/6.99, BPU
> 92.86/94.74/100/3.31, IFU 95.80/93.44/97.96/47.44, EXU 93.33/88.78/78.57/55.26, RTL
> 68.77/58.99/46.62/15.39, ALL 78.92/63.49/62.11/14.04) and the older 77/77, `-a` 78/78
> numbers are **historical**. xsim definitions differ from Verilator (toggle includes array
> bits; condition ≠ MC/DC; `scr1_pipe_ras.sv` conditions not instrumented); keep both sets
> separately. **FSM/MC-DC not measured** (deferred, not waived); §5.3 targets not met.

> **Interim xsim 2023.2 code coverage — historical baseline `171a073` (2026-12-25; 87 runs,
> superseded by `71a681a` / 101 runs):** flow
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


> **Owner decision 2026-12-21 (updated for the `71a681a` baseline):** **interim tool is xsim 2023.2** —
> `xelab --cc_type sbct` (statement, branch, condition, toggle) + `xcrg` report; a tool
> supporting **FSM and MC/DC will arrive later** (FSM/MC-DC deferred, not waived; interim
> condition coverage is not a substitute). Numbers below are the **provisional Verilator 5.055**
> measurements (line/branch/expr/toggle; no MC/DC; FSM experimental/internal error), kept as separate provisional/auxiliary numbers; the xsim flow is implemented/run (current 2026-12-25: baseline `71a681a`, default **101/101**, 890 s, SCOPE 96.87/96.90/96.00/32.16%; historical 87/87, 701 s, SCOPE 94.36/91.86/94.67/6.99%, and 77/77, `-a` 78/78, SCOPE 94.36/91.86/93.33/6.35%); these Verilator numbers are not waiver-accepted and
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
**Status (current, baseline `0b76537`, fixed RTL; COV2 integrated in `6e5aba7`):** flow
implemented and executed on the **139 default L2 tests (83 BPU + 56 ISA) + 4 additive
wait-state L2 runs = 143 L2 runs**: **143/143 L2 PASS** (`run_codecov.sh --with-isa`,
`COV_WAIT=1` default; exit 0, ~2m40s; log `/tmp/cov2_codecov_final.log`, artifacts
`/tmp/cov2_codecov/work/`; `COV_WAIT=0` → 139/139). **Code-coverage targets of §5.3 are
not met and are unreachable in the current scope** (upper bounds in §4.3). BPU predictor
blocks: **95.45/95.24/92.86** line/branch/expr and toggle **85.54%** (3709/4336; the
remaining 627 toggle bits are structurally unreachable, see §5.1/COVTOG §5); IFU
**96.74% line / 97.24% branch / 96.49% expr / 80.91% toggle** (was 95.65/96.55/94.44/80.75);
EXU **98.90% / 98.00% / 91.23% expr / 83.04% toggle** (unchanged); BPU+IFU+EXU scope
**97.36% / 97.21% / 94.00% / 83.56% toggle** (was 96.92/96.86/92.97/83.53); RTL
**69.51% / 62.80% / 71.31% / 62.55%**. Historical — 139 default tests (`71a681a`):
139/139 PASS; BPU 95.45/95.24/92.86/85.54; IFU 95.65/96.55/94.44/80.75; EXU
98.90/98.00/91.23/83.04; scope 96.92/96.86/92.97/83.53; RTL 69.16/62.50/71.04/62.53.
Historical (`171a073`, 125-test L2 set, 69 BPU + 56 ISA): 125/125 PASS; BPU toggle 51.98%
(2254/4336); IFU 94.57/93.79/90.35/74.96; EXU 91.21/88.00/82.11/77.25; scope
93.39/91.99/87.12/65.96; RTL 65.65/59.04/68.14/55.21. Historical (`f9eeb05`, 118-test L2
set, 62 BPU + 56 ISA): 118/118 PASS; BPU toggle 50.16% (2175/4336); IFU 74.73%; EXU
76.83%; scope 64.99%. **Current** FSM coverage was not measurable (Verilator internal
error, see §3) and MC/DC is not available in Verilator 5.055. **Historical detail
(114-test C31-baseline run, 58 BPU, pre-fixed-RTL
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
the current-baseline notes); closing them needs extra tests/TB hooks and/or waivers (§6).

## 1. New files and repository state

| File | Purpose |
|---|---|
| `scr1/sim/run_codecov.sh` | reproducible flow: instrumented L2 build, per-test L2 runs, coverage merge, annotate/lcov/summary |
| `scr1/sim/codecov_report.py` | parses merged `coverage.dat` → `file_coverage.csv`, `coverage_summary.md`, `uncovered.txt`, `uncovered_toggle.txt` |
| `scr1/sim/scr1_ahb_wrapper_cov.c` | copy of the committed Verilator wrapper (`sim/verilator_wrap/scr1_ahb_wrapper.c`) plus `coveragep()->write()` at exit; the committed wrapper is not modified |
| `scr1/bpd_docs/code_coverage.md` | this report |

No RTL (`scr1/src/**`) and no tests were modified by this documentation sync. COV2
(`6e5aba7`) changes only `scr1/sim/run_codecov.sh` (+59/−3): the default flow is **139 L2
tests (83 BPU + 56 ISA) + 4 additive wait-state L2 runs** (`COV_WAIT=1`; `COV_WAIT=0` =
139), RTL/TB/tests unchanged. Historical integrated baseline `71a681a` added 14 tests
(COVLINE + COVTOG) and a TB-only memory-model fix (`scr1_memory_tb_ahb.sv`), RTL unchanged
== `bpd@7781aa6`; BINS2 (`0b76537`) is functional-bin analysis only (diagnostic `.S/.ld`
under `proposals/bins2_diag/`, not baseline tests; coverage not affected).
**Current run (baseline `0b76537`, 2026-12-25; COV2):** **143 L2 runs = 139 default (83 BPU
+ 56 ISA) + 4 wait-state** (`bpu_wfi_halt`, `bpu_imem_err` × `IMEM_PATTERN=FFFFFFF0`,
`00000000`), **143/143 L2 PASS** (log `/tmp/cov2_codecov_final.log`, one DB per run in
`/tmp/cov2_codecov/work/`; 143 DB files; `COV_WAIT=0` was verified on a subset and the
139-test default part is identical inside the 143 run). **Historical — 139-default
(`71a681a`, `COV_WAIT=0`):** 139 tests = 83 BPU + 56 ISA, 139/139 PASS
(`/tmp/int4_logs/codecov.log`, `/tmp/int4_codecov/work/`; 139 DB files). **Historical —
`171a073` 125-test run:** 69 BPU + 56 ISA, 125/125 PASS (`/tmp/int3_logs/codecov.log`,
`/tmp/int3_codecov/work/`; 125 DB files). **Historical:** fixed-RTL `f9eeb05` **118-test
run** (62 BPU + 56 ISA, 118/118 PASS, `/tmp/fixint_codecov/work/`) and the **114-test
C31-baseline run** (58 BPU + 56 ISA, data commit `6382ef0`/HEAD `89154fe` + `c31.patch`,
RTL baseline `bpd@8b25359`; `/tmp/c31int_codecov/`) is described in §4/§5 below; the
111-test run (55 BPU + 56 ISA, `c1f4793`/`e08ca8d`), 109-test run (53 BPU + 56 ISA, HEAD
`20dada3`, `0d7c20a`) and 104-test run (48 BPU + 56 ISA, HEAD `2af5a7b`, `9232b25`) are
likewise historical. The current delta in the top note compares 143 runs against the
139-default run; the historical 139-baseline delta compared against the 125-test `171a073`
run; the historical fixed-RTL delta compared against the 114-test C31-baseline run.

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
* **Tests (current 143-run set, baseline `0b76537`; COV2):** all **139 default L2 tests**
  = **83 BPU tests** (69 previous + 6 COVLINE `bpu_tdu_trigger`, `bpu_tdu_dtrigger`,
  `bpu_illegal_csr`, `bpu_wfi_halt`, `bpu_imem_err`, `bpu_dmem_err` + 8 COVTOG
  `bpu_btb_toggle`, `bpu_ibtb_toggle`, `bpu_addr_toggle`, `bpu_ras_toggle`,
  `bpu_data_toggle`, `bpu_straddle_toggle`, `bpu_mret_toggle`, `bpu_trap_csr`) + **56 ISA
  tests** (`--with-isa`) **+ 4 additive wait-state runs** (`COV_WAIT=1` default:
  `bpu_wfi_halt` and `bpu_imem_err` under `IMEM_PATTERN=FFFFFFF0` and `IMEM_PATTERN=00000000`;
  datasets saved as `<test>__imem<pattern>.dat`, merged into the same DB), each run through
  the unmodified strict `sim/bpu_l2/run_l2.sh` gate (full-trap ISS retire-stream compare,
  final 1 MiB memory compare, TB `OK PASS`, timeout): **143/143 L2 PASS** (logs in
  `/tmp/cov2_codecov/work/logs/`). A separate coverage DB is kept per run
  (`work/cov/<test>.dat`), so tests are individually attributable; all 139 default + 4 wait
  DBs are present (143 files). `COV_WAIT=0` disables the wait-state runs (verified on the
  `-n bpu_safe` subset: 1 DB, no wait rows); `COV_WAIT_TESTS=all` runs all selected tests
  under the patterns. **Historical — 139-default `71a681a` run** (83 BPU + 56 ISA, logs
  `/tmp/int4_codecov/work/logs/`), **125-test** `171a073` run (69 BPU + 56 ISA,
  `/tmp/int3_codecov/work/`), the **118-test** fixed-RTL run (62 BPU + 56 ISA,
  `/tmp/fixint_codecov/work/`) and the **114-test** C31-baseline run (58 BPU + 56 ISA,
  `/tmp/c31int_codecov/`) are historical.
* **Merge/annotate:**
  `verilator_coverage --write merged.dat cov/*.dat`,
  `--write-info coverage.info merged.dat` (lcov, current run: 37 source files,
  42 483 BRDA, 6 337 DA — same static point counts as 139-default),
  `--annotate work/annotate --annotate-all merged.dat`,
  `--report summary,hier merged.dat`.
* **Metrics extraction:** `coverage.dat` records carry `t` = `line` / `branch` /
  `expr` / `toggle` and a hit count. `codecov_report.py` counts hit/total points per
  file; the totals match `verilator_coverage --report summary` exactly (e.g. line
  1426/2021 = 70.56% for all instrumented points in the current 143-run). `verilator_coverage --report summary` also gives the same
  scope. `line` points are Verilator statement/block points (a line can have more
  than one point); `branch` points are if/case arms and ternary outcomes; `expr`
  points are condition/expression outcome permutations; `toggle` points are
  `0→1`/`1→0` per signal bit.
* **Not measured:** MC/DC; FSM state/arc coverage (see §3); cross-module
  functional coverage (separate CG model and reports).

### Commands

```bash
# build instrumented L2 + 83 BPU + 56 ISA + 4 wait-state runs (143 L2) through run_l2.sh + merge + report
bash scr1/sim/run_codecov.sh --with-isa
# 139 default only (wait-state runs disabled)
COV_WAIT=0 bash scr1/sim/run_codecov.sh --with-isa
# all selected tests under the wait-state patterns, or custom subset
COV_WAIT_TESTS=all bash scr1/sim/run_codecov.sh -n "bpu_wfi_halt bpu_imem_err"
# expression coverage off (line/toggle/branch only), or custom test set
CODECOV_EXPR=0 bash scr1/sim/run_codecov.sh -n "bpu_safe bpu_ras bpu_ibtb"
# re-merge existing per-test databases and regenerate reports only
bash scr1/sim/run_codecov.sh --no-run --no-build
```

Artifacts for the current COV2 run (`/tmp/cov2_codecov/work/`): `merged.dat`,
`coverage.info` (37 source files, 42 483 BRDA / 6 337 DA), `annotate/` (per-line annotated
RTL), `verilator_coverage_report.txt`, `coverage_summary.md`, `file_coverage.csv`,
`uncovered.txt` (93 lines), `uncovered_toggle.txt` (119 signal groups),
`logs/<test>.l2.log`, `cov/<test>.dat` (143 files: 139 default + 4 wait);
`build_info.txt` records the build HEAD, run time, Verilator 5.055, the coverage flags and
`default_imem_pattern` / `cov_wait` / `wait_patterns` / `wait_tests`. `uncovered.txt` sha256
is `41e33a26ad918d456354c207d8cb7a5613419083a37135c9e69bab8612bc2314`;
`uncovered_toggle.txt` sha256 is
`19a06684b6450ccdbf09bf0588998f57cdefecaa60cc5c1464cf541e373a807a`.
**Historical — 139-default run (`71a681a`, `/tmp/int4_codecov/work/`):** `uncovered.txt`
sha256 `41c543c72852f8b65029de750cc810fc56d4cd6d8be57a5c8ba0ad60747252b8` (102 lines),
`uncovered_toggle.txt` sha256
`b3340fcabfad86d80e5488ee0ae727a094acb0e8afdc00ab0ea90028f448208e` (120 groups),
`logs/<test>.l2.log`, `cov/<test>.dat` (139 files). **Historical `171a073` 125-test run**
(`/tmp/int3_codecov/work/`): `logs/` + `cov/` (125 files), `uncovered.txt` 164 lines,
`uncovered_toggle.txt` 154 groups. **Historical fixed-RTL 118-test run**
(`/tmp/fixint_codecov/work/`, HEAD `f9eeb05`): `uncovered.txt` sha256 `abdb8455…`,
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

**Current — baseline `0b76537`, 139 default + 4 wait-state runs (83 BPU + 56 ISA + 4 wait),
Verilator 5.055 provisional:**

| Scope | Line | Branch | Expr | Toggle |
|---|---|---|---|---|
| All instrumented points (RTL+TB) | 70.56% (1426/2021) | 64.00% (1424/2225) | 71.86% (1956/2722) | 61.94% (23120/37326) |
| RTL only (`scr1/src/**`) | 69.51% (1190/1712) | 62.80% (1236/1968) | 71.31% (1822/2555) | 62.55% (21045/33646) |
| BPU predictor blocks (bpred+bht+btb+ibtb+ras) | 95.45% (42/44) | 95.24% (40/42) | 92.86% (52/56) | 85.54% (3709/4336) |
| IFU (`scr1_pipe_ifu.sv`) | 96.74% (89/92) | 97.24% (141/145) | 96.49% (330/342) | 80.91% (2081/2572) |
| EXU (`scr1_pipe_exu.sv`) | 98.90% (90/91) | 98.00% (98/100) | 91.23% (260/285) | 83.04% (2752/3314) |
| BPU+IFU+EXU (plan §5.3 predictor+integration scope) | 97.36% (221/227) | 97.21% (279/287) | 94.00% (642/683) | 83.56% (8542/10222) |

**Delta (COV2 143-run vs 139-default `71a681a`):** RTL **+0.35 / +0.30 / +0.27 / +0.02 pp**
(+6 line / +6 branch / +7 expr / +6 toggle); all-points **+0.50 / +0.45 / +0.29 / +0.11 pp**
(+10/+10/+8/+43); BPU **+0/+0/+0/+0** (unchanged 42/44, 40/42, 52/56, 3709/4336); IFU
**+1.09 / +0.69 / +2.05 / +0.16 pp** (+1 line / +1 branch / +7 expr / +4 toggle); EXU
**+0/+0/+0/+0** (unchanged 90/91, 98/100, 260/285, 2752/3314); scope **+0.44 / +0.35 /
+1.03 / +0.03 pp** (+1/+1/+7/+4). All line/branch/expr gains are the IFU discard closure
(line 450, branch 450 else, expr 393/450/656/657/748/769[0]/776 `stop&&!free`) and the 4 IFU
toggle points; the remaining RTL line/branch gains are wait-state side effects in IDU
(line 133→134, branch 134→135), `scr1_imem_ahb.sv` (+3 line, +3 branch, +1 toggle),
`scr1_imem_router.sv` (+1 line, +1 branch) and `scr1_top_ahb.sv` (+1 toggle). RTL itself
was unchanged (== `bpd@7781aa6`), TB/tests unchanged; only `run_codecov.sh` gained the 4
wait-state runs. No targets become met (see §4.3); 139-default numbers are historical below.

**Historical — baseline `71a681a`, 139 default tests (83 BPU + 56 ISA), Verilator 5.055 provisional (superseded by COV2):**

| Scope | Line | Branch | Expr | Toggle |
|---|---|---|---|---|
| All instrumented points (RTL+TB) | 70.06% (1416/2021) | 63.55% (1414/2225) | 71.57% (1948/2722) | 61.83% (23077/37326) |
| RTL only (`scr1/src/**`) | 69.16% (1184/1712) | 62.50% (1230/1968) | 71.04% (1815/2555) | 62.53% (21039/33646) |
| BPU predictor blocks (bpred+bht+btb+ibtb+ras) | 95.45% (42/44) | 95.24% (40/42) | 92.86% (52/56) | 85.54% (3709/4336) |
| IFU (`scr1_pipe_ifu.sv`) | 95.65% (88/92) | 96.55% (140/145) | 94.44% (323/342) | 80.75% (2077/2572) |
| EXU (`scr1_pipe_exu.sv`) | 98.90% (90/91) | 98.00% (98/100) | 91.23% (260/285) | 83.04% (2752/3314) |
| BPU+IFU+EXU (plan §5.3 predictor+integration scope) | 96.92% (220/227) | 96.86% (278/287) | 92.97% (635/683) | 83.53% (8538/10222) |

**Historical delta (139 default vs the 125-test `171a073`):** RTL **+3.51 / +3.46 / +2.90 /
+7.32 pp** (+60 line / +68 branch / +74 expr / +2464 toggle); all-points +3.09 / +3.20 /
+2.78 / +6.46 pp; BPU **+0/+0/+0/+33.56 pp** (+1455 toggle, 2254→3709); IFU
**+1.08/+2.76/+4.09/+5.79 pp** (+1 line / +4 branch / +14 expr / +149 toggle); EXU
**+7.69/+10.00/+9.12/+5.79 pp** (+7 line / +10 branch / +26 expr / +192 toggle); scope
**+3.53/+4.87/+5.85/+17.57 pp** (+8 line / +14 branch / +40 expr / +1796 toggle). RTL
line/branch/expr gains came from the COVLINE trap/TDU/CSR/error tests; toggle gains from
COVTOG (BTB/RAS/IBTB/bpred/PC/data) plus COVLINE (TDU/CSR/LSU/AHB/HDU); RTL itself was
unchanged (== `bpd@7781aa6`). No targets become met (see §4.3).

**Historical — baseline `171a073`, 125 tests (69 BPU + 56 ISA), Verilator 5.055 provisional:**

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

**Historical delta — 125-test `171a073` vs 118-test `f9eeb05` baseline:** RTL **+2.39 / +2.49 / +0.70 / +1.74 pp**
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

**Current — baseline `0b76537`, 139 default + 4 wait-state runs:**

| File | Line % (hit/total) | Branch % (hit/total) | Expr % (hit/total) | Toggle % (hit/total) |
|---|---|---|---|---|
| `scr1_pipe_bpred.sv` | 100.00% (6/6) | 100.00% (9/9) | 90.62% (29/32) | 93.54% (565/604) |
| `scr1_pipe_bht.sv` | 100.00% (11/11) | 100.00% (12/12) | 100.00% (6/6) | 98.75% (79/80) |
| `scr1_pipe_btb.sv` | 100.00% (8/8) | 100.00% (6/6) | 100.00% (8/8) | 94.69% (2337/2468) |
| `scr1_pipe_ibtb.sv` | 100.00% (7/7) | 100.00% (5/5) | 100.00% (5/5) | 62.60% (323/516) |
| `scr1_pipe_ras.sv` | 83.33% (10/12) | 80.00% (8/10) | 80.00% (4/5) | 60.63% (405/668) |
| `scr1_pipe_ifu.sv` | 96.74% (89/92) | 97.24% (141/145) | 96.49% (330/342) | 80.91% (2081/2572) |
| `scr1_pipe_exu.sv` | 98.90% (90/91) | 98.00% (98/100) | 91.23% (260/285) | 83.04% (2752/3314) |

**Delta vs 139-default (`71a681a`):** only `scr1_pipe_ifu.sv` changes — line 88→89, branch
140→141, expr 323→330 (+7), toggle 2077→2081 (+4); BPU files (bpred/bht/btb/ibtb/ras) and
EXU are unchanged (all 0). Non-scope wait-state side effects: `scr1_pipe_idu.sv` line
133→134, branch 134→135; `scr1_imem_ahb.sv` line 30→33, branch 36→39, toggle 328→329;
`scr1_imem_router.sv` line 24→25, branch 23→24; `scr1_top_ahb.sv` toggle 1358→1359;
TB: `sim/bpu_l2/tb_l2.sv` toggle +1; `tb/uvm/core/scr1_memory_tb_ahb.sv` +4 line / +4
branch / +1 expr / +36 toggle (see [`proposals/COV2.md`](proposals/COV2.md) §3.2).

**Historical — baseline `71a681a`, 139 default tests:**

| File | Line % (hit/total) | Branch % (hit/total) | Expr % (hit/total) | Toggle % (hit/total) |
|---|---|---|---|---|
| `scr1_pipe_bpred.sv` | 100.00% (6/6) | 100.00% (9/9) | 90.62% (29/32) | 93.54% (565/604) |
| `scr1_pipe_bht.sv` | 100.00% (11/11) | 100.00% (12/12) | 100.00% (6/6) | 98.75% (79/80) |
| `scr1_pipe_btb.sv` | 100.00% (8/8) | 100.00% (6/6) | 100.00% (8/8) | 94.69% (2337/2468) |
| `scr1_pipe_ibtb.sv` | 100.00% (7/7) | 100.00% (5/5) | 100.00% (5/5) | 62.60% (323/516) |
| `scr1_pipe_ras.sv` | 83.33% (10/12) | 80.00% (8/10) | 80.00% (4/5) | 60.63% (405/668) |
| `scr1_pipe_ifu.sv` | 95.65% (88/92) | 96.55% (140/145) | 94.44% (323/342) | 80.75% (2077/2572) |
| `scr1_pipe_exu.sv` | 98.90% (90/91) | 98.00% (98/100) | 91.23% (260/285) | 83.04% (2752/3314) |

**Historical — baseline `171a073`, 125 tests:**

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

**Current — baseline `0b76537`, 139 default + 4 wait-state runs:**

| Scope | Line | Branch | Expr | Toggle | FSM | Verdict |
|---|---|---|---|---|---|---|
| BPU predictor blocks | 95.45 → 100% after waiving 2 unreachable RAS lines | 95.24 → 100% after waiving 2 unreachable RAS branches | 92.86 → 100% after waiving 4 unreachable expr points | **85.54%** | n/a | line/branch/expr closable by unreachable waiver; **toggle not met** (627 bits structurally unreachable, COVTOG §5) |
| IFU | **96.74%** | **97.24%** | **96.49%** | **80.91%** | n/a | **not met** (3 line/4 branch/12 expr left: debug pbuf + structural `INSTR_NONE`/`q_wr_size`; structural `q_full`/`discard_cnt[1:2]`/1243/1301; reset-only 1053; debug/WFI-open 776 `stop&&!fetch`) |
| EXU | 98.90% | 98.00% | 91.23% | **83.04%** | n/a | **not met** (unchanged; 1 line/2 branch/25 expr: debug/HDU, WFI/TDU corners, §5) |
| BPU+IFU+EXU | **97.36%** | **97.21%** | **94.00%** | **83.56%** | n/a | **not met** |

**Upper bounds — §5.3 targets are unreachable in the current scope** (COV2 §4.5; debug = DM/JTAG/program-buffer
access, not available in M-mode; warm reset = mid-run reset, absent from the L2 TB):

| Metric | Fact (M-mode flow) | Target §5.3 | Reachable max (M-mode) | Abs. max (debug/DM + warm reset) | Conclusion |
|---|---:|---:|---:|---:|---|
| Line | 97.36% (221/227) | ≥99% | 97.36% (221/227) | 98.68% (224/227) | **unreachable**: 3 structural (IFU 471; RAS 54, 61) remain even with debug; 3 debug (IFU 913, 927; EXU 803) |
| Branch | 97.21% (279/287) | ≥98% | 97.21% (279/287) | 98.60% (283/287) | reachable **only** with debug (closes all 4 debug: IFU 913, 927; EXU 597, 803); 4 structural (IFU 471, 555; RAS 54, 61) remain |
| Expr | 94.00% (642/683) | ≥95% | 94.14% (643/683) | 97.07% (663/683) | **unreachable in M-mode**: 19 debug (EXU 18 + IFU 776 `stop&&!fetch`) + 20 structural (IFU 10: 732, 769[1], 769[2], 5 terms of 776 with `q_full`, 1243, 1301; BPU 4: bpred 76/81/83, RAS 54; EXU 6: 826×3, 842×3) + 1 reset-only (IFU 1053) + 1 reachable-open (EXU 683 first term) |
| Toggle | 83.56% (8542/10222) | ≥90% | 84.14% (8601/10222) | 85.63% (8753/10222) | **unreachable**: ~1469 structural (PC/address upper bits, tied `ras_flush_i`, `rst_n`, no IBTB invalidation, gshare off) + 152 debug + 59 open; even debug max <90% |
| FSM | not measured | 100% | — | — | no supporting tool (Verilator `--coverage-fsm` internal error, §3); **deferred, not waived**; MC/DC also unavailable |

**Classes behind the remaining points (COV2):** Line 6 = debug 3 + structural 3. Branch 8 =
debug 4 + structural 4. Expr 41 = debug 19 + structural 20 + reset-only 1 + WFI-open 1.
Toggle 1680 = structural ~1469 + debug 152 + open 59. `q_full` (`imem_pnd_txns_cnt==7`) and
`imem_resp_discard_cnt[1:2]` are structurally unreachable because the
`scr1_imem_router.sv` FSM serialises IFU requests: `imem_pnd_txns_cnt∈{0,1}` (router `sel_req_ack`
only in `ADDR`, or in `DATA` on the response cycle; a new handshake then replaces the
completed one, so `pnd_next = pnd + 1 − 1 = pnd`). Expr 1243 (`ibtb_rd_link` vs `rd≠1,5`) and
1301 (`ras_rd_link` vs `rvc_jr_link`, same predicate) are contradictions; expr 1053
(`btb_is_cond_fetch && !btb_bht_valid_fetch`) needs a warm reset with stale `is_cond_q` and
zeroed BHT valid, absent from the L2 TB; expr 776 `(stop_fetch && ifu_fsm_fetch==0)` is
WFI/debug `fetch_pbuf`-open. Expr 732 (`pnd==7`) and 769[1]/769[2] (`discard_cnt∈{0,1}`)
follow from the same router invariant; 5 terms of 776 contain `q_full`. **No target is met.**
§5.3 targets remain **not met**; reaching them would require out-of-scope work (debug/DM
driver, mid-run reset in the L2 TB, or scope revision/exclusions) — not a test-tuning gap.

**Historical — baseline `71a681a`, 139 default tests:**

| Scope | Line | Branch | Expr | Toggle | FSM | Verdict |
|---|---|---|---|---|---|---|
| BPU predictor blocks | 95.45 → 100% after waiving 2 unreachable RAS lines | 95.24 → 100% after waiving 2 unreachable RAS branches | 92.86 → 100% after waiving 4 unreachable expr points | **85.54%** | n/a | line/branch/expr closable by unreachable waiver; **toggle not met** (627 bits structurally unreachable, COVTOG §5) |
| IFU | 95.65% | 96.55% | 94.44% | **80.75%** | n/a | **not met** (debug pbuf, discard/q_full, BPU steer corners, §5) |
| EXU | 98.90% | 98.00% | 91.23% | **83.04%** | n/a | **not met** (debug/HDU, WFI/TDU corners, §5) |
| BPU+IFU+EXU | 96.92% | 96.86% | 92.97% | **83.53%** | n/a | **not met** |

**Historical — baseline `171a073`, 125 tests:**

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
`work/annotate/`. **Current COV2 lists** (`/tmp/cov2_codecov/work/`):
`uncovered.txt` sha256 `41e33a26ad918d456354c207d8cb7a5613419083a37135c9e69bab8612bc2314`
(93 lines, BPU/IFU/EXU only), `uncovered_toggle.txt` sha256
`19a06684b6450ccdbf09bf0588998f57cdefecaa60cc5c1464cf541e373a807a` (119 signal groups).
**COV2 closed (vs 139-default):** IFU line **450** (else `imem_resp_discard_req=1`), branch
**450 else**, **7 expr** (393, 450, 656, 657, 748, 769[0], 776 `stop_fetch && !q_has_free_slots`),
and 4 IFU toggle points (`imem_resp_discard_cnt[0]`, `imem_resp_discard_req`); non-scope
wait-state side effects in `scr1_pipe_idu.sv`, `scr1_imem_ahb.sv`, `scr1_imem_router.sv`,
`scr1_top_ahb.sv` and the TB (see §4.2, COV2 §3.2). **Remaining after COV2:** IFU
**3 line** (471 structural; 913, 927 debug), **4 branch** (471, 555 structural; 913, 927
debug), **12 expr** — 10 structural (732, 769[1], 769[2], 5 terms of 776 with `q_full`,
1243, 1301), 1 reset-only (1053), 1 debug/WFI-open (776 `stop&&!fetch`); EXU **1 line**
(803), **2 branch** (597, 803), **25 expr** (debug/HDU 18, structural 6: 826×3/842×3, open 1:
683 first term); BPU RAS 54/61 and bpred 76/81/83 (unchanged structural). Structural proofs
and upper bounds: §4.3 and [`proposals/COV2.md`](proposals/COV2.md) §2.4, §4–§5.
**Historical — 139-default lists** (`71a681a`, `/tmp/int4_codecov/work/`):
`uncovered.txt` sha256 `41c543c72852f8b65029de750cc810fc56d4cd6d8be57a5c8ba0ad60747252b8`
(102 lines), `uncovered_toggle.txt` sha256
`b3340fcabfad86d80e5488ee0ae727a094acb0e8afdc00ab0ea90028f448208e` (120 signal groups).
**Historical `171a073` 125-test lists** (`/tmp/int3_codecov/work/`): `uncovered.txt` sha256
`abdb8455…` (164 lines), `uncovered_toggle.txt` sha256 `d4588937…` (154 signal groups).
**Historical fixed-RTL 118-test lists** (`/tmp/fixint_codecov/work/`): same `uncovered.txt`
sha256 `abdb8455…`, `uncovered_toggle.txt` sha256 `7d5f6ef2…` (156 groups). **Historical
C31-baseline 114-test run:**
`uncovered.txt` sha256 `22d4aa32…` (vs `6e73a966…` at the 55-BPU baseline): the 3 C31 IRQ
tests closed **7 EXU expr points** (IRQ/trap-related expression outcomes) in
`scr1_pipe_exu.sv`, and added new line/branch/expr hits in `scr1_ipic.sv` and
`scr1_pipe_csr.sv`; IFU and BPU line/branch/expr points were unchanged;
`uncovered_toggle.txt` sha256 `bb082249…` (C31 adds BPU +2, EXU +8 toggle; IFU unchanged).
**Historical — what the 139-default set closed:** IFU line 477 + branches 477/630/760/908 +
14 expr outcomes; EXU lines 607/612/639/652/653/725/805 + branches
607(case)/612(case)/639(case)/640(cond_then+cond_else)/644(cond_else)/652(case)/653(case)/
725(if)/805(case) + 26 expr outcomes; TDU/LSU/CSR/IDU/top/AHB/RAS toggle. **Remaining in
the 139-default set (before COV2):** IFU line 450/471/913/927, branches 450/471/555/913/927,
19 expr; EXU line 803, branches 597/803, 25 expr; RAS 54/61 and bpred 76/81/83.
**The point-level line numbers in §5.1–§5.4** include pre-fix C31-baseline RTL line numbers
retained as historical analysis; current line numbers are given in the current paragraphs
below. After the fixed RTL (BTB flush on `fence.i`, D-01 early-steer change) line numbers
shifted and BPU BTB gained 1 line/1 branch/3 expr points; the historical classes of
uncovered points (before COVLINE/COV2) were BPU: RAS pop+push, bpred constant parameters;
IFU: discard/IMEM-error/WFI/debug-pbuf; EXU: TDU/debug/WFI/illegal-CSR/IMEM-error. After
COVLINE + COV2 the remaining classes are BPU: RAS 54/61, bpred 76/81/83; IFU: structural
`q_full`/`discard_cnt`/1243/1301, reset-only 1053, debug-pbuf, WFI-open 776; EXU:
debug/HDU, structural 826/842 terms, WFI 683, TDU. Uncovered mapping from historical
`uncovered.txt` (`f9eeb05`): IFU lines 450/471/477/555/630/760/908/913/927; EXU lines
597/607/612/639/640/644/652/653/725/803/805; RAS 54/61 and bpred expr 76/81/83 are unchanged.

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
* **Toggle (current COV2 143-run — unchanged from 139-default, BPU delta 0: BPU 85.54%,
  3709/4336; BTB 94.69%, 2337/2468; IBTB 62.60%, 323/516; RAS 60.63%, 405/668; bpred
  565/604; BHT 79/80):**
  COVTOG closed the wide storage/address toggle points: BTB arrays `safe_q[]`,
  `is_cond_q[]`, `rvclo_q[]`, `valid_q[]` are all 512/512 each; IBTB `valid_q` 64/128
  (no invalidation mechanism except reset), target/tag/pc at reachable maxima; RAS
  `stack_q/d[].ra[]` 152/256 each, `ras_data` 38/64, `ras_flush_i` 0/2 (tied `1'b0` in
  IFU); IFU/EXU PC/address/data buses at reachable maxima; `gshare_hash[]` 0/20 because
  gshare is compiled out (`SCR1_BP_GSHARE` commented, A-09); `rst_n` 1/2. **The remaining
  627 BPU toggle bits are structurally unreachable** (COVTOG §5: bpred 39, BHT 1, BTB 131,
  IBTB 193, RAS 263 — bit 0/upper address bits outside the 1 MiB address space,
  `ras_flush_i` tied 0, `rst_n`, no IBTB invalidation); toggle therefore cannot reach 90%
  in this configuration/TB and would need explicit exclusions with justification
  (plan §5.3 allows high-fanout config/ifdef nets and justified exclusions).
  **Historical baseline `171a073`, 125 tests:** BPU 51.98%, 2254/4336; BTB 43.31%,
  1069/2468; IBTB 55.62%, 287/516; RAS 38.92%, 260/668; bpred 559/604; BHT 79/80; all
  untoggled points were wide storage/data/address bits not exercised by the short tests.
  **Historical fixed-RTL 118-test run:** BPU 50.16% (2175/4336), BTB 40.52% (1000/2468),
  IBTB 55.43% (286/516), RAS 251/668; **historical C31-baseline 114-test run, BPU 49.70%, 2153/4332:** the 5 cycle-4/5
  tests added +14 BPU toggle points (BTB `rvclo_q[]` 65→67/512, `safe_q[]`
  191→198/512, `is_cond_q[]` 217→219/512, `valid_q[]` 229→230/512; IBTB 283→285:
  `ibtb_target_o[]` 26→28/64); the 2 cycle-6 tests added **+10** (BTB 967→977/2464);
  C31 adds **+2** (BTB 977→979/2464); IBTB/RAS/bpred unchanged.

### 5.2 IFU (`scr1_pipe_ifu.sv`) — current 3 line points, 4 branches, 12 expr points (historical 139-default 4/5/19; 125-test 5/9/33)

**Current (COV2, 139 default + 4 wait; `/tmp/cov2_codecov/work/`):** **3 line / 4 branch /
12 expr** IFU points remain uncovered. COV2 closed line **450** (else
`imem_resp_discard_req=1`), branch **450 else**, and **7 expr** (393, 450, 656, 657, 748,
769[0], 776 `stop_fetch && !q_has_free_slots`); 4 IFU toggle points
(`imem_resp_discard_cnt[0]` 0→1 and 1→0, `imem_resp_discard_req` 0→1 and 1→0). Remaining:
lines **471** (`SCR1_IFU_INSTR_NONE`), **913/927** (debug pbuf); branches **471 case, 555
default, 913 if, 927 if**; expr **732/769[1]/769[2]** + 5 terms of **776** with
`q_full` (10 structural), **1243/1301** (contradictions), **1053** (warm-reset-only), and
**776** `stop_fetch && ifu_fsm_fetch==0` (debug/WFI-open). `q_full`
(`imem_pnd_txns_cnt==7`) and `discard_cnt[1:2]` are structurally unreachable: the router
FSM keeps `imem_pnd_txns_cnt∈{0,1}` (COV2 §2.4); `imem_pnd_txns_cnt[]` toggles 2/6 (bit0
only), `q_full` 0/2. IFU toggle is **80.91%** (2081/2572; +4), remaining 491 bits: debug/HDU
pbuf, structural `q_full`/`discard_cnt[1:2]`, unattainable high PC/address bits, open
bits. `imem_resp_discard_cnt[]` toggled 0/6 → 2/6 (bit0 only), `imem_resp_discard_req` 0/2
→ 2/2. `hdu2ifu_pbuf_*` and `pipe2ifu_stop_fetch_i` stay untoggled.

**Historical — 139-default (`71a681a`):** before COV2, **4 line / 5 branch / 19 expr** IFU
points remained uncovered: lines **450** (else `discard_req=1`), **471**
(`SCR1_IFU_INSTR_NONE` case), **913/927** (debug pbuf); branches **450 else, 471 case, 555
default, 913 if, 927 if**; expr **393/450/656/657** (discard), **732/776** (`q_full`, 7
terms), **748** (`ok && discard`), **769 ×3** (`discard_cnt`), **1053/1243/1301** (BPU
steering corners). COVLINE closed line 477 (error branch), branches 477/630/760/908 and 14
expr outcomes (437/489/611/613/630/655/657/659/748/904/908/909). IFU toggle was **80.75%**
(2077/2572), up from 74.96% (1928/2572); remaining 495 bits were debug/HDU pbuf,
discard/`q_full` (needed IMEM wait states; the standard coverage run used
`IMEM_PATTERN=FFFFFFFF`), and unattainable high PC/address bits.

**Historical (`171a073`, 125 tests)** left **5 line / 9 branch / 33 expr** IFU points
uncovered (fixed-RTL line numbers 450/471/477/555/630/760/908/913/927); IFU toggle was
**74.96%** (1928/2572); historical: 74.73% (118-test), 74.51% (48-BPU set) → 74.67% at
53 BPU → 74.71% at 55 BPU (unchanged at 58 BPU; 1920/2570). `imem_resp_discard_cnt[]`
stays 0/6, `hdu2ifu_pbuf_*` and `pipe2ifu_stop_fetch_i` stay untoggled.

**Historical pre-fix point table** (C31-baseline line numbers and 125-test state; several
entries were later closed by COVLINE — error/TDU/CSR/WFI — and by COV2 — discard line/branch/
expr; current COV2 remaining points are listed in the paragraph above and in §4.3):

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

### 5.3 EXU (`scr1_pipe_exu.sv`) — current 1 line point, 2 branches, 25 expr points (unchanged by COV2; historical 8/12/51 for 125-test)

**Current (COV2, 139 default + 4 wait; unchanged vs 139-default, delta 0):** **1 line / 2
branch / 25 expr** EXU points remain uncovered: line **803** (`dbg_run_start_npbuf`);
branches **597** (`hdu2exu_dbg_halt2run_i`) and **803**; expr are 18 debug/HDU
(380×2, 391×2, 597, 683×3, 690, 770×3, 826 `dbg_run_start_npbuf`, 842 `dbg_run_start_npbuf`,
1099, 1199, 1250×2 — `hdu2exu_*`, `no_commit`, `pc_advmt_dsbl`, `irq_dsbl`, `dmode_sstep`,
`pbuf_fetch`), 6 structural (the long terms of 826×3 and 842×3 require
`csr2exu_mstatus_mie_up_i==1 && exu_queue_vd==0`, while `mstatus_mie_up = mstatus_upd |
mie_upd | e_mret` requires `exu_queue_vd==1` — contradiction), and 1 reachable-open (683
first term: pending IRQ cleared in the wake cycle, not reached and not proven structural).
COVLINE closed lines **607/612/639/652/653/725/805**, 9 branches
(607/612/639/640×2/644/652/653/725/805) and 26 expr outcomes (incl. `csr2exu_rw_exc_i`,
`exu2hdu_ibrkpt_hw_o`, `tdu2exu_ibrkpt_exc_req_i`, `instr_fault_rvi_hi`, WFI halt/run
paths). EXU toggle is **83.04%** (2752/3314; unchanged), remaining 562 bits: debug/HDU
(`hdu2exu_dbg_new_pc_i` 64 + 9 debug inputs ×2 = 82), TDU compare 22, `ialu_addr_op1` 14,
`exu_illegal_instr` 9, `exc_code` 6, etc. EXU was not touched by COV2 (the wait-state runs
close IFU points only).

**Historical (`171a073`, 125 tests)** left **8 line / 12 branch / 51 expr** EXU points
uncovered (fixed-RTL line numbers 597/607/612/639/640/644/652/653/725/803/805); EXU toggle
was **77.25%** (2560/3314), up +14 toggle points from the 118-test run (76.83%,
2546/3314). The 3 C31 IRQ tests had closed **7 EXU expr points** (IRQ entry /
`exu2csr_take_irq_o` / `csr2exu_ip_ie_i` / trap-vector expressions). The table below keeps
the pre-fix line numbers and describes the historical 125-test state (historical
analysis); COVLINE closed most TDU/CSR/error/WFI points listed there (see current
paragraph above). All remaining EXU misses are non-predictor features
that the BPU/ISA/IRQ set does not exercise; the predictor train/mispredict/redirect paths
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
fully toggled by the SMC tests. These reset/tied points are unchanged in the historical
114/118/125-test and 139-default runs, and in the current COV2 143-run (139 default + 4
wait; the 627 structurally unreachable BPU toggle bits include `ras_flush_i` 2 and `rst_n`
1 per block).

## 6. Conclusion for M6 and remaining work

1. **Coverage flow is reproducible** (`run_codecov.sh`), and the current **143-run set**
   (139 default = 83 BPU + 56 ISA, plus 4 wait-state runs) completed on the **`0b76537`**
   tree (COV2 integrated in `6e5aba7`; RTL unchanged == `bpd@7781aa6`; log
   `/tmp/cov2_codecov_final.log`, artifacts `/tmp/cov2_codecov/work/`): **143/143 L2 PASS**,
   exit 0, 143 per-test DBs merged, Verilator 5.055 line/branch/expr/toggle
   instrumentation, lcov/annotated sources and per-file/uncovered reports written. The
   committed wrapper was not modified (new `scr1_ahb_wrapper_cov.c` is used). RTL totals
   are 69.51%/62.80%/71.31%/62.55% (line/branch/expr/toggle); BPU+IFU+EXU scope
   97.36%/97.21%/94.00%/83.56%; BPU 95.45/95.24/92.86/85.54, IFU 96.74/97.24/96.49/80.91,
   EXU 98.90/98.00/91.23/83.04. Delta vs 139-default (`COV_WAIT=0`): RTL
   +0.35/+0.30/+0.27/+0.02 pp, IFU +1.09/+0.69/+2.05/+0.16 pp, scope
   +0.44/+0.35/+1.03/+0.03 pp, BPU/EXU 0; the 4 wait-state runs close IFU line 450, branch
   450 else, 7 expr and 4 toggle points. Historical runs: 139-default `71a681a` (139/139;
   RTL 69.16/62.50/71.04/62.53, scope 96.92/96.86/92.97/83.53; `/tmp/int4_logs/codecov.log`),
   125-test `171a073` (69 BPU + 56 ISA: RTL 65.65/59.04/68.14/55.21, scope toggle 65.96;
   `/tmp/int3_logs/codecov.log`), 118-test fixed-RTL (`f9eeb05`: RTL 63.26/56.55/67.44/53.47,
   scope toggle 64.99; `/tmp/fixint_logs/codecov.log`) and 114-test C31-baseline (58 BPU +
   56 ISA, `6382ef0` = `89154fe` + `c31.patch`) — all PASS; C31 added +23 line/+28 branch/
   +25 expr/+283 toggle in RTL, C31F/WTESTS added +41 line/+49 branch/+18 expr/+583 toggle,
   COVLINE+COVTOG added +60 line/+68 branch/+74 expr/+2464 toggle, COV2 added +6 line/+6
   branch/+7 expr/+6 toggle in RTL (+1/+1/+7/+4 in the §5.3 scope).
2. **§5.3 targets are not met and are unreachable in the current scope** (upper-bound table
   in §4.3; COV2 §4.5):
   * BPU predictor blocks: after unreachable waivers (RAS simultaneous pop+push 2 lines/2
     branches/1 expr; bpred constant-parameter expr 3), line/branch/expr are 100%; **toggle
     is 85.54%** (3709/4336). The remaining 627 bits are structurally unreachable in this
     configuration/TB (COVTOG §5: bpred 39, BHT 1, BTB 131, IBTB 193, RAS 263 — bit 0/upper
     address bits, tied `ras_flush_i`, `rst_n`, no IBTB invalidation, gshare out), so 90%
     is not reachable without justified exclusions.
   * IFU: 96.74% line / 97.24% branch / 96.49% expr / **80.91%** toggle. Remaining:
     3 line / 4 branch / 12 expr — debug pbuf (913/927), dead/unreachable
     (`SCR1_IFU_INSTR_NONE` 471, `q_wr_size` default 555), structural `q_full` /
     `discard_cnt[1:2]` (router keeps `imem_pnd_txns_cnt∈{0,1}`), contradictions 1243/1301,
     warm-reset-only 1053, debug/WFI-open 776 `stop&&!fetch`; 491 toggle bits (debug pbuf,
     structural/upper-address/open).
   * EXU: 98.90% line / 98.00% branch / **91.23%** expr / **83.04%** toggle — debug/HDU,
     structural contradiction terms (826×3, 842×3), one reachable-open WFI corner (683),
     and TDU/WFI toggle bits remain (COVLINE closed the main TDU/CSR/error/WFI paths; COV2
     does not change EXU).
   * Reachable maxima: line 97.36% (M-mode) / 98.68% (with debug) — target ≥99% unreachable
     even with debug (3 structural remain); branch 97.21% / 98.60% — target ≥98% only with
     all 4 debug points (4 structural remain); expr 94.14% / 97.07% — target ≥95% needs
     debug; toggle 84.14% / 85.63% — target ≥90% unreachable (1469 structural bits). See
     §4.3.
   * **FSM coverage not measured** (`--coverage-fsm` internal error; see §3) and
     **MC/DC not available** in Verilator 5.055. Per owner decision these are
     **deferred until a tool supporting FSM and MC/DC arrives — not waived**.
   * Verilator coverage is not a 100% equivalent of xsim `-cc` coverage. Toggle/expr
     points include TB and whole-SoC signals; FSM/cover integration with functional
     coverage (CG) is separate.
   * **The current numbers are provisional Verilator 5.055 measurements**; the agreed
     interim tool is **xsim 2023.2** (`xelab --cc_type sbct` + `xcrg`, statement/
     branch/condition/toggle only); **xsim flow implemented and run 2026-12-25** on baseline
     `71a681a` (**101/101**, 890 s; SCOPE 96.87/96.90/96.00/32.16%; FSM/MC-DC not measured;
     historical 87/87, 701 s, SCOPE 94.36/91.86/94.67/6.99%, and 77/77, `-a` 78/78, SCOPE
     94.36/91.86/93.33/6.35%). **xsim was not re-run after COV2**; COV_WAIT wait-state runs
     exist only in the Verilator `run_codecov.sh`; COV2 numbers are Verilator-only (see
     [`proposals/XSIM_COV.md`](proposals/XSIM_COV.md)).
3. **To close M6 code coverage** (recommended, in order):
   * interim **xsim 2023.2** code-coverage flow (`xelab --cc_type sbct` + `xcrg`) is
     implemented and was run 2026-12-25 on the 83-test/101-run core suite (default
     **101/101**, 890 s; SCOPE 96.87/96.90/96.00/32.16%; `proposals/XSIM_COV.md`); it has
     **not** been re-run after COV2; if wait-state coverage is wanted in the interim-tool
     direction, add wait-state xsim runs (same `IMEM_PATTERN` / `bpu_wfi_halt`,
     `bpu_imem_err` idea) and re-run — not done here; keep FSM/MC-DC explicitly deferred
     until a supporting tool is available (not a waiver);
   * wait-state Verilator coverage is **done** (COV2, `COV_WAIT=1` default: 139+4 runs = 143;
     IFU discard closure; `COV_WAIT=0` disables); it closed line 450, branch 450 else, 7
     expr, 4 toggle; `q_full`/`discard_cnt[1:2]` remain structurally unreachable and 1053
     needs a warm reset in the L2 TB (not present);
   * the TDU trigger / illegal CSR / WFI halt / IMEM-DMEM error injection tests are
     integrated (`bpu_tdu_trigger`, `bpu_tdu_dtrigger`, `bpu_illegal_csr`, `bpu_wfi_halt`,
     `bpu_imem_err`, `bpu_dmem_err`; error injection default off, auto-enabled in
     `run_l2.sh` for the two error tests); debug program-buffer fetch and debug-mode/icount
     entries remain out of reach from M-mode without a DM/JTAG driver;
   * prepare a **separate, revised and minimized waiver/exclusion list** with justification
     for unreachable points (RAS pop+push in IFU, `SCR1_IFU_INSTR_NONE`/`q_wr_size` default,
     constant-parameter bpred expr, `q_full`/`discard_cnt`, 1243/1301, 1053 warm-reset,
     EXU 826/842 contradiction terms) and toggle exclusions for storage arrays/tied/config
     nets (incl. the 627 structurally unreachable BPU toggle bits and the 1469 structural
     scope toggle bits), per plan §5.3/§5.5; the **136 proposed / 117 remaining waivers
     are not approved** and must be reviewed/reduced by the owner (W-35/W-37 covered and
     removed from proposed; N-3 candidate 137/116/85.94% optional, not approved; T-2
     config-scoped plan; W-33 keep corrected). **BINS2** additionally recommends
     reclassifying N-1 (`CG-04 rvc×p1×rviun_straddle`) and N-2 (`CG-06
     steer_misfetch×halfword`) remaining→waiver: both structurally unreachable in-contract
     (SMC requires `fence.i`; outside-contract SMC-without-`fence.i` diagnostics give
     hit=2 and hit=1), conditional N-1+N-2 → 138/115/86.04%, +N-3 → 139/114/86.15% —
     **not approved**; baseline stays 136/117/85.84;
   * for FSM and as a cross-check, run xsim code coverage (`xelab --cc_type sbct` +
     xcrg) on the core UVM suite; do not treat Verilator `--coverage-fsm` (broken
     `scr1_memory_tb_ahb.sv:55` 4-state `1'bx` internal error) as closure.
