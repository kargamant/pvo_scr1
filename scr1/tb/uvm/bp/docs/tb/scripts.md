# Скрипты сборки и запуска

[Обзор окружения](../environment.md) · [run.sh L1](../../run.sh) · [core/run.sh](../../../core/run.sh) · [sim/bpu_l2](../../../../../sim/bpu_l2)

## L1: `scr1/tb/uvm/bp/run.sh`

```bash
run.sh build                      # xvlog/xelab в scr1/build/uvm_bp
run.sh run                        # bp_smoke (UVM_TESTNAME=bp_smoke по умолчанию)
run.sh run UVM_TESTNAME=<test>    # выбор теста
```

- Симулятор — xsim 2023.2; `VIVADO_SETTINGS` по умолчанию
  `/home/toast/Vivado_2023/Vivado/2023.2/settings64.sh`; встроенная UVM 1.2 (`-L uvm`).
- Компиляция: `xvlog -sv --relax -L uvm -d SCR1_CFG_RV32IMC_MAX` с исходниками пяти
  predictor-блоков, `bp_if`, `bp_state_if`, `bp_assertions`, `bp_ref_pkg`, `bp_pkg`,
  `bp_sva_pkg`, `tb_bp_top`.
- `--relax` нужен из-за implicit forward-деклараций в `scr1_pipe_ifu.sv`; RTL не меняется.
- Плюсарги передаются **без** ведущего `+`: `run.sh run UVM_TESTNAME=... UVM_VERBOSITY=...`
  (xsim принимает их как `--testplusarg NAME=value`).
- `OUT` переопределяет каталог сборки; `build` пишет `verification_commit.txt`, `run` печатает
  `verification commit (build) <hash>, HEAD <hash>` и возвращает код 2 при расхождении (собрано
  не из текущего дерева), если не задано `ALLOW_COMMIT_MISMATCH=1`; при `UVM_ERROR/UVM_FATAL > 0`
  или `BPU_SVA_SUMMARY ... failures!=0` возвращает 1.
- `run` дублирует вывод в `$OUT/run.log` и возвращает ненулевой код, если в логе есть
  `BPU_SVA_SUMMARY ... failures=[1-9]` (отказ SVA — ошибка прогона). Сводка и cover-счётчики
  печатаются в `final` строками `BPU_SVA_*` (см. [assertions](../assertions.md)).
- `run UVM_TESTNAME=bp_sva_directed` — directed-тест SVA-сценариев L1.
- L1 directed/random: `run UVM_TESTNAME=bp_loop_directed` (B02), `bp_pattern_directed`
  (B03), `bp_callret_directed` (B04), `bp_alias_directed` (B07), `bp_reset_directed` (B09),
  `bp_random_test SEED=<n> CYCLES=<n>` (B11), `bp_stress_test SEED=<n> CYCLES=<n>` (B12,
  default 1M циклов; быстрый прогон `CYCLES=20000`); см. [bp_tests](./bp_tests.md). Полный 1M
  прогон `bp_stress_test`: PASS, 12 355 091 проверка, 0 mismatches, SVA failures=0, 184 с.

## Core UVM: `scr1/tb/uvm/core/run.sh`

```bash
run.sh build
run.sh run <image.hex> PRELOAD            # bpu_l2_test (по умолчанию)
run.sh run <image.hex> PRELOAD UVM_TESTNAME=<test>
```

- Собирает полное ядро (`core.files` + `ahb_top.files` + TB + tap + `bp_ref_pkg` +
  `pred_if` + `bp_cov_pkg` + `bp_core_assertions` + `bp_pred_pkg` + `bpu_uvm_pkg` + `tb_top`)
  под xsim 2023.2.
- DPI-ISS: `dpi_iss.c` + `rv32_iss.c` собираются в `libiss.so` (`gcc -fPIC -shared`), грузятся
  через `xelab --sv_root <out> --sv_lib libiss`.
