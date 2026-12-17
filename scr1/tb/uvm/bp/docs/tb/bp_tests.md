# bp_tests_pkg — L1 leaf-directed/random tests (T-B02..B04, B07, B09, B11, B12)

[Обзор окружения](../environment.md) · [Условия тестов](../test_conditions.md) · [Исходный код](../../bp_tests_pkg.sv)

`bp_tests_pkg` добавляет UVM-тесты L1 для листовых блоков (по change order CO-01 плана
Rev. 1.1; интегрированные B05/B06/B08/B13–B16 проверяются core-харнессом). Все тесты
используют тот же `bp_env`/`bp_ref_model`/`bp_scoreboard`: стимул — детерминированные
циклы `bp_cycle`, проверка — RM-01 потактово и полное сравнение таблиц в `check_phase`,
SVA-набор BPU-A-001..011/019/031/032. Последовательность `bp_leaf_seq` содержит общие
хелперы (`bht_step`, `btb_step`, `ibtb_step`, `ras_step`, `btf_step`, `reset_dut`).

| Тест (ID) | Сценарий (`SC_*`) | Конкретные условия |
|---|---|---|
| `bp_smoke` (B01) | `bp_smoke_seq` | 12 циклов: reset, idle/query, BHT warm, BTB/IBTB train+query, RAS push/top/pop; 2568 проверок |
| `bp_loop_directed` (B02) | `SC_LOOP` | BHT: 4×taken → 11, затем taken/NT-выход (11→10→01→00); BTFN: backward/forward beq, jal, c.beqz, RVI-инструкция с BHT taken/NT; BTB: cold miss, train+hit, tag-miss; 25 тактов стимула (+10 холостых до `#100ns`) |
| `bp_pattern_directed` (B03) | `SC_PATTERN` | BHT: TT/TN/NT/NN, alternating (6 пар), длинная серия taken, насыщение; BTFN на обученных/необученных входах; BTB: safe/unsafe cond и jump/rvclo; 47 тактов (+10 холостых) |
| `bp_callret_directed` (B04) | `SC_CALLRET` | RAS: unmatched pop на пустом стеке, push-цепочка depth 1..6 (overflow), 7 pop (underflow), push+pop в одном такте (replace top), flush; BTFN для jal/jalr/c.jal/c.jr; 41 такт (+10 холостых) |
| `bp_alias_directed` (B07) | `SC_ALIAS` | BTB: 4-way alias — `0x200/0x600/0xA00/0xE00` (один индекс `pc[9:2]`, разные теги), hit/miss/overwrite; BHT: `0x400`/`0xC00` (один `PC[10:1]`); IBTB: `0x300`/`0x380` (один полусловный индекс, разные теги); BTFN на алиасах; ~30 тактов (+10 холостых) |
| `bp_reset_directed` (B09) | `SC_RESET` | train BHT/BTB/IBTB/RAS → mid-operation reset 2 цикла → idle → post-reset чтения (untrained/miss/empty) → retrain; 27 тактов (+10 холостых) |
| `bp_random_test` (B11) | `SC_RANDOM` | детерминированный LCG (`SEED`, по умолчанию 1; `CYCLES`, по умолчанию 600): BHT/BTB/IBTB/RAS/BTFN случайные операции, reset-инъекция каждые 257 циклов; 1000 циклов × SEED=1..4 проверены |
| `bp_stress_test` (B12) | `SC_STRESS` | тот же LCG-поток, по умолчанию **1 000 000 циклов** (`CYCLES=<n>` для быстрого прогона); stress-режим сужает рабочие множества индексов/PC (`idx_max=31`, `pc_max=127`) для экстремального алиасинга; план B12 — long random ≥1M циклов; `SEED=7` |

Запуск и результаты:

```bash
# из scr1/tb/uvm/bp
./run.sh build
./run.sh run UVM_TESTNAME=bp_loop_directed
./run.sh run UVM_TESTNAME=bp_pattern_directed
./run.sh run UVM_TESTNAME=bp_callret_directed
./run.sh run UVM_TESTNAME=bp_alias_directed
./run.sh run UVM_TESTNAME=bp_reset_directed
./run.sh run UVM_TESTNAME=bp_random_test SEED=2 CYCLES=1000
./run.sh run UVM_TESTNAME=bp_stress_test SEED=7 CYCLES=20000   # быстрый; default 1M
```

На момент добавления: все L1 тесты PASS, 0 mismatches, `BPU_SVA_SUMMARY L1 failures=0`;
`bp_stress_test` (20k циклов, ~10 с) — 181 788 проверок, skeleton coverage 100%;
`bp_random_test` seed 1/2/3/4 — 0 mismatches. **Полный 1M-прогон B12** (`SEED=7`, stress-режим
с суженными индексами): PASS, **12 355 091 проверка, 0 mismatches, SVA failures=0**,
100% skeleton coverage, 184 с (xsim); для быстрой проверки используй `CYCLES=20000`.

## Ограничения

- L1-тесты проверяют листовые блоки и их интерфейсы; интегрированная логика (очередь,
  steer-классы, head-priority, redirect) — core-харнесс и маппинг §4.3 (CO-01).
- Скелетное покрытие L1 (`bp_coverage`) — не целевая 13-CG модель §5; та модель сэмплируется
  core-монитором (следующий шаг M2).
- `bp_random_test`/`bp_stress_test` — не самопроверяющиеся программы: их эталон — RM-01
  (для L1 это полноценная проверка каждого выхода/таблицы).
