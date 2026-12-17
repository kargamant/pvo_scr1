# Formal harness BPU (M4 / BPU-FV-001..014)

Воспроизводимый формальный стенд для листовых блоков BPU (`scr1_pipe_bht`, `scr1_pipe_btb`,
`scr1_pipe_ibtb`, `scr1_pipe_ras`) на Yosys 0.71 + `yosys-smtbmc` + z3 5.4.1. RTL baseline
`scr1/src/**` не изменяется; всё новое — в этой директории.

Подробный отчёт, таблица FV-001..014, мутации и ограничения: [`REPORT.md`](./REPORT.md).
Лог последнего прогона: [`RESULTS.log`](./RESULTS.log).

## Запуск

```bash
# PATH должен содержать ~/.local/bin (yosys, yosys-smtbmc, z3)
cd <repo-root>/pvo_verif_bpd/scr1/bpd_docs/formal
./run_formal.sh

# дополнительно попробовать дефолтные размеры (могут уйти в timeout):
WITH_DEFAULT=1 ./run_formal.sh
```

Ожидаемый результат основного прогона: `FORMAL_RUN: PASSED` (листовые BMC+induction,
все cover-трассы, 4/4 мутации пойманы). Код возврата 0 — только при отсутствии FAIL/MISSED.

## Файлы

| Файл | Назначение |
|---|---|
| [`fv_bht.sv`](./fv_bht.sv) | Miter/модель BHT: FV-001, FV-002, FV-012 (BHT) |
| [`fv_btb.sv`](./fv_btb.sv) | Miter/модель BTB: FV-003, FV-004, FV-005, FV-012 (BTB) |
| [`fv_ibtb.sv`](./fv_ibtb.sv) | Miter/модель IBTB: FV-013, FV-012 (IBTB) |
| [`fv_ras.sv`](./fv_ras.sv) | Miter/модель RAS: FV-006, FV-012 (RAS) |
| [`rtl_prepare.py`](./rtl_prepare.py) | Представленческие копии RTL в `/tmp` (RTL не меняется) |
| [`run_formal.sh`](./run_formal.sh) | Сборка smt2, BMC, k-induction, covers, мутации |
| [`RESULTS.log`](./RESULTS.log) | Лог эталонного прогона (версии, времена, статусы) |
| [`REPORT.md`](./REPORT.md) | Отчёт: результаты, assumptions, ограничения, остатки M4 |

## Конфигурации

В основном прогоне: BHT `P_SIZE=16`, BTB `P_SIZE=8`, IBTB `P_SIZE=8`, RAS `P_DEPTH=4`
(дефолтная глубина RAS). FV-007..011 и FV-014 (интеграция IFU/EXU) не реализованы и
помечены в отчёте как NOT PROVEN; дефолтные размеры BHT/BTB/IBTB не завершены по времени
z3 (задокументировано в `REPORT.md`).
