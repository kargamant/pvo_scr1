# Верификационное окружение предсказателя переходов SCR1

[План верификации](../../../../bpd_docs/verification_plan.md) · [Вопросы к спецификации](./verification_questions.md) · [Условия тестов](./test_conditions.md) · [Моменты выборки](./timing.md)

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
  (см. [timing](./timing.md)). Сейчас тест один — `bp_smoke`; расширение набора — M2.

## Общий харнесс на уровне ядра

```mermaid
flowchart LR
    P["hex-образ"] --> TB["tb/uvm/core/tb_top<br/>scr1_top_ahb + RVFI tap"]
    TB -->|"retire-поток"| ISS["retire_agent + sb_l2<br/>против DPI ISS"]
    TB -->|"observation-only<br/>pred_if"| PM["bp_pred_monitor"]
    PM -->|"обучение, RAS push/pop,<br/>PC, instr, steer, redirect"| RM2["bp_ref_model (RM-01)"]
    RM2 -->|"expected"| PM
    TB -->|"программа, память,<br/>EXU-разрешение"| DUT["реальное ядро<br/>(IFU + BPU + EXU)"]
```

- `pred_if` — только наблюдение: все сигналы назначаются в `tb_top` из существующих
  сигналов `i_pipe_ifu`/`i_pipe_exu`; драйверов нет.
- `bp_pred_monitor` синхронизирует RM-01 по наблюдаемым событиям обучения (BHT/BTB/IBTB)
  и RAS и сравнивает запросы BTB/BHT/BTFN/IBTB/RAS, комбинированное предсказание на голове,
  `btb_steer_req` и уравнения `steer_commit`/`steer_misfetch`/`bp_redirect_req`.
- Полный список проверок и ограничений — в [bp_pred_harness](./tb/bp_pred_harness.md).

## Разбор блоков по исходному коду

| Блок | Роль | Исходный код | Документ |
|---|---|---|---|
| `tb_bp_top`, `bp_if`, `bp_state_if` | Верх L1: DUT-блоки, шины стимула/наблюдения, срезы таблиц | [`tb_bp_top.sv`](../tb_bp_top.sv), [`bp_if.sv`](../bp_if.sv), [`bp_state_if.sv`](../bp_state_if.sv) | [tb_bp_top](./tb/tb_bp_top.md) |
| `bp_ref_model`, `bp_cfg` | RM-01: BHT/BTB/IBTB/RAS/BTFN, классификация переходов, конфигурация | [`bp_ref_pkg.sv`](../bp_ref_pkg.sv) | [bp_ref_model](./tb/bp_ref_model.md) |
| `bp_driver` | Потактовое управление входами блоков | [`bp_pkg.sv`](../bp_pkg.sv) | [bp_driver](./tb/bp_driver.md) |
| `bp_monitor` | Снятие входов и выходов каждый такт | [`bp_pkg.sv`](../bp_pkg.sv) | [bp_monitor](./tb/bp_monitor.md) |
| `bp_scoreboard` | Потактовая сверка с RM-01 и сравнение таблиц в конце теста | [`bp_pkg.sv`](../bp_pkg.sv) | [bp_scoreboard](./tb/bp_scoreboard.md) |
| `bp_coverage` | Скелет функционального покрытия | [`bp_pkg.sv`](../bp_pkg.sv) | [bp_coverage](./tb/bp_coverage.md) |
| `bp_smoke_seq`, `bp_smoke` | smoke-стимул и вердикт теста | [`bp_pkg.sv`](../bp_pkg.sv) | [bp_sequences](./tb/bp_sequences.md) |
| `pred_if`, `bp_pred_monitor` | Общий харнесс предсказателя на уровне ядра | [`pred_if.sv`](../pred_if.sv), [`bp_pred_pkg.sv`](../bp_pred_pkg.sv) | [bp_pred_harness](./tb/bp_pred_harness.md) |
| Скрипты сборки/запуска | `run.sh` L1, `run.sh` core UVM, `build_l2.sh`/`run_l2.sh` | [`run.sh`](../run.sh), [`core/run.sh`](../../core/run.sh), [`sim/bpu_l2`](../../../../sim/bpu_l2) | [scripts](./tb/scripts.md) |

## Подход и источники ожиданий

- **Ожидания** — план верификации Rev 1.0, закоммиченные README/документы измерений и
  уточнения из [вопросов](./verification_questions.md). При расхождении спецификации и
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
| L1 leaf env: `bp_smoke` (reset, idle, query, BHT/BTB/IBTB/RAS train, table compare) | PASS: 2568 проверок, 0 расхождений |
| RM-01: конфигурируемая модель и `bp_cfg` | Реализовано; дефолтная конфигурация BHT 1024/10, BTB 256/8, IBTB 64/6, RAS 4 |
| Core-харнесс: RM-сверка запросов, combined prediction, steer/redirect | PASS на `bpu_safe`, `bpu_rvclo`, `bpu_straddle`, `bpu_ibtb`, `bpu_btb_alias`, `bpu_bht_weak`, `bpu_ras` |
| Полная модель покрытия 13 CG | Не реализована; в L1 только скелет, в core-мониторе — без покрытия |
| SVA (36) и formal (14) | Не реализованы |
| Остальные тесты B02–B16, прогон матрицы конфигураций | В работе |
