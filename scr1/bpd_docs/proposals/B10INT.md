# B10INT — интеграция B10/TP-063/F-026 (trace capture + L1 replay) в C31-integrated baseline

> **Durable evidence:** эта копия (`proposals/B10INT.md`) — отчёт о валидации интеграции B10; сам B10 применён в main коммитом `8544964`; `b10int.patch` и worktree `/home/toast/pvo_b10int` — исторические артефакты валидации; доки в main нормализованы пост-коммитом. Формулировки ниже («uncommitted/pending/применить») описывают состояние worktree на момент валидации.

**Worktree:** `/home/toast/pvo_b10int` (detached HEAD `53720a1`; main = C31-integrated baseline
58 тестов / 72 прогона; RTL identical `bpd@8b25359`).
**Дата:** 2026-12-20.
**Коммитов/push нет; main и другие worktree не трогались; RTL `scr1/src/**` не изменялся**
(`git diff -- scr1/src` пуст, `git diff 53720a1 -- scr1/src` пуст).
**Артефакты:** этот отчёт (`B10INT_REPORT.md`, untracked в корне worktree), `b10int.patch`
(diff от `53720a1`: код B10 + синхронизированные доки; apply-check на чистом `53720a1` — OK;
sha256 см. §6), логи `/tmp/b10int_logs/*`, сборки `/tmp/b10int_*`.

---

## 1. Что применено

1. `git apply scr1/bpd_docs/proposals/b10.patch` — **OK** (sha256 `77c063635690abe316e85c8f46
   6dd4a031eeb12e0c0bbb6a75e61e767bf38c7b`, 5 файлов: 3 modified + 2 new; `git apply --check`
   на чистом `53720a1` — OK).
   - `scr1/tb/uvm/core/tb_top.sv` (+153): opt-in capture-блок `+BP_TRACE=<path>` под
     `TB_BP_CORE_SVA_FULL` (full all-on); pre-edge update/`rst_n`, post-edge query/outputs
     leaf-портов `PIFU.i_bht/i_btb/i_ibtb/i_ras/i_bpred` + final table dump (BHT 1024 /
     BTB 256 / IBTB 64 / RAS 4).
   - `scr1/tb/uvm/bp/bp_trace_pkg.sv` (new, 746): trace v1 parser, `bp_trace_replay` UVM test,
     replay sequence, negative mutation.
   - `scr1/tb/uvm/bp/b10_mutate_trace.py` (new, 66): внешняя мутация trace-файла.
   - `scr1/tb/uvm/bp/tb_bp_top.sv` (+1): import `bp_trace_pkg`.
   - `scr1/tb/uvm/bp/run.sh` (+3/−1): `bp_trace_pkg.sv` в xvlog list.
2. `git diff -- scr1/src` пуст; RTL не менялся. `git status` после применения: 3 modified
   code + 2 new code + docs sync (§5); новых core-тестов нет (B10 — TB only).

---

## 2. Валидация B10-интеграции на baseline (58 тестов / 72 прогона; RTL identical)

### 2.1 Сборки

| Сборка | Команда | Результат |
|---|---|---|
| L1 | `OUT=/tmp/b10int_bp ./scr1/tb/uvm/bp/run.sh build` | **OK** (`L1_BUILD_RC=0`) |
| Core (all-on) | `OUT=/tmp/b10int_core ./scr1/tb/uvm/core/run.sh build` | **OK** (`CORE_BUILD_RC=0`) |

Capture-блок компилируется в core-сборке: `scr1/tb/uvm/core/tb_top.sv:23` определяет
`TB_BP_CORE_SVA_FULL` при all-on конфигурации (`SCR1_BPRED_EN+SCR1_BP_DYNAMIC+BTB+RAS_EN+IBTB+
RVIUN+RVCLO`), core build идёт с `-d SCR1_CFG_RV32IMC_MAX`; активен блок только при наличии
`+BP_TRACE=<path>` (opt-in).

### 2.2 L1 регрессия 8/8 + replay (9/9)

