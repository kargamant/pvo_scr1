# C29 / CFG-14 / TP-057: 4-state X-injection sweep и X-монитор

**[План верификации](verification_plan.md)** (F-022, TP-057, T-C29, CFG-14) ·
**[Матрица конфигураций](config_matrix.md)** · **[Чек-лист](verification_checklist.md)** ·
**[SVA-утверждения](../tb/uvm/bp/docs/assertions.md)**

Скоуп: продвинуть **C29** (4-state X run, X monitor), **CFG-14** (4-state X run, all on) и
**TP-057** (X-propagation: нет X на выходах предсказателя после reset/valid; gated
internal X benign). RTL `scr1/src/**`, общие доки, `tb_top.sv`, `run_cov.sh` и
существующие тесты не изменялись; новые файлы — только в зоне x4-задачи (см. §8).

> **COV2/BINS2 note (2026-12-25; COV2 `6e5aba7`, BINS2 `0b76537`):** neither changes the
> X4 baseline: COV2 only adds wait-state coverage runs to the Verilator `run_codecov.sh`
> (RTL/TB/tests unchanged; 139 default + 4 wait = 143 L2), BINS2 only adds functional-bin
> analysis + diagnostics under `proposals/bins2_diag/` (not baseline). **X4 results
> unchanged: L1 130/0, core 90/90**; baseline 83 BPU / 101 core runs; RTL unchanged ==
> `bpd@7781aa6`. Numbers below remain valid.

> **Baseline `71a681a` (current, 2026-12-25; INT4 — COVLINE + COVTOG integrated;
> [`proposals/INT4.md`](proposals/INT4.md)):** baseline
> is fixed RTL unchanged == `bpd@7781aa6`, with integrated COVLINE + COVTOG collateral
> (**83 BPU tests**, 101 core runs, 71 plain + 30 special; 14 new tests). Full re-run:
> `./scr1/sim/run_x4.sh all --build --jobs 4 --out-base /tmp/x4_int4`: **L1 130/0**
> (`BPU_X_LEAF_SUMMARY checks=130 fail=0`, `BPU_SVA_SUMMARY L1 failures=0`); **core
> 90/90 PASS** = **74 plain + 16 special** (82 unique non-stress tests from 83;
> `bpu_stress` excluded; 8 COVTOG, `bpu_wfi_halt` and `bpu_trap_csr` are plain; 5 new
> trap/error specials — `bpu_tdu_trigger`, `bpu_tdu_dtrigger`, `bpu_illegal_csr`
> (`SB_FULL_TRAPS`) and `bpu_imem_err`, `bpu_dmem_err` (`SB_FULL_TRAPS` + env/plusargs
> `9000..9004`) — run special-only), `X4_MONITOR xfail=0` in all 90, `inject=1` (90/90),
> `BPU_SVA_SUMMARY CORE failures=0` (90/90), 0 mismatches; `X4 RESULT CORE: pass=90
> fail=0`. Totals: **127 142** instructions, **820** trap-tail records, **153 764**
> cycles, **1 529 805** X-checks, **153 968** injection cycles (BHT 131 132 / BTB 126 917 /
> IBTB 144 884 / RAS 145 354), gated-benign X BTB 116 946 / IBTB 142 722 / BTF 0.
> Logs `/tmp/x4_int4/summary.txt`, `/tmp/x4_int4/logs/`, plan `/tmp/x4_int4/tests.list`;
> build stamp `872b1f1` (RTL/TB identical to `71a681a`; `71a681a` adds docs only). The
> previous 76/76 (`171a073`, 69 tests), 69/69 (`f9eeb05`) and 64/64 (C31-baseline) are
> **historical**. The X4 default list still does **not** include the mid/late specials
> (`bpu_irq_reset_pending_mid/late`, `bpu_ras_early_trained_mid`), which are only in the
> core UVM `run_cov.sh`/`run_xsim_codecov.sh` sets; therefore 90, not 93 — a default-list
> limitation, not a FAIL. Scope: this document covers C29/CFG-14/TP-057 (simulation
> 4-state X); B10/TP-064 are integrated/closed elsewhere, and the C31 follow-up, RAS flush
> on `fence.i`, and formal (4-state/unbounded) are **not covered here** — see
> [`verification_report.md`](verification_report.md) and
> [`proposals/FIXINT.md`](proposals/FIXINT.md). Основной текст ниже (69/64 прогона) —
> historical; текущие числа — в этом блоке и в §3.2/§5.

> **Historical — baseline `171a073` (2026-12-25; INT3, 69-test set):** baseline is fixed RTL unchanged
> == `bpd@7781aa6` with integrated C31F + WTESTS verification collateral (**69 BPU
> tests**, 87 core runs, 62 plain + 25 special). Full re-run:
> `./scr1/sim/run_x4.sh all --build --jobs 4 --out-base /tmp/x4_int3`: **L1 130/0**
> (`BPU_X_LEAF_SUMMARY checks=130 fail=0`, `BPU_SVA_SUMMARY L1 failures=0`); **core
> 76/76 PASS** = **65 plain + 11 special** (68 unique non-stress tests from 69;
> `bpu_stress` excluded; the 7 new tests — 5 C31F + `bpu_smc_ibtb_other` +
> `bpu_ras_early_trained` — are included as plain), `X4_MONITOR xfail=0` in all 76
> (76/76), `inject=1` (76/76), `BPU_SVA_SUMMARY CORE failures=0` (76/76),
> 0 mismatches; `X4 RESULT CORE: pass=76 fail=0`, `X4 RESULT L1 PASS`. Totals:
> **120 935** instructions, **774** trap-tail records, **143 328** cycles,
> **1 435 489** X-checks, **143 504** injection cycles (BHT 121 727 / BTB 117 659 /
> IBTB 135 266 / RAS 135 355), gated-benign X BTB 108 441 / IBTB 134 177 / BTF 0.
> Logs `/tmp/x4_int3/summary.txt`, `/tmp/x4_int3/logs/`; the previous fixed-RTL
> **69/69** (62-test set, 61 unique non-stress) and C31-baseline **64/64** are
> **historical**. The X4 default list does **not** include the mid/late specials
> (`bpu_irq_reset_pending_mid/late`, `bpu_ras_early_trained_mid`), which are only in the
> core UVM `run_cov.sh`/`run_xsim_codecov.sh` sets; therefore 76, not 79 — a default-list
> limitation, not a FAIL. Scope: this document covers C29/CFG-14/TP-057 (simulation
> 4-state X); B10/TP-064 are integrated/closed elsewhere, and the C31 follow-up, RAS flush
> on `fence.i`, and formal (4-state/unbounded) are **not covered here** — see
> [`verification_report.md`](verification_report.md) and
> [`proposals/FIXINT.md`](proposals/FIXINT.md). Основной текст ниже (69/64 прогона) —
> historical; текущие числа — в этом блоке и в §3.2/§5.

