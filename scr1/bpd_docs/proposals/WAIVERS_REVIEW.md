# WAIVERS_REVIEW — пересмотр и минимизация исключений покрытия BPU

> **Актуальный статус — BINS2 (`0b76537`, 2026-12-25; COV2 `6e5aba7`):** functional
> покрытие/waivers **не изменились**: **709/962 = 73.70%**, Score **86.1011**, **136
> proposed / 117 remaining**, adjusted **709/826 = 85.84%** (baseline 83 BPU tests / 101
> core runs; RTL unchanged == `bpd@7781aa6`). **BINS2** ([`BINS2.md`](BINS2.md)):
> **N-1** `CG-04 x_rvc_pc1_class: rvc×p1×rviun_straddle` и **N-2** `CG-06 x_reason_align:
> steer_misfetch×halfword` **структурно недостижимы при действующем контракте** (SMC
> обязан сопровождаться `fence.i`, а D-02 fix A сбрасывает BTB на `fence.i` и
> уничтожает stale запись). Вне-контрактные диагностики SMC **без** `fence.i` (только
> `proposals/bins2_diag/`, не baseline): N-1 **hit=2** (`bpu_smc_rvc_p1_nofence`), N-2
> **hit=1** (`bpu_smc_misfetch_half`); с `fence.i` — hit=0. **Поправка к rationale N-2:**
> прежнее «SMC не снимает BHT-барьер» верно только **in-contract** (SMC+fence.i); SMC без
> `fence.i` снимает барьер через stale BTB-запись `is_cond=0` (jump), обученную до
> подмены кода, при invalid BHT (N-2 hit=1). Верный rationale: «структурно при
> контракте SMC+fence.i», а не «SMC не помогает». **Рекомендация: reclassify N-1/N-2
> remaining→waiver** (решение lead/owner; **не утверждено**). Условные counts при
> approval: **N-1+N-2 → 138 proposed / 115 remaining / adjusted 86.04%**; **+N-3 →
> 139 / 114 / 86.15%**; только N-3 → 137/116/85.94%. Baseline остаётся **136/117/85.84%**;
> covered 709/962 не меняется. **W-35/W-37** covered (CG-13 37/38, остаётся W-36);
> **T-2** (CG-07, 6) config-scoped plan; **CG-09** 3 cross не утверждены;
> `-a`-эквивалент **712/962 = 74.01%**, Score 86.2763, CG-10 44/136, remaining 114,
> adjusted **86.20%**. Детали/доказательства — **Addendum 4** в конце; блок ниже
> (`71a681a`, COVLINE+COVTOG) сохраняет актуальные functional-числа и историю INT4.

> **Baseline `71a681a` (2026-12-25; INT4 — COVLINE + COVTOG; functional counts unchanged by COV2/BINS2):**
> интегрированы COVLINE + COVTOG: **83 BPU tests / 101 core runs** (71 plain + 30
> special); RTL unchanged == `bpd@7781aa6`. Default coverage: **709/962 = 73.70%**, xcrg
> Score **86.1011**, **proposed waivers 136 / remaining 117**, adjusted **709/826 =
> 85.84%** — **functional bins не изменились** (0 closed / 0 new; новые COVLINE/COVTOG
> тесты не закрыли и не добавили functional-бинов: `cg_err_neg` уже 13/13, TDU/access-fault
> bins вне модели `bp_cov_pkg`; см. Addendum 3).
> **W-35 (`other×hit`) и W-37 (`hit×btb_wins`) — COVERED** тестом `bpu_smc_ibtb_other`
> (T-1; оба hit=1) и **удалены из proposed** (138→136); CG-13 37/38, единственный
> uncovered — W-36 `miss×ibtb_wins`. **W-33 (`early×trained`) — keep с исправленным
> rationale:** T-3 тест `bpu_ras_early_trained` PASS, но бин недостижим из-за TB/model
> edge timing (не crt0). **N-3 (`imem×yes`, T-4) — кандидат в waiver** (структурно
> недостижим, RTL rationale), **не утверждён**: при принятии proposed **137** /
> remaining **116** / adjusted **709/825 = 85.94%**. **T-2 (CG-07, 6 бинов)** —
> config-scoped план (BHT16/BTB256), не реализован; остаётся proposed.
> `-a`-эквивалент (87 + `wl_stress`): **712/962 = 74.01%**, Score **86.2763**, CG-10
> 44/136, remaining 114, adjusted **86.20%**. Waivers и CG-09 3 cross **не утверждены**.
> Исторические 77-run значения (707/962, 85.8847, 138/117, 85.80%) и §0–§9 ниже —
> **historical baseline**; актуальные числа — этот блок и Addendum 2 в конце.

**Дата:** 2026-12-25. **База:** `/home/toast/pvo_waiv`, HEAD `f4f4864` (detached; fixed-RTL
baseline; historical — см. актуальный блок выше). **Статус:** обзор/предложение для lead+owner; **waivers не одобрены**, RTL и тесты не менялись, коммитов/push нет.

**Исходная точка (clean regression 2026-12-25, 77 прогонов):** functional coverage
**707/962 = 73.49%**, xcrg Score **85.8847**; **138 proposed waivers** (не одобрены) +
**117 remaining**; adjusted **707/824 = 85.80%**. Owner 2026-12-21 (Q9): нужен отдельный
пересмотренный/минимизированный список исключений; проверить, все ли 138 нужны, и
уменьшить; 3 remaining-кандидата пересмотреть.

**Подчинённые документы:**
- [`WAIVERS_LIST.md`](WAIVERS_LIST.md) — полный перечень 138 бинов (37 групп) с классами,
  evidence и вердиктами; новые кандидаты N-1..N-3.
- [`REMAINING_117.md`](REMAINING_117.md) — точная раскладка 117 remaining, CG-09/CG-10,
  тесты и реалистичность.

---

## 0. Краткий итог (TL;DR)

1. **Устаревших/уже покрытых waivers нет: 0 из 138.** Все 138 бинов имеют Hit Count = 0
   в clean-отчёте; 138 + 117 = 255 = 962 − 707. Проверено по
   `/tmp/fixint_cov_work/report/xcrg_func_cov_report.txt` и по HTML-отчёту, заново
   сгенерированному из merged DB (для cross-бинов, которые текстовый xcrg-отчёт
   группирует/опускает).
2. **Все 138 нужны не в равной степени.** Пересмотр:
   - **118** — keep (структурные/логические инварианты RTL/модели; из них часть
     «structural» справедлива только при действующем контракте ISA: SMC обязан
     сопровождаться `fence.i`; часть — только в целевой CFG/harness);
   - **11** — reclassify (не design-waiver): 4 — артефакты сэмплирования модели
     (CG-04 W1/`none×*`), 3 — недопустимые по контракту конфигурации (CG-09), 4 —
     target-CFG/harness-scoped (CG-06 `×q0` 2, CG-08 `dmem×yes`, CG-11 `late×clean`);
   - **9** — drop→test: 2 — CG-13 (`other×hit`, `hit×btb_wins`, достижимы легальным
     SMC+fence.i, т.к. IBTB не флашится), 6 — CG-07 `x_bht_n_btb_n` (config-scoped,
     достижимы при BHT<BTB), 1 — CG-11 `early×trained` (RAS push до retire; нужен
     no-crt тест) — последние 7 помечены как «требует сборки/теста/запуска» (обновление
     2026-12-25: T-1 реализован/провалидирован, closes 2 bins; T-3 тест PASS, бин недостижим;
     T-4 структурно недостижим; T-2 — план; см. Addendum 2026-12-25 и `WTESTS.md`).
3. **Минимизированный список (рекомендация):** **129 исключений** (118 keep + 11
   reclassify) вместо 138 (**−9**), из них 131 — если добавить 2 структурных кандидата
   из remaining (`rvc×p1×rviun_straddle`, `steer_misfetch×halfword`). Если CG-07 и
   `early×trained` не трогать — 138 исключений с корректными классами/обоснованиями
   (reclassify 11, 2 бина CG-13 всё равно drop→test).
