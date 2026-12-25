# Proposal artifacts: D-01/OI-11 and D-02/OI-13 fixes (and integration/formal records)

> **2026-12-25 — CURRENT BASELINE `171a073` (branch `verif_bpd`):** RTL `scr1/src/**` unchanged
> (`== bpd@7781aa6`; fixes `7c15546` `1 defect early` / `7781aa6` `2 flush table`, merged into the
> verification branch by `b91cee9`, collateral `f9eeb05`). **C31F + WTESTS are now INTEGRATED in
> `171a073`**; their proposal artifacts (`C31F.md`, `c31f.patch`, `WTESTS.md`, `wtests.patch`) are
> **historical proposal records** (content integrated). **FORMAL4** evidence added
> (`FORMAL4.md`, `formal4.patch`, `scr1/bpd_docs/formal/formal4/`). Clean regression 2026-12-25 on
> **69 BPU tests / 87 core runs (62 plain + 25 special; 74 unique hex) / 56 ISA** — see
> [`INT3.md`](INT3.md): L1 9/9, L2 **69/69**, ISA **56/56**, dmem/imem **414/414** (6×69), X L1
> **130/0** + core **76/76**, CFG **52/52** (CFG-01/02/09/12 69/69, CFG-13 37/37, 290 s), CG-09
> **13/13 → 31/34**, codecov Verilator **125/125** (provisional), core **87/87 → 709/962 = 73.70%**,
> Score **86.1011**, **136 proposed / 117 remaining**, adjusted **85.84%**; `-a`-equivalent
> **712/962 = 74.01%**, Score **86.2763**, CG-10 44/136, 114 remaining, 86.20%; xsim **87/87**
> (701 s; SCOPE 94.36/91.86/94.67/6.99%); codecov RTL 65.65/59.04/68.14/55.21, scope
> 93.39/91.99/87.12/65.96; formal bounded PASSED + **FORMAL4** (default-size bounded; fix A
> formally proven; variant B proposal BMC 38/38; 4-state tool blocker).
> **D-01/OI-11 and D-02/OI-13 — Fixed/Closed (verified)** (contracts approved 2026-12-22).
> **C31/OI-03** integrated/closed P2; **follow-up Integrated/Verified with documented
> limitations** (NMI absent — non-feature; debug entry/exit with pending IRQ unreachable in TB;
> `MIE=1` store→IRQ timing-dependent; tests use `MIE=0`→`csrsi`). **T-1/T-3 integrated**; T-1
> `bpu_smc_ibtb_other` closes CG-13 `other×hit`/`hit×btb_wins` (**W-35/W-37 covered and
> removed**; 138→**136 proposed**); **W-33 keep** corrected rationale (`early×trained`
> unreachable); **N-3** candidate (T-4 structurally unreachable); **T-2** config-scoped plan;
> **waivers (136/117) and CG-09 3 structural cross not approved**; waiver review 118 keep / 11
> reclassify / 9 drop→test prepared (recount for T-1; not approved). **RAS check** done 2026-12-25
> (no architectural error; RTL unchanged; test proposal); interim xsim coverage flow done
> (87/87). **Backend:** unchanged (RTL identical); FPGA core-cluster measured 2026-12-25
> (fixed vs pre-fix; raw utilization/power reports not preserved — regenerate ~20 min); **ASIC
> sign-off open** (no PDK/OpenSTA/SAIF). **Still open:** M2 (waiver approval/minimized list),
> M3 (owner acceptance of C31 limitations), **M4 OPEN** (owner does not accept bounded/
> small-config as-is: default-size unbounded, FV-016 limitation, 4-state), M6 (targets §5.3,
> coverage-closing tests, FSM/MC-DC deferred), **M7 NOT READY** (ASIC backend sign-off, final
> clean-tree regression/review/sign-off). **Not final sign-off.** Owner 2026-12-21: `bpsim` not
> needed (final), TP-071/P06/P07/P09 out of scope.

> **2026-12-24 (historical):** `integrated_c31.patch` is applied and integrated; fixes are in
> branch `bpd` (`7c15546`, `7781aa6`), merged by `b91cee9`, collateral `f9eeb05`; clean
> regression on `f9eeb05` was **62 tests / 77 core runs** (707/962 = 73.49%, 85.8847,
> 138/117, 85.80%; `-a` 710/962 = 73.80%, 86.0599; see [`FIXINT.md`](FIXINT.md)). That snapshot
> is superseded by `171a073` (above); round-25 proposals `C31F.md`/`WTESTS.md` are now integrated.

