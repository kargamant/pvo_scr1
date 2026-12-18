# C29 / CFG-14 / TP-057: 4-state X-injection sweep и X-монитор

**[План верификации](verification_plan.md)** (F-022, TP-057, T-C29, CFG-14) ·
**[Матрица конфигураций](config_matrix.md)** · **[Чек-лист](verification_checklist.md)** ·
**[SVA-утверждения](../tb/uvm/bp/docs/assertions.md)**

Скоуп: продвинуть **C29** (4-state X run, X monitor), **CFG-14** (4-state X run, all on) и
**TP-057** (X-propagation: нет X на выходах предсказателя после reset/valid; gated
internal X benign). RTL `scr1/src/**`, общие доки, `tb_top.sv`, `run_cov.sh` и
существующие тесты не изменялись; новые файлы — только в зоне x4-задачи (см. §8).

## 1. Что уже было (инвентаризация X-проверок до этой работы)

| Где | Что проверяется | Характер |
|---|---|---|
| [`bp_assertions.sv`](../tb/uvm/bp/bp_assertions.sv) BPU-A-001..003 | после release reset: `valid` BHT/BTB/RAS = 0, `btb_hit=0`, `ras_data_o=0` (`===`) | hard SVA (L1) |
| [`bp_assertions.sv`](../tb/uvm/bp/bp_assertions.sv) BPU-A-004 | `all_known`: `$isunknown` на всех выходах; payload проверяется только при `hit/valid/vd`; fallback — hit-счётчик | hard SVA (L1), но входы в существующих тестах всегда чистые |
| [`bp_pred_pkg.sv`](../tb/uvm/bp/bp_pred_pkg.sv) | RM-01: `$isunknown` на retired-полях EXU при `instret=1`; `$isunknown` на контрольном контексте head/IFU после reset; все сверки и end-of-test таблицы — `===`/`!==` (4-state strict) | hard (`UVM_ERROR`) |
| [`bp_pkg.sv`](../tb/uvm/bp/bp_pkg.sv) | L1 scoreboard/таблицы: `===` по всем полям, включая X-значения DUT | hard (`UVM_ERROR`) |
| [`bp_cov_pkg.sv`](../tb/uvm/bp/bp_cov_pkg.sv) CG-11 `cp_after.x_free` | при release reset флаг `x_free_after_reset_flag = !$isunknown({head_pc, head_vd, head_consumed, btb_hit, btb_steer_req, bht_valid, ras_valid, ibtb_hit, bp_any_taken, bp_redirect_req})`; unreset BTB data arrays намеренно не входят | coverage-модель (бина `x_free`), не error-гейт |
| [`bpu_uvm_pkg.sv`](../tb/uvm/core/bpu_uvm_pkg.sv) | L2 ISS-scoreboard: strict 4-state `!==` по `pc/pc_next/rd_addr/rd_wdata/trap` | hard (`UVM_ERROR`) |
| [`tb_top.sv`](../tb/uvm/core/tb_top.sv) | config-aware пробы: отсутствующие структуры привязаны к 0 (не X); CFG-06/07/08 — TB tie-off двух undriven RTL-сигналов BTB-без-BHT; `cov_fetch_instr` защищён `!$isunknown(fetch_pc)` | гигиена 4-state |

Ключевой факт: **xsim 2023.2 — 4-state симулятор по умолчанию**; `run.sh`/`run_cov.sh`/
`run_cfg.sh` не передают 2-state-опций. В обычном прогоне уже наблюдаются X в
неинициализированных payload-массивах BTB/IBTB (они не сбрасываются RTL, `valid_q`
сбрасывается), но они гейтированы `valid=0`/`hit=0`. **Чего не было:** отдельного
формализованного X-injection sweep (X на гейтированных входах/неиспользуемых полях),
X-монитора с машинным гейтом по всему набору и отчёта; `CFG-14` числился «Not run»
в [`config_matrix.md`](config_matrix.md), а T-C29 — «Open».

**Current-set note:** the X-sweep was performed on the **48-test BPU set** (47/48 hex,
`bpu_stress` excluded); cycles 4–5 later extended the set to **53 tests** and the X-sweep was
not re-run. `bpu_stress` now passes core UVM with `TEST_TIMEOUT_NS=4000000` (`run_cov.sh -a`),
but remains outside the 54-run X-sweep. The 2 I-side wait specials are in the 67-run coverage
default, not in the 54-run X-sweep.