4. **Главные находки («сомнительные structural»):**
   - **CG-13 `other×hit` и `hit×btb_wins` — НЕ structural:** IBTB не сбрасывается на
     `fence.i` (в `i_ibtb` нет flush; BTB флашится, RAS — `ras_flush_i=0`), а
     `ibtb_hit_head` — сырое `valid & tag==`. Легальный SMC+fence.i (обучить IBTB
     косвенным `jalr` в X → заменить X на прямой taken jump → `fence.i` → выполнить X)
     даёт `class=other`, raw `ibtb_hit=1` и `prio=btb_wins` ⇒ 2 бина. Функционально
     безопасно (`ibtb_predict_vd` гейтится `ibtb_is_ind`), но бины достижимы.
     **Решение lead/owner:** либо тест `bpu_smc_ibtb_other` (drop→test), либо
     распространить flush на IBTB (как BTB; owner уже требует проверку RAS flush) —
     тогда бины снова structural (keep).
   - **CG-07 `x_bht_n_btb_n` (6) — config-scoped, не universal structural:**
     `bht_n ≤ btb_n` верно только при `bht_w ≥ btb_w` (все проверенные CFG: 1024/256,
     128/64, 4096/256, 16/16). Легальная CFG BHT16/BTB256 (или BHT128/BTB256) делает
     `bht_n > btb_n` достижимым. Config-тест может закрыть 6 бинов.
   - **CG-11 `early×trained` — обоснование неверно:** RAS push происходит на
     `head_consumed` (`ifu:1305`) **до** retire; `ever_steered` — на fetch. При crt0
     первая `call main` идёт после многих retire, поэтому не наблюдалось, но
     no-crt тест (первая инструкция на reset vector `0x200` — call) + mid-reset в окне
     head-consume→retire даст бин.
   - **CG-11 `late×clean` — обоснование усилено, keep/reclassify (SIM_EXIT-scoped):** `SIM_EXIT` по `0xF8` — это
     `0x0000006F` = `JAL x0,0` (`link.ld:24-27`), reset vector `0x200`
     (`arch_description.svh:217`). Дойти до `0xF8` из `0x200` без control transfer
     нельзя, а сам JAL на `0xF8` обучает BTB до late reset (через 8 тактов). Т.е. это
     не только «crt0»: конвенция выхода/linker+reset vector.
   - **CG-04 W1 `imem_wait×yes` и `none×*` (4 бина) — модельные артефакты:**
     в stall-сэмпле модель принудительно ставит `f4_issued=0`; `cp_outcome`
     сэмплируется только при commit/misfetch, где класс никогда не `none`.
     Reclassify, не design-waiver.
   - **CG-03 `x_class_mispred` — обоснование неточно, бины верны:** фактически
     возможно 18 комбинаций (все покрыты), а не 17; `cjr` — RVC-return, поэтому
     `cjr×return_m` (hit=292) и `cjr×indirect` (hit=2) покрыты; 32 uncovered бина
     перечислены верно и структурно невозможны.
   - **D-02 fix A:** stale-BTB путь закрыт (`bpu_smc_rvc_p1` hit=0/+0,
     `D02_FIX.md:60-61`); CG-01 `cjr×taken` остаётся waiver (был бы достижим только
     SMC без `fence.i`); CG-04 `rvc×p1×rviun_straddle` перестал быть достижимым
     легально → кандидат N-1 в waiver. `steer_misfetch×halfword` (N-2) не изменился.
     D-01 recovery дал +2 contract-бина и special `q0|h1`, но 707/962 без изменений.
5. **CG-09:** 31/34 merged (13 сборок), 3 uncovered — недопустимые конфигурации
   `(bpred=0)×{dynamic,btb,ras}=1` (контракт: requires `SCR1_BPRED_EN`), reclassify
   invalid-config; 31/31 = 100% при исключении 3. Default-run 12/34, 19 remaining —
   ограничение одной all-on сборки, закрываются тем же merged (не тесты, не waivers).
6. **CG-10:** 0 waivers, 95 remaining — **вне M2**; это scope/contract/perf, не
   exceptions: 24 — P06/P07 out-of-scope; 67 cross (54 loops..mix + 2 isa + 11 stress)
   — P09/другая CFG out-of-scope; 2 delta (`p0_5`, `gt_p5`) — contract/perf; 1
   structural (`cp_ipc.gt_1p0`); 3 stress-бина закрываются `-a`. Точная раскладка —
   `REMAINING_117.md` §5 (историческое «51+15+3» = 67 cross + `cp_workload.stress` +
   `cp_delta.p0_5`; числа не подменялись).
7. **117 remaining без новых waiver:** реально закрывается **23** бина — 19 CG-09
   (merged) + 3 CG-10 (`-a`) + 1 CG-08 `imem×yes` (вероятно, directed-тест; требует
   запуска); остальные 94 — scope/structural: 2 structural-кандидата (N-1, N-2) +
   24 P06/P07 + 65 P09-cross (67 default минус 2 stress-cross, закрываемых `-a`) +
   2 delta + 1 structural IPC.
8. **Ожидаемые adjusted numbers (при успешных тестах; «требует запуска»):**
   - Сценарий S0 (текущий, как в отчёте): full **707/824 = 85.80%**; M2 (CG-10 вне M2,
     CG-09 merged): **685/688 = 99.56%**.
   - S2 (рекомендуемый: drop 9 + N-1/N-2 + тест `imem×yes`): M2 **695/695 = 100%**;
     full при CG-09 merged и CG-10 `-a` **739/831 = 88.93%**; full default (CG-09
     12/34, CG-10 41/136) **717/831 = 86.28%**; waivers **131** (или **129**, если
     N-1/N-2 оставить remaining → M2 695/697 = 99.71%).
   - S3 (консервативный: только CG-13 drop, N-1/N-2 waiver, `imem×yes` remaining):
     M2 **687/688 = 99.85%**; full merged+`-a` **731/824 = 88.71%**.

> Все числа S2/S3 — **ожидаемые**, не получены в этой работе (RTL/тесты не менялись,
> новые тесты не добавлялись). Ниже явно указано, что требует запуска/проверки.

---

## 1. Что проверялось и как

- **Owner-решения (2026-12-21):** TP-071/F-026 profile counters — out-of-scope; P06
  (CoreMark)/P07 (Embench)/P09 (full config sweep) — out-of-scope; P09 — partial micro
  sweep в M6; D-01/OI-11 и D-02/OI-13 — Fixed/Closed; RAS flush на `fence.i` — проверено 2026-12-25: архитектурной ошибки нет (stale RAS prediction исправляется EXU; RTL не менялся); C31/OI-03 — доработка (open); waivers — отдельный пересмотренный/
  минимизированный список; код-покрытие — interim xsim, FSM/MC-DC deferred (не waiver)
  ([`owner_decisions.md`](../owner_decisions.md), [`verification_report.md`](../verification_report.md)).
- **Источники:**
  - clean report: `/tmp/fixint_cov_work/report/xcrg_func_cov_report.txt`,
    `/tmp/fixint_cov_work/report/cov_summary.txt`, `/tmp/fixint_cov_work/tests.list`
    (77 прогонов, 707/962, Score 85.8847, 2026-12-25);
  - `scr1/bpd_docs/verification_report.md` (§4.2.1, §4.2.2, §4.6.2, §5.1, §5.3),
    `scr1/tb/uvm/bp/docs/tb/bp_coverage.md` (proposed waivers / remaining / CG-09),
    `scr1/tb/uvm/bp/bp_cov_pkg.sv`, `bp_ref_pkg.sv`;
  - `scr1/bpd_docs/performance.md` (§5 CG-10), `config_matrix.md` (§3.5/§3.6),
    `owner_decisions.md`, `proposals/FIXINT.md`, `D02_FIX.md`, `SMC_FINDINGS.md`,
    `COMBINED.md`, `RECOVERY*.md`;
  - RTL: `scr1/src/core/pipeline/scr1_pipe_{ifu,btb,exu,ibtb,ras,bpred}.sv`,
    `scr1/src/includes/scr1_arch_description.svh`, `scr1_sim/tests/common/link.ld`.
- **Метод сверки (без изменения модели/тестов):**
  1. Распарсен текстовый xcrg-отчёт: `Summary` по каждому coverpoint/cross (Expected/
     Uncovered/Covered) → сумма 962/255/707, по CG совпадает с `cov_summary.txt`.
  2. Текстовый отчёт xcrg для части cross-бинов **не печатает** детальные таблицы
     (x_class_mispred, x_btb_action_class, x_class_pred, x_event_depth, x_reason_*,
     x_bht_n_btb_n, x_hit_prio и др.) и группирует бины `(a,b)×(c,d)`. Поэтому из
     merged DB (`/tmp/fixint_cov_work/merged/xsim.covdb`) заново сгенерирован
     HTML-отчёт: `/tmp/waiv_xcrg/html/grp*.html` (xcrg 2023.2, `-report_format html`).
     По нему получены точные списки uncovered-бинов (включая `*`-группы) — они
     совпали с 138+117 по каждому cross.
  3. Каждый из 138 proposed waivers сопоставлен с uncovered-бинами: **все 138
     присутствуют, hit=0; лишних/покрытых нет**.
  4. Каждый waiver проверен по RTL/модели; сомнительные обоснования выделены
     (§3). Модель/тесты не изменялись.

