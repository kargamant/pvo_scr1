# Вопросы к спецификации предсказателя переходов SCR1

[Обзор окружения](./environment.md) · [План верификации](../../../../bpd_docs/verification_plan.md)

Ниже — вопросы, ответы на которые нужны, чтобы ожидания RM-01 и проверки не зависели от
догадок. Ответы опираются на закоммиченный `bpd@8b25359`, план Rev. 1.1 (change order CO-01) и
решения владельца, зафиксированные в плане (§2.4, §2.8, §14).

### 1. Что является объектом и где границы проверки?

**Ответ:** только закоммиченный `bpd@8b25359`; незакоммиченные варианты рабочего дерева в
контракт не входят. L1 проверяет пять листовых структур (`scr1_pipe_bht`, `_btb`, `_ibtb`,
`_ras`, `_bpred`) на их портах. Правила head-предсказания, steer и очереди живут в
`scr1_pipe_ifu`, поэтому они проверяются общим харнессом на реальном ядре через
observation-only пробы; RTL не меняется. Полная архитектурная эквивалентность — отдельный
L2-контур (retire-поток против ISA-модели).

### 2. Какие структуры и параметры входят в модель?

**Ответ:** BTFN; BHT (по умолчанию 1024 записи, индекс 10 бит, `{valid, 2-битный счётчик}`);
BTB (256, индекс 8 бит, поля `valid`, `tag`, `target`, `safe`, `is_cond`, `rvclo`,
`bht_index`); IBTB (64, полусловный индекс 6 бит); RAS (глубина 4). `bp_cfg` заполняется из
параметров `SCR1_BP_*` (размеры/глубины) и передаётся в RM-01 через `uvm_config_db`. Пока
проверена только дефолтная конфигурация; enable-переключатели в `bp_cfg` не входят, прогон
матрицы enable-комбинаций (план §9) — задача M6. gshare в этом релизе выключен и вне
объёма, F18 (`SCR1_NO_DEC_STAGE`) исключён.

### 3. Откуда RM-01 берёт обновления состояния?

**Ответ:** в L1 — из наблюдаемого стимула (стимул задаёт последовательность; RM применяет ровно
то, что сэмполирует RTL на фронте). В core-харнессе RM-01 двигается **независимо выведенными**
событиями: обучение BHT/BTB/IBTB выводится из retire-состояния EXU (`instret`, класс
перехода, факт/цель, PC/индекс), RAS push/pop/link — из декодирования head-инструкции и
`head_consumed`/`exu_redirect`; импульсы и поля обучения DUT сверяются с ожиданиями до
обновления модели. Предсказания DUT в модель не подаются.

### 4. Как устроен BHT?

**Ответ:** запись — `{valid, 2-битный насыщающийся счётчик}`, индекс — `PC[10:1]`; чтение
комбинационное: `valid` — признак обученности, `taken` — старший бит счётчика. Первый исход
необученной записи выставляет `valid=1` и слабое состояние по исходу (`10` для taken, `01`
для not-taken). Далее ±1 с насыщением на `11`/`00`. `valid` «залипает» до сброса; сброс
очищает и `valid`, и счётчики. Второй порт чтения используется как fetch-side ворота по
индексу, сохранённому в BTB.

### 5. Как устроен BTB и когда он обучается?

**Ответ:** прямоотображаемый кэш: индекс `PC[9:2]`, тег `PC[31:10]`; попадание = `valid` и
совпадение тега по индексу слова выборки. Поля записи: `target`, `safe`, `is_cond`, `rvclo`,
`bht_index` (`PC[10:1]` ветви). Обучение — только на завершённых **взятых прямых** переходах
(`cond taken`, `jal`, `c.jal`, `c.j`); возвраты, косвенные и not-taken BTB не пишут. Not-taken
существующую запись не инвалидирует. Массивы тегов/целей не сбрасываются и стробируются
`valid`; в 4-состоянийной симуляции сравниваются только при `valid=1`.

### 6. Как устроен IBTB и каков приоритет источников цели?