> **Historical — fixed-RTL baseline `f9eeb05` (2026-12-24, 62-test set):** baseline was the **fixed RTL**
> (`bpd` `7c15546` D-01/OI-11 + `7781aa6` D-02/OI-13, merge `b91cee9`; verification
> collateral `f9eeb05`). Full re-run: **69/69** core runs PASS (58 plain + 11 special;
> 61 unique non-stress tests, `bpu_stress` excluded), xfail=0, SVA failures=0,
> inject=1; L1 X-bench **130/0** (`BPU_SVA_SUMMARY L1 failures=0`); totals **117 416**
> instructions, 774 trap-tail records, **138 905** cycles, **1 390 854** X-checks,
> 139 067 injection cycles (BHT 118 451 / BTB 114 353 / IBTB 130 867 / RAS 130 960),
> gated-benign X BTB 105 211 / IBTB 129 831. Logs `/tmp/fixint_logs/x4.log`,
> `/tmp/x4_fixint/`; the previous C31-baseline sweep **64/64** (58-test set, 117 007
> instructions, 145 099 cycles, 1 437 492 X-checks, 145 251 injection cycles) is
> **historical**. Scope:
> this document covers C29/CFG-14/TP-057 (simulation 4-state X); B10/TP-064 are
> integrated/closed elsewhere, and the C31 follow-up, RAS flush on `fence.i`, and
> formal (4-state/unbounded) are **not covered here** — see
> [`verification_report.md`](verification_report.md) and
> [`proposals/FIXINT.md`](proposals/FIXINT.md). Основной текст ниже (64 прогона) —
> historical C31-baseline; текущие числа — в этом блоке и в §3.2/§5.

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

**Current-set note (baseline `71a681a`, 2026-12-25):** the X-sweep is re-executed on the
**current 83-test BPU set**: **90 core runs = 74 plain + 16 special**, **82 unique
non-stress hex** + L1 X-bench; **90/90 PASS**, `X4 RESULT CORE: pass=90 fail=0`,
`X4 RESULT L1 PASS`. The 16 special runs = 8 special-plusarg runs (7 non-special repeats
of a plain-set test + `bpu_overlap_rvi_imemwait0` with `IMEM_STALL=00000000`) + 3
special-only misaligned tests (`bpu_trap_misalign_t2/other`,
`bpu_trap_store_misalign`, `SB_ALLOW_DUT_TRAP`) + 5 new special-only trap/error tests
(`bpu_tdu_trigger`, `bpu_tdu_dtrigger`, `bpu_illegal_csr` with `SB_FULL_TRAPS`;
`bpu_imem_err`, `bpu_dmem_err` with `SB_FULL_TRAPS` + env/plusargs `9000..9004`).
`bpu_stress` remains excluded (500 us core UVM timeout; passes in L2 and with
`run_cov.sh -a`/`TEST_TIMEOUT_NS=4000000`). The 14 new tests: 8 COVTOG, `bpu_wfi_halt`
and `bpu_trap_csr` are plain; 5 are special-only (above).

**Historical `171a073` set note (2026-12-25; INT3):** **76 core runs = 65 plain +
11 special**, **68 unique non-stress hex**, **76/76 PASS** (69-test set; 7 new tests
5 C31F + T-1 + T-3 in plain). The 11 special runs = 8 special-plusarg + 3 special-only
misaligned tests (`SB_ALLOW_DUT_TRAP`). **Historical fixed-RTL set note (`f9eeb05`,
2026-12-24):** **69 core runs = 58 plain + 11 special**, **61 unique non-stress hex**;
runs = 54 plain + 10 special**, **57 unique non-stress hex**, **64/64 PASS** (data commit
`6382ef0`, RTL `bpd@8b25359`); the 53-test sweep (**59 runs = 49 plain + 10 special,
52/53 hex**, build `20dada3`/`0d7c20a`, `/tmp/x4_m6c`) and the 48-test sweep
(54 runs = 44 plain + 10 special, 47/48 hex, build `5312897`) are historical. The 2 I-side
wait specials are part of the current coverage default (101-run set), and the 90-run
X-sweep includes `bpu_overlap_rvi_imemwait0` (historical 87-run default / 76-run sweep).

**D-01/OI-11 note (fixed in `bpd` `7c15546`, merged `b91cee9`):** the X-sweep runs on the
default I-side plus the special `bpu_overlap_rvi_imemwait0`; D-01 is fixed on the current
baseline, where the full I-side wait sweep is **498/498** (6 patterns × 83) and the X-sweep
is **90/90** (historical `171a073`: 414/414 and 76/76; `f9eeb05`: 372/372 and 69/69).
**Historically** the 64/64 C31-baseline sweep did not cover D-01/OI-11 (safe-class BTB
steer при `entered_high=1` под I-side wait): `bpu_overlap_rvi` passed the X-sweep but
failed 3/6 I-side wait patterns (imem **345/348**). The cycle-6 tests
(`bpu_straddle_pair`, `bpu_misfetch_q4`) pass the X-sweep and all 6 I-side wait patterns.
C29/CFG-14 remains closed for 4-state X-injection on default; the C31 follow-up, RAS
flush on `fence.i`, and formal 4-state/unbounded proofs are **not covered here**.