**Ограничение:** RTL/тесты в этой задаче не запускались; все утверждения о
достижимости — по коду RTL/модели и существующим логам/документам; новые тесты
(§7) помечены «требует запуска».

---

## 2. Аудит 138 proposed waivers: результат

### 2.1 Сверка с фактическим отчётом

| CG | Covered/Total | Uncovered | Proposed waivers | Remaining | Совпадение |
|---|---:|---:|---:|---:|---|
| 01 `cg_pred_fetch` | 63/68 | 5 | 5 | 0 | ✔ |
| 02 `cg_head_predict` | 77/92 | 15 | 15 | 0 | ✔ |
| 03 `cg_resolve_train` | 122/181 | 59 | 59 | 0 | ✔ |
| 04 `cg_steer` | 66/74 | 8 | 7 | 1 | ✔ |
| 05 `cg_ras` | 92/100 | 8 | 8 | 0 | ✔ |
| 06 `cg_redirect` | 96/122 | 26 | 25 | 1 | ✔ |
| 07 `cg_alias` | 34/40 | 6 | 6 | 0 | ✔ |
| 08 `cg_ifu_if` | 36/39 | 3 | 2 | 1 | ✔ |
| 09 `cg_config` | 12/34 | 22 | 3 | 19 | ✔ |
| 10 `cg_perf` | 41/136 | 95 | 0 | 95 | ✔ |
| 11 `cg_reset_init` | 20/25 | 5 | 5 | 0 | ✔ |
| 12 `cg_err_neg` | 13/13 | 0 | 0 | 0 | ✔ |
| 13 `cg_ibtb` | 35/38 | 3 | 3 | 0 | ✔ |
| **TOTAL** | **707/962** | **255** | **138** | **117** | ✔ |

- **Устаревших (уже покрытых) waivers: 0.** Ни один из 138 бинов не имеет hit>0.
- **Дубликатов/поглощённых бинов: 0** в смысле «два waiver на один бин»: все 138 бинов
  различны; 138 + 117 = 255.
- **Есть дублирование по root cause** (разные бины одного инварианта): `exu_target` —
  1 + 3 + 2 + 2 + 5 = 13 бинов в CG-06 (cp_reason, x_reason_prio, x_reason_align,
  x_reason_pcoff, x_reason_occ); `push_and_pop` — 6 бинов CG-05; `W2` + `steer_misfetch×
  halfword` — 3 бина (CG-04/CG-06). Это не «лишние» waivers, а группы с одним
  обоснованием — их можно консолидировать в отчётности (37 групп вместо 138 строк).
- **Часть «structural» справедлива только в рамках контракта/CFG/harness** (см. §3):
  это не отменяет keep, но должно быть явно отражено в формулировках.

### 2.2 Вердикты по CG (детали — [`WAIVERS_LIST.md`](WAIVERS_LIST.md))

| CG | Всего | keep | drop→test | reclassify | Комментарий |
|---|---:|---:|---:|---:|---|
| 01 | 5 | 5 | 0 | 0 | W-03 — contract-scoped (SMC без `fence.i` вне контракта) |
| 02 | 15 | 15 | 0 | 0 | W-05 — contract-scoped |
| 03 | 59 | 59 | 0 | 0 | W-11: уточнить текст (cjr — return) |
| 04 | 7 | 3 | 0 | 4 | 3 `none×*` + W1 — модельные артефакты (M) |
| 05 | 8 | 8 | 0 | 0 | — |
| 06 | 25 | 23 | 0 | 2 | `×q0` — target-CFG/harness |
| 07 | 6 | 0 | 6 | 0 | config-scoped (BHT<BTB); fallback keep |
| 08 | 2 | 1 | 0 | 1 | `dmem×yes` — harness/debug; `p0×yes` keep |
| 09 | 3 | 0 | 0 | 3 | invalid-config (bpred=0×{dynamic,btb,ras}=1) |
| 11 | 5 | 3 | 1 | 1 | `early×trained` — T; `late×clean` — reclassify (SIM_EXIT-scoped) |
| 13 | 3 | 1 | 2 | 0 | `other×hit`, `hit×btb_wins` — T (IBTB не флашится) |
| **Σ** | **138** | **118** | **9** | **11** | **129 исключений; 131 при +2 новых** |

---

## 3. Детальный аудит сомнительных/крупных групп

### 3.1 CG-13 (3): два бина достижимы легальным SMC+fence.i (главная находка)

- **Бины:** `x_class_hit: other×hit` (W-35), `x_hit_prio: hit×btb_wins` (W-37);
  `miss×ibtb_wins` (W-36) — действительно structural (ibtb_wins требует
  `ibtb_predict_vd` ⇒ `ibtb_hit_head=1`, `ifu:1261`).
- **Обоснование waiver:** «IBTB hit — сырое совпадение tag/idx; PC инструкций
  2-байтно выровнены, значит совпадение однозначно определяет PC; один PC не может
  быть одновременно indirect и other».
- **Почему неверно:** аргумент игнорирует SMC. `fence.i` по D-02 fix A флашит **BTB**
  (`ifu:1032`), но **IBTB не имеет flush-порта** (`ifu:1246-1263`: только
  `ibtb_upd_*`; в `scr1_pipe_ibtb.sv:44-70` нет flush), как и RAS
  (`ras_flush_i=0`, `ifu:1313`). `ibtb_hit_head = valid_q & (tag==)` — сырое
  (`ibtb:60-66`), не гейтится классом; `ibtb_predict_vd = ibtb_is_ind & ibtb_hit_head`
  (`ifu:1261`). В coverage `f13_class = ibtb_class_head(head_instr)` (по факту
  декодирования головы), `f13_hit = vif.ibtb_hit` (raw), `f13_prio`:
  `!is_ret && !is_ind && bp_any_taken ⇒ 2 (btb_wins)` (`bp_cov_pkg.sv:1060-1080`).
- **Легальный сценарий (SMC+fence.i):**
  1. Обучить IBTB: выполнить косвенный `jalr` в PC X (target T_old) → retire,
     `ibtb_upd_vd=1`, запись (X→T_old).
  2. `sw` в PC X прямую taken-ветвь/jump (например `jal`/`beq ... taken`) + `fence.i`.
     BTB флашится; IBTB-запись X остаётся.
  3. Выполнить X: class=`other`; `ibtb_hit_head=1` (raw); `bp_any_taken=1` (BTFN/static
     для прямого jump или BTB) ⇒ в head-сэмпле CG-13: `other×hit` и `hit×btb_wins`
     (prio=2). Функционально корректно: `ibtb_predict_vd=0` для `other`, цель прямого
     jump верна; mispredict нет.
- **Вердикт:** **drop→test** (T-1): новый directed `bpu_smc_ibtb_other`. Если
  lead/design owner решит флашить IBTB на `fence.i` (по аналогии с BTB; owner уже
  требует проверку RAS flush) — бины снова structural, **keep** (W-35/W-37), тест не
  нужен. **Требует теста/запуска; в этой работе не запускалось.**

### 3.2 CG-07 (6): `x_bht_n_btb_n` — config-scoped, не universal structural

- **Бины:** `n2×n1` (1), `n3_4×{n1,n2}` (2), `n5plus×{n1,n2,n3}` (3).
- **Обоснование waiver:** «сайты с тем же BHT-индексом `pc[10:1]` имеют тот же
  BTB-индекс `pc[9:2]`; BHT-индекс включает BTB-индекс ⇒ `bht_n ≤ btb_n`».
- **Проверка:** `bht_idx = (pc>>1) & mask(bht_w)`, `btb_idx = (pc>>2) & mask(btb_w)`
  (`bp_ref_pkg.sv:164-169`). Если `bht_w ≥ btb_w`, то BHT-индекс действительно
  определяет BTB-индекс ⇒ `bht_n ≤ btb_n`. Для default 1024/256 (`10≥8`), CFG-09
  128/64 (`7≥6`), CFG-11 4096/256 (`12≥8`), CFG-10 16/16 (`4≥4`) — structural.
  **Но** `SCR1_BP_BHT_SIZE` и `SCR1_BP_BTB_SIZE` — независимые параметры; легальна
  CFG BHT16/BTB256 (`4<8`) или BHT128/BTB256 (`7<8`): тогда сайты, различающиеся
  битами 5..9 PC, имеют общий BHT-индекс и разные BTB-индексы ⇒ `bht_n > btb_n`;
  бины достижимы.
