# Отчёт: формальная верификация BPU (M4, BPU-FV-001..014)

**Статус:** частичное закрытие M4. Доказаны (unbounded) листовые свойства BHT, BTB, IBTB, RAS
на малых конфигурациях (RAS — на дефолтной глубине); FV-012 закрыто только для листовых
блоков (2-state reset); интеграционные свойства FV-007..011 и FV-014 **не доказаны**.
M4 sign-off не готов — см. «Остатки до M4».

## 1. База, инструменты, границы

- Worktree: `<repo-root>/pvo_verif_bpd`, ветка `verif_bpd`, RTL baseline `bpd@8b25359` (same RTL as `8749fb1`; verified at `81b3d72`)
  (`scr1/src/**` не изменялся; sha256 проверены и совпадают с `bpd@8b25359`).
  Во время работы другие агенты двигали HEAD ветки (доки/скрипты вне `scr1/src`), поэтому
  `repo_head` в [`RESULTS.log`](./RESULTS.log) — текущий HEAD на момент запуска; доказательства
  относятся к перечисленным ниже sha256 RTL-файлов.
- Инструменты (проверены реальным запуском):
  - `yosys` 0.71 (YoWASP/WASI wrapper `/home/toast/.local/bin/yosys`)
  - `z3` 5.4.1
  - `yosys-smtbmc` (YoWASP, тот же пакет)
  - `sby`/`smtbmc` отсутствуют; `yowasp-sby` есть, но не использовался — прямой поток
    `yosys -> write_smt2 -> yosys-smtbmc -s z3` работает и воспроизводим.
  - Python 3.12.3.
- Ограничение YoWASP/Yosys: WASI видит только CWD, поэтому скрипт копирует RTL, includes и
  harness в `/tmp/bpu_formal.*` и запускает yosys оттуда. Оригинальные `scr1/src/**` только
  читаются.

sha256 RTL baseline:

```
260ee8dc7d1e4d4191e77923dbadf3bd425bffbd4b1e313e9b33a8bb22009dbf  scr1/src/core/pipeline/scr1_pipe_bht.sv
839a2b90d3995b1f4293fb29dd21380e9b024fe3bb3288cb06241bbaf380732b  scr1/src/core/pipeline/scr1_pipe_btb.sv
82c7e36a7ee0f5cfbfc5027d89d2391f88b6c3c89a017f6f1fa8dcd0f113995e  scr1/src/core/pipeline/scr1_pipe_ibtb.sv
52f973edcc42a6baf9b85d1936cafb8535a1742ad13c3b8ce32a6e9b09fd6dae  scr1/src/core/pipeline/scr1_pipe_ras.sv
```

## 2. Запуск

```bash
cd <repo-root>/pvo_verif_bpd/scr1/bpd_docs/formal
./run_formal.sh                    # листовые доказательства + covers + мутации
# опционально: WITH_DEFAULT=1 ./run_formal.sh   # попытки дефолтных размеров (могут уйти в timeout)
```

Полный лог последнего прогона: [`RESULTS.log`](./RESULTS.log). Скрипт возвращает 0 только если
все доказательства/cover/мутации в ожидаемом статусе. Временный каталог удаляется; при
`KEEP_WORK=1` остаётся.

Что делает скрипт для каждого harness:

```bash
# пример для BTB (аналогично для BHT/IBTB/RAS)
yosys -p "read_verilog -formal -sv -Iinc rtl/btb.sv harness/fv_btb.sv;
          chparam -set P_SIZE 8 fv_btb; hierarchy -top fv_btb; proc; flatten;
          connect -set probe_valid_q dut.valid_q; ...;
          prep -top fv_btb; async2sync; dffunmap; write_smt2 -wires btb8.smt2"
yosys-smtbmc -s z3 -t 4  btb8.smt2   # BMC base
yosys-smtbmc -s z3 -i -t 2 btb8.smt2 # k-induction (unbounded)
yosys-smtbmc -s z3 -c -t 8 btb8.smt2 # covers
```

