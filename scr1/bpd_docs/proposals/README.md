# Proposal artifacts: D-01/OI-11 and D-02/OI-13 fixes

> **2026-12-24 — APPLIED/INTEGRATED (current):** `integrated_c31.patch` is **applied and
> integrated**. RTL fixes are in branch `bpd`: `7c15546` **`1 defect early`** (D-01/OI-11) and
> `7781aa6` **`2 flush table`** (D-02/OI-13), `origin/bpd` updated; merged into the
> verification baseline by `b91cee9`; verification collateral (reference model, assertions,
> formal, scripts, 4 new tests `bpu_smc_btb`, `bpu_smc_btb_cond`, `bpu_smc_btb_rvclo`,
> `bpu_steer_rvc_misfetch` + special `bpu_overlap_rvi_imemwait0`) is in `f9eeb05`. Clean
> regression on `f9eeb05` **PASS** — see [`FIXINT.md`](FIXINT.md): 62 tests / 77 core runs. Round-25 proposals (not yet in baseline): [`C31F.md`](C31F.md), [`WTESTS.md`](WTESTS.md), [`BACKEND.md`](BACKEND.md) (see rows below).
> (67 unique hex), 707/962 = 73.49%, score 85.8847, 138 proposed / 117 remaining, adjusted
> 85.80%; L2 62/62, imem 372/372, dmem 372/372, ISA 56/56, core 77/77, X 69/69 (+L1 130/0),
> matrix 52/52, CG-09 13/13 → 31/34, codecov 118/118 (Verilator provisional), formal
> PASSED; optional `-a` 78/78 → 710/962 = 73.80%, 86.0599, CG-10 44/136, 114 remaining,
> 86.17%. `integrated_c31.patch` and `INTEGRATED_C31.md` are now a **historical validation
> artifact** (validated on the C31-baseline, revalidated clean on `f9eeb05`);
> `d01fix`/`d02fix`/`combined`/`recovery` are historical proposals. **D-01/OI-11 and
> D-02/OI-13 are Fixed/Closed (verified)** (contracts approved by owner 2026-12-22).
> `B10.md`/`B10INT.md` and `MUT.md` are integrated/closed; `C31` is integrated with
> owner-required follow-up (vectored `mtvec`, `mtime`, IPIC extra inputs, NMI/debug/WFI/
> late-reset, deterministic timing). RAS check on `fence.i` done 2026-12-25 (no architectural
> error; stale RAS mispredict corrected by EXU; RTL unchanged; test proposal); interim xsim
> coverage flow done 2026-12-25 (77/77, `-a` 78/78); waiver review prepared (118 keep / 11
> reclassify / 9 drop→test; recommended 129/131; not approved). Still open: stronger formal
> (M4 OPEN; owner does not accept bounded/small-config as-is), coverage-closing tests and
> waiver approval (138/117 not approved), C31 follow-up, backend ASIC sign-off (M7 NOT READY; FPGA core-cluster measured 2026-12-25). Owner 2026-12-21: `bpsim` not needed (final), TP-071/P06/P07/P09 out of scope.

> **2026-12-22 (historical):** RTL-правки двух дефектов закоммичены в ветку `bpd` коммитами `1 defect early`
> (`7c15546`) и `2 flush table` (`7781aa6`); `origin/bpd` обновлён. На тот момент ветка верификации
> ещё не переносила тесты/модель/документы пакета (baseline 58/72); перенос выполнен merge
> `b91cee9` и collateral `f9eeb05`. Временные validation/review worktree удалены; durable-отчёты
> и патчи собраны в этой папке (включая `C31INT_REPORT.md`, `c31int.patch`,
> `INTEGRATED_REPORT.md`, `RECOVERY_REPORT.md`, `C31_REPORT.md`, `b10int.patch`, `mut.patch`).
> Исторические пути `/home/toast/pvo_*` в отчётах относятся к удалённым временным worktree.