**Что означает CFG-14.** По плану (`BPU-CFG-14`): all-on конфигурация
(1/1/1/1/1/1/1: BTFN+BHT+BTB+RAS+IBTB+RVIUN+RVCLO, размеры 1024/256/64/4, очередь 4) в
4-state xsim, «directed set in 4-state mode» + X monitor. Отдельной сборки CFG-14 не
требует: это та же all-on сборка (параметры CFG-01), запущенная на 4-state xsim с
X-монитором. В текущем re-run используется all-on default build (BHT 1024/10, BTB 256/8,
IBTB 64/6, RAS 4, Q4, RVC on) и **90-прогонный набор** (74 обычных + 16 специальных; 82 уникальных non-stress теста из
83); все 83 hex из `scr1/build/bpu_tests` кроме `bpu_stress` (он не укладывается в 500 us
таймаут core UVM и исключён и в X-sweep, и в default coverage-регрессии) — 82 уникальных
теста; 3 mid/late specials в X4 default не входят.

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
Сборка core финального sweep привязана к `89154fe` (data commit `6382ef0`; RTL identical; исторически `5312897` — см. §6.5).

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

### 3.2 Core: 90-прогонный all-on sweep с `+X_INJECT` и X-монитором

**Current — baseline `71a681a` (2026-12-25; INT4):** команда
`./scr1/sim/run_x4.sh all --build --jobs 4 --out-base /tmp/x4_int4`; сборка ядра
привязана к `872b1f1` (RTL/TB unchanged == `bpd@7781aa6`; `71a681a` adds docs only),
per-run `xsim.dir` snapshot + plusarg-гейт по `# xsim` command line; логи —
`/tmp/x4_int4/logs/`, сводка — `/tmp/x4_int4/summary.txt`, план —
`/tmp/x4_int4/tests.list`. Все 90 прогонов прошли plusarg-гейт.

- **90 прогонов = 74 обычных + 16 специальных**, **82 уникальных non-stress теста** из
  83 `scr1/build/bpu_tests`: 8 special-plusarg (`bpu_ras_dmemwait`, `bpu_reset_trained_mid`,
  `bpu_reset_steered_mid`, `bpu_reset_early`, `bpu_reset_midclean`, `bpu_late_trained`,
  `bpu_late_steered`, `bpu_overlap_rvi_imemwait0`) + 3 special-only misaligned
  (`bpu_trap_misalign_t2`, `bpu_trap_misalign_other`, `bpu_trap_store_misalign`,
  `SB_ALLOW_DUT_TRAP`) + 5 new special-only trap/error tests (`bpu_tdu_trigger`,
  `bpu_tdu_dtrigger`, `bpu_illegal_csr` with `SB_FULL_TRAPS`; `bpu_imem_err`,
  `bpu_dmem_err` with `SB_FULL_TRAPS` + env/plusargs `9000..9004`). The 8 COVTOG tests,
  `bpu_wfi_halt` and `bpu_trap_csr` are plain. Исключён только `bpu_stress` (500 us
  core-таймаут; в L2 проходит и в `run_cov.sh -a` с `TEST_TIMEOUT_NS=4000000`).
  3 mid/late specials
  (`bpu_irq_reset_pending_mid/late`, `bpu_ras_early_trained_mid`) в X4 default не входят
  (они только в core UVM `run_cov.sh`/`run_xsim_codecov.sh`); это ограничение списка X4,
  не FAIL.
- **90/90 PASS**; на всех 90: `X4_MONITOR ... xfail=0`, `inject=1`,
  `BPU_SVA_SUMMARY CORE failures=0`, `UVM_ERROR : 0`, `UVM_FATAL : 0`, `[TEST] PASS`,
  L2/ISS — 0 mismatches; L1 X-bench **130/0**.
- Агрегат по 90 прогонам (baseline `71a681a`; из `/tmp/x4_int4/summary.txt`): **127 142**
  сравненных инструкции (**820** trap-tail записей), **153 764** такта, **1 529 805**
  X-проверок монитора, **0** ошибок X/SVA/UVM/ISS; инъекция активна **153 968** тактов:
  BHT 131 132, BTB 126 917, IBTB 144 884, RAS 145 354; gated-benign X наблюдён на BTB
  116 946 и IBTB 142 722 тактах, BTFN в core — 0.
- Проверка evidence по 5 новым specials: `bpu_imem_err`/`bpu_dmem_err` — в логах
  `MEM_ERR: IMEM/DMEM error range [00009000,00009004)`, `SB_FULL_TRAPS` в командной
  строке xsim, 118/125 instructions compared, 0 mismatches; `bpu_tdu_trigger` 105,
  `bpu_tdu_dtrigger` 141, `bpu_illegal_csr` 170 инструкций, 0 mismatches, xfail=0.

**Historical — `171a073` 76-прогонный sweep (69-test set, 2026-12-25; INT3):** команда
`./scr1/sim/run_x4.sh all --build --jobs 4 --out-base /tmp/x4_int3`; **76/76 PASS** =
65 plain + 11 special (68 unique non-stress tests); агрегат: 120 935 инструкций
(774 trap-tail), 143 328 тактов, 1 435 489 X-проверок, инъекция 143 504 тактов
(BHT 121 727 / BTB 117 659 / IBTB 135 266 / RAS 135 355), gated BTB 108 441 /
IBTB 134 177, BTFN 0.