> **2026-12-22 (historical):** RTL fixes of both defects were committed to `bpd`:
> `7c15546` **`1 defect early`** and `7781aa6` **`2 flush table`**; `origin/bpd` updated;
> verification branch merge `b91cee9` + collateral `f9eeb05`. Historical validation worktrees
> removed; durable reports/patches in this folder (`C31INT_REPORT.md`, `c31int.patch`,
> `INTEGRATED_REPORT.md`, `RECOVERY_REPORT.md`, `C31_REPORT.md`, `b10int.patch`, `mut.patch`).

This folder holds **durable copies of validated proposal artifacts, integration records and
formal evidence**. Historical paths `/home/toast/pvo_*` in reports refer to removed temporary
worktrees.

## Файлы

| Файл | Что это |
|---|---|
| `INT3.md` | **CURRENT — integration + clean-regression report on baseline `171a073`** (2026-12-25): C31F + WTESTS integrated; 69 BPU tests / 87 core runs (62 plain + 25 special; 74 hex); L2 69/69, imem/dmem 414/414 (6×69; clean imem rerun), ISA 56/56, core 87/87 → **709/962 = 73.70%, 86.1011, 136/117, 85.84%**; `-a`-equivalent 712/962 = 74.01%, 86.2763, CG-10 44/136, 114 remaining, 86.20%; CG-13 37/38; X 130/0 + 76/76; CFG 52/52 (69/69; CFG-13 37/37; 290 s); CG-09 13/13 → 31/34; Verilator codecov 125/125; xsim 87/87 (701 s); formal bounded + FORMAL4; RTL unchanged; waivers 136/117; T-1/T-3 integrated; W-35/W-37 covered; W-33 keep; N-3 candidate; T-4 structurally unreachable; T-2 plan; logs `/tmp/int3_logs/*`; **not sign-off** |
| `FORMAL4.md`, `formal4.patch`, `scr1/bpd_docs/formal/formal4/` | **FORMAL4 (2026-12-25, M4 progress; RTL unchanged):** default-size bounded PASS (BHT1024/BTB256/IBTB64 d3; EXU d4; IFU d1–d6; RAS4 unbounded; default-unbounded NOT proven except RAS4); **fix A formally proven** (leaf `fv_btb_flush.sv` unbounded P_SIZE=8, covers 15/15, 2/2 mut; EXU `btb_flush_i=exu_fencei` BMC d4/d5/d6 PASS, covers 35/35 d5, neg-control CAUGHT d6; IFU flush wiring d6 PASS + neg-control CAUGHT); **variant B** shadow-monitor BMC d4/d5 PASS, covers 38/38 — proposal only; **corrupt/non-SMC FV-016 limitation remains**; **4-state formal tool blocker** (only 2-state Yosys 0.71+z3 5.4.1; no sby/4-state formal); logs `/tmp/formal4_*` |
| `d01fix.patch` | D-01/OI-11 proposal (historical): RTL (`scr1_pipe_ifu.sv`) + optional verification/formal contract block (RM-01/A-012/A-037/FV-007/FV-014/tb_top); now applied as `7c15546` |
| `d01fix_rtl_only.patch`, `d01fix_optional.patch` | same parts separately (historical) |
| `d02fix.patch` | D-02/OI-13 fix A proposal (historical): RTL (BTB `btb_flush_i`, EXU `exu2ifu_fencei_o`, IFU/top) + formal harness + BP tie-offs + UVM model `btb_flush`; now applied as `7781aa6` |
| `d02fix_rtl_only.patch`, `d02fix_optional.patch` | same parts separately (historical) |
| `combined.patch` | combined D-01 + D-02 fix A (historical): RTL + verification/formal/model + 3 optional SMC tests `bpu_smc_btb*`; in `d02fix.patch` tests are not included (separate `smc_diag/`) |
| `combined_rtl_only.patch`, `combined_optional.patch` | same parts separately (historical) |
| `smc_diag/bpu_smc_btb*.S/.ld` | D-02 diagnostic tests (direct JAL / cond branch / RVC-low `c.j`): FAIL on pre-fix baseline (L2), PASS on fix A; regressions integrated (`bpu_smc_btb*` in 69-test set) |
| `smc_diag/bpu_smc_rvc_p1.S/.ld` | SMC coverage prototype (do not integrate: depends on stale BTB; on baseline hit=2, on fix A hit=0/+0) |
| `rec_special.patch` | recommended special run `bpu_overlap_rvi IMEM_STALL=00000000` + `run_x4.sh` counters for combined fix (`RECOVERY.md`) |
| `rec_new/bpu_steer_rvc_misfetch.S/.ld` | legal D-01-compliant directed test restoring 2 contract bins (`cond_rvc|steer_misfetch`, `steer_misfetch×p2`); integrated (`bpu_steer_rvc_misfetch` in 69-test set) |
| `integrated_full.patch` | **pre-C31 historical** full package (23 files); `git apply --check` OK on `c715c9a`/`3872bad`; sha256 `3b385e24…` |
| `INTEGRATED.md` | **pre-C31 historical** validation (55 baseline): 59 tests/74 runs, 707/962/85.8847/138/117/85.80%, L2 59/59, imem/dmem 354/354, ISA 56/56, core 74/74, X 66/66 (+L1 130/0), matrix 52/52 (CFG-13 27/27), CG-09 31/34, codecov 115/115, formal PASSED, M5 fixed-RTL PASS |
| `integrated_c31.patch` | **Historical validation artifact — APPLIED/INTEGRATED** (RTL `bpd` `7c15546`/`7781aa6`, merge `b91cee9`, collateral `f9eeb05`; 23 files; `run_x4.sh` counters 69-run); sha256 `1e4b808a…`; see [`FIXINT.md`](FIXINT.md); superseded by `171a073` |
| `INTEGRATED_C31.md` | **Historical validation record** (C31-baseline `0e5f86b`; applied/integrated; 62 tests / 77 runs / 67 hex / **707/962 / 85.8847 / 138/117 / 85.80%**, L2 62/62, imem/dmem 372/372, ISA 56/56, core 77/77, X 69/69, matrix 52/52 (CFG-13 30/30), CG-09 31/34, codecov 118/118, formal PASSED, M5 fixed-RTL) |
| `FIXINT.md` | **Historical clean-regression report at fixed-RTL `f9eeb05`** (62 BPU + 56 ISA): 62 tests / 77 runs (67 hex), **707/962 / 85.8847 / 138/117 / 85.80%**, `-a` 78/78 → 710/962/86.0599/CG-10 44/136/114/86.17%; L2 62/62, imem/dmem 372/372, X 69/69; formal PASSED. **SNAPSHOT NOTE added 2026-12-25** — actual baseline is `171a073` (69/87, 709/962/86.1011/136/117/85.84%; see `INT3.md`) |
| `C31.md`, `c31.patch` | **C31/OI-03 interrupts — Integrated in baseline (data commit `6382ef0`); follow-up integrated/verified in `171a073` (C31F):** ISS IRQ model + 3 tests `bpu_irq_soft/ext/timer`; NMI/debug/WFI/vectored `mtvec` etc. documented in C31F; historical 58/72 re-baseline: 707/962/85.8847/138/117/85.80%, imem 345/348 (D-01 open then), L2 58/58, CFG 52/52 (CFG-13 28/28), codecov 114/114 |
| `C31F.md`, `c31f.patch` | **C31/OI-03 follow-up — INTEGRATED in `171a073`** (proposal artifact now historical): 5 tests + ISS/TB model (vectored `mtvec`, `mtime/mtimecmp`, IPIC16, WFI, reset-pending); NMI absent (non-feature); debug entry/exit unreachable in TB (no JTAG/DM, tck=0); store→IRQ at MIE=1 timing-dependent (tests use MIE=0→csrsi); validated in isolation (L2 67/67, ISA 56/56, core 17/17) and in full 69/87 baseline (`INT3.md`) |
| `WTESTS.md`, `wtests.patch` | **Waiver-closure tests — INTEGRATED in `171a073`** (proposal artifact now historical): T-1 `bpu_smc_ibtb_other` closes CG-13 `other×hit`/`hit×btb_wins` (hit=1; W-35/W-37 covered/removed; 709/962, Score 86.1011; 138→136 proposed); T-3 `bpu_ras_early_trained` integrated + special `_mid`, target `early×trained` unreachable (model edge timing; W-33 keep corrected rationale); T-4 `imem×yes` structurally unreachable (N-3 candidate, not approved); T-2 CG-07 BHT16/BTB256 config-scoped plan (not implemented) |
| `B10.md`, `b10.patch` | **B10/TP-063/F-026 trace capture + L1 replay — Integrated/Verified:** L1 9/9, replay 622 cycles (outputs 5927/0, scoreboard 8068/0, tables 1348/2604+2604/0), negative controls FAIL rc=1; baseline `8544964`; full package 62/77; RTL unchanged; **TP-064 implemented/verified (RM-01 mutation controls; RM-02 dropped; TP-071 out of scope)** |
| `MUT.md` | **TP-064 / BPU-RISK-01 — Implemented/Verified (RM-01 mutation controls):** 9/9 kinds caught; independence controls PASS; default off; +0 bins; **RM-02 offline (`bpsim`) dropped — out of scope; RM-01↔RM-02 cross-model not claimed** |
| `XSIM_COV.md`, `xsimcov.patch` | **Interim xsim 2023.2 code-coverage flow (`--cc_type sbct`):** implemented/run 2026-12-25; **baseline `171a073`: 87/87 PASS, rc=0, 701 s; SCOPE 94.36/91.86/94.67/6.99%** (301/319, 237/258, 71/75, 3741/53488; BPU 92.86/94.74/100/3.31; IFU 95.80/93.44/97.96/47.44; EXU 93.33/88.78/78.57/55.26; RTL 68.77/58.99/46.62/15.39); FSM/MC-DC not measured (deferred); targets §5.3 not met; tests-to-close pending; earlier 77/77 SCOPE 94.36/91.86/93.33/6.35%; Verilator 125/125 separate provisional |
| `RAS_CHECK.md`, `ras_fencei_test.patch` | **RAS flush on `fence.i` check (owner Q6, 2026-12-25):** no architectural error; stale RAS prediction corrected by EXU (`ras_hit`, `ras_miss=2`); no RTL fix required; `ras_flush=0` A-05/OI-09 preserved; directed test `bpu_ras_fencei` proposal (L2 63/63 incl new); optional blanket flush tested, not adopted |
| `WAIVERS_REVIEW.md`, `WAIVERS_LIST.md`, `REMAINING_117.md`, `waivers.patch` | **Waiver/exclusion review (owner Q9, 2026-12-25):** separate list of 138 bins (37 groups) at review time; 0 stale; 118 keep / 11 reclassify / 9 drop→test; recommended minimized 129 (−9) or 131; findings IBTB-not-flushed CG-13 2 bins, CG-07 config-scoped, CG-11 rationale; **not approved**; after T-1 integration: **136 proposed / 117 remaining** (W-35/W-37 covered/removed; recount of 9 drop→test needed); T-1/T-3 integrated, T-4 structurally unreachable (N-3 candidate), T-2 plan |
| `BACKEND.md`, `backend.patch`, `scr1/bpd_docs/backend/` | **Backend FPGA measurements (2026-12-25; owner Q14):** Vivado 2023.2 post-route `scr1_top_axi` (Nexys4DDR xc7a100tcsg324-1, 30 MHz; core-cluster-only, no board MIG/DDR), **unchanged in `171a073`**; fixed vs pre-fix: LUT 13824 vs 14060, FF 7738 vs 7756, BRAM 16, DSP 4, WNS +2.578 vs +1.664 ns, WHS +0.054 vs +0.074 ns, Fmax ≈32.5 vs 31.6 MHz, power 0.126 vs 0.128 W (vectorless, Medium); Yosys cross-check fixed −28 LUT; raw utilization/power reports not preserved (regenerate ~20 min); **ASIC PDK/OpenSTA/SAIF absent → FPGA evidence only, ASIC sign-off open, not ASIC sign-off** |
| `D01_FIX.md`, `D02_FIX.md`, `SMC_FINDINGS.md`, `COMBINED.md`, `RECOVERY.md` | reports with results, limitations and owner decisions; **`D01_FIX.md`/`D02_FIX.md` — Fixed/Closed (verified)**, RTL `7c15546`/`7781aa6`, merge `b91cee9`, collateral `f9eeb05`; historical proposal evidence kept |