Это **durable-копии проверенных proposal-артефактов** для design owner. **Статус на
2026-12-20 (historical):** C31/OI-03 (ISS IRQ model + 3 теста) интегрирован в baseline в data
commit `6382ef0` (доки — `8dd7e73`) и перепроверен на 58 тестах / 72 прогонах → 707/962 =
73.49%, Score 85.8847, 138 proposed waivers / 117 remaining, reachable 824, adjusted 85.80%.
Текущий baseline того времени — C31-integrated 58/72; 55/69 — pre-C31 historical. На тот
момент D-01/D-02 proposals ещё не были применены; **сейчас они Fixed/Closed и интегрированы**
(см. верхний блок). `c31int.patch` — worktree snapshot (код = `6382ef0`; доки superseded
`8dd7e73`, в main не входит).

Временные `/tmp`-копии патчей/логов и рабочие worktree-каталоги могут очищаться/не переживать
перезапуски; файлы в этом каталоге — отслеживаемая (tracked) версия proposal-патчей, отчётов и
диагностических тестов.

## Файлы

| Файл | Что это |
|---|---|
| `d01fix.patch` | D-01/OI-11 proposal: RTL (`scr1_pipe_ifu.sv`) + опциональный verification/formal contract block (RM-01/A-012/A-037/FV-007/FV-014/tb_top) |
| `d01fix_rtl_only.patch`, `d01fix_optional.patch` | те же части по отдельности |
| `d02fix.patch` | D-02/OI-13 fix A proposal: RTL (BTB `btb_flush_i`, EXU `exu2ifu_fencei_o`, IFU/top) + formal harness + BP tie-offs + UVM-модель `btb_flush` |
| `d02fix_rtl_only.patch`, `d02fix_optional.patch` | те же части по отдельности |
| `combined.patch` | combined D-01 + D-02 fix A: RTL + verification/formal/model + 3 опциональных SMC-теста `bpu_smc_btb*` (6 файлов); в `d02fix.patch` тесты не входят (отдельно `smc_diag/`) |
| `combined_rtl_only.patch`, `combined_optional.patch` | те же части по отдельности |
| `smc_diag/bpu_smc_btb*.S/.ld` | диагностические тесты D-02 (direct JAL / cond branch / RVC-low `c.j`): на baseline **FAIL** by design (L2), на fix A **PASS**; регрессия после фикса |
| `smc_diag/bpu_smc_rvc_p1.S/.ld` | SMC-прототип покрытия (не интегрировать: на baseline даёт hit=2/709/962/137/116, но зависит от stale BTB; на fix A hit=0/+0) |
| `rec_special.patch` | recommended special run `bpu_overlap_rvi IMEM_STALL=00000000` + `run_x4.sh` counters для combined fix (см. `RECOVERY.md`) |
| `rec_new/bpu_steer_rvc_misfetch.S/.ld` | легальный D-01-compliant directed-тест, восстанавливающий 2 contract-бина (`cond_rvc|steer_misfetch`, `steer_misfetch×p2`); PASS на baseline и combined (см. `RECOVERY.md`) |
| `integrated_full.patch` | **pre-C31 historical** полный пакет (23 файла: combined RTL/formal/model + 3 SMC-регрессии + `bpu_steer_rvc_misfetch` + special/scripts); `git apply --check` OK на `c715c9a`/`3872bad`; sha256 `3b385e24…` |
| `INTEGRATED.md` | **pre-C31 historical** валидация полного пакета (55 baseline): 59 тестов/74 прогона, 707/962/85.8847/138/117/85.80%, L2 59/59, imem 354/354, dmem 354/354, ISA 56/56, core 74/74, X 66/66 (+L1 130/0), matrix 52/52 (CFG-13 27/27), CG-09 13/13 (31/34), codecov 115/115, formal PASSED, M5 fixed-RTL PASS |
| `integrated_c31.patch` | **Historical validation artifact — APPLIED/INTEGRATED** (RTL `bpd` `7c15546`/`7781aa6`, merge `b91cee9`, collateral `f9eeb05`; package was the full owner package for the C31-baseline): 23 files (combined RTL/formal/model + 3 SMC + recovery + special/scripts; `run_x4.sh` counters 69-run); `git apply --check` was OK on `0e5f86b`; sha256 `1e4b808a…`; optional `-a` 78/78 → 710/962/86.0599/CG-10 44/136/114 remaining/86.17%. Revalidated clean on `f9eeb05` — see [`FIXINT.md`](FIXINT.md) |
| `INTEGRATED_C31.md` | **Historical validation record (validated on the C31-baseline `0e5f86b`; now applied/integrated and revalidated clean on `f9eeb05` — `FIXINT.md`):** 62 tests / 77 runs / 67 unique hex / **707/962 / 85.8847 / 138/117 / 85.80%**, L2 **62/62**, imem **372/372**, dmem **372/372**, ISA 56/56, core **77/77**, X **69/69** (+L1 130/0), matrix **52/52** (CFG-01/02/09/12 **62/62**, CFG-13 **30/30**, CFG-15 37×6/6), CG-09 **13/13 → 31/34**, codecov **118/118** (fixed-RTL+C31 totals: BPU 95.45/95.24/92.86/50.16, IFU 94.57/93.79/90.35/74.73, EXU 91.21/88.00/82.11/76.83, scope 93.39/91.99/87.12/64.99), formal leaf/EXU/IFU PASSED, M5 fixed-RTL без изменений; optional `-a` **78/78 → 710/962 = 73.80%, Score 86.0599, CG-10 44/136, remaining 114, adjusted 86.17%** (68 hex) |
| `FIXINT.md` | **Current integration + clean-regression report on fixed-RTL `f9eeb05`** (62 BPU + 56 ISA): RTL `bpd` `7c15546`/`7781aa6` merged `b91cee9`, collateral `f9eeb05`; clean regression PASS — 62 tests / 77 runs (67 unique hex), **707/962 = 73.49%, 85.8847, 138/117, 85.80%**; L2 62/62, imem 372/372, dmem 372/372, ISA 56/56, core 77/77, X 69/69 (+L1 130/0), matrix 52/52 (CFG-13 30/30), CG-09 13/13 → 31/34, codecov 118/118 (Verilator provisional), formal PASSED; optional `-a` 78/78 → 710/962, 86.0599, CG-10 44/136, 114 remaining, 86.17%; open items at regression time (snapshot): M4 OPEN, M7 NOT READY, C31 follow-up; later 2026-12-25: RAS check done (no architectural error), interim xsim flow done (77/77, `-a` 78/78), waiver review prepared (118/11/9; not approved); still open: C31 follow-up, stronger formal, backend ASIC sign-off (FPGA measured 2026-12-25), coverage-closing tests, waiver approval, final sign-off |
| `C31.md`, `c31.patch` | **P2 C31/OI-03 interrupts — Integrated in baseline (data commit `6382ef0`; docs `8dd7e73`); owner requires follow-up (2026-12-21):** vectored `mtvec`, `mtime` model, other IPIC inputs, NMI/debug/WFI/late-reset with pending IRQ, deterministic timing. ISS IRQ model + 3 теста `bpu_irq_soft/ext/timer` (RVI, direct `mtvec`, IPIC line0 для ext); `c31.patch` 7 файлов (sha256 `3117082f…`); применён к `89154fe`; full re-baseline 58 тестов/72 прогона: L2 58/58, ISA 56/56, imem 345/348, dmem 348/348, X 64/64, CFG 52/52 (CFG-13 28/28), CG-09 31/34, codecov 114/114, core 72/72 → 707/962/85.8847 (+0 бинов); combined fixed RTL L2 3/3 PASS (ранее); IPIC/timing caveat — см. `C31.md`/`C31INT_REPORT.md` |
| `B10.md`, `b10.patch` | **P2 B10/TP-063/F-026 trace capture + L1 replay — Integrated in baseline / Verified (baseline commit `8544964`; validation worktree `/home/toast/pvo_b10int` at `53720a1` historical):** `b10.patch` применён (5 файлов, +968/−1, sha256 `77c06363…`); интеграционная валидация: L1 9/9, capture/replay 3/3 (трассы побитно идентичны B10), negative controls FAIL rc=1; core 72/72 → 707/962, 85.8847, 138/117, +0 бинов; X-sweep 64/64; `integrated_c31.patch` apply-check OK; full package 62/77 PASS (L2 62/62, core 77/77 → 707/962, 85.8847, 138/117, +0 бинов, X 69/69, replay 5/5 на combined RTL) — см. `proposals/B10INT.md`; RTL не изменён; **TP-064 implemented/verified (RM-01 mutation controls; `+BP_MODEL_MUTATE`, `proposals/MUT.md`); RM-02 offline (`bpsim`) dropped by user — scope note, cross-model not claimed**; TP-071 profile counters — **out of scope (owner 2026-12-21)** |
| `proposals/MUT.md` (durable; validation patch `/home/toast/pvo_mut/mut.patch` historical) | **P1 TP-064 / BPU-RISK-01 — Implemented/Verified (RM-01 mutation controls):** `+BP_MODEL_MUTATE=<kind>` (negative-control only, default off) in `bp_ref_pkg.sv`/`bp_pkg.sv`; 5 per-block kinds (`bht`/`btb`/`ibtb`/`ras`/`btfn`) + 4 table-compare kinds (`table_bht`/`table_btb`/`table_ibtb`/`table_ras`) caught by L1 scoreboard/table compare (rc=1, mismatches>0, `model_fault_hits>0`); independence controls PASS on unexercised blocks; L1 9/9 baseline PASS, core representative 3/3 PASS (same cycles/checks/bins), +0 bins, RTL unchanged; **RM-02 offline (`bpsim`) dropped by user — out of scope; RM-01↔RM-02 cross-model not claimed**; worktree baseline commit `e330793`; validation worktree `/home/toast/pvo_mut` at `d23671e` historical |