**Historical — fixed RTL `f9eeb05` 69-прогонный sweep (62-test set, 2026-12-24):** команда
`./scr1/sim/run_x4.sh all --build --jobs 4 --out-base /tmp/x4_fixint`; сборка ядра
привязана к `f9eeb05`; 69 прогонов = 58 обычных + 11 специальных (61 уникальный non-stress
тест); **69/69 PASS**; агрегат: 117 416 инструкций (774 trap-tail), 138 905 тактов,
1 390 854 X-проверки, инъекция 139 067 тактов (BHT 118 451 / BTB 114 353 / IBTB 130 867 /
RAS 130 960), gated BTB 105 211 / IBTB 129 831, BTFN 0.

**Historical — C31-baseline 64-прогонный sweep (58-test set, data commit `6382ef0`,
build `89154fe`; pre-fixed RTL):** `./scr1/sim/run_x4.sh all --build --jobs 4
--out-base /tmp/x4_c31int`; 64 прогона = 57 различных тестов (54 обычных + 10
специальных: `bpu_ras_dmemwait`, `bpu_reset_trained_mid`, `bpu_reset_steered_mid`,
`bpu_reset_early`, `bpu_reset_midclean`, `bpu_trap_misalign_t2`,
`bpu_trap_misalign_other`, `bpu_trap_store_misalign`, `bpu_late_trained`,
`bpu_late_steered`); **64/64 PASS**; агрегат: 117 007 инструкций (774 trap-tail),
145 099 тактов, 1 437 492 X-проверки, инъекция 145 251 тактов (BHT 124 656 / BTB
120 588 / IBTB 137 064 / RAS 137 150), gated BTB 109 023 / IBTB 136 025, BTFN 0.
Относительно 61-прогонного sweep на 55-тестовом baseline (`c1f4793`/`e08ca8d`,
`/tmp/x4_m6d`) прирост давали ровно 3 C31-теста (`bpu_irq_soft/ext/timer`): +897
инструкций, +1 216 тактов, +11 657 X-проверок (+1 222 inj-тактов, +1 012 gated BTB,
+1 188 gated IBTB); все 61 прежних прогонов дали те же значения счётчиков (116 110
инструкций, 143 883 такта, 1 425 835 X-проверок, 144 029 inj-тактов). Исторические
агрегаты 59-прогонного (`20dada3`) и 54-прогонного (`5312897`) sweep — в §7.

Выборочно (baseline `71a681a`; полные строки — в `/tmp/x4_int4/summary.txt`; строки до `bpu_ras_early_trained` — те же значения, что в 76-прогонном `171a073` sweep):

