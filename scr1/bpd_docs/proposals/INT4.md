# INT4_REPORT — интеграция COVLINE + COVTOG и полная чистая регрессия на новом наборе

**Worktree:** `/home/toast/pvo_int4`, detached **HEAD `872b1f1`** (`872b1f1f0ce5d12c1bf1f4920575f0b2b50400b7`).
**Исходный baseline:** 69 BPU-тестов / 87 core-прогонов / functional **709/962** / **136 proposed / 117 remaining** waivers; RTL == `bpd@7781aa6`.
**RTL:** `scr1/src/**` **не изменялся**; `git diff -- scr1/src` пуст; RTL == `bpd@7781aa6`.
**Политика:** коммитов/push нет; `/home/toast/pvo_verif_bpd` и другие worktree не изменялись; новые worktree не создавались; `scr1/bpd_docs/**` не правился (только читался).
**Артефакты:** этот файл; логи `/tmp/int4_logs/`; скрипты `/tmp/int4_*.sh`, `/tmp/int4_parse_cov.py`; сборки/работы `/tmp/int4_*`, `/tmp/x4_int4` (см. §10).
**Время:** 07:31–08:16 MSK 2026-12-25 (~45 мин активной работы).

---

## 0. Краткий итог

| Гейт | Факт | Статус |
|---|---|---|
| Интеграция `int4_covline.patch` (16 файлов) + `int4_covtog.patch` (14 файлов) | apply-check OK, конфликтов нет; **83 BPU-теста** (69+6+8); RTL diff пуст | **DONE** |
| Core UVM / RunCov интеграция | 5 special-записей (TDU/illegal/error), env `IMEM_ERR_*`/`DMEM_ERR_*` для DPI-ISS, plain-toggle/WFI/trap_csr оставлены plain; `run_xsim_codecov.sh` синхронизирован | **DONE** |
| L2 full-trap (83 теста, full memory) | **83/83 PASS**, 0 mismatches, MEM identical (1 MiB) | **PASS** |
| imem wait-state sweep (6 паттернов × 83) | **498/498 PASS**, 0 mismatches, MEM identical | **PASS** |
| dmem wait-state sweep (6 паттернов × 83) | **498/498 PASS**, 0 mismatches, MEM identical | **PASS** |
| ISA full-trap + memory (56) | **56/56 PASS**, 0 mismatches | **PASS** |
| Core UVM coverage default (101 прогон) | **101/101 PASS** (71 plain + 30 special); 0 UVM_ERROR/FATAL/SVA/mismatch | **PASS** |
| Functional coverage (101 merged) | **709/962 = 73.70%**, xcrg Score **86.1011** — **без изменений** vs baseline 87; uncovered set идентичен (253 бина); новых/закрытых бинов нет | **PASS (bins unchanged)** |
| Waivers arithmetic | **136 proposed / 117 remaining** (не изменилось); adjusted **709/826 = 85.84%**; W-35/W-37 остаются covered; остальные 136 hit=0 | **PASS (не утверждено)** |
| `-a`-эквивалент (101 + `wl_stress`, 102 db) | **712/962 = 74.01%**, Score **86.2763**, CG-10 **44/136**, remaining 114, adjusted **86.20%**; stress PASS (302 577 инстр., 352 612 циклов) | **PASS** |
| Verilator code coverage (`--with-isa`, 139 тестов) | **139/139 PASS**; RTL 69.16/62.50/71.04/62.53; BPU toggle **85.54**; IFU **95.65/96.55/94.44/80.75**; EXU **98.90/98.00/91.23/83.04**; scope **96.92/96.86/92.97/83.53**; §5.3 **NOT met** | **PASS (provisional)** |
| xsim code coverage (`sbct`, 101 прогон) | **101/101 PASS**, rc=0, 890 s; SCOPE 96.87/96.90/96.00/32.16% (stmt/branch/cond/toggle bits); BPU 92.86/94.74/100/30.17; IFU 96.50/96.72/100/49.68; EXU 99.17/97.96/78.57/63.05 | **PASS (interim)** |
| X-sweep 4-state (`run_x4.sh all --build`) | L1 **130 checks / 0 fail**; core **90/90 PASS**, **xfail=0**, SVA failures=0, inject=1; 5 новых trap/error specials включены (SB_FULL_TRAPS + env) | **PASS** |
| CFG matrix (`run_cfg.sh`, 52 конфига) | **52/52**, `failures=0` (273 s); `micro_bad=0` 52/52; `repeat_match=yes` 52/52; CFG-01/02/09/12 **83/83**; CFG-13 **44/44**; CFG-15 **37×6/6** | **PASS** |
| CG-09 (`run_cfg_cg09.sh`, 13 конфигов) | **13/13 PASS**, merged **31/34** (22/22 CP + 9/12 cross), `failures=0` | **PASS** |
| Formal re-run (RTL не менялся) | leaf **59 covers, 4/4 mutations**, BMC+kind PROVEN; EXU **32/32, 7/7**; IFU **17/17, 2/2**; BMC depth 12/4/4/12/12/12 / 4 / 8 | **PASS** |
| M5 fixed-RTL | CFG-01 cycles **696** (как baseline); микробенчмарки **227 980 / 580 591** — без изменений | **UNCHANGED** |

**Sign-off не заявляется:** waiver'ы (136) и CG-09 3 cross не утверждены; §5.3 code coverage не выполнен; FSM/MC-DC не измеряются; формальная верификация ограничена bounded/small-config/2-state; backend ASIC не перепроверялся. См. §9–§10.

---

## 1. Интеграция

### 1.1 Патчи

На чистом `872b1f1` (`git status` пуст) выполнено:

- `git apply --check` + `git apply /tmp/int4_covline.patch` → **OK**.
  - 16 файлов, +825/−15: 10 tracked ISS/TB/скриптов (`iss_main.c`, `run_l2.sh`, `rv32_iss.c`, `rv32_iss.h`, `bp_core_assertions.sv`, `pred_if.sv`, `bpu_uvm_pkg.sv`, `dpi_iss.c`, `scr1_memory_tb_ahb.sv`, `tb_top.sv`) + 6 новых тестов (`bpu_tdu_trigger`, `bpu_tdu_dtrigger`, `bpu_illegal_csr`, `bpu_wfi_halt`, `bpu_imem_err`, `bpu_dmem_err`).