| `XSIM_COV.md`, `xsimcov.patch` | **Interim xsim 2023.2 code coverage flow (owner 2026-12-21/22; implemented 2026-12-25):** `scr1/sim/run_xsim_codecov.sh` + `xsim_codecov_report.py`; default 77/77, `-a` 78/78; SCOPE 94.36/91.86/93.33/6.35% (statement/branch/condition/toggle bits); FSM/MC-DC not measured (tool later, deferred); tests-to-close pending; Verilator 118/118 remains separate provisional |
| `RAS_CHECK.md`, `ras_fencei_test.patch` | **RAS flush on `fence.i` check (owner Q6, 2026-12-25):** architectural correctness verified; stale RAS prediction corrected by EXU (`ras_hit`, `ras_miss=2`); no RTL fix required; `ras_flush=0` A-05/OI-09 preserved; directed test `bpu_ras_fencei` proposal (L2 63/63 incl new; core PASS); optional blanket flush tested, not adopted |
| `WAIVERS_REVIEW.md`, `WAIVERS_LIST.md`, `REMAINING_117.md`, `waivers.patch` | **Waiver/exclusion review (owner Q9, 2026-12-25):** separate list of 138 bins (37 groups); 0 stale; 118 keep / 11 reclassify / 9 drop→test; recommended minimized 129 (−9) or 131; 117 remaining breakdown (23 closable: 19 CG-09 + 3 CG-10 -a + 1 CG-08; 94 other); findings IBTB-not-flushed CG-13 2 bins, CG-07 config-scoped, CG-11 rationale; **not approved**, current 138/117 unchanged; T-1/T-3/T-4 implemented/validated in isolation (`WTESTS.md`; T-1 closes 2 bins 709/962, +2; T-3/T-4 non-reachable), T-2 plan; not integrated |