- **Вердикт:** **drop→test (config)** (T-2): одна сборка BHT16/BTB256 + directed
  alias-тест с сайтами, различающимися только битами 5..9 PC (для `n5plus×n1/n2/n3`
  нужны 5+ сайтов в 2–3 BTB-индексах); существующие `bpu_alias_deep/mix/loop` имеют
  сайты, кратные 0x800/0x400, т.е. с одинаковым BTB-индексом — ими 6 бинов не
  закрыть. **Требует сборки/теста/запуска.** Fallback: reclassify как config-scoped
  (P09 out-of-scope), keep. **Замечание:** если owner не готов на новую CFG — это
  остаётся waive-кандидатом, но с честной пометкой «structural only for bht_w≥btb_w».

### 3.3 CG-11 (5): `early×trained`, `late×clean`, `early×steered`, `por×*`

- **W-33 `early×trained` (1) — обоснование неверно.** Waiver утверждает: «до retire
  инструкций BTB/BHT/RAS не обучены, `ever_steered=0` ⇒ clean». Но `ras_push` идёт на
  `bp_instr_consumed` (head-consume), **до** retire (`ifu:1305`), а `ever_steered`
  выставляется на fetch (`bp_cov_pkg.sv:808`). BHT/BTB действительно обучаются только
  на retire (`exu:944`), поэтому `trained` до retire возможен только через RAS.
  При текущем crt0 первая `call main` — после ~40 retired-инструкций, поэтому не
  наблюдалось. Кастомный no-crt тест (первая инструкция на reset vector `0x200` —
  `call`) + `+MID_RESET_AT_CYCLE` в окне между head-consume и retire даст
  `state_before=trained` при `n_instret=0` (`bp_cov_pkg.sv:602-609, 730-735`).
  **Вердикт:** **drop→test** (T-3) или reclassify как harness/crt0-scoped с исправленным
  обоснованием. **2026-12-25:** тест `bpu_ras_early_trained` реализован и PASS, но бин
  `early×trained` недостижим (reset hook только posedge; модель RAS обновляется после
  posedge+1ns; N≤10→early×clean, N≥11→mid×trained) → оставить W-33 waiver с исправленным
  rationale; см. Addendum 2026-12-25 и `WTESTS.md`.
- **W-34 `late×clean` (1) — reclassify (SIM_EXIT/harness-scoped), keep as exclusion; обоснование усилено.** `late` требует `prog_done`
  (retire PC `0xF8`). `link.ld:24-27`: по `0xF8` — `LONG(0x6F)` = `JAL x0,0` (self-loop),
  reset vector = `0x200` (`arch_description.svh:217`). Чтобы попасть на `0xF8` из
  `0x200`, нужен control transfer (обучает BTB/IBTB), а сам JAL на `0xF8` при retire
  обучает BTB (`exu:940-944`) до late reset (через 8 тактов). Поэтому `clean` при
  `late` невозможен даже для произвольной программы без crt0 — только при смене
  конвенции SIM_EXIT/linker или сбросе в том же такте. **reclassify (keep as exclusion)**; в `WAIVERS_LIST`
  помечен как S-CFG (SIM_EXIT/harness-scoped).
- **W-32 `early×steered` (1) — structural:** после reset BTB пуст (`btb:68-74`);
  `ever_steered` требует `steer_issue` на fetch, а он требует обученного BTB; обучение
  только на retire ⇒ при `n_instret==0` невозможно. **keep.**
- **W-31 `por×{mid,late}` (2) — structural:** `por` — первый reset (time 0),
  `n_instret=0` ⇒ stage=early. **keep.**
- **D-01/D-02:** D-01/D-02 fixed + recovery: легальный `bpu_steer_rvc_misfetch`
  восстановил 2 contract-бина (CG-02 `cond_rvc|steer_misfetch`, CG-06
  `steer_misfetch×p2`), special `bpu_overlap_rvi_imemwait0` дал CG-04 `q0|h1`
  (hit=5); итог — 707/962, 138/117, adjusted 85.80% **без изменений** (новых/снятых
  waivers нет; recovery-бины не входят в 138/117). D-02 fix A: `bpu_smc_rvc_p1`
  hit=0/+0, selective 707/962; `cjr×taken` (CG-01) hit=0 — остаётся proposed waiver
  (S-K); `rvc×p1×rviun_straddle` (remaining) → N-1 кандидат в waiver;
  `steer_misfetch×halfword` и `imem×yes` без изменений.

### 3.4 CG-04 (7): W1/`none×*` — модельные артефакты; W2 — structural

- **W-13 `none×*` (3):** `cp_outcome` сэмплируется только при `bp_steer_commit/
  misfetch` (`bp_cov_pkg.sv:1085-1102`) и `pc_new_req_i2` (abort, `:1109-1117`); в
  commit/misfetch `f4_class` = 0/1/2 (btb_safe/rviun_straddle/rvclo_low), в abort —
  сохранённый `sp.cls` (тоже 0/1/2). `none` (3) не присваивается ⇒ bin невыставим
  моделью. **reclassify (M).**
- **W-15 `imem_wait×yes` (W1):** в stall-сэмпле `f4_issued=0` принудительно
  (`bp_cov_pkg.sv:865-879`), `f4_stall=1` только там; ⇒ `(imem_wait, issued=yes)`
  невыставимо моделью. RTL-инвариант также верен: `btb_steer_req`/`btb_straddle_arm`
  гейтируются `imem_handshake_done` (`ifu:1063-1082`), `imem_wait = req & ~ack`
  (`ifu:657`). **reclassify (M; RTL-инвариант подтверждает).**
- **W-14 `rvi×p0×rvclo_low` (1):** structural при контракте (S-K): BTB per-word,
  `rvclo` — только RVC-low (`exu:952`), что несовместимо с RVI-low в том же слове;
  SMC без `fence.i` вне контракта. **keep.**
- **W-16 W2 `{rviun_straddle,rvclo_low}×misfetch` (2):** structural; для обоих классов
  stored `bht_index=pc[10:1]` равен head-index; нужна смена BHT между fetch и
  head-consume; SMC не снимает при действующем контракте SMC+fence.i (вне-контрактный SMC без fence.i снимает — см. BINS2/Addendum 4; `SMC_FINDINGS.md:47-49`). **keep.**
- **Тест-условия:** `bpu_smc_misfetch_half` PASS, но `bp_steer_hit=0`; эмпирика merged
  72/77: misfetch=0 для обоих классов.

### 3.5 CG-06 (25): `exu_target` — 13 бинов, `×q0` — 2 бина (target-CFG)

- **`exu_target` (W-20, W-21, W-22, W-24, W-25; 13 бинов):** `reason=exu_target`
  требует `exu_redirect & mispredict & jump & !sum2`; для прямого jump цель `PC+imm`
  верна ⇒ `bp_mispredict=0`. `x_reason_prio`/`x_reason_pcoff`/`x_reason_occ`/`x_reason_
  align` для `exu_target` следуют из этого же; `only_bpu` для exu-причин и
  `only_exu/exu_and_bpu` для `pred_head_taken/steer_misfetch` — из ветвления
  `exu_red`/`!exu_red` (`bp_cov_pkg.sv:899-921`). **keep.**
- **W-23 `trap×halfword` (1):** mtvec word-aligned (`mtvec.base[5:0]=0`), цель trap
  word-aligned. **keep.**
- **W-26 `(pred_head_taken,steer_misfetch)×q0` (2):** в `CFG_RV32IMC_MAX`
  (`SCR1_NO_DEC_STAGE` не определён, `arch_description.svh:70-85`) else-ветка IFU
  выдаёт `ifu2idu_vd_o` только при `~q_is_empty` (`ifu:899-915`) ⇒ `q_ocpd_h≥1` ⇒
  `q_occ≥1`; debug-путь `hdu2ifu_pbuf_fetch_i` в harness не активен. В CFG с
  `SCR1_NO_DEC_STAGE` bypass-путь (`ifu:840-858`) теоретически может дать `q0`.
  **keep / reclassify** (target-CFG + debug-idle scoped). **Не structural universal.**

### 3.6 CG-08 (2): `imem×yes` — не доказан; `dmem×yes` — harness

- **W-29 `dmem×yes` (1):** `dmem_wait=1 ⇒ lsu_rdy=0 ⇒ exu_rdy=0 ⇒ head_consumed=0 ⇒
  bp_redirect_req=0, exu_redirect=0`; `q_flush_req` остаётся только `stop_fetch =
  wfi_run2halt` (`top:305`), но WFI в EXU не совмещает dmem-запрос; debug/TDU idle.
  **keep / reclassify** (harness/debug scoped).