- `--relax` обязателен для baseline IFU; RTL не меняется.
- Образ программы задаётся `PROG=prog.hex` (копируется в `OUT`); `run.sh` сам добавляет
  `UVM_TESTNAME=bpu_l2_test`, если тест не передан. С `PRELOAD` образ читается в память до
  снятия reset; **без `PRELOAD`** память стартует нулевой, `load_seq` пишет образ через
  `prog_if` (1024 слова на `bpu_safe`), reset удерживается до импульса `boot` после последнего
  слова — оба режима проверены.
- `bpu_l2_test` проверяет `a0==0` при достижении `SIM_EXIT` (оба режима, включая trap tail);
  watchdog по умолчанию 500 µs, переопределяется `TEST_TIMEOUT_NS=<ns>` (нужно для длинных
  `bpu_stress`/`bpu_rvc_loop`).
- `run` печатает `verification commit (build) <hash>, HEAD <hash>`, падает при расхождении
  (если не `ALLOW_COMMIT_MISMATCH=1`), дублирует лог в `$OUT/run.log`, возвращает 1 при
  `UVM_ERROR/UVM_FATAL > 0` или `BPU_SVA_SUMMARY ... failures!=0`.
- В лог идёт `bp_pred_monitor` (проверки RM-01) и `sb_l2` (сверка retire-потока с ISS).
  В `report_phase` монитор печатает сводку покрытия: `BPU_COV_CG` (13 строк), `BPU_COV_SUMMARY`
  и `BPU_COV_NOTE`; с плюсаргом `BPU_COV_VERBOSE` — `BPU_COV_CP` по всем 84 coverpoint'ам и
  39 cross'ам. `BPU_WORKLOAD=<...>` / `BPU_BASE_CYCLES=<n>` подключают CG-10; детали —
  [bp_coverage](./bp_coverage.md).
- `run` дублирует вывод в `$OUT/run.log` и возвращает ненулевой код при
  `BPU_SVA_SUMMARY ... failures=[1-9]`; core-утверждения BPU-A-012..036 и их cover-счётчики
  печатаются в `final` (`BPU_SVA_SUMMARY CORE`, `BPU_SVA_COVER CORE`, `BPU_SVA_DETAIL CORE`,
  `BPU_SVA_PERF CORE`).

## L2 lock-step (Verilator): `scr1/sim/bpu_l2/`

```bash
VERILATOR=<path>/verilator scr1/sim/bpu_l2/build_l2.sh    # -> scr1/build/l2
scr1/sim/bpu_l2/run_l2.sh -n bpu_safe                      # hex в scr1/build/bpu_tests
scr1/sim/bpu_l2/run_l2.sh -t <tests_dir> -n <name>
```

- `build_l2.sh` собирает AHB TB (Verilator 5.055+, `--no-timing`) с TB-side тапом
  `rvfi_tap.sv`; `tb_l2.sv` — копия закоммиченного `scr1_top_tb_ahb.sv` с добавленным
  `ifdef SCR1_RVFI_TAP`-инстансом тапа. RTL не изменяется.
- `run_l2.sh` запускает образ на `build/l2`, строит `iss_main` в каталоге сборки (если его
  нет), запускает standalone ISS и строго сравнивает потоки через `l2_compare.py`:
  все поля каждой записи включая `trap`, **точное равенство длин** (никакого `min`).
  По умолчанию `FULL_TRAPS=1`: полный CSR/trap-режим ISS + `l2_compare.py --full-traps`
  сравнивает handler-инструкции, все trap-записи и memory image наравне со всем потоком
  (55/55 BPU, включая `bpu_trap`, `bpu_trap_q0/q4`, `bpu_overlap_rvi`, `bpu_straddle_pair`,
  `bpu_misfetch_q4` и misaligned; 55/55 memory images идентичны).
  `FULL_TRAPS=0` оставляет legacy envelope (trap-запись + trap tail `0x1C0` → `SIM_EXIT`
  без второго trap; memory compare для trap-теста пропускается) — только для отладки.