- `git apply --check` + `git apply /tmp/int4_covtog.patch` → **OK**.
  - 14 новых файлов, +1769: 8 тестов (`bpu_btb_toggle`, `bpu_ibtb_toggle`, `bpu_addr_toggle`, `bpu_ras_toggle`, `bpu_data_toggle`, `bpu_straddle_toggle`, `bpu_mret_toggle`, `bpu_trap_csr`) + 6 `.ld`.
- Файлы патчей не пересекаются; **83** `.S` в `scr1/sim/tests/bpu/`; `build_bpu_tests.sh` собрал **83** hex.
- **RTL не менялся:** `git diff 872b1f1 -- scr1/src` пуст.

### 1.2 Core UVM / RunCov (`scr1/tb/uvm/core/run_cov.sh`)

- `SPECIALS` дополнены 5 special-записями (**special-only**, в `PLAIN_ALSO` не входят → plain-прогон исключён):
  - `bpu_tdu_trigger=bpu_tdu_trigger:SB_FULL_TRAPS`
  - `bpu_tdu_dtrigger=bpu_tdu_dtrigger:SB_FULL_TRAPS`
  - `bpu_illegal_csr=bpu_illegal_csr:SB_FULL_TRAPS`
  - `bpu_imem_err=bpu_imem_err:SB_FULL_TRAPS,IMEM_ERR_LO=9000,IMEM_ERR_HI=9004`
  - `bpu_dmem_err=bpu_dmem_err:SB_FULL_TRAPS,DMEM_ERR_LO=9000,DMEM_ERR_HI=9004`
- **Env для DPI-ISS:** в цикле запуска `run_cov.sh` аргументы `IMEM_ERR_LO/HI`, `DMEM_ERR_LO/HI` из special-записи дополнительно экспортируются в окружение xsim (`env "${err_env[@]}" run.sh ...`); те же значения уходят в TB как plusargs через `run.sh`. Для остальных прогонов env не выставляется.
- Plain: `bpu_wfi_halt` (0 traps) и `bpu_trap_csr` (1 trap) + 8 COVTOG-тестов проходят в default envelope — оставлены plain; новые special-тесты в plain не попадают.
- **Итог default-набора: 101 прогон = 71 plain + 30 special** (факт `tests.list`): 87 baseline (62 plain + 25 special) + 9 новых plain (8 COVTOG + `bpu_wfi_halt`) + 1 plain `bpu_trap_csr` + 5 новых special = **101**. Совпало с ожиданием 87+8+1+5.
- `bpu_trap_csr` проверен plain (PASS); `bpu_wfi_halt` plain (PASS, 0 traps).

### 1.3 `scr1/sim/run_xsim_codecov.sh`

- Синхронизированы `SPECIALS` (5 записей выше) и `PLAIN_ALSO` (без изменений); docstring обновлён (101 прогон / 102 с `-a`).
- В цикле запуска xsim добавлен тот же экспорт env `IMEM_ERR_*`/`DMEM_ERR_*` для special-записей; plusargs передаются как раньше.
- Факт: `101 passed, 0 failed`, `run_meta.json` planned=101/passed=101/failed=0.

### 1.4 X4 (`scr1/sim/run_x4.sh`)

- Добавлена поддержка env для DPI-ISS в `run_core_one` (`env "${err_env[@]}" timeout ... xsim`) для аргументов `IMEM_ERR_LO/HI`, `DMEM_ERR_LO/HI`; provenance-проверка расширена ключами `SB_FULL_TRAPS`, `IMEM_ERR_*`, `DMEM_ERR_*`; добавлена проверка evidence `MEM_ERR: IMEM/DMEM error range` в логе.
- 5 новых trap/error тестов внесены в `specials` и в `special_only` (в plain не запускаются без `SB_FULL_TRAPS`/env): TDU/illegal — `SB_FULL_TRAPS`; imem/dmem_err — `SB_FULL_TRAPS` + env/plusargs `9000..9004`.
- Default-план X4: **90 прогонов = 74 plain + 16 special** (83 теста − 1 `bpu_stress` − 3 старых special-only − 5 новых special-only = 74 plain; 11 старых special + 5 новых = 16). 8 COVTOG-тестов, `bpu_wfi_halt`, `bpu_trap_csr` входят plain.
- Факт: core **90/90 PASS**, L1 PASS.

### 1.5 CFG (`scr1/sim/run_cfg.sh`)

- В CFG-13 (RVC-free, `-march=rv32im`) исключены 2 новых теста, RVC-зависимых по семантике (без `c.*` в строках и без `.word 0xE009`):
  - `bpu_imem_err` — фаза 2 исполняет RVI на `0x8FFE`, старшая половина в error-слове `0x9000` (нужен RVC/IALIGN=16; при IALIGN=32 цель misaligned, DUT/ISS расходятся);
  - `bpu_mret_toggle` — `mret` на полуword-цель `0x70016` с raw `c.j` (`.2byte 0xA029`); без RVC — trap.
- Итог CFG-13: **44/44** (46 собранных RVC-free − 2); RVC-free набор = 37 baseline + 7 новых (`bpu_data_toggle`, `bpu_dmem_err`, `bpu_illegal_csr`, `bpu_tdu_dtrigger`, `bpu_tdu_trigger`, `bpu_trap_csr`, `bpu_wfi_halt`).
- В CFG-01/02/09/12 все новые trap/error-тесты проходят **83/83** (L2 `run_l2.sh` авто-подставляет env/plusargs `9000..9004` для `bpu_imem_err`/`bpu_dmem_err`); проверено логами.

### 1.6 TB-only fix: `scr1/tb/uvm/core/scr1_memory_tb_ahb.sv` (сверх COVLINE-патча)

При первом чистом dmem sweep (`DMEM_PATTERN=00000000`, random ack) `bpu_data_toggle` (COVTOG) упал: `dut=1075 ref=1043`, DUT trap `mcause=5` (load access fault) на `lw t1,0(t0)` с `t0=0xF0000100` (SIM IRQ read), MEM mismatch 11 слов.

