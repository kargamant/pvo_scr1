# bp_scoreboard — сверка с RM-01 и сравнение таблиц

[Обзор окружения](../environment.md) · [Исходный код](../../bp_pkg.sv) · [bp_ref_model](./bp_ref_model.md) · [timing](../timing.md)

`bp_scoreboard` — `uvm_subscriber #(bp_cycle)`: получает по одной транзакции за такт,
продвигает RM-01 по наблюдаемым входам и сравнивает с DUT. В `build_phase` берёт `bp_cfg` и
`bp_state_vif`, вызывает `m.configure(cfg)`.

## Потактовая сверка (`write`)

1. Если `rst_n=0` — `m.reset()`; иначе применяет снятые входы обучения: BHT (если
   `bht_upd_vd`), BTB (`btb_upd_vd` + поля), IBTB (`ibtb_upd_vd`), затем `ras_update` по
   `ras_push`/`ras_pop`/`ras_link`.
2. Сравнивает комбинационные выходы **после** фронта:

| Объект | Проверяемые поля | Условие |
|---|---|---|
| BHT, порт 1 | `bht_valid`, `bht_taken` | `valid` всегда; `taken` при `exp valid=1` |
| BHT, порт 2 | `bht_valid2`, `bht_taken2` | аналогично; индекс — по сохранённому в BTB `bht_index` |
| BTFN | `btf_predict_taken`, `btf_predict_pc`, `btf_is_branch` | всегда; вход `vd`, PC/инструкция и BHT-чтение — наблюдаемые |
| BTB | `btb_hit`; при попадании — `target`, `safe`, `is_cond`, `rvclo`, `bht_index` | поля только при `exp hit=1` |
| IBTB | `ibtb_hit`; при попадании — `target` | `target` только при `hit=1` |
| RAS | `ras_valid`; при `valid=1` — `ras_data` | `data` только при `valid=1` |

Сравнения строгие (`===`): X/Z на значимом поле — ошибка. Для `btb_bht_index_o` (32-битная
шина) ожидание — 32-битное значение RM.

## Сравнение таблиц в конце теста (`check_phase`)

После `run_phase`, когда обновлений больше нет, по `bp_state_if` сравниваются **все**
записи в пределах `bp_cfg`:

- BHT: `valid` и `sat` — для всех `bht_size` записей;
- BTB: `valid` для всех; при `valid=1` — `tag`, `target`, `safe`, `is_cond`, `rvclo`,
  `bht_index`;
- IBTB: `valid` для всех; при `valid=1` — `tag`, `target`;
- RAS: `valid` для всех; при `valid=1` — `ra`.

Данные невалидных записей не сравниваются: массивы тегов/целей BTB/IBTB не сбрасываются
RTL и могут быть X. Это закрывает требование плана о сравнении содержимого таблиц (TP-062).

## Negative-control мутации (`+BP_MODEL_MUTATE`, TP-064)

`build_phase` читает опциональный плюсарг `+BP_MODEL_MUTATE=<kind>` (по умолчанию/`none` — off;
неизвестный kind → `uvm_fatal`) и передаёт его в `bp_ref_model.mut`; `+BP_MODEL_MUTATE=none`
или отсутствие плюсарга не меняют ни один чек (0 mismatches). Виды per-block
(`bht`/`btb`/`ibtb`/`ras`/`btfn`) меняют ожидания модели на лету; виды `table_bht`/`table_btb`/
`table_ibtb`/`table_ras` портят только копию ожидаемой таблицы в `check_phase` (per-cycle
выходы не меняются). Детали и матрица — [bp_ref_model](./bp_ref_model.md) и `proposals/MUT.md`.
Это negative-control режим: он не используется для покрытия и не входит в штатные прогоны.

## Диагностика и счётчики

- `chk(cond, msg)` увеличивает `n_checks`; при нарушении — `n_err++` и `uvm_error("BP/SB",
  ...)` (первые 20 сообщений), в тексте — DUT/expected и ключевой контекст (индекс/PC).
- `report_phase` печатает `n_checks`, `n_err`, `mutation=<kind>` и `model_fault_hits=<n>` с
  пометкой о сравнении таблиц.
- `bp_smoke` выносит вердикт в `report_phase` (после `check_phase`), поэтому ошибки
  сравнения таблиц влияют на PASS/FAIL.
