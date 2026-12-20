# Combined D-01 + D-02 fix A — проверенный пакет для owner

> **Note (2026-12-20):** numbers in this document (55-set / 58-set (+3 SMC) / recovery
> 56/71 / full 59/74) are **historical relative to the pre-C31 55-test baseline** and are
> kept unchanged. The C31-integrated baseline is now 58 tests / 72 runs (55 + 3 IRQ);
> applying the combined/recovery/full packages on top of it gives 58+4=62 tests etc.
> **Full package on C31-baseline re-validated (62 tests / 77 runs, `integrated_c31.patch`,
> `INTEGRATED_C31.md`); 59/74 — historical pre-C31.** See `C31INT_REPORT.md` and `INTEGRATED_C31.md`.


**Статус:** оба proposal-фикса объединены и проверены в изолированном worktree
`/home/toast/pvo_combined` (HEAD `4002a83`, detached); **не применены** к baseline; RTL main не
изменён. Патчи: `combined.patch` (RTL + verification/formal/model + 3 SMC-теста) и
`combined_rtl_only.patch`; отдельные фиксы — `D01_FIX.md`, `D02_FIX.md`.

## Объединение

D-01: `entered_high_ff` под `SCR1_BP_BTB`, redirect `pc_new_i2[1] & ~imem_handshake_done`,
`(safe|rvclo)&~entered_high` (без RVCLO `safe&~entered_high`), contract RM-01/A-012/A-037/
FV-007/FV-014. D-02 A: `btb_flush_i` (`valid_q<='0` приоритетно, запись подавлена),
`exu2ifu_fencei_o = exu_queue_vd & exu_queue.fencei_req`, IFU/top провод; UVM-модель `btb_flush`;
`exu_fencei` assert. `bp_mispredict`/EXU-сравнение не тронуты; всё под `SCR1_BP_BTB`.
Пересечения `scr1_pipe_ifu.sv`, `fv_ifu.sv`, `bp_pred_pkg.sv` объединены с сохранением обоих
изменений; `d01fix` + `d02fix` последовательно применяются и воспроизводят 13 tracked-файлов combined; 6 SMC-тестов входят только в `combined.patch`.

## Результаты 55-набора (без SMC-регрессий)

L2 **55/55**; **imem 6×55 = 330/330** (D-01 fix устраняет `bpu_overlap_rvi` 3/6); dmem 330/330;
ISA 56/56; core UVM **69/69** (0 mismatches/SVA0; A-037 1453 suppressed в 11 прогонах / 30003
steer в 38 прогонах, 0 fails); X-sweep **61/61**; SMC diagnostics **3/3 PASS** на
CFG-01/02/06/15-21/15-22 (15/15); CFG smoke 5 конфигов PASS (cycles 696/1093/894/697/697).
Coverage: **704/962 = 73.18%**, Score **85.7401**; **138 waivers (без изменений), remaining
120, reachable 824, adjusted 704/824 = 85.44%**; per-CG: CG-02 **76/92**, CG-06 **95/122**
(score 88.75), CG-08 **35/39** (score 93.17), CG-04 66/74, остальные без изменений.

### Потерянные 3 бина (D-01 contract fix)

1. CG-02 `x_head_class_action: cond_rvc|steer_misfetch` (1→0; baseline hit только `bpu_misfetch`);
2. CG-06 `x_reason_pcoff: steer_misfetch×p2` (то же событие, `head_pc=0x2002`; `cp_reason
   steer_misfetch` 26→25);
3. CG-08 `x_occ_high: q0|h1` (17259→0; исправленная redirect-ветка).

**Восстановление (подтверждено, `RECOVERY.md`):** `q0|h1` — special-прогон `bpu_overlap_rvi
IMEM_STALL=00000000` (hit=5), `rec_special.patch`; два contract-бина — легальный directed-тест
`rec_new/bpu_steer_rvc_misfetch.S/.ld` (PASS на baseline и combined; hit=1 для
`cond_rvc|steer_misfetch` и `steer_misfetch×p2`). С ним и special: **56 тестов / 71 прогон /
707/962 / 85.8847 / 138 waivers / 117 remaining / 85.80%** — без новых waivers; 2 waivers
(140/118, adjusted 85.64%) больше не нужны. Полная валидация — `RECOVERY.md`.

## Результаты 58-набора (+3 SMC-регрессии `bpu_smc_btb*`)

L2 **58/58**; imem **348/348**; dmem **348/348**; ISA 56/56; core **72/72** (0 ошибок/SVA/
mismatch; SMC PASS); coverage **704/962** (per-CG идентично 69-прогону, SMC +0 бинов, score
85.7401); X-sweep **64/64**.

## Formal combined