- **Root cause (TB, не RTL и не ISS):** в DATA-ветке FSM (`always_ff` адрес/данные) для pipelined-адреса `htrans=NONSEQ` с `dmem_haddr == SCR1_SIM_EXT_IRQ_ADDR/SOFT_IRQ_ADDR` slave делал `dmem_ahb_state <= IDLE` («Skip access, switch to IDLE»). Если SIM IRQ read был pipelined за предыдущей load-транзакцией (или адресная фаза получала wait state), slave уходил из DATA, и мастер в своей DATA-фазе сэмплировал `IDLE`-default `HRESP=ERROR` → trap. При `FFFFFFFF` (ack=1) тайминг пайплайна не попадал в это окно; random ack попадал.
- **Fix:** для pipelined SIM IRQ read в DATA-ветке preload `dmem_hrdata_l` из `soft_irq_reg`/`irq_lines_reg`/`ext_irq_reg` и остаться в `SCR1_AHB_STATE_DATA` (как для обычного pipelined read). Изменение только TB; RTL не тронут; поведение без wait states и для остальных тестов эквивалентно.
- **Проверка:** 10/10 PASS изолированно `DMEM_PATTERN=00000000 run_l2.sh ... -n bpu_data_toggle` в отдельном build `/tmp/int4_l2fix` (`/tmp/int4_logs/iso_data_toggle.log`); затем чистые sweeps 498/498 в `/tmp/int4_l2b`; core UVM/X4/CFG/CG09/codecov перезапущены на TB-fixed сборках.

### 1.7 Итоговый diff

- `git diff --stat`: **14 modified** (10 из covline + `run_cov.sh`, `run_xsim_codecov.sh`, `run_x4.sh`, `run_cfg.sh`) — 367 insertions(+), 32 deletions(-). Из них `scr1_memory_tb_ahb.sv` включает и COVLINE error-injection, и TB-fix §1.6.
- Untracked: **20** новых файлов тестов (14 `.S` + 6 `.ld`) + `INT4_REPORT.md`.
- `scr1/bpd_docs` не изменялся; RTL diff пуст; коммитов/push нет.

---

## 2. L2 / ISA (Verilator, full-trap + memory)

Сборки: `build_bpu_tests.sh -o /tmp/int4_bpu` → **83 tests**; `build_isa_tests.sh -o /tmp/int4_isa` → 56; `build_l2.sh -o /tmp/int4_l2b` (build stamp `872b1f1`); `OUT=/tmp/int4_core run.sh build`.
**Канонический L2 build/workdir — `/tmp/int4_l2b`** (см. §9.1 про race на `/tmp/int4_l2`). Логи `/tmp/int4_logs/`: `l2_full.log`, `sweep_imem.log`, `sweep_dmem.log`, `isa.log`.

| Прогон | Команда | Результат |
|---|---|---|
| L2 full-trap, 83 | `run_l2.sh -b /tmp/int4_l2b -t /tmp/int4_bpu` → `l2_full.log` | **83/83 PASS**, 0 mismatches, MEM identical (1 MiB), `L2_FULL_RC=0` |
| imem sweep | `SWEEP_IMEM=1 SWEEP_PATTERNS=FFFFFFFF SWEEP_IMEM_PATTERNS="FFFFFFFF 55555555 AAAAAAAA 7FFFFFFF FFFFFEFE 00000000" run_l2_sweep.sh -b /tmp/int4_l2b ...` → `sweep_imem.log` | **498/498 PASS** (6 × 83), каждый паттерн `83 passed, 0 failed`; `IMEM_RC=0` |
| dmem sweep | `SWEEP_PATTERNS="FFFFFFFF 55555555 AAAAAAAA 7FFFFFFF FFFFFEFE 00000000" run_l2_sweep.sh -b /tmp/int4_l2b ...` → `sweep_dmem.log` | **498/498 PASS** (6 × 83), каждый паттерн `83 passed, 0 failed`; `DMEM_RC=0` |
| ISA 56 | `run_isa.sh -b /tmp/int4_l2b -t /tmp/int4_isa` → `isa.log` | **56/56 PASS**, 0 mismatches; `ISA_RC=0` |

Новые trap/error-тесты в L2 (full-trap): `bpu_tdu_trigger` 104 инстр./1 trap; `bpu_tdu_dtrigger` 140/2; `bpu_illegal_csr` 169/6; `bpu_wfi_halt` 92/0; `bpu_imem_err` 117/2; `bpu_dmem_err` 124/3 — все 0 mismatches.

---

## 3. Core UVM coverage (xsim 2023.2), default 101 прогон

Команда: `TESTS_DIR=/tmp/int4_bpu PERF_TESTS_DIR=.../pvo_verif_bpd/scr1/build/perf/tests bash scr1/tb/uvm/core/run_cov.sh --no-build -o /tmp/int4_core -w /tmp/int4_cov` → `cov.log`; build `/tmp/int4_core` (stamp `872b1f1`, TB-fixed).

- **101/101 PASS** (`COV RUN summary: 101 passed, 0 failed`; `tests.list` = 101 = 71 plain + 30 special).
- Проверка всех 101 логов `/tmp/int4_cov/logs/*.log`: **0 UVM_ERROR, 0 UVM_FATAL, 0 `BPU_SVA_SUMMARY CORE failures`, 0 mismatches**, `COV_RC=0`.
- **Merged functional coverage: 709/962 = 73.70%**, xcrg **Coverage Score 86.1011** — в точности как baseline 87 прогонов.
- Отчёты: `/tmp/int4_cov/report/{xcrg_func_cov_report.txt,cov_summary.txt}`, HTML `/tmp/int4_cov/html/` (13 grp-файлов).

### 3.1 Per-CG (merged 101)

| CG | covered/total | uncovered bins | score% |
|---|---:|---:|---:|
| `cg_alias` | 34/40 | 6 | 94.64 |
| `cg_config` | 12/34 | 22 | 38.89 |
| `cg_err_neg` | 13/13 | 0 | 100.00 |
| `cg_head_predict` | 77/92 | 15 | 91.35 |
| `cg_ibtb` | 37/38 | 1 | 98.44 |
| `cg_ifu_if` | 36/39 | 3 | 94.17 |
| `cg_perf` | 41/136 | 95 | 58.00 |
| `cg_pred_fetch` | 63/68 | 5 | 94.39 |
| `cg_ras` | 92/100 | 8 | 90.45 |
| `cg_redirect` | 96/122 | 26 | 89.32 |
| `cg_reset_init` | 20/25 | 5 | 88.89 |
| `cg_resolve_train` | 122/181 | 59 | 86.42 |
| `cg_steer` | 66/74 | 8 | 94.35 |
| **TOTAL** | **709/962** | **253** | — |

