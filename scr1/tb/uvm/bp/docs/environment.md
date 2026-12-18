# Верификационное окружение предсказателя переходов SCR1

[План верификации](../../../../bpd_docs/verification_plan.md) · [Вопросы к спецификации](./verification_questions.md) · [Условия тестов](./test_conditions.md) · [Моменты выборки](./timing.md) · [SVA-утверждения](./assertions.md)

Ветка `verif_bpd` проверяет закоммиченный предсказатель переходов `bpd@8b25359` без
изменений RTL. Окружение состоит из двух уровней:

1. **L1 — блочное окружение пяти структур** (`scr1/tb/uvm/bp/`): напрямую инстанцирует
   `scr1_pipe_bht`, `scr1_pipe_btb`, `scr1_pipe_ibtb`, `scr1_pipe_ras`, `scr1_pipe_bpred`
   (BTFN) и сверяет их с RM-01 потактово и по содержимому таблиц в конце теста.
2. **Общий харнесс предсказателя на уровне ядра** (`scr1/tb/uvm/core/` + `pred_if.sv`,
   `bp_pred_pkg.sv`): запускает полноценное ядро на любом hex-образе; наблюдает
   предсказатель через observation-only пробы IFU/EXU и сверяет его состояние и решения
   с RM-01 на каждом событии. Архитектурная эквивалентность при этом проверяется отдельным
   scoreboard'ом против независимой ISA-модели.

Оба уровня — **grey box**: интерфейсы управляются напрямую, а внутренние сигналы/таблицы
предсказателя только читаются. RTL не меняется.

## L1: канал одной структуры

```mermaid
flowchart LR
    S["bp_smoke_seq<br/>стимул"] --> D["bp_driver<br/>(negedge)"]
    D -->|"bp_if: индексы, PC,<br/>instr, update-пульсы"| T["tb_bp_top<br/>BHT / BTB / IBTB / RAS / BTFN"]
    T -->|"выходы предсказания"| M["bp_monitor<br/>(posedge + 1)"]
    M -->|"bp_cycle"| SB["bp_scoreboard"]
    T -->|"bp_state_if: таблицы"| SB
    M -->|"bp_cycle"| C["bp_coverage"]
    SB -->|"эталон"| RM["bp_ref_model (RM-01)"]
```

- `bp_ref_model` ведёт BHT/BTB/IBTB/RAS/BTFN независимо от RTL; состояние меняется только
  по наблюдаемым входам обучения.
- `bp_scoreboard` сравнивает выходы каждый такт, а в `check_phase` — **все** записи таблиц
  с RM-01 (см. [bp_scoreboard](./tb/bp_scoreboard.md)).
- `bp_if` — 32-битные индексные шины и все входы/выходы блоков; `bp_state_if` — плоские
  срезы таблиц максимальных размеров (4096/256/64/8) для полного сравнения.
- `bp_driver` применяет стимул на `negedge`, `bp_monitor` снимает состояние на `posedge + 1`
  (см. [timing](./timing.md)). Базовый тест — `bp_smoke`; для проверки SVA добавлен
  directed-тест `bp_sva_directed` (`bp_sva_pkg.sv`, не меняет `bp_smoke`).
- `bp_assertions` (SVA, BPU-A-001..011/019/031/032) подключён в `tb_bp_top` и наблюдает
  `bp_if`/`bp_state_if`; отказы и cover-счётчики печатаются в `BPU_SVA_*` (см.
  [assertions](./assertions.md)).

## Общий харнесс на уровне ядра