- Гейт проходит только при `simrc==0` (timeout — ошибка), `issrc==0`, `cmp_rc==0`,
  `mem_rc==0` и `res.txt` с `OK PASS` (TB `a0==0`); `res.txt` очищается перед каждым тестом.
  После сравнения потоков сравнивается **финальный образ памяти 1 MiB** (`mem_compare.py`,
  `+mem_dump` из TB и `--dump-mem` из ISS; MMIO печати/таймера не зеркалируется в RAM);
  в full-trap режиме memory compare выполняется для всех тестов, включая trap/misaligned
  (55/55 MEM PASS). Печатает baseline/commit; при расхождении `verification_commit.txt` с HEAD —
  код 2 (обойти: `ALLOW_COMMIT_MISMATCH=1`).
- Переменные: `VERILATOR`, `RISCV_OBJCOPY` (для `.elf`), `HOST_CC` (для `iss_main`),
  `ALLOW_COMMIT_MISMATCH`, `IMEM_PATTERN`/`DMEM_PATTERN` (32-битные AHB wait-state маски,
  по умолчанию `FFFFFFFF` = без задержек).
- По умолчанию `BUILD=scr1/build/l2`, `TESTS=scr1/build/bpu_tests` (55 тестов).

### Wait-state sweep (T-C27 / TP-072)

```bash
bash scr1/sim/bpu_l2/run_l2_sweep.sh                      # 6 dmem-паттернов × 55 тестов
bash scr1/sim/bpu_l2/run_l2_sweep.sh -n bpu_safe          # быстрый прогон одного теста
SWEEP_IMEM=1 bash scr1/sim/bpu_l2/run_l2_sweep.sh         # дополнительно imem-паттерны
```

`run_l2_sweep.sh` прогоняет 6 dmem-паттернов (`FFFFFFFF`, `55555555`, `AAAAAAAA`,
`7FFFFFFF`, `FFFFFEFE`, `00000000` — immediate-ack, чередования, burst+stall, stall+burst,
random-ack) по 55 тестам (6×55 = 330 прогонов) через тот же строгий full-trap lock-step-гейт;
архитектурный retire-поток должен быть идентичен при любых wait states. Текущий результат
(цикл 6): **dmem 330/330 PASS** (6×55; 55/55 на каждом паттерне). `IMEM_PATTERN` по
умолчанию `FFFFFFFF`. Исторически: 318/318 (6×53), 312/312 (6×52), 288/288 (6×48).

**Полный I-side sweep (6 imem × 55, dmem=FFFFFFFF):**

```bash
ALLOW_COMMIT_MISMATCH=1 SWEEP_IMEM=1 SWEEP_PATTERNS="FFFFFFFF" \
  SWEEP_IMEM_PATTERNS="FFFFFFFF 55555555 AAAAAAAA 7FFFFFFF FFFFFEFE 00000000" \
  bash scr1/sim/bpu_l2/run_l2_sweep.sh -b scr1/build/l2 -t scr1/build/bpu_tests
```

Cycle-6 re-run (HEAD `c1f4793`/data commit `e08ca8d`, build `2e8b8ff` RTL identical,
`ALLOW_COMMIT_MISMATCH=1`): **327/330 PASS** — 54/55 тестов проходят все 6 паттернов
(324/324); `bpu_overlap_rvi` PASS 3/6 (`FFFFFFFF`, `7FFFFFFF`, `FFFFFEFE`) и **FAIL 3/6**
(`55555555`, `AAAAAAAA`, `00000000`): архитектурный mismatch DUT/ISS (high-half RVI на
halfword-aligned PC при I-side stall; D-01/OI-11 — **подтверждённый дефект baseline RTL**,
safe-class BTB steer при `entered_high=1`; §5.1 `verification_report.md`). Новые тесты
цикла 6 (`bpu_straddle_pair` 109 instr, `bpu_misfetch_q4` 217 instr) проходят все 6
паттернов, включая три проблемных, — D-01 affected tests = `bpu_overlap_rvi` only. Это **не
waiver**; RTL не исправлялся — design-owner fix/decision; `imem 330/330` не заявляется.
Исторические: 315/318 (6×53, 52/53×6=312/312), 288/288 (6×48) + 24/24 (6×4).