| Прогон | Инстр. | Такты | X-проверок | xfail | inj_cycles | inj BHT/BTB/IBTB/RAS | gated BTB/IBTB |
|---|---|---|---|---|---|---|---|
| `bpu_safe` | 667 | 697 | 7 201 | 0 | 699 | 497/494/697/698 | 497/697 |
| `bpu_misfetch` | 82 | 115 | 953 | 0 | 117 | 111/107/114/116 | 111/115 |
| `bpu_trap` (46 trap-tail) | 56 | 158 | 1 325 | 0 | 160 | 157/153/160/158 | 158/158 |
| `bpu_reset_trained` | 541 | 564 | 5 499 | 0 | 566 | 564/560/566/565 | 559/564 |
| `bpu_trap_illegal_raw0` (46 trap-tail) | 55 | 157 | 1 315 | 0 | 159 | 156/152/159/157 | 157/157 |
| `bpu_rvc_loop` | 24 077 | 28 111 | 288 920 | 0 | 28 113 | 24109/20108/24111/24112 | 20113/24112 |
| `bpu_rand6` | 11 593 | 12 801 | 129 740 | 0 | 12 803 | 10994/10871/12123/12124 | 9992/11894 |
| `bpu_reset_trained_mid` (MID_RESET@100) | 541 | 664 | 6 362 | 0 | 670 | 666/661/670/668 | 656/664 |
| `bpu_reset_early` (MID_RESET@8) | 667 | 705 | 7 243 | 0 | 711 | 509/506/709/710 | 505/705 |
| `bpu_reset_midclean` (MID_RESET@20) | 667 | 717 | 7 344 | 0 | 723 | 521/518/721/722 | 517/717 |
| `bpu_late_trained` (LATE_RESET) | 60 | 177 | 1 465 | 0 | 183 | 181/170/183/181 | 171/177 |
| `bpu_late_steered` (LATE_RESET) | 667 | 1 401 | 14 454 | 0 | 1 407 | 1003/994/1403/1405 | 993/1395 |
| `bpu_ras_dmemwait` (DMEM_STALL=1) | 131 | 1 177 | 8 383 | 0 | 1 179 | 1177/1163/1167/1168 | 1166/1172 |
| `bpu_trap_misalign_t2` (50 trap-tail) | 55 | 161 | 1 355 | 0 | 163 | 159/156/163/161 | 161/161 |
| `bpu_wrong_path_ras` | 65 | 90 | 753 | 0 | 92 | 89/85/92/91 | 90/90 |
| `bpu_redirect_occ` | 103 | 138 | 1 196 | 0 | 140 | 138/129/139/139 | 138/138 |
| `bpu_trap_q0` (87 trap-tail) | 56 | 238 | 1 995 | 0 | 240 | 236/232/239/238 | 238/236 |
| `bpu_trap_q4` (87 trap-tail) | 71 | 254 | 2 151 | 0 | 256 | 252/247/255/254 | 250/252 |
| `bpu_misfetch_occ` | 257 | 316 | 2 803 | 0 | 318 | 287/307/309/317 | 242/307 |
| `bpu_overlap_rvi` | 92 | 141 | 1 178 | 0 | 143 | 133/122/142/141 | 119/141 |
| `bpu_misfetch_q4` | 218 | 2 248 | 15 276 | 0 | 2 250 | 2214/2226/2249/2249 | 1704/2231 |
| `bpu_straddle_pair` | 110 | 160 | 1 330 | 0 | 162 | 150/148/157/161 | 153/155 |
| `bpu_irq_soft` | 280 | 375 | 3 614 | 0 | 377 | 295/302/374/374 | 307/372 |
| `bpu_irq_ext` | 371 | 522 | 4 973 | 0 | 524 | 421/434/521/521 | 439/516 |
| `bpu_irq_timer` | 246 | 319 | 3 070 | 0 | 321 | 255/261/319/318 | 266/300 |
| `bpu_overlap_rvi_imemwait0` (IMEM_STALL=00000000, new) | 92 | 247 | 1 866 | 0 | 249 | 239/229/248/247 | 207/247 |
| `bpu_smc_btb` (D-02 SMC, new) | 82 | 120 | 978 | 0 | 122 | 120/114/119/121 | 119/120 |
| `bpu_smc_btb_cond` (D-02 SMC, new) | 82 | 121 | 988 | 0 | 123 | 119/115/120/122 | 120/121 |
| `bpu_smc_btb_rvclo` (D-02 SMC, new) | 81 | 119 | 968 | 0 | 121 | 119/113/118/120 | 118/119 |
| `bpu_steer_rvc_misfetch` (D-01 recovery, new) | 72 | 103 | 846 | 0 | 105 | 102/98/102/104 | 100/103 |
| `bpu_irq_vectored` (C31F, new) | 542 | 761 | 7 310 | 0 | 763 | 602/622/761/760 | 624/756 |
| `bpu_irq_timer_mtime` (C31F, new) | 326 | 446 | 4 154 | 0 | 448 | 401/404/447/446 | 425/446 |
| `bpu_irq_ipic` (C31F, new) | 1 160 | 1 552 | 15 535 | 0 | 1 554 | 1203/1209/1525/1524 | 1096/1483 |
| `bpu_irq_wfi` (C31F, new) | 254 | 343 | 3 263 | 0 | 345 | 278/285/343/342 | 290/341 |
| `bpu_irq_reset_pending` (C31F, new) | 1 150 | 1 184 | 13 248 | 0 | 1 186 | 654/655/1186/1185 | 658/1184 |
| `bpu_smc_ibtb_other` (T-1, new) | 82 | 117 | 982 | 0 | 119 | 116/112/116/117 | 117/116 |
| `bpu_ras_early_trained` (T-3, new) | 5 | 20 | 143 | 0 | 22 | 22/19/21/21 | 20/20 |
| `bpu_tdu_trigger` (COVLINE special) | 105 | 131 | 1 163 | 0 | 133 | 122/128/133/132 | 131/131 |
| `bpu_tdu_dtrigger` (COVLINE special) | 141 | 180 | 1 634 | 0 | 182 | 165/176/182/181 | 179/180 |
| `bpu_illegal_csr` (COVLINE special) | 170 | 221 | 2 028 | 0 | 223 | 198/218/223/222 | 221/221 |
| `bpu_imem_err` (COVLINE special, IMEM_ERR 9000..9004) | 118 | 154 | 1 300 | 0 | 156 | 144/151/154/155 | 154/154 |
| `bpu_dmem_err` (COVLINE special, DMEM_ERR 9000..9004) | 125 | 164 | 1 473 | 0 | 166 | 151/161/166/165 | 164/164 |
| `bpu_btb_toggle` (COVTOG) | 1 353 | 2 410 | 22 202 | 0 | 2 412 | 1897/1635/2412/2411 | 1082/2410 |
| `bpu_ibtb_toggle` (COVTOG) | 862 | 2 055 | 18 446 | 0 | 2 057 | 2050/2042/1289/1672 | 2030/269 |
| `bpu_addr_toggle` (COVTOG) | 1 140 | 1 181 | 11 124 | 0 | 1 183 | 1173/1159/1183/1182 | 1138/1181 |
| `bpu_ras_toggle` (COVTOG) | 378 | 617 | 5 308 | 0 | 619 | 609/525/543/552 | 456/512 |
| `bpu_data_toggle` (COVTOG) | 1 044 | 1 384 | 13 548 | 0 | 1 386 | 1057/1239/1386/1385 | 1226/1384 |
| `bpu_straddle_toggle` (COVTOG) | 351 | 470 | 4 580 | 0 | 472 | 394/389/472/471 | 277/470 |
| `bpu_mret_toggle` (COVTOG) | 272 | 419 | 3 735 | 0 | 421 | 398/393/421/420 | 397/419 |
| `bpu_trap_csr` (COVTOG, 46 trap-tail) | 55 | 157 | 1 315 | 0 | 159 | 156/152/159/157 | 157/157 |

Во всех строках `inject=1`, SVA failures=0, 0 mismatches. Остальные 40 прогонов
(90 − 50 строк таблицы) — PASS с теми же гейтами (включая `bpu_entered_high`,
`bpu_fencei`, `bpu_rand1..12`, `bpu_rvclo*`, `bpu_straddle`, `bpu_ibtb`, `bpu_trap_*`,
`bpu_reset_steered*`, оставшиеся reset/late-reset/`SB_ALLOW_DUT_TRAP` специальные).

### 3.3 Baseline без инъекции (X-монитор активен)

Чтобы отделить эффект инъекции от обычного 4-state прогона, в историческом 54-прогонном
sweep тот же build был прогнан на `bpu_safe` без `+X_INJECT` (отдельный out-base
`/tmp/x4_base`); в текущем 90-прогонном re-run (baseline `71a681a`) baseline-прогон также
не повторялся (значения `bpu_safe` совпадают с историческими; historical 76-run: 7201/497/697):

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