### 3.2 Изменение functional bins: новых/закрытых нет

Сравнение Uncovered bins HTML baseline-87 (`/tmp/int3_cov/html`) и нового merged-101 (`/tmp/int4_cov/html`) скриптом `/tmp/int4_parse_cov.py` → `/tmp/int4_logs/cov_diff.txt`:

- baseline uncovered: **95 строк / 253 бина**; new: **95 строк / 253 бина**;
- **закрытых бинов: 0; новых uncovered: 0**; per-CG uncovered rows идентичны по всем 13 CG; все uncovered-строки имеют Hit Count = 0;
- следовательно, новые тесты (TDU/illegal CSR/access fault/WFI/breakpoint) не закрывают ни одного нового functional-бина: `cg_err_neg` уже 13/13, а TDU/access-fault/WFI-классы в текущей `bp_cov_pkg` не имеют отдельных бинов, кроме уже покрытых trap/CSR-классов; `cg_resolve_train` 122/181, `cg_redirect` 96/122 и др. без изменений.
- **Waivers arithmetic не изменилась:** uncovered 253 = **136 proposed + 117 remaining**; W-35 (`other×hit`) и W-37 (`hit×btb_wins`) остаются covered (в uncovered отсутствуют; `cg_ibtb` 37/38, uncovered только W-36 `miss×ibtb_wins`); остальные 136 proposed-бинов присутствуют в uncovered с hit=0; adjusted **709/(962−136) = 709/826 = 85.84%**.
- N-3 (`cg_ifu_if imem×yes`) остаётся кандидатом (не утверждён; при принятии 137/116/85.94%); T-2 (CG-07, BHT16/BTB256) не реализован; N-1/N-2 остаются remaining.

### 3.3 Опциональный `-a`-эквивалент (101 + `wl_stress`)

`wl_stress` прогнан отдельно (`bpu_stress.hex`, `BPU_WORKLOAD=stress,BPU_BASE_CYCLES=482604,TEST_TIMEOUT_NS=4000000`; PASS: 302 577 инструкций, 352 612 циклов, 0 mismatches, UVM/SVA 0; `STRESS_RC=0`), covdb объединён с 101 default-db (102 db) через `xcrg` → `/tmp/int4_cov_a/`:

- **712/962 = 74.01%**, Score **86.2763**, **CG-10 44/136** (+3 бина), uncovered 250, **remaining 114**, adjusted **712/826 = 86.20%**.
- Совпадает с baseline `-a`-эквивалентом (712/962, 86.2763); новых functional-бинов новые тесты не добавили и здесь.

---

## 4. Кодовое покрытие Verilator: 125 → 139 тестов

`TESTS_DIR=/tmp/int4_bpu ISA_DIR=/tmp/int4_isa ./scr1/sim/run_codecov.sh -o /tmp/int4_codecov --with-isa` → `codecov.log`; **139/139 L2 PASS** (83 BPU + 56 ISA; `run_codecov: L2 tests: 139 passed, 0 failed`, `CODECOV_RC=0`). Отчёт `/tmp/int4_codecov/work/`.

| Scope | Line | Branch | Expr | Toggle |
|---|---|---|---|---|
| BPU predictor (bpred+bht+btb+ibtb+ras) | 95.45% (42/44) → **95.45% (42/44)** | 95.24% (40/42) → **95.24% (40/42)** | 92.86% (52/56) → **92.86% (52/56)** | 51.98% (2254/4336) → **85.54% (3709/4336)** |
| IFU | 94.57% (87/92) → **95.65% (88/92)** | 93.79% (136/145) → **96.55% (140/145)** | 90.35% (309/342) → **94.44% (323/342)** | 74.96% (1928/2572) → **80.75% (2077/2572)** |
| EXU | 91.21% (83/91) → **98.90% (90/91)** | 88.00% (88/100) → **98.00% (98/100)** | 82.11% (234/285) → **91.23% (260/285)** | 77.25% (2560/3314) → **83.04% (2752/3314)** |
| **scope §5.3** | 93.39% (212/227) → **96.92% (220/227)** | 91.99% (264/287) → **96.86% (278/287)** | 87.12% (595/683) → **92.97% (635/683)** | 65.96% (6742/10222) → **83.53% (8538/10222)** |
| RTL only (`scr1/src/**`) | 65.65% (1124/1712) → **69.16% (1184/1712)** | 59.04% (1162/1968) → **62.50% (1230/1968)** | 68.14% (1741/2555) → **71.04% (1815/2555)** | 55.21% (18575/33646) → **62.53% (21039/33646)** |
| All instrumented (RTL+TB) | 66.97% (1344/2007) → **70.06% (1416/2021)** | 60.35% (1335/2212) → **63.55% (1414/2225)** | 68.79% (1865/2711) → **71.57% (1948/2722)** | 55.37% (20525/37066) → **61.83% (23077/37326)** |

### 4.1 Per-file (BPU/IFU/EXU и затронутые RTL-файлы)