**Что означает CFG-14.** По плану (`BPU-CFG-14`): all-on конфигурация
(1/1/1/1/1/1/1: BTFN+BHT+BTB+RAS+IBTB+RVIUN+RVCLO, размеры 1024/256/64/4, очередь 4) в
4-state xsim, «directed set in 4-state mode» + X monitor. Отдельной сборки CFG-14 не
требует: это та же all-on сборка (параметры CFG-01), запущенная на 4-state xsim с
X-монитором. В этой работе используется all-on default build (BHT 1024/10, BTB 256/8,
IBTB 64/6, RAS 4, Q4, RVC on) и 54-прогонный набор (44 обычных + 10 специальных; на момент X-sweep; после
I-side TB fix `run_cov.sh` добавляет ещё 2 imem-wait спецпрогона → 56, X-sweep их не
включает; все 48 hex из `scr1/build/bpu_tests`, кроме
`bpu_stress` — он не укладывается в 500 us таймаут core UVM и исключён и в
coverage-регрессии).

## 2. Методика X-инъекции и X-монитора

### 2.1 L1: standalone X-injection bench [`bp_x_leaf_tb.sv`](../tb/uvm/bp/bp_x_leaf_tb.sv)

Новый самостоятельный тестбенч верхнего уровня `tb_bp_x_leaf` (не входит в default
L1 `bp_smoke`/`bp_sva_directed`, не трогает `bp_tests_pkg.sv`/`tb_bp_top.sv`):
инстанцирует те же листовые модули `scr1_pipe_bht/btb/ibtb/ras/bpred` и тот же модуль
[`bp_assertions.sv`](../tb/uvm/bp/bp_assertions.sv) (BPU-A-001..011, A-019, A-031,
A-032, включая A-004), плюс собственный `$isunknown`-монитор. Драйв идёт напрямую в
`bp_if` на `negedge`, проверки — на `negedge` после фронта.

Сценарии (все выполняются в одном прогоне, 4-state xsim):

1. **S1 — X до/во время reset:** `rst_n=0`, **все** входы (включая query/read-индексы,
   update-поля, `btf_*`, `ras_*`) = X, 3 цикла.
2. **S2 — чистый release reset:** входы в 0, `rst_n=1`; проверяются A-001..003 и
   известность всех выходов (A-004), а также нулевое valid-состояние таблиц.
3. **S3 — gated X на невалидных update/RAS payload и BTFN при `vd=0`:** при
   `bht_upd_vd=0` / `btb_upd_vd=0` / `ibtb_upd_vd=0` / `ras_push=pop=0` подаются X на
   `bht_upd_index/taken`, `btb_upd_pc/target/safe/is_cond/rvclo`, `ibtb_upd_pc/target`,
   `ras_data_i`; `btf_vd=0`, `btf_instr/pc=X`. Проверяется: выходы известны, BTFN
   `predict_taken/is_branch=0`, **valid-состояние таблиц не изменилось** (снимок до/после),
   а `btf_predict_pc` X при `vd=0` — gated benign (счётчик).
4. **S4 — неинициализированные таблицы:** query в нетренированные BTB/IBTB/BHT;
   `hit=0`, payload может быть X (в 4-state) — A-004 проходит, X учитывается как
   `gated_btb_x`/`gated_ibtb_x`.
5. **S5–S6 — валидные операции при X на всех прочих gated-полях:** BHT first-update
   (taken→`10`) и шаг `10→01`; BTB train/read (включая query с X в неиспользуемых
   `query_pc[1:0]`, tag-miss); IBTB train/read (query с X в неиспользуемом `query_pc[0]`,
   tag-miss); RAS push/push/pop/pop/push+pop/pop при X на `ras_data_i` в циклах без
   push; BTFN valid (backward-taken ветвь и nop). На каждом шаге — проверка известности и
   точных значений валидных выходов.
6. **S7 — mid-run reset при всех входах X** (включая query), затем чистый release:
   проверяется очистка valid-состояния и известность выходов.
7. **S8 — retrain после reset:** старые BTB/IBTB записи не выживают reset; новые
   валидные данные читаются корректно.

Монитор печатает `BPU_X_LEAF_SUMMARY checks=... fail=... ...`; `run_x4.sh` дополнительно
гейтит `BPU_SVA_SUMMARY L1 failures=0`, отсутствие `BPU_X_LEAF_ERROR` и ненулевые
счётчики инъекции/наблюдённого X (доказательство, что 4-state и инъекция реально
работают).

### 2.2 Core: X-injection + X-monitor hook в `/tmp`-копии `tb_top.sv`

