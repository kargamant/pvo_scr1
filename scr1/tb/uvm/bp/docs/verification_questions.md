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
микробенчмарки и `bpu_stress`), прерывания (открытый пункт, окружение их не генерирует).
На момент текущего состояния: SVA-набор BPU-A-001..036 реализован (L1 + ядро, 0 отказов;
A-016 покрыт `bpu_misfetch`, **A-035 directed gap закрыт `bpu_rvclo_odd` (`A035[unaligned]=1`)**,
I-side wait-state и A-028 закрыты TB `imem_hready` fix), L1 leaf-тесты B02–B04/B07/B09/B11/B12
добавлены (B12 default 1M: PASS 12 355 091 проверка; `bp_smoke` перезапущен — PASS 2568
проверок, L1 SVA 0), L2-компаратор строгий (trap/tail envelope для BPU, full-trap для ISA),
memory-image compare, **53/53 BPU** (full-trap), 56/56 ISA (full-trap, 0 mismatches),
**sweep dmem 318/318 (6×53) + imem 315/318 full 6×53** (52/53 тестов × 6 = 312/312;
`bpu_overlap_rvi` FAIL 3/6: `55555555`, `AAAAAAAA`, `00000000` — подтверждённый дефект baseline RTL
D-01/OI-11 (safe-class BTB steer при `entered_high=1` под I-side wait; `scr1_pipe_ifu.sv:1059`;
BPU-off CFG-02 PASS; RTL не исправлялся — design-owner fix/decision; не waiver; report §5.1);
исторически 288/288 (6×48) + 24/24 (6×4)), A-016/A-035/A-028 directed.
Модель покрытия 13 CG реализована (`bp_cov_pkg.sv`); merged xcrg на **67 прогонах** (49 обычных +
18 специальных: 12 прежних + 6 on-бенчмарков; 58 уникальных hex, stress исключён) даёт **704/962 = 73.18% бинов** (score 85.799;
adjusted 704/824 = **85.4%**), **138 proposed waivers** (130 цикла 1 — вкл. 1 валидный `x_rvc_pc1_class` после отзыва 5-бин обоснования; 3 цикла 2: CG-05
`cp_wrong_path_update.yes`, CG-08 `x_stall_flush dmem×yes`, CG-11 `late×clean`; + 2 цикла 4:
CG-06 `x_reason_occ (pred_head_taken, steer_misfetch)×q0` — head-redirect требует
`bp_instr_consumed ⇒ q_ocpd_h≥1`) + **120 remaining**;
M2-цель ≥95% по CG-01..07/09/11..13 достигнута при принятии waivers для CG-01..07/11..13
(CG-02/03 100%, CG-04 95.5%, CG-06 97.9%), кроме CG-09 default-run (38.7%; config-matrix
31/34 = 100% при 3 waivers); CG-10 41/136 (`-a` 44/136; off-union 59/136 = `-a` 68 on + 8 off, off-only 25/136, default 67 on + 8 off = 57/136) — M5; B10 trace replay; CG-09 config-matrix merged
(13 сборок) = 31/34 (3 structural — proposed waivers).
Закрыто в цикле 2: CG-07 все 5 remaining (`bpu_alias_mix`), CG-03 `jalr×none`
(`bpu_jalr_static`), CG-02 `cond_rvi×steer_misfetch` + CG-06 `steer_misfetch×p0`
(`bpu_misfetch_rvi`), CG-06 `exu_ret/trap/flush × exu_and_bpu` (`bpu_redirect_prio`),
`trap×p2` (`bpu_trap_p2`), CG-11 `late` 4/5 (`+LATE_RESET_AT_END` прогоны).
Цикл 3 (I-side wait TB fix + `bpu_ras_imemwait`/`bpu_ras_imem_dmemwait`): закрыто
6 бинов (CG-04 +2, CG-08 +2, CG-12 +2; CG-12 13/13); remaining 165→159; 56 прогонов.
Цикл 4 (4 directed-теста: `bpu_redirect_occ`, `bpu_trap_q0`, `bpu_trap_q4`, `bpu_misfetch_occ`):
закрыто 7 бинов CG-06 (`exu_indirect×q4`, `trap×q0`, `trap×q4`, `flush×q1`, `flush×q3`,
`steer_misfetch×{q2,q3}`), 2 бина перенесены в proposed waivers (137→139, исторически), remaining 159→150;
CG-06 95/122, score 89.09, **95/97 = 97.9%**; CG-08 36/39, 36/37 = 97.3% (remaining `imem×yes`).
Цикл 5: model fix `f2_high = head_pc[1]` закрыл CG-02 `x_high_class` (74→77/92, remaining 0,
16/16); `bpu_overlap_rvi` закрыл CG-03 `x_btb_action_class update×{cond_rvi,jal,call}`
(119→122/181, remaining 0) и CG-04 `rvi×p1×btb_safe` (63→64/74); 6 on-бенчмарков
(`wl_loops..wl_mix`) + реальные base для 3 plain-прогонов закрыли CG-10 17→41/136
(`-a` stress → 44/136; off-union → 59/136 = `-a` 68 on + 8 off, off-only 25/136, default 67 on + 8 off = 57/136). Итог: **704/962 = 73.18%**, score
**85.799**, 138 proposed waivers, 120 remaining (CG-02 0, 03 0, 04 3, 06 2, 08 1, 09 19, 10 95),
adjusted 704/824 = 85.4%; 67 прогонов, 53 теста, 58 уникальных hex. Прежнее 5-бин
обоснование `x_rvc_pc1_class` отозвано (per-word BTB counterexample), валидный waiver —
`rvi×p0×rvclo_low`; W1/W2 — proposed waivers (см. `bp_coverage.md`).
M5 in-scope: P01–P05/P08, cycles −20.32% vs BPU-off, **CG-10 41/136** (`cp_workload` 7/10, `x_delta` 9/50, `x_mpki` 12/60; `-a` 44/136; off-union 59/136 = `-a` 68 on + 8 off, off-only 25/136, default 67 on + 8 off = 57/136); M6:
config matrix **52/52 конфигурации PASS** на текущем 53-тестовом наборе (`20dada3`/`0d7c20a`;
CFG-01/02/09/12 53/53, CFG-13 25/25, `failures=0`; CG-09 13/13 PASS, merged 31/34),
code coverage **109/109** (53 BPU + 56 ISA; новые 5 тестов закрыли 1 line + 1 branch point в
IDU BRANCH illegal/default, `bpu_trap_q0`; toggle +26), BPU line 95.35/branch 95.12/expr 92.45/toggle **49.42**,
IFU 94.57/93.79/90.35/74.67, EXU 91.21/88.00/79.43/76.57, scope 93.36/91.96/85.97/64.58,
FSM/MC-DC не измерены; targets §5.3 не met; X-sweep **59/59** (52/53 теста, 1 409 229
X-check, xfail=0); imem 315/318 (`bpu_overlap_rvi` 3/6 FAIL — open). Formal M4: листовые
FV-001..006/013 доказаны unbounded на малых конфигурациях (RAS 2/4/8; `P_DEPTH=2` — артефакт
Yosys, не RTL), FV-012 partial; в целевом `CFG_RV32IMC_MAX` IFU-интеграция FV-007/008/009(IFU)/
011/014(IFU) bounded PASS на глубинах 6..10 (covers **17/17** на depth 10; IFU mutations 2/2;
FV-014 расширено SAFE/RVCLO/STRADDLE commit/priority); ранний depth-8 FAIL — artifact
несогласованного обучения EXU↔IMEM (снят A-env-7), дефект target baseline не подтверждён;
F18/`NO_DEC_STAGE` excluded config — отдельный counterexample; **FV-010/FV-016/EXU-side
FV-009/F-018/F-019** — bounded PASS (EXU harness depth 4/5, covers **32/32**, mutations **7/7**;
не unbounded); **FV-016 coherent direct-target learning PROVEN bounded + limitation witness**
(EXU не сравнивает corrupt target) — **не закрыт**, owner decision/waiver BPU-A-025/F-016;
default размеры, 4-state X, FV-014 unbounded/GSHARE, FV-009 composition и assumptions — открыты
(см. `bpd_docs/formal/REPORT.md`). I-side wait-state и A-028 закрыты для 52/53 тестов (TB `imem_hready` fix; `req_no_ack>0`, fails=0), но **D-01/OI-11** — подтверждённый S2-дефект baseline RTL (safe-class BTB steer при `entered_high=1` под I-side wait; `bpu_overlap_rvi` 3/6 imem FAIL, imem 315/318; BPU-off CFG-02 PASS; RTL не исправлялся; см. report §5.1) — открыт; C29/CFG-14
закрыты на уровне 4-state симуляции (`run_x4.sh`); остаются trap-tail envelope, default-formal-size,
формальный 4-state (FV-012), C31/B10; A-035/A-028 закрыты.

Ограничение RAS (вопрос 10) — осознанное, не дефект.

### 14. Изменялась ли граница L1 относительно утверждённого плана?

**Ответ:** да, change order **CO-01** (план Rev. 1.1, §0.2.1): L1 — grey-box unit-окружение
листовых блоков BHT/BTB/IBTB/RAS/BTFN, а интегрированная логика предсказателя (очередь,
steer-классы, приоритеты head/redirect) проверяется core-харнессом на реальных IFU/EXU;
тесты B05/B06/B08/B13–B16 переведены на него (маппинг §4.3). Причина: в baseline RTL нет
отдельной обёртки предсказателя — правила steer/head живут в `scr1_pipe_ifu`, и модель
обёртки в TB дублировала бы DUT вместо его проверки. Функции, матрица конфигураций и
критерии выхода не менялись; sign-off владельца по CO-01 запрошен в отчёте чекпоинта.