L1 default регрессии на `71a681a` **не перезапускались** (RTL и `scr1/tb/uvm/bp` не
менялись; historical fixed-RTL `f9eeb05`: `bp_smoke` 2568, `bp_loop_directed` 2688,
`bp_pattern_directed` 2939, `bp_callret_directed` 2801, `bp_alias_directed` 2744,
`bp_reset_directed` 2717, `bp_random_test` 6357, `bp_stress_test` 14935 checks — все PASS,
0 mismatches, `BPU_SVA_SUMMARY L1 failures=0`, логи `/tmp/fixint_logs/l1_*.log`). L1
X-bench на `71a681a` — **130/0** (`BPU_SVA_SUMMARY L1 failures=0`); FIXINT reports L1
**9/9** as these 8 default tests + `bp_trace_replay`. L2/ISA-наборы на `71a681a`
перепроверены отдельно: L2 **83/83** (config matrix CFG-01/02/09/12 83/83, codecov
139/139), imem **498/498**, dmem **498/498**, ISA **56/56**, core UVM **101/101**
(см. [`verification_report.md`](verification_report.md),
[`proposals/INT4.md`](proposals/INT4.md)); X-sweep покрывает 82 из 83 hex
(`bpu_stress` исключён). Исторически `171a073`: L2 69/69, imem/dmem 414/414, codecov
125/125, core 87/87, X-sweep 76/76 (68/69 hex); на C31-baseline: L2 58/58, imem 345/348 (D-01 тогда
открыт), codecov 114/114, ISA 56/56, X-sweep 64/64 (57/58 hex); fixed-RTL `f9eeb05`:
L2 62/62, imem/dmem 372/372, codecov 118/118, core 77/77, X-sweep 69/69 (61/62 hex).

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
   `run_cov.sh`). В 90-прогонный набор входят 82/83 hex (74 plain + 16 special). Пять
   новых trap/error-тестов (COVLINE) входят как special-only с `SB_FULL_TRAPS` (+ env
   `9000..9004` для `bpu_imem_err`/`bpu_dmem_err`). Три
   mid/late specials (`bpu_irq_reset_pending_mid/late`, `bpu_ras_early_trained_mid`)
   в X4 default не входят (они только в core UVM `run_cov.sh`/`run_xsim_codecov.sh`) —
   ограничение default-списка X4, не FAIL.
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
| **C29** (T-C29: programs in xsim 4-state, X monitor) | **Закрыто (simulation, 4-state xsim)**: формализованный X-injection sweep + X-монитор; **90 core-прогонов all-on (82/83 тестов) + L1 X-bench; 0 X-ошибок** | Остаётся только вне-симуляционная часть (formal 4-state, FV-012) и оговорки §4 (scope инъекции, `bpu_stress`, mid/late specials); historical 76/76 (68/69), 69/69 (61/62), 64/64 (57/58) |
| **CFG-14** (4-state X run, all on) | **Закрыто для all-on 4-state прогона + X-монитора**: **90/90 PASS (82/83 тестов; `bpu_stress` исключён; 74 plain + 16 special)**, X monitor `xfail=0` | `bpu_stress` (таймаут core UVM); 3 mid/late specials в X4 default; 4-state других CFG; formal 4-state |
| **TP-057** (X-propagation: no X на выходах; gated X benign) | **Закрыто на уровне 4-state симуляции**: A-001..004, RM-01 knownness, strict 4-state scoreboard, X-монитор (0 X на валидных/архитектурных выходах); gated X (BTB/IBTB payload при `hit=0`, BTFN target при `vd=0`) продемонстрирован и benign | Формальное доказательство X-propagation (FV-012 4-state) — открыто (M4) |

Не закрывается этой работой: C31 follow-up C31F (vectored `mtvec`, `mtime`, IPIC-16,
WFI/reset; **интегрирован в `171a073`**, 5 тестов + ISS/TB; ограничения NMI/debug/MIE
timing — см. [`proposals/C31F.md`](proposals/C31F.md)), B10 (trace replay; **интегрирован/verified**
(commit `8544964`): L1 9/9, **TP-064 implemented/verified — RM-01 mutation controls
(`proposals/MUT.md`); RM-02 offline (`bpsim`) dropped by user — scope note**; TP-071
profile counters out of scope), формальные 4-state/unbounded-утверждения; A-028/I-side
wait-state закрыты в `1d5d84d` (вне X-sweep). D-01/OI-11 и D-02/OI-13 **Fixed/Closed**
(RTL `7c15546`/`7781aa6`, merge `b91cee9`, collateral `f9eeb05`); **RAS flush on
`fence.i`** — D-02 fix A (BTB flush on `fence.i`) formally proven in FORMAL4 (leaf
unbounded P_SIZE=8, EXU/IFU bounded d6; [`proposals/FORMAL4.md`](proposals/FORMAL4.md)),
RAS `ras_flush_i` remains tied 0 in the IFU — not covered here.
T-B01/T-B09 (reset/X-free на L1) подтверждаются прогонами
`bp_smoke`/`bp_sva_directed` и X-bench’ем (reset с X).

## 6. Команды и артефакты

Все пути сборки/логов — в `/tmp/x4*` (репозиторий не засоряется; `OUT`-каталоги
других задач не затрагиваются). Скрипт принимает `VIVADO_SETTINGS` (как `run.sh`),
`TESTS_DIR`, `JOBS`, `X4_TIMEOUT_S`; вне `/tmp/x4*`/`*/x4*` out-base отказывается
работать.