[`x4_core_hook.svh`](../tb/uvm/bp/x4_core_hook.svh) **не компилируется** в штатной
сборке. [`run_x4.sh`](../sim/run_x4.sh) копирует
[`tb_top.sv`](../tb/uvm/core/tb_top.sv) в `/tmp/x4/uvm/tb_top_x4.sv`, вставляет
`` `include "x4_core_hook.svh" `` перед финальным `endmodule` и собирает только копию
(репозиторный `tb_top.sv` и RTL не меняются). Сборка повторяет `core/run.sh`:
`xvlog -sv --relax -L uvm -d SCR1_CFG_RV32IMC_MAX -d SCR1_RVFI_TAP`, `xelab -L uvm
tb_top -s tb --sv_root ... --sv_lib libiss`, DPI `libiss.so` из `dpi_iss.c` +
`rv32_iss.c`.

**Инъекция (`+X_INJECT`, opt-in; по умолчанию выключена).** На `posedge+1ns` (после
обновления RTL-флопов, до захвата UVM-монитора на `negedge`) X форсится на **входные
порты листовых модулей внутри IFU** при нулевом квалификаторе:

| Канал | Точки инъекции (порт листа) | Условие |
|---|---|---|
| BHT | `i_bht.bht_upd_index_i`, `i_bht.bht_upd_taken_i` | `bht_upd_vd_i == 0` |
| BTB | `i_btb.btb_upd_pc_i`, `_target_i`, `_safe_i`, `_is_cond_i`, `_rvclo_i` | `btb_upd_vd_i == 0` |
| IBTB | `i_ibtb.ibtb_upd_pc_i`, `ibtb_upd_target_i` | `ibtb_upd_vd_i == 0` |
| RAS | `i_ras.ras_data_i` | `ras_push_i == 0` (pop данные не использует) |

Когда квалификатор = 1, `release` возвращает управление драйверу; к следующему
`negedge`/`posedge` на входе уже чистое валидное значение, поэтому **ни один валидный
train/push не искажается**. Инъекция активна с первого такта (включая reset).

> Важное наблюдение (исправлено в ходе работы): форсировать pipeline-переменные
> `exu2ifu_bp_*` в `pipe_top` через `force`/`release` нельзя — xsim сохраняет
> форсированное значение переменной после `release` до следующего процедурного
> драйвера, из-за чего первый валидный train после `vd=0`-цикла получал X (RM-01 и
> A-023/A-024 падали). Форсирование **портов-нетов** листовых инстансов снимает
> проблему: при `release` нет немедленно возвращает значение родительского драйвера.
> Кроме того, пробы RM-01 (`pred_vif.*_upd_*`, `ras_link`) остаются чистыми, поэтому
> RM-01 продолжает независимо проверять легальное поведение.

**X-монитор (работает всегда в x4-сборке, с `+X_INJECT` и без).** На каждом `negedge`
после release reset проверяется отсутствие X/Z на:

- контрольном контексте head/IFU: `head_pc/vd/consumed/err/rvc/rdy`, `handshake`,
  `fsm_fetch`, `pc_new_req_i2`, `straddle_pend`, `entered_high`, `bp_redirect_req`,
  `bp_steer_commit/misfetch`, `bp_any_taken`, `bp_any_target`;
- fetch/redirect: `fetch_pc`, `imem_req` (и `imem_addr` при `imem_req=1`),
  `exu_redirect` (и `exu_redirect_pc` при redirect);
- флагах предсказателя: `btf_taken`, `btf_is_branch`, `bht_valid`, `bht_taken`,
  `btb_hit`, `ibtb_hit`, `ras_valid`, `btb_steer_req`;
- валидных payload: `head_instr`/`btf_pc` при валидном head без imem-ошибки; полный
  набор BTB-hit полей + `bht_valid2/taken2` при `btb_hit=1`; `ibtb_target` при
  `ibtb_hit=1`; `ras_top` при `ras_valid=1`; `bht_taken2` при `bht_valid2=1`;
- EXU/архитектурном retire: `instret`, `rvfi_valid`, `exu_queue_vd`; поля EXU при
  `instret=1`; **архитектурный RVFI-поток** (`pc/pc_next/rd_addr/rd_wdata/trap`) при
  `rip_vif.valid=1`.

Дополнительно считаются gated-benign X: payload BTB/IBTB при `hit=0` и `btf_pc` при
невалидном head. Сводка — строка `X4_MONITOR cycles=... xchecks=... xfail=... inject=...
inj_cycles=... inj[bht=.. btb=.. ibtb=.. ras=..] gated_x[btb=.. ibtb=.. btf=..]`;
`xfail != 0` — ошибка (`$error`), `run_x4.sh` возвращает ненулевой код.

**Осознанно не проверяется безусловно:** `bht_valid2/bht_taken2` (fetch-side чтение BHT
по индексу из BTB) при `btb_hit=0` — индекс `btb_bht_index` хранится в unreset
BTB-массиве и равен X на промахе; это gated benign (как и в RM-01, где эти сигналы
сверяются только при `eh`), при этом `btb_steer_req`, `straddle_pend`, `bp_any_taken`,
`bp_redirect_req` обязаны быть известны и проверяются всегда. Аналогично
`btf_predict_pc` при `vd=0` (A-004 разрешает X при `!vd`; в L1 он проверяется как
gated benign, в core на нормальном исполнении `head_instr` известен и счётчик `btf=0`).

### 2.3 Что именно инъецируется (сводно)

- **Core:** X на 10 gated payload-полях/каналах (BHT index/taken; BTB pc/target/safe/
  is_cond/rvclo; IBTB pc/target; RAS data) в циклах, когда соответствующий
  `*_upd_vd=0` / `ras_push=0`; валидные train/push всегда получают чистые данные.
  X **не** подаётся на валидные данные, управляющие сигналы, входы памяти/архитектуры,
  состояние таблиц или приоритетные входы.
- **L1:** то же на границе листовых модулей (напрямую в `bp_if`) + **все входы X до/во
  время reset**, X на неиспользуемых битах индексов (`bht_rindex[31:IDX_W]`,
  `btb_query_pc[1:0]`, `ibtb_query_pc[0]`), X на `btf_instr/pc` при `vd=0`, mid-run
  reset со всеми входами X.

## 3. Результаты

Все прогоны — xsim 2023.2, 4-state, all-on default build (CFG-01/CFG-14 params).
Сборка core финального sweep привязана к commit `5312897` (см. §6.5).

### 3.1 L1 X-injection bench (`tb_bp_x_leaf`)

Команда: `./scr1/sim/run_x4.sh l1 --build` → лог `/tmp/x4_fix/logs/l1_x_leaf.log`.

```
BPU_X_LEAF_SUMMARY checks=130 fail=0 cycles=16 inj_cycles=17 gated_btb_x=2 gated_ibtb_x=2 gated_btf_x=3
BPU_SVA_SUMMARY L1 failures=0
```

SVA-покрытие (hits/fails): A-001 2/0, A-002 2/0, A-003 2/0, A-004 11/0, A-005 6/0,
A-007 6/0, A-008 2/0, A-009 2/0, A-010 2/0, A-011 1/0, A-019 6/0, A-031 1/0, A-032 1/0;
детали: `A008[taken=1 not_taken=1] A009[tag_miss=14] A019[push=2 pop=3 pushpop=1]
A031[tag_miss=12]`. Итого: 130 явных X-проверок, 0 ошибок, 0 отказов SVA; X реально
наблюдался (gated BTB/IBTB payload X по 2, BTFN target X при `vd=0` — 3); невалидные
X-update не изменили valid-состояние; валидные чтения/предсказания совпали с эталоном;
mid-run reset с X на всех входах очистил состояние.

### 3.2 Core: 54-прогонный all-on sweep с `+X_INJECT` и X-монитором

Команда: `./scr1/sim/run_x4.sh all --build --jobs 4 --out-base /tmp/x4_fix` (fixed `run_x4.sh`:
per-run `xsim.dir` snapshot + plusarg-гейт по `# xsim` command line, commit `5312897`);
логи — `/tmp/x4_fix/logs/core_<label>.log`, сводка — `/tmp/x4_fix/summary.txt`.
Все 54 прогона прошли plusarg-гейт (фактическая command line = плановой).

