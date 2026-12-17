# tb_bp_top, bp_if, bp_state_if — верх блочного окружения

[Обзор окружения](../environment.md) · [Исходный код](../../tb_bp_top.sv) · [bp_if](../../bp_if.sv) · [bp_state_if](../../bp_state_if.sv)

`tb_bp_top` инстанцирует пять листовых блоков предсказателя и запускает UVM-тест
(`run_test()`, имя теста — плюсарг `UVM_TESTNAME`). RTL-модули не изменяются; параметры
блоков берутся из `scr1_arch_description.svh` (`SCR1_BP_BHT_SIZE`, `..._BTB_SIZE`,
`..._IBTB_SIZE`, `SCR1_RAS_DEPTH`).

## Что внутри

| Элемент | Назначение |
|---|---|
| `bp_if bp` | Стимул и наблюдаемые выходы: BHT (2 порта чтения + обучение), BTB (запрос + обучение), IBTB (запрос + обучение), RAS (push/pop/flush), BTFN (instr/pc/vd + BHT-чтение). Индексные шины 32-битные; к DUT подключаются младшие `SCR1_*_IDX_W` бит. |
| `bp_state_if state` | Плоские срезы таблиц DUT максимальных размеров: BHT valid/sat (4096 записей), BTB (256: valid, tag, target, safe, is_cond, rvclo, bht_index), IBTB (64: valid, tag, target), RAS (8: valid, ra). Заполняются `generate`-циклами; записи вне конфигурации равны 0. |
| `btb_bht_index_w` | Явное расширение 10-битного `btb_bht_index_q` до 32-битной шины `bp_if` (без него старшие биты остаются Z). |
| `initial` | Создаёт `bp_cfg` из параметров заголовка, кладёт `bp_cfg`, `bp_vif`, `bp_state_vif` в `uvm_config_db`, вызывает `run_test()`. |
| `u_bp_assertions` | Модуль [`bp_assertions`](../../bp_assertions.sv): SVA BPU-A-001..011/019/031/032 по `bp_if`/`bp_state_if`; наблюдение только, RTL не меняется. Подробно — [assertions](../assertions.md). |

## Границы L1

L1 проверяет **листовые структуры** и их комбинационное поведение (BTFN/BHT/BTB/IBTB/RAS).
Логика очереди, head-предсказания, steer и приоритетов редиректов живёт в `scr1_pipe_ifu`
и в L1 не инстанцируется — её покрывает общий харнесс на уровне ядра
([bp_pred_harness](./bp_pred_harness.md)). Это осознанная граница M1/M2: L1 даёт быстрый и
точный unit-контроль таблиц и декодера, core-харнесс — интеграционное поведение.