- **W-28 `p0×yes` (1):** `f8_cross = !head_rvc && head_pc[1]`, при `p0` cross=0.
  **keep.**
- **`imem×yes` (remaining, §4 REMAINING_117.md):** не waiver; см. §6/§7 — вероятно
  достижим directed-тестом (redirect-терм `ifu:775-776`, `q_flush_req` `ifu:489`),
  требует запуска.

### 3.7 CG-01/02/03/05: structural, но часть — contract-scoped

- **Contract-scoped (S-K):** CG-01 W-03 `(jalr,cjr,cjalr)×taken`, CG-02 W-05
  `(jalr,cjr,cjalr)×(steer_commit,steer_misfetch)`, CG-04 W-14 `rvi×p0×rvclo_low`.
  Все они опираются на «косвенные не аллоцируют BTB / BTB per-word».
  При легальном SMC+fence.i BTB флашится (`ifu:1032`), путь закрыт. При SMC **без**
  `fence.i` (вне контракта ISA) stale BTB мог бы дать часть из них (как это было с
  `cjr×taken`/`rvc×p1×rviun_straddle` в `bpu_smc_rvc_p1` до D-02). Это не повод
  менять вердикт, но обоснование должно явно говорить «при контракте SMC+fence.i».
- **CG-03 W-11:** текст обоснования исправить (cjr — RVC-return); перечень 32
  uncovered бинов верен (см. `WAIVERS_LIST.md` W-11).
- **CG-05:** `push_and_pop` и `pop×d0` — structural; `wrong_path_update.yes` —
  structural по гейту `~exu2ifu_pc_new_req_i` и порядку remove-before-wrong-path;
  `bpu_wrong_path_ras` подтверждает. **keep.**
- **CG-09 W-30:** invalid-config, см. §4.
- **CG-02 W-04/W-06/W-07, CG-01 W-01/W-02:** structural без оговорок.

### 3.8 CG-04 W2 / CG-06 `steer_misfetch×halfword` — один root cause

Оба опираются на то, что для `rvclo_low` (RVC-low) и `rviun_straddle` (RVI-odd) stored
`bht_index=pc[10:1]` совпадает с head-index, а для misfetch нужна смена BHT между
fetch и head-consume. Рекомендуется в отчётности объединить W-16 (2 бина) и N-2
(1 бин) в одну группу «misfetch barrier (stored/head BHT index)» — 3 бина, одно
доказательство. **Поправка BINS2 (Addendum 4):** формулировка «SMC не снимает барьер»
верна только **при контракте** (SMC+fence.i, BTB флашится); SMC **без** `fence.i`
снимает барьер через stale BTB-запись `is_cond=0` (jump), обученную до подмены кода, при
invalid BHT — диагностика `bpu_smc_misfetch_half` даёт `steer_misfetch×halfword` hit=1
(с `fence.i` hit=0). Вердикт W-16 **keep** (structural in-contract) и N-2 в
waiver сохраняется, но rationale для обоих должно явно говорить «при контракте
SMC+fence.i»; см. [`BINS2.md`](BINS2.md) и Addendum 4.

---

## 4. CG-09 (`cg_config`): 31/34 merged, 3 invalid-config waivers

- **Default-run (77 прогонов, all-on):** 12/34 = 35.3%, 19 remaining — ограничение
  одной сборки (5 off-CP + 8 size/queue/ras + 6 cross `(0,0)/(1,0)`; точный список —
  `REMAINING_117.md` §4).
- **M6 config-matrix merged (13 сборок: 6 all-on + off CFG-02..08):** **31/34 =
  91.2%**, 0 достижимых remaining (`config_matrix.md` §3.6, `bp_coverage.md`
  §CG-09); для M2 по CG-09 использовать merged (report §4.2.1).
- **3 uncovered = proposed waivers:** `(bpred=0)×{dynamic,btb,ras}=1` — по контракту
  `SCR1_BP_DYNAMIC`/`SCR1_BP_BTB`/`SCR1_BP_RAS_EN` требуют `SCR1_BPRED_EN`
  (`arch_description.svh:159-197`); compile-time enforcement отсутствует, но валидное
  пространство конфигураций (37 combos CFG-15) таких сборок не содержит.
- **Вердикт:** **reclassify → invalid-config** (не design-waiver). При исключении 3
  бинов: **31/31 = 100%**; merged уже даёт 31/34 = 91.2% raw. **Новых тестов/waivers
  не нужно.** «CFG-12 queue-2 waiver pending» в report §5.5 — это **performance**
  limitation (S3, `p05_lfsr +14.61%` vs CFG-02; `config_matrix.md` §3.5), не coverage
  waiver; в 138 не входит, решение отдельно.

---

## 5. CG-10 (`cg_perf`): 0 waivers, 95 remaining — scope/contract/perf, не exceptions

CG-10 **вне M2** (M5/perf; `bp_coverage.md:594`, report §4.2.1: «CG-10 30.1% (M5)»;
«Полная закрытость CG-10 не достигалась и в M2 не требуется»). Точная раскладка —
`REMAINING_117.md` §5; сводно:

| Категория | Кол-во | Статус |
|---|---:|---|
| P06/P07 out-of-scope (coremark/embench) | 24 | scope (owner 2026-12-21), не waiver и не тест |
| P09/другая CFG (per-workload cross: loops..mix 54 + isa 2 + stress 11 default) | 67 (65 с `-a`) | P09 out-of-scope; частично возможен CFG-sweep (не требуется) |
| Stress, закрывается `-a` (`wl_stress`) | 3 | drop→test/run: включить `-a` → +3 бина, 710/962, 44/136, Score 86.0599 |
| Performance-contract delta (`cp_delta.p0_5`, `gt_p5`) | 2 | `gt_p5` запрещён §8.5 (>+0.5% регрессия); `p0_5` не наблюдался; при желании — out-of-scope/contract |
| Structural IPC (`cp_ipc.gt_1p0`) | 1 | single-issue IPC≤1 ⇒ structurally unreachable (exclusion) |
| **TOTAL** | **95** (92 с `-a`) | **0 waivers** |

- **Историческое разбиение** `performance.md` §5: `24 out-of-scope + 2 structural
  (ipc.gt_1p0, delta.gt_p5) + 51 per-workload cross + 15 off-baseline + 3 stress = 95`.
  Точная clean-раскладка: 24 + 2 + [67 cross + `cp_workload.stress` + `cp_delta.p0_5`]
  = 95. Т.е. «51+15+3» = 67 cross + `cp_workload.stress` + `cp_delta.p0_5`; «15
  off-baseline» — исторические off-прогоны (off-union не перезапускался). Числа
  clean-отчёта не подменялись.
- **Вывод:** CG-10 не требует 95 waivers; для M2 — 0. Для «полного 962» остается
  24 out-of-scope + 67 P09-cross + 3 contract/structural + 3 stress (`-a` закрывает).
  Если owner захочет отдельный scope-список CG-10 — это out-of-scope/P09 + 1
  structural IPC, а не 95 исключений.

---

## 6. Ожидаемые числа при пересмотренном списке

Обозначения: **M2** — домен CG-01..09,11..13 с CG-09 merged (31/34) и CG-10 вне M2:
total 826 = 707−41 + (31−12) = 826; covered 685; waivers 138; remaining 3
(`rvc×p1×rviun_straddle`, `steer_misfetch×halfword`, `imem×yes`).

### 6.1 Сценарии (expected; тесты/запуски не выполнялись)

| Сценарий | Что сделано | Waivers | Covered (M2) | Remaining (M2) | M2 adjusted | Full merged, CG-10 default (41) | Full merged + `-a` (44) | Full default-run 77 (CG-09 12, CG-10 41) |
|---|---|---:|---:|---:|---|---|---|---|
| **S0** текущий | 138 proposed (как в отчёте) | 138 | 685 | 3 | **685/688 = 99.56%** | 726/824 = 88.11% | 729/824 = 88.47% | **707/824 = 85.80%** |
| **S3** консервативный | drop CG-13 (2) + N-1/N-2 (2) | 138 | 687 | 1 (imem) | **687/688 = 99.85%** | 728/824 = 88.35% | **731/824 = 88.71%** | 709/824 = 86.04% |
| **S3′** | то же, но N-1/N-2 не waiver, а remaining | 136 | 687 | 3 (rvc, steer, imem) | **687/690 = 99.57%** | 728/826 = 88.14% | 731/826 = 88.50% | 709/826 = 85.84% |
| **S2** рекомендуемый | drop 9 (CG-13 2, CG-07 6, `early×trained` 1) + N-1/N-2 (2) + тест `imem×yes` | **131** | 695 | 0 | **695/695 = 100%** | 736/831 = 88.57% | **739/831 = 88.93%** | 717/831 = 86.28% |
| **S2′** | S2 без N-1/N-2 (remaining) | **129** | 695 | 2 (rvc, steer) | **695/697 = 99.71%** | 736/833 = 88.36% | 739/833 = 88.72% | 717/833 = 86.07% |
| **S2″** | S2, но `imem×yes` не закрыт (remaining) | 131 | 694 | 1 | 694/695 = 99.86% | 735/831 = 88.45% | 738/831 = 88.81% | 716/831 = 86.16% |