Все: `PASS`, `UVM_ERROR=0`, `UVM_FATAL=0`, `BPU_SVA_SUMMARY L1 failures=0`, 0 mismatches.

| L1 тест | checks | лог |
|---|---:|---|
| `bp_smoke` | 2568 | `/tmp/b10int_logs/l1_bp_smoke.log` |
| `bp_loop_directed` | 2688 | `/tmp/b10int_logs/l1_bp_loop_directed.log` |
| `bp_pattern_directed` | 2939 | `/tmp/b10int_logs/l1_bp_pattern_directed.log` |
| `bp_callret_directed` | 2801 | `/tmp/b10int_logs/l1_bp_callret_directed.log` |
| `bp_alias_directed` | 2744 | `/tmp/b10int_logs/l1_bp_alias_directed.log` |
| `bp_reset_directed` | 2717 | `/tmp/b10int_logs/l1_bp_reset_directed.log` |
| `bp_random_test SEED=1 CYCLES=400` | 6357 | `/tmp/b10int_logs/l1_bp_random_test.log` |
| `bp_stress_test SEED=7 CYCLES=1000` | 14935 | `/tmp/b10int_logs/l1_bp_stress_test.log` |
| `bp_trace_replay` (3 трассы) | см. §2.3 | `/tmp/b10int_logs/replay_*.log` |

Числа совпадают с B10 (`B10.md` §2.4); логи идентичны по checks/mismatches.

### 2.3 Core capture + L1 replay (3/3 PASS) и negative controls

Core capture (`/tmp/b10int_core`, `+PRELOAD +BP_TRACE=...`): все `[TEST] PASS`,
`UVM_ERROR=0`, `UVM_FATAL=0`, `BPU_SVA_SUMMARY CORE failures=0`; трассы **побитно идентичны**
трассам B10 (sha256):

| тест | cycles | trace size | trace sha256 | B10 sha256 | лог |
|---|---:|---:|---|---|---|
| `bpu_callret_kinds` | 622 | 1 033 408 B | `eb6b560316b382fe1aa8afb26e0f516e2f5acd04de9aa49ad860c65678276a91` | совпал | `/tmp/b10int_logs/capture_bpu_callret_kinds.log`, `/tmp/b10int_trace_bpu_callret_kinds.log` |
| `bpu_trap` | 160 | 375 058 B | `7b52da215b49114bbe8a3cacf261afde9a4bf289b56a898fc9615eda3544703e` | совпал | `/tmp/b10int_logs/capture_bpu_trap.log`, `/tmp/b10int_trace_bpu_trap.log` |
| `bpu_print` | 95 | 282 437 B | `90b4100cb27f54a497be5b8356138baac297c163f154eccd9663116db527c1e9` | совпал | `/tmp/b10int_logs/capture_bpu_print.log`, `/tmp/b10int_trace_bpu_print.log` |

L1 replay (`UVM_TESTNAME=bp_trace_replay BP_TRACE=<trace>`): **PASS 3/3**, `mutated=0`,
aligned=1, 0 mismatches во всех каналах:

| trace | cycles | outputs vs core | inputs matched | scoreboard DUT-vs-RM-01 | tables DUT-vs-core | tables RM-01-vs-core | лог |
|---|---:|---|---:|---|---|---|---|
| `bpu_callret_kinds` | 622 | 5927 checks / 0 mism | 16172 fields | 8068 / 0 | 1348 entries / 2604 checks / 0 | 1348 / 2604 / 0 | `/tmp/b10int_logs/replay_bpu_callret_kinds.log` |
| `bpu_trap` | 160 | 1440 / 0 | 4160 | 3822 / 0 | 1348 / 2410 / 0 | 1348 / 2410 / 0 | `/tmp/b10int_logs/replay_bpu_trap.log` |
| `bpu_print` | 95 | 855 / 0 | 2470 | 3205 / 0 | 1348 / 2394 / 0 | 1348 / 2394 / 0 | `/tmp/b10int_logs/replay_bpu_print.log` |

Negative controls (все **FAIL rc=1**, подтверждают, что тест не «воздух»):