## 3. Устройство harness и независимость моделей

- Эталонные модели написаны заново по спецификации плана (§7.2, §2.4, Приложение C) и не
  используют выражения/структуры RTL; для каждого блока своя модель:
  BHT (`fv_bht.sv`), BTB (`fv_btb.sv`), IBTB (`fv_ibtb.sv`), RAS (`fv_ras.sv`).
- Наблюдение внутреннего состояния: после `flatten` Yosys-ом подключаются probe-шины
  (`connect -set probe_* dut.*`) — RTL не инструментируется.
- [`rtl_prepare.py`](./rtl_prepare.py) готовит **только представленческие** копии RTL в `/tmp`
  (оригинал не меняется):
  - BHT — без изменений;
  - BTB/IBTB — unpacked-массивы регистров переводятся в packed-массивы (та же поэлементная
    семантика), чтобы состояние можно было наблюдать probe-шинами;
  - RAS — `type_..._entry_s [D-1:0]` заменяется двумя packed-векторами `valid`/`ra`
    (Yosys 0.71 не умеет member access к массиву packed-структур); логика стека не меняется.
  Каждая замена проверяется на ровно одно вхождение; diff печатается в provenance-лог.
- **Assumptions:** единственное предположение в каждом harness — начальный сброс
  (`past_valid == 0 -> assume(!rst_n)`). Никаких ограничений на входные данные, индексы,
  PC, последовательности чтения/обновления, момент повторного сброса нет. Все входы
  произвольны каждый такт. Свойства проверяются при `rst_n=1` (после сброса), reset-свойства —
  на следующем такте после `rst_n=0` (`rst_d`).
- **Vacuity/over-constraint:** все cover-свойства достигнуты под теми же assumptions; cover-
  режим `yosys-smtbmc -c` завершился `Status: PASSED`. Отдельных `assume` на протокол/память
  нет, поэтому ложных PROVEN из-за over-constraint в листовой части нет.
- **4-state X:** формальный поток 2-state; X-free проверки — отдельная симуляционная
  ответственность (существующие SVA BPU-A-001..004 и др., см.
  [`assertions.md`](../../tb/uvm/bp/docs/assertions.md)); в этом прогоне симуляция не
  перезапускалась.

## 4. Результаты по BPU-FV-001..014

Конфигурации доказательств: BHT `P_SIZE=16`, BTB `P_SIZE=8`, IBTB `P_SIZE=8`,
RAS `P_DEPTH=4` (дефолтная глубина). Все доказательства ниже — **unbounded**:
BMC base + `yosys-smtbmc -i -t 2` (k-induction, `Temporal induction successful`).