## ISA pretests (T-C26): `build_isa_tests.sh`, `run_isa.sh`

```bash
bash scr1/sim/build_isa_tests.sh        # 56 riscv-tests -> scr1/build/isa_tests (xpack gcc)
bash scr1/sim/bpu_l2/build_l2.sh        # Verilator L2 build (commit-bound)
bash scr1/sim/bpu_l2/run_isa.sh         # 56 ISA: DUT vs ISS в full-trap режиме + memory compare
```

`build_isa_tests.sh` собирает 56 тестов `sim/tests/riscv_isa/rv32_tests.inc` из локального
`riscv-tests` (override через `RISCV_TESTS`, без правки Makefile в рабочем дереве;
`RISCV_OBJCOPY` обязан передавать `-O verilog` — скрипт это гарантирует).
`run_isa.sh` использует `iss_main --full-traps` + `l2_compare.py --full-traps` (сравнение
**всех** записей, включая handler-инструкции и все trap-записи), `mem_compare.py` для 1 MiB
образа, TB PASS (`a0==0`) и commit-check. Результат: **56/56 PASS**, 14 592 инструкции,
68 trap-записей, 0 mismatches, 56/56 memory images идентичны; детали и ограничения —
[isa_tests.md](../../../../../bpd_docs/isa_tests.md). В M6/C29 re-run ISA переподтверждён на
текущем дереве (31 с; build `2e8b8ff`, RTL identical, `ALLOW_COMMIT_MISMATCH=1`
`bash scr1/sim/bpu_l2/run_isa.sh -b scr1/build/l2 -t scr1/build/isa_tests`): **56/56 PASS**,
те же 14 592 инструкции / 68 trap / 56 memory (переподтверждён в cycle 6, 31 с, HEAD
`c1f4793`). `run_l2.sh` для 55 BPU-тестов (default `FULL_TRAPS=1`) — **55/55 PASS**
full-trap + memory; `FULL_TRAPS=0` оставляет legacy envelope.

## Тесты

```bash
RISCV_GCC=riscv-none-elf-gcc RISCV_OBJCOPY=riscv-none-elf-objcopy \
  bash scr1/sim/build_bpu_tests.sh          # -> scr1/build/bpu_tests (55 тестов)
```

`build_bpu_tests.sh` собирает 55 тестов `sim/tests/bpu/*.S` (crt.S + link.ld, без libc); xpack-тулчейн
берётся из `ext/` (вне git). Условия тестов — в [test_conditions](../test_conditions.md).
56 ISA pretests — см. `build_isa_tests.sh`/`run_isa.sh` выше и `scr1/bpd_docs/isa_tests.md`.

## Функциональное покрытие (core harness): `run_cov.sh`

```bash
# сборка + 69 прогонов (stress исключён по умолчанию) + xcrg merge + bin-таблица
./scr1/tb/uvm/core/run_cov.sh -o /tmp/uvm_cov -w /tmp/cov_work
./scr1/tb/uvm/core/run_cov.sh -o /tmp/uvm_cov -n "bpu_safe bpu_ibtb"   # подмножество
./scr1/tb/uvm/core/run_cov.sh -o /tmp/uvm_cov -a                          # + bpu_stress (timeout risk)
```