- **54 прогона = 47 различных тестов** из 48 hex `scr1/build/bpu_tests` (44 обычных +
  10 специальных: `bpu_ras_dmemwait`, `bpu_reset_trained_mid`, `bpu_reset_steered_mid`,
  `bpu_reset_early`, `bpu_reset_midclean`, `bpu_trap_misalign_t2`,
  `bpu_trap_misalign_other`, `bpu_trap_store_misalign`, `bpu_late_trained`,
  `bpu_late_steered`). Исключён только `bpu_stress` (500 us core-таймаут; в
  `run_cov.sh` исключён так же; в L2 проходит).
- **54/54 PASS**; на всех 54: `X4_MONITOR ... xfail=0`, `inject=1`,
  `BPU_SVA_SUMMARY CORE failures=0`, `UVM_ERROR : 0`, `UVM_FATAL : 0`, `[TEST] PASS`,
  L2/ISS — 0 mismatches.
- Агрегат по 54 прогонам: **115 203** сравненных инструкций (600 trap-tail записей),
  **140 388** такта, **1 399 905** X-проверка монитора, **0** ошибок X/SVA/UVM/ISS;
  инъекция активна **140 520** тактов: BHT 120 275, BTB 116 180, IBTB 132 360,
  RAS 132 438 тактов с реально форсированным X (`$isunknown` после `force`);
  gated-benign X наблюдён на BTB 105 168 и IBTB 131 377 тактах, BTFN в core — 0
  (в нормальном исполнении `head_instr` известен; gated BTFN-X проверен в L1).