| ID | Свойство | Где реализовано | Тип / результат | Assumptions | Cover | Ограничения |
|---|---|---|---|---|---|---|
| BPU-FV-001 | Выходы и состояние BHT = независимой модели при произвольных read/update (2 порта) | [`fv_bht.sv`](./fv_bht.sv) строки 105–118 (модель 45–68), probes 49–50 | **PROVEN unbounded**: BMC depth 12 (4.2 с) + induction (0.5 с), `P_SIZE=16` | только нач. reset | 11/11 (включая оба порта, first taken/not-taken, sat 11/00, reset, trained) | Дефолт `P_SIZE=1024` не доказан (timeout >120 с, см. §6) |
| BPU-FV-002 | Насыщение BHT 11/00, warm start (10/01), sticky valid до сброса | [`fv_bht.sv`](./fv_bht.sv) строки 121–147 | **PROVEN unbounded**: тот же прогон, BMC depth 12 + induction | только нач. reset | 11/11 | Дефолтный размер — не доказан |
| BPU-FV-003 | BTB hit ⇔ valid & tag; target/safe/is_cond/rvclo/bht_index = запись | [`fv_btb.sv`](./fv_btb.sv) строки 144–173 (модель 65–97) | **PROVEN unbounded**: BMC depth 4 (3.1 с) + induction (22.3 с), `P_SIZE=8` | только нач. reset | 10/10 (hit, tag-alias miss, все классы, bht_index, reset) | BMC base только depth 4 (solver scaling); дефолт `256` не завершён. Поля невалидных записей — don't-care (маска по `m_valid`) |
| BPU-FV-004 | BTB update пишет ровно обученную запись/поля; иначе не пишет | [`fv_btb.sv`](./fv_btb.sv) строки 176–194 | **PROVEN unbounded**: в составе FV-003 (state equality + явные проверки записи) | только нач. reset | 10/10 (классы safe/is_cond/rvclo, bht_index) | «No write otherwise» доказано для `valid` и полей валидных записей; данные невалидных записей не сбрасываются и не специфицированы (don't-care) |
| BPU-FV-005 | BTB: нет false hit при совпадении индекса и различии тега | [`fv_btb.sv`](./fv_btb.sv) строки 197–210 | **PROVEN unbounded**: в составе FV-003 | только нач. reset | 10/10 (alias miss + alias query после train) | — (для `P_SIZE=8`; дефолт — см. §6) |
| BPU-FV-006 | RAS: LIFO, overflow (вытеснение нижней), underflow (pop empty), push+pop, flush = модели | [`fv_ras.sv`](./fv_ras.sv) строки 106–135 (модель 45–87) | **PROVEN unbounded**: BMC depth 12 (9.7 с) + induction (1.2 с), `P_DEPTH=4` (дефолт) | только нач. reset | 10/10 (push/pop/pop-empty/push+pop/overflow/flush/full/empty/reset) | RAS в IFU вызывается с `flush=0` (принятое ограничение A-05); harness проверяет и flush-политику RAS-блока. Доп. прогон `P_DEPTH=2` дал FAIL на depth 7 — не триажирован, в доказательства не входит (см. §7) |
| BPU-FV-007 | Steer request ⇒ все условия steer, никогда при redirect | — | **NOT PROVEN** | — | — | Интеграция в `scr1_pipe_ifu.sv` (нет harness; см. §5) |
| BPU-FV-008 | EXU redirect выигрывает у predictor redirect/steer в том же такте | — | **NOT PROVEN** | — | — | Арбитраж в IFU/EXU (нет harness; см. §5) |
| BPU-FV-009 | Нет потерянного EXU redirect | — | **NOT PROVEN** | — | — | Арбитраж/очередь IFU (нет harness; см. §5) |
| BPU-FV-010 | Training только на retired control transfer; инвариант индекса | — | **NOT PROVEN** | — | — | EXU/training (нет harness; см. §5) |
| BPU-FV-011 | Head PC shadow consistency и границы очереди | — | **NOT PROVEN** | — | — | IFU (нет harness; см. §5) |
| BPU-FV-012 | Reset очищает valid state; 4-state X-free | BHT: [`fv_bht.sv`](./fv_bht.sv):150–158; BTB: [`fv_btb.sv`](./fv_btb.sv):214–220; IBTB: [`fv_ibtb.sv`](./fv_ibtb.sv):141–147; RAS: [`fv_ras.sv`](./fv_ras.sv):139–146 | **PARTIAL / PROVEN для листовых (2-state reset)**: BHT/BTB/IBTB/RAS — reset очищает valid (BHT также счётчики; RAS весь стек); `hit`/`valid_o`=0. 4-state X — **не проверялось здесь** | только нач. reset + `rst_d` | 11/10/8/10 (включая reset) | IFU/EXU reset не формализованы; 4-state X-проверки — симуляция (BPU-A-001..004 в существующем наборе, не перезапускались). Данные BTB/IBTB не сбрасываются (валидность стробирует), что соответствует RTL |
| BPU-FV-013 | IBTB hit/tag/target/update = независимой модели; нет false hit при index/tag alias | [`fv_ibtb.sv`](./fv_ibtb.sv) строки 101–138 (модель 47–67) | **PROVEN unbounded**: BMC depth 4 (3.3 с) + induction (10.3 с), `P_SIZE=8` | только нач. reset | 8/8 (hit, alias miss, alias после train, aligned/odd halfword, reset) | BMC base depth 4; дефолт `64` не завершён; данные невалидных записей don't-care |
| BPU-FV-014 | Steer-классы safe/rvc_low/straddle: arm/apply, приоритеты, commit/squash | — | **NOT PROVEN** | — | — | Интеграция в IFU (нет harness; см. §5) |

Итог по листовым: FV-001..006, FV-013 — PROVEN unbounded (на указанных конфигурациях),
FV-012 — PROVEN для reset-состояния листовых блоков; FV-007..011, FV-014 — not proven.
Cover-трассы: 39 cover-свойств, все достигнуты (11+10+8+10); вакуумности нет.

## 5. Что не доказано и почему (FV-007..011, FV-014)

Интеграционная логика steer/redirect/очередь/обучение живёт в `scr1_pipe_ifu.sv` и
`scr1_pipe_exu.sv`; отдельной обёртки предсказателя в baseline RTL нет (см. CO-01 в плане и
`verification_questions.md`). В отведённое время harness для IFU/EXU не реализован:

- Yosys 0.71 не разбирает исходный `scr1_pipe_ifu.sv` без представленческих правок
  (unpacked-массивы очереди/steer-FIFO, assignment patterns `'{...}`, packed-struct RAS);
  заготовка `rtl_prepare.py prep_ifu` не доведена/не валидирована, `scr1_pipe_exu.sv`
  содержит дополнительные SV-конструкции (struct/enum/always_comb), требующие отдельной
  проверки парсинга.
- Для содержательного bounded-доказательства нужна модель окружения: легальные ответы IMEM
  (включая задержки/ошибки), handshake IDU/EXU, redirect/train-протокол; без неё свойства
  steer/redirect либо тривиальны, либо over-constrained.
- Существующие симуляционные SVA BPU-A-012/A-013/A-014/A-017/A-029/A-034/A-035/A-036
  (см. [`assertions.md`](../../tb/uvm/bp/docs/assertions.md)) покрывают эти сценарии в xsim,
  но это **не** формальное доказательство и в данном отчёте не засчитывается как FV.

План до M4:
1. Довести представленческие трансформации IFU/EXU (unpacked→packed, assignment patterns,
   struct/enum), проверить сборку `yosys prep` и совпадение с RTL по hash/diff.
2. Построить constrained env для IFU (IMEM/IDU/EXU) и доказать:
   - FV-007: `btb_steer_req -> hit & steerable & dir_ok & handshake & fsm_fetch & ~pc_new_req_i2 & ~straddle_pend_ff`, `exu_redirect -> !btb_steer_req & !btb_straddle_arm`;
   - FV-008/009: `exu_redirect -> pc_new_req_i2 & pc_new_i2==exu_pc`, `!exu_redirect -> bp_redirect_req -> pc_new_i2==...`; инвариант «pending EXU redirect не теряется»;
   - FV-010: training-каналы BHT/BTB/IBTB зависят только от `exu_queue_vd & exu_rdy` и корректного класса;
   - FV-011: `ifu_head_pc` shadow = PC инструкции на голове; `q_ocpd_h <= QUEUE_SIZE_HALF`, `q_wptr/q_rptr` инварианты;
   - FV-014: arm/apply straddle, rvclo/straddle squash и приоритеты на модели классов.
3. Либо доказать редукцией к листовым инвариантам с явной симуляционной связкой, либо
   bounded BMC на 8–16 тактах с cover-трассами.

## 6. Дефолтные конфигурации и ограничения инструментов

- **BHT default (`P_SIZE=1024`)**: BMC depth 8 и induction (`-i -t 2`) не завершились за
  >120 с (z3) — timeout, не контрпример. Причина: packed-массивы 1024×2 бит в RTL/модели
  после `write_smt2` превращаются в широкие сдвиговые/мультиплексные схемы; z3 5.4.1 плохо
  масштабируется по глубине/размеру.
- **BTB default (`256`) и IBTB default (`64`)**: не завершались; в отчётной базе только
  малые конфигурации (`P_SIZE=8`). `WITH_DEFAULT=1 ./run_formal.sh` воспроизводит попытки с
  `DEFAULT_TIMEOUT` (по умолчанию 90 с) и фиксирует TIMEOUT/INCOMPLETE.
- **RAS**: `P_DEPTH=4` — это дефолтная глубина, доказана unbounded. Дополнительный
  вне-скриптовый прогон `P_DEPTH=2` дал FAIL на depth 7 (state equality `m_ra`/`probe_ra_q`,
  строка 109); ручная iverilog-симуляция flattened RAS и default `P_DEPTH=4` проходят.
  Причина не триажирована (возможен артефакт Yosys/модели при D=2 или особенность
  конфигурации); результат не скрывается и не входит в доказательную базу M4.
- **Инструменты**: обычные `sby`/`smtbmc` отсутствуют; `yowasp-sby` не использовался;
  Yosys 0.71 (WASI) требует `async2sync; dffunmap` перед `write_smt2` при асинхронном сбросе
  и не умеет member access к массиву packed-структур (обход — flatten RAS в
  `rtl_prepare.py`). `yosys-smtbmc` не всегда возвращает ненулевой код при FAIL — скрипт
  проверяет `Status: PASSED/FAILED` в логе.

## 7. Мутационные проверки («зубы»)

Мутации вносятся только в копии RTL в `/tmp` (скрипт делает это автоматически); оригинал
`scr1/src/**` не меняется. Все 4 мутации пойманы (BMC counterexample):

| Мутация | Где (копия в `/tmp`) | Прогон | Результат |
|---|---|---|---|
| Снят предохранитель насыщения BHT (`11 -> 00` при taken) | `rtl/bht_mut.sv` | `bht16` BMC depth 8 | **CAUGHT**: `Assert failed fv_bht.sv:108` (state equality), также 110/112/131 (saturation/sticky) |
| BTB: `btb_hit_o = valid_q[rd_idx]` (игнор тега) | `rtl/btb_mut.sv` | `btb8` BMC depth 4 | **CAUGHT**: `fv_btb.sv:147,148,150,202` (hit/alias) |
| IBTB: `ibtb_hit_o = valid_q[rd_idx]` (игнор тега) | `rtl/ibtb_mut.sv` | `ibtb8` BMC depth 4 | **CAUGHT**: `fv_ibtb.sv:103,104,106` |
| RAS: push не сдвигает старые записи вниз | `rtl/ras_mut.sv` | `ras4` BMC depth 8 | **CAUGHT**: `fv_ras.sv:108` (state equality) |

## 8. Остатки до M4 sign-off

- [ ] FV-007, FV-008, FV-009, FV-010, FV-011, FV-014 — реализовать и доказать (см. §5).
- [ ] FV-012 — формальный reset для IFU/EXU и 4-state X-checks (сейчас только листовые
      reset-свойства + существующая симуляционная база).
- [ ] Повторить листовые доказательства на дефолтных размерах (`BHT 1024`, `BTB 256`,
      `IBTB 64`) — либо оптимизировать представление/солвер, либо обосновать параметрический
      аргумент и задокументировать; сейчас small-config only.
- [ ] Триаж `P_DEPTH=2` FAIL (RAS), подтвердить, является ли это артефактом/дефектом
      конфигурации.
- [ ] Утвердить assumptions (единственное — начальный reset) и cover-трассы на ревью;
      обновить таблицу Приложения C плана после закрытия интеграционных FV.
