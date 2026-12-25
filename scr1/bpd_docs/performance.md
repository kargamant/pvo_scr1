# M5 Performance: микробенчмарки P01–P05 и baseline без BPU (P08)

> **Fixed RTL baseline (applied):** D-01/D-02 fixes committed to `bpd` (`7c15546` `1 defect early`,
> `7781aa6` `2 flush table`; owner approval 2026-12-22), merged into the verification branch
> `b91cee9`, collateral `f9eeb05` (RTL == `bpd@7781aa6`). **§4 — актуальные числа на fixed RTL**
> (clean regression 2026-12-25, CFG-01 row; [`proposals/INT4.md`](proposals/INT4.md) §7.1,
> [`proposals/FIXINT.md`](proposals/FIXINT.md) §4, `/tmp/int4_logs/cfg.log`): `lfsr` **51598**
> (−15.62%), `mix` **26049** (−15.54%), `stress` **352611** (−26.94%), P01–P05 **−20.67%**,
> +stress **−24.60%**. **§4a — historical pre-fix
> baseline RTL** (`bpd@8b25359`) numbers (lfsr 52091, mix 26560, stress 356361, −20.32%/−23.98%).
> Валидированные core-UVM benchmark-числа fixed RTL: `wl_lfsr` 51599, `wl_mix` 26050 (`+1` такт к
> Verilator L2; §5).
>
> **Baseline `71a681a` (2026-12-25; [`proposals/INT4.md`](proposals/INT4.md)):** RTL `scr1/src/**`
> **не менялся** (`git diff origin/bpd..71a681a -- scr1/src` пуст; RTL == `bpd@7781aa6`), поэтому
> **M5-числа те же** и подтверждены строкой CFG-01 в clean-регрессии 83/101 (CFG-01 83/83, 273 s;
> CFG-01 cycles 696; `lfsr` 51598, `mix` 26049, `stress` 352611; P01–P05 −20.67%, +stress −24.60%).
> Текущий baseline — **83 BPU-теста / 101 core-прогон** (71 plain + 30 special; COVLINE+COVTOG
> integrated: 6+8 tests), core **101/101 → 709/962 = 73.70%, Score 86.1011, 136 proposed/117
> remaining, adjusted 85.84%** (functional coverage unchanged: 0 closed/0 new bins); `-a`-эквивалент
> (101 + `wl_stress`) **712/962 = 74.01%, Score 86.2763, CG-10 44/136, remaining 114, adjusted
> 86.20%**. CG-10 default остаётся **41/136**. Исторические: `171a073` 69/87 (709/962, 86.1011,
> 136/117, 85.84%; codecov 125/125; xsim 87/87; X 76/76; 290 s; [`proposals/INT3.md`](proposals/INT3.md));
> `f9eeb05` 62/77 (707/962, 138/117, 85.80%; `-a` 710/962, 86.0599; [`proposals/FIXINT.md`](proposals/FIXINT.md)).
>
> **COV2 + BINS2 note (2026-12-25, HEAD `0b76537`; [`proposals/COV2.md`](proposals/COV2.md), [`proposals/BINS2.md`](proposals/BINS2.md)):** **M5 unchanged** — RTL `scr1/src/**` не менялся (== `bpd@7781aa6`); COV2 (`6e5aba7`) меняет только `scr1/sim/run_codecov.sh` (139 default + 4 additive wait-state L2 прогона; codecov scope 97.36/97.21/94.00/83.56), BINS2 (`0b76537`) — только анализ достижимости N-1/N-2 и диагностики в `proposals/bins2_diag/` (не baseline-тесты; baseline 83/101, 709/962, 136/117/85.84% unchanged). M5-числа §4 и строка CFG-01 не затронуты; **M5 — MET (in-scope)**.

## 1. Цель и скоуп

Закрыть in-scope часть **M5 Performance** по [`verification_plan.md`](verification_plan.md)
§8.1–8.6, §4.3 (`BPU-T-P01..P09`) и §12.1:

- **P01–P05**: самопроверяемые микробенчмарки (loops, pattern, call/return+fib, sort,
  mix/lfsr), детерминированные, без libc, `a0 == 0` = PASS.
