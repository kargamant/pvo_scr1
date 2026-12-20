# bp_ref_model, bp_cfg — эталонная модель RM-01

[Обзор окружения](../environment.md) · [Исходный код](../../bp_ref_pkg.sv) · [bp_scoreboard](./bp_scoreboard.md)

`bp_ref_model` — независимая поведенческая модель предсказателя, написанная по
спецификации (план §2.4). С RTL её не связывает ничего, кроме одинаковых входов и
контрактных правил; предсказания DUT в модель не подаются.

## `bp_cfg`

| Поле | По умолчанию | Смысл |
|---|---|---|
| `bht_size`, `bht_w` | 1024, 10 | Число записей BHT и ширина индекса |
| `btb_size`, `btb_w` | 256, 8 | Число записей BTB и ширина индекса (тег = `PC[31:btb_w+2]`) |
| `ibtb_size`, `ibtb_w` | 64, 6 | Число записей IBTB и ширина полусловного индекса |
| `ras_depth` | 4 | Глубина RAS |

`bp_cfg` создаётся в `tb_bp_top` из параметров `SCR1_BP_*`; `configure(cfg)` выделяет
динамические массивы и вызывает `reset()`. `sprint()` печатается в лог при старте.

## Модель

| Метод | Поведение |
|---|---|
| `reset()` | Очищает valid/sat BHT, valid-биты BTB/IBTB, стек RAS; данные обнуляются. |
| `bht_read(idx)` / `bht_update(idx, taken)` | Чтение по индексу; первый исход необученной записи → `10`/`01`, далее ±1 с насыщением на `11`/`00`; `valid` залипает. |
| `btb_read(pc)` / `btb_update(pc, target, safe, is_cond, rvclo)` | Индекс `PC[btb_w+1:2]`, тег `PC[31:btb_w+2]`; поля valid/target/safe/is_cond/rvclo/bht_index (`PC[bht_w:1]`). |
| `ibtb_read(pc)` / `ibtb_update(pc, target)` | Индекс `PC[ibtb_w:1]`, тег `PC[31:ibtb_w+1]`; поля valid/target. |
| `ras_update(flush, push, pop, data)` | Сдвиговый LIFO: push при полном стеке вытесняет нижнюю запись; pop на пустом делает вершину невалидной; одновременные push+pop заменяют вершину; flush очищает стек (в интеграции не используется). |
| `btfn_eval(instr, pc, vd, bht_valid, bht_taken)` | Декодирование RVI/RVC переходов, `PC+imm`, статическое направление (назад — taken, вперёд — NT) при необученном BHT, иначе `bht_taken`; стробирование `vd`. |
| `classify(instr)` | `is_call` / `is_return` / `is_ind` по ABI `x1`/`x5` и RVI/RVC кодировкам — для комбинированного предсказания (`RAS > IBTB > BTFN`) и проверок обучения RAS. |

## Принципы

- Модель **не читает RTL** и не использует внутренние сигналы; входы — только наблюдаемые
  стимулы/события.
- Обновления состояния в L1 и core-харнессе применяются в том же порядке, что и в RTL:
  импульс обучения BHT/BTB/IBTB, затем push/pop RAS; при `rst_n=0` — `reset()`.
- Индексы и теги считаются сдвигами/масками, поэтому модель работает для любого `bp_cfg`
  по **размерам и глубинам** таблиц (BHT/BTB/IBTB/RAS); enable-переключатели (`SCR1_BPRED_EN`,
  `SCR1_BP_*_EN`, глубина очереди) в `bp_cfg` пока не входят — проверена только дефолтная
  конфигурация, матрица enable-комбинаций относится к M6.

## Negative-control мутации RM-01 (`+BP_MODEL_MUTATE`, TP-064 / BPU-RISK-01)

Только для проверки чувствительности scoreboard/table compare; **по умолчанию выключено**
(`none`/отсутствие плюсарга) и на штатные прогоны/покрытие не влияет (+0 бинов, тесты L1 не
менялись, дефолтный прогон даёт те же 0 mismatches). Плюсарг читает `bp_scoreboard::build_phase`
(L1); core-харнесс (`bp_pred_pkg`) его не читает и остаётся с `MUT_NONE`. Каждая мутация
инъектирует одну ошибку в вычисление модели или в копию ожидаемой таблицы при сравнении;
DUT и логика PASS/FAIL не подменяются. Счётчик `model_fault_hits` в отчёте `BP/SB` показывает,
сколько раз ошибка реально активировалась.

| `+BP_MODEL_MUTATE=` | Где инъекция | Что ловится |
|---|---|---|
| `bht` | `bht_read`: инверсия `taken` на валидной записи | per-cycle `BHT taken` mismatch (loop/pattern/random) |
| `btb` | `btb_read`: `target ^ 4` при попадании | per-cycle `BTB target` mismatch (loop/alias) |
| `ibtb` | `ibtb_read`: `target ^ 4` при попадании | per-cycle `IBTB target` mismatch (alias) |
| `ras` | `ras_update`: `data ^ 4` при push | per-cycle `RAS data` mismatch (callret/random) |
| `btfn` | `btfn_eval`: инверсия `cond_taken` для условных переходов | per-cycle `BTFN taken` mismatch (loop/pattern) |
| `table_bht` | `check_phase`: порча копии ожидаемой таблицы BHT (`sat ^ 01` первой valid-записи; иначе инверсия `valid[0]`) | end-of-test `BHT state ...` mismatch; per-cycle outputs не меняются |
| `table_btb` | `check_phase`: `target ^ 4` первой valid-записи BTB (иначе инверсия `valid[0]`) | end-of-test `BTB state target[...]` mismatch |
| `table_ibtb` | `check_phase`: `target ^ 4` первой valid-записи IBTB (иначе инверсия `valid[0]`) | end-of-test `IBTB state target[...]` mismatch |
| `table_ras` | `check_phase`: `ra ^ 4` первой valid-записи RAS (иначе инверсия `valid[0]`) | end-of-test `RAS state ...` mismatch |

`table_*` — это именно чувствительность end-of-test table compare: per-cycle выходы модели не
меняются, поэтому такой прогон ловится только в `check_phase` (1 mismatch). Пример:
`run.sh run UVM_TESTNAME=bp_loop_directed BP_MODEL_MUTATE=table_bht` →
`BHT state sat[64]: dut=00 exp=01`, rc=1. Мутация блока, не задействованного сценарием,
проходит (например, `btb` на `bp_callret_directed`), что подтверждает: ловится расхождение, а
не любая мутация. Матрица и логи — `proposals/MUT.md` / `/tmp/mut_*`.