**Ответ:** IBTB — кэш последней цели не-return косвенных переходов (`jalr`/`c.jr`/`c.jalr`),
индекс `PC[6:1]` (полусловная гранулярность), тег `PC[31:7]`; поля `valid` и `target`.
Попадание читается на PC головы; обучается разрешённой целью завершённого косвенного
перехода. Приоритет источников на голове: **RAS (возвраты) > IBTB (не-return косвенные) >
BTFN/BHT**; для возвратов IBTB не используется.

### 7. Какие классы раннего steer существуют и при каких условиях они срабатывают?

**Ответ:** три класса, все квалифицируются попаданием в BTB:
- **safe** — переход заканчивается на границе слова выборки (`safe = ~(pc[1] ^ rvc)`);
- **rvc_low** (`RVCLO`) — сжатый переход в младшей половине слова (`pc[1]=0`), steer только
  когда слово входит с младшей половины (`entered_high=0`);
- **rvi_unaligned** (`RVIUN`, straddle) — 32-битный переход при `pc[1]=1`, пересекающий слово;
  редирект взводится на handshake N и применяется на N+1 (задержанный steer).

Условие запроса steer (fetch-side): `BTB hit` & (`safe` | (`rvclo` & ~`entered_high`)) &
ворота направления (`~is_cond | (bht_valid2 & bht_taken2)`) & `imem_handshake_done` &
`ifu_fsm_fetch` & `~pc_new_req_i2` & `~straddle_pend_ff`. На голове steered-переход с
предсказанием taken даёт `steer_commit` (без флаша), с предсказанием not-taken —
`steer_misfetch` (флаш на последовательный PC). Коммиты rvc_low/straddle пропускают
соседнюю половину fall-through (`+2`/`+3`).

Примечание к steer-misfetch (BPU-A-016): расхождение fetch-side/head-side BHT достижимо не через
BHT-алиас (MSB записи меняет только mispredict-ветвь, EXU-редирект флашит очередь в том же
такте, что и обновление BHT), а через несовпадение halfword/BHT-index bit1 в одном слове:
BTB-запись обучена на RVI-ветви в младшей половине (`bht_index` с bit1=0), слово входит с
верхней половины по нечётному адресу, и на голове оказывается RVC-ветвь с индексом bit1=1
(см. `bpu_misfetch.S`/`bpu_misfetch`).

### 8. Как формируется комбинированное предсказание и редирект на голове?

**Ответ:** `bp_any_taken = bp_predict_taken | ras_predict_vd | ibtb_predict_vd`;
`bp_any_target = ras_predict_vd ? ras_top : (ibtb_predict_vd ? ibtb_target : bp_predict_pc)`,
где `ras_predict_vd = is_return & ras_top_valid`, `ibtb_predict_vd = is_ind & ibtb_hit`.
Редирект на голове: `bp_redirect_req = bp_instr_consumed & ~exu_redirect &
((bp_any_taken & ~bp_steer_commit) | bp_steer_misfetch)`. `steer_commit`/`steer_misfetch`
требуют `bp_is_branch` и `bp_instr_consumed`; одновременно они не выставляются.

### 9. Как определяется промах и кто выигрывает при конфликте редиректов?

**Ответ:** EXU фиксирует промах по направлению или, для взятого перехода, по цели; при
совпадении фактической цели с предсказанной (RAS/BTB/IBTB) ложный промах по цели
подавляется. Архитектурный редирект EXU имеет высший приоритет и подавляет предсказательный
редирект/steer в том же такте. В текущем core-харнессе проверяются уравнение
`bp_redirect_req` и инварианты steer; потактовая сверка классификации промахов EXU —
следующий шаг (SVA/покрытие M2).

### 10. Какова политика RAS и что с неверным путём?