- **P08**: baseline без BPU (`SCR1_BPRED_EN` и зависимые enable'ы undefined) на тех же
  образах, с тем же RTL/TB/флагами; архитектурное равенство с BPU-on (ISS lock-step).
- **CG-10 (`cg_perf`)**: прогон core UVM с уже имеющимися плюсаргами `+BPU_WORKLOAD` и
  `+BPU_BASE_CYCLES`, фиксация `BPU_COV_CG id=CG-10` и `BPU_COV_SUMMARY`.
- **P06/P07** (CoreMark/Embench) — вне скоупа этого релиза; **P09** — частично: M6
  `config_matrix.md` покрывает microbenchmark sweep CFG-01/02/09/10/11/12 и подтверждает
  CFG-09 == CFG-01 на всех 7 workload'ах; полный P09 (все размеры/комбинации на всех
  benchmark'ах) — deferred. Они не выдаются за проверенные.

Дополнительно: `bpu_stress` (`scr1/sim/tests/bpu/bpu_stress.S`, ~302k инструкций) включён
в тот же прогон как synthetic workload; существующие на момент M5 41 BPU L2 и 56 ISA тестов
перепроверены на том же BPU-on билде (исторически). **Текущий BPU-набор на baseline `71a681a` — 83 теста** (71 рукописный = 57 baseline + 6 COVLINE `bpu_tdu_trigger`, `bpu_tdu_dtrigger`, `bpu_illegal_csr`, `bpu_wfi_halt`, `bpu_imem_err`, `bpu_dmem_err` + 8 COVTOG `bpu_btb_toggle`, `bpu_ibtb_toggle`, `bpu_addr_toggle`, `bpu_ras_toggle`, `bpu_data_toggle`, `bpu_straddle_toggle`, `bpu_mret_toggle`, `bpu_trap_csr`; + 12 random);
C31/OI-03 3 теста + C31F follow-up 5 тестов `bpu_irq_{vectored,timer_mtime,ipic,wfi,reset_pending}`;
T-1 `bpu_smc_ibtb_other`, T-3 `bpu_ras_early_trained`; D-02 3 SMC-регрессии `bpu_smc_btb*`;
recovery `bpu_steer_rvc_misfetch` + special `bpu_overlap_rvi_imemwait0`):
L2 **83/83 PASS** full-trap + memory, dmem sweep 6×83 = **498/498**, imem 6×83 = **498/498**
(D-01 fixed; `bpu_overlap_rvi` 6/6; TB-only fix `scr1_memory_tb_ahb.sv` for pipelined SIM_IRQ read;
10/10 isolated + clean sweeps), core UVM **101/101**, ISA **56/56** (clean regression
2026-12-25, [`proposals/INT4.md`](proposals/INT4.md); `M5`-числа §4 подтверждены строкой
CFG-01, отдельный `run_perf.sh` не перезапускался — RTL identical измеренному fixed RTL).
Исторические: `171a073` 69/87 (L2 69/69, dmem/imem 414/414, core 87/87; `INT3.md`), `f9eeb05` 62/77
(L2 62/62, dmem/imem 372/372, core 77/77; [`proposals/FIXINT.md`](proposals/FIXINT.md))
и C31-baseline 58/72 (D-01 open, imem 345/348); см. [`verification_report.md`](verification_report.md).

## 2. Workload'ы

Новые файлы: `scr1/sim/tests/benchmarks/perf/` (сборка как в `build_bpu_tests.sh`:
xpack `riscv-none-elf-gcc`, `-march=rv32imc_zicsr_zifencei -mabi=ilp32 -nostartfiles
-nostdlib -O2 -static`, общий `sim/tests/common/crt.S` и `link.ld`).

| ID | Файл | CG-10 workload | Что проверяет | Instret |
|---|---|---|---|---:|
| P01 | `p01_loops.S` | `loops` | 3 вложенных цикла 40×25×8, taken-ветки циклов и NT-выходы | 28 227 |
| P02 | `p02_pattern.S` | `pattern` | 4 периодических паттерна по 1024 итерации: NT/T, TTTNT, T×7/NT, TTNTNT | 18 895 |
| P03 | `p03_callret.S` | `callret` | рекурсивный `fib(15)`, 4-уровневая цепочка вызовов ×128, indirect call ×96 | 25 210 |
| P04 | `p04_sort.S` | `sort` | bubble sort 48 уникальных значений ×4 seed'а, data-dependent branches, early exit | 41 904 |
| P05 | `p05_mix.S` | `mix` | LCG + jump table (indirect jump) + 2 data-dependent branches + условный call | 19 541 |
| P05 | `p05_lfsr.S` | `lfsr` | xorshift32, 3 data-dependent branches (50%, 87.5%, 50%) + условный call | 42 876 |
| — | `../bpu/bpu_stress.S` | `stress` | существующий длинный LFSR/call workload (не изменялся) | 302 577 |

Каждый workload имеет точную арифметическую самопроверку (константы посчитаны для
детерминированной формулы; для `sort` — строгая возрастающая перестановка + 32-битный
полиномиальный хэш). PASS-конвенция та же, что у BPU-тестов: `main` возвращает `a0 == 0`,
TB пишет `OK PASS`, иначе `__FAIL`.

## 3. Методика измерений

**DUT / симулятор.** Verilator L2 (`sim/bpu_l2/tb_l2.sv` + `rvfi_tap.sv` — существующие
файлы, не изменялись). Обе конфигурации собираются из `CFG=RV32IMC_MAX` с одинаковыми
флагами: `-DSCR1_TRGT_SIMULATION -DSCR1_CFG_RV32IMC_MAX -DSCR1_RVFI_TAP -DSCR1_BP_PROFILE`
(`BP_PROFILE` — только TB-side наблюдение, RTL не меняется). BPU-on — committed baseline
RTL (`scr1/src`) с дефолтным предсказателем: **BHT 1024 (2-bit), BTB 256, IBTB 64,
RAS 4, queue 4, gshare off**.

**P08 baseline (BPU-off).** В репозитории RTL не меняется. `run_perf.sh` делает
build-local копию `scr1/src` в `<OUT>/src_off` и комментирует **только** 7 enable-макросов
в `includes/scr1_arch_description.svh`: `SCR1_BPRED_EN`, `SCR1_BP_RAS_EN`,
`SCR1_BP_DYNAMIC`, `SCR1_BP_BTB`, `SCR1_BP_RVIUN`, `SCR1_BP_RVCLO`, `SCR1_BP_IBTB`.
Точный diff сохраняется в `<OUT>/src_off.patch` (7 строк). Остальные RTL/TB/флаги
байт-идентичны BPU-on; gshare и так закомментирован в baseline.

**Метрики (из TB-счётчиков `BP_PROFILE`/`BP_MISPRED_SPLIT`):**

