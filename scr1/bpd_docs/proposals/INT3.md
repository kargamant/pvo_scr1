# INT3_REPORT — интеграция C31F + WTESTS в fixed-RTL baseline и полная чистая регрессия

**Worktree:** `/home/toast/pvo_int3`, detached **HEAD `46639aa`** (`46639aae7aeba69d930a379d043e7e1d2c3802d3`), fixed-RTL baseline.
**RTL:** `scr1/src/**` **не изменялся**; `git diff 46639aa -- scr1/src` пуст; RTL == `bpd@7781aa6` (fixed RTL: `7c15546` + `7781aa6`).
**Политика:** коммитов/push нет; другие worktree (`pvo_verif_bpd` и т.д.) не изменялись; `scr1/bpd_docs/**` в этом worktree не правились (только читались); новые worktree не создавались.
**Артефакты:** этот файл; логи `/tmp/int3_logs/`; скрипты `/tmp/int3_*.sh`, `/tmp/int3_parse_cov.py`; сборки/работы `/tmp/int3_*` (см. §9). Время регрессии: ~05:28–06:09 MSK 2026-12-25 (~41 мин, включая опциональные `-a` и xsim code coverage).

---

## 0. Краткий итог

| Гейт | Факт | Статус |
|---|---|---|
| Интеграция `c31f.patch` + `wtests.patch` + `run_cov.sh` | apply-check OK на `46639aa`, конфликтов нет; 69 BPU-тестов; 87 core-прогонов | **DONE** |
| L2 full-trap (69 тестов, full memory) | **69/69 PASS**, 0 mismatches, MEM identical | **PASS** |
| imem wait-state sweep (6 паттернов × 69) | **414/414 PASS**, 0 mismatch, MEM identical | **PASS** |
| dmem wait-state sweep (6 паттернов × 69) | **414/414 PASS**, 0 mismatch, MEM identical | **PASS** |
| ISA full-trap + memory | **56/56 PASS**, 0 mismatches | **PASS** |
| Core UVM coverage default (87 прогонов) | **87/87 PASS**; **709/962 = 73.70%**, xcrg Score **86.1011**; 0 UVM_ERROR/FATAL/SVA/mismatch | **PASS** |
| Waivers arithmetic (proposed) | **136 proposed / 117 remaining**; adjusted **709/826 = 85.84%**; W-35/W-37 covered (hit=1); остальные 136 hit=0 | **PASS (не утверждено)** |
| Опционально `-a` (добавлен `wl_stress`, 88 прогонов) | **88/88 PASS-equivalent**; **712/962 = 74.01%**, Score **86.2763**, CG-10 **44/136**, remaining 114, adjusted 86.20% | **PASS (факт 712, не 710 — см. §4.3)** |
| X-sweep 4-state (`run_x4.sh all --build`) | L1 **130 checks / 0 fail**; core **76/76 PASS**, **xfail=0** (76/76), SVA failures=0, inject=1 | **PASS** |
| CFG matrix (`run_cfg.sh`, 52 конфига) | **52/52** build+smoke; `failures=0`, `micro_bad=0` (52/52), `repeat_match=yes` (52/52); CFG-01/02/09/12 **69/69**, CFG-13 **37/37**, CFG-15 **37×6/6**; 290 s | **PASS** |
| CG-09 (`run_cfg_cg09.sh`, 13 конфигов) | **13/13 PASS**, merged **31/34** (22/22 CP + 9/12 cross; 3 invalid-config cross), `failures=0` | **PASS** |
| Code coverage Verilator (`run_codecov.sh --with-isa`) | **125/125** L2 PASS (69 BPU + 56 ISA); BPU/IFU/EXU/scope/RTL numbers — §6; §5.3 targets **NOT met** | **PASS (provisional)** |
| Formal re-run (bounded/small-config, 2-state) | leaf **59 covers, 4/4 mutations**; EXU **32/32 covers, 7/7**; IFU **17/17 covers, 2/2**; BMC depth 4/8/16 PASS | **PASS** |
| xsim code coverage (`--cc_type sbct`) | **87/87 PASS**, rc=0, 701 s; SCOPE 94.36/91.86/94.67/6.99% (stmt/branch/cond/toggle bits); BPU 92.86/94.74/100/3.31%; IFU 95.80/93.44/97.96/47.44%; EXU 93.33/88.78/78.57/55.26%; FSM/MC-DC не измеряются | **PASS (interim)** |
| M5 fixed-RTL | Микробенчмарки CFG-01 неизменны (227 980 / 580 591 циклов, все 7 workload'ов совпадают с FIXINT §4) | **UNCHANGED** |

**Sign-off не заявляется:** waiver'ы (136) и CG-09 3 cross не утверждены; §5.3 code coverage не выполнен; FSM/MC-DC не измеряются; формальная верификация ограничена bounded/small-config/2-state; backend ASIC не перепроверялся. См. §7–§8.

---

## 1. Интеграция

### 1.1 Патчи

На `46639aa` (чистый worktree, `git status` пуст) выполнено:

- `git apply --check` + `git apply scr1/bpd_docs/proposals/c31f.patch` → **OK**, без конфликтов.
  - 9 файлов, +1367/−73: 4 tracked ISS/TB (`scr1/sim/bpu_l2/iss_main.c`, `scr1/sim/rvfi_coverif/rv32_iss.c`, `scr1/sim/rvfi_coverif/rv32_iss.h`, `scr1/tb/uvm/core/dpi_iss.c`) + 5 новых тестов (`bpu_irq_vectored.S`, `bpu_irq_timer_mtime.S`, `bpu_irq_ipic.S`, `bpu_irq_wfi.S`, `bpu_irq_reset_pending.S`).
- `git apply --check` + `git apply scr1/bpd_docs/proposals/wtests.patch` → **OK**, без конфликтов.
  - 5 файлов, +198/−1: 4 новых файла (`bpu_smc_ibtb_other.S/.ld`, `bpu_ras_early_trained.S/.ld`) + `scr1/tb/uvm/core/run_cov.sh`.
- **RTL не менялся:** `git diff 46639aa -- scr1/src` пуст.
- Итоговый `git diff --stat`: **6 tracked файлов** (+246/−75) = 4 ISS/TB + `run_cov.sh` (интеграция proposals, 5 файлов, +242/−74) + `scr1/sim/run_xsim_codecov.sh` (+4/−1; test-flow список для xsim code coverage, см. §1.2 и §8.1; RTL/ISS/TB-модель не затронуты).

### 1.2 `run_cov.sh`

- WTESTS уже добавил: special `bpu_ras_early_trained_mid=bpu_ras_early_trained:MID_RESET_AT_CYCLE=11,MID_RESET_LEN=4` и plain-вхождение `bpu_ras_early_trained` в `PLAIN_ALSO`.
- Дополнительно внесено (C31F, по валидации C31F):
  - `SPECIALS`: `bpu_irq_reset_pending_mid=bpu_irq_reset_pending:MID_RESET_AT_CYCLE=700,MID_RESET_LEN=4` и `bpu_irq_reset_pending_late=bpu_irq_reset_pending:LATE_RESET_AT_END`;
  - `PLAIN_ALSO`: добавлен `bpu_irq_reset_pending` (plain + оба specials; plain-прогон сохранён).
- Итог: `SPECIALS` = 16 явных special-записей + 6 bench (P01–P05/lfsr/mix) + 3 isa-bench = **25 special-прогонов**; plain = **62**; default-набор = **87 прогонов** (факт `tests.list`: 87 строк = 62 plain + 25 special).
- Сверка с ожиданием: 62→69 тестов = 62 baseline + 5 C31F + 2 WTESTS; 77→87 прогонов = +5 C31F plain + 2 C31F special + T-1 plain + T-3 plain + T-3 mid special = **87**. Совпало.
- `scr1/sim/run_xsim_codecov.sh` имеет **собственную** (не общую с `run_cov.sh`) копию списка `SPECIALS`/`PLAIN_ALSO`. В исходном виде она оставалась на baseline-списке (77) и на новом наборе давала **84** прогона = 87 − 3 (не хватало 3 special-запусков: `bpu_ras_early_trained_mid`, `bpu_irq_reset_pending_mid`, `bpu_irq_reset_pending_late`). Для соответствия default-набору 87 в неё добавлены те же 3 special-записи и `bpu_ras_early_trained`, `bpu_irq_reset_pending` в `PLAIN_ALSO` (изменение только test-flow скрипта, не RTL/ISS/TB-модели; см. §8.1).

### 1.3 Тесты

- `scr1/sim/tests/bpu/*.S` = **69**; `build_bpu_tests.sh` собрал **69** hex (`/tmp/int3_bpu`).
- Новые: 5 C31F (`bpu_irq_{vectored,timer_mtime,ipic,wfi,reset_pending}`) + T-1 (`bpu_smc_ibtb_other`) + T-3 (`bpu_ras_early_trained`).
- `git status --short`: 6 modified (`iss_main.c`, `rv32_iss.c`, `rv32_iss.h`, `dpi_iss.c`, `run_cov.sh`, `run_xsim_codecov.sh`) + 9 untracked тестовых файлов (`5 .S` C31F + `2 .S/.ld` WTESTS) + этот `INT3_REPORT.md`. **`scr1/bpd_docs` не изменялся**, коммитов/push нет.

---

## 2. L2 / ISA (Verilator, full-trap + memory)

Сборка: `build_l2.sh -o /tmp/int3_l2` (build stamp `46639aa` = HEAD). Логи: `/tmp/int3_logs/`.

| Прогон | Команда / лог | Результат |
|---|---|---|
| L2 full-trap, все 69 | `run_l2.sh -b /tmp/int3_l2 -t /tmp/int3_bpu` → `l2_full.log` | **69/69 PASS**, 0 mismatches, MEM identical (1 MiB), 0 trap-tail failures |
| imem sweep | `SWEEP_IMEM=1 SWEEP_PATTERNS=FFFFFFFF SWEEP_IMEM_PATTERNS="FFFFFFFF 55555555 AAAAAAAA 7FFFFFFF FFFFFEFE 00000000" run_l2_sweep.sh ...` → `sweep_imem_clean.log` | **414/414 PASS** (6 pattern runs × 69), 0 mismatches, MEM identical; каждый паттерн `L2 summary: 69 passed, 0 failed`; `IMEM_RC=0` |
| dmem sweep | `SWEEP_PATTERNS="FFFFFFFF 55555555 AAAAAAAA 7FFFFFFF FFFFFEFE 00000000" run_l2_sweep.sh ...` → `sweep_dmem.log` | **414/414 PASS** (6 × 69), 0 mismatches, MEM identical; `DMEM_RC=0` |
| ISA 56 | `run_isa.sh -b /tmp/int3_l2 -t /tmp/int3_isa` → `isa.log` | **56/56 PASS**, full-trap + memory, 0 mismatches; `ISA_RC=0` |

### 2.1 Аномалия первого imem sweep (обязательно к сведению)

Первый запуск imem sweep был **некорректным** и его лог `/tmp/int3_logs/sweep_imem.log` **не использовать**:

- **Причина 1 (неверная команда):** было запущено `SWEEP_IMEM=1` вместе с `SWEEP_PATTERNS="6 patterns"`. Скрипт `run_l2_sweep.sh` при `SWEEP_IMEM=1` делает вложенный цикл `for ip in IMEM_PATTERNS(6): for dp in DMEM_PATTERNS(6)` → 36 комбинаций вместо 6 (для чистого imem sweep нужно `SWEEP_PATTERNS=FFFFFFFF`).
- **Причина 2 (гонка при перезапуске):** старый sweep был остановлен не мгновенно; старый и новый `run_l2.sh` кратковременно работали на общем workdir `/tmp/int3_l2/l2` (`ti.txt`, `res.txt`, `*.dut.mem/*.ref.mem`) и писали в один и тот же файл лога. Это дало `simrc=0 issrc=0 cmp_rc=0 mem_rc=0 tb_pass=0`, stream length mismatch и перемешанные строки (включая `res: ... OK PASS`), т.е. **артефакт гонки, не RTL/ISS/тестов**.
- **Подтверждение:** после `kill` старых PID (проверено `ps`) выполнен **чистый последовательный** перезапуск без параллельных L2-прогонов: `IMEM_RC=0`, **414/414 PASS, 0 FAIL**, 6 паттернов × `69 passed, 0 failed` (`sweep_imem_clean.log`, `rc_imem_clean.txt`). Ни один FAIL не воспроизводится. dmem (414/414) и ISA (56/56) шли отдельно и чисто.

---

## 3. Core UVM coverage (xsim 2023.2), default 87 прогонов

Команда: `TESTS_DIR=/tmp/int3_bpu PERF_TESTS_DIR=/home/toast/pvo_verif_bpd/scr1/build/perf/tests run_cov.sh --no-build -o /tmp/int3_core -w /tmp/int3_cov` → `cov87.log`; build `/tmp/int3_core` (stamp `46639aa`).

- **87/87 PASS** (`COV RUN summary: 87 passed, 0 failed`; `tests.list` = 87 = 62 plain + 25 special).
- Все 87 логов `/tmp/int3_cov/logs/*.log` проверены скриптом: **0 UVM_ERROR, 0 UVM_FATAL, 0 `BPU_SVA_SUMMARY CORE failures`, 0 mismatches**.
- **Merged functional coverage:** **709/962 = 73.70%**, xcrg **Coverage Score 86.1011** (baseline 707/962 = 73.49%, Score 85.8847; +2 бина, +0.2164 score).
- Отчёт: `/tmp/int3_cov/report/xcrg_func_cov_report.txt`, `cov_summary.txt`; HTML перегенерирован в `/tmp/int3_cov/html/`.

### 3.1 Per-CG (merged 87)

| CG | covered/total | uncovered | score% |
|---|---:|---:|---:|
| `cg_alias` | 34/40 | 6 | 94.64 |
| `cg_config` | 12/34 | 22 | 38.89 |
| `cg_err_neg` | 13/13 | 0 | 100.00 |
| `cg_head_predict` | 77/92 | 15 | 91.35 |
| **`cg_ibtb`** | **37/38** | **1** | **98.44** |
| `cg_ifu_if` | 36/39 | 3 | 94.17 |
| `cg_perf` | 41/136 | 95 | 58.00 |
| `cg_pred_fetch` | 63/68 | 5 | 94.39 |
| `cg_ras` | 92/100 | 8 | 90.45 |
| `cg_redirect` | 96/122 | 26 | 89.32 |
| `cg_reset_init` | 20/25 | 5 | 88.89 |
| `cg_resolve_train` | 122/181 | 59 | 86.42 |
| `cg_steer` | 66/74 | 8 | 94.35 |
| **TOTAL** | **709/962** | **253** | — |

### 3.2 CG-13 `cg_ibtb` — W-35/W-37 покрыты

- `cg_ibtb` **37/38** (baseline 35/38): `x_class_hit` **10/10** (в т.ч. `other × hit`, Hit Count = **1**), `x_hit_prio` **7/8** (в т.ч. `hit × btb_wins`, Hit Count = **1**; `hit×ras_wins`=12998, `hit×ibtb_wins`=1148, `hit×none`=489, `miss×ras_wins`=132, `miss×btb_wins`=64654, `miss×none`=19231).
- **Точный uncovered бин CG-13 (1):** `x_hit_prio: miss × ibtb_wins` (Hit Count = 0) — W-36, остаётся waiver.
- Остальные CP `cg_ibtb`: `cp_ibtb_class` 5/5, `cp_ibtb_hit` 2/2, `cp_ibtb_priority` 4/4, `cp_ibtb_index_alias` 4/4, `cp_ibtb_target_var` 3/3, `cp_ibtb_halfword_pc` 2/2.

---

## 4. Waivers arithmetic

### 4.1 Факт после интеграции (default 87)

- Covered **709/962**; uncovered **253**.
- **Proposed waivers: 138 → 136** (W-35 `other×hit` и W-37 `hit×btb_wins` удалены как покрытые тестом `bpu_smc_ibtb_other`; hit=1).
- **Remaining: 253 − 136 = 117** (не изменилось).
- **Adjusted: 709/(962−136) = 709/826 = 85.8353% → 85.84%** (baseline 707/824 = 85.80%).
- Проверка «все остальные 136 hit=0 и не задеты»: сгенерирован HTML для baseline 77-прогона (`/tmp/int3_base_html`, из `/tmp/fixint_cov_work/merged`) и для нового merged (`/tmp/int3_cov/html`); сравнение таблиц Uncovered bins (`/tmp/int3_parse_cov.py`, `/tmp/int3_cov_uncovered.json`):
  - в baseline 97 uncovered-строк (255 бинов), в новом 95 строк (253 бина);
  - **исчезли ровно 2 строки:** `cg_ibtb.x_class_hit[other | hit]` и `cg_ibtb.x_hit_prio[hit | btb_wins]` (обе Hit Count 0 в baseline → hit=1 в новом);
  - **новых uncovered нет**; все оставшиеся uncovered-строки имеют Hit Count = 0;
  - per-CG uncovered counts совпадают с baseline по всем CG, кроме CG-13 (3 → 1).
  - Следовательно: все 136 оставшихся proposed waivers = baseline 138 минус W-35/W-37 присутствуют в uncovered с hit=0, не задеты; remaining 117 без изменений.
- Раскладка remaining 117 (без изменений): CG-10 95 + CG-09 default-run 19 + CG-08 `imem×yes` 1 + CG-04 `rvc×p1×rviun_straddle` 1 + CG-06 `steer_misfetch×halfword` 1 = 117.
- Per-CG uncovered counts (бинов): 01:5, 02:15, 03:59, 04:8, 05:8, 06:26, 07:6, 08:3, 09:22, 10:95, 11:5, 12:0, 13:1; сумма 253.

### 4.2 Рекомендации (НЕ утверждено)

- **W-35, W-37 — drop→test (covered):** снять из waivers; оба бина hit=1, `x_class_hit` 10/10, `x_hit_prio` 7/8.
- **W-33 `cg_reset_init: x_stage_before early × trained` — keep с исправленным rationale.** Тест `bpu_ras_early_trained` интегрирован (no-crt reset vector `0x200`, первая инструкция — call), plain и mid-reset `MID_RESET_AT_CYCLE=11` проходят, но целевой бин `early×trained` **не достигается** из-за порядка «model RAS update после posedge+1ns» vs «reset-хук только на posedge»: sweep N=1..16 даёт N≤10 → `early×clean`, N≥11 → `mid×trained`; ни при одном N нет `early×trained`. Это harness/model-edge timing, **не crt0**. Тест оставить как регресс no-crt reset-vector пути (и `warm×mid×trained`), W-33 оставить waiver с этим rationale; при изменении reset-хука (assert после posedge+1ns) или pipeline с ≥2 тактами head-consume→retire тест закроет бин.
- **N-3 `cg_ifu_if: x_stall_flush imem × yes` — предложить как waiver-кандидат (НЕ утверждено).** Структурно недостижим в этой интеграции: `imem_wait = req & ~ack`, `ack = ~req_fifo_full` AHB-моста; при `q_ocpd_h=8` без redirect запросы IFU не выдаются (`q_has_free_slots=0`), а при заполнении q→8 `pending≥1`; на q=8 redirect request-FIFO пуст ⇒ `ack=1` ⇒ `imem_wait=0`. Sweep 28 паттернов `+IMEM_STALL` (448 full-queue redirect) — ни одного `imem_wait=1` на q=8 (см. WTESTS §3). **Если принять N-3:** proposed **137**, remaining **116**, adjusted **709/(962−137) = 709/825 = 85.9394% → 85.94%**. **Оба варианта:** без N-3 — 136 / 117 / **85.84%**; с N-3 — 137 / 116 / **85.94%**. N-3 не утверждён.
- **T-2 CG-07 `x_bht_n_btb_n` (6 бинов) — config-scoped план (не реализован, остаётся proposed waiver).** `SCR1_BP_BHT_SIZE`/`SCR1_BP_BTB_SIZE` независимы; BHT16/BTB256 (`bht_w=4 < btb_w=8`) легальна, но отсутствует в `run_cfg.sh`/CFG-15. План: (1) новая CFG-сборка BHT16/BTB256 (build-local копия `scr1/src`, как CFG-13); (2) directed alias-тест с 7 taken-сайтами с общим BHT-индексом (`pc[4:1]=0`) и разными BTB-индексами (`pc[9:2]`: `0x2020,0x2040,0x2060,0x2820,0x2800,0x2000,0x3000`) для пар `n2×n1`, `n3_4×{n1,n2}`, `n5plus×{n1,n2,n3}`; (3) core xsim coverage-прогон под этой CFG и merge covdb с default. Не входит в текущий таймбокс; без новой CFG 6 бинов остаются waiver (fallback — reclassify как config-scoped).
- **N-1 (`rvc×p1×rviun_straddle`) / N-2 (`steer_misfetch×halfword`)** — без изменений (remaining 2; кандидаты в waiver, решение lead/owner).

### 4.3 Опциональный `-a` (добавлен `wl_stress`)

`wl_stress` прогнан отдельно (`bpu_stress.hex`, `BPU_WORKLOAD=stress,BPU_BASE_CYCLES=482604,TEST_TIMEOUT_NS=4000000`; PASS: 302 577 инструкций, 352 612 циклов, 0 mismatches, UVM 0/SVA 0) и covdb объединён с 87 default-db (88 db) через xcrg → `/tmp/int3_cov_a/`:

- **712/962 = 74.01%**, xcrg Score **86.2763**, **CG-10 44/136** (+3 бина CG-10), uncovered 250, **remaining 114** (250−136), **adjusted 712/826 = 86.20%**.
- **Примечание:** в задании указано ожидание 710/962; фактически 709+3 = **712/962** (baseline 707+3=710; +3 CG-10 бина от stress, default CG-10 = 41/136). Score 86.2763. `-a` не утверждён как baseline, приведён как опциональный факт.

---

## 5. X-sweep (4-state + X-injection)

`TESTS_DIR=/tmp/int3_bpu ./scr1/sim/run_x4.sh all --build --jobs 4 --out-base /tmp/x4_int3` → `x4.log`, `/tmp/x4_int3/summary.txt`.

- **L1:** `BPU_X_LEAF_SUMMARY checks=130 fail=0 cycles=16 inj_cycles=17 gated_btb_x=2 gated_ibtb_x=2 gated_btf_x=3`; `BPU_SVA_SUMMARY L1 failures=0`; `X4 RESULT L1 PASS`.
- **Core:** **76/76 PASS, 0 FAIL**; `X4_MONITOR ... xfail=0` во всех 76 (76/76), `inject=1` (76/76), `BPU_SVA... failures=0` (76/76), 0 mismatches; `X4 RESULT CORE: pass=76 fail=0`; `X4_RC=0`.
- Состав 76 = **69 baseline+новые тесты (65 plain + 11 special)** = 69 + 7 новых тестов; новые (5 C31F + `bpu_smc_ibtb_other` + `bpu_ras_early_trained`) входят как plain. В default-список X4 **не входят** mid/late specials (`bpu_irq_reset_pending_mid/late`, `bpu_ras_early_trained_mid`) — они только в core UVM `run_cov.sh`; поэтому 76, а не 79. Это ограничение default-списка X4, не FAIL.

---

## 6. CFG matrix, CG-09, code coverage

### 6.1 CFG matrix (Verilator)

`TESTS_DIR=/tmp/int3_bpu PERF_TESTS_DIR=.../pvo_verif_bpd/scr1/build/perf/tests run_cfg.sh -o /tmp/int3_cfg -p 4 -j 4` → `cfg.log`, `/tmp/int3_cfg/{summary.md,cfg_results.csv,run.log}`.

- **52/52 конфига** build+smoke PASS; `run_cfg: elapsed=290s configs=52 failures=0`.
- Проверка `CFG-*/result.txt`: `build_ok=1` 52/52, `micro_bad=0` **52/52**, `repeat_match=yes` **52/52**, `tests_pass=tests_run` во всех.
- **CFG-01/02/09/12: 69/69** каждый; **CFG-13 (RVC-free): 37/37** (30 baseline + 5 C31F + 2 WTESTS; все новые RVC-free); **CFG-15-00..36: 37 конфигов × 6/6 = 222/222**; остальные CFG-03..08,10,11,RAS8,Q2OFF — 10/10.
- **M5 fixed-RTL numbers unchanged:** CFG-01 row cycles `bpu_safe=696`; микробенчмарки CFG-01: loops 30 374, pattern 23 536, callret 36 915, sort 59 508, lfsr 51 598, mix 26 049, stress 352 611; P01–P05 aggregate **227 980**; +stress **580 591** — совпадает с FIXINT §4 / `performance.md`. MPKI/dir-accuracy отдельно не перемерялись (CFG-01 MC/MPKI в summary — для smoke-набора).
- `-a`/off-union CG-10, per-config full ISA не запускались; CFG-16 исключён как раньше.

### 6.2 CG-09 (`run_cfg_cg09.sh`)

`BPU_TESTS_DIR=/tmp/int3_bpu CFG_SRC_ROOT=/tmp/int3_cfg run_cfg_cg09.sh -o /tmp/int3_cg09 -p 2` → `cg09.log`, `/tmp/int3_cg09/report/`.

- **13/13 PASS** (CFG-01..12, CFG-RAS8), `failures=0`.
- Merged **cg_config 31/34**: coverpoints 22/22 (`bpred` 2/2, `dynamic` 2/2, `ras` 2/2, `btb` 2/2, `bht_size` 4/4, `btb_size` 3/3, `ras_depth` 3/3, `queue_depth` 2/2, `ibtb` 2/2); crosses **9/12** (`x_bpred_dynamic` 3/4, `x_bpred_btb` 3/4, `x_bpred_ras` 3/4 — 3 invalid-config cross `bpred=0 × on` остаются proposed waivers W-30, не утверждены).
- Default-run CG-09 остаётся 12/34 (ограничение all-on сборки), для M2 используется merged 31/34 (3 структурных excluded).

### 6.3 Code coverage (Verilator 5.055, `--with-isa`)

`TESTS_DIR=/tmp/int3_bpu ISA_DIR=/tmp/int3_isa run_codecov.sh -o /tmp/int3_codecov --with-isa` → `codecov.log`; **125/125 L2 PASS** (`run_codecov: L2 tests: 125 passed, 0 failed`; 69 BPU + 56 ISA), отчёт `/tmp/int3_codecov/work/`.

| Scope | Line | Branch | Expr | Toggle |
|---|---|---|---|---|
| BPU predictor (bpred+bht+btb+ibtb+ras) | 95.45% (42/44) | 95.24% (40/42) | 92.86% (52/56) | **51.98% (2254/4336)** |
| IFU | 94.57% (87/92) | 93.79% (136/145) | 90.35% (309/342) | **74.96% (1928/2572)** |
| EXU | 91.21% (83/91) | 88.00% (88/100) | 82.11% (234/285) | **77.25% (2560/3314)** |
| **BPU+IFU+EXU (scope §5.3)** | 93.39% (212/227) | 91.99% (264/287) | 87.12% (595/683) | **65.96% (6742/10222)** |
| RTL only (`scr1/src/**`) | 65.65% (1124/1712) | 59.04% (1162/1968) | 68.14% (1741/2555) | 55.21% (18575/33646) |
| All instrumented (RTL+TB) | 66.97% (1344/2007) | 60.35% (1335/2212) | 68.79% (1865/2711) | 55.37% (20525/37066) |

- Сравнение с baseline 118/118 (FIXINT §3): line/branch/expr по BPU/IFU/EXU/scope **не изменились**; toggle вырос: BPU 50.16% → **51.98%** (+79 toggle), IFU 74.73% → **74.96%**, EXU 76.83% → **77.25%**, scope 64.99% → **65.96%** (+99 toggle) — за счёт новых тестов/ISS-модели (RTL не менялся); RTL-only числа — в таблице.
- `uncovered.txt` sha256 `abdb845579eeff75e1a516fd78f1708d6c5532d9a0884788cac96bfac02fc784` (совпадает с baseline `abdb8455…`); `uncovered_toggle.txt` sha256 `d45889370a04db9d9f12c1d10777a4f6ddd2b3b5defc5adccecff1e2e1ec3c39` (baseline `7d5f6ef2…`; toggle-покрытие изменилось).
- **FSM и MC/DC не измеряются** Verilator 5.055 (`--coverage-fsm` падает; MC/DC нет). **§5.3 targets NOT met** (toggle BPU 51.98%, IFU 74.96%, EXU 77.25%, scope 65.96%). Покрытие provisional.

---

## 7. Formal re-run (clean-baseline evidence; RTL не менялся)

Скрипты `scr1/bpd_docs/formal/run_*.sh` (Yosys 0.71 + z3 5.4.1, 2-state, bounded/small-config, RTL только read-only копии); лог `formal_*.log`, `rc_formal_*.txt`.

| Harness | Результат |
|---|---|
| Leaf (`run_formal.sh`): BHT16/BTB8/IBTB8/RAS2/4/8 | **PASSED**; BMC depth 12/4/4/12/12/12 `PROVEN` (+ k-induction unbounded для всех 6 конфигов), covers **59** (BHT 11 + BTB 10 + IBTB 8 + RAS2 10 + RAS4 10 + RAS8 10), mutations **4/4 CAUGHT**; `FORMAL_LEAF_RC=0` |
| EXU (`run_exu_formal.sh`) | **PASSED**; BMC depth 4 bounded `PROVEN`, covers **32/32** depth 5, mutations **7/7 CAUGHT**; `FORMAL_EXU_RC=0` |
| IFU (`run_integration.sh`) | **PASSED**; BMC depth 8 bounded `PROVEN`, covers **17/17** depth 10, mutations **2/2 CAUGHT**; `FORMAL_IFU_RC=0` |

Ограничения (как в FIXINT/REPORT.md): результаты **bounded / small-config / 2-state**; default-размеры не доказаны; FV-016 limitation не снят; 4-state formal не делался; assumptions A-env/A-exu не утверждались. Формальные прогоны шли параллельно с другими задачами (на 22 ядрах); IFU covers заняли ~588 s.

---

## 8. Что НЕ перезапускалось / ограничения

- **xsim code-coverage** (`run_xsim_codecov.sh`, `--cc_type sbct`): выполнен на default 87 (§8.1); FSM/MC/DC им не измеряются. Verilator — основной.
- **L1 leaf/replay** (`scr1/tb/uvm/bp`: bp_smoke/loop/pattern/callret/alias/reset/random/stress + bp_trace_replay + negative control) и **run_perf.sh** — не перезапускались (RTL/TB `scr1/tb/uvm/bp` не менялись); X4 L1 (130 checks) прогнан.
- **`run_cov.sh -a` полным 88-run циклом** не запускался; получен эквивалент merged 87+`wl_stress` (§4.3). `-a` не входит в default baseline.
- **FSM/MC-DC** — не измеряются: Verilator 5.055 не умеет FSM/MC-DC, xsim `--cc_type sbct` даёт только statement/branch/condition/toggle.
- **Backend ASIC** (synthesis/STA/area/power/bitstream/board) — не перепроверялся в этой интеграции; M5 подтверждён только CFG-01 микробенчмарками.
- **Waivers** 136 (или 137 с N-3) и CG-09 3 cross — **не утверждены**; T-2 (BHT16/BTB256 CFG + alias-тест) не реализован; N-1/N-2 остаются remaining; `early×trained` (W-33) не закрыт тестом.
- Полный ISA на каждом из 52 CFG не запускался (CFG-13 — 37 RVC-free тестов; CFG-01/02/09/12 — 69; CFG-15 — directed 6). `-a`/off-union CG-10 sweep не перезапускался.
- CG-09 default-run (12/34) не менялся; для M2 нужен merged 31/34.
- M5 MPKI/dir-accuracy независимо не перемерялись (CFG-01 подтвердил cycles/instret/агрегаты).

### 8.1 xsim code coverage (`--cc_type sbct`, interim)

- **Итог: 87/87 PASS, rc=0, 701 s** (`XSIM_CODECOV87_RC=0`; `tests.list` = 87; в `/tmp/int3_xsim_cc/work87/logs/` все 87 логов с `UVM_ERROR : 0`, `UVM_FATAL : 0`, `BPU_SVA_SUMMARY CORE failures=0`, 0 mismatches; `run_meta.json`: planned=87, passed=87, failed=0, commit `46639aa`, xcrg_rc=0). Логи: `/tmp/int3_logs/xsim_codecov87.log`, `/tmp/int3_xsim_cc/work87/report/` (HTML `dashboard.html`, `codecov_summary.{csv,json,md}`).
- Команда: `TESTS_DIR=/tmp/int3_bpu PERF_TESTS_DIR=/home/toast/pvo_verif_bpd/scr1/build/perf/tests ./scr1/sim/run_xsim_codecov.sh --no-build -o /tmp/int3_xsim_cc -w /tmp/int3_xsim_cc/work87`.
- Промежуточное наблюдение: исходный `run_xsim_codecov.sh` (с собственной копией старого списка) дал **84/84 PASS** (`work84`, `/tmp/int3_logs/xsim_codecov.log`) — в нём не было 3 special-запусков (`bpu_ras_early_trained_mid`, `bpu_irq_reset_pending_mid`, `bpu_irq_reset_pending_late`); после синхронизации списка с `run_cov.sh` (3 special + 2 plain-вхождения в `PLAIN_ALSO`) получено 87/87. Оба прогона PASS; канонический — 87.

| Группа | files | statement | branch | condition | toggle bits | toggle xcrg-fileavg |
|---|---:|---|---|---|---|---|
| ALL | 44 | 4930/6247 (78.92%) | 1840/2898 (63.49%) | 377/607 (62.11%) | 14229/101370 (14.04%) | 32.42% |
| RTL (`scr1/src/**`) | 32 | 1711/2488 (68.77%) | 1001/1697 (58.99%) | 131/281 (46.62%) | 11281/73282 (15.39%) | 40.05% |
| **SCOPE (BPU+IFU+EXU)** | 7 | **301/319 (94.36%)** | **237/258 (91.86%)** | **71/75 (94.67%)** | **3741/53488 (6.99%)** | 35.29% |
| BPU | 5 | 52/56 (92.86%) | 36/38 (94.74%) | 12/12 (100.00%) | 1633/49364 (3.31%) | 28.86% |
| IFU | 1 | 137/143 (95.80%) | 114/122 (93.44%) | 48/49 (97.96%) | 1037/2186 (47.44%) | 47.44% |
| EXU | 1 | 112/120 (93.33%) | 87/98 (88.78%) | 11/14 (78.57%) | 1071/1938 (55.26%) | 55.26% |

- Сравнение с baseline xsim 77/77 (`XSIM_COV.md`): SCOPE statement/branch те же (301→301, 237→237), condition 70/75 (93.33%) → **71/75 (94.67%)**, toggle bits 3398/53488 (6.35%) → **3741/53488 (6.99%)**; BPU toggle 1367→**1633**, IFU без изменений, EXU condition 10/14 (71.43%) → **11/14 (78.57%)**, toggle 994→**1071**; RTL statement 1655→1711, branch 948→1001, condition 127→131, toggle 10312→11281. Прирост — от новых тестов/ISS-модели (RTL не менялся).
- **§5.3 targets NOT met** и по xsim: scope statement 94.36%, branch 91.86%, condition 94.67%, toggle bits 6.99% (цели line≥99/branch≥98/condition≥95/toggle≥90); BPU condition 100% — это 12 condition-точек (RAS без condition-точек), не MC/DC; FSM/MC-DC не измеряются. Это **interim**, не M6 closure.

---

## 9. Воспроизведение и артефакты

```bash
export PATH=/home/toast/pvo_scr1/repo/verilator-install/bin:/home/toast/pvo_scr1/ext/xpack-riscv-none-elf-gcc-15.2.0-1/bin:$HOME/.local/bin:$PATH
source /home/toast/Vivado_2023/Vivado/2023.2/settings64.sh
cd /home/toast/pvo_int3
# сборки
./scr1/sim/build_bpu_tests.sh -o /tmp/int3_bpu
./scr1/sim/build_isa_tests.sh -o /tmp/int3_isa
./scr1/sim/bpu_l2/build_l2.sh -o /tmp/int3_l2
OUT=/tmp/int3_core ./scr1/tb/uvm/core/run.sh build
# L2/ISA
./scr1/sim/bpu_l2/run_l2.sh -b /tmp/int3_l2 -t /tmp/int3_bpu
SWEEP_IMEM=1 SWEEP_PATTERNS=FFFFFFFF \
  SWEEP_IMEM_PATTERNS="FFFFFFFF 55555555 AAAAAAAA 7FFFFFFF FFFFFEFE 00000000" \
  ./scr1/sim/bpu_l2/run_l2_sweep.sh -b /tmp/int3_l2 -t /tmp/int3_bpu
SWEEP_PATTERNS="FFFFFFFF 55555555 AAAAAAAA 7FFFFFFF FFFFFEFE 00000000" \
  ./scr1/sim/bpu_l2/run_l2_sweep.sh -b /tmp/int3_l2 -t /tmp/int3_bpu
./scr1/sim/bpu_l2/run_isa.sh -b /tmp/int3_l2 -t /tmp/int3_isa
# core UVM coverage (default 87)
TESTS_DIR=/tmp/int3_bpu PERF_TESTS_DIR=/home/toast/pvo_verif_bpd/scr1/build/perf/tests \
  bash ./scr1/tb/uvm/core/run_cov.sh --no-build -o /tmp/int3_core -w /tmp/int3_cov
# X4, CFG, CG-09, codecov
TESTS_DIR=/tmp/int3_bpu ./scr1/sim/run_x4.sh all --build --jobs 4 --out-base /tmp/x4_int3
TESTS_DIR=/tmp/int3_bpu PERF_TESTS_DIR=/home/toast/pvo_verif_bpd/scr1/build/perf/tests \
  ./scr1/sim/run_cfg.sh -o /tmp/int3_cfg -p 4 -j 4
BPU_TESTS_DIR=/tmp/int3_bpu CFG_SRC_ROOT=/tmp/int3_cfg ./scr1/sim/run_cfg_cg09.sh -o /tmp/int3_cg09 -p 2
TESTS_DIR=/tmp/int3_bpu ISA_DIR=/tmp/int3_isa ./scr1/sim/run_codecov.sh -o /tmp/int3_codecov --with-isa
# formal
( cd scr1/bpd_docs/formal && ./run_formal.sh && ./run_exu_formal.sh && ./run_integration.sh )
# xsim code coverage (default 87, --no-build после сборки в §3 или с пересборкой)
TESTS_DIR=/tmp/int3_bpu PERF_TESTS_DIR=/home/toast/pvo_verif_bpd/scr1/build/perf/tests \
  ./scr1/sim/run_xsim_codecov.sh -o /tmp/int3_xsim_cc -w /tmp/int3_xsim_cc/work87
```

- Логи: `/tmp/int3_logs/` (`build_*.log`, `l2_full.log`, `sweep_imem_clean.log`, `sweep_dmem.log`, `isa.log`, `cov87.log`, `cov87` logs `/tmp/int3_cov/logs/`, `x4.log`, `cfg.log`, `cg09.log`, `codecov.log`, `formal_*.log`, `xsim_codecov.log`, `wl_stress.log`, `rc_*.txt`).
- Скрипты: `/tmp/int3_{build,formal,l2,codecov,cov,cfg,x4,imem,stress_a,xsim_cc}.sh`, `/tmp/int3_parse_cov.py`.
- Билды/работы: `/tmp/int3_bpu`, `/tmp/int3_isa`, `/tmp/int3_l2`, `/tmp/int3_core`, `/tmp/int3_cov`, `/tmp/int3_cov_a`, `/tmp/int3_cfg`, `/tmp/int3_cg09`, `/tmp/int3_codecov`, `/tmp/x4_int3`, `/tmp/int3_xsim_cc` (`work87` — канон, `work84` — промежуточный), `/tmp/int3_base_html`, `/tmp/int3_cov/html`.
- **Старый битый лог** `/tmp/int3_logs/sweep_imem.log` (rm) и `/tmp/int3_logs/rc_imem.txt` (`IMEM_RC=1`) — артефакт первого некорректного/пересекающегося запуска; **канонический результат:** `sweep_imem_clean.log` + `rc_imem_clean.txt` (`IMEM_RC=0`, 414/414). Воспроизводить только командой из §9 (последовательно, без параллельных L2).
- `git status`: 6 modified (4 ISS/TB + `run_cov.sh` + `run_xsim_codecov.sh`) + 9 untracked тестов + `INT3_REPORT.md`; `scr1/bpd_docs` чист; коммитов/push нет.
