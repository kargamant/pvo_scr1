# Formal harness BPU (M4 / BPU-FV-001..014)

Воспроизводимый формальный стенд для листовых блоков BPU (`scr1_pipe_bht`, `scr1_pipe_btb`,
`scr1_pipe_ibtb`, `scr1_pipe_ras`) и интеграционного miter для `scr1_pipe_ifu` на Yosys 0.71 +
`yosys-smtbmc` + z3 5.4.1. RTL baseline `scr1/src/**` не изменяется; всё новое — в этой
директории.

Подробный отчёт, таблица FV-001..014, мутации, триаж RAS и ограничения:
[`REPORT.md`](./REPORT.md). Логи: [`RESULTS.log`](./RESULTS.log) (листовой прогон),
[`RESULTS_extra.log`](./RESULTS_extra.log) (триаж RAS, интеграция IFU, дефолтные размеры).

## Запуск

```bash
# PATH должен содержать ~/.local/bin (yosys, yosys-smtbmc, z3)
cd <repo-root>/pvo_verif_bpd/scr1/bpd_docs/formal
./run_formal.sh                # листовые BMC+induction (RAS 2/4/8), covers, 4 мутации
# опционально попробовать дефолтные размеры (могут уйти в timeout):
WITH_DEFAULT=1 ./run_formal.sh

./run_integration.sh           # IFU miter, target config (-DSCR1_CFG_RV32IMC_MAX), DEPTH=8 -> PASSED (bounded)
DEPTH=6 ./run_integration.sh   # BMC depth 6 + covers -> PASSED (bounded, НЕ unbounded)
DEPTH=9 ./run_integration.sh   # BMC depth 9 -> PASSED (bounded)
```

Ожидаемый результат `./run_formal.sh`: `FORMAL_RUN: PASSED` (листовые BMC+induction,
все cover-трассы, 4/4 мутации пойманы). Код возврата 0 — только при отсутствии FAIL/MISSED.
`run_integration.sh` собирает IFU с `-DSCR1_CFG_RV32IMC_MAX` (целевой baseline,
`SCR1_NO_DEC_STAGE` не определён) и проверяет это по smt2; с A-env-1..7 BMC проходит на
depth 6, 7, 8, 9, 10 (bounded; depth 10 ~216 с). Covers: 13/13 на `COV_DEPTH=10` (~301 с;
cover straddle-commit достигнут на шаге 9). `COV_TIMEOUT` по умолчанию 420 с.

## Файлы

| Файл | Назначение |
|---|---|
| [`fv_bht.sv`](./fv_bht.sv) | Miter/модель BHT: FV-001, FV-002, FV-012 (BHT) |
| [`fv_btb.sv`](./fv_btb.sv) | Miter/модель BTB: FV-003, FV-004, FV-005, FV-012 (BTB) |
| [`fv_ibtb.sv`](./fv_ibtb.sv) | Miter/модель IBTB: FV-013, FV-012 (IBTB) |
| [`fv_ras.sv`](./fv_ras.sv) | Miter/модель RAS: FV-006, FV-012 (RAS) |
| [`fv_ifu.sv`](./fv_ifu.sv) | Интеграционный miter реального `scr1_pipe_ifu` (bounded): FV-007, FV-008, FV-009(IFU), FV-011, FV-014, reset-часть FV-012 |
| [`rtl_prepare.py`](./rtl_prepare.py) | Представленческие/конфигурационные копии RTL в `/tmp` (RTL не меняется): `bht`, `btb`, `ibtb`, `ras`, `ras_inc`, `ifu`, `ifu_inc` |
| [`run_formal.sh`](./run_formal.sh) | Листовые: сборка smt2, BMC, k-induction, covers, мутации |
| [`run_integration.sh`](./run_integration.sh) | IFU miter: сборка smt2 с probe-шинами, BMC (bounded), covers, опционально `WITH_IND=1` |
| [`RESULTS.log`](./RESULTS.log) | Лог эталонного листового прогона (версии, времена, статусы) |
| [`RESULTS_extra.log`](./RESULTS_extra.log) | Триаж RAS `P_DEPTH=2`, IFU-контрпример, попытки дефолтных размеров |
| [`REPORT.md`](./REPORT.md) | Отчёт: результаты, assumptions, ограничения, остатки M4 |

## Конфигурации

В основном листовом прогоне: BHT `P_SIZE=16`, BTB `P_SIZE=8`, IBTB `P_SIZE=8`,
RAS `P_DEPTH=2/4/8`. Интеграционный IFU miter: BHT 16, BTB 8, IBTB 8, RAS 4, целевая
конфигурация `-DSCR1_CFG_RV32IMC_MAX` (`SCR1_NO_DEC_STAGE` не определён).
Дефолтные размеры BHT/BTB/IBTB (`1024/256/64`) не доказаны — таймауты z3 (см.
`REPORT.md` §6). Интеграционные результаты — только **bounded** BMC: в target config
с A-env-1..7 PASS на depth 6/7/8/9/10 (bounded), covers 13/13 на depth 10; depth-8
контрпример, полученный до A-env-7, оказался artifact'ом несогласованного обучения
BTB/IBTB (target ≠ фактическая цель инструкции; см. `REPORT.md` §5). F18-контрпример
(custom config с `SCR1_NO_DEC_STAGE`) — исключённая конфигурация.