| `C31F.md`, `c31f.patch` | **C31/OI-03 follow-up proposal (2026-12-25; owner Q7):** 5 tests + ISS/TB model extensions — vectored `mtvec` (`bpu_irq_vectored`), `mtime/mtimecmp/time` model + `bpu_irq_timer_mtime`, IPIC 16-line model + `bpu_irq_ipic`, `bpu_irq_wfi`, `bpu_irq_reset_pending`; NMI absent (non-feature); debug entry/exit unavailable in TB (no JTAG/DM driver); store→IRQ at MIE=1 limitation; validated in isolation: L2 67/67, ISA 56/56, core 17/17, X4 new 5/5, sweeps 180/180; **not in baseline** |
| `WTESTS.md`, `wtests.patch` | **Waiver-closure tests proposal (2026-12-25; owner Q9/Q10):** T-1 `bpu_smc_ibtb_other` closes CG-13 `other×hit`/`hit×btb_wins` (64-test run 709/962=73.70%, Score 86.1011; L2 64/64, core 80/80; if T-1 integrated proposed waivers 138→136, +N-3 →137; T-3 kept/removed → 64/80 or 63/78); T-3 `bpu_ras_early_trained` implemented but `early×trained` unreachable (model edge timing; W-33 corrected rationale); T-4 `imem×yes` structurally unreachable (N-3 waiver rationale with RTL reasoning); T-2 CG-07 config-scoped plan; **not in baseline** (stays 62/77, 707/962, 138/117) |
| `BACKEND.md`, `backend.patch`, `scr1/bpd_docs/backend/` | **Backend FPGA measurements (2026-12-25; owner Q14):** Vivado 2023.2 post-route `scr1_top_axi` (Nexys4DDR xc7a100tcsg324-1, 30 MHz; core-cluster-only, no board MIG/DDR); fixed vs pre-fix: LUT 13824 vs 14060, FF 7738 vs 7756, BRAM 16, DSP 4, WNS +2.578 vs +1.664 ns, WHS +0.054 vs +0.074 ns, Fmax ≈32.5 vs 31.6 MHz, power 0.126 vs 0.128 W (vectorless, Medium); Yosys cross-check fixed −28 LUT; ASIC PDK/OpenSTA/SAIF absent → FPGA evidence only, not ASIC sign-off |
| `D01_FIX.md`, `D02_FIX.md`, `SMC_FINDINGS.md`, `COMBINED.md`, `RECOVERY.md` | отчёты с результатами, ограничениями и решениями owner; **`D01_FIX.md`/`D02_FIX.md` — статус Fixed/Closed (verified)**, RTL `7c15546`/`7781aa6`, merge `b91cee9`, collateral `f9eeb05`, clean regression `FIXINT.md`; исторические proposal-evidence сохранены |