| контроль | способ | rc | результат |
|---|---|---:|---|
| output flip | `+BP_TRACE_MUTATE=output` | 1 | `out_err=1`, `replay-vs-core outputs: 5927 checks, 1 mismatches`, `mutated=1`; scoreboard 8068/0 |
| BHT table flip | `+BP_TRACE_MUTATE=table_bht` | 1 | `tab_err=1, rm_tab_err=1`, 1 mismatch (1348/2604), `mutated=1` |
| BTB table flip | `+BP_TRACE_MUTATE=table_btb` | 1 | `tab_err=1, rm_tab_err=1`, 1 mismatch, `mutated=1` |
| IBTB table flip | `+BP_TRACE_MUTATE=table_ibtb` | 1 | `tab_err=1, rm_tab_err=1`, 1 mismatch, `mutated=1` |
| RAS table flip | `+BP_TRACE_MUTATE=table_ras` на callret | 1 | UVM_FATAL «no valid RAS entry in trace» (в callret RAS пуст — ожидаемо; RAS-трасса проверена в B10) |
| файл: output flip | `b10_mutate_trace.py ... output` | 1 | `out_err=1`, 1 mismatch, `mutated=0` |
| файл: BTB table flip | `b10_mutate_trace.py ... table_btb` | 1 | `tab_err=1, rm_tab_err=1`, `mutated=0` |

Логи: `/tmp/b10int_logs/neg_*.log`.

### 2.4 Core coverage 72 прогона — **72/72 PASS, +0 бинов** (`/tmp/b10int_cov_work`)

Команда: `PERF_TESTS_DIR=/tmp/cg10_perf TESTS_DIR=/tmp/b10_bpu ALLOW_COMMIT_MISMATCH=1
bash scr1/tb/uvm/core/run_cov.sh -o /tmp/b10int_cov -w /tmp/b10int_cov_work`
(`/tmp/b10int_logs/cov72.log`).

- `COV RUN summary: 72 passed, 0 failed`; в 72 логах `UVM_ERROR : 0`, `UVM_FATAL : 0`,
  `BPU_SVA_SUMMARY CORE failures=0`, `[TEST] PASS`, `0 mismatches`; 72 covdb.
- `Number of Tests: 1`; **Coverage Score 85.8847**; **707/962 = 73.49%**;
  **138 proposed / 117 remaining**, reachable 824, adjusted **85.80%**;
  `/tmp/b10int_cov_work/report/cov_summary.txt` **идентичен** baseline
  (`/tmp/c31int_cov_work/report/cov_summary.txt`, `diff` пуст), **+0 бинов**;
  per-CG как baseline (cg_pred_fetch 63/68, cg_head_predict 77/92, cg_resolve_train 122/181,
  cg_steer 66/74, cg_ras 92/100, cg_redirect 96/122, cg_alias 34/40, cg_ifu_if 36/39,
  cg_config 12/34, cg_perf 41/136, cg_reset_init 20/25, cg_err_neg 13/13, cg_ibtb 35/38).
- **Trace-off не меняет поведение/покрытие/такты:** `BPU_COV_SUMMARY`, `BPU_SVA_PERF`,
  `BPU_SVA_SUMMARY`, `[TEST] PASS` в `/tmp/b10int_cov_work/logs/{bpu_callret_kinds,bpu_trap,
  bpu_print,bpu_safe}.log` совпадают с `/tmp/c31int_cov_work/logs/*` (различие только в
  префиксе пути `/home/toast/pvo_b10int` vs `/home/toast/pvo_c31int`).
- Представительный L2 на baseline (`bpu_callret_kinds`, `/tmp/c31int_l2`, RTL identical):
  **PASS**, 382 инструкции, 0 mismatches, memory identical (`/tmp/b10int_logs/rep_l2_callret.log`).

### 2.5 X-sweep full all-on — **64/64 PASS** (+L1 130/0)

Команда: `TESTS_DIR=/tmp/b10_bpu ALLOW_COMMIT_MISMATCH=1 ./scr1/sim/run_x4.sh all --build
--jobs 4 --out-base /tmp/x4_b10int` (`/tmp/b10int_logs/x4.log`, `/tmp/x4_b10int/summary.txt`).

