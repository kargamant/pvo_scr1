# Remaining 117 bins — классификация, реалистичность закрытия, тесты

> **Актуальный статус — BINS2 (`0b76537`, 2026-12-25; COV2 `6e5aba7`):** functional
> coverage и **117 remaining без изменений**: **709/962 = 73.70%**, Score **86.1011**;
> **136 proposed / 117 remaining**; adjusted **709/826 = 85.84%** (83 BPU / 101 runs;
> RTL unchanged). **BINS2** ([`BINS2.md`](BINS2.md)): **N-1** (`CG-04
> rvc×p1×rviun_straddle`) и **N-2** (`CG-06 steer_misfetch×halfword`) **структурно
> недостижимы при действующем контракте** (SMC обязан сопровождаться `fence.i`; D-02
> fix A сбрасывает BTB на `fence.i`); вне-контрактные SMC-**без**-`fence.i` диагностики (только
> `proposals/bins2_diag/`, не baseline): N-1 **hit=2**, N-2 **hit=1**; с `fence.i` —
> hit=0. **Rationale N-2 исправлен:** «SMC не снимает BHT-барьер» верно только
> in-contract; без `fence.i` stale BTB-запись `is_cond=0` снимает барьер. **Рекомендация:
> reclassify N-1/N-2 remaining→waiver** (не утверждено). Условные counts при approval:
> **N-1+N-2 → 138 proposed / 115 remaining / adjusted 86.04%**; **+N-3 →
> 139/114/86.15%**; N-3 alone → 137/116/85.94%. Baseline **136/117/85.84%** сохраняется;
> covered 709/962 не меняется; 117 = CG-10 95 + CG-09 19 + CG-08 1 + CG-04 1 + CG-06 1.
> W-35/W-37 covered/removed (CG-13 37/38, W-36 only); T-2 config-scoped plan; CG-09 3
> cross not approved; `-a`-эквивалент **712/962 = 74.01%**, Score 86.2763, CG-10 44/136,
> remaining **114**, adjusted **86.20%**. Детали BINS2 — **Addendum 4** в конце.

> **Baseline `71a681a` (COVLINE+COVTOG; functional counts unchanged by COV2/BINS2):**
> интегрированы COVLINE + COVTOG: **83 BPU tests / 101 core runs** (71 plain + 30
> special, RTL unchanged == `bpd@7781aa6`).
> Covered **709/962 = 73.70%**, Score **86.1011**; **136 proposed waivers / 117
> remaining** (не одобрены); adjusted **709/826 = 85.84%** — **functional bins не
> изменились** (0 closed/0 new; новые COVLINE/COVTOG тесты не закрыли/не добавили
> functional-бинов; см. Addendum 3). **117 remaining не
> изменилось** (253 uncovered − 136 proposed): CG-10 95 + CG-09 default-run 19 + CG-08
> `imem×yes` 1 + CG-04 1 + CG-06 1. **T-1** (`bpu_smc_ibtb_other`) и **T-3**
> (`bpu_ras_early_trained`) интегрированы в baseline (69/87); T-1 закрыл W-35/W-37
> (CG-13 37/38); **T-4** (`imem×yes`) — структурно недостижим (см. §3), **N-3** —
> кандидат в waiver (не утверждён); при принятии N-3: **137 proposed / 116 remaining /
> adjusted 85.94%**. **T-2** (CG-07, 6 бинов) — config-scoped план (не реализован).
> `-a`-эквивалент (87 + `wl_stress`): **712/962 = 74.01%**, Score **86.2763**, CG-10
> 44/136, remaining **114**, adjusted **86.20%**. Waivers и CG-09 3 cross **не
> утверждены**. Текст ниже с 77-прогонными числами (707/962, 85.8847, 138/117) —
> historical baseline; актуальные числа — этот блок и Addendum 2 в конце.
> Источник актуального отчёта: `/tmp/int3_cov/report/xcrg_func_cov_report.txt`.
> Связанные документы: [`WAIVERS_REVIEW.md`](WAIVERS_REVIEW.md),
> [`WAIVERS_LIST.md`](WAIVERS_LIST.md).

Дата: 2026-12-25. База: clean regression 2026-12-25, 77 прогонов (historical),
**707/962 = 73.49%**, xcrg Score **85.8847**, **138 proposed waivers / 117 remaining**
(не одобрены). Источник: `/tmp/fixint_cov_work/report/xcrg_func_cov_report.txt` (+ HTML
`/tmp/waiv_xcrg/html`, сгенерирован из merged DB для группированных cross-бинов).