## Исторические инструкции по применению (пакет уже применён/интегрирован)

> **Не применять повторно.** `integrated_c31.patch` уже применён/интегрирован (RTL в
> `bpd` `7c15546`/`7781aa6`, merge `b91cee9`, collateral `f9eeb05`); `combined.patch`,
> `d01fix.patch`, `d02fix.patch`, `integrated_full.patch` — **historical** proposal-патчи
> (применялись на pre-fix baseline, теперь их содержимое входит в `f9eeb05`).

```bash
# Historical application commands (do NOT re-apply on current baseline):
# on pre-fix 3872bad (RTL baseline 8b25359):
git apply scr1/bpd_docs/proposals/combined.patch          # RTL + formal/model + SMC-тесты (historical)
git apply scr1/bpd_docs/proposals/combined_rtl_only.patch # только RTL (historical)
# historical full owner package on C31-baseline (already applied/integrated):
git apply scr1/bpd_docs/proposals/integrated_c31.patch   # 62 теста / 77 прогонов (0e5f86b) — historical
```

Порядок применения/валидации, ожидаемые числа и открытые решения — в `COMBINED.md`,
`RECOVERY.md`, `INTEGRATED.md`, `INTEGRATED_C31.md`, `FIXINT.md`, `B10.md`,
`proposals/B10INT.md`. **Текущий статус (fixed RTL `f9eeb05`):** clean regression PASS —
62 теста / 77 прогонов, 707/962, 85.8847, 138/117, 85.80% (L2 62/62, imem 372/372,
dmem 372/372, ISA 56/56, core 77/77, X 69/69 + L1 130/0, matrix 52/52/CFG-13 30/30,
CG-09 31/34, codecov 118/118 provisional, formal PASSED; M5 fixed-RTL PASS: `lfsr` 51598,
`mix` 26049, `stress` 352611; `performance.md` §4a; см. `FIXINT.md`). **B10 trace replay:**
**Integrated in baseline / Verified** (baseline commit `8544964`; `b10.patch` применён;
validation worktree `/home/toast/pvo_b10int` at `53720a1` historical; TB/tests only; full
all-on; +0 bins; L1 9/9, core 72/72, X 64/64; TP-064 implemented/verified (RM-01 mutation
controls); RM-02 offline (`bpsim`) dropped by user — scope note; TP-071 profile counters
out of scope). `integrated_full.patch`/`INTEGRATED.md` (59/74) — pre-C31 historical.
`integrated_c31.patch`/`INTEGRATED_C31.md` — historical validation artifact; clean
revalidation on `f9eeb05` is in `FIXINT.md`. **Not final sign-off:** M4 OPEN (stronger
formal required), M7 NOT READY (FPGA backend measured 2026-12-25; ASIC sign-off open; xsim
flow done; coverage closure + minimized waiver list; C31 follow-up proposals not integrated;
final clean-tree regression/sign-off).