| File | Line | Branch | Expr | Toggle |
|---|---|---|---|---|
| `scr1_pipe_bpred.sv` | 100.00 (6/6) | 100.00 (9/9) | 90.62 (29/32) | 92.55→**93.54** (565/604) |
| `scr1_pipe_bht.sv` | 100.00 (11/11) | 100.00 (12/12) | 100.00 (6/6) | 98.75 (79/80) |
| `scr1_pipe_btb.sv` | 100.00 (8/8) | 100.00 (6/6) | 100.00 (8/8) | 43.31→**94.69** (2337/2468) |
| `scr1_pipe_ibtb.sv` | 100.00 (7/7) | 100.00 (5/5) | 100.00 (5/5) | 55.62→**62.60** (323/516) |
| `scr1_pipe_ras.sv` | 83.33 (10/12) | 80.00 (8/10) | 80.00 (4/5) | 38.92→**60.63** (405/668) |
| `scr1_pipe_ifu.sv` | 94.57→**95.65** (88/92) | 93.79→**96.55** (140/145) | 90.35→**94.44** (323/342) | 74.96→**80.75** (2077/2572) |
| `scr1_pipe_exu.sv` | 91.21→**98.90** (90/91) | 88.00→**98.00** (98/100) | 82.11→**91.23** (260/285) | 77.25→**83.04** (2752/3314) |
| `scr1_pipe_tdu.sv` | 40.62→**90.62** (58/64) | 37.14→**78.57** (55/70) | 53.70→**61.11** (99/162) | 25.22→**37.55** (347/924) |
| `scr1_pipe_lsu.sv` | 90.91→**100.00** (22/22) | 77.42→**93.55** (29/31) | 88.64→**97.73** (86/88) | 97.07→**99.45** (543/546) |
| `scr1_pipe_csr.sv` | 76.07→**77.91** (127/163) | 72.39→**74.23** (121/163) | 80.45→**85.71** (114/133) | 40.43→**47.10** (1412/2998) |
| `scr1_pipe_idu.sv` | 89.19→**89.86** (133/148) | 89.26→**89.93** (134/149) | 70.83 (68/96) | 98.13→**99.20** (371/374) |
| `scr1_pipe_top.sv` | n/a | n/a | 78.95→**84.21** (32/38) | 60.56→**65.56** (2111/3220) |
| `scr1_imem_ahb.sv` | 70.00→**75.00** | 70.21→**76.60** | 75.61→**78.05** | 60.08→**64.82** |
| `scr1_imem_router.sv` | 71.43→**85.71** | 63.33→**76.67** | 63.33→**66.67** | 60.93→**66.19** |
| `scr1_dmem_ahb.sv` | 72.29→**75.90** | 72.34→**76.60** | 74.07→**75.93** | 75.75→**78.33** |
| `scr1_dmem_router.sv` | 65.96→**76.60** | 60.00→**72.50** | 70.00→**73.33** | 90.31→**91.19** |

### 4.2 Закрытые точки и вклад обоих proposal

- `uncovered.txt` sha256: `41c543c72852f8b65029de750cc810fc56d4cd6d8be57a5c8ba0ad60747252b8`; `uncovered_toggle.txt` sha256: `b3340fcabfad86d80e5488ee0ae727a094acb0e8afdc00ab0ea90028f448208e` (baseline 125: `abdb8455…`, `d4588937…`; changed as expected).
- **Closed (line/branch/expr), по diff `/tmp/int3_codecov/work/uncovered.txt` → `/tmp/int4_codecov/work/uncovered.txt`:**
  - IFU: line 477 (error-ветка `q_wr_size=FULL`); branch 477, 630, 760, 908; expr 14 закрытых (`437, 489, 611, 613, 630, 655, 657, 659, 748, 904, 908, 909`), осталось 4 line / 5 branch / 19 expr (в основном debug/HDU pbuf и discard/queue при `IMEM_PATTERN=FFFFFFFF`).
  - EXU: line 607, 612, 639, 652, 653, 725, 805 (осталась 803 debug); branch 9 закрытых (607, 612, 639, 640×2, 644, 652, 653, 725, 805); expr 26 закрытых (`391, 494, 572, 639, 643, 683, 686, 690, 711, 716, 730, 826, 842, 1051, 1135, 1143, 1149, 1213`), осталось 1 line / 2 branch / 25 expr (debug/HDU, WFI corner, TDU — см. COVLINE §4).
  - TDU/LSU/CSR/IDU/top/AHB: `scr1_pipe_tdu.sv` line 26→58, branch 26→55, expr 87→99; `scr1_pipe_lsu.sv` line 20→22 (100%), branch 24→29; `scr1_pipe_csr.sv` line 124→127, expr 107→114; `scr1_pipe_idu.sv` line 132→133; `scr1_pipe_top.sv` expr 30→32; `scr1_imem_ahb.sv` line 28→30; `scr1_imem_router.sv` line 20→24; `scr1_dmem_ahb.sv` line 60→63; `scr1_dmem_router.sv` line 31→36 (вклад COVLINE trap/TDU/error-тестов).
- **Toggle:** +2464 RTL-точек (18575→21039): BPU **+1455** (BTB 1069→2337, RAS 260→405, IBTB 287→323, bpred 559→565 — COVTOG), IFU **+149** (1928→2077), EXU **+192** (2560→2752), прочие RTL **+668** (TDU 233→347, CSR 1212→1412, pipe_top 1950→2111, imem/dmem AHB+router и др. — COVLINE).
- Разделение вклада (реальные прогоны):
  - COVLINE один (131 тест): IFU toggle 1958, EXU 2608, scope 6820, RTL 18984; line/branch/expr scope 96.92/96.86/92.97 (уже финальные).
  - COVTOG один (133 теста): BPU 3709 (85.54%), IFU 2047, EXU 2716, scope 8472 (82.88%), RTL 20704.
  - **Совместно 139:** BPU 3709, IFU **2077** (+30 к COVTOG), EXU **2752** (+36 к COVTOG), scope **8538** (83.53%), RTL **21039** (+335 к COVTOG, +2055 к COVLINE).
  - Т.е. оба proposal дали независимый вклад: COVTOG — BPU toggle; COVLINE — line/branch/expr и TDU/LSU/CSR/AHB toggle; вместе — больше, чем каждый по отдельности.

### 4.3 §5.3 — NOT met; оценка остатка

Цели §5.3 (line ≥99, branch ≥98, expr/condition ≥95, toggle ≥90) не выполнены: scope line **96.92%** (осталось 7/227), branch **96.86%** (9/287), expr **92.97%** (48/683), toggle **83.53%** (1684/10222). Остаток:
- **Debug/HDU/program buffer** (EXU/HDU ~20 expr + 1 line + 1 branch, IFU pbuf 4 line/5 branch/~70 toggle, EXU `hdu2exu_dbg_new_pc_i` 64 toggle) — недостижимо из M-mode без DM/JTAG-драйвера.
- **Структурные инварианты:** PC/адресные биты (бит0 + старшие 12 бит при 1 MiB; ~372 toggle IFU, ~424 EXU, 627 BPU), RAS `ras_flush_i` tied 0 (2), IBTB `valid_q` reset-only (64), `gshare_hash` константа (20), `q_wr_size` default / `INSTR_NONE` (2), BPU steering corner expr (1053/1243/1301).
- **IMEM discard/queue:** при `SCR1_IMEM_AHB_OUT_BP` (1-deep мост) `imem_resp_discard_cnt=0`, `pnd_txns` не достигает 7 — discard/error-queue expr (19 в IFU) и `q_full` требуют ненулевых IMEM wait states (эксперимент COVLINE с `IMEM_PATTERN=FFFFFFF0` закрывал часть discard-точек; в стандартный `FFFFFFFF`-прогон не входит).
- **TDU/WFI corner:** часть WFI/`mstatus`-комбинаций (5 expr EXU) и icount-trigger/debug-entry не моделировались (ISS timing-free).
- BPU toggle остаток 627 структурно недостижим (см. COVTOG §5); IFU 495, EXU 562 — в основном перечисленное выше.