`run_cov.sh` сохраняет `tests.list`, per-test логи и `xsim.covdb`, затем мержит через
`xcrg -file` и печатает **две** метрики раздельно: xcrg `Coverage Score` (среднее по
CP/cross — не доля бинов!) и bin-покрытие (`Expected/Covered` из xcrg-таблиц) по каждому
CG. Также поддержаны `SKIP_TESTS`, `COV_EXTRA_RUNS` и плюсарги для специальных прогонов:
`MID_RESET_AT_CYCLE/MID_RESET_LEN` (CG-11), `SB_ALLOW_DUT_TRAP` (misaligned core UVM),
`DMEM_STALL` (CG-08/04 dmem wait-state), `BPU_WORKLOAD`/`BPU_BASE_CYCLES` (CG-10).
Текущий итог и **proposed waivers** — [bp_coverage](./bp_coverage.md); baseline 533/962
(55.41% бинов, score 65.28) → **707/962 (73.49% бинов, score 85.8847; 69 записей = 60
уникальных hex, 51 обычный + 18 специальных; 55 тестов, 43 рукописных + 12 random)**; 138 proposed waivers (без изменений) + **117 remaining**, adjusted **707/824 =
85.80%**; CG-02/03 100%, **CG-04 66/67 = 98.5%** (score 94.35), **CG-06 96/97 = 99.0%**
(score 89.32), CG-10 41/136 (`-a` 44/136; off-only 25/136; off-union 59/136 = `-a` 70 on + 8
off; default 69 on + 8 off = 57/136). M2 по бинам не закрыт.

## Cycle-6 re-run на 55-тестовом наборе (HEAD `c1f4793` / data commit `e08ca8d`)

```bash
bash scr1/sim/run_cfg.sh -p 4 -j 5            # 52 конфигурации, 228 с, failures=0
bash scr1/sim/run_cfg_cg09.sh -p 3            # 13 конфигов CG-09, 3m27s, merged 31/34
bash scr1/sim/run_codecov.sh --with-isa       # 55 BPU + 56 ISA = 111, 3m10s
./scr1/sim/run_x4.sh all --build --jobs 4 --out-base /tmp/x4_m6d   # 61/61, ~3 мин
```

- **Config matrix:** 52/52 конфигурации build+smoke PASS (`failures=0`); CFG-01/02/09/12
  **55/55** + 7 micro, CFG-13 **25/25** RVC-free (исключены 30 из 55: 25 `c.*` + 3
  `.word 0xE009`-only `bpu_misfetch`/`bpu_misfetch_rvi`/`bpu_misfetch_q4` +
  `bpu_overlap_rvi` + `bpu_straddle_pair`, т.к. `.option norvc` не убирает RVC-половины /
  переход на `base+2`; rv32im-сборки падают L2 vs ISS: `bpu_overlap_rvi` dut=117/ref=92;
  `bpu_straddle_pair` dut=106/ref=109, 41 mismatch + 5 memory words; `bpu_misfetch_q4`
  dut=105/ref=217, 41 mismatch + 10 memory words; `/tmp/m6d_rv32im/*.l2.log`), directed
  10/10, CFG-15 6/6×37, `micro_bad=0`; CFG-12 anomaly против CFG-Q2OFF (−16.38% all agg) —
  queue-depth, не BPU-регрессия. Артефакты — `scr1/build/cfg/`; лог `/tmp/m6d_run_cfg.log`.
- **CG-09:** 13/13 PASS, `failures=0`, merged **31/34** (3 structural proposed waivers,
  не одобрены; default 69-run = 12/34, не смешивается); all-on `sva_state=full` (6/6),
  off/partial `disabled` (7/7). Артефакты — `scr1/build/cfg_uvm/`; лог
  `/tmp/m6d_run_cfg_cg09.log`.