```bash
# Полный воспроизводимый sweep: L1 X-bench + 90 core-прогонов (+X_INJECT + X-монитор)
./scr1/sim/run_x4.sh all --build --jobs 4 --out-base /tmp/x4_int4

# Только L1 X-bench / только core (переиспользуя сборку)
./scr1/sim/run_x4.sh l1 --build
./scr1/sim/run_x4.sh core --no-build --inject --jobs 4

# Подмножество тестов
./scr1/sim/run_x4.sh core --no-build --inject \
  --tests "bpu_safe bpu_misfetch bpu_trap bpu_reset_trained bpu_trap_illegal_raw0"

# Baseline без инъекции, но с X-монитором (отдельный base, чтобы сохранить 90-сводку)
mkdir -p /tmp/x4_base && cp -a /tmp/x4_int4/uvm /tmp/x4_base/uvm \
  && cp /tmp/x4_int4/verification_commit.txt /tmp/x4_base/
./scr1/sim/run_x4.sh core --no-build --no-inject --tests "bpu_safe" --out-base /tmp/x4_base

# Штатные регрессии (без hook; отдельные OUT в /tmp)
OUT=/tmp/x4_l1_def ./scr1/tb/uvm/bp/run.sh build
OUT=/tmp/x4_l1_def ./scr1/tb/uvm/bp/run.sh run UVM_TESTNAME=bp_smoke
OUT=/tmp/x4_l1_def ./scr1/tb/uvm/bp/run.sh run UVM_TESTNAME=bp_sva_directed
OUT=/tmp/x4_core_def ./scr1/tb/uvm/core/run.sh build
OUT=/tmp/x4_core_def ./scr1/tb/uvm/core/run.sh run "$PWD/scr1/build/bpu_tests/bpu_safe.hex" PRELOAD
```

Артефакты текущего re-run (эфемерные, в `/tmp`): сборки `/tmp/x4_int4/l1`,
`/tmp/x4_int4/uvm`; логи `/tmp/x4_int4/logs/l1_x_leaf.log`,
`/tmp/x4_int4/logs/core_<label>.log`; сводка `/tmp/x4_int4/summary.txt`, список
прогонов `/tmp/x4_int4/tests.list`; отметка сборки
`/tmp/x4_int4/verification_commit.txt` = `872b1f1` (RTL/TB identical to `71a681a`).
Исторические артефакты: `/tmp/x4_int3/*` — 76-прогонный sweep на 69 тестах
(`171a073`); `/tmp/x4_fixint/*` — 69-прогонный sweep на 62 тестах (`f9eeb05`);
`/tmp/x4_c31int/*` — 64-прогонный sweep на 58 тестах (`6382ef0`/`89154fe`);
`/tmp/x4_m6c/*` — 59-прогонный sweep на 53 тестах (`20dada3`/`0d7c20a`);
`/tmp/x4_fix/*` — 54-прогонный sweep на 48 тестах (`5312897`); `/tmp/x4_base/uvm`,
`/tmp/x4_l1_def`, `/tmp/x4_core_def` — исторические регрессионные out-каталоги. При смене
HEAD `run_x4.sh` требует пересборку (`--build`) или `ALLOW_COMMIT_MISMATCH=1` (только если
RTL/TB не менялись).

### 6.5 Замечание о HEAD / provenance

История: задача начиналась на `2af5a7b`; первый sweep выполнен на `9232b25`. Reviewer-8
обнаружил, что `--jobs 4` использовал общий symlink `xsim.dir`: xsim перезаписывает
`xsim.dir/tb/xsim_script.tcl` командной строкой, и параллельные прогоны могли выполнять
чужие plusargs (7/54 логов не совпали с планом; прежние агрегаты/строки были
недостоверны). В `5312897` это исправлено: каждый прогон копирует собственный снимок
`xsim.dir`, а `run.log` проверяется plusarg-гейтом (все ожидаемые `-testplusarg` и ни одного
лишнего `MID_RESET/LATE_RESET/DMEM_STALL/IMEM_STALL/SB_ALLOW_DUT_TRAP`, плюс с INT4
учитываются `SB_FULL_TRAPS`, `IMEM_ERR_*`, `DMEM_ERR_*` и evidence
`MEM_ERR: IMEM/DMEM error range`). Исторический
54-прогонный sweep на `5312897` дал `X4 RESULT CORE: pass=54 fail=0` (47/48 тестов).

**Текущий re-run (baseline `71a681a`, 2026-12-25; INT4):**
`./scr1/sim/run_x4.sh all --build --jobs 4 --out-base /tmp/x4_int4` — сборка core
привязана к `872b1f1` (`/tmp/x4_int4/verification_commit.txt`; RTL/TB unchanged ==
`bpd@7781aa6`, `71a681a` adds docs only); **90 прогонов (74 plain + 16 special;
82/83 non-stress тестов, `bpu_stress` исключён)**, `X4 RESULT CORE: pass=90 fail=0`,
`X4 RESULT L1 PASS`; 0 X/SVA/UVM/ISS ошибок; агрегаты — top note и §3.2. 8
special-plusarg прогонов включают 7 повторов plain-тестов и `bpu_overlap_rvi_imemwait0`;
3 special-only misaligned теста идут с `SB_ALLOW_DUT_TRAP`; 5 новых trap/error specials —
с `SB_FULL_TRAPS` (+ env `9000..9004` для imem/dmem). 3 mid/late specials в X4 default
не входят.

**Historical `171a073` re-run (69-test set, 2026-12-25; INT3):**
`./scr1/sim/run_x4.sh all --build --jobs 4 --out-base /tmp/x4_int3` — 76 прогонов
(65 plain + 11 special; 68/69 non-stress тестов), `X4 RESULT CORE: pass=76 fail=0`.

**Historical fixed-RTL `f9eeb05` re-run (62-test set, 2026-12-24):**
`./scr1/sim/run_x4.sh all --build --jobs 4 --out-base /tmp/x4_fixint` — 69 прогонов
(58 plain + 11 special; 61/62 non-stress тестов), `X4 RESULT CORE: pass=69 fail=0`.