- `cycles` — такты после снятия reset до останова на `SIM_EXIT`/`SIM_STOP`;
- `instret` — retired инструкции; `IPC = instret / cycles`;
- `mispred` — суммарные mispredict'ы DUT (`dir + indirect + ras_miss`), включают
  условные ветки, цели indirect-переходов и возвраты;
- `MPKI = mispred * 1000 / instret`;
- `ΔCycles = (cycles_on − cycles_off) / cycles_off × 100%`;
- `cond_branches`/`cond_taken` — число retired условных веток и взятых среди них,
  декодируются `perf_metrics.py` из ISS-эталонного retire-лога (`RVFI`) по образу;
- `Dir acc on = (cond_branches − mispred_dir) / cond_branches` — по счётчику
  классификации DUT (`bp_mispred_dir`);
- `always-NT acc = (cond_branches − cond_taken) / cond_branches` — точность
  always-not-taken прокси без предсказателя на том же трейсе;
- `Cond MPKI on = mispred_dir * 1000 / instret`, `Cond MPKI always-NT = cond_taken *
  1000 / instret`, `ΔMPKI cond` — относительно always-NT прокси. У BPU-off счётчик
  `mispred` архитектурно отсутствует (равен 0), поэтому MPKI baseline в таблице — именно
  always-NT прокси по трейсу; это разные величины, они подписаны отдельно.

**Проверки в каждом прогоне** (`run_perf.sh`):

1. self-check: TB `OK PASS` + код возврата симулятора 0;
2. DUT RVFI-поток строго равен независимому ISS (`sim/bpu_l2/l2_compare.py`) для on и off;
3. финальный образ памяти 1 MiB равен ISS (`mem_compare.py`) для on и off;
4. RVFI-потоки BPU-on и BPU-off байт-идентичны (`cmp`);
5. два прогона каждой конфигурации дают одинаковые `cycles/instret/branches/mispred/
   fe_bubble` и splит.

## 4. Результаты — fixed RTL baseline (P01–P05, P08, stress)

**Актуальные числа на fixed RTL baseline** (`71a681a` == `bpd@7781aa6`; D-01 `7c15546` +
D-02 `7781aa6`, owner approval 2026-12-22): clean regression 2026-12-25, CFG-01 microbenchmark
row (`/tmp/int4_logs/cfg.log`, `/tmp/int4_cfg/`; [`proposals/INT4.md`](proposals/INT4.md) §7.1;
previously `/tmp/int3_logs/cfg.log`, `/tmp/fixint_logs/cfg.log`). `run_perf.sh` не перезапускался:
RTL побайтно совпадает с уже измеренным fixed RTL, и строка CFG-01 подтвердила те же числа
(CFG-01 cycles 696) на новом baseline 83/101 (83/83, 273 s). Исторические артефакты `run_perf.sh` (`17910f6`/
`4d5a0a1`, `scr1/build/perf/perf_runs.csv`, `src_off.patch`) относятся к pre-fix baseline
(`bpd@8b25359`) и сохранены в §4a; fixed-RTL источник — `cfg.log`/`INT4.md` §7.1/`FIXINT.md` §4.

| Workload | Instret | Cycles off | Cycles on (fixed) | ΔCycles | IPC off | IPC on | Mispred on (dir/ind/ret) | MPKI on | Cond br | Dir acc on | always-NT acc | Cond MPKI on | Cond MPKI always-NT | ΔMPKI cond |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| loops | 28 227 | 44 250 | 30 374 | **−31.36%** | 0.638 | 0.929 | 1043 (1042/1/0) | 37.0 | 9 042 | 88.5% | 11.5% | 36.9 | 283.4 | −87.0% |
| pattern | 18 895 | 32 480 | 23 536 | **−27.54%** | 0.582 | 0.803 | 2181 (2180/1/0) | 115.4 | 8 197 | 73.4% | 17.3% | 115.4 | 358.8 | −67.8% |
| callret | 25 210 | 44 764 | 36 915 | **−17.53%** | 0.563 | 0.683 | 1223 (988/235/0) | 48.5 | 2 201 | 55.1% | 45.1% | 39.2 | 48.0 | −18.3% |
| sort | 41 904 | 73 889 | 59 508 | **−19.46%** | 0.567 | 0.704 | 1676 (1675/1/0) | 40.0 | 9 686 | 82.7% | 28.0% | 40.0 | 166.5 | −76.0% |
| lfsr | 42 876 | 61 152 | 51 598 | **−15.62%** | 0.701 | 0.831 | 2929 (2928/1/0) | 68.3 | 10 242 | 71.4% | 52.5% | 68.3 | 113.5 | −39.8% |
| mix | 19 541 | 30 842 | 26 049 | **−15.54%** | 0.634 | 0.750 | 1860 (835/1025/0) | 95.2 | 3 074 | 72.8% | 33.4% | 42.7 | 104.8 | −59.2% |
| stress | 302 577 | 482 604 | 352 611 | **−26.94%** | 0.627 | 0.858 | 18 754 (18 753/1/0) | 62.0 | 85 003 | 77.9% | 26.5% | 62.0 | 206.6 | −70.0% |
| **P01–P05 агрегат** | 176 653 | 287 377 | 227 980 | **−20.67%** | 0.615 | 0.775 | 10 912 (9648/1264/0) | 61.8 | 42 442 | 77.3% | 29.6% | 54.6 | 169.1 | −67.7% |
| **P01–P05 + stress** | 479 230 | 769 981 | 580 591 | **−24.60%** | 0.622 | 0.825 | 29 666 (28401/1265/0) | 61.9 | 127 445 | 77.7% | 27.5% | 59.3 | 192.8 | −69.3% |