Выборочно (полные строки — в `/tmp/x4_fix/summary.txt`):

| Прогон | Инстр. | Такты | X-проверок | xfail | inj_cycles | inj BHT/BTB/IBTB/RAS | gated BTB/IBTB |
|---|---|---|---|---|---|---|
| `bpu_safe` | 667 | 697 | 7 201 | 0 | 699 | 497/494/697/698 | 497/697 |
| `bpu_misfetch` | 82 | 116 | 960 | 0 | 118 | 112/108/115/117 | 111/116 |
| `bpu_trap` (46 trap-tail) | 56 | 158 | 1 325 | 0 | 160 | 157/153/160/158 | 158/158 |
| `bpu_reset_trained` | 541 | 564 | 5 499 | 0 | 566 | 564/560/566/565 | 559/564 |
| `bpu_trap_illegal_raw0` (46 trap-tail) | 55 | 157 | 1 315 | 0 | 159 | 156/152/159/157 | 157/157 |
| `bpu_rvc_loop` | 24 077 | 36 107 | 352 888 | 0 | 36 109 | 32 105/28 104/32 107/32 108 | 24 111/32 108 |
| `bpu_rand6` | 11 593 | 12 802 | 129 747 | 0 | 12 804 | 10 995/10 872/12 124/12 125 | 9 993/11 895 |
| `bpu_reset_trained_mid` (MID_RESET@100) | 541 | 664 | 6 362 | 0 | 670 | 666/661/670/668 | 656/664 |
| `bpu_reset_early` (MID_RESET@8) | 667 | 705 | 7 243 | 0 | 711 | 509/506/709/710 | 505/705 |
| `bpu_reset_midclean` (MID_RESET@20) | 667 | 717 | 7 344 | 0 | 723 | 521/518/721/722 | 517/717 |
| `bpu_late_trained` (LATE_RESET) | 60 | 177 | 1 465 | 0 | 183 | 181/170/183/181 | 171/177 |
| `bpu_late_steered` (LATE_RESET) | 667 | 1 401 | 14 454 | 0 | 1 407 | 1 003/994/1 403/1 405 | 993/1 395 |
| `bpu_ras_dmemwait` (DMEM_STALL=1) | 131 | 1 177 | 8 383 | 0 | 1 179 | 1 177/1 163/1 167/1 168 | 1 166/1 172 |
| `bpu_trap_misalign_t2` (50 trap-tail) | 55 | 161 | 1 355 | 0 | 163 | 159/156/163/161 | 161/161 |
| `bpu_wrong_path_ras` | 65 | 90 | 753 | 0 | 92 | 89/85/92/91 | 90/90 |

Во всех строках `inject=1`, SVA failures=0, 0 mismatches. Все остальные 39 прогонов
(54 − 15 строк таблицы; включая `bpu_rand1..12`, `bpu_rvclo*`, `bpu_straddle`, `bpu_ibtb`,
`bpu_trap_*`, `bpu_reset_steered*`, reset/late-reset специальные) — PASS с теми же гейтами.

### 3.3 Baseline без инъекции (X-монитор активен)

Чтобы отделить эффект инъекции от обычного 4-state прогона, тот же build прогнан на
`bpu_safe` без `+X_INJECT` (отдельный out-base `/tmp/x4_base`, чтобы не перезаписать
54-прогонную сводку):

```
X4_MONITOR cycles=697 xchecks=7201 xfail=0 inject=0 inj_cycles=0 inj[bht=0 btb=0 ibtb=0 ras=0]
            gated_x[btb=497 ibtb=697 btf=0]
[BP_PRED] 698 cycles, 19857 checks, 0 mismatches (events: BHT=202 BTB=204 IBTB=2 RAS=2)
BPU_SVA_SUMMARY CORE failures=0
```

То есть все 19 857 проверок RM-01 и SVA проходят и без инъекции; в 4-state штатно
наблюдается gated X в unreset BTB/IBTB payload при `hit=0` (497/697 тактов), не
выходящий на валидные выходы.