> В таблице: S0 full default-run — 707/824 = 85.80% (как в отчёте). S0 full merged:
> covered 707−12+31=726, waivers 138, remaining 98 → 726/824 = 88.11%; S0 merged+`-a`:
> covered 729, remaining 95 → 729/824 = 88.47%.
> S2 full default-run: covered 717 = 707 + 9 (drops) + 1 (`imem`), waivers 131,
> remaining 114 = CG-09 19 + CG-10 95 (CG-04/06/08 — 0: N-1/N-2 в waivers, `imem`
> покрыт) → 717/831 = 86.28%. S2 full merged: covered 736, remaining 95 → 88.57%;
> merged+`-a`: covered 739, remaining 92 (CG-10) → 88.93%.

### 6.2 Per-CG adjusted (S2: drop 9 + N-1/N-2 + `imem` test; CG-09 merged)

| CG | Covered | Excluded (waivers/reclass) | Adjusted | M2-цель ≥95% |
|---|---:|---:|---:|---|
| 01 `cg_pred_fetch` | 63 | 5 | **63/63 = 100%** | ✔ |
| 02 `cg_head_predict` | 77 | 15 | **77/77 = 100%** | ✔ |
| 03 `cg_resolve_train` | 122 | 59 | **122/122 = 100%** | ✔ |
| 04 `cg_steer` | 66 | 8 (7 + N-1) | **66/66 = 100%** | ✔ |
| 05 `cg_ras` | 92 | 8 | **92/92 = 100%** | ✔ |
| 06 `cg_redirect` | 96 | 26 (25 + N-2) | **96/96 = 100%** | ✔ |
| 07 `cg_alias` | 40 | 0 (6 drop→test) | **40/40 = 100%** | ✔ |
| 08 `cg_ifu_if` | 37 | 2 | **37/37 = 100%** | ✔ (вне M2) |
| 09 `cg_config` | 31 | 3 | **31/31 = 100%** | ✔ (merged) |
| 11 `cg_reset_init` | 21 | 4 | **21/21 = 100%** | ✔ |
| 12 `cg_err_neg` | 13 | 0 | **13/13 = 100%** | ✔ |
| 13 `cg_ibtb` | 37 | 1 | **37/37 = 100%** | ✔ |
| **M2 Σ (без CG-10)** | **695** | **131** | **695/695 = 100%** | **✔** |
| 10 `cg_perf` (M5, вне M2) | 41 (44 с `-a`) | 0 | 41/136 = 30.1% (44/136 = 32.4%) | вне M2 |

> В S2′ (без N-1/N-2) CG-04 = 66/67 = 98.5%, CG-06 = 96/97 = 99.0%, M2 = 695/697 =
> 99.71% (CG-08 37/37; CG-09 31/31). В S3 (без CG-07/early drop): CG-07 = 34/34 =
> 100% (6 waivers), CG-11 = 20/20 = 100% (5 waivers; `early×trained` в waivers) —
> adjusted не меняется, меняется только число waivers (138 vs 131).

**Вывод по числам:** при принятии пересмотренного списка и выполнении 2–4 тестов
M2 (CG-01..09,11..13) выходит на **100% adjusted** (695/695) при **131** исключении;
без новых waiver (N-1/N-2 остаются remaining) — **99.71%** при **129** исключениях.
Full-962 (с CG-10) — **88.93%** при CG-09 merged и `-a` (или 86.28% в default-run
77). Все эти числа — **ожидаемые**; S2 требует тестов T-1..T-4; фактически 2026-12-25 реализованы и
провалидированы в изоляции T-1 (closes 2 bins, 709/962 на 64-test run) и T-3 (тест PASS,
бин `early×trained` недостижим); T-4 структурно недостижим; T-2 — план/config-scoped (см.
Addendum 2026-12-25 (WTESTS)); в baseline не интегрированы (baseline 62/77, 707/962,
138/117).

---

## 7. Что добавить / что требует проверки

| ID | Действие | Закрывает | Эффект | Статус |
|---|---|---|---|---|
| T-1 | `bpu_smc_ibtb_other`: train IBTB (indirect `jalr` at X) → patch X to direct taken jump/branch + `fence.i` → execute X | CG-13 `other×hit`, `hit×btb_wins` (2) | −2 waiver, +2 covered | **2026-12-25: реализован/провалидирован (`WTESTS.md`; closes 2 bins, 64-test run 709/962); в baseline не интегрирован**; зависит от решения «флашить ли IBTB на fence.i» (тест или flush) |
| T-2 | CFG BHT16/BTB256 + directed alias-тест (сайты с общим BHT-индексом и разными BTB-индексами) | CG-07 `n2×n1`, `n3_4×{n1,n2}`, `n5plus×{n1,n2,n3}` (6) | −6 waiver, +6 covered | **план (config-scoped); не реализован** (2026-12-25); fallback keep/reclassify |
| T-3 | no-crt тест: первая инструкция на `0x200` — `call`; `+MID_RESET_AT_CYCLE` в окно head-consume→retire | CG-11 `early×trained` (1) | −1 waiver, +1 covered | **2026-12-25: тест `bpu_ras_early_trained` PASS, но бин недостижим** (reset/model edge timing; W-33 waiver с исправленным rationale; не интегрирован) |
| T-4 | directed `imem×yes`: long EXU op (DIV/load+`+DMEM_STALL`) держит q=8 до redirect + `+IMEM_STALL` | CG-08 `imem×yes` (1) | +1 covered, remaining→0 | **2026-12-25: структурно недостижим** (`imem_wait`→`~ack`, `ack=~req_fifo_full`; q=8 redirect → FIFO пуст → ack=1; `imem_wait=1`→q≤7; N-3 waiver rationale) |
| T-5 | включить `-a` (`wl_stress`) в default-регламент | CG-10 stress (3) | +3 covered, 710/962, 44/136 | существующий прогон; в clean 77 не перезапускался |
| — | CG-09: использовать merged 31/34 для M2 | 19 remaining default-run | 31/31=100% | уже выполнено (13 сборок) |
| — | N-1/N-2: reclassify remaining→waiver | CG-04 `rvc×p1×rviun_straddle`, CG-06 `steer_misfetch×halfword` | 2 бина в excluded; baseline 136/117/85.84% → при approval N-1+N-2 138/115/86.04%, +N-3 139/114/86.15% | **BINS2 (`0b76537`)**: доказательства in-contract; вне-контрактные SMC-без-fence.i диагностики hit=2 (N-1), hit=1 (N-2); рекомендация reclassify; **решение lead/owner, не утверждено** |

**Риски/оговорки:**
- T-1: если IBTB начнут флашить на `fence.i` (или иным образом сбрасывать stale
  записи) — бины CG-13 снова structural, waiver остаётся; тест станет не нужен.
  Решение по IBTB flush логично принять вместе с проверкой RAS flush (owner 2026-12-21,
  open; `COMBINED.md:75`: «I-BTB/RAS не сбрасываются»).
- T-2: требует новой CFG-сборки (BHT16/BTB256). Это не полный P09; но если owner
  считает любые новые CFG вне scope — оставить waivers с пометкой config-scoped.
  **2026-12-25:** не реализовано — план (см. Addendum).
- T-3: **2026-12-25:** тест `bpu_ras_early_trained` (no-crt) реализован и PASS, но бин
  `early×trained` недостижим (reset hook только posedge; модель RAS обновляется после
  posedge+1ns: N≤10→`early×clean`, N≥11→`mid×trained`) — оставить W-33 waiver с
  исправленным rationale (reclassify harness/crt0-scoped; тест опционален).
- T-4: **2026-12-25:** структурно недостижим (`imem_wait=1` требует `~imem_req_ack`, а
  `ack=~req_fifo_full`; при `q=8` redirect FIFO пуст → `ack=1`; `imem_wait=1`→`q≤7`) —
  рекомендуется N-3 waiver с этим RTL-rationale (не remaining; см. Addendum).
