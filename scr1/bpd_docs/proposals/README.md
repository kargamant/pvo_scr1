# Proposal artifacts: D-01/OI-11 and D-02/OI-13 fixes

> **2026-12-22:** RTL-правки двух дефектов закоммичены в ветку `bpd` коммитами `1 defect early`
> (`7c15546`) и `2 flush table` (`7781aa6`); `origin/bpd` обновлён. Ветка верификации пока не
> переносила тесты/модель/документы пакета (baseline 58/72). Временные validation/review
> worktree удалены; durable-отчёты и патчи собраны в этой папке (включая `C31INT_REPORT.md`,
> `c31int.patch`, `INTEGRATED_REPORT.md`, `RECOVERY_REPORT.md`, `C31_REPORT.md`,
> `b10int.patch`, `mut.patch`). Исторические пути `/home/toast/pvo_*` в отчётах относятся к
> удалённым временным worktree.


Это **durable-копии проверенных proposal-артефактов** для design owner. RTL `scr1/src/**` в
main не изменён (`git diff 8b25359 -- scr1/src` пуст). **Статус на 2026-12-20:** C31/OI-03
(ISS IRQ model + 3 теста) **интегрирован в baseline** в data commit `6382ef0` (доки — `8dd7e73`)
и перепроверен на **58 тестах / 72 прогонах** → **707/962 = 73.49%**, Score 85.8847, **138
proposed waivers / 117 remaining**, reachable 824, adjusted 85.80% (без изменений). Текущий
main baseline — **C31-integrated 58/72**; 55/69 — pre-C31 historical. D-01 и D-02 proposals
по-прежнему **НЕ применены**. `c31int.patch` — worktree snapshot (код = `6382ef0`; доки
superseded `8dd7e73`, в main не входит).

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
| `integrated_c31.patch` | **АКТУАЛЬНЫЙ полный owner-пакет для C31-baseline**: 23 файла (combined RTL/formal/model + 3 SMC + recovery + special/scripts; `run_x4.sh` счётчики 69-run); `git apply --check` OK на `0e5f86b`; sha256 `1e4b808a…`; optional `-a`: 78/78 → 710/962/86.0599/CG-10 44/136/114 remaining/86.17% |
| `INTEGRATED_C31.md` | **end-to-end валидация полного пакета на C31-baseline (`0e5f86b`): 62 теста / 77 прогонов / 67 уникальных hex / 707/962 / 85.8847 / 138/117 / 85.80%**, L2 **62/62**, imem **372/372**, dmem **372/372**, ISA 56/56, core **77/77**, X **69/69** (+L1 130/0), matrix **52/52** (CFG-01/02/09/12 **62/62**, CFG-13 **30/30**, CFG-15 37×6/6), CG-09 **13/13 → 31/34**, codecov **118/118** (fixed-RTL+C31 totals: BPU 95.45/95.24/92.86/50.16, IFU 94.57/93.79/90.35/74.73, EXU 91.21/88.00/82.11/76.83, scope 93.39/91.99/87.12/64.99), formal leaf/EXU/IFU PASSED, M5 fixed-RTL без изменений; optional `-a` **78/78 → 710/962 = 73.80%, Score 86.0599, CG-10 44/136, remaining 114, adjusted 86.17%** (68 hex) |
| `C31.md`, `c31.patch` | **P2 C31/OI-03 interrupts — Integrated in baseline (data commit `6382ef0`; docs `8dd7e73`):** ISS IRQ model + 3 теста `bpu_irq_soft/ext/timer` (RVI, direct `mtvec`, IPIC line0 для ext); `c31.patch` 7 файлов (sha256 `3117082f…`); применён к `89154fe`; full re-baseline 58 тестов/72 прогона: L2 58/58, ISA 56/56, imem 345/348, dmem 348/348, X 64/64, CFG 52/52 (CFG-13 28/28), CG-09 31/34, codecov 114/114, core 72/72 → 707/962/85.8847 (+0 бинов); combined fixed RTL L2 3/3 PASS (ранее); IPIC/timing caveat — см. `C31.md`/`C31INT_REPORT.md` |
| `B10.md`, `b10.patch` | **P2 B10/TP-063/F-026 trace capture + L1 replay — Integrated in baseline / Verified (baseline commit `8544964`; validation worktree `/home/toast/pvo_b10int` at `53720a1` historical):** `b10.patch` применён (5 файлов, +968/−1, sha256 `77c06363…`); интеграционная валидация: L1 9/9, capture/replay 3/3 (трассы побитно идентичны B10), negative controls FAIL rc=1; core 72/72 → 707/962, 85.8847, 138/117, +0 бинов; X-sweep 64/64; `integrated_c31.patch` apply-check OK; full package 62/77 PASS (L2 62/62, core 77/77 → 707/962, 85.8847, 138/117, +0 бинов, X 69/69, replay 5/5 на combined RTL) — см. `proposals/B10INT.md`; RTL не изменён; **TP-064 implemented/verified (RM-01 mutation controls; `+BP_MODEL_MUTATE`, `proposals/MUT.md`); RM-02 offline (`bpsim`) dropped by user — scope note, cross-model not claimed**; TP-071 (profile counters) остаются open |
| `proposals/MUT.md` (durable; validation patch `/home/toast/pvo_mut/mut.patch` historical) | **P1 TP-064 / BPU-RISK-01 — Implemented/Verified (RM-01 mutation controls):** `+BP_MODEL_MUTATE=<kind>` (negative-control only, default off) in `bp_ref_pkg.sv`/`bp_pkg.sv`; 5 per-block kinds (`bht`/`btb`/`ibtb`/`ras`/`btfn`) + 4 table-compare kinds (`table_bht`/`table_btb`/`table_ibtb`/`table_ras`) caught by L1 scoreboard/table compare (rc=1, mismatches>0, `model_fault_hits>0`); independence controls PASS on unexercised blocks; L1 9/9 baseline PASS, core representative 3/3 PASS (same cycles/checks/bins), +0 bins, RTL unchanged; **RM-02 offline (`bpsim`) dropped by user — out of scope; RM-01↔RM-02 cross-model not claimed**; worktree baseline commit `e330793`; validation worktree `/home/toast/pvo_mut` at `d23671e` historical |
| `D01_FIX.md`, `D02_FIX.md`, `SMC_FINDINGS.md`, `COMBINED.md`, `RECOVERY.md` | отчёты с результатами, ограничениями и решениями owner |