### 3.4 Регрессии (не сломаны)

| Прогон | Команда (наш `/tmp` out) | Результат |
|---|---|---|
| L1 default `bp_smoke` | `OUT=/tmp/x4_l1_def scr1/tb/uvm/bp/run.sh build` + `run UVM_TESTNAME=bp_smoke` | **PASS: 2568 checks, 0 mismatches**, `UVM_ERROR=0`, `BPU_SVA_SUMMARY L1 failures=0` |
| L1 default `bp_sva_directed` | тот же build, `UVM_TESTNAME=bp_sva_directed` | **PASS: 2967 checks, 0 mismatches**, SVA L1 failures=0; A-001..004 = 3/3/3/31 hits, fails=0 |
| Core default `bpu_safe` (штатный `run.sh`, без hook) | `OUT=/tmp/x4_core_def scr1/tb/uvm/core/run.sh build` + `run bpu_safe.hex PRELOAD` | **PASS: 667 instructions**; `[BP_PRED] 698 cycles, 19857 checks, 0 mismatches`; SVA CORE failures=0; UVM_ERROR=0; L2 667 instr, 0 mismatches |
| Core `bpu_safe` с X-монитором без инъекции | `/tmp/x4_base` | PASS, 19857 checks, xfail=0 (см. §3.3) |

L2/ISA-наборы (48/56) полностью в этой задаче не перезапускались: RTL и
`tb_top.sv`/core-окружение не изменялись; для регрессии достаточно default core
`bpu_safe` + L1 smoke/directed (все PASS). Для `bpu_stress` и остальных 47 тестов
изменений поведения нет — 54-прогонный 4-state X-sweep прошёл 54/54.

## 4. Ограничения и честная область применимости

1. **Формальный 4-state не покрыт.** Формальные flow (`formal/**`) 2-state; FV-012
   в части 4-state X-проверок остаётся открытым. Здесь — только simulation evidence
   (xsim 4-state).
2. **Искусственная инъекция ограничена gated-полями.** Core: X только на 10
   payload-каналах листовых BHT/BTB/IBTB/RAS при нулевом `*_upd_vd`/`ras_push`; L1:
   дополнительно все входы X до/во время reset, неиспользуемые биты индексов, BTFN
   instr/PC при `vd=0`, mid-run reset с X. X **не** подаётся на валидные данные,
   управляющие/архитектурные сигналы, входы памяти и содержимое таблиц «наугад» —
   это не доказательство произвольного X-распространения при X на валидных данных.
   Инъекция в core живёт только в `/tmp`-копии `tb_top` через
   [`x4_core_hook.svh`](../tb/uvm/bp/x4_core_hook.svh) (репозиторный `tb_top.sv` не
   изменён); воспроизводимость обеспечивает [`run_x4.sh`](../sim/run_x4.sh).
3. **Gated internal X benign.** В 4-state штатно X присутствует в unreset payload
   BTB/IBTB (`target/safe/is_cond/rvclo/bht_index/tag`) при `valid/hit=0` — это
   benign: `hit = valid & (tag==...)`, `valid_q` сбрасывается; монитор считает такие
   наблюдения (BTB/IBTB gated_x) и одновременно требует известности `btb_hit`,
   `btb_steer_req`, `straddle_pend`, `bp_any_taken`, `bp_redirect_req`. Следствие:
   fetch-side чтение BHT по unreset `btb_bht_index` даёт X на `bht_valid2/taken2` при
   промахе BTB; они проверяются только при `btb_hit=1` (как в RM-01), а не
   безусловно. `btf_predict_pc` при `vd=0` может быть X (A-004 допускает; в L1
   проверяются `predict_taken/is_branch=0`, в core на нормальном исполнении — 0
   таких тактов).
4. **`bpu_stress` не входит в core sweep** (500 us таймаут core UVM; исключён и в
   `run_cov.sh`). В 54-прогонный набор входят 47/48 hex.
5. **CFG-14 в этой работе — только all-on default sizes** (1024/256/64/4, Q4, RVC).
   4-state прогоны других конфигураций (например, CFG-06/07/08 с TB tie-off) в этот
   sweep не входят; для них в `tb_top.sv` уже есть отдельный tie-off, но отдельных
   4-state X-прогонов здесь не делалось.