- **Code coverage:** **111/111 L2 PASS** (55 BPU + 56 ISA), `build_info.txt` HEAD `c1f4793`;
  5 тестов цикла 4/5 закрыли **1 line + 1 branch point** в `scr1_pipe_idu.sv` (BRANCH
  illegal/default decode, line 358, `bpu_trap_q0`), toggle +26 overall / +24 в scope;
  2 теста цикла 6 закрыли новых line/branch/expr нет (`uncovered.txt` sha256 `6e73a966…`
  идентичен), toggle **+17 overall / +11 в scope** (BTB +10, IFU +1; +6 в прочих RTL).
  BPU toggle **49.65%** (2151/4332), IFU **74.71%** (1920/2570), EXU 76.57% (2536/3312),
  scope **64.69%** (6607/10214); line/branch/expr без изменений; targets §5.3 не met,
  FSM/MC/DC не измерены. Артефакты — `scr1/build/codecov/work/`; лог
  `/tmp/m6d_run_codecov.log`.
- **X-sweep (C29/CFG-14):** L1 X-bench 130/0 + core **61/61** (51 plain + 10 special;
  54/55 тестов, `bpu_stress` исключён); **116 110** инструкций, **143 883** такта,
  **1 425 835** X-проверок, 0 ошибок X/SVA/UVM/ISS; инъекция **144 029** тактов (BHT
  123 685 / BTB 119 591 / IBTB 135 850 / RAS 135 937); gated X BTB 108 011 / IBTB 134 837;
  все 61 `# xsim` command lines = плану; новые строки: `bpu_misfetch_q4` 218/2 248/15 276
  (instr/cycles/xchecks), `bpu_straddle_pair` 110/160/1 330. Прирост к 59-прогонному sweep
  ровно +328 instr/+2 408 cycles/+16 606 xchecks. Артефакты — `/tmp/x4_m6d/`; лог
  `/tmp/m6d_run_x4.log`.
- **imem / dmem sweep / ISA:** полный imem 6×55 = **327/330** (54/55 ×6 = 324/324;
  `bpu_overlap_rvi` 3/6 FAIL — **D-01/OI-11**, подтверждённый дефект baseline RTL; RTL не
  исправлялся — design-owner fix/decision; новые тесты проходят все 6); dmem **330/330**;
  ISA **56/56** (31 с). Логи — `/tmp/m6d_l2_imem.log`, `/tmp/m6d_l2_dmem.log`,
  `/tmp/m6d_isa.log`; L2 full — `/tmp/m6d_l2_full.log`.
- **Coverage:** **69/69 PASS**, **707/962 = 73.49%**, score **85.8847**, 138 proposed
  waivers, **117 remaining**, adjusted **707/824 = 85.80%**; per-CG CG-04 66/74 (89.2%,
  score 94.35, adjusted 66/67 = 98.5%), CG-06 96/122 (78.7%, score 89.32, adjusted 96/97 =
  99.0%), CG-08 36/39, CG-02/03 100%, CG-09 12/34, CG-10 41/136; 60 unique hex. Лог —
  `/tmp/m6d_cov_run.log`, артефакты — `/tmp/m6d_cov_work/`.
- **Исторически (53-тестовый набор `20dada3`/`0d7c20a`):** config matrix 52/52,
  CFG 53/53, CFG-13 25/25, 223 с; CG-09 13/13→31/34, 4m09s; codecov 109/109 (3m35s);
  X-sweep 59/59 (52/53 теста; 1 409 229 X-check); imem 315/318; coverage 704/962 = 73.18%,
  score 85.799, 120 remaining, 67 прогонов/58 hex. M6 остаётся PARTIAL, M7 NOT READY,
  D-01 S2 OPEN.

## Что важно помнить

- Все три раннера (`bp/run.sh`, `core/run.sh`, `run_l2.sh`) пишут/читают
  `verification_commit.txt` и сверяют его с текущим HEAD (код 2 при расхождении), а также
  печатают `design bpd@8b25359` и хеши; прогон привязан к состоянию дерева.
- Сборки лежат в `scr1/build/` (игнорируется git) и не коммитятся.
- Два одновременных прогона в одном каталоге сборки могут мешать друг другу (общие имена
  логов), особенно при использовании `+rvfi_log`.