**Ответ:** RAS — сдвиговый LIFO глубины 4; push при вызове (приёмник `x1`/`x5`, включая
`jalr` и сжатые вызовы), pop при возврате (`jalr x0,x1/x5`, `c.jr x1/x5`), вершина — цель
возврата. Политика: push при полном стеке сдвигает записи и вытесняет самую старую нижнюю;
pop на пустом сдвигает нули и делает вершину невалидной; одновременные push+pop заменяют
вершину; `flush` очищает стек, но в интеграции заведён в 0. **Push/pop на неверном пути не
откатываются** — принятое ограничение этого релиза (план A-05): архитектурная корректность
обязательна, влияние на качество возвратов характеризуется; улучшение (flush/restore при
редиректе) — кандидат на будущий релиз (`OI-09`).

### 11. Как проверяются сброс и X?

**Ответ:** сброс очищает `valid`/счётчики BHT, `valid`-биты BTB/IBTB и стек RAS; данные
BTB/IBTB не сбрасываются и не должны читаться при `valid=0`. Выходы предсказателя после
сброса и при валидных входах не должны содержать X/Z. Наблюдаемые поля в `bp_cycle` —
4-состоянийные `logic`, сравнения — `===`/`!==`; X/Z на значимом поле считается ошибкой.
`xsim 2023.2` требует `xvlog --relax` из-за forward-деклараций в `scr1_pipe_ifu.sv`;
отдельный минимальный тест подтвердил, что `--relax` связывает идентификатор с объявленной
переменной, а не с фиктивным implicit-net; RTL не менялся.

### 12. Как устроена конфигурируемая модель и что уже проверено?

**Ответ:** `bp_cfg` содержит размеры и ширины BHT/BTB/IBTB/RAS; RM-01 хранит таблицы в
динамических массивах и считает индексы/теги сдвигами и масками; модель классифицирует
переходы (`call`/`return`/`indirect`) независимо от RTL. Enable-переключатели и глубина
очереди в `bp_cfg`/модель пока не входят. Интерфейс L1 использует
32-битные индексные шины (усечение/расширение на границе DUT), а `bp_state_if` — фиксированные
максимальные размеры (4096/256/64/8) с нулевым дополнением. **Проверена дефолтная
конфигурация** (BHT 1024/10, BTB 256/8, IBTB 64/6, RAS 4); прогон матрицы требует сборки
DUT с переопределёнными параметрами `SCR1_BP_*` и ещё не автоматизирован.

### 13. Что вне объёма и что ещё не реализовано?