6. **Покрытие не мержилось.** В core-прогонах передан `BPU_COV_VERBOSE` (как в
   `run_cov.sh`), но covdb/xcrg в x4-sweep не собирались; CG-11 `x_free` — это
   coverage-бина (не error-гейт). Твёрдые гейты TP-057 здесь: A-001..004 (L1),
   RM-01 knownness + strict `===`/`!==`, L2 scoreboard, `X4_MONITOR xfail=0`.
7. **`inj_cycles` включает reset-такты** (инъекция активна с первого фронта), поэтому
   он может быть чуть больше `cycles` монитора (монитор считает такты после release
   reset).

## 5. Статус C29 / CFG-14 / TP-057

| Пункт | Статус после этой работы | Остаток / оговорка |
|---|---|---|
| **C29** (T-C29: programs in xsim 4-state, X monitor) | **Закрыто (simulation, 4-state xsim)**: формализованный X-injection sweep + X-монитор; 54 core-прогона all-on + L1 X-bench; 0 X-ошибок | Остаётся только вне-симуляционная часть (formal 4-state, FV-012) и оговорки §4 (scope инъекции, `bpu_stress`) |
| **CFG-14** (4-state X run, all on) | **Закрыто для all-on 4-state прогона + X-монитора**: 54/54 PASS (47/48 тестов; `bpu_stress` исключён), X monitor `xfail=0` | `bpu_stress` (таймаут core UVM); 4-state других CFG; formal 4-state |
| **TP-057** (X-propagation: no X на выходах; gated X benign) | **Закрыто на уровне 4-state симуляции**: A-001..004, RM-01 knownness, strict 4-state scoreboard, X-монитор (0 X на валидных/архитектурных выходах); gated X (BTB/IBTB payload при `hit=0`, BTFN target при `vd=0`) продемонстрирован и benign | Формальное доказательство X-propagation (FV-012 4-state) — открыто (M4) |

Не закрывается этой работой: C31 (interrupts), B10 (trace replay), формальные
4-state/unbounded-утверждения; A-028/I-side wait-state закрыты в `1d5d84d` (вне X-sweep). T-B01/T-B09 (reset/X-free на L1)
подтверждаются прогонами `bp_smoke`/`bp_sva_directed` и X-bench’ем (reset с X).

## 6. Команды и артефакты

Все пути сборки/логов — в `/tmp/x4*` (репозиторий не засоряется; `OUT`-каталоги
других задач не затрагиваются). Скрипт принимает `VIVADO_SETTINGS` (как `run.sh`),
`TESTS_DIR`, `JOBS`, `X4_TIMEOUT_S`; вне `/tmp/x4*`/`*/x4*` out-base отказывается
работать.

```bash
# Полный воспроизводимый sweep: L1 X-bench + 54 core-прогона (+X_INJECT + X-монитор)
./scr1/sim/run_x4.sh all --build --jobs 4

# Только L1 X-bench / только core (переиспользуя сборку)
./scr1/sim/run_x4.sh l1 --build
./scr1/sim/run_x4.sh core --no-build --inject --jobs 4

# Подмножество тестов
./scr1/sim/run_x4.sh core --no-build --inject \
  --tests "bpu_safe bpu_misfetch bpu_trap bpu_reset_trained bpu_trap_illegal_raw0"

# Baseline без инъекции, но с X-монитором (отдельный base, чтобы сохранить 54-сводку)
mkdir -p /tmp/x4_base && cp -a /tmp/x4/uvm /tmp/x4_base/uvm \
  && cp /tmp/x4/verification_commit.txt /tmp/x4_base/
./scr1/sim/run_x4.sh core --no-build --no-inject --tests "bpu_safe" --out-base /tmp/x4_base

# Штатные регрессии (без hook; отдельные OUT в /tmp)
OUT=/tmp/x4_l1_def ./scr1/tb/uvm/bp/run.sh build
OUT=/tmp/x4_l1_def ./scr1/tb/uvm/bp/run.sh run UVM_TESTNAME=bp_smoke
OUT=/tmp/x4_l1_def ./scr1/tb/uvm/bp/run.sh run UVM_TESTNAME=bp_sva_directed
OUT=/tmp/x4_core_def ./scr1/tb/uvm/core/run.sh build
OUT=/tmp/x4_core_def ./scr1/tb/uvm/core/run.sh run "$PWD/scr1/build/bpu_tests/bpu_safe.hex" PRELOAD
```