## 1. Сводка 117 remaining по CG (сверено с отчётом)

| CG | Remaining | Covered/Total | Характер | Действие |
|---|---:|---:|---|---|
| 04 `cg_steer` | **1** | 66/74 | `rvc×p1×rviun_straddle` — достижим ранее только stale-BTB SMC; после D-02 fix A hit=0 | reclassify→waiver (N-1) |
| 06 `cg_redirect` | **1** | 96/122 | `steer_misfetch×halfword` — тот же BHT-барьер, что W-16 | reclassify→waiver (N-2) |
| 08 `cg_ifu_if` | **1** | 36/39 | `imem×yes` — структурно недостижим (T-4: `ack=~req_fifo_full`, q=8 ⇒ request-FIFO пуст ⇒ `ack=1` ⇒ `imem_wait=0`) | **N-3 candidate** в waiver (не утверждён); T-4 |
| 09 `cg_config` | **19** | 12/34 (default-run) | ограничение одной all-on сборки; config-matrix merged = 31/34 (0 достижимых remaining) | не тесты: использовать merged для M2 |
| 10 `cg_perf` | **95** | 41/136 (default) | 3 stress закрываются `-a`; 24 out-of-scope (P06/P07); 67 cross/P09-scope; 2 contract delta; 1 structural IPC | см. §5; M2 не требует |
| **TOTAL** | **117** | **709/962** (historical 707/962) | | |

Проверка: 1+1+1+19+95 = 117. CG-01/02/03/05/07/11/12/13 — 0 remaining (CG-13 37/38,
uncovered только W-36 `miss×ibtb_wins`). **117 не изменилось после интеграции T-1/T-3**
(709−136 = 117); распределение по CG то же.

## 2. CG-04 (1) и CG-06 (1) — кандидаты в waiver

### 2.1 `CG-04 x_rvc_pc1_class: rvc × p1 × rviun_straddle` (1)
- **Факт:** в clean-отчёте `x_rvc_pc1_class` uncovered = 2: `rvi×p0×rvclo_low` (waiver
  W-14) и `rvc×p1×rviun_straddle` (remaining).
- **Достижимость:** до D-02 — только SMC-прототипом через stale BTB:
  `bpu_smc_rvc_p1` на baseline давал hit=2 (`SMC_FINDINGS.md:41-50`,
  `D02_FIX.md:60-61`). После D-02 fix A (flush BTB на `fence.i`) single-test **hit=0**,
  selective merge +0 бинов (`D02_FIX.md:60-61`, `COMBINED.md:75`,
  `verification_report.md:1017-1020`). Класс `rviun_straddle` в слове с RVC-high
  требует, чтобы слово обучалось high-half RVI, а затем декодировалось как RVC, т.е.
  смены кода RVI→RVC без `fence.i` (SMC без `fence.i` вне контракта) или stale BTB.
  При действующем контракте (SMC+fence.i) путь закрыт.
- **BINS2 update (`0b76537`, [`BINS2.md`](BINS2.md) §2.1):** прямое противоречие:
  BTB-запись `rviun_straddle` обучена RVI-high (`pc[1]=1, rvc=0`) ⇒ `w0[17:16]==11`, а
  `fetch_decode` для `rvc=1, off[1]=1` требует RVC-high в том же слове
  (`w0[17:16]!=11`). Только stale BTB (SMC RVI→RVC **без** `fence.i`, вне контракта).
  Вне-контрактная диагностика `bpu_smc_rvc_p1_nofence` (SMC без `fence.i`, только
  `proposals/bins2_diag/`, не baseline): L2/core PASS, целевой бин **hit=2**; с
  `fence.i` (`bpu_smc_rvc_p1`) — **hit=0**.
- **Вывод:** remaining-кандидат в waiver **N-1** (структурно при контракте; класс S-K).
  Рекомендация BINS2 — reclassify remaining→waiver; при approval N-1+N-2: 138/115/86.04%.
  **Не утверждено**; диагностический тест в baseline не интегрировать. Запуск не нужен.

### 2.2 `CG-06 x_reason_align: steer_misfetch × halfword` (1)
- **Факт:** `x_reason_align` uncovered = 4: `exu_target×{halfword,word}` (waiver W-22),
  `trap×halfword` (W-23), `steer_misfetch×halfword` (remaining).