---

## 5. xsim code coverage (`--cc_type sbct`), 101 прогон

Команда: `TESTS_DIR=/tmp/int4_bpu PERF_TESTS_DIR=.../pvo_verif_bpd/scr1/build/perf/tests ./scr1/sim/run_xsim_codecov.sh -o /tmp/int4_xsim_cc -w /tmp/int4_xsim_cc/work101` → `xsim_cc.log`; **101/101 PASS**, rc=0, 890 s (`run_meta.json`: planned=101, passed=101, failed=0, xcrg_rc=0, commit `872b1f1`). Отчёт `/tmp/int4_xsim_cc/work101/report/codecov_summary.md`.

| Группа | files | statement | branch | condition | toggle bits (bit-weighted) |
|---|---:|---|---|---|---|
| ALL | 44 | 5112/6277 (81.44%) | 1930/2906 (66.41%) | 410/613 (66.88%) | 28397/101630 (27.94%) |
| RTL (`scr1/src/**`) | 32 | 1867/2488 (75.04%) | 1080/1697 (63.64%) | 158/281 (56.23%) | 25363/73282 (34.61%) |
| **SCOPE (BPU+IFU+EXU)** | 7 | **309/319 (96.87%)** | **250/258 (96.90%)** | **72/75 (96.00%)** | **17202/53488 (32.16%)** |
| BPU | 5 | 52/56 (92.86%) | 36/38 (94.74%) | 12/12 (100.00%) | 14894/49364 (30.17%) |
| IFU | 1 | 138/143 (96.50%) | 118/122 (96.72%) | 49/49 (100.00%) | 1086/2186 (49.68%) |
| EXU | 1 | 119/120 (99.17%) | 96/98 (97.96%) | 11/14 (78.57%) | 1222/1938 (63.05%) |

Сравнение с INT3 xsim 87: SCOPE statement 301→**309**/319, branch 237→**250**/258, condition 71→**72**/75, toggle bits 3741→**17202**/53488 (6.99%→32.16%); BPU toggle 1633→**14894** (3.31%→30.17%); IFU stmt 137→138, branch 114→118, condition 48→49, toggle 1037→1086; EXU stmt 112→119, branch 87→96, condition 11/14 без изменений, toggle 1071→1222; RTL stmt 1711→1867, branch 1001→1080, condition 131→158, toggle 11281→25363. Прирост — от новых тестов/ISS-модели (RTL не менялся). FSM/MC-DC не измеряются (`sbct`); §5.3 не выполнен и по xsim.

---

## 6. X-sweep 4-state + X-injection

`TESTS_DIR=/tmp/int4_bpu ./scr1/sim/run_x4.sh all --build --jobs 4 --out-base /tmp/x4_int4` → `x4.log`, `/tmp/x4_int4/summary.txt`.

- **L1:** `BPU_X_LEAF_SUMMARY checks=130 fail=0 cycles=16 inj_cycles=17 gated_btb_x=2 gated_ibtb_x=2 gated_btf_x=3`; `BPU_SVA_SUMMARY L1 failures=0`; `X4 RESULT L1 PASS`.
- **Core:** **90/90 PASS, 0 FAIL** (`X4 RESULT CORE: pass=90 fail=0`, `X4_RC=0`); в каждом: `X4_MONITOR ... xfail=0`, `inject=1`, `inj_cycles>0`, `BPU_SVA_SUMMARY CORE failures=0`, 0 mismatches.
- Состав 90 = **74 plain + 16 special** (`/tmp/x4_int4/tests.list`): все 83 теста, кроме `bpu_stress`; 5 новых trap/error specials запускаются как special-only с `SB_FULL_TRAPS` (+ env/plusargs для imem/dmem_err); 8 COVTOG, `bpu_wfi_halt`, `bpu_trap_csr` — plain.
- Проверено evidence по новым 5: `bpu_imem_err`/`bpu_dmem_err` — в логах есть `MEM_ERR: IMEM/DMEM error range [00009000,00009004)`, `SB_FULL_TRAPS` в командной строке xsim, `118/125 instructions compared, 0 mismatches`; `bpu_tdu_trigger` 105, `bpu_tdu_dtrigger` 141, `bpu_illegal_csr` 170 инстр., 0 mismatches, xfail=0.
- Mid/late reset specials (`bpu_ras_early_trained_mid`, `bpu_irq_reset_pending_mid/late`) в default X4 не входят (как и в INT3) — только core UVM `run_cov.sh`; поэтому 90, а не 93.

---

## 7. CFG matrix, CG-09, M5

### 7.1 CFG (`run_cfg.sh`)

`TESTS_DIR=/tmp/int4_bpu PERF_TESTS_DIR=.../pvo_verif_bpd/scr1/build/perf/tests ./scr1/sim/run_cfg.sh -o /tmp/int4_cfg -p 4 -j 4` → `cfg.log`, `/tmp/int4_cfg/{summary.md,cfg_results.csv}`.

- **52/52** build+smoke PASS; `run_cfg: elapsed=273s configs=52 failures=0`; `CFG_RC=0`.
- Проверка `CFG-*/result.txt`: `build_ok=1` **52/52**, `micro_bad=0` **52/52**, `repeat_match=yes` **52/52**, `smoke=PASS` **52/52**.
- **CFG-01/02/09/12: 83/83** каждый; **CFG-13: 44/44** (RVC-free; исключены 2 RVC-зависимых новых теста, §1.5); **CFG-15-00..36: 37 конфигов × 6/6 = 222/222**; остальные CFG-03..08,10,11,RAS8,Q2OFF — 10/10.
- **M5 fixed-RTL unchanged:** CFG-01 `bpu_safe` cycles **696**; микробенчмарки CFG-01: loops 30 374, pattern 23 536, callret 36 915, sort 59 508, lfsr 51 598, mix 26 049, stress 352 611; P01–P05 aggregate **227 980**; +stress **580 591** — совпадает с INT3/FIXINT. MPKI/dir-accuracy отдельно не перемерялись.