## Как применить (для owner, НЕ в main baseline автоматически)

```bash
# на чистом 3872bad (RTL baseline 8b25359; git apply --check проверен для d01fix/d02fix/combined/rec_special)
git apply scr1/bpd_docs/proposals/combined.patch          # RTL + formal/model + SMC-тесты
git apply scr1/bpd_docs/proposals/combined_rtl_only.patch # только RTL
# P2 C31/OI-03 interrupts (ISS IRQ + 3 теста) — УЖЕ в baseline (data commit `6382ef0`, main 58/72);
# c31.patch/c31int.patch — historical snapshot; полный owner-пакет на текущем C31-baseline:
git apply scr1/bpd_docs/proposals/integrated_c31.patch   # 62 теста / 77 прогонов (0e5f86b)
```

Порядок применения/валидации, ожидаемые числа и открытые решения — в `COMBINED.md`,
`RECOVERY.md`, `INTEGRATED.md`, `INTEGRATED_C31.md`, `B10.md`, `proposals/B10INT.md`. **B10 trace replay:**
**Integrated in baseline / Verified** в baseline commit `8544964` (`b10.patch` применён;
validation worktree `/home/toast/pvo_b10int` at `53720a1` historical; TB/tests only; full all-on; +0 bins; L1 9/9, core
72/72, X 64/64; TP-064 implemented/verified (RM-01 mutation controls); RM-02 offline (`bpsim`) dropped by user — scope note; TP-071 profile counters остаются open). **Рекомендованный полный пакет для текущего
C31-baseline — `integrated_c31.patch`: 62 теста / 77 прогонов, 707/962, 85.8847, 138/117,
85.80%** (L2 62/62, imem 372/372, dmem 372/372, X 69/69, matrix 52/52/CFG-13 30/30, CG-09
31/34, codecov 118/118; проверен end-to-end, `INTEGRATED_C31.md`; M5 fixed-RTL PASS: `lfsr`
51598, `mix` 26049, `stress` 352611; `performance.md` §4a). `integrated_full.patch`/`INTEGRATED.md`
(59/74) — pre-C31 historical. Полный sign-off re-run остаётся обязательным после принятия
любого фикса; при принятии D-01 заменить baseline-таблицы §4/claims в `performance.md` на
fixed-RTL числа (§4a).