```mermaid
flowchart LR
    P["hex-образ"] --> TB["tb/uvm/core/tb_top<br/>scr1_top_ahb + RVFI tap"]
    TB -->|"retire-поток"| ISS["retire_agent + sb_l2<br/>против DPI ISS"]
    TB -->|"observation-only<br/>pred_if"| PM["bp_pred_monitor"]
    PM -->|"обучение, RAS push/pop,<br/>PC, instr, steer, redirect"| RM2["bp_ref_model (RM-01)"]
    RM2 -->|"expected"| PM
    PM -->|"события CG-01..07,09,11..13"| COV["bp_pred_cov<br/>(13 covergroup, Appendix B)"]
    TB -->|"программа, память,<br/>EXU-разрешение"| DUT["реальное ядро<br/>(IFU + BPU + EXU)"]
```

- `pred_if` — только наблюдение: все сигналы назначаются в `tb_top` из существующих
  сигналов `i_pipe_ifu`/`i_pipe_exu`; драйверов нет. Структурно-зависимые пробы
  обёрнуты в те же `` `ifdef ``, что и RTL (`SCR1_BPRED_EN`, `SCR1_BP_DYNAMIC`,
  `SCR1_BP_BTB`, `SCR1_BP_RAS_EN`, `SCR1_BP_IBTB`, `SCR1_BP_RVIUN`, `SCR1_BP_RVCLO`);
  при выключенной структуре поле tied to `0` (не X). RM-01 (`bp_pred_pkg`) учитывает
  `bp_cfg.en_*` и пропускает проверки выключенной структуры; default all-on набор
  проверок не изменён.
- `bp_pred_monitor` синхронизирует RM-01 по наблюдаемым событиям обучения (BHT/BTB/IBTB)
  и RAS и сравнивает запросы BTB/BHT/BTFN/IBTB/RAS, комбинированное предсказание на голове,
  `btb_steer_req` и уравнения `steer_commit`/`steer_misfetch`/`bp_redirect_req`.
- Тот же монитор на каждом negedge (до обновления RM-01) вызывает `bp_pred_cov` —
  событийно-квалифицированный сэмплер 13 covergroup'ов (CG-01..CG-07, CG-09, CG-11..CG-13;
  CG-08/CG-10 — core stream/perf события); в `report_phase` печатаются `BPU_COV_CG`,
  `BPU_COV_SUMMARY` и (с `+BPU_COV_VERBOSE`) `BPU_COV_CP` (см. [bp_coverage](./tb/bp_coverage.md)).
- Полный список проверок и ограничений — в [bp_pred_harness](./tb/bp_pred_harness.md).
- `bp_core_assertions` (SVA, BPU-A-012..018, A-020..030, A-032..036) подключён в
  `core/tb_top` через observation-only пробы `pred_if`; инстанс включается только для
  all-on конфигурации (`TB_BP_CORE_SVA_FULL`: CFG-01/09/10/11/12/13/RAS8), off-конфиги
  CFG-02..08 идут без SVA (CG-09 sweep проверяет coverage/PASS/RM-01). Отказы
  учитываются `core/run.sh` и печатаются в `BPU_SVA_*` (см. [assertions](./assertions.md)).

## Разбор блоков по исходному коду

| Блок | Роль | Исходный код | Документ |
|---|---|---|---|
| `tb_bp_top`, `bp_if`, `bp_state_if` | Верх L1: DUT-блоки, шины стимула/наблюдения, срезы таблиц | [`tb_bp_top.sv`](../tb_bp_top.sv), [`bp_if.sv`](../bp_if.sv), [`bp_state_if.sv`](../bp_state_if.sv) | [tb_bp_top](./tb/tb_bp_top.md) |
| `bp_ref_model`, `bp_cfg` | RM-01: BHT/BTB/IBTB/RAS/BTFN, классификация переходов, конфигурация | [`bp_ref_pkg.sv`](../bp_ref_pkg.sv) | [bp_ref_model](./tb/bp_ref_model.md) |
| `bp_driver` | Потактовое управление входами блоков | [`bp_pkg.sv`](../bp_pkg.sv) | [bp_driver](./tb/bp_driver.md) |
| `bp_monitor` | Снятие входов и выходов каждый такт | [`bp_pkg.sv`](../bp_pkg.sv) | [bp_monitor](./tb/bp_monitor.md) |
| `bp_scoreboard` | Потактовая сверка с RM-01 и сравнение таблиц в конце теста | [`bp_pkg.sv`](../bp_pkg.sv) | [bp_scoreboard](./tb/bp_scoreboard.md) |
| `bp_coverage` | L1-скелет покрытия (`cg_bp_ops`, unit-уровень) | [`bp_pkg.sv`](../bp_pkg.sv) | [bp_coverage](./tb/bp_coverage.md) |
| `bp_cov_pkg` / `bp_pred_cov` | Целевая модель покрытия 13 CG / 84 CP / 39 cross по Appendix B; сэмплируется `bp_pred_monitor` на событиях | [`bp_cov_pkg.sv`](../bp_cov_pkg.sv), [`bp_pred_pkg.sv`](../bp_pred_pkg.sv) | [bp_coverage](./tb/bp_coverage.md) |
| `bp_smoke_seq`, `bp_smoke` | smoke-стимул и вердикт теста | [`bp_pkg.sv`](../bp_pkg.sv) | [bp_sequences](./tb/bp_sequences.md) |
| `bp_tests_pkg` | L1 directed/random тесты B02–B04/B07/B09/B11/B12 | [`bp_tests_pkg.sv`](../bp_tests_pkg.sv) | [bp_tests](./tb/bp_tests.md) |
| `pred_if`, `bp_pred_monitor` | Общий харнесс предсказателя на уровне ядра | [`pred_if.sv`](../pred_if.sv), [`bp_pred_pkg.sv`](../bp_pred_pkg.sv) | [bp_pred_harness](./tb/bp_pred_harness.md) |
| `bp_assertions`, `bp_core_assertions` | SVA-набор BPU-A-001..036 (L1 и ядро), cover-счётчики, сводка `BPU_SVA_*` | [`bp_assertions.sv`](../bp_assertions.sv), [`bp_core_assertions.sv`](../bp_core_assertions.sv) | [assertions](./assertions.md) |
| `bp_sva_pkg` | Directed-стимул `bp_sva_directed` для L1-утверждений | [`bp_sva_pkg.sv`](../bp_sva_pkg.sv) | [bp_sequences](./tb/bp_sequences.md) |
| Скрипты сборки/запуска | `run.sh` L1, `run.sh` core UVM, `build_l2.sh`/`run_l2.sh` | [`run.sh`](../run.sh), [`core/run.sh`](../../core/run.sh), [`sim/bpu_l2`](../../../../sim/bpu_l2) | [scripts](./tb/scripts.md) |

## Подход и источники ожиданий

- **Ожидания** — план верификации Rev. 1.1 (change order CO-01: L1 — листовые блоки,
  интегрированная логика предсказателя — core-харнесс; см. §0.2.1 плана), закоммиченные
  README/документы измерений и уточнения из [вопросов](./verification_questions.md). При расхождении спецификации и
  RTL план фиксирует принятое решение (например, политика RAS и ограничение без flush).
- **Независимость**: RM-01 не использует RTL-код и не принимает предсказания DUT как вход;
  входы модели — только наблюдаемые стимулы/события.
- **X-осознанность**: наблюдаемые поля — 4-состоянийные `logic`; сравнения строгие
  (`===`/`!==`); данные непроинициализированных записей сравниваются только при `valid=1`.
- **Воспроизводимость**: скрипты печатают `design bpd@8b25359` и хеш верификационного
  коммита; сборки и логи лежат в `scr1/build/`.

## Текущий статус (M2 в работе)

| Возможность | Статус |
|---|---|
| L1 leaf env: `bp_smoke` (reset, idle, query, BHT/BTB/IBTB/RAS train, table compare) | PASS: 2568 проверок, 0 расхождений; skeleton coverage 96.00% (22 samples) |
| L1 SVA-набор (A-001..011,019,031,032) + `bp_sva_directed` | PASS: 2967 проверок, 0 расхождений, `BPU_SVA_SUMMARY L1 failures=0` |
| RM-01: конфигурируемая модель и `bp_cfg` | Реализовано; дефолтная конфигурация BHT 1024/10, BTB 256/8, IBTB 64/6, RAS 4 |
| Core-харнесс: независимый RM-01 (обучение из retire-состояния EXU, RAS из head-инструкции), запросы BTF/BHT/BTB/IBTB/RAS, combined prediction, steer request/outcome, redirect | PASS (0 mismatches, SVA failures=0) на `bpu_safe`, `bpu_rvclo`, `bpu_straddle`, `bpu_entered_high`, `bpu_midword`, `bpu_ibtb`, `bpu_btb_alias`, `bpu_ras`, `bpu_trap`, `bpu_alias_loop`, `bpu_indirect`, `bpu_rvc_loop`, `bpu_bht_weak`, `bpu_rand1`, `bpu_rand2`; 2.5k–93k проверок на тест |
| Core SVA (A-012..018,020..030,032..036) | PASS, 0 failures на всех перечисленных прогонах; A-016 (steer misfetch) покрыт `bpu_misfetch` (hits=1) |
| L2 lock-step (53 теста, строгий компаратор) | **53/53 PASS** в full-trap режиме (по умолчанию `FULL_TRAPS=1`): все записи включая handler-поток и trap-записи, точная длина, memory image 1 MiB (53/53 идентичны), TB PASS (`a0==0`), `simrc==0`, commit check; `FULL_TRAPS=0` оставляет legacy envelope. Добавлены `bpu_trap`, `bpu_alias_loop`, `bpu_misfetch`, 13 directed цикла 1, 7 directed цикла 2, 4 directed цикла 4 (`bpu_redirect_occ`, `bpu_trap_q0`, `bpu_trap_q4`, `bpu_misfetch_occ`) и `bpu_overlap_rvi` цикла 5 |
| Core UVM: `PRELOAD` и активная загрузка через `prog_if` | Оба режима проверены на `bpu_safe`: `PRELOAD=1024` слова; без `PRELOAD` — 1024 слова через sequencer при удерживаемом reset, 0 mismatches, 0 SVA failures; `a0==0` проверяется на завершении |
| Полная модель покрытия 13 CG (Appendix B) | Реализована в `bp_cov_pkg.sv` (13 CG / 84 CP / 39 cross / 962 бина: 957 по плану + `cp_head_src.ibtb` с cross +2 и `cp_bht_next` +2); подключена в `bp_pred_monitor`; исправлены `ADD_CP(cg_config, cp_ras_depth, 3)` и определение stall (реальный backpressure: `imem_req & ~imem_ack`, `dmem_req & ~dmem_hready`). Детали и ограничения — [bp_coverage](./tb/bp_coverage.md) |
| Merged-покрытие (M6, `core/run_cov.sh`) | Скрипт исключает `bpu_stress` по умолчанию (`-a` включает; `SKIP_TESTS`, `COV_EXTRA_RUNS`), сохраняет `tests.list`, логи и `xsim.covdb`, мержит `xcrg`. Отчёт по **бинам** (`Expected/Covered`) отделён от xcrg `Coverage Score` (среднее по CP/cross). Baseline (26 тестов): 533/962 = 55.41% бинов, score 65.28. После directed-тестов/хуков, циклов 4–5 и CG-10 benchmark-прогонов (67 прогонов: 49 обычных + 18 специальных — 12 прежних + 6 on-бенчмарков; 58 уникальных hex; `-a` → 68/59 с `wl_stress`): **704/962 = 73.18% бинов**, score 85.799; 138 proposed waivers, 120 remaining, adjusted 704/824 = 85.4%; таблица CG→covered/total→waived→remaining и waiver-лог — в [bp_coverage](./tb/bp_coverage.md) |
| Reset / wait-state / negative hooks | `+MID_RESET_AT_CYCLE/MID_RESET_LEN` (CG-11 warm×mid trained/steered, x_free; RM-01 сохраняет pre-reset состояние до сэмпла), **`+LATE_RESET_AT_END`** (CG-11 `late`: reset после retire `SIM_EXIT` PC `0xF8`; `prog_done` в модели; `bpu_late_trained=bpu_fencei`, `bpu_late_steered=bpu_safe`; 4 бина закрыты, `late×clean` — proposed waiver), `+DMEM_STALL` (dmem wait-state), **`+IMEM_STALL`** (I-side wait-state работает после TB `imem_hready` fix в `tb/uvm/core/scr1_memory_tb_ahb.sv`; `bpu_ras_imemwait`, `bpu_ras_imem_dmemwait`; A-028 hold exercised), `+SB_ALLOW_DUT_TRAP` (misaligned-тесты: trap tail до `0x1C0` и `a0==0`), `run_x4.sh` (+X_INJECT/X-монитор, C29/CFG-14); `run_cov.sh`: `PERF_TESTS_DIR`/`BENCH_RUNS` (6 `wl_*` с `+BPU_WORKLOAD`/`+BPU_BASE_CYCLES`), `BENCH_STRESS` (`TEST_TIMEOUT_NS=4000000`, только `-a`), `ISA_BENCH_BASE` (3 plain-прогона с реальными BPU-off base). |
| Directed-тесты закрытия M2/M6 (25 новых: 13 + 7 + 4 + 1) | Цикл 1: `bpu_callret_kinds`, `bpu_alias_deep`, `bpu_trap_ebreak/illegal_raw0/illegal_all1/illegal_funct3/illegal_opcode/misalign_t2/misalign_other/store_misalign`, `bpu_fencei`, `bpu_reset_trained`, `bpu_reset_steered`. Цикл 2: `bpu_alias_mix`, `bpu_jalr_static`, `bpu_wrong_path_ras`, `bpu_rvclo_odd` (A-035 directed gap закрыт: `A035[unaligned]=1`), `bpu_misfetch_rvi`, `bpu_redirect_prio`, `bpu_trap_p2`. Цикл 4: `bpu_redirect_occ`, `bpu_trap_q0`, `bpu_trap_q4`, `bpu_misfetch_occ`. Цикл 5: `bpu_overlap_rvi` (overlap RVI, CG-03/CG-04). Все PASS в core UVM (0 mismatches, SVA 0) и L2 full-trap (всего **53/53**; 25/25 новых). `+SB_ALLOW_DUT_TRAP` нужен только core UVM legacy-ISS. Условия — [test_conditions](./test_conditions.md) |
| SVA (36) и formal (14) | SVA BPU-A-001..036 — 0 отказов; A-016 покрыт `bpu_misfetch`. Formal M4 (`bpd_docs/formal/`): FV-001..006, FV-013 **PROVEN unbounded** на малых конфигурациях (BHT16/BTB8/IBTB8/RAS 2/4/8; RAS `P_DEPTH=2` триаж — артефакт Yosys), FV-012 partial (reset листовых + bounded IFU). IFU-интеграция в целевом `-DSCR1_CFG_RV32IMC_MAX`: FV-007/008/009(IFU)/011/014(IFU) **bounded PASS на глубинах 6..10** (covers **17/17** на depth 10, 497.9 с; IFU mutations 2/2); ранний depth-8 FAIL (`q_ocpd_h=15`) — **artifact** несогласованного обучения EXU↔IMEM, снят A-env-7 (когерентность обучения с потоком инструкций), дефект target baseline не подтверждён; F18/`SCR1_NO_DEC_STAGE` excluded config — отдельный counterexample (A-02/OI-02). **FV-010/FV-016/EXU-side FV-009/F-018/F-019** — bounded PASS (EXU harness `fv_exu.sv`/`run_exu_formal.sh`, BMC depth 4/5, covers **32/32**, mutations **7/7**; k-induction failed → не unbounded); **FV-016** — coherent direct-target learning bounded PROVEN + **limitation witness** (EXU не сравнивает corrupt direct-BTB target) — **не закрыт**, owner decision/waiver BPU-A-025/F-016; FV-014 расширено (covers 17/17, SAFE/RVCLO/STRADDLE commit, EXU>commit; IFU mutations 2/2). Default sizes BHT1024/BTB256/IBTB64, 4-state X, FV-014 unbounded/GSHARE, FV-009 composition, unbounded IFU/EXU и утверждение assumptions A-env-1..7/A-exu-1..5 — открыты. M4 sign-off не готов |
| L1 leaf directed/random (B02–B04, B07, B09, B11, B12) — [`bp_tests_pkg`](./tb/bp_tests.md) | Реализованы; все PASS (0 mismatches, SVA failures=0). B07 расширен до 4-way BTB-алиасинга; `bp_random_test` SEED=1..4; `bp_stress_test` 20k = 249 507 проверок; **полный 1M-прогон B12: PASS, 12 355 091 проверка, 0 mismatches, SVA failures=0, 184 с** |
| L2 ISA pretests (T-C26) | **56/56 PASS**: 14 592 инструкции, 68 trap-записей, 0 mismatches, 56/56 memory images идентичны (full-trap compare, `scr1/bpd_docs/isa_tests.md`); на текущем дереве переподтверждён в M6/C29 re-run (31 с; build `2e8b8ff`, RTL identical, `ALLOW_COMMIT_MISMATCH=1`); BPU-набор — 53 теста (старые 28/28 + 13+7+4+1 новых L2 full-trap PASS, включая misaligned; L2 53/53) |
| Wait-state sweep (T-C27) | **dmem 318/318 PASS** (6 паттернов × 53, full-trap + memory compare; 53/53 на каждом) + **imem 315/318** full 6×53 (52/53 тестов × 6 = 312/312; `bpu_overlap_rvi` FAIL 3/6: `55555555`, `AAAAAAAA`, `00000000` — **подтверждённый дефект baseline RTL D-01/OI-11** (safe-class BTB steer не подавляется при `entered_high=1` под I-side wait; `scr1_pipe_ifu.sv:1059`; BPU-off CFG-02 PASS; не TB/ISS/тест; RTL не исправлялся — design-owner fix/decision; не waiver; `verification_report.md` §5.1; ранее 288/288 (6×48) + 24/24 (6×4) исторически); I-side TB fix; A-028 hold exercised |
| D-01/OI-11 (S2, OPEN) | **подтверждённый дефект baseline RTL:** early safe-class BTB steer не подавляется при `entered_high=1` под I-side wait; `bpu_overlap_rvi` 3/6 imem FAIL, imem 315/318; BPU-off CFG-02 PASS; RTL baseline не исправлялся — design-owner fix/decision (не waiver); SVA A-037 proposed |
| L2 memory-image compare (OI-07) | **53/53 PASS**: 53 образа по 1 MiB идентичны, включая trap/misaligned (full-trap); skip не требуется |
| Config matrix (M6, `sim/run_cfg.sh`) | **52/52 конфигурации build+smoke PASS** на текущем 53-тестовом наборе (`20dada3`/`0d7c20a`, 223 с, `failures=0`; CFG-01..13 + RAS8 + Q2OFF triage + все 37 валидных enable-комбинаций); CFG-01/02/09/12 — **53/53** BPU + 7 micro, CFG-13 (no RVC) — **25/25** RVC-free (28 исключены: 25 `c.*` + 3 `.word 0xE009` + `bpu_overlap_rvi`), прочие 10/10, CFG-15 6/6×37; `micro_bad=0`; retire-stream идентичен; CFG-09 == CFG-01 на всех 7 microbenchmark; CFG-12 queue2 anomaly триажирована против CFG-Q2OFF (−16.38% all agg vs queue2-baseline) — эффект глубины очереди, не BPU-регрессия. Детали — [config_matrix](../../../../bpd_docs/config_matrix.md) |
| CG-09 / code coverage (M6) | CG-09 **13/13 PASS, config-matrix merged 31/34** (13 core-UVM сборок: all-on CFG-01/09/10/11/12/RAS8 + off CFG-02..08; 4m09s, `failures=0`; закрыты все size/queue/RAS + 5 off-CP + 6 достижимых cross; 3 structural cross — proposed waivers, не одобрены; default 67-прогон = 12/34, не смешивается). Off-конфиги: guarded `tb_top` taps, config-aware RM-01 (0 mismatches), SVA только all-on. Code coverage **109/109 L2** (53 BPU + 56 ISA, 3m35s): новые 5 тестов закрыли 1 line + 1 branch point в `scr1_pipe_idu.sv` (BRANCH illegal/default, `bpu_trap_q0`), toggle +26 (+24 в scope); BPU line 95.35 / branch 95.12 / expr 92.45 / toggle **49.42**; IFU 94.57/93.79/90.35/**74.67**; EXU 91.21/88.00/79.43/**76.57**; scope 93.36/91.96/85.97/**64.58**; FSM/MC-DC не измерены (Verilator 5.055 internal error); targets §5.3 не met, uncovered триажированы — [code_coverage](../../../../bpd_docs/code_coverage.md) |
| M5 performance (in-scope) | P01–P05 + P08 (BPU-off build-local, 7 макросов) + stress: cycles **−20.32%** P01–P05 (**−23.98%** incl stress) vs BPU-off; IPC 0.615→0.771; MPKI 61.8; direction accuracy 77.3% vs 29.6% always-NT; все workload'ы быстрее, детерминизм, RVFI/memory/ISS совпадают; CG-10 **41/136** в default 67-прогоне (`cp_workload` 7/10, `x_delta` 9/50, `x_mpki` 12/60; `-a` stress 44/136; off-union 59/136 = `-a` 68 on + 8 off, off-only 25/136, default 67 on + 8 off = 57/136; 24 бина CoreMark/Embench out-of-scope, 2 structural, 51 per-workload cross — другой CFG/P09); P06/P07 out, P09 deferred; claims `bpd_docs` (Embench 87.9% и др.) не воспроизводились/не подтверждены — [performance](../../../../bpd_docs/performance.md) |
| 4-state X / C29 / CFG-14 | **PASS (sim)** — `run_x4.sh` (`20dada3`/`0d7c20a`): L1 X-bench 130/0; core all-on **59/59** (52/53 тестов, `bpu_stress` исключён; 49 plain + 10 special), **1 409 229 X-check**, xfail=0, X-инъекция 141 617 тактов (BHT 121 321 / BTB 117 217 / IBTB 133 444 / RAS 133 527); gated X BTB 106 154 / IBTB 132 451; все 59 `# xsim` command lines = плану; формальный 4-state открыт — [x4_xcheck](../../../../bpd_docs/x4_xcheck.md) |
| B10 (trace replay, P2) | Не реализован (P2); CG-12 negative — 13/13 бинов (imem_stall/both закрыты I-side wait спецпрогонами), CG-11 warm/mid/late закрыты (20/25; `late×clean` — proposed waiver) |
| Directed-тест SVA `bp_sva_directed` | Реализован; PASS: 2967 проверок, 0 расхождений, SVA failures=0 |
| Документация SVA | [assertions.md](./assertions.md): таблица 36 ID, cover-счётчики, мутационные проверки «зубов», fallback'и xsim |
| Документация покрытия | [bp_coverage.md](./tb/bp_coverage.md): таблица 13 CG → CP/cross/bins → событие → источник → hits, отличия от Appendix B, план закрытия M2/M6 |