- **L1:** `BPU_X_LEAF_SUMMARY checks=130 fail=0 ... inj_cycles=17 ...`; `BPU_SVA_SUMMARY L1
  failures=0`; `X4 RESULT L1 PASS`.
- **Core: 64/64 PASS** (54 plain + 10 special; 57/58 тестов, `bpu_stress` исключён;
  `pass=64 fail=0`), во всех 64: `xfail=0`, `inject=1`, `inj_cycles>0`, SVA failures=0,
  0 mismatches; агрегаты: **1 437 492 X-check**, **145 099 cycles**, **117 007 instructions**,
  145 251 inj_cycles — совпадают с baseline `x4_xcheck.md`; 64 `X4_MONITOR`.
- **Совместимость capture-блока с X4-хуком:** `run_x4.sh` собирает `/tmp/x4_b10int/uvm/tb_top_x4.sv`
  из копии `tb_top.sv` и вставляет `` `include "x4_core_hook.svh" `` перед финальным `endmodule`;
  capture-блок B10 (под `TB_BP_CORE_SVA_FULL`) остаётся в копии и компилируется вместе с хуком;
  `X_INJECT`-прогоны без `+BP_TRACE` дают `xfail=0`, 64/64 PASS. Конфликтов/изменений хука не
  потребовалось.

### 2.6 Что не перезапускалось на baseline

L2 (кроме representative `bpu_callret_kinds`), ISA 56/56, dmem/imem sweeps (348/348, 345/348),
CFG matrix 52/52, CG-09 13/13→31/34, code coverage 114/114 **не перезапускались** — код L2/ISA/
cfg/coverage не изменён, RTL identical (`git diff -- scr1/src` пуст); обоснование «not affected,
RTL/L2 identical», исторические evidence остаются. Изменённые файлы B10 — только TB core
(`+BP_TRACE` opt-in), L1 (`bp_trace_pkg.sv`/`tb_bp_top.sv`/`run.sh`, не затрагивают L2/ISA/CFG
build) и docs.

---

## 3. Full integrated package (`integrated_c31.patch`) на B10-интегрированном baseline

1. `git apply --check scr1/bpd_docs/proposals/integrated_c31.patch` на B10-дереве — **OK**
   (rc=0; патч не менялся; конфликтов в `scr1/tb/uvm/core/tb_top.sv` нет — B10-блок в конце
   файла не пересекается с хунками пакета; `tb_bp_top.sv`/`run.sh` также применяются чисто).
2. Отдельная копия `/tmp/b10int_pkg` = `git archive 53720a1` + `b10.patch` + `integrated_c31.patch`
   — оба apply OK. Тесты: `build_bpu_tests.sh -o /tmp/b10int_pkg_bpu` → **62 теста**.
3. Сборки: core `/tmp/b10int_pkg_core` — OK; L1 `/tmp/b10int_pkg_bp` — OK; L2
   `/tmp/b10int_pkg_l2` — OK.
4. **L2 full-trap + memory: 62/62 PASS**, 0 mismatches, все 62 memory images идентичны
   (`/tmp/b10int_logs/pkg_l2.log`; `PKG_L2_RC=0`).
5. **L1 capture/replay на combined RTL (D-01+D-02 fix A + C31): 5/5 PASS**, 0 mismatches во
   всех каналах; tie-off `btb_flush_i=0` не мешает:
   - `bpu_callret_kinds` 622 цикла: 5927 outputs/0, scoreboard 8068/0, tables 2604+2604/0;
   - `bpu_trap` 160: 1440/0, 3822/0, 2410+2410/0;
   - `bpu_print` 95: 855/0, 3205/0, 2394+2394/0;
   - `bpu_safe` 699: 7691/0, 10052/0, 2406+2406/0;
   - `bpu_wrong_path_ras` 92: 828/0, 3209/0, 2409+2409/0.
   Логи `/tmp/b10int_logs/pkg_{capture,replay}_*.log`, трассы `/tmp/b10int_pkg_trace_*.log`.
   Ограничение: flush-события `fence.i` (D-02) trace v1 не наблюдает (в выбранных трассах их
   нет); SMC/fence.i-трассы не заявляются.
6. **Core coverage полного пакета (77 прогонов):** см. §3.7 (результат ниже).
7. **X-sweep полного пакета:** см. §3.8 (результат ниже).

### 3.7 Core coverage 77 прогонов (`/tmp/b10int_pkg_cov_work`)

Команда: `PERF_TESTS_DIR=/tmp/cg10_perf TESTS_DIR=/tmp/b10int_pkg_bpu ALLOW_COMMIT_MISMATCH=1
bash scr1/tb/uvm/core/run_cov.sh -o /tmp/b10int_pkg_cov -w /tmp/b10int_pkg_cov_work`
(`/tmp/b10int_logs/pkg_cov77.log`, `PKG_COV77_RC=0`).

- **77/77 PASS** (`COV RUN summary: 77 passed, 0 failed`; 77 логов, 77 covdb, 77
  `tests.list` = 55 plain + 22 special — идентичен `INTEGRATED_C31.md` плану, 67 hex);
  во всех 77: `UVM_ERROR=0`, `UVM_FATAL=0`, `BPU_SVA_SUMMARY CORE failures=0`,
  `[TEST] PASS`, `0 mismatches`.
- Merged coverage: **707/962 = 73.49%**, **Coverage Score 85.8847**, **138 proposed / 117
  remaining**, reachable 824, adjusted **85.80%**, **+0 бинов** относительно baseline:
  `/tmp/b10int_pkg_cov_work/report/cov_summary.txt` **идентичен** `/tmp/b10int_cov_work/report/cov_summary.txt`
  (`diff` пуст); xcrg report совпадает с `/tmp/int2_cov_work` (только дата/команда/CP sample
  counts).
- Fixed-RTL M5-контрольные прогоны: `wl_lfsr` cycles=51599, `wl_mix` cycles=26050 — совпадают
  с `INTEGRATED_C31.md`/`performance.md` §4a; `bpu_smc_btb*`/`bpu_steer_rvc_misfetch`/
  `bpu_overlap_rvi_imemwait0` PASS.

### 3.8 X-sweep полного пакета

Команда: `TESTS_DIR=/tmp/b10int_pkg_bpu ALLOW_COMMIT_MISMATCH=1 ./scr1/sim/run_x4.sh all --build
--jobs 4 --out-base /tmp/x4_b10int_pkg` (`/tmp/b10int_logs/pkg_x4.log`,
`/tmp/x4_b10int_pkg/summary.txt`).

- **L1 PASS**: `BPU_X_LEAF_SUMMARY checks=130 fail=0 ...`; SVA failures=0.
- **Core: 69/69 PASS** (58 plain + 11 special; `X4 RESULT CORE: pass=69 fail=0`,
  `PKG_X4_RC=0`); во всех 69 `xfail=0`, `inject=1`, `inj_cycles>0`, SVA failures=0, 0
  mismatches; агрегаты: **1 390 839 X-check**, **138 903 cycles**, **117 419 instructions**,
  139 065 inj_cycles; 69 `X4_MONITOR`.
- `run_x4.sh` из пакета (счётчики 69-run) + `x4_core_hook.svh` совместимы с B10 capture-блоком
  в `tb_top.sv` (хук вставляется перед финальным `endmodule`; сборка с `X_INJECT` без
  `+BP_TRACE` — 69/69 PASS).

---

## 4. Синхронизация документации (в `b10int.patch`)

B10/TP-063/F-026 переведены из **validated proposal** в **Integrated/Verified** (P2; worktree
`/home/toast/pvo_b10int`, HEAD `53720a1`, uncommitted; `b10.patch` — historical proposal artifact);
TP-063 — Implemented/Verified; **TP-064 — Implemented/Verified (RM-01 mutation controls; `+BP_MODEL_MUTATE`, `proposals/MUT.md`); RM-02 offline (`bpsim`) dropped by user — scope note, cross-model not claimed**; TP-071/F-026 optional profile counters —
open; C31/OI-03 — Integrated/Closed P2; D-01/OI-11 и D-02/OI-13 — OPEN (S2; full package
`integrated_c31.patch` проверен, не применён; owner decision); M2/M4/M6/M7 OPEN/PARTIAL; NOT READY.

Изменённые доки (10 files):
- `scr1/bpd_docs/proposals/B10.md` — статус Integrated/Verified + интеграционная валидация,
  исторический proposal-контекст сохранён.
- `scr1/bpd_docs/proposals/README.md` — строка B10 и «Как применить».
- `scr1/bpd_docs/verification_plan.md` — CO-01 impact, F-026, §3.4 trace replay row, TP-063
  Implemented/Verified, TP-071 open, BPU-T-B10 row, §4.3 note, F-026 mapping.
- `scr1/bpd_docs/verification_report.md` — Date/Status, verdict, out-of-scope, M3 summary,
  §5.1 B10 subsection (Integrated/Verified + интеграционная валидация + combined), §5.4 row,
  F-024/026 row, B10 test row, M3 milestone, conditions (e)/(f), R4.
- `scr1/bpd_docs/verification_checklist.md` — статус-блок, M3 B10 item `[x]`, M3 summary,
  M3 closure, B10 table row, «Что нужно» п.2.
- `scr1/bpd_docs/x4_xcheck.md` — статус B10 в §5.
- `scr1/tb/uvm/bp/docs/environment.md` — строка B10.
- `scr1/tb/uvm/bp/docs/test_conditions.md` — B10 раздел + combined/fence.i caveat.
- `scr1/tb/uvm/bp/docs/assertions.md` — B10 note (новых SVA нет).
- `scr1/tb/uvm/bp/docs/verification_questions.md` — B10 интегрирован/verified.

Проверка ссылок: все относительные markdown-ссылки в изменённых доках существуют
(249 ссылок, 0 broken).

---

## 5. Ограничения / что не проверено

- B10: только full all-on (`TB_BP_CORE_SVA_FULL`/CFG-01); partial/off конфигурации не
  поддерживают capture (исключён препроцессором); trace-replay для других размеров не заявляется.
- B10: X/Z-входы канонизируются в 0 (только `vd=0`/невалидный индекс/reset), core-X-выходы
  маскируются (не X-robustness; покрыто C29/x4); mid/late reset с `+BP_TRACE` не комбинировались;
  leaf-блоки/таблицы (не IFU control path/архитектурный поток); trace v1 plain text ~1.7 КБ/цикл,
  длинные stress-программы дают большие файлы; trace-файлы в патч не включены.
- Combined full package: flush-события `fence.i` (D-02) trace v1 не наблюдает; SMC/fence.i
  трассы не заявлялись (5/5 выбранных не-SMC трасс PASS). Formal/M5 полного пакета не
  перезапускались (RTL identical combined; evidence `INTEGRATED_C31.md`/`performance.md` §4a).
- Baseline L2/ISA/dmem/imem/CFG/CG-09/codecov не перезапускались (RTL/L2/ISA/cfg identical);
  representative L2 `bpu_callret_kinds` PASS.
- `B10INT_REPORT.md` — отдельный untracked deliverable в корне worktree; в `b10int.patch`
  включены код B10 и синхронизированные доки (не сам отчёт и не `b10int.patch`).
- Коммитов/push нет; main не трогался; `b10.patch`/`integrated_c31.patch` не изменялись.

---
## 5a. Evidence provenance (post-reviewer-29)

- Интеграционные L1/capture/replay/negative/cov72-логи сняты в worktree `/home/toast/pvo_b10int`
  на `53720a1` + `b10.patch`; 5 файлов кода побайтно совпадают с коммитом `8544964`
  (`git diff 53720a1..8544964` по 5 файлам пуст), RTL/tests идентичны.
- Reviewer-29 независимо пересобрал L1 и core на `a5efec1` и воспроизвёл `bp_smoke` (2568/0),
  `bp_callret_directed` (2801/0), replay callret (622 цикла: 5927/0, 8068/0, 2604+2604/0),
  replay trap (160: 1440/0, 3822/0, 2410+2410/0), negative controls `output`/`table_btb`/
  внешнюю файловую мутацию/`table_ras` на trap (все rc=1) и core capture `bpu_callret_kinds`
  с побитно идентичным trace (sha256 `eb6b5603…`).
- Полные прогоны 72/77 core coverage, L2 62/62, X 64/64/69/69 и combined replay 5/5 на самом
  коммите `8544964`/`a5efec1` не перезапускались; их логи — из worktree/архива
  `/tmp/b10int_pkg` (`53720a1` + `b10.patch` + `integrated_c31.patch`); RTL/tests/скрипты
  идентичны, независимая проверка ключевых результатов выполнена reviewer-29.
- `rep_l2_callret.log` — baseline-лог `/tmp/c31int_l2` (build `89154fe`, `ALLOW_COMMIT_MISMATCH=1`),
  не L2-прогон B10-дерева; L2 на B10-дереве не перезапускался (RTL/L2 identical).
- Negative `table_ras` на callret-трассе даёт ожидаемый `UVM_FATAL` «no valid RAS entry» (rc=1,
  не mismatch); реальный RAS-mismatch подтверждён на `bpu_wrong_path_ras` (B10) и trap-трассе
  (reviewer-29).
- `pkg`-логи сняты с архива `/tmp/b10int_pkg` без git-метаданных; `integrated_c31.patch`
  sha256 `1e4b808a…` не изменялся, apply-check на `a5efec1` — OK (reviewer-29).
- Ветка `verif_bpd` на момент ревью указывала на `ee03f65` (detached HEAD `a5efec1`);
  commit/push за lead — выполнено lead (`8544964`, `a5efec1`, `53720a1..`).

## 6. `b10int.patch`

- Diff от `53720a1`: 5 файлов кода B10 (3 modified + 2 new) + 10 синхронизированных доков;
  см. `git -C /home/toast/pvo_b10int diff --stat` и `git apply --stat /home/toast/pvo_b10int/b10int.patch`.
- `git apply --check` на чистом архиве `53720a1` — **OK** (см. §6 факт ниже); sha256 — см. ниже.
- `git diff -- scr1/src` пуст; RTL не изменён.

- Diff от `53720a1`: **15 files changed, 1063 insertions(+), 46 deletions(-)** — 5 файлов
  кода B10 (3 modified + 2 new; +968/−1 как `b10.patch`) + 10 синхронизированных доков
  (+95/−45); `git -C /home/toast/pvo_b10int diff --stat` (tracked): 13 files, 251 insertions,
  46 deletions (untracked new code files в `git diff` после `git add -N`).
- sha256: **`db8ea1c7debbe6a486c9786430b963b6e648f176c16369731813702d58b98980`**;
  размер 158601 B (`git apply --stat` — 15 файлов).
- `git apply --check` на чистом архиве `53720a1` (`/tmp/b10int_applycheck`, `git archive 53720a1`
  + `git init`): **OK** (`APPLYCHECK_CLEAN_53720A1_OK`).
- `git diff -- scr1/src` пуст; RTL не изменён; `b10.patch` (sha256 `77c06363…`) не изменялся.

---

## 7. Рекомендация lead

Применить `/home/toast/pvo_b10int/b10int.patch` в main (код B10: 5 файлов; доки: 10 файлов) после
ревью; коммит/push — за lead. B10/TP-063/F-026 — **Integrated/Verified (P2)**; **TP-064 — Implemented/Verified (RM-01 mutation controls; `proposals/MUT.md`), RM-02 offline (`bpsim`) dropped by user — scope note, not claimed**; **TP-071/F-026 profile counters остаются open**; D-01/OI-11 и D-02/OI-13 — OPEN
(owner decision; full package `integrated_c31.patch` apply-check OK и проверен на B10-baseline,
не применён); M2/M4/M6/M7 OPEN/PARTIAL; **NOT READY FOR SIGN-OFF**.