### 7.2 CG-09 (`run_cfg_cg09.sh`)

`BPU_TESTS_DIR=/tmp/int4_bpu CFG_SRC_ROOT=/tmp/int4_cfg ./scr1/sim/run_cfg_cg09.sh -o /tmp/int4_cg09 -p 2` → `cg09.log`, `/tmp/int4_cg09/report/`.

- **13/13 PASS** (CFG-01..12, CFG-RAS8), `failures=0`, `CG09_RC=0`; all-on конфиги с full SVA.
- Merged **cg_config 31/34**: coverpoints 22/22, crosses 9/12 (`x_bpred_dynamic` 3/4, `x_bpred_btb` 3/4, `x_bpred_ras` 3/4 — 3 invalid-config cross `bpred=0 × on`, W-30, не утверждены). Default-run CG-09 остаётся 12/34; для M2 — merged 31/34.

---

## 8. Formal re-run (RTL не менялся)

Запущено заново из `/home/toast/pvo_int4/scr1/bpd_docs/formal` (`/tmp/int4_formal.sh`); логи `formal_leaf.log`, `formal_exu.log`, `formal_ifu.log`; provenance `repo_head=872b1f1` (Yosys 0.71, z3 5.4.1, 2-state, bounded/small-config).

| Harness | Результат |
|---|---|
| Leaf (`run_formal.sh`) | **PASSED**; BMC depth 12/4/4/12/12/12 `PROVEN` + k-induction unbounded для BHT/BTB/IBTB/RAS2/RAS4/RAS8; covers **59** (11+10+8+10+10+10); mutations **4/4 CAUGHT**; `FORMAL_LEAF_RC=0` |
| EXU (`run_exu_formal.sh`) | **PASSED**; BMC depth 4 bounded `PROVEN`, covers **32/32** depth 5, mutations **7/7 CAUGHT**; `FORMAL_EXU_RC=0` |
| IFU (`run_integration.sh`) | **PASSED**; BMC depth 8 bounded `PROVEN`, covers **17/17** depth 10, mutations **2/2 CAUGHT**; `FORMAL_IFU_RC=0` |

Ограничения: bounded/small-config/2-state; default-размеры не доказаны; FV-016 limitation не снят; 4-state formal не делался.

---

## 9. Аномалии и ограничения

### 9.1 dmem random-ack FAIL и workdir race

1. **Первый dmem sweep (07:42, до ручных прогонов lead):** `bpu_data_toggle` при `DMEM_PATTERN=00000000` — `dut=1075 ref=1043`, DUT trap `mcause=5` на `lw 0xF0000100`, 11 MEM mismatch. Причина — **TB bug** в pipelined SIM_IRQ read (`scr1_memory_tb_ahb.sv`, DATA-ветка уходила в IDLE → мастер сэмплировал `HRESP=ERROR`); исправлено TB-only (§1.6); 10/10 изолированных PASS; чистые sweeps 498/498.
2. **Workdir race (07:48–07:59):** ручные прогоны `run_l2.sh -b /tmp/int4_l2` шли параллельно с моим перезапуском в том же `/tmp/int4_l2/l2`. Артефакты: `res.txt` от `bpu_wfi_halt`, MEM-различия в области программы, 17/20 FAIL — **не RTL/ISS/тест**, а гонка на общем workdir. Эти прогоны и первый перезапуск отброшены; **канонический результат — чистый последовательный прогон в отдельном build/workdir `/tmp/int4_l2b`** (§2): 83/83, 498/498, 498/498, 56/56. Старые логи сохранены в `/tmp/int4_logs/pre_tbfix/` только для истории и в отчётные числа не входят.
3. **CFG-13:** 2 новых RVC-зависимых теста (`bpu_imem_err`, `bpu_mret_toggle`) исключены из RVC-free набора (44/44); в CFG-01/02/09/12 все 83/83.

### 9.2 Что не перезапускалось / вне объёма

- **Backend ASIC** (synthesis/STA/area/power/bitstream/board) — не перепроверялся; M5 подтверждён CFG-01 микробенчмарками.
- **`run_perf.sh`** (полный perf-поток) и **L1 leaf/replay** (`scr1/tb/uvm/bp`: bp_smoke/loop/pattern/callret/alias/reset/random/stress + trace_replay) — не перезапускались (RTL/TB `scr1/tb/uvm/bp` не менялись, кроме 1-строчных assertion-исключений COVLINE); X4 L1 (130 checks) прогнан.
- **`run_cov.sh -a` полным 102-run циклом** не запускался; получен эквивалент merged 101+`wl_stress` (§3.3).
- **Полный ISA на каждом CFG** не запускался (CFG-13 — 44 RVC-free теста; CFG-01/02/09/12 — 83; CFG-15 — directed 6); `-a`/off-union CG-10 sweep не перезапускался.
- **CG-09 default-run** (12/34) не менялся; для M2 нужен merged 31/34.
- **Waivers** 136 (или 137 с N-3) и CG-09 3 cross — **не утверждены**; T-2 (BHT16/BTB256) не реализован; N-1/N-2 остаются remaining; W-33 `early×trained` не закрыт.
- **FSM/MC-DC** не измеряются: Verilator 5.055 не умеет FSM/MC-DC, xsim `sbct` даёт statement/branch/condition/toggle.
- **§5.3 code coverage NOT met** (см. §4.3).

---

## 10. Воспроизведение и артефакты