leaf PASSED (59 covers, 4/4 mut); EXU D4/D5 PASSED (BMC d4/5, covers 32/32, 7/7 mut, assert
`exu_fencei`); IFU PASSED (BMC d8, covers **17/17** depth10, mut 2/2; обновлённые D-01
FV-007/014 + D-02 `exu2ifu_fencei_i(1'b0)`). FV-016 corrupt/non-SMC limitation остаётся
(вариант B/EXU target compare не реализован).

## Влияние на M5

D-01 fix меняет циклы RVC-heavy workload (fixed-RTL `run_perf.sh` PASS): `lfsr` 52091→**51598**
(−0.946%, IPC 0.823→0.831), `mix` 26560→**26049** (−1.924%, IPC 0.736→0.750), **`stress`
356361→352611** (−1.052%, IPC 0.849→0.858); `loops`/`pattern`/`callret`/`sort` без изменений;
P01–P05 agg 228984→**227980** (−20.32→**−20.67%**, IPC 0.771→0.775), +stress 585345→**580591**
(−23.98→**−24.60%**, IPC 0.819→0.825); MPKI 61.8/61.9 и dir accuracy 77.3%/77.7% неизменны;
регрессий >+0.5% нет. `performance.md` §4a добавлен; при принятии D-01 заменить §4
baseline-таблицы/claims fixed-RTL числами.

## Прочее

`bpu_smc_rvc_p1` L2/core PASS, но stale-BTB путь исчез (`cjr×taken` hit=0, `x_rvc_p1_class`
5/16) → не интегрировать. Не проверено: синтез/area/timing; формальная динамика flush-пути
(tied 0); FV-016 corrupt/non-SMC; полная CFG-15/09..12/RAS8/Q2OFF; D-01 `SCR1_NEW_PC_REG` caveat;
I-BTB/RAS не сбрасываются; SMC без `fence.i` вне контракта.

## Полный интегрированный пакет на C31-baseline (end-to-end, `INTEGRATED_C31.md`)

`integrated_c31.patch` (23 файла; sha256 `1e4b808a…`; apply-check `0e5f86b`) = combined RTL/formal/model + 3 SMC-регрессии + `bpu_steer_rvc_misfetch` + special/scripts; проверен на C31-baseline (`0e5f86b`): **62 теста / 77 прогонов / 67 уникальных hex**, 77/77 PASS, **707/962, 85.8847, 138/117, 85.80%**, L2 **62/62**, imem **372/372**, dmem **372/372**, ISA 56/56, X **69/69** (+L1 130/0), matrix **52/52** (CFG-01/02/09/12 62/62, **CFG-13 30/30**), CG-09 13/13 (31/34), codecov **118/118** (fixed-RTL+C31 totals: BPU 95.45/95.24/92.86/50.16, IFU 94.57/93.79/90.35/74.73, EXU 91.21/88.00/82.11/76.83, scope 93.39/91.99/87.12/64.99), formal PASSED, optional `-a` **78/78 → 710/962/86.0599/CG-10 44/136/114 remaining/86.17%**, M5 fixed-RTL PASS. Минимальный 56/71 и pre-C31 full 59/74 (`integrated_full.patch`/`INTEGRATED.md`) — historical.

**Pre-C31 historical (`INTEGRATED.md`):** `integrated_full.patch` 59/74, L2 59/59, imem 354/354, X 66/66, CFG-13 27/27, codecov 115/115. M5: `lfsr` 52091→51598, `mix` 26560→26049, **`stress` 356361→352611**, P01–P05 agg −20.32→−20.67%, +stress −23.98→−24.60%, IPC 0.775/0.825, MPKI/accuracy неизменны. Минимальный вариант 56/71 (без SMC-регрессий) даёт то же покрытие, но оставляет D-02 fix A без default SMC-регрессии; рекомендуется full 59-test пакет.

## Рекомендация owner

Принимать **full integrated package на C31-baseline** (`integrated_c31.patch`): **62 теста / 77 прогонов /
707/962 / 85.8847 / 138/117 / 85.80%**, без новых waivers; M5 fixed-RTL PASS (`lfsr` 51598,
`mix` 26049, `stress` 352611; P01–P05 −20.67%, +stress −24.60%); `performance.md` §4a
добавлен, при принятии заменить §4/claims; полный sign-off re-run (L2/imem/dmem/ISA/core/X/
formal/codecov/config/coverage) обязателен. Минимальный 56/71 (без SMC-регрессий) — то же
покрытие; full 62 (C31-baseline) предпочтителен (default SMC-регрессия для D-02 fix A). Альтернативы: D-02 B
(EXU target compare, закрывает и FV-016), D-01/D-02 waiver/scope decision.