**Historical C31-baseline re-run (data commit `6382ef0`; build `89154fe`):**
`./scr1/sim/run_x4.sh all --build --jobs 4 --out-base /tmp/x4_c31int` — сборка core
привязана к `89154fe` (`/tmp/x4_c31int/verification_commit.txt`; RTL identical `bpd@8b25359`,
C31 добавляет ISS IRQ + 3 теста `bpu_irq_soft/ext/timer`); **64 прогона (54 plain + 10
special; 57/58 тестов, `bpu_stress` исключён)**, `X4 RESULT CORE: pass=64 fail=0`,
`X4 RESULT L1 PASS`; программная проверка всех 64 логов подтвердила: каждая фактическая
command line `# xsim` содержит ровно плановые plusargs и ни одного лишнего; 0 X/SVA/UVM/ISS
ошибок; агрегаты — §3.2. 3 special-only misaligned теста идут с `SB_ALLOW_DUT_TRAP`,
7 остальных special-прогонов повторяют тест из plain-набора. Исторические: 61-прогонный
cycle-6 re-run (`e08ca8d`, 55 тестов), 59-прогонный (`0d7c20a`/`20dada3`, 53 теста,
`/tmp/x4_m6c`) и 54-прогонные агрегаты (`/tmp/x4_fix`, 48 тестов).

## 7. Синхронизация с общими доками (текущий baseline `71a681a`; historical `171a073`/fixed-RTL/C31-baseline ниже)

- [`verification_plan.md`](verification_plan.md): `BPU-T-C29` — closed по симуляции;
  `BPU-TP-057` — simulation-часть закрыта, formal 4-state остаётся; `BPU-CFG-14` —
  **90 прогонов all-on 4-state с X-монитором (82/83 non-stress тестов, `bpu_stress`
  исключён; 74 plain + 16 special)**; §4.3/§9 ссылаются на `x4_xcheck.md`.
- [`config_matrix.md`](config_matrix.md): `CFG-14` — выполнено (90/90 PASS, 82/83 тестов,
  агрегаты §3.2); оговорки `bpu_stress`/3 mid/late specials/formal 4-state сохранены.
- [`verification_checklist.md`](verification_checklist.md) и
  [`verification_report.md`](verification_report.md): C29/CFG-14/TP-057 обновлены до
  **90/90 (82/83 тестов)** и агрегатов §3.2; формальный 4-state оставлен открытым.
- [`assertions.md`](../tb/uvm/bp/docs/assertions.md) и
  [`bp_coverage.md`](../tb/uvm/bp/docs/tb/bp_coverage.md): CG-11 `x_free` — coverage-бина,
  твёрдые X-гейты — A-001..004, RM-01 knownness, `!==` scoreboard и X-монитор (ссылка
  на `x4_xcheck.md`).
- **Числа для синхронизации (текущий re-run, baseline `71a681a`, 83 теста):**
  90 прогонов / 82 различных non-stress теста (83 hex минус `bpu_stress`; 74 plain +
  16 special); 127 142 инструкции (820 trap-tail); 153 764 такта; 1 529 805
  X-проверок; 0 X/SVA/UVM/ISS-ошибок; инъекция 153 968 тактов (BHT 131 132 / BTB
  126 917 / IBTB 144 884 / RAS 145 354); gated X BTB 116 946 / IBTB 142 722; L1
  X-bench 130 проверок / 0 fail / SVA 0; `bpu_safe` 7 201 X-проверка монитора; the
  `run.sh` default `bpu_safe` RM-01 sample on `f9eeb05` was 19 857 checks (unchanged
  RTL/TB; the default L1/core `run.sh` regressions were not re-run on `71a681a`).
- **Historical `171a073` (69 tests; INT3):** 76 прогонов / 68 различных non-stress
  тестов (69 hex минус `bpu_stress`; 65 plain + 11 special); 120 935 инструкций
  (774 trap-tail); 143 328 тактов; 1 435 489 X-проверок; инъекция 143 504 тактов
  (BHT 121 727 / BTB 117 659 / IBTB 135 266 / RAS 135 355); gated X BTB 108 441 /
  IBTB 134 177.
- **Historical fixed-RTL (`f9eeb05`, 62 tests):** 69 прогонов / 61 различный non-stress
  тест (58 plain + 11 special); 117 416 инструкций; 138 905 тактов; 1 390 854 X-проверки;
  инъекция 139 067 тактов (BHT 118 451 / BTB 114 353 / IBTB 130 867 / RAS 130 960);
  gated X BTB 105 211 / IBTB 129 831; L1 `bp_smoke` 2568, `bp_sva_directed` 2967.
- **Исторические (C31-baseline, 58 тестов):** 64 прогона / 57 различных тестов
  (54 plain + 10 special); 117 007 инструкций (774 trap-tail); 145 099 тактов;
  1 437 492 X-проверки; инъекция 145 251 тактов (BHT 124 656 / BTB 120 588 / IBTB
  137 064 / RAS 137 150); gated X BTB 109 023 / IBTB 136 025. 59-прогонный sweep
  (`20dada3`) — 115 782 инструкции, 141 475 тактов, 1 409 229 X-проверок, инъекция
  141 617 тактов; 54-прогонный sweep (`5312897`) — 115 203 инструкции, 140 388 тактов,
  1 399 905 X-проверок, инъекция 140 520 тактов.
- **Хрупкость hook’а:** `x4_core_hook.svh` привязан к именам `i_pipe_ifu` /
  `i_bht` / `i_btb` / `i_ibtb` / `i_ras` и портам листовых модулей; при переименовании
  инстансов/портов RTL/IFU обновить hook и пересобрать `run_x4.sh --build`.
- **Не коммитить /tmp**; сборки commit-bound — после следующего коммита lead’а
  пересобрать `run_x4.sh all --build` (или `ALLOW_COMMIT_MISMATCH=1`, если изменились
  только доки).