Артефакты (эфемерные, в `/tmp`): сборки `/tmp/x4_fix/l1`, `/tmp/x4_fix/uvm`,
`/tmp/x4_base/uvm`, `/tmp/x4_l1_def`, `/tmp/x4_core_def`; логи
`/tmp/x4_fix/logs/l1_x_leaf.log`, `/tmp/x4_fix/logs/core_<label>.log`; сводка
`/tmp/x4_fix/summary.txt`, список прогонов `/tmp/x4_fix/tests.list`; сборки `/tmp/x4_fix/{l1,uvm}`.
Сборка core привязана к commit `5312897` (`/tmp/x4_fix/verification_commit.txt`): при смене HEAD `run_x4.sh` требует пересборку
(`--build`) или `ALLOW_COMMIT_MISMATCH=1` (только если RTL/TB не менялись).

### 6.5 Замечание о HEAD / исправление race

Задача начиналась на `2af5a7b`; первый sweep выполнен на `9232b25`. Reviewer-8 обнаружил,
что `--jobs 4` использовал общий symlink `xsim.dir`: xsim перезаписывает
`xsim.dir/tb/xsim_script.tcl` командной строкой, и параллельные прогоны могли выполнять
чужие plusargs (7/54 логов не совпали с планом; прежние агрегаты/строки были
недостоверны). В `5312897` это исправлено: каждый прогон копирует собственный снимок
`xsim.dir`, а `run.log` проверяется plusarg-гейтом (все ожидаемые `-testplusarg` и ни одного
лишнего `MID_RESET/LATE_RESET/DMEM_STALL/IMEM_STALL/SB_ALLOW_DUT_TRAP`). Финальный
54-прогонный sweep и L1 X-bench пересобраны и перепрогнаны на `5312897`:
`X4 RESULT CORE: pass=54 fail=0`, `X4 RESULT L1 PASS`; фактические command lines всех 54
совпали с планом. Новые файлы закоммичены (`914889b` — X-sweep, `5312897` — race fix),
не untracked. Текущий default X-sweep — 54 прогона (44 plain + 10 special; 2 imem-wait
спецпрогона входят в 56-прогонный coverage, но не в X-sweep).

## 7. Что синхронизировать lead’у (общие доки не редактировались)

- [`verification_plan.md`](verification_plan.md): строка `BPU-T-C29` («Open … dedicated
  X-injection sweep not formalized») → закрыто по симуляции (этот отчёт); `BPU-TP-057`
  — simulation-часть закрыта, formal 4-state остаётся; таблица CFG: `BPU-CFG-14`
  = все 54 прогона all-on 4-state с X-монитором (47/48 тестов, `bpu_stress`
  исключён); §4.3/§9 — ссылка на `x4_xcheck.md`.
- [`config_matrix.md`](config_matrix.md): строка `CFG-14 (4-state xsim) — Not run` →
  выполнено (all-on 4-state X run, 54/54 PASS, отчёт); можно убрать из «M6 remaining»
  с оговоркой `bpu_stress`/formal 4-state.
- [`verification_checklist.md`](verification_checklist.md): C29/CFG-14/TP-057 (пункты
  M3/M6, «4-state X формально не доказан» оставить открытым), «Итог M3» — актуализировать
  по C29/CFG-14, не закрывая C31/B10/A-028/formal 4-state.
- [`verification_report.md`](verification_report.md), [`assertions.md`](../tb/uvm/bp/docs/assertions.md)
  и [`bp_coverage.md`](../tb/uvm/bp/docs/tb/bp_coverage.md): при желании добавить
  ссылку на X-bench/`X4_MONITOR` и уточнить, что CG-11 `x_free` — coverage-бина, а
  твёрдые X-гейты — A-001..004, RM-01 knownness, `!==` scoreboard и X-монитор.
- **Числа для синхронизации:** 54 прогона / 47 различных тестов (48 hex минус
  `bpu_stress`); 115 203 инструкции; 140 388 такта; 1 399 905 X-проверка; 0
  X/SVA/UVM/ISS-ошибок; инъекция 140 520 тактов (BHT 120 275 / BTB 116 180 /
  IBTB 132 360 / RAS 132 438); L1 X-bench 130 проверок / 0 fail / SVA 0; default
  `bpu_safe` 19 857 проверок; L1 `bp_smoke` 2568; `bp_sva_directed` 2967.
- **Хрупкость hook’а:** `x4_core_hook.svh` привязан к именам `i_pipe_ifu` /
  `i_bht` / `i_btb` / `i_ibtb` / `i_ras` и портам листовых модулей; при переименовании
  инстансов/портов RTL/IFU обновить hook и пересобрать `run_x4.sh --build`.
- **Не коммитить /tmp**; сборки commit-bound — после следующего коммита lead’а
  пересобрать `run_x4.sh all --build` (или `ALLOW_COMMIT_MISMATCH=1`, если изменились
  только доки).