```bash
export PATH=/home/toast/pvo_scr1/repo/verilator-install/bin:/home/toast/pvo_scr1/ext/xpack-riscv-none-elf-gcc-15.2.0-1/bin:$HOME/.local/bin:$PATH
source /home/toast/Vivado_2023/Vivado/2023.2/settings64.sh
cd /home/toast/pvo_int4
# сборки
./scr1/sim/build_bpu_tests.sh -o /tmp/int4_bpu
./scr1/sim/build_isa_tests.sh -o /tmp/int4_isa
./scr1/sim/bpu_l2/build_l2.sh -o /tmp/int4_l2b
OUT=/tmp/int4_core ./scr1/tb/uvm/core/run.sh build
# L2/ISA (чисто, последовательно, отдельный build/workdir)
./scr1/sim/bpu_l2/run_l2.sh -b /tmp/int4_l2b -t /tmp/int4_bpu
SWEEP_IMEM=1 SWEEP_PATTERNS=FFFFFFFF \
  SWEEP_IMEM_PATTERNS="FFFFFFFF 55555555 AAAAAAAA 7FFFFFFF FFFFFEFE 00000000" \
  ./scr1/sim/bpu_l2/run_l2_sweep.sh -b /tmp/int4_l2b -t /tmp/int4_bpu
SWEEP_PATTERNS="FFFFFFFF 55555555 AAAAAAAA 7FFFFFFF FFFFFEFE 00000000" \
  ./scr1/sim/bpu_l2/run_l2_sweep.sh -b /tmp/int4_l2b -t /tmp/int4_bpu
./scr1/sim/bpu_l2/run_isa.sh -b /tmp/int4_l2b -t /tmp/int4_isa
# core UVM coverage (default 101)
TESTS_DIR=/tmp/int4_bpu PERF_TESTS_DIR=/home/toast/pvo_verif_bpd/scr1/build/perf/tests \
  bash ./scr1/tb/uvm/core/run_cov.sh --no-build -o /tmp/int4_core -w /tmp/int4_cov
# Verilator codecov, xsim codecov, X4
TESTS_DIR=/tmp/int4_bpu ISA_DIR=/tmp/int4_isa ./scr1/sim/run_codecov.sh -o /tmp/int4_codecov --with-isa
TESTS_DIR=/tmp/int4_bpu PERF_TESTS_DIR=/home/toast/pvo_verif_bpd/scr1/build/perf/tests \
  ./scr1/sim/run_xsim_codecov.sh -o /tmp/int4_xsim_cc -w /tmp/int4_xsim_cc/work101
TESTS_DIR=/tmp/int4_bpu ./scr1/sim/run_x4.sh all --build --jobs 4 --out-base /tmp/x4_int4
# CFG, CG-09
TESTS_DIR=/tmp/int4_bpu PERF_TESTS_DIR=/home/toast/pvo_verif_bpd/scr1/build/perf/tests \
  ./scr1/sim/run_cfg.sh -o /tmp/int4_cfg -p 4 -j 4
BPU_TESTS_DIR=/tmp/int4_bpu CFG_SRC_ROOT=/tmp/int4_cfg ./scr1/sim/run_cfg_cg09.sh -o /tmp/int4_cg09 -p 2
# formal
( cd scr1/bpd_docs/formal && ./run_formal.sh && ./run_exu_formal.sh && ./run_integration.sh )
```

- **Логи:** `/tmp/int4_logs/` — `build_{bpu,isa,l2,l2b}.log`, `core_build.log`, `l2_full.log`, `sweep_imem.log`, `sweep_dmem.log`, `isa.log`, `cov.log`, `cov_diff.txt`, `wl_stress.log`, `codecov.log`, `xsim_cc.log`, `x4.log`, `cfg.log`, `cg09.log`, `formal_{leaf,exu,ifu}.log`, `iso_data_toggle.log`, `rc_*.txt`, `*_done.txt`; `pre_tbfix/` — отброшенные логи до TB-fix/race (не канон).
- **Скрипты:** `/tmp/int4_{build,build2,l2b,cov,codecov,cfg,x4,formal,stress_a,xsim_cc,parse_cov}.sh`; `/tmp/int4_parse_cov.py`.
- **Сборки/работы:** `/tmp/int4_bpu` (83), `/tmp/int4_isa` (56), `/tmp/int4_l2b` (канон L2), `/tmp/int4_l2fix` (изолированный тест TB-fix), `/tmp/int4_core`, `/tmp/int4_cov` (101 db + report + html), `/tmp/int4_cov_a` (102 db, `-a`), `/tmp/int4_codecov`, `/tmp/int4_xsim_cc/work101`, `/tmp/x4_int4` (90), `/tmp/int4_cfg` (52), `/tmp/int4_cg09` (13).
- **Baseline для сравнения (read-only):** `/tmp/int3_codecov`, `/tmp/int3_cov` (HTML 87), `/tmp/int3_xsim_cc/work87`; отчёты COVLINE/COVTOG — `/home/toast/pvo_covline/COVLINE_REPORT.md`, `/home/toast/pvo_covtog/COVTOG_REPORT.md`.

---

## 11. `git status` (итог; коммитов/push нет)

```
 M scr1/sim/bpu_l2/iss_main.c
 M scr1/sim/bpu_l2/run_l2.sh
 M scr1/sim/run_cfg.sh
 M scr1/sim/run_x4.sh
 M scr1/sim/run_xsim_codecov.sh
 M scr1/sim/rvfi_coverif/rv32_iss.c
 M scr1/sim/rvfi_coverif/rv32_iss.h
 M scr1/tb/uvm/bp/bp_core_assertions.sv
 M scr1/tb/uvm/bp/pred_if.sv
 M scr1/tb/uvm/core/bpu_uvm_pkg.sv
 M scr1/tb/uvm/core/dpi_iss.c
 M scr1/tb/uvm/core/run_cov.sh
 M scr1/tb/uvm/core/scr1_memory_tb_ahb.sv   (COVLINE-патч + TB-fix §1.6)
 M scr1/tb/uvm/core/tb_top.sv
?? scr1/sim/tests/bpu/bpu_{addr,btb,ibtb,ras,straddle,mret}_toggle.{S,ld}  (12)
?? scr1/sim/tests/bpu/bpu_data_toggle.S
?? scr1/sim/tests/bpu/bpu_trap_csr.S
?? scr1/sim/tests/bpu/bpu_{tdu_trigger,tdu_dtrigger,illegal_csr,wfi_halt,imem_err,dmem_err}.S  (6)
?? INT4_REPORT.md
```

- Ожидаемо: 10 modified из COVLINE + 4 скрипта интеграции (`run_cov`, `run_xsim_codecov`, `run_x4`, `run_cfg`) = **14 modified**; **20** untracked тестовых файлов (14 `.S` + 6 `.ld`) + `INT4_REPORT.md`.
- `scr1/bpd_docs/**` не изменялся; `scr1/src/**` не изменялся; коммитов/push нет.