## Исторические инструкции по применению

> **Не применять повторно.** `integrated_c31.patch`, `c31f.patch`, `wtests.patch` already
> applied/integrated (RTL in `bpd` `7c15546`/`7781aa6`, merge `b91cee9`, collateral `f9eeb05`,
> C31F/WTESTS in `171a073`); `combined.patch`, `d01fix.patch`, `d02fix.patch`,
> `integrated_full.patch` are **historical** proposal patches (applied on pre-fix baseline).
> FORMAL4 harnesses are evidence only (no RTL change).

**Текущий статус (baseline `171a073`, 2026-12-25):** clean regression PASS — 69 tests / 87 runs
(62 plain + 25 special; 74 unique hex), 709/962/86.1011/136/117/85.84% (`-a`-equivalent 712/962,
86.2763, CG-10 44/136, 114 remaining, 86.20%); L2 69/69, imem/dmem 414/414, ISA 56/56, core 87/87,
X 130/0 + 76/76, matrix 52/52 (CFG-13 37/37; 290 s), CG-09 31/34, Verilator codecov 125/125
(provisional), xsim 87/87 (701 s), formal bounded PASSED + FORMAL4, M5 fixed-RTL unchanged; see
[`INT3.md`](INT3.md), [`FORMAL4.md`](FORMAL4.md). **Not final sign-off:** M2 OPEN (136/117
waivers not approved), M3 PARTIAL (owner acceptance of C31 limitations), M4 OPEN (default-size
unbounded, FV-016 limitation, 4-state), M6 PARTIAL (targets/tests/FSM-MC-DC), M7 NOT READY
(ASIC backend sign-off, final clean-tree regression/sign-off).