- **N-1/N-2** — structural только при действующем контракте (SMC+fence.i); SMC без
  `fence.i` вне контракта. Рекомендуется добавить в waiver list с этой оговоркой
  (или оставить remaining и принять 99.7% adjusted).
- **CG-10** — не waiver; сокращение 95 remaining до «0» возможно только scope-решением
  (P06/P07/P09 out-of-scope) + `-a` + 1 structural IPC; это отдельный документ, не
  95 waivers.
- **Кодовое покрытие (§5.3):** не входит в 138; xsim interim flow (`--cc_type sbct`)
  реализован и прогнан 2026-12-25 (77/77, `-a` 78/78; `proposals/XSIM_COV.md`); FSM/MC-DC deferred (не waiver); тесты на закрытие пробелов ещё не добавлялись. Для toggle (BPU 50.16, IFU 74.73,
  EXU 76.83, scope 64.99) «добить тесты» реалистично только новыми
  stimulus/instruction-mix; новых code-coverage exclusions в этой работе не
  предлагается.

---

## 8. Артефакты, apply-check, waivers.patch

- [`WAIVERS_REVIEW.md`](WAIVERS_REVIEW.md) — этот документ.
- [`WAIVERS_LIST.md`](WAIVERS_LIST.md) — полный перечень 138 + N-1..N-3.
- [`REMAINING_117.md`](REMAINING_117.md) — раскладка 117 remaining, CG-09/CG-10, тесты.
- `waivers.patch` — diff от `f4f4864` (только новые файлы в корне; RTL/тесты/доки не
  изменялись). Apply-check на чистом `f4f4864`: см. сообщение/лог `git apply --check`
  (выполнено на распакованном `f4f4864` в `/tmp/waiv_applycheck`, без worktree).
- Логи/выгрузки: `/tmp/waiv_xcrg/` (HTML-отчёт xcrg), `/tmp/waiv_uncovered*`,
  `/tmp/waiv_summ.json`; исходные логи clean-regression — `/tmp/fixint_cov_work/`.

**Что НЕ делалось (исходный обзор 2026-12-25):** RTL/тесты/модель покрытия не менялись;
новые тесты не добавлялись и не запускались; коммитов/push нет; другие worktree не
трогались; `/home/toast/pvo_scr1` не трогался. **Обновление 2026-12-25:** по итогам обзора
реализованы и провалидированы тесты T-1 (`bpu_smc_ibtb_other`) и T-3
(`bpu_ras_early_trained`), T-2/T-4 — план/структурный анализ; подробности — Addendum и
`WTESTS.md`; в baseline тесты не интегрированы (62/77, 707/962, 138/117).

---

## 9. Ссылки на источники

- [`scr1/bpd_docs/verification_report.md`](../verification_report.md) —
  §4.2.1 (таблица CG/waivers), §4.2.2 SVA, §4.6.2 CG-09, §5.1 D-01/D-02, §5.3
  code coverage, §5.5 waivers.
- [`scr1/tb/uvm/bp/docs/tb/bp_coverage.md`](../../tb/uvm/bp/docs/tb/bp_coverage.md) —
  «Proposed waivers» (строки ~333–377), «Remaining» (~378–392), CG-09 config-matrix
  (~500–545), ограничения (~575–596).
- [`scr1/tb/uvm/bp/bp_cov_pkg.sv`](../../tb/uvm/bp/bp_cov_pkg.sv) — CG-01..13,
  sampling (CG-04 stall/outcome: 865–879, 1085–1117; CG-13: 1060–1082; CG-07:
  1205–1225; CG-11: 602–609, 730–735).
- [`scr1/bpd_docs/performance.md`](../performance.md) §5 (CG-10);
  [`scr1/bpd_docs/config_matrix.md`](../config_matrix.md) §3.5/§3.6;
  [`scr1/bpd_docs/owner_decisions.md`](../owner_decisions.md) (Q8/Q9/Q10,
  2026-12-21); [`scr1/bpd_docs/verification_plan.md`](../verification_plan.md)
  §CG-08/§12.1.
- [`scr1/bpd_docs/proposals/FIXINT.md`](FIXINT.md),
  [`D02_FIX.md`](D02_FIX.md) (60–61), [`SMC_FINDINGS.md`](SMC_FINDINGS.md)
  (41–50), [`COMBINED.md`](COMBINED.md) (75), `RECOVERY*.md`.
- RTL: [`scr1/src/core/pipeline/scr1_pipe_ifu.sv`](../../src/core/pipeline/scr1_pipe_ifu.sv)
  (489, 657, 775–781, 899–915, 1032, 1067–1090, 1120–1150, 1246–1263, 1305–1313),
  [`scr1_pipe_btb.sv`](../../src/core/pipeline/scr1_pipe_btb.sv) (50–100),
  [`scr1_pipe_exu.sv`](../../src/core/pipeline/scr1_pipe_exu.sv) (829–850, 940–960),
  [`scr1_pipe_ibtb.sv`](../../src/core/pipeline/scr1_pipe_ibtb.sv) (44–70),
  [`scr1_pipe_ras.sv`](../../src/core/pipeline/scr1_pipe_ras.sv),
  [`scr1_arch_description.svh`](../../src/includes/scr1_arch_description.svh) (70–85,
  159–197, 217), [`link.ld`](../../sim/tests/common/link.ld) (24–27).
- Clean report: `/tmp/fixint_cov_work/report/xcrg_func_cov_report.txt`,
  `/tmp/fixint_cov_work/report/cov_summary.txt`, `/tmp/fixint_cov_work/tests.list`;
  HTML: `/tmp/waiv_xcrg/html/grp*.html`.


---

## Addendum 2026-12-25 — WTESTS (T-1/T-3/T-4) evidence (pre-integration input, historical)

> Ниже — evidence до интеграции (baseline 62/77). Актуальный результат после интеграции
> в `171a073` — в Addendum 2 в конце файла: T-1/T-3 в baseline, 69/87, 709/962, 136/117.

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


---

## Addendum 2 — 2026-12-25: baseline `171a073` (C31F + WTESTS integrated)

- **Интеграция:** `171a073` (2026-12-25): C31F (5 IRQ/WFI/reset tests + 4 ISS/TB файла,
  `mtime`/IPIC-16 модель) и WTESTS (T-1 `bpu_smc_ibtb_other`, T-3
  `bpu_ras_early_trained` + special `_mid`; `run_cov.sh`) в baseline; `run_xsim_codecov.sh`
  список синхронизирован. **69 BPU tests, 87 core runs** (62 plain + 25 special);
  RTL unchanged == `bpd@7781aa6`.
- **Clean regression:** L2 **69/69**; imem **414/414** (6×69; первый битый лог
  `sweep_imem.log` — артефакт 6×6/гонки, не использовать; clean rerun PASS); dmem
  **414/414**; ISA **56/56**; core **87/87**; X4 L1 **130/0**, core **76/76**;
  CFG matrix **52/52**; CG-09 **13/13 → 31/34**.
- **Default coverage (87 runs):** **709/962 = 73.70%**, xcrg Score **86.1011**;
  CG-13 `cg_ibtb` **37/38** (`x_class_hit` 10/10 incl. `other×hit` hit=1; `x_hit_prio`
  7/8 incl. `hit×btb_wins` hit=1; only `miss×ibtb_wins` W-36 remains).
- **Waivers:** **136 proposed / 117 remaining** (253 uncovered); adjusted
  **709/826 = 85.84%**. **W-35/W-37: COVERED / REMOVED from proposed** (T-1 integrated,
  hit=1). **W-33: keep** с исправленным rationale (T-3 PASS, bin unreachable due
  TB/model edge timing). **N-3 (`imem×yes`): candidate** (T-4, structurally unreachable);
  proposed 137 / remaining 116 / adjusted **85.94%** — **optional, not approved**.
  **T-2 (CG-07, 6): config-scoped plan** (BHT16/BTB256), not implemented; remains proposed.
  Waivers and CG-09 3 cross **not approved**.
- **`-a` equivalent** (87 + `wl_stress`): **712/962 = 74.01%**, Score **86.2763**,
  CG-10 **44/136**, remaining **114**, adjusted **86.20%**.
- **T-1/T-3/T-4 status:** T-1 **integrated/validated** (in baseline 69/87; closes
  W-35/W-37); T-3 **integrated/validated** (test PASS, bin unreachable → W-33 keep);
  T-4 **structural** (N-3 candidate, not approved); T-2 **plan**.