Наблюдения:

- **Нет регрессий:** ΔCycles отрицателен на всех 7 workload'ах (−15.54% … −31.36%), что
  укладывается в §8.5 (≤ +0.5% на каждом + положительный агрегат).
- D-01 fix (подавление safe-steer при `entered_high=1`) улучшил `lfsr` (52091→51598,
  −0.946%, IPC 0.823→0.831), `mix` (26560→26049, −1.924%, IPC 0.736→0.750) и `stress`
  (356361→352611, −1.052%, IPC 0.849→0.858); `loops`/`pattern`/`callret`/`sort` без изменений.
  P01–P05 агрегат −20.32%→−20.67%, +stress −23.98%→−24.60%; MPKI 61.8/61.9 и dir accuracy
  77.3%/77.7% не изменились.
- В `loops`/`pattern`/`sort` доминирует направление условных веток; в `callret` заметна
  indirect-компонента (235) при низкой direction accuracy (55.1%) — выигрыш идёт от
  раннего steer/RAS/BTB на вызовах/возвратах, а не от угадывания `fib` base-case ветки.
- В `mix` 1025 indirect mispredicts из 1024 итераций: jump-table цель меняется почти
  каждый раз (I-BTB 64-entry last-target), но суммарно цикл всё равно быстрее на 15.54%
  за счёт loop/BTB/BHT/call; это честная характеристика workload'а, а не ошибка модели.
- `mispred` BPU-off = 0/нет (предсказателя нет); `always-NT` колонки — эталонный прокси
  по retired-трейсу, не DUT-счётчик.

## 4a. Historical: pre-fix baseline RTL (`bpd@8b25359`) и proposal-валидация fixed RTL

> **Historical (pre-fix).** Числа ниже относятся к **baseline RTL до D-01/D-02 фиксов**
> (`bpd@8b25359`; `run_perf.sh` `17910f6`/`4d5a0a1`, логи `/tmp/int_perf*`) и к проверке
> combined D-01+D-02 fix A на изолированном worktree `/home/toast/pvo_integrated` (`c715c9a`;
> на момент проверки proposal не применён; ныне фиксы применены как `7c15546`/`7781aa6`).
> **Актуальные числа — §4.** Этот раздел сохраняет старые baseline-числа; не использовать как
> текущий baseline.

| Workload | Instret | Cycles off | Cycles on (pre-fix) | ΔCycles | IPC on | Mispred on | MPKI on | Dir acc on | always-NT |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| loops | 28 227 | 44 250 | 30 374 | −31.36% | 0.929 | 1043 (1042/1/0) | 37.0 | 88.5% | 11.5% |
| pattern | 18 895 | 32 480 | 23 536 | −27.54% | 0.803 | 2181 (2180/1/0) | 115.4 | 73.4% | 17.3% |
| callret | 25 210 | 44 764 | 36 915 | −17.53% | 0.683 | 1223 (988/235/0) | 48.5 | 55.1% | 45.1% |
| sort | 41 904 | 73 889 | 59 508 | −19.46% | 0.704 | 1676 (1675/1/0) | 40.0 | 82.7% | 28.0% |
| lfsr | 42 876 | 61 152 | 52 091 | −14.82% | 0.824 | 2929 (2928/1/0) | 68.3 | 71.4% | 52.5% |
| mix | 19 541 | 30 842 | 26 560 | −13.88% | 0.736 | 1860 (835/1025/0) | 95.2 | 72.8% | 33.4% |
| stress | 302 577 | 482 604 | 356 361 | −26.16% | 0.849 | 18 754 (18 753/1/0) | 62.0 | 77.9% | 26.5% |
| **P01–P05 агрегат** | 176 653 | 287 377 | 228 984 | −20.32% | 0.771 | 10 912 (9648/1264/0) | 61.8 | 77.3% | 29.6% |
| **P01–P05 + stress** | 479 230 | 769 981 | 585 345 | −23.98% | 0.819 | 29 666 (28401/1265/0) | 61.9 | 77.7% | 27.5% |

Proposal-валидация combined fixed RTL (сейчас — §4): `lfsr` 52091→**51598** (−0.946%),
`mix` 26560→**26049** (−1.924%), `stress` 356361→**352611** (−1.052%); `loops`/`pattern`/
`callret`/`sort` без изменений; P01–P05 agg 228984→**227980** (−20.32%→**−20.67%**), +stress
585345→**580591** (−23.98%→**−24.60%**); MPKI 61.8/61.9 и dir accuracy 77.3%/77.7% неизменны;
determinism/self-check/ISS lock-step/memory/on-off stream PASS. Чистая регрессия 2026-12-25
(`proposals/FIXINT.md`) подтвердила эти числа строкой CFG-01.

## 5. CG-10 (`cg_perf`) в core UVM

Хуки уже были в `scr1/tb/uvm/bp/bp_cov_pkg.sv` (строки ~1280–1310): `+BPU_WORKLOAD=<name>`
(default `isa`) и `+BPU_BASE_CYCLES=<n>`; менять модель и `tb/uvm/**` не потребовалось.
Core UVM собран в отдельный каталог:

```bash
cd scr1
OUT=$PWD/build/perf/uvm_core bash tb/uvm/core/run.sh build
OUT=$PWD/build/perf/uvm_core bash tb/uvm/core/run.sh run \
    $PWD/build/perf/tests/p01_loops.hex PRELOAD \
    TEST_TIMEOUT_NS=900000 BPU_WORKLOAD=loops BPU_BASE_CYCLES=44250 BPU_COV_VERBOSE
# аналогично для pattern/callret/mix; sort/lfsr — TEST_TIMEOUT_NS=1200000; stress — 4000000
# (watchdog по умолчанию 500 us = 50000 тактов < sort 59509 / lfsr 51599 / stress 352612)
# BPU-off baseline: те же образы на off-сборке с base=self; off sort/lfsr >=1200000, off stress >=5000000.
# Off core-UVM cycles = Verilator BPU-off base + 1 такт; off mispred — static-NT прокси (не 0).
```

**Актуальные прогоны на fixed RTL (baseline `71a681a`, clean regression 2026-12-25; `cov.log`, `INT4.md` §3):**
все 7 workload-прогонов `UVM_ERROR : 0`, `UVM_FATAL : 0`, self-check `a0 == 0`;
`BPU_COV_SUMMARY` и `BPU_COV_CG id=CG-10` напечатаны. UVM cycles = Verilator +1 такт
(`wl_lfsr` 51599, `wl_mix` 26050, `wl_stress` 352612). RTL не менялся; merged CG-10:
default **101-прогон — 41/136** (unchanged vs 87-run: `cp_workload` 7/10 — isa + 6 бенчмарков
без stress; `cp_mpki` 6/6, `cp_delta` 3/5, `cp_ipc` 4/5, `x_delta` 9/50, `x_mpki` 12/60),
`-a`-эквивалент (101 + `wl_stress`, 102 db) — **44/136** (`cp_workload` 8/10, `x_delta` 10/50,
`x_mpki` 13/60), merged **712/962 = 74.01%**, Score **86.2763**, remaining **114**, adjusted
**86.20%** (102 db). Default merged: **709/962 = 73.70%**, Score **86.1011**, **136/117**,
adjusted **85.84%** — **без изменений** (0 closed/0 new bins; COVLINE+COVTOG). Исторические:
`171a073` 87-run (41/136; `-a` 712/962, 86.2763, 44/136, 114/86.20%; merged 709/962/86.1011/136/117/85.84%),
`f9eeb05` 77/78-прогоны: 41/136, `-a` 44/136, **707/962**,
85.8847, 138/117, 85.80%; **`-a` 710/962**, 86.0599, 86.17% (67/68 hex). C31-baseline 72-прогон:
41/136, `-a` 44/136, 707/962; off-only 25/136 и union 59/136 = `-a` 73 on + 8 off — исторические
(не перезапускались).

| Workload | `BPU_WORKLOAD` | `BPU_BASE_CYCLES` | UVM cycles | UVM instret | UVM mispred | `BPU_COV_CG id=CG-10` | `BPU_COV_SUMMARY` (covered_bins / avg_cg_cov, cycles/instret/mispred) |
|---|---|---:|---:|---:|---:|---|---|
| loops | `loops` | 44 250 | 30 375 | 28 228 | 1 043 | `bins=7/136 cov=11.72% samples=1` | `covered_bins=354 avg_cg_cov=49.89% cycles=30375 instret=28228 mispred=1043` |
| pattern | `pattern` | 32 480 | 23 537 | 18 896 | 2 181 | 〃 | `covered_bins=353 avg_cg_cov=49.96% cycles=23537 instret=18896 mispred=2181` |
| callret | `callret` | 44 764 | 36 916 | 25 211 | 1 223 | 〃 | `covered_bins=442 avg_cg_cov=56.91% cycles=36916 instret=25211 mispred=1223` |
| sort | `sort` | 73 889 | 59 509 | 41 905 | 1 676 | 〃 | `covered_bins=367 avg_cg_cov=50.85% cycles=59509 instret=41905 mispred=1676` |
| lfsr | `lfsr` | 61 152 | 51 599 | 42 877 | 2 929 | 〃 | `covered_bins=408 avg_cg_cov=53.39% cycles=51599 instret=42877 mispred=2929` |
| mix | `mix` | 30 842 | 26 050 | 19 542 | 1 860 | 〃 | `covered_bins=431 avg_cg_cov=55.15% cycles=26050 instret=19542 mispred=1860` |
| stress | `stress` | 482 604 | 352 612 | 302 578 | 18 754 | 〃 | `covered_bins=417 avg_cg_cov=54.03% cycles=352612 instret=302578 mispred=18754` |

Полная строка `BPU_COV_SUMMARY` во всех случаях имеет вид
`covergroups=13 coverpoints=84 crosses=39 reachable_bins=962 covered_bins=<N>
avg_cg_cov=<X>% cycles=<...> instret=<...> mispred=<...>`; `BPU_COV_CG id=CG-10` во всех
7 прогонах: `name=cg_perf coverpoints=4 crosses=2 bins=7/136 cov=11.72% samples=1`.

Детали `cg_perf` (с `BPU_COV_VERBOSE`, одинаково по форме во всех 7 логах):
`cp_workload 10%` (1/10 на прогон), `cp_mpki 16.67%` (1/6), `cp_delta_cycles 20%` (1/5),
`cp_ipc 20%` (1/5), `x_workload_delta 2%` (1/50), `x_workload_mpki 1.67%` (1/60).
По 7 прогонам задействованы: workload-бины `loops..stress` (7/10), mpki-бины 3/4/5
(25≤MPKI<50, 50≤MPKI<100, ≥100), delta-бин 0 (все Δ < −10%), ipc-бины 1/2/3
(0.7–0.9, 0.9–1.0, 0.5–0.7).

