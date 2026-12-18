# Formal harness BPU (M4 / BPU-FV-001..016)

Воспроизводимый формальный стенд для листовых блоков BPU (`scr1_pipe_bht`, `scr1_pipe_btb`,
`scr1_pipe_ibtb`, `scr1_pipe_ras`) и интеграционного miter для `scr1_pipe_ifu` на Yosys 0.71 +
`yosys-smtbmc` + z3 5.4.1. RTL baseline `scr1/src/**` не изменяется; всё новое — в этой
директории.

Подробный отчёт, таблица FV-001..016 (включая FV-014 safe/prio и FV-016
coherent-training/limitation), мутации, триаж RAS и ограничения:
[`REPORT.md`](./REPORT.md). Логи: [`RESULTS.log`](./RESULTS.log) (листовой прогон),
[`RESULTS_extra.log`](./RESULTS_extra.log) (триаж RAS, интеграция IFU, дефолтные размеры),
[`RESULTS_exu.log`](./RESULTS_exu.log) (EXU training harness: FV-010, EXU-side FV-009/F-016/F-018/F-019).

## Запуск

```bash
# PATH должен содержать ~/.local/bin (yosys, yosys-smtbmc, z3)
cd <repo-root>/pvo_verif_bpd/scr1/bpd_docs/formal
./run_formal.sh                # листовые BMC+induction (RAS 2/4/8), covers, 4 мутации
# опционально попробовать дефолтные размеры (могут уйти в timeout):
WITH_DEFAULT=1 ./run_formal.sh

./run_integration.sh           # IFU miter, target config: DEPTH=8 BMC + 17 covers (depth 10) + 2 мутации (~10 мин) -> PASSED (bounded)
DEPTH=6 ./run_integration.sh   # BMC depth 6 + covers -> PASSED (bounded, НЕ unbounded)
DEPTH=10 ./run_integration.sh  # BMC depth 10 (~330 с в этом проходе) + covers
WITH_COV=0 ./run_integration.sh # BMC-only (например, sweep глубин 6..10 без cover-прогона)
WITH_MUT=0 ./run_integration.sh # без IFU-мутаций

./run_exu_formal.sh            # EXU training harness: BMC depth 4 + 32 covers (depth 5) + 7 мутаций (~2 мин)
DEPTH=5 ./run_exu_formal.sh    # BMC depth 5 -> PASSED (bounded, ~2–3 мин) + 32 covers + 7 мутаций
WITH_IND=1 ./run_exu_formal.sh # дополнительно попытаться k-induction (-i -t 2); не доказано
```

Ожидаемый результат `./run_formal.sh`: `FORMAL_RUN: PASSED` (листовые BMC+induction,
все cover-трассы, 4/4 мутации пойманы). Код возврата 0 — только при отсутствии FAIL/MISSED.
`run_integration.sh` собирает IFU с `-DSCR1_CFG_RV32IMC_MAX` (целевой baseline,
`SCR1_NO_DEC_STAGE` не определён) и проверяет это по smt2; с A-env-1..7 BMC проходит на
depth 6, 7, 8, 9, 10 (bounded). В этом проходе перепроверены key-глубины: depth 8 — 52.5 с,
depth 10 — 327.4 с (BMC-only); depth 6/7/9 PASS получены в прошлом проходе на harness без
FV-014-расширения и в этом проходе не перезапускались. Covers: 17/17 на `COV_DEPTH=10` (SAFE/RVCLO/STRADDLE commit covers +
EXU-priority, плюс исходные 13; в этом проходе cover-прогон занял 497.9 с, straddle-commit
достигается на поздних шагах — в предыдущем проходе шаг 9). Мутации: 2/2 (rvclo_nosteer,
safe_ends_position) на `MUT_DEPTH=4`. `COV_TIMEOUT` по умолчанию 600 с: при параллельной
нагрузке z3 cover-прогон может не уложиться (наблюдался таймаут 420 с, 15/17; одиночный
прогон проходит 17/17).

## Файлы