- **Механизм:** при `bp_steer_misfetch` цель — `bp_seq_pc = head_pc + (rvc?2:4)`
  (`ifu:1152-1153, 950-955`). Полуword-цель (`pc[1]=1`) возможна только для RVC-low
  (`pc[1]=0`, +2 → pc[1]=1) или RVI-odd/straddle (`pc[1]=1`, +4 → pc[1]=1). Для обоих
  `rvclo_low`/`rviun_straddle` stored `bht_index=pc[10:1]` совпадает с head index
  (`btb:79`, `ifu:988-1000,1125-1137,1247`), а для misfetch нужна смена BHT между fetch и
  head-consume — тот же барьер, что W-16 (CG-04 W2), с тем же доказательством
  (`SMC_FINDINGS.md:47-49`: `bpu_smc_misfetch_half` PASS, но `bp_steer_hit=0`; stored/head
  BHT index совпадают). Эмпирика: `steer_misfetch×word` hit=26, `×halfword` hit=0.
- **BINS2 update (`0b76537`, [`BINS2.md`](BINS2.md) §2.2):** BFS по конечному автомату
  `(valid,sat,pending_pred,outcome)` не находит BHT hazard-перехода без mispredict;
  invalid BHT при обученном условном BTB невозможен (`bht_valid` ставится тем же
  `bpu_btb_upd_vd` и сбрасывается только reset'ом). **Вне контракта** барьер снимается
  stale BTB-записью `is_cond=0`: обучить слово jump'ом (`c.j`/`jal`), затем SMC **без**
  `fence.i` на условную ветвь того же класса → `btb_dir_ok=1` (jump не гейтится BHT),
  BHT invalid, BTFN → `bp_steer_misfetch`, halfword-цель. Диагностика
  `bpu_smc_misfetch_half` (без `fence.i`, только `bins2_diag/`): L2/core PASS, целевой
  бин **hit=1**; `bpu_smc_misfetch_half_fence` (с `fence.i`): **hit=0**.
- **Вывод:** **N-2** структурно при контракте (SMC+fence.i); remaining→waiver (класс
  S-K). **Поправка:** «SMC не снимает BHT-барьер» верно только in-contract; SMC без
  `fence.i` снимает его (hit=1), но это вне контракта. При approval N-1+N-2:
  138/115/86.04% (**не утверждено**). Запуск не нужен.

## 3. CG-08 (1) — `x_stall_flush: imem × yes` — структурно недостижим (N-3 candidate)

- **Факт:** `x_stall_flush` uncovered = 2: `dmem×yes` (waiver W-29) и `imem×yes`
  (remaining). `cp_stall.imem` и `imem×no`/`none×*` закрыты I-side wait спецпрогонами.
- **T-4 (`WTESTS.md` §3):** `f8_flush_full = q_flush_req & (q_ocpd_h>=8)`
  (`bp_cov_pkg.sv:888`), `f8_stall=imem` при `imem_wait = ifu2imem_req_o & ~ack`
  (`ifu:657,775-781`). В этой интеграции `imem_wait = req & ~ack`, `ack = ~req_fifo_full`
  AHB-моста (`scr1_imem_ahb.sv:85`). При `q=8` без redirect запросы IFU не выдаются
  (`q_has_free_slots=0`), а при заполнении q→8 `pending≥1`; на q=8 redirect
  request-FIFO пуст ⇒ `ack=1` ⇒ `imem_wait=0`. **Sweep 28 паттернов `+IMEM_STALL`
  (448 full-queue redirect) — ни одного `imem_wait=1` на q=8** (`WTESTS.md` §3).
- **Вывод:** **структурно недостижим** в этой интеграции (не timing). **N-3** — кандидат
  в waiver (RTL rationale); **не утверждён**. Если принять: proposed **137**, remaining
  **116**, adjusted **709/825 = 85.94%**. Без N-3: 136 / 117 / 85.84%. С учётом
  рекомендации BINS2 по N-1+N-2: 138/115/86.04%; при N-1+N-2+N-3: 139/114/86.15%
  (условно, **не утверждено**). Текст ниже (drop→test) — historical pre-T-4.

## 4. CG-09 (19 remaining in default-run) — не тесты, а ограничение одной сборки

Default-run (87 прогонов, baseline `171a073`; historical 77) — одна all-on сборка,
CG-09 `12/34 = 35.3%`, 19 remaining:

| CP / cross | Uncovered bins (default-run) | Кол-во | Чем закрывается |
|---|---|---:|---|
| `cp_bpred` | `off` | 1 | CFG-02/03 (bpred off) |
| `cp_dynamic` | `off` | 1 | CFG-02/03 |
| `cp_ras` | `off` | 1 | CFG-02/03/04 |
| `cp_btb` | `off` | 1 | CFG-02..05 |
| `cp_ibtb` | `off` | 1 | CFG-02..06 |
| `cp_bht_size` | `s16`, `s128`, `s4096` | 3 | CFG-10 / CFG-09 / CFG-11 |
| `cp_btb_size` | `s16`, `s64` | 2 | CFG-10 / CFG-09 |
| `cp_ras_depth` | `d2`, `d8` | 2 | CFG-10 / CFG-RAS8 |
| `cp_queue_depth` | `q2` | 1 | CFG-12 |
| `x_bpred_dynamic` | `off×off`, `on×off` | 2 | CFG-02; CFG-03 (bpred on, dynamic off) |
| `x_bpred_btb` | `off×off`, `on×off` | 2 | CFG-02; CFG-03 |
| `x_bpred_ras` | `off×off`, `on×off` | 2 | CFG-02; CFG-03 |
| **TOTAL** | | **19** | |

- **M6 config-matrix merged** (13 сборок: 6 all-on + off CFG-02..08; `config_matrix.md`
  §3.6, `bp_coverage.md` §CG-09): **31/34 = 91.2%**, 0 достижимых remaining;
  3 structural/uncovered = `(bpred=0)×{dynamic,btb,ras}=1` — **invalid config** (W-30,
  reclassify), merged adjusted **31/31 = 100%**.
- **Реалистичность:** 19/19 закрываются **без новых тестов** уже выполненным
  config-matrix merged; для M2 по CG-09 нужно использовать merged, а не default-run
  (report §4.2.1, `bp_coverage.md:523-530`). Новые 3 waiver не нужны: W-30 —
  invalid-config, не design-waiver.
- **default-run 12/34** остаётся как честная цифра одной сборки; не смешивать с merged.

## 5. CG-10 (95 remaining) — точная раскладка и scope

CG-10 `cg_perf` в default 87-прогоне (baseline `171a073`; historical 77): **41/136 =
30.1%**, 95 remaining, **0 waivers**; `-a`-эквивалент (87 + `wl_stress`): **44/136**,
remaining 114, 712/962 = 74.01%, Score 86.2763, adjusted 86.20%.
Опциональный `-a` (`wl_stress`): **44/136**, 92 remaining (`performance.md` §5,
report §4.2). CG-10 — **вне M2** (M5/perf; `bp_coverage.md:594`, report §4.2.1:
«CG-10 30.1% (M5)»; «Полная закрытость CG-10 не достигалась и в M2 не требуется»).

### 5.1 Точная раскладка 95 (по clean-отчёту; HTML-бины)

| Категория | Бины | Кол-во | Комментарий |
|---|---|---:|---|
| **P06/P07 out-of-scope** (CoreMark/Embench) | `cp_workload.{coremark,embench}` (2); `x_workload_delta` coremark/embench ×5 (10); `x_workload_mpki` coremark/embench ×6 (12) | **24** | owner 2026-12-21: P06/P07 out-of-scope; TP-071/F-026 profile counters out-of-scope |
| **P09 / другая CFG** (per-workload cross) | `loops,pattern,callret,sort,mix,lfsr` × delta `{m10_m5,m5_0,p0_5,gt_p5}` (24) + × mpki 5 недостающих (30) = **54**; `isa` × delta `{p0_5,gt_p5}` (2); `stress` × delta 4 + mpki 5 (9) | **67** (с `-a`; default 67 = 54+2+11) | Для фиксированного workload/CFG delta и MPKI детерминированы (1 sample/прогон); другие бины требуют другой CFG/workload → P09 full sweep out-of-scope. Частично могут закрыться CFG-09/10/11/12 прогонами 6 workload'ов (не требуется) |
| **Stress**, закрывается `-a` | `cp_workload.stress` (1); `x_workload_delta` stress×`lt_m10` (1); `x_workload_mpki` stress×один mpki-bin (1) | **3** | `-a` = `wl_stress` (`TEST_TIMEOUT_NS=4000000`); +3 бина, 710/962, 44/136, score 86.0599, remaining 114 (default) → 92 в CG-10 |
| **Performance-contract delta** | `cp_delta_cycles.{p0_5,gt_p5}` | **2** | `gt_p5` = регрессия >+5%, запрещена §8.5 (gate ≤+0.5%); `p0_5` = +0..+5% — на in-scope workload'ах не наблюдалась (все Δ −15.5…−31.4%); достижимо только другой CFG/workload (P09) или регрессией |
| **Structural IPC** | `cp_ipc.gt_1p0` | **1** | single-issue ядро: `instret ≤ cycles` ⇒ IPC ≤ 1.0 (structurally unreachable) |
| **TOTAL** | | **95** | |

Проверка default: 24 + 54 + 2 + 11 + 1 + 2 + 1 = **95**.
С `-a`: stress-часть 12 → 9 (3 закрыты), остаётся **92** = 24 + 54 + 2 + 9 + 2 + 1.

> **Сверка с историческим разбиением `performance.md`:**
> `24 out-of-scope + 2 structural (cp_ipc.gt_1p0, cp_delta.gt_p5) + 51 per-workload cross
> + 15 off-baseline + 3 stress = 95`.
> Точная раскладка выше даёт: 24 out-of-scope + 2 structural + [67 cross + 1
> `cp_workload.stress` + 1 `cp_delta.p0_5`] = 69 «per-workload/off/stress»-бинов
> (51+15+3=69). Т.е. исторические «51 + 15 + 3» — это агрегат из **67 cross-бинов +
> `cp_workload.stress` + `cp_delta.p0_5`**; отдельные «15 off-baseline» — это
> историческое разбиение по BPU-off прогонам (off-union не перезапускался). Числа
> clean-отчёта: cross 89 = 54+2+11 (default) или 65 с `-a`; плюс `cp_workload` 3,
> `cp_delta` 2, `cp_ipc` 1. **Числа не подменялись; historical «15 off-baseline» из
> clean default не воспроизводится как отдельная группа** — это исторические
> off-прогоны (см. `performance.md` §5, `bp_coverage.md:539-540`).

### 5.2 Что с CG-10 делать (реалистичность)

- **Закрыть без новых waiver:** 3 stress-бина — просто включить `-a` в регламент
  (1 прогон, +3 бина). `cp_ipc.gt_1p0` — structural (можно учесть как
  out-of-scope/structural exclusion, не coverage waiver). `gt_p5` — contract-forbidden
  (§8.5); `p0_5` — не наблюдался.
- **24 P06/P07** — out-of-scope (owner 2026-12-21): не тесты и не waiver, а scope.
- **67 cross P09-бинов** (65 после `-a`) — честно закрываются только полным CFG/workload sweep
  (P09 out-of-scope) или изменёнными workload'ами; **нереалистично** закрывать в M2.
  Частично: прогон 6 workload'ов под CFG-09/10/11/12 (доп. 24–30 запусков) может
  закрыть часть delta/mpki cross-бинов, но это уже P09-подобная работа и в owner-scope
  не входит.
- **Итог:** для M2 CG-10 не требует ни тестов, ни waivers; для полного 962 остаётся
  92–95 бинов CG-10 (из них 24 out-of-scope, 69 — P09/contract, 1 structural).
  Если owner захочет «обнулить» CG-10 в отчётности — это отдельный scope-документ
  (out-of-scope/P09 + 1 structural + 3 stress через `-a`), **не** 95 waivers.

### 5.3 CG-10: что уже покрыто (для контекста)

- `cp_workload` 7/10: loops, pattern, callret, sort, mix, lfsr, isa (+stress с `-a`).
- `cp_mpki` 6/6; `cp_delta_cycles` 3/5 (`lt_m10` 7, `m10_m5` 1, `m5_0` 1);
  `cp_ipc` 4/5 (`lt_0p5` 5, `i0p5_0p7` 29, `i0p7_0p9` 28, `i0p9_1p0` 15).
- `x_workload_delta` 9/50: 6 benchmark × `lt_m10` + isa × {`lt_m10`,`m10_m5`,`m5_0`}.
- `x_workload_mpki` 12/60: 6 benchmark × 1 bin + isa × 6 bins.
- `-a` добавляет: `cp_workload.stress`, `stress×lt_m10`, `stress×<mpki>` (3 бина).

## 6. Реалистичность закрытия 117 без новых waiver (кратко)

| Группа | Кол-во | Закрывается без waiver? | Как |
|---|---:|---|---|
| CG-09 default-run | 19 | **Да, уже закрыто** (config-matrix merged) | использовать merged 31/34; новых тестов/waiver не нужно |
| CG-10 stress | 3 | Да | `-a` (`wl_stress`) |
| CG-10 P06/P07 | 24 | Нет (out-of-scope) | scope-решение owner (уже принято) |
| CG-10 P09/cross + delta | 65+2 (после `-a`) | Нет в M2 (P09 out-of-scope) | только P09/CFG sweep или scope |
| CG-10 ipc>1 | 1 | Нет (structural) | exclusion/structural |
| CG-04 `rvc×p1×rviun_straddle` | 1 | Нет (structural после D-02) | waiver N-1 (или оставить remaining) |
| CG-06 `steer_misfetch×halfword` | 1 | Нет (structural) | waiver N-2 (или оставить remaining) |
| CG-08 `imem×yes` | 1 | **Вероятно да** | directed test (T-4); требует запуска |
| **TOTAL** | **117** | | |

Без новых waiver реально закрыть: 19 (CG-09 merged) + 3 (CG-10 `-a`) + 1 (CG-08
`imem×yes`, если тест подтвердит) = **23 бина**; остальные 94 — structural/scope
(2 structural-кандидата, 24 P06/P07, 65 P09-cross после `-a` [67 в default], 2 delta,
1 ipc). Это показывает,
что «добить тесты» для 117 — не универсальный путь: основная масса (CG-10 95 и
CG-09 19) — не тестовые пробелы, а scope/конфигурация; реальный тестовый остаток —
`imem×yes` (1) + два structural-кандидата (2) + опционально config/early-тесты для
уже proposed waivers (CG-07/early×trained, см. `WAIVERS_REVIEW.md` §7).

## 7. Тесты/прогоны, которые предлагается добавить (сводно)

| ID | Тест/прогон | Закрывает | Ожидаемый эффект | Статус |
|---|---|---|---|---|
| T-1 | `bpu_smc_ibtb_other` (новый directed): обучить IBTB косвенным `jalr` в X; `sw` прямой taken jump/branch в X + `fence.i`; выполнить X | CG-13 `other×hit`, `hit×btb_wins` (2) | 2 бина; −2 waiver | **2026-12-25: реализован/провалидирован (`WTESTS.md`, тест PASS; closes 2 bins, 64-test run 709/962); в baseline не интегрирован**; зависит от решения «флашить ли IBTB на fence.i» (тест или flush) |
| T-2 | Config BHT16/BTB256 + directed alias-тест (сайты с общим BHT-индексом, но разными BTB-индексами) | CG-07 `n2×n1`, `n3_4×n1/n2`, `n5plus×n1/n2/n3` (6) | 6 бинов; −6 waiver | **план (config-scoped); не реализован** (2026-12-25) |
| T-3 | Custom no-crt тест: первая инструкция на reset vector `0x200` — `call`; `+MID_RESET_AT_CYCLE` в окно между head-consume и retire | CG-11 `early×trained` (1) | 1 бин; −1 waiver | **2026-12-25: тест `bpu_ras_early_trained` PASS, но бин недостижим** (reset/model edge timing; W-33 waiver с исправленным rationale; в baseline не интегрирован) |
| T-4 | Directed `imem×yes`: длинная EXU-операция (DIV/load+`+DMEM_STALL`) удерживает очередь до `q_ocpd_h=8`, затем redirect + `+IMEM_STALL` | CG-08 `imem×yes` (1) | 1 бин remaining | **2026-12-25: структурно недостижим** (`imem_wait`→`~ack`, `ack=~req_fifo_full`; q=8 redirect пуст → ack=1; `imem_wait=1`→q≤7; N-3 waiver rationale) |
| T-5 | `-a` (`wl_stress`) в default-регламенте | CG-10 `cp_workload.stress`, `stress×lt_m10`, `stress×<mpki>` (3) | +3 бина: **712/962**, 44/136, Score **86.2763**, remaining 114, adjusted 86.20% (baseline 171a073) | фактически merged 87+`wl_stress` (`/tmp/int3_cov_a/`); `-a` не входит в default baseline |
| T-6 | Ничего (CG-09 merged) | CG-09 default-run 19 | 31/34 merged | уже выполнено (13 сборок) |

> **Обновление 2026-12-25 (historical pre-integration):** T-1 реализован/провалидирован
> в изоляции (2 бина; 709/962 на 64-test run), T-3 тест реализован, но бин `early×trained`
> недостижим, T-4 структурно недостижим, T-2 — план. **Теперь T-1/T-3 интегрированы в
> `171a073`: baseline 69/87, 709/962, 136/117; 62/77, 707/962, 138/117 — historical.**
> Подробности — Addendum 2 и `WTESTS.md`. T-5 — уже существующий опциональный прогон.


---

## Addendum 2026-12-25 — WTESTS (T-1/T-3/T-4) evidence

- **T-1 `bpu_smc_ibtb_other`** implemented/validated (`proposals/WTESTS.md`): SMC+fence.i
  train IBTB indirect→patch direct `jal`; raw IBTB hit=1, class=other, prio=btb_wins,
  `ibtb_predict_vd=0` (architecturally direct JAL). CG-13 `other×hit` and `hit×btb_wins`
  covered: 64-test run **709/962 = 73.70%**, Score **86.1011**, L2 64/64, core 80/80.
  If T-1 integrated, **proposed waivers 138→136** (W-35/W-37 drop→test, bins covered); +N-3 → **137**; T-3 kept/removed → 64/80 or 63/78; baseline
  currently remains 62/77, 707/962, 138/117.
- **T-3 `bpu_ras_early_trained`**: test PASS, but `early×trained` not reachable — reset hook
  asserts only on posedge while RAS model updates after posedge+1ns; N≤10→`early×clean`,
  N≥11→`mid×trained`. Keep **W-33** as waiver with corrected rationale (test optional).
- **T-4 `imem×yes`**: structurally unreachable — `imem_wait` requires `~imem_req_ack`, with
  `ack=~req_fifo_full`; q=8 redirect has empty request FIFO (`ack=1`), while `imem_wait=1`
  implies q≤7. Add **N-3** waiver with RTL rationale (was remaining candidate).
- **T-2 CG-07 `x_bht_n_btb_n`** (6 bins): BHT16/BTB256 legal; needs CFG build + covdb merge +
  directed alias test (sketch in `WTESTS.md`); fallback config-scoped waiver.


> **Status update 2026-12-25:** T-1 implemented/validated (closes 2 CG-13 bins); T-3 test implemented but `early×trained` unreachable; T-4 `imem×yes` structurally unreachable — see Addendum above and `WTESTS.md`. T-2 remains plan-only.


---

## Addendum 2 — 2026-12-25: baseline `171a073` (C31F + WTESTS integrated)

- **Baseline:** `171a073`; 69 BPU tests / 87 core runs (62 plain + 25 special); RTL
  unchanged == `bpd@7781aa6`.
- **Coverage:** 709/962 = 73.70%, Score 86.1011; **136 proposed / 117 remaining**;
  adjusted 709/826 = 85.84% (253 uncovered = 136 + 117).
- **Remaining 117 (unchanged):** CG-10 95 + CG-09 default-run 19 + CG-08 `imem×yes` 1 +
  CG-04 `rvc×p1×rviun_straddle` 1 + CG-06 `steer_misfetch×halfword` 1.
- **T-1** `bpu_smc_ibtb_other` — integrated/validated (in baseline 69/87); W-35/W-37
  covered → removed from proposed; CG-13 37/38.
- **T-3** `bpu_ras_early_trained` — integrated/validated (test PASS, plain + mid special);
  `early×trained` bin unreachable (TB/model edge timing) → **W-33 keep** corrected rationale.
- **T-4** `imem×yes` — structurally unreachable (N-3 candidate, **not approved**;
  137/116/85.94% if accepted).
- **T-2** CG-07 `x_bht_n_btb_n` (6) — config-scoped plan (BHT16/BTB256 CFG + alias test),
  not implemented; remains proposed.
- **`-a` equivalent** (87 + `wl_stress`): 712/962 = 74.01%, Score 86.2763, CG-10 44/136,
  remaining 114, adjusted 86.20%.
- **Not approved:** all 136 proposed waivers, N-3, CG-09 3 cross. Historical 77-run text
  above is retained and not rewritten.

---

## Addendum 3 — 2026-12-25: baseline `71a681a` (COVLINE + COVTOG integrated; 117 unchanged)

- **Baseline:** `71a681a`; 83 BPU tests / 101 core runs (71 plain + 30 special); RTL
  unchanged == `bpd@7781aa6`.
- **Coverage unchanged:** 709/962 = 73.70%, Score 86.1011; **136 proposed / 117
  remaining**; adjusted 709/826 = 85.84% (253 uncovered = 136 + 117). 0 closed / 0 new
  functional bins; per-CG uncovered identical.
- **The 117 remain:** CG-10 95 + CG-09 default-run 19 + CG-08 `imem×yes` 1 +
  CG-04 `rvc×p1×rviun_straddle` 1 + CG-06 `steer_misfetch×halfword` 1.
- **New tests do not close functional bins:** COVLINE/COVTOG add code-coverage only;
  `cg_err_neg` already 13/13; TDU/access-fault/WFI/toggle classes have no separate bins
  in the current model. T-1/T-3/T-4/T-2 statuses unchanged (T-1/T-3 integrated, T-4
  N-3 candidate not approved, T-2 plan).
- **`-a` equivalent:** 712/962 = 74.01%, Score 86.2763, CG-10 44/136, remaining 114,
  adjusted 86.20%.

---

## Addendum 4 — 2026-12-25: BINS2 (`0b76537`) — N-1/N-2 in-contract structural, diagnostics, counts

- **Baseline:** `0b76537` (COV2 `6e5aba7`); **83 BPU tests / 101 core runs**; RTL/TB/
  tests/coverage model unchanged. **709/962 = 73.70%**, Score **86.1011**; **136 proposed
  / 117 remaining**; adjusted **709/826 = 85.84%**. The 117 distribution is unchanged:
  CG-10 95 + CG-09 default-run 19 + CG-08 `imem×yes` 1 + CG-04 1 + CG-06 1.
- **N-1 (`CG-04 rvc×p1×rviun_straddle`):** structurally unreachable **in-contract** —
  `rviun_straddle` BTB record is trained by RVI-high (`w0[17:16]==11`) while `fetch_decode`
  for `rvc=1, off[1]=1` requires RVC-high (`!=11`) in the same word; outcome path requires
  `head_is_rvi`; abort copies the issue sample. Only stale BTB after SMC RVI→RVC **without**
  `fence.i` (out-of-contract) can hit. Diagnostics: `bpu_smc_rvc_p1` with `fence.i` **hit=0**;
  `bpu_smc_rvc_p1_nofence` (no `fence.i`, diagnostic only, L2/core PASS) **hit=2**.
- **N-2 (`CG-06 steer_misfetch×halfword`):** structurally unreachable **in-contract** —
  halfword target only for `rvclo_low`/`rviun_straddle`; stored `bht_index=pc[10:1]` equals
  head index (GSHARE off); BFS over `(valid,sat,pending_pred,outcome)` finds no BHT hazard
  without mispredict; invalid BHT + trained conditional BTB impossible (`bht_valid` set by
  the same `bpu_btb_upd_vd`, reset-only). **Out-of-contract bypass:** stale `is_cond=0`
  jump record (trained with `c.j`/`jal`) + SMC **without** `fence.i` to a conditional branch
  of the same class → `btb_dir_ok=1`, invalid BHT, BTFN → `bp_steer_misfetch`, halfword
  target. Diagnostics: `bpu_smc_misfetch_half` (no `fence.i`) **hit=1**;
  `bpu_smc_misfetch_half_fence` (with `fence.i`) **hit=0**; baseline
  `steer_misfetch×word`=26, `×halfword`=0.
- **Rationale correction:** «SMC не снимает BHT-барьер» is true only **in-contract**
  (SMC+`fence.i`, BTB flushed); SMC without `fence.i` lifts it via the stale `is_cond=0`
  record (N-2 hit=1). The in-contract verdict stands; the rationale for N-2 (and the
  shared-barrier wording for W-16, keep) must say «при контракте SMC+fence.i». The earlier
  `bpu_smc_misfetch_half` PASS/`bp_steer_hit=0` observation was in-contract; the no-fence
  diagnostic gives hit=1.
- **Recommendation:** reclassify **N-1 and N-2** remaining→waiver (class S-K; structural
  under the SMC+`fence.i` contract). Do **not** integrate the out-of-contract diagnostics
  into baseline. Owner/lead approval pending.
- **Conditional counts (not applied; baseline stays 136/117/85.84%):**

| Scenario | Proposed | Remaining | Covered | Adjusted |
|---|---:|---:|---:|---:|
| Baseline `0b76537` | 136 | 117 | 709/962 | 709/826 = 85.84% |
| N-3 alone (not approved) | 137 | 116 | 709/962 | 709/825 = 85.94% |
| **N-1+N-2 (recommended)** | **138** | **115** | 709/962 | **709/824 = 86.04%** |
| N-1+N-2+N-3 | 139 | 114 | 709/962 | 709/823 = 86.15% |

  With N-1+N-2 the remaining 115 = CG-10 95 + CG-09 19 + CG-08 1; covered 709/962 does not
  change. `-a` equivalent (101 + `wl_stress`): **712/962 = 74.01%**, Score **86.2763**,
  CG-10 44/136, remaining **114**, adjusted **86.20%** (baseline; conditional `-a`
  arithmetic follows the same +2/+3 waivers). W-35/W-37 remain covered/removed (CG-13
  37/38, only W-36); T-2 config-scoped plan; CG-09 3 cross not approved.
- **Evidence:** [`BINS2.md`](BINS2.md), `bins2.patch`, `bins2_diag/`
  (`bpu_smc_rvc_p1_nofence.S/.ld`, `bpu_smc_misfetch_half.S/.ld`,
  `bpu_smc_misfetch_half_fence.S`); logs `/tmp/bins2_*` (analysis worktree
  `/home/toast/pvo_bins2`, baseline `22a7325`).