**Merged CG-10 (история):** цикл 5 `run_cov.sh` (6 on-бенчмарков + `ISA_BENCH_BASE` для 3
plain-прогонов) дал 41/136 в default 72-прогоне; `-a` добавляет `wl_stress`
(`TEST_TIMEOUT_NS=4000000`) → 44/136; отдельный BPU-off baseline дал off-only 25/136,
union с default 57/136, union с `-a` 59/136 — исторические числа (S3 integrated, 71 covdbs;
не перезапускались). Полный proposal-пакет на C31-baseline: 77/78 прогонов, 710/962, 44/136
(`/tmp/int2_cov_work_a`); Off-union с пакетом не перезапускался. Остаток CG-10: 24 out-of-scope
(`coremark`/`embench`, P06/P07), 2 structural (`cp_ipc.gt_1p0` — single-issue IPC≤1;
`cp_delta.gt_p5` — регрессия, запрещена §8.5), 51 per-workload delta/mpki cross (честно только
другим CFG/P09-sweep), 15 off-baseline и 3 stress-бина (историческое разбиение). Run-integration:
`PERF_TESTS_DIR` (default `scr1/build/perf/tests`, образы строит `run_perf.sh`), `BENCH_RUNS`,
`BENCH_STRESS`, `ISA_BENCH_BASE` в `scr1/tb/uvm/core/run_cov.sh`. Текущие логи fixed-RTL:
`/tmp/int4_cov` (101 прогон, 71 plain + 30 special, default 41/136, 709/962) и `/tmp/int4_cov_a`
(`-a`-эквивалент: 101 + `wl_stress`, 102 db, 44/136, 712/962). Исторические: `/tmp/int3_cov`
(87 прогонов) и `/tmp/int3_cov_a`; `/tmp/fixint_cov_work` (77 прогонов, 67 hex) и
`/tmp/fixint_cov_work_a` (78 прогонов, 68 hex); `/tmp/c31int_cov_work` (72 прогона),
`/tmp/int2_cov_work`/`_a`, `/tmp/cg10_patch_work`, `/tmp/cg10_on2`, `/tmp/cg10_off_uvm`.

Замечание: `BPU_COV_SUMMARY`/CG-10 монитор считают `cycles`/`instret` на 1 больше, чем
`BP_PROFILE`/`BPU_SVA_PERF` (например, loops: 30375/28228 против 30374/28227);
`mispred` совпадает. Циклы UVM и Verilator L2 совпадают с точностью до этого +1 такта;
ΔCycles в CG-10 считается от Verilator-baseline (разница <0.01%).

## 6. Воспроизводимость и регрессии

**Полный M5-прогон (signoff-команда):**

```bash
bash scr1/sim/run_perf.sh          # пересборка с нуля
bash scr1/sim/run_perf.sh -r       # reuse готовых Verilator-билдов
# опционально: -o <out_dir>, -n <workload>
```

- Сборка с нуля проверена в отдельном каталоге (`-o /tmp/perf_scratch`): PASS.
- Два прогона каждой конфигурации идентичны по всем счётчикам (PASS).
- BPU-on/off: RVFI-потоки совпадают с ISS и между собой, память 1 MiB совпадает (PASS).
- Все self-check'и PASS.
- Инструменты: Verilator 5.055 (`verilator` из PATH/локальной сборки),
  xpack `riscv-none-elf-gcc 15.2.0`, xsim 2023.2.
- **Fixed-RTL clean regression (2026-12-25):** `run_perf.sh` не перезапускался (RTL identical
  измеренному fixed RTL); числа §4 подтверждены CFG-01 row (`/tmp/int4_logs/cfg.log`). L2/ISA/
  sweep/core/coverage/X/formal — см. [`proposals/INT4.md`](proposals/INT4.md) (83/83, ISA 56/56,
  498/498 sweeps, core 101/101, **COV2 codecov 143/143** (139 default + 4 wait-state; pre-COV2 139/139 historical), xsim 101/101, X 90/90, formal; historical
  [`proposals/INT3.md`](proposals/INT3.md), [`proposals/FIXINT.md`](proposals/FIXINT.md));
  историческая L2-регрессия 28 тестов ниже — pre-C31 (28 passed) и не является текущим срезом.

**Регрессия существующих тестов** (на свежем BPU-on билде `build/perf/l2_on`,
`imem=FFFFFFFF dmem=FFFFFFFF`, без wait-state sweep):

```bash
cd scr1
ALLOW_COMMIT_MISMATCH=0 bash sim/bpu_l2/run_l2.sh -b build/perf/l2_on -t build/bpu_tests \
  -n "bpu_alias_loop bpu_bht_weak bpu_btb_alias bpu_entered_high bpu_ibtb bpu_indirect \
      bpu_midword bpu_misfetch bpu_print bpu_rand1 bpu_rand10 bpu_rand11 bpu_rand12 \
      bpu_rand2 bpu_rand3 bpu_rand4 bpu_rand5 bpu_rand6 bpu_rand7 bpu_rand8 bpu_rand9 \
      bpu_ras bpu_rvc_loop bpu_rvclo bpu_safe bpu_straddle bpu_stress bpu_trap"
# -> L2 summary: 28 passed, 0 failed
bash sim/bpu_l2/run_isa.sh -b build/perf/l2_on -t build/isa_tests
# -> ISA summary: 56 passed, 0 failed
```

Новые workload'ы лежат отдельно (`sim/tests/benchmarks/perf/`) и не входят в glob
`sim/tests/bpu/*.S`, поэтому существующие сборки/скрипты не затронуты.

## 7. Сопоставление с claims в `bpd_docs/`

