# COV2 — wait-state coverage closure для IFU discard/queue и разбор остатка §5.3

> **INTEGRATED in `6e5aba7` (2026-12-25; branch `verif_bpd`, current tree `0b76537`).**
> Committed by the lead as `6e5aba7` ("Add wait-state coverage runs to run_codecov.sh
> (COV_WAIT, default 139+4): IFU discard closure; scope codecov 97.36/97.21/94.00/83.56;
> upper-bound proof that §5.3 targets are unreachable without exclusions/debug").
> Final integrated run: **139 default + 4 wait = 143 L2 PASS**; scope
> **97.36/97.21/94.00/83.56** (221/227, 279/287, 642/683, 8542/10222); RTL
> **69.51/62.80/71.31/62.55**; BPU 95.45/95.24/92.86/85.54; IFU 96.74/97.24/96.49/80.91;
> EXU 98.90/98.00/91.23/83.04; uncovered sha256 `41e33a26…` /
> toggle `19a06684…`. Upper bounds in §4.5 stand: line 97.36% M-mode / 98.68% debug;
> branch 97.21% / 98.60%; expr 94.14% / 97.07%; toggle 84.14% / 85.63% — **§5.3 targets
> are unreachable in the current scope** without exclusions/scope revision/debug/TB.
> **RTL/TB/tests unchanged**; baseline remains **83 BPU tests / 101 core runs**;
> functional coverage **709/962**; waivers **136/117**; xsim **101/101** (890 s) unchanged
> and not re-run (COV_WAIT is Verilator-only). `cov2.patch` = `scr1/sim/run_codecov.sh`
> only (+59/−3). Pre-integration notes below (`/home/toast/pvo_cov2`, HEAD `22a7325`,
> "коммитов/push нет") describe the proposal state before `6e5aba7`.

**Дата:** 2026-12-25  
**Репозиторий:** `/home/toast/pvo_cov2`, HEAD `22a7325` (RTL == `bpd@7781aa6`)  
**RTL `scr1/src/**`:** не изменялся (0 файлов в патче).  
**Коммиты/push:** не выполнялись.  
**Артефакты:** `COV2_REPORT.md`, `cov2.patch` (1 файл: `scr1/sim/run_codecov.sh`, 59 insertions, 3 deletions).  
**Логи:** `/tmp/cov2_*` (основные: `/tmp/cov2_codecov_final.log`, `/tmp/cov2_full83_fff0.log`, `/tmp/cov2_full83_rand0.log`, `/tmp/cov2_lab_*`, `/tmp/cov2_greedy`, `/tmp/cov2_pats*`, `/tmp/cov2_uvm_*.log`).  
**Итоговый прогон codecov:** `/tmp/cov2_codecov` (WORK=/tmp/cov2_codecov/work), 143 L2-прогона (139 default + 4 wait-state), все PASS.

---

## 1. Что сделано

1. **Добавлены wait-state coverage runs** в `scr1/sim/run_codecov.sh`:
   - по умолчанию `COV_WAIT=1`: после штатных 139 L2-прогонов (83 BPU + 56 ISA при `--with-isa`) выполняется минимальный набор BPU-тестов с ненулевыми I-side wait states через тот же строгий L2-гейт (`run_l2.sh`, full-trap + memory compare);
   - значения по умолчанию:
     - `COV_WAIT_PATTERNS="FFFFFFF0 00000000"` (`00000000` — штатный random-ack режим TB `scr1_memory_tb_ahb.sv`, детерминированный при seed Verilator по умолчанию);
     - `COV_WAIT_TESTS="bpu_wfi_halt bpu_imem_err"`;
     - датасеты складываются как `<test>__imem<pattern>.dat` и мержатся в общую БД с default-прогоном;
     - `COV_WAIT=0` отключает дополнительные прогоны (поведение = ровно 139 default-тестов);
     - `COV_WAIT_TESTS=all` позволяет прогнать все выбранные тесты под wait-паттернами;
     - отсутствующие в `TESTS_DIR` wait-тесты пропускаются с сохранением остального потока; при явном `-n` wait-прогоны идут только для выбранных тестов.
   - В `build_info.txt` добавлены `default_imem_pattern=...` и строка `cov_wait=... wait_patterns=... wait_tests=...`.
   - Штатный default-поток (139 тестов, имена датасетов, L2-гейт, merge/report) сохранён; RTL/TB/тесты не менялись, новых тестов не потребовалось.
2. **Экспериментально определён минимальный набор** тестов/паттернов, закрывающий discard-точки и дополнительную точку `stop_fetch && !q_has_free_slots` (см. §2).
3. **Доказана структурная недостижимость** `q_full` (`imem_pnd_txns_cnt==7`), `discard_cnt[1:0]` и `776`-термов с `q_full`, а также expr 1243/1301; для 1053 показано, что она недостижима в текущем L2-потоке без warm reset (см. §2.4, §5).
4. **Замерен фактический codecov** до/после на полном наборе (139 default + 4 wait) и на полных 83-тестовых wait-прогонах; посчитана верхняя граница достижимого по классам (debug/HDU, structural, reset-only, reachable-open) для line/branch/expr/toggle (см. §3–§5).
5. **Валидация:** финальный codecov `run_codecov: PASS`, 139/139 default + 4/4 wait PASS; L2 full-trap 0 mismatches; ISA 56 PASS; 2 representative core UVM xsim PASS (0 UVM errors, SVA failures=0); `cov2.patch` apply-check на чистом `22a7325` — OK (см. §7).

---

## 2. Wait-state эксперименты

### 2.1. Паттерны и тесты

`IMEM_PATTERN` в `scr1_memory_tb_ahb.sv` задаёт маску AHB wait states: `0` в бите — stall (`imem_req_ack=0`, `imem_hready=0` в DATA), `1` — готовность; при `00000000` включается random-ack (`$random` на каждый цикл). Проверены:

- штатные паттерны: `FFFFFFF0`, `55555555`, `AAAAAAAA`, `00000000` (random), `FFFFFEFE`, `7FFFFFFF`, `FFFFFFFF` (default);
- набор из 12 «redirect/misfetch» тестов: `bpu_misfetch bpu_misfetch_occ bpu_misfetch_q4 bpu_misfetch_rvi bpu_overlap_rvi bpu_redirect_occ bpu_redirect_prio bpu_straddle bpu_straddle_pair bpu_smc_btb bpu_smc_ibtb_other bpu_imem_err`;
- полный набор 83 BPU-тестов под `FFFFFFF0` и под `00000000`;
- 56 дополнительных паттернов «короткая серия 1 → длинный stall» и «одиночная 1» на `bpu_misfetch` (поиск `discard_cnt==2`/`pnd>1`).

Все прогоны прошли L2 full-trap + memory compare с 0 mismatches:

| Прогон | Результат | Лог |
|---|---|---|
| 6 паттернов × 12 тестов (FFFFFFF0, 55555555, AAAAAAAA, 00000000, FFFFFEFE, 7FFFFFFF) | 72/72 PASS, 0 failed | `/tmp/cov2_lab_*_12.log` |
| 83 теста × `FFFFFFF0` | **83/83 PASS**, 0 failed | `/tmp/cov2_full83_fff0.log` |
| 83 теста × `00000000` (random) | **83/83 PASS**, 0 failed | `/tmp/cov2_full83_rand0.log` |
| `bpu_wfi_halt` × `00000000`, 2 повтора | PASS, `coverage.dat` байт-идентичны (`cmp`) — random-режим детерминирован | `/tmp/cov2_rand0_rep1.log`, `/tmp/cov2_rand0_rep2.log` |
| 56 доп. паттернов × `bpu_misfetch` | все PASS | `/tmp/cov2_pats`, `/tmp/cov2_pats2`, `/tmp/cov2_pats3` |

### 2.2. Что закрывается и минимальный набор

Все проверенные wait-паттерны дают одинаковый прирост по IFU discard-точкам (line 450, branch 450 else, expr 393/450/656/657/748/769[0]). Дополнительная точка `expr 776: pipe2ifu_stop_fetch_i==1 && q_has_free_slots==0` закрывается только при random-паттерне `00000000` (в полном 83-наборе и на `bpu_wfi_halt`).

| Конфигурация | IFU line | IFU branch | IFU expr | Что осталось из expr |
|---|---:|---:|---:|---|
| baseline 139, `FFFFFFFF` | 88/92 | 140/145 | 323/342 | 19 (включая 6 discard/err + structural) |
| baseline + `bpu_misfetch` × `FFFFFFF0` (1 тест) | 89/92 | 141/145 | 329/342 | 13: discard-точки закрыты, `stop&&!free` ещё нет |
| baseline + `bpu_imem_err` × `FFFFFFF0` (1 тест) | 89/92 | 141/145 | 329/342 | 13: то же + error-точки |
| baseline + `bpu_wfi_halt` × `00000000` (1 тест) | **89/92** | **141/145** | **330/342** | **12** = максимум в текущем flow |
| baseline + 4 wait-run по умолчанию (2 паттерна × 2 теста) | **89/92** | **141/145** | **330/342** | **12** (идентичный `uncovered.txt`, sha совпадает с одиночным `bpu_wfi_halt@00000000`) |

**Минимальный набор:**
- для discard-точек: **1 тест** — `bpu_misfetch` (или `bpu_imem_err`) под `IMEM_PATTERN=FFFFFFF0`;
- для максимума (discard + `stop&&!free`): **1 тест** — `bpu_wfi_halt` под `IMEM_PATTERN=00000000`;
- в скрипте по умолчанию оставлены оба паттерна × оба теста (4 прогона, ~10 с суммарно) для устойчивости (детерминированный паттерн + random-паттерн); на итоговые цифры это не влияет (итоговый `uncovered.txt` совпадает с одиночным `bpu_wfi_halt@00000000`).

### 2.3. Закрытые точки (diff `uncovered.txt` baseline → final)

Закрыто ровно **1 line, 1 branch, 7 expr** (все в `scr1_pipe_ifu.sv`):

- **line:** 450 (второй point, cols 6; ветка `else` для `imem_resp_discard_req=1`);
- **branch:** 450: `else`;
- **expr:**
  - 393: `(imem_resp_discard_req==1) => 0`
  - 450: `(imem_resp_discard_req==1) => 0`
  - 656: `(imem_resp_discard_req==1) => 0`
  - 657: `(imem_resp_discard_req==1) => 0`
  - 748: `(imem_resp_ok==1 && imem_resp_discard_req==1) => 1`
  - 769: `(imem_resp_discard_cnt[0]==1) => 1`
  - 776: `(pipe2ifu_stop_fetch_i==1 && q_has_free_slots==0) => 0`

Дополнительно в IFU toggle закрылись 4 точки: `imem_resp_discard_cnt[0]` (0→1 и 1→0) и `imem_resp_discard_req` (0→1 и 1→0); в RTL вне scope закрылись/добавились line/branch/toggle в `scr1_pipe_idu.sv`, `scr1_imem_ahb.sv`, `scr1_imem_router.sv`, `scr1_top_ahb.sv` (см. §3.2).

### 2.4. `q_full` и `discard_cnt[2:1]` — структурно недостижимы (доказательство)

**Инвариант: `imem_pnd_txns_cnt ∈ {0,1}`.**  
1. В `scr1_imem_router.sv` (между IFU и AHB-мостом) `sel_req_ack` высок только:
   - в `fsm==ADDR`, либо
   - в `fsm==DATA` и только в цикле `sel_resp==RDY_OK` (т.е. в цикле ответа на предыдущий запрос).
   
   После первого handshake FSM уходит `ADDR→DATA`; в `DATA` до прихода `RDY_OK` `imem_req_ack=0`, новые запросы IFU не принимаются. В цикле ответа новый handshake может произойти одновременно с ответом: `pnd_next = pnd + 1 - 1 = pnd`. Следовательно, счётчик pending не может превысить 1 из состояния 0: `pnd∈{0,1}`. (1-deep `req_fifo` в `scr1_imem_ahb.sv` при `SCR1_IMEM_AHB_OUT_BP` — не главный ограничитель; сериализует именно router FSM.)
2. `imem_pnd_txns_q_full = &imem_pnd_txns_cnt` (3 бита `SCR1_TXN_CNT_W=3`) = `cnt==3'b111=7`, а не 4. При `pnd≤1` `q_full` тождественно 0.
3. `imem_resp_discard_cnt` при `pc_new_req_i2`/error получает `pnd_next` (≤1) и затем уменьшается; значит `discard_cnt∈{0,1}`, `imem_resp_discard_req = |discard_cnt`; биты `[1]` и `[2]` не могут стать 1.

**Эмпирическое подтверждение (toggle-покрытие, `/tmp/cov2_codecov/work/uncovered_toggle.txt`):**
- `imem_pnd_txns_cnt[]`: **2/6** (тоggled только bit0, bits1–2 — никогда) — baseline, full83@FFFFFFF0 и full83@00000000;
- `imem_pnd_txns_cnt_next[]`: 2/6; `imem_vd_pnd_txns_cnt[]`: 2/6;
- `imem_pnd_txns_q_full`: 0/2 (всегда 0);
- `imem_resp_discard_cnt[]`: 0/6 в baseline → **2/6** после wait-прогона (только bit0); `imem_resp_discard_req`: 0/2 → 2/2;
- ни один из 56 дополнительных паттернов на `bpu_misfetch` не сдвинул expr 732 (`pnd==7`) или 769[1] (`discard_cnt==2`).

**Вывод:** `expr 732` (`pnd==7`), `expr 769[1]`, `expr 769[2]` и 5 expr-термов 776 с `q_full` — структурно недостижимы в данной конфигурации (`SCR1_IMEM_AHB_OUT_BP` + router). Это 10 из 12 оставшихся IFU expr. Оставшиеся два: 1053 (warm-reset-only, см. §5.3) и 776 `(pipe2ifu_stop_fetch_i==1 && ifu_fsm_fetch==0)` (не достигнут; `stop_fetch = wfi_run2halt | fetch_pbuf`, для IDLE IFU вероятен только debug `fetch_pbuf`-путь, не входящий в M-mode тесты).

---

## 3. Фактическое покрытие: до / после

Методика: Verilator 5.055 (`/home/toast/pvo_scr1/repo/verilator-install/bin`), `--coverage-line --coverage-toggle --coverage-branch --coverage-expr`, L2 full-trap, default-паттерн `IMEM_PATTERN=DMEM_PATTERN=FFFFFFFF`; итоговый прогон — `TESTS_DIR=/tmp/cov2_bpu ISA_DIR=/tmp/int4_isa bash scr1/sim/run_codecov.sh -o /tmp/cov2_codecov --with-isa` (143 L2 = 139 default + 4 wait, все PASS, 2m38.7s; лог `/tmp/cov2_codecov_final.log`). Baseline — тот же скрипт без wait-прогонов (139 тестов, `/tmp/cov2_base/work/`, `/tmp/cov2_base139.log`).

### 3.1. Сводка по scope

| Scope | Line | Branch | Expr | Toggle |
|---|---|---|---|---|
| **RTL only (scr1/src/**)** | 69.16 (1184/1712) → **69.51 (1190/1712)** | 62.50 (1230/1968) → **62.80 (1236/1968)** | 71.04 (1815/2555) → **71.31 (1822/2555)** | 62.53 (21039/33646) → **62.55 (21045/33646)** |
| **BPU predictor blocks** | 95.45 (42/44) → 95.45 (42/44) | 95.24 (40/42) → 95.24 (40/42) | 92.86 (52/56) → 92.86 (52/56) | 85.54 (3709/4336) → 85.54 (3709/4336) |
| **IFU (scr1_pipe_ifu.sv)** | 95.65 (88/92) → **96.74 (89/92)** | 96.55 (140/145) → **97.24 (141/145)** | 94.44 (323/342) → **96.49 (330/342)** | 80.75 (2077/2572) → **80.91 (2081/2572)** |
| **EXU (scr1_pipe_exu.sv)** | 98.90 (90/91) → 98.90 (90/91) | 98.00 (98/100) → 98.00 (98/100) | 91.23 (260/285) → 91.23 (260/285) | 83.04 (2752/3314) → 83.04 (2752/3314) |
| **BPU+IFU+EXU (§5.3 scope)** | 96.92 (220/227) → **97.36 (221/227)** | 96.86 (278/287) → **97.21 (279/287)** | 92.97 (635/683) → **94.00 (642/683)** | 83.53 (8538/10222) → **83.56 (8542/10222)** |

§5.3 targets (line ≥99, branch ≥98, expr ≥95, toggle ≥90) **не достигнуты** и недостижимы в текущем flow (см. §5).

### 3.2. Изменения по файлам (per-file diff `file_coverage.csv`)

| Файл | Изменение |
|---|---|
| `src/core/pipeline/scr1_pipe_ifu.sv` | line 88→89, branch 140→141, expr 323→330 (+7), toggle 2077→2081 (+4) |
| `src/core/pipeline/scr1_pipe_idu.sv` | line 133→134, branch 134→135 (wait-state путь) |
| `src/top/scr1_imem_ahb.sv` | line 30→33 (+3), branch 36→39 (+3), toggle 328→329 (+1) |
| `src/top/scr1_imem_router.sv` | line 24→25, branch 23→24 (wait-state STALL/READY путь) |
| `src/top/scr1_top_ahb.sv` | toggle 1358→1359 (+1) |
| TB (вне RTL; не в scope): `sim/bpu_l2/tb_l2.sv`, `tb/uvm/core/scr1_memory_tb_ahb.sv` | toggle +1; line +4, branch +4, expr +1, toggle +36 (wait-state ветки TB) |

Остальные файлы BPU/IFU/EXU без изменений; `EXU` не изменился.

### 3.3. SHA-256 артефактов покрытия

| Артефакт | Baseline (139, FFFFFFFF) | Final (139 + 4 wait) |
|---|---|---|
| `uncovered.txt` | `41c543c72852f8b65029de750cc810fc56d4cd6d8be57a5c8ba0ad60747252b8` | `41e33a26ad918d456354c207d8cb7a5613419083a37135c9e69bab8612bc2314` |
| `uncovered_toggle.txt` | `b3340fcabfad86d80e5488ee0ae727a094acb0e8afdc00ab0ea90028f448208e` | `19a06684b6450ccdbf09bf0588998f57cdefecaa60cc5c1464cf541e373a807a` |
| `coverage_summary.md` | `eb5d4c2fc7418464b4bfece619531aa9ccf4630fff787411c1f2b2ee5a9b0fe2` | `fbc20ff4e78e371fec0bc4ff89fd3f69fd3fb9c0289cf9c7165a6dad4b97c3a9` |
| `merged.dat` | `5560ed5723894fe11bd9c0cc4739fe3e8e12175fa8b1fbf2c553380df1184cd6` | `9c3fb132d4b1284e8d6f47f8659aff0d8b24ea7c8c0baf477833c70034e84d01` |

`uncovered.txt` final = 93 строки; `uncovered_toggle.txt` final = 119 строк.

---

## 4. Полный список оставшихся точек (§5.3 scope) и верхняя граница

Всего в scope 227 line / 287 branch / 683 expr / 10222 toggle. После wait-прогона закрыто всё, что достижимо из M-mode программы без debug/DM и без warm reset.

### 4.1. Line (осталось 6/227; hit 221, 97.36%)

| Класс | Кол-во | Точки |
|---|---:|---|
| Debug/HDU (DM/JTAG, program buffer) | 3 | IFU 913, 927 (pbuf fetch); EXU 803 (`dbg_run_start_npbuf`) |
| Structural | 3 | IFU 471 (`INSTR_NONE` при `resp_ok & ~discard` невозможен); RAS 54, 61 (`ras_pop && ras_push` взаимоисключимы; `ras_flush_i` tied 0) |
| Reachable-open | 0 | — |

- **M-mode максимум = 221/227 = 97.36%** (достигнут).
- С debug-режимом максимум = 224/227 = **98.68%** → цель line ≥99% (нужно 225/227) **недостижима даже с debug** из-за 3 структурных точек.

### 4.2. Branch (осталось 8/287; hit 279, 97.21%)

| Класс | Кол-во | Точки |
|---|---:|---|
| Debug/HDU | 4 | IFU 913, 927 (`if` pbuf); EXU 597 (`cond_then` `hdu2exu_dbg_halt2run_i`), 803 (`case` `dbg_run_start_npbuf`) |
| Structural | 4 | IFU 471 (`case INSTR_NONE`), 555 (`default` `case(q_wr_size)` при `q_wr_en`: `NONE` невозможен); RAS 54, 61 |
| Reachable-open | 0 | — |

- **M-mode максимум = 279/287 = 97.21%** (достигнут).
- С debug максимум = 283/287 = **98.60%**; цель ≥98% требует ≥282/287, т.е. достижима только при закрытии всех 4 debug-точек; 4 структурных остаются навсегда.

### 4.3. Expr (осталось 41/683; hit 642, 94.00%)

| Класс | Кол-во | Точки |
|---|---:|---|
| Debug/HDU | 19 | EXU 18 (`380`×2, `391`×2, `597`, `683`×3, `690`, `770`×3, `826` `dbg_run_start_npbuf`, `842` `dbg_run_start_npbuf`, `1099`, `1199`, `1250`×2 — всё с `hdu2exu_dbg_*`/`hdu2exu_no_commit`/`pc_advmt_dsbl`/`irq_dsbl`/`dmode_sstep`/`pbuf_fetch`); IFU 776 `(pipe2ifu_stop_fetch_i==1 && ifu_fsm_fetch==0)` (stop_fetch = `wfi_run2halt | fetch_pbuf`; IDLE IFU не наблюдался; вероятный debug `fetch_pbuf`/непроверенный WFI corner) |
| Structural | 20 | **IFU 10:** 732 (`pnd==7`), 769[1], 769[2] (`discard_cnt∈{0,1}`), 5 термов 776 с `imem_pnd_txns_q_full`, 1243, 1301. **BPU 4:** `bpred` 76/81/83 (константные параметры `SCR1_BP_PREDICT_BRANCHES/RVC==0`), RAS 54 (`pop&&push`). **EXU 6:** длинные термы 826×3 и 842×3, все требуют `csr2exu_mstatus_mie_up_i==1 && exu_queue_vd==0`, но `mstatus_mie_up = mstatus_upd | mie_upd | e_mret` требует `exu_queue_vd==1` (CSR write и mret gated `exu_queue_vd`) — противоречие |
| Reset-only (недостижимо в L2 TB) | 1 | IFU 1053 (`btb_is_cond_fetch && !btb_bht_valid_fetch`): достижимо только после mid-run reset (см. §5.3) |
| Reachable-open | 1 | EXU 683 первый терм (`ip_ie==0 && wfi_run_start_ff==1 && ...`): требует снятия pending IRQ в цикле после wake; в текущих тестах не достигнуто, не доказано структурным |

- **M-mode максимум = 642 + 1 (683) = 643/683 = 94.14%** → цель ≥95% (нужно 649/683) **недостижима в текущем flow**.
- С debug-режимом и warm reset максимум = 663/683 = **97.07%** (20 структурных остаются навсегда); для 95% нужно закрыть ≥6 debug-точек (без DM/JTAG невозможно).

### 4.4. Toggle (осталось 1680/10222; hit 8542, 83.56%)

Классификация по группам сигналов (`uncovered_toggle.txt`, `/tmp/cov2_codecov/work/`):

| Класс | Кол-во | Состав |
|---|---:|---|
| Structural (адреса/PC/теги/константы/сброс/счётчики/связки) | **1469** | **IFU 413:** 372 — старшие 12 бит адреса + bit0/alignment (`ifu2imem_addr_o[]` 28, 10×26-bit PC/target групп 260, `imem_addr_ff/next/straddle` 72, alignment 12); `gshare_hash[]` 20 (GSHARE off, константа 0); счётчики `pnd/discard/vd/next` 16 (bits1–2 никогда); `imem_pnd_txns_q_full` 2; `ifu2imem_cmd_o` 2 (константа RD); `rst_n` 1. **EXU 429:** 416 — 16×26-bit PC/target групп; alignment 8; `init_pc_v` 4; `rst_n` 1. **BPU 627:** `bp_pc_i` 26, `bp_predict_pc_o` 2, immediate-биты 10, `rst_n` 1; `btb` 131 (query 28, target/upd 26×2, tags 24×2, rst); `ibtb` 193 (valid_q 64 — reset-only clear, query/target/upd 26×3, tags 24×2, rst); `ras` 263 (stack_d/q.ra 104+104 — 13 постоянных бит на 4 записи, data_i/o 26×2, `ras_flush_i` 2 tied 0, rst 1) |
| Debug/HDU | **152** | IFU 70 (`hdu2ifu_pbuf_instr_i` 64 + 3 входа ×2); EXU 82 (`hdu2exu_dbg_new_pc_i` 64 + 9 debug-входов ×2) |
| Open / потенциально достижимые | **59** | IFU `q_err[]` 8 (позиционные биты error-очереди); EXU `ialu_addr_op1` 14, `exu_illegal_instr` 9, TDU compare-биты 22 (`exu2tdu_ibrkpt_ret_o` 8, `tdu2exu_ibrkpt_match_i` 8, `tdu2lsu_dbrkpt_match_i` 6), `exc_code` 6 |

- **M-mode максимум = 8542 + 59 = 8601/10222 = 84.14%**.
- С debug-режимом максимум = 8601 + 152 = 8753/10222 = **85.63%**; цель ≥90% (9200/10222) **недостижима** — 1469 структурных точек (14.37% от scope) не могут переключиться при 1 MiB адресном пространстве/GSHARE off/связанных сигналах. В частности, BPU toggle навсегда ограничен 85.54% (все 627 остатка структурны: bpred 39 + `bht.rst_n` 1 + btb 131 + ibtb 193 + ras 263).

### 4.5. Итог по §5.3

| Метрика | Факт (M-mode flow) | Цель §5.3 | Достижимый максимум (M-mode) | Абс. максимум (если включить debug/DM + warm reset) | Вывод |
|---|---:|---:|---:|---:|---|
| Line | 97.36% (221/227) | ≥99% | 97.36% | 98.68% (224/227) | цель недостижима структурно (3 structural) |
| Branch | 97.21% (279/287) | ≥98% | 97.21% | 98.60% (283/287) | цель достижима только при debug (все 4 debug-точки), 4 structural остаются |
| Expr | 94.00% (642/683) | ≥95% | 94.14% (643/683) | 97.07% (663/683) | цель требует debug-режима (≥6 debug expr) + закрытия WFI corner; 20 structural остаются |
| Toggle | 83.56% (8542/10222) | ≥90% | 84.14% (8601/10222) | 85.63% (8753/10222) | цель недостижима: 1469 structural точек |

---

## 5. Разбор expr 1053 / 1243 / 1301

### 5.1. `expr 1243` — структурно недостижимо

Точка: `(ibtb_rd_link==1 && rd!=5'h1 && rd!=5'h5) => 0`, где `rd = ibtb_instr[11:7]`.  
В RTL (`scr1_pipe_ifu.sv:1235`): `ibtb_rd_link = (ibtb_instr[11:7]==5'd1) | (ibtb_instr[11:7]==5'd5)`.  
Условие точки: `((rd=1)∨(rd=5)) ∧ (rd≠1) ∧ (rd≠5)` ≡ **false** для любого `ibtb_instr`. Достижимо невозможно ни в каком тесте/конфигурации (при неизменном RTL).

### 5.2. `expr 1301` — структурно недостижимо

Точка: `(ras_rd_link==1 && rvc_jr_link==0) => 0`.  
В RTL (`scr1_pipe_ifu.sv:1285,1295`):  
`ras_rd_link = (ras_instr[11:7]==5'd1) | (ras_instr[11:7]==5'd5)`;  
`rvc_jr_link = (ras_instr[11:7]==5'd1) | (ras_instr[11:7]==5'd5)`.  
Это один и тот же предикат от одного и того же поля `ras_instr`; условие `x ∧ ¬x` ≡ **false**. Структурно недостижимо.

### 5.3. `expr 1053` — не достижимо в текущем L2 codecov flow (warm-reset-only; функционально замаскировано)

Точка: `(btb_is_cond_fetch==1 && btb_bht_valid_fetch==0) => 0`.  
В RTL: `btb_is_cond_fetch = is_cond_q[rd_idx]` (не gated `btb_hit_o`), `btb_bht_index_fetch=bht_index_q[rd_idx]`, `btb_bht_valid_fetch = bht_valid_q[btb_bht_index_fetch ^ gshare_hash]`; в текущей конфигурации `SCR1_BP_GSHARE` **не определён** → `gshare_hash=0`.  
BTB-запись с `is_cond_q=1` возможна только при `btb_upd_vd & ~btb_flush & exu_queue.branch_req` (условный taken branch); в том же цикле `exu2ifu_bp_upd_vd = exu_queue_vd & exu_queue.branch_req & exu_rdy` обновляет BHT по индексу `exu_bp_index = bp_index_ff` (равен PC этой же инструкции), а BTB сохраняет `bht_index_q = pc_curr_ff[10:1]` — тот же индекс. BHT valid только устанавливается и не сбрасывается (кроме reset); `btb_flush_i` (FENCE.I) очищает только `valid_q` BTB, но не `is_cond_q`/BHT. При начальном reset Verilator (randReset=0) `is_cond_q=0`, BHT valid=0; mid-run reset в L2 TB (`bpu_l2/tb_l2.sv`) отсутствует. Поэтому в L2-потоке `is_cond_q[rd_idx]=1 ⇒ bht_valid_q[bht_index_q[rd_idx]]=1`, и условие точки **не выполняется**. Оно может быть выполнено только после warm reset (stale `is_cond_q=1` при обнулённом BHT valid) — хук `+MID_RESET_AT_CYCLE` есть в UVM TB (`tb_top.sv`), но не в L2 TB, и не входит в Verilator codecov; либо при X-инициализации `is_cond_q=1` в 4-state (в Verilator `randReset=0` — 0). При этом функционально точка замаскирована: `btb_dir_ok` используется только в `btb_steer_req`/`btb_straddle_arm`, оба gated `btb_hit_fetch`, а после reset `valid_q=0`.  
**Итог:** в текущем flow не закрывается; не structural в полном смысле (warm reset / X-init), но недостижима без mid-run reset в L2 TB; изменение TB запрещено условием задачи.

---

## 6. Влияние на baseline counts и скрипты

- **Default-поведение сохранено:** 83 BPU-теста и 56 ISA-тестов (139 L2) выполняются как ранее, имена `cov/<test>.dat`, `L2 PASS <test>`, merge/report прежние. В финальном прогоне: `run_codecov: L2 tests: 139 passed, 0 failed`.
- **С `COV_WAIT=1` (default)** добавляются 4 wait-state L2-прогона (2 паттерна × 2 теста): `bpu_wfi_halt`, `bpu_imem_err` под `FFFFFFF0` и `00000000`; датасеты `cov/<test>__imem<pattern>.dat`; в логе `run_codecov: wait-state L2 tests: 4 passed, 0 failed`; merge — 143 БД. Оба теста уже входят в baseline-набор 83, новых тестов нет.
- **`COV_WAIT=0`** — ровно старый поток 139 тестов (проверено на подмножестве `-n bpu_safe`: `merge 1 coverage databases`, wait-строки отсутствуют).
- **`-n`/`-t`/`--with-isa`/`--no-build`/`--no-run`:** совместимы; wait-прогоны идут только для тестов, присутствующих в выбранном `tlist`; при `COV_WAIT_TESTS=all` — для всех выбранных; отсутствующие wait-тесты пропускаются.
- **RTL/TB/tests:** не изменялись; `git diff --scr1/src` пуст. `cov2.patch` содержит только `scr1/sim/run_codecov.sh` (1 file, +59/−3). `git apply --check` на чистом архиве `22a7325` — OK; после apply файл байт-идентичен рабочему.
- **`git diff --stat`:** `scr1/sim/run_codecov.sh | 62 ++++++++++++++++++++++++++++++++++++++++++++++---` (1 file changed, 59 insertions(+), 3 deletions(-)).
- В `build_info.txt` добавлены поля `default_imem_pattern`, `cov_wait`, `wait_patterns`, `wait_tests` — старые поля сохранены.

---

## 7. Валидация

| Проверка | Результат | Лог/артефакт |
|---|---|---|
| Финальный codecov (139 default + 4 wait, `--with-isa`) | **PASS**, 139/139 default + 4/4 wait; 0 failed; 143 БД; 2m38.7s | `/tmp/cov2_codecov_final.log`, `/tmp/cov2_codecov/work/` |
| L2 full-trap + memory (83 BPU, default `FFFFFFFF`) | **83/83 PASS**, 0 mismatches | `/tmp/cov2_codecov/work/logs/*.l2.log` (в составе финального прогона) |
| L2 full-trap + memory (56 ISA) | **56/56 PASS**, 0 mismatches | там же |
| L2 wait-state (4 прогона) | **4/4 PASS**, 0 mismatches | `bpu_wfi_halt/bpu_imem_err` × `FFFFFFF0/00000000` |
| L2 full 83 × `FFFFFFF0` / `00000000` (эксперименты) | **83/83 PASS** каждый, 0 mismatches | `/tmp/cov2_full83_fff0.log`, `/tmp/cov2_full83_rand0.log` |
| Core UVM xsim representative (`bpu_safe`, `bpu_wfi_halt`, build HEAD `22a7325`) | **2/2 PASS**, `UVM_ERROR: 0`, `UVM_FATAL: 0`, `BPU_SVA_SUMMARY CORE failures=0`, 0 mismatches | `/tmp/cov2_uvm_build.log`, `/tmp/cov2_uvm_bpu_safe.log`, `/tmp/cov2_uvm_bpu_wfi_halt.log` |
| `cov2.patch` apply-check на чистом `22a7325` | **OK** (`git archive 22a7325` → `git apply --check`; RTL в patch отсутствует) | `/tmp/cov2_applycheck`, `/tmp/cov2_diff_stat.txt` |
| RTL не изменялся | `git diff -- scr1/src` пуст; в патче только `run_codecov.sh` | `git status` |
| Коммиты/push | не выполнялись | — |

---

## 8. Что не проверялось / ограничения

- Полный UVM-прогон 83/101 и полный xsim codecov 101 не перезапускались (RTL/TB/тесты не менялись; изменён только Verilator-скрипт `run_codecov.sh`); проверены 2 representative core UVM на xsim (PASS). xsim-покрытие в этом отчёте не пересчитывалось.
- Полный `COV_WAIT=0` прогон 139 тестов отдельно не запускался (default-часть 139 тестов в финальном прогоне с `COV_WAIT=1` идентична и PASS; `COV_WAIT=0` проверен на подмножестве).
- Debug mode / DM / JTAG / program buffer (IFU 913/927, EXU 597/803, 18 debug expr, 152 debug toggle) не моделировались: нет DM-драйвера; вход в debug через TDU не даёт resume/pbuf.
- Warm reset в Verilator L2 coverage TB отсутствует (хук только в UVM `tb_top.sv`), поэтому 1053 не закрыта; X-инициализация `is_cond_q=1` не проверялась (Verilator `randReset=0`).
- WFI corner `683` (снятие pending IRQ в цикле после wake), TDU icount/trigger vector bits, `q_err` positional bits, `exc_code`/`ialu_addr_op1` bits не закрывались (помечены как reachable-open/недоказанные).
- FPGA, formal, синтез, X4/другие платформы — вне задачи.
- Оценка upper bound для toggle по группам сигналов: классы «structural» и «open» для нескольких групп (`init_pc_v`, `exc_code`, `q_err`, TDU compare) — экспертная классификация по RTL/именам сигналов; даже при ошибке в пользу достижимости всех 59 open-точек максимум M-mode 84.14% (и 85.63% с debug) всё равно существенно ниже 90%.

---

## 9. Воспроизведение

```bash
export PATH=/home/toast/pvo_scr1/repo/verilator-install/bin:/home/toast/pvo_scr1/ext/xpack-riscv-none-elf-gcc-15.2.0-1/bin:$HOME/.local/bin:$PATH
cd /home/toast/pvo_cov2
bash scr1/sim/build_bpu_tests.sh -o /tmp/cov2_bpu
TESTS_DIR=/tmp/cov2_bpu ISA_DIR=/tmp/int4_isa \
  bash scr1/sim/run_codecov.sh -o /tmp/cov2_codecov --with-isa
# только default 139: COV_WAIT=0 ...
# только wait-подмножество: COV_WAIT_TESTS=all COV_WAIT_PATTERNS="FFFFFFF0 00000000" ...
```

Ключевые датасеты/логи: `/tmp/cov2_codecov/work/{merged.dat,coverage.info,uncovered.txt,uncovered_toggle.txt,coverage_summary.md,file_coverage.csv,annotate/}`, `/tmp/cov2_codecov/work/logs/`, `/tmp/cov2_codecov_final.log`.
