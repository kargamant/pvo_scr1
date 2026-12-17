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
  predictor-блоков, `bp_if`, `bp_state_if`, `bp_ref_pkg`, `bp_pkg`, `tb_bp_top`.
- `--relax` нужен из-за implicit forward-деклараций в `scr1_pipe_ifu.sv`; RTL не меняется.
- Плюсарги передаются **без** ведущего `+`: `run.sh run UVM_TESTNAME=... UVM_VERBOSITY=...`
  (xsim принимает их как `--testplusarg NAME=value`).
- `OUT` переопределяет каталог сборки; `run` печатает `baseline: design bpd@8b25359;
  verification commit <hash>`, `build` пишет `verification_commit.txt`.

## Core UVM: `scr1/tb/uvm/core/run.sh`

```bash
run.sh build
run.sh run <image.hex> PRELOAD            # bpu_l2_test (по умолчанию)
run.sh run <image.hex> PRELOAD UVM_TESTNAME=<test>
```

- Собирает полное ядро (`core.files` + `ahb_top.files` + TB + tap + `bp_ref_pkg` +
  `pred_if` + `bp_pred_pkg` + `bpu_uvm_pkg` + `tb_top`) под xsim 2023.2.
- DPI-ISS: `dpi_iss.c` + `rv32_iss.c` собираются в `libiss.so` (`gcc -fPIC -shared`), грузятся
  через `xelab --sv_root <out> --sv_lib libiss`.
- `--relax` обязателен для baseline IFU; RTL не меняется.
- Образ программы задаётся `PROG=prog.hex` (копируется в `OUT`) и `PRELOAD`; `run.sh` сам
  добавляет `UVM_TESTNAME=bpu_l2_test`, если тест не передан.
- В лог идёт `bp_pred_monitor` (проверки RM-01) и `sb_l2` (сверка retire-потока с ISS).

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
  нет), запускает standalone ISS и сравнивает потоки через `l2_compare.py`.
- Переменные: `VERILATOR`, `RISCV_OBJCOPY` (для `.elf`), `HOST_CC` (для `iss_main`).
- По умолчанию `BUILD=scr1/build/l2`, `TESTS=scr1/build/bpu_tests`.

## Тесты

```bash
RISCV_GCC=riscv-none-elf-gcc RISCV_OBJCOPY=riscv-none-elf-objcopy \
  bash scr1/sim/build_bpu_tests.sh          # -> scr1/build/bpu_tests (25 тестов)
```

`build_bpu_tests.sh` собирает `sim/tests/bpu/*.S` (crt.S + link.ld, без libc); xpack-тулчейн
берётся из `ext/` (вне git). Условия тестов — в [test_conditions](../test_conditions.md).

## Что важно помнить

- Все скрипты пишут `verification_commit.txt` (или печатают `design bpd@8b25359` + хеш
  коммита), чтобы прогон был привязан к состоянию дерева.
- Сборки лежат в `scr1/build/` (игнорируется git) и не коммитятся.
- Два одновременных прогона в одном каталоге сборки могут мешать друг другу (общие имена
  логов), особенно при использовании `+rvfi_log`.