| Claim (источник) | Статус в M5 | Комментарий |
|---|---|---|
| Predictor-only снижает циклы vs No-BPU на Embench: −5.38% (q2) / −6.32% (q4) ([`embench_suite.md`](embench_suite.md), [`all_measurements.md`](all_measurements.md) §0,§2) | **Не воспроизводилось** (Embench вне скоупа) | На fixed RTL наши synthetic/micro workload'ы: Δ −15.54…−31.36%, агрегат −20.67% (P01–P05) / −24.60% (+stress). Направление качественно подтверждено (predictor-on быстрее на всех), но числа не сравнимы: другой набор workload'ов, branch-heavy синтетика. |
| MPKI и branch-density по 16 Embench-бенчам ([`all_measurements.md`](all_measurements.md) §2) | **Не проверялось** | Embench-IoT не запускался (P07 out-of-scope); наши MPKI 37–115 на micro/synthetic, всегда указаны как DUT-счётчик. |
| Точность направления bimodal-2b **87.9%** на 5.03M условных веток Embench; always-NT 44.2% ([`trace_accuracy.md`](trace_accuracy.md) §2) | **Не воспроизводилось** (offline trace model/Embench не запускались) | **RM-02 offline (`bpsim`) dropped by user — вне scope; offline-модель accuracy claims не валидирует.** Accuracy/MPKI подтверждаются независимыми ISS/RVFI, BPU-off baseline и M5-измерениями (DUT-счётчики; `isa_tests.md`, этот отчёт). Наш прокси: direction accuracy 77.3% (P01–P05) / 77.7% (+stress), always-NT 29.6% / 27.5% — другой workload и другая метрика, поэтому claim не опровергнут и не подтверждён; качественно predictor сильно выше always-NT. |
| Рекомендуемая конфигурация BHT 128 / BTB 64 / RAS 4 / gshare off; доп. выигрыш BHT4096 (−2.9%) и пр. ([`recommended_config.md`](recommended_config.md), [`all_measurements.md`](all_measurements.md) §3) | **Частично проверено (M6)** | M5-снимок: только default/off. M6 `config_matrix.md`: CFG-09 (128/64/64/4) == CFG-01 на всех 7 microbenchmark (0 циклов разницы), CFG-11 (4096) также == CFG-01 на fixed RTL; sweet spot воспроизведён на microbenchmark. Исходные claims BHT4096 −2.9% и Embench-числа не воспроизводились (P09 full out-of-scope/deferred). |
| CoreMark/Dhrystone/кремний (Nexys, 30 МГц), gshare, queue=2/4 свипы ([`all_measurements.md`](all_measurements.md) §1,§3) | **Не проверялось / вне скоупа; queue 2 — M6** | CoreMark/P06 out of scope, кремний/board и backend не использовались, gshare выключен в baseline. M6: CFG-12 (queue 2) — queue-depth effect, не BPU-регрессия (см. `config_matrix.md` §3.5). |
| Целевой gate §8.5: ΔCycles ≤ +0.5% на каждом workload и положительный агрегат; детерминизм | **Подтверждено** (in-scope, fixed RTL) | Все 7 workload'ов: Δ ≤ −15.54%; агрегат −20.67% / −24.60%; два прогона идентичны; self-check и ISS lock-step PASS. |
| P08: baseline без BPU архитектурно эквивалентен BPU-on | **Подтверждено** (in-scope) | Same RTL кроме 7 enable-макросов (patch сохранён); RVFI on/off идентичны и равны ISS; память 1 MiB идентична. |

## 8. Ограничения и что осталось

- **P06 CoreMark** — out-of-scope (owner 2026-12-21; непригоден для дизайна); **P07 Embench-IoT**
  — out-of-scope/deferred; **P09 full config sweep** — out-of-scope/deferred; M6 `config_matrix.md`
  покрывает microbenchmark sweep CFG-01/02/09/10/11/12 (CFG-09==CFG-01). Никаких benchmark/
  Embench/CoreMark чисел здесь нет.
- Direction accuracy и MPKI посчитаны по DUT-счётчикам (`BP_PROFILE`/`BP_MISPRED_SPLIT`)
  и retired-трейсу ISS; offline trace-модель (`bpsim`) **dropped by user — вне scope**, её
  accuracy/MPKI не переснимались и не заявляются; accuracy claims не валидируются offline-моделью.
- В M5 измерен дефолтный BPU-on (BHT 1024/BTB 256/IBTB 64/RAS 4/Q4) и all-off baseline;
  M6 `config_matrix.md` добавляет CFG-01/02/09/10/11/12 microbenchmark sweep, 37 enable
  combos (6 directed), CFG-13 no-RVC/CFG-RAS8; gshare off; остальные размеры/полный P09
  не проверялись.
- Workload'ы небольшие (18.9k–42.9k инструкций; `bpu_stress` 302.6k), synthetic/micro;
  Δcycles не является репрезентативной оценкой для произвольного ПО. `mix` намеренно
  содержит полиморфный jump table (1025 indirect mispredicts) как стресс I-BTB.
- CG-10: один sample на прогон (`7/136` бинов, `cov=11.72%`); merged **41/136** в default
  101-прогоне (`cp_workload` 7/10, `x_delta` 9/50, `x_mpki` 12/60; `-a`-эквивалент 44/136 = 8/10,
  10/50, 13/60 → 712/962, 86.2763, 114 remaining; default 709/962/86.1011/136/117/85.84%;
  функциональные бины COVLINE/COVTOG не изменили — 0 closed/0 new);
  исторические: `171a073` 87-прогон: 41/136; `f9eeb05` 77-прогон: 41/136 (`-a` 78-прогон 44/136 → 710/962, 86.0599); off-only 25/136; off-union 59/136
  (`-a` 73 on + 8 off; historical, не перезапускался); 24 бина CoreMark/Embench out-of-scope,
  2 structural, 51 per-workload cross — другой CFG/P09; 15 off-baseline и 3 stress-бина.
  Полная закрытость CG-10 не достигалась и в M2 не требуется.