- **Not approved:** all 136 proposed waivers, N-3 (137), CG-09 3 cross. §0–§9 above
  describe the historical 77-run baseline (707/962, 138/117, 85.80%) and are not
  rewritten; current numbers are in this addendum and the top block.

---

## Addendum 3 — 2026-12-25: baseline `71a681a` (COVLINE + COVTOG integrated; functional bins unchanged)

- **Baseline:** `71a681a`; **83 BPU tests / 101 core runs** (71 plain + 30 special);
  RTL unchanged == `bpd@7781aa6`. Clean regression: L2 **83/83**, imem **498/498**,
  dmem **498/498**, ISA **56/56**, core **101/101**; Verilator codecov **139/139**;
  xsim codecov **101/101** (890 s); X4 L1 **130/0**, core **90/90**; CFG **52/52**
  (273 s); CG-09 **13/13 → 31/34**.
- **Functional coverage unchanged:** merged **709/962 = 73.70%**, xcrg Score
  **86.1011**; uncovered **253** = **136 proposed + 117 remaining**; adjusted
  **709/826 = 85.84%**. Comparison of uncovered bins before/after
  (`/tmp/int4_logs/cov_diff.txt`) gives **0 closed / 0 new bins**; per-CG uncovered rows
  identical. **W-35/W-37 remain covered** (hit=1, removed from proposed); **W-33** keep
  corrected rationale; **W-36** keep structural; **N-3** candidate not approved
  (137/116/85.94%); **T-2** config-scoped plan; N-1/N-2 remain remaining.
- **Why the new tests add no functional bins:** `cg_err_neg` is already **13/13**
  (TDU/illegal-CSR/access-fault/uftrap classes); the coverage model `bp_cov_pkg` has no
  separate bins for TDU triggers, access faults (`mcause=1/5/7`), WFI-halt or toggle
  patterns; the new COVLINE tests close **code-coverage** points only, and COVTOG tests
  are toggle-oriented. Hence no waiver arithmetic change.
- **`-a` equivalent** (101 + `wl_stress`): **712/962 = 74.01%**, Score **86.2763**,
  CG-10 **44/136**, remaining **114**, adjusted **86.20%** — also unchanged.
- **Not approved:** all 136 proposed waivers, N-3 (137), CG-09 3 cross. Historical
  77-run 138/117 text above is retained and not rewritten.

---

## Addendum 4 — 2026-12-25: BINS2 (`0b76537`) — N-1/N-2 structural proof, out-of-contract diagnostics, rationale correction

- **Baseline unchanged:** `0b76537` (COV2 integrated in `6e5aba7`); **83 BPU tests / 101
  core runs**; RTL, TB, tests and the coverage model were not changed by BINS2. Functional
  coverage: **709/962 = 73.70%**, Score **86.1011**, **136 proposed / 117 remaining**,
  adjusted **709/826 = 85.84%**. BINS2 adds only analysis and 5 diagnostic `.S/.ld` files
  under `scr1/bpd_docs/proposals/bins2_diag/` (not in `scr1/sim/tests/bpu`, baseline 83/101
  unchanged; `bins2.patch` apply-check on `22a7325` OK).
- **N-1 (`CG-04 rvc×p1×rviun_straddle`) — structural in-contract:** a `rviun_straddle` BTB
  record is trained by an RVI branch in the high half (`pc[1]=1, rvc=0`; safe=0, rvclo=0),
  so the word has `w0[17:16]==11`; `fetch_decode` for `rvc=1` with `off[1]=1` requires the
  high half of the **same word** to be an RVC instruction (`w0[17:16]!=11`) — direct
  contradiction (BTB key is the word; `pc[1]` is not in the key). The outcome path requires
  `q_head_is_rvi` (`f4_rvc=0`), and the abort path copies `rvc/pc1` only from the issue
  sample. The only way to reach class=`rviun_straddle` with `rvc=1, p1=1` is a **stale
  BTB** (SMC changing RVI→RVC without `fence.i`); the contract requires `fence.i`, and
  D-02 fix A flushes BTB on `fence.i`. **Evidence:** `bpu_smc_rvc_p1` with `fence.i`:
  L2/core PASS, target **hit=0**; `bpu_smc_rvc_p1_nofence` (diagnostic, out-of-contract):
  L2 PASS (98 instr, 0 mismatches), core PASS, target **hit=2**; 11-test targeted merge
  target 0.
- **N-2 (`CG-06 steer_misfetch×halfword`) — structural in-contract; rationale corrected:**
  a halfword target at `reason=steer_misfetch` requires `rvclo_low` (RVC-low, `pc[1]=0`,
  `+2`) or `rviun_straddle` (RVI-high, `pc[1]=1`, `+4`), with the conditional branch
  predicted not-taken at the head. For both classes the stored `btb_bht_index=pc[10:1]`
  equals the head index (GSHARE off), and misfetch needs a BHT `valid&taken` →
  not-taken change between fetch and head-consume without redirect/flush. Exhaustive BFS
  over `(valid,sat,pending_pred,outcome)` finds no such hazard transition from a valid
  BHT without a mispredict; an invalid BHT with a trained BTB conditional branch is
  impossible because the same `bpu_btb_upd_vd` cycle sets `bht_valid` at the same index,
  and `bht_valid` is reset-only. **Out-of-contract bypass:** stale BTB with `is_cond=0` —
  train the word with a jump (RVC-low `c.j` / RVI-high `jal`), then SMC **without**
  `fence.i` to a conditional branch of the same class; `btb_dir_ok=1` (jump record is not
  BHT-gated), BHT stays invalid, the head predicts BTFN not-taken → `bp_steer_misfetch`
  and the `bp_seq_pc` target is halfword. **Diagnostics:** `bpu_smc_misfetch_half` (SMC
  without `fence.i`): L2 PASS (75 instr, 0 traps, 0 mismatches, 1 MiB memory identical),
  core PASS, `steer_misfetch×halfword` **hit=1**; `bpu_smc_misfetch_half_fence` (with
  `fence.i`): L2 PASS (76 instr), core PASS, **hit=0**. 101-run baseline:
  `steer_misfetch×word`=26, `×halfword`=0.
- **Rationale correction:** the earlier wording «SMC не снимает BHT-барьер»
  (`REMAINING_117.md` §2.2, `WAIVERS_REVIEW.md` §3.8) is incomplete and is refuted by the
  hit=1 diagnostic: it is true only when SMC includes `fence.i` (BTB flushed), and false
  without `fence.i` (stale `is_cond=0` jump record + invalid BHT). The in-contract verdict
  stands: SMC **without** `fence.i` is out-of-contract. The same caveat applies to the
  shared-barrier wording for **W-16** (CG-04 W2, 2 bins): verdict **keep** (structural
  in-contract), but the rationale must say «при контракте SMC+fence.i», not «SMC не
  помогает».
- **Recommendation:** reclassify **N-1 and N-2** remaining→waiver with class S-K
  (structural under the SMC+`fence.i` contract), rationale per above. Do **not** integrate
  the diagnostic tests into baseline (they violate the contract and would hide the
  barrier). Owner/lead approval is pending.
- **Conditional counts (baseline is unchanged; these are not applied):**

| Scenario | Proposed | Remaining | Covered | Adjusted (default-run) |
|---|---:|---:|---:|---:|
| Baseline `0b76537` | 136 | 117 | 709/962 | 709/826 = 85.84% |
| N-3 alone (not approved) | 137 | 116 | 709/962 | 709/825 = 85.94% |
| **N-1+N-2 (recommended, not approved)** | **138** | **115** | 709/962 | **709/824 = 86.04%** |
| N-1+N-2+N-3 | 139 | 114 | 709/962 | 709/823 = 86.15% |

  `-a` equivalent (101 + `wl_stress`): **712/962 = 74.01%**, Score **86.2763**, CG-10
  44/136, remaining **114**, adjusted **86.20%** (baseline; conditional `-a` arithmetic
  follows the same +2 / +3 waivers). W-35/W-37 remain covered/removed; CG-13 37/38 (only
  W-36); T-2 (CG-07, 6) config-scoped plan; CG-09 3 cross not approved; covered 709/962
  does not change with N-1/N-2.
- **Evidence:** [`BINS2.md`](BINS2.md), `bins2.patch`, `bins2_diag/`
  (`bpu_smc_rvc_p1_nofence.S/.ld`, `bpu_smc_misfetch_half.S/.ld`,
  `bpu_smc_misfetch_half_fence.S`); logs `/tmp/bins2_*` (analysis worktree
  `/home/toast/pvo_bins2`, baseline `22a7325`, before commit `0b76537`).