**Ответ:** gshare (выключен в базовой конфигурации, не проверяется), F18
(`SCR1_NO_DEC_STAGE`, исключён), бенчмарки CoreMark/Embench (вне объёма релиза; гейт —
микробенчмарки и `bpu_stress`), прерывания — **C31/OI-03 интегрирован** (SIM/IPIC IRQ
generation в baseline; ISS IRQ model + `bpu_irq_soft/ext/timer`; OI-03 closed, P2;
оговорки IPIC line0 / `mtime` / timing store→IRQ — `verification_report.md` §5.1).
На C31-baseline (58 тестов, 72 прогона; data commit `6382ef0`, HEAD `89154fe`
+ `c31.patch`; RTL identical):
SVA-набор BPU-A-001..036 реализован (L1 + ядро, 0 отказов; A-016 покрыт `bpu_misfetch`,
**A-035 directed gap закрыт `bpu_rvclo_odd` (`A035[unaligned]=1`)**, I-side wait-state и
A-028 закрыты TB `imem_hready` fix; тесты цикла 6 и C31 `bpu_irq_*` также PASS с SVA
failures=0).
L1 leaf-тесты B02–B04/B07/B09/B11/B12 добавлены (B12 default 1M: PASS 12 355 091 проверка;
`bp_smoke` PASS 2568 проверок, L1 SVA 0). L2-компаратор строгий (trap/tail envelope для
BPU, full-trap для ISA), memory-image compare; **L2 58/58 BPU** (full-trap, 58/58 memory;
новые `bpu_straddle_pair` 109 instr, `bpu_misfetch_q4` 217 instr; C31 `bpu_irq_soft/ext/timer`
279/370/245 instr), **ISA 56/56** (full-trap,
0 mismatches, 14 592 instr, 68 trap, 56/56 memory; переподтверждён 31 с);
**sweep dmem 348/348 (6×58) + imem 345/348 full 6×58** (57/58 тестов × 6 = 342/342;
`bpu_overlap_rvi` FAIL 3/6: `55555555`, `AAAAAAAA`, `00000000` — подтверждённый дефект
baseline RTL D-01/OI-11 (safe-class BTB steer при `entered_high=1` под I-side wait; проверенный proposal фикса `scr1/bpd_docs/proposals/d01fix.patch` не применён: 53-набор L2 53/53/imem 318/318/core 67/67/X 59/59/formal covers17/17+mut2/2, contract change (safe & `~entered_high`; RM/A-012/A-037/FV-007/FV-014) + coverage −3 бина (701/962) требуют owner/change order + re-baseline;
`scr1_pipe_ifu.sv:1059`; BPU-off CFG-02 PASS; RTL не исправлялся — design-owner
fix/decision; не waiver; report §5.1); cycle-6 и C31 тесты проходят все 6 паттернов,
включая три проблемных, поэтому D-01 affected tests = `bpu_overlap_rvi` only; исторически
315/318 (6×53), 288/288 (6×48) + 24/24 (6×4)).
A-016/A-035/A-028 directed закрыты.
Модель покрытия 13 CG реализована (`bp_cov_pkg.sv`); merged xcrg на **72 прогонах**
(54 обычных: 51 без плюсаргов + 3 isa-base + 18 специальных: 9 дополнительных + 3
special-only + 6 on-бенчмарков; **63 уникальных hex** = 57 BPU non-stress + 6 benchmark;
stress исключён) даёт
**707/962 = 73.49% бинов** (score **85.8847**; adjusted **707/824 = 85.80%**),
**138 proposed waivers** (без изменений) + **117 remaining** (CG-04 1, CG-06 1, CG-08 1,
CG-09 19, CG-10 95; CG-01/02/03/05/07/11/12/13 — 0). **Цикл 6:** 2 directed-теста
(`bpu_straddle_pair`, `bpu_misfetch_q4`) закрыли 3 бина: CG-04
`rvi×p0×rviun_straddle` (hit=2) и `rvc×p0×rviun_straddle` (hit=1); CG-06
`steer_misfetch×q4` (hit=16); новых waivers нет. **C31:** 3 IRQ-теста добавлены, **+0 бинов**
(707/962/85.8847/138/117/85.80% без изменений; per-CG как baseline). 3 remaining-бина — кандидаты в
waiver/решение владельца (не proposed waivers; D-02/SMC): CG-04 `rvc×p1×rviun_straddle`
(hit=0; SMC-прототип `bpu_smc_rvc_p1` даёт hit=2, не интегрирован, зависит от stale BTB), CG-06
`steer_misfetch×halfword` (hit=0; SMC не снимает — stored/head BHT index совпадают), CG-08
`imem×yes` (hit=0; timing invariant). Per-CG: CG-04 **66/74 (89.2%, score 94.35, adjusted 66/67 = 98.5%)**,
CG-06 **96/122 (78.7%, score 89.32, adjusted 96/97 = 99.0%)**, CG-02 77/92 (100% при 15
waivers), CG-03 122/181 (100% при 59), CG-08 36/39 (97.3% при 2, вне M2), CG-09 12/34
default-run (config-matrix 31/34), CG-10 41/136 (`-a` 44/136; off-union 59/136 = `-a` 73
on + 8 off, off-only 25/136, default 72 on + 8 off = 57/136; baseline C31 `-a`/off-union не
перезапускались; full package: default 41/136 → `-a` 78/78, **44/136**, **710/962**, Score
86.0599, remaining 114, adjusted 86.17%; off-union с пакетом не перезапускался) — M5. M2-цель ≥95% по
CG-01..07/09/11..13 достигнута при принятии waivers для CG-01..07/11..13 (CG-02/03 100%,
CG-04 98.5%, CG-06 99.0%), кроме CG-09 default-run (38.7%; config-matrix 31/34 = 100% при
3 structural waivers). **M6:** config matrix **52/52 конфигурации PASS** на текущем
58-тестовом наборе (C31-baseline data commit `6382ef0`;
CFG-01/02/09/12 **58/58**, CFG-13 **28/28** RVC-free (25 + 3 C31 IRQ, 30 excluded),
`failures=0`, `micro_bad=0`, `repeat_match=yes`, 208 с; CG-09 13/13 PASS, merged 31/34,
3m24s); code coverage
**114/114** (58 BPU + 56 ISA, 2m12s; C31 IRQ tests closed **+23 RTL line (IPIC +14, CSR +9),
+28 branch (IPIC +17, CSR +11), +25 expr (IPIC +4, CSR +14, EXU +7), +283 toggle**;
`uncovered.txt` sha256 `22d4aa32…`; исторически 5 тестов цикла 4/5 — 1 line + 1 branch в IDU,
2 теста цикла 6 — toggle +17 overall / +11 в scope); BPU line 95.35 / branch 95.12 / expr
92.45 / toggle **49.70**; IFU 94.57/93.79/90.35/**74.71**; EXU 91.21/88.00/**81.91**/**76.81**;
scope 93.36/91.96/**87.00**/**64.78**; FSM/MC-DC не измерены; targets §5.3 не met. X-sweep
**64/64** (57/58 тестов, 54 plain + 10 special; 117 007 instr, 145 099 cycles,
1 437 492 X-check, inj 145 251 cycles; xfail=0; `bpu_irq_*` PASS); imem 345/348
(`bpu_overlap_rvi` 3/6 FAIL, D-01 open). **Формал M4 (не менялся):** листовые FV-001..006/013 доказаны unbounded на
малых конфигурациях (RAS 2/4/8; `P_DEPTH=2` — артефакт Yosys, не RTL), FV-012 partial;
в целевом `CFG_RV32IMC_MAX` IFU-интеграция FV-007/008/009(IFU)/011/014(IFU) bounded PASS
на глубинах 6..10 (covers **17/17** на depth 10; IFU mutations 2/2; FV-014 расширено
SAFE/RVCLO/STRADDLE commit/priority); ранний depth-8 FAIL — artifact несогласованного
обучения EXU↔IMEM (снят A-env-7), дефект target baseline не подтверждён;
F18/`NO_DEC_STAGE` excluded config — отдельный counterexample; **FV-010/FV-016/EXU-side
FV-009/F-018/F-019** — bounded PASS (EXU harness depth 4/5, covers **32/32**, mutations
**7/7**; не unbounded); **FV-016 coherent direct-target learning PROVEN bounded + limitation
witness** (EXU не сравнивает corrupt target) — **не закрыт**, owner decision/waiver
BPU-A-025/F-016; default размеры, 4-state X, FV-014 unbounded/GSHARE, FV-009 composition и
assumptions — открыты (см. `bpd_docs/formal/REPORT.md`). **D-01/OI-11** — подтверждённый
S2-дефект baseline RTL (safe-class BTB steer при `entered_high=1` под I-side wait; проверенный proposal фикса `scr1/bpd_docs/proposals/d01fix.patch` не применён: 53-набор L2 53/53/imem 318/318/core 67/67/X 59/59/formal covers17/17+mut2/2, contract change (safe & `~entered_high`; RM/A-012/A-037/FV-007/FV-014) + coverage −3 бина (701/962) требуют owner/change order + re-baseline;
`bpu_overlap_rvi` 3/6 imem FAIL, imem 345/348; BPU-off CFG-02 PASS; RTL не исправлялся;
см. report §5.1) — открыт; **D-02/OI-13** — подтверждённый S2/S1-дефект baseline RTL (SMC + `fence.i` stale BTB target: direct JAL/cond/RVC-low; EXU не сравнивает BTB target — FV-016 limitation; CFG-02 PASS, CFG-01/06/15-03/15-21/15-22 FAIL; RTL не исправлялся — owner decision: BTB flush на `fence.i` или EXU target compare; SMC-прототип `bpu_smc_rvc_p1` не интегрирован, selective 709/962/137/116; **проверенный proposal фикса A — flush/invalidate BTB на `fence.i` — доступен** (`scr1/bpd_docs/proposals/D02_FIX.md`, не применён: L2 55/55, dmem 330/330, imem 327/330, core 69/69, coverage 707/962, X 61/61, formal covers 17/17 (pre-C31), SMC diagnostics 3/3 PASS на 6 CFG; `bpu_smc_rvc_p1` hit=0/+0 — не интегрировать; 3 регрессии `bpu_smc_btb*` опционально L2 58/core 72/X 64; UVM-модель `btb_flush` обязательна; owner decision A/B/waiver); **combined D-01+D-02 fix A + recovery** (`scr1/bpd_docs/proposals/{COMBINED.md,RECOVERY.md}`, не применён): 55-set без recovery 704/962/138/120; с `bpu_steer_rvc_misfetch` + special `bpu_overlap_rvi_imemwait0` — 56 тестов/71 прогон, 707/962/85.8847/138/117/85.80%, imem 336/336, core 71/71; тест PASS на baseline/combined; historical pre-C31 combined/recovery: 55-set без recovery 704/962/138/120; 58-set (+3 SMC) 58/58, imem 348/348, core 72/72, X 64/64, coverage 704/962; в минимальном 56/71 варианте X4 63/66, dmem 336/354, matrix/codecov 56 отдельно не перезапускались (исторические); на C31-baseline full integrated на C31-baseline проверен: 62/77 (`integrated_c31.patch`, `INTEGRATED_C31.md`; L2 62/62, imem 372/372, dmem 372/372, X 69/69, matrix 52/52, codecov 118/118); full integrated 59/74 (pre-C31): L2 59/59, imem 354/354, dmem 354/354, ISA 56/56, core 74/74, X 66/66 (+L1 130/0), matrix 52/52 (CFG-13 27/27), CG-09 13/13 (31/34), codecov 115/115, 707/962/85.8847/138/117/85.80% (`INTEGRATED.md`); M5 fixed-RTL PASS (`lfsr` 51598, `mix` 26049, `stress` 352611; P01–P05 −20.67%, +stress −24.60%; `performance.md` §4a, при принятии заменить §4/claims); см. report §5.1, `scr1/bpd_docs/proposals/SMC_FINDINGS.md`) — открыт; C29/CFG-14 закрыты на уровне 4-state симуляции (`run_x4.sh`);
остаются trap-tail envelope, default-formal-size, формальный 4-state (FV-012) и TP-071 profile counters; **TP-064 реализован/verified** (RM-01 mutation controls: `+BP_MODEL_MUTATE=<kind>`, 5 per-block + 4 table-compare kinds, 9/9 caught, independence controls PASS; default off; `proposals/MUT.md`); **RM-02 offline (`bpsim`) dropped by user — вне scope, cross-model RM-01↔RM-02 не заявляется**; **B10/TP-063 trace/replay интегрирован/verified** (baseline 58/72: L1 9/9, core 72/72 → 707/962/+0 бинов, X 64/64);
A-035/A-028 и **C31/OI-03** закрыты.

Ограничение RAS (вопрос 10) — осознанное, не дефект.

### 14. Изменялась ли граница L1 относительно утверждённого плана?

**Ответ:** да, change order **CO-01** (план Rev. 1.1, §0.2.1): L1 — grey-box unit-окружение
листовых блоков BHT/BTB/IBTB/RAS/BTFN, а интегрированная логика предсказателя (очередь,
steer-классы, приоритеты head/redirect) проверяется core-харнессом на реальных IFU/EXU;
тесты B05/B06/B08/B13–B16 переведены на него (маппинг §4.3). Причина: в baseline RTL нет
отдельной обёртки предсказателя — правила steer/head живут в `scr1_pipe_ifu`, и модель
обёртки в TB дублировала бы DUT вместо его проверки. Функции, матрица конфигураций и
критерии выхода не менялись; sign-off владельца по CO-01 запрошен в отчёте чекпоинта.