- **Статус артефактов:** fixed-RTL M5-числа — CFG-01 row (`/tmp/int4_logs/cfg.log`,
  `/tmp/int4_cfg/` on `71a681a`; ранее `/tmp/int3_logs/cfg.log`, `/tmp/fixint_logs/cfg.log`) и
  [`proposals/INT4.md`](proposals/INT4.md) §7.1, [`proposals/INT3.md`](proposals/INT3.md) §6.1,
  [`proposals/FIXINT.md`](proposals/FIXINT.md) §4; clean regression 2026-12-25; RTL unchanged in `71a681a`.
  Исторические M5-артефакты (`17910f6`, `scr1/build/perf/perf_runs.csv`,
  `src_off.patch`) — pre-fix baseline RTL (`bpd@8b25359`), см. §4a; старые проверки
  (`run_perf.sh -n loops` на `c32c8bf`, `/tmp/perf_scratch`) — historical. `run_perf.sh`
  на fixed RTL не перезапускался (RTL identical измеренному fixed RTL; CFG-01 row совпал).
- RTL baseline `scr1/src/**` и существующие тесты/скрипты не изменялись в M5; BPU-off baseline —
  build-local копия `src` с 7 закомментированными макросами (см. `build/perf/src_off.patch`).
- **Backend:** FPGA core-cluster измерен 2026-12-25 (`proposals/BACKEND.md`: Vivado 2023.2 post-route `scr1_top_axi`, Nexys4DDR 30 MHz, fixed vs pre-fix; durable Vivado/Yosys логи); **ASIC-синтез/STA/area/power с целевой PDK не выполнялся** (owner 2026-12-21: обязателен для sign-off; нет PDK/OpenSTA/SAIF); claims о кремнии/частоте не проверялись.

## 9. Вывод для M5

В in-scope части M5 на **fixed RTL baseline** (`f9eeb05` == `bpd@7781aa6`; fixes `7c15546`+
`7781aa6`) **performance gate выполнен**: предсказатель снижает циклы на всех 7 workload'ах
(Δ −15.54% … −31.36%, агрегат **−20.67%** по P01–P05 и **−24.60%** с `bpu_stress`), регрессий
> +0.5% нет, результаты детерминированы, BPU-on/off архитектурно идентичны (ISS + память),
self-check'и PASS. Числа подтверждены строкой CFG-01 clean-регрессии 2026-12-25
([`proposals/INT3.md`](proposals/INT3.md) §6.1; `/tmp/int3_logs/cfg.log`); текущий BPU-набор
на baseline `71a681a` — **83 теста** / **101 прогон**, L2 **83/83 PASS**; dmem **498/498** (6×83), imem
**498/498** (6×83; D-01 fixed; TB-only fix pipelined SIM_IRQ read); ISA **56/56**; core **101/101** →
709/962/86.1011/136/117/85.84% (functional unchanged); (`-a`-эквивалент 712/962/86.2763/CG-10 44/136/114/86.20%);
X-sweep L1 130/0 + core 90/90; formal bounded PASSED (re-run unchanged) + FORMAL4;
config matrix 52/52 (273 s; CFG-01/02/09/12 83/83, CFG-13 44/44); **COV2 codecov 143/143** (139 default + 4 wait-state; provisional; §5.3 targets proven unreachable in current scope — owner decision needed);
xsim codecov 101/101 (890 s; SCOPE 96.87/96.90/96.00/32.16%). Historical `171a073`: 69/87, L2 69/69,
414/414, core 87/87, X 76/76, 52/52 (290 s), codecov 125/125, xsim 87/87. M5 — **MET (in-scope)**; backend:
FPGA core-cluster измерен 2026-12-25 (`proposals/BACKEND.md`), ASIC sign-off open; owner-required
open items (C31 follow-up, stronger formal, coverage-closing tests/FSM-MC-DC, waivers approval;
RAS check и xsim flow выполнены 2026-12-25) остаются открытыми и не входят в M5.
**COV2 + BINS2 (HEAD `0b76537`, 2026-12-25) M5 не меняют:** RTL не изменялся (== `bpd@7781aa6`);
COV2 меняет только `run_codecov.sh` (139+4 wait → codecov 143/143, scope 97.36/97.21/94.00/83.56),
BINS2 — анализ/диагностики N-1/N-2 (`proposals/bins2_diag/`, не baseline); M5-числа и CFG-01
row не затронуты; M5 — **MET (in-scope)**.

CG-10 подключается штатными плюсаргами и сэмплирует `cg_perf` на каждом workload
(7/136 бинов на прогон; merged 41/136 в default 101-прогоне, `-a`-эквивалент 44/136, off-union 59/136
historical; `171a073` 87-прогон: те же 41/136). Claims из `bpd_docs/` по Embench/CoreMark/точности offline-модели/
рекомендованным размерам в этом релизе не перепроверялись и остаются reference targets; числа
M5 получены из реальных прогонов (fixed-RTL: CFG-01 row / `cfg.log`; historical pre-fix:
`scr1/build/perf/perf_runs.csv`).