| Файл | Назначение |
|---|---|
| [`fv_bht.sv`](./fv_bht.sv) | Miter/модель BHT: FV-001, FV-002, FV-012 (BHT) |
| [`fv_btb.sv`](./fv_btb.sv) | Miter/модель BTB: FV-003, FV-004, FV-005, FV-012 (BTB) |
| [`fv_ibtb.sv`](./fv_ibtb.sv) | Miter/модель IBTB: FV-013, FV-012 (IBTB) |
| [`fv_ras.sv`](./fv_ras.sv) | Miter/модель RAS: FV-006, FV-012 (RAS) |
| [`fv_ifu.sv`](./fv_ifu.sv) | Интеграционный miter реального `scr1_pipe_ifu` (bounded): FV-007, FV-008, FV-009(IFU), FV-011, **FV-014 (расширено: SAFE/RVCLO/STRADDLE commit, классы/приоритеты/abort)**, reset-часть FV-012 |
| [`fv_exu.sv`](./fv_exu.sv) | Harness реального `scr1_pipe_exu` + `scr1_pipe_idu` + IALU/LSU + малых BTB/IBTB (bounded): **FV-010** (training только на retired control transfer; инварианты индекса/полей BHT/BTB/IBTB), **FV-016** (когерентное обучение direct jump/branch + witness ограничения corrupt/mismatch BTB target), EXU-side FV-009/F-018/F-019, reset EXU |
| [`rtl_prepare.py`](./rtl_prepare.py) | Представленческие/конфигурационные копии RTL в `/tmp` (RTL не меняется): `bht`, `btb`, `ibtb`, `ras`, `ras_inc`, `ifu`, `ifu_inc`, `search_ms1` (синтаксическая правка мёртвого include для EXU-сборки) |
| [`run_formal.sh`](./run_formal.sh) | Листовые: сборка smt2, BMC, k-induction, covers, мутации |
| [`run_integration.sh`](./run_integration.sh) | IFU miter: сборка smt2 с probe-шинами, BMC (bounded), covers (17), 2 мутации FV-014, опционально `WITH_COV=0`/`WITH_MUT=0`/`WITH_IND=1` |
| [`run_exu_formal.sh`](./run_exu_formal.sh) | EXU harness: сборка smt2 (target config, default BHT idx width 10, BTB8/IBTB8), BMC, covers (32), 7 мутаций (включая FV-016 btb_target_direct/direct_mispredict), опционально `WITH_IND=1` |
| [`RESULTS_exu.log`](./RESULTS_exu.log) | Лог EXU-прогона: версии, provenance, BMC depth 4/5, covers 32/32, 7 мутаций |
| [`RESULTS.log`](./RESULTS.log) | Лог эталонного листового прогона (версии, времена, статусы) |
| [`RESULTS_extra.log`](./RESULTS_extra.log) | Триаж RAS `P_DEPTH=2`, IFU-контрпример, попытки дефолтных размеров; §5 — прогоны HEAD `20dada3` (depth 8/10, 17/17 covers, 2/2 мутации), §6 — история |
| [`REPORT.md`](./REPORT.md) | Отчёт: результаты, assumptions, ограничения, остатки M4 |

## Конфигурации

В основном листовом прогоне: BHT `P_SIZE=16`, BTB `P_SIZE=8`, IBTB `P_SIZE=8`,
RAS `P_DEPTH=2/4/8`. Интеграционный IFU miter: BHT 16, BTB 8, IBTB 8, RAS 4, целевая
конфигурация `-DSCR1_CFG_RV32IMC_MAX` (`SCR1_NO_DEC_STAGE` не определён).
Дефолтные размеры BHT/BTB/IBTB (`1024/256/64`) не доказаны — таймауты z3 (см.
`REPORT.md` §6). Интеграционные результаты — только **bounded** BMC: в target config
с A-env-1..7 PASS на depth 6/7/8/9/10 (bounded), covers 17/17 на depth 10; depth-8
контрпример, полученный до A-env-7, оказался artifact'ом несогласованного обучения
BTB/IBTB (target ≠ фактическая цель инструкции; см. `REPORT.md` §5). F18-контрпример
(custom config с `SCR1_NO_DEC_STAGE`) — исключённая конфигурация.

EXU harness (`fv_exu.sv`, `run_exu_formal.sh`) — **bounded**: BMC depth 4 (4.3 с) и depth 5
(160.3 с) PASS; covers 32/32 на depth 5 (51.6–52.8 с); 7/7 мутаций пойманы. Проверены FV-010 (BHT/BTB/IBTB training
только на retired control transfer; `bht_upd_index == PC[10:1]`; поля BTB;
`btb_bht_index` stored = `PC[10:1]`; IBTB training/цель; запрет обучения на
trap/исключениях/не-retired), FV-016 (когерентное обучение direct jump/branch:
`btb_upd_target == jb_new_pc`; stored target == разрешённая цель; direct taken jump
`bp_mispredict == 0`; **ограничение**: corrupt/mismatch BTB target для direct
transfer не обнаруживается EXU — warranty/owner decision BPU-A-025/F-016, FV-016 не
закрыт), EXU-side FV-009/F-018/F-019 и reset EXU. Это **не unbounded**; BHT-таблица
(1024) в harness не инстанцируется; BTB/IBTB инстанцируются малыми (`P_SIZE=8`, IBTB
tag/index `PC[3:1]/PC[31:4]`), дефолтная формула IBTB `PC[6:1]/PC[31:7]` следует из
параметра RTL (формально на 64 записях не доказана); k-induction не доказан; 4-state X
не проверялся. Подробности — `REPORT.md` §5b.
