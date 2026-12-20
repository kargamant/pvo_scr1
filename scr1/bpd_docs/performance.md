# M5 Performance: микробенчмарки P01–P05 и baseline без BPU (P08)

> **Full integrated owner package on C31-baseline** (`integrated_c31.patch`, `INTEGRATED_C31.md`):
> RTL идентичен combined D-01+D-02 fix A (`0e5f86b` + пакет), поэтому M5-числа fixed RTL из §4a
> (`lfsr` 51598, `mix` 26049, `stress` 352611; P01–P05 −20.67%, +stress −24.60%) применимы без
> перезапуска; 62-тестовый пакет не меняет RTL. Валидированные core-UVM benchmark-числа пакета:
> `wl_lfsr` 51599, `wl_mix` 26050 (`INTEGRATED_C31.md` §3.9).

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
перепроверены на том же BPU-on билде (исторически). Текущий BPU-набор — **58 тестов**
(46 рукописных + 12 random; цикл 6 добавил `bpu_straddle_pair`, `bpu_misfetch_q4`;
C31/OI-03 интегрирован — 3 IRQ-теста `bpu_irq_soft/ext/timer`):
L2 **58/58 PASS** full-trap + memory, dmem sweep 6×58 = **348/348**, imem 6×58 = **345/348**
(57/58 тестов × 6 = 342/342; `bpu_overlap_rvi` 3/6 — D-01/OI-11; cycle-6 и C31 тесты проходят
все 6 I-side паттернов), ISA **56/56** (C31-baseline data commit `6382ef0`, HEAD
`89154fe` + `c31.patch`; RTL identical — M5-числа §4/§4a **не затронуты** и не
перезапускались); см. [`verification_report.md`](verification_report.md).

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

## 4. Результаты (P01–P05, P08, stress)

Сгенерировано `scr1/sim/run_perf.sh` (артефакты: `scr1/build/perf/perf_runs.csv`,
`perf_summary.md`, `build_info.txt`, `src_off.patch`).

| Workload | Instret | Cycles off | Cycles on | ΔCycles | IPC off | IPC on | Mispred on (dir/ind/ret) | MPKI on | Cond br | Dir acc on | always-NT acc | Cond MPKI on | Cond MPKI always-NT | ΔMPKI cond |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| loops | 28 227 | 44 250 | 30 374 | **−31.36%** | 0.638 | 0.929 | 1043 (1042/1/0) | 37.0 | 9 042 | 88.5% | 11.5% | 36.9 | 283.4 | −87.0% |
| pattern | 18 895 | 32 480 | 23 536 | **−27.54%** | 0.582 | 0.803 | 2181 (2180/1/0) | 115.4 | 8 197 | 73.4% | 17.3% | 115.4 | 358.8 | −67.8% |
| callret | 25 210 | 44 764 | 36 915 | **−17.53%** | 0.563 | 0.683 | 1223 (988/235/0) | 48.5 | 2 201 | 55.1% | 45.1% | 39.2 | 48.0 | −18.3% |
| sort | 41 904 | 73 889 | 59 508 | **−19.46%** | 0.567 | 0.704 | 1676 (1675/1/0) | 40.0 | 9 686 | 82.7% | 28.0% | 40.0 | 166.5 | −76.0% |
| lfsr | 42 876 | 61 152 | 52 091 | **−14.82%** | 0.701 | 0.823 | 2929 (2928/1/0) | 68.3 | 10 242 | 71.4% | 52.5% | 68.3 | 113.5 | −39.8% |
| mix | 19 541 | 30 842 | 26 560 | **−13.88%** | 0.634 | 0.736 | 1860 (835/1025/0) | 95.2 | 3 074 | 72.8% | 33.4% | 42.7 | 104.8 | −59.2% |
| stress | 302 577 | 482 604 | 356 361 | **−26.16%** | 0.627 | 0.849 | 18 754 (18 753/1/0) | 62.0 | 85 003 | 77.9% | 26.5% | 62.0 | 206.6 | −70.0% |
| **P01–P05 агрегат** | 176 653 | 287 377 | 228 984 | **−20.32%** | 0.615 | 0.771 | 10 912 (9648/1264/0) | 61.8 | 42 442 | 77.3% | 29.6% | 54.6 | 169.1 | −67.7% |
| **P01–P05 + stress** | 479 230 | 769 981 | 585 345 | **−23.98%** | 0.622 | 0.819 | 29 666 (28401/1265/0) | 61.9 | 127 445 | 77.7% | 27.5% | 59.3 | 192.8 | −69.3% |

Наблюдения:

- **Нет регрессий**: ΔCycles отрицателен на всех 7 workload'ах (−13.88% … −31.36%),
  что укладывается в §8.5 (≤ +0.5% на каждом + положительный агрегат).
- В `loops`/`pattern`/`sort` доминирует направление условных веток; в `callret` заметна
  indirect-компонента (235) при низкой direction accuracy (55.1%) — выигрыш идёт от
  раннего steer/RAS/BTB на вызовах/возвратах, а не от угадывания `fib` base-case ветки.
- В `mix` 1025 indirect mispredicts из 1024 итераций: jump-table цель меняется почти
  каждый раз (I-BTB 64-entry last-target), но суммарно цикл всё равно быстрее на 13.88%
  за счёт loop/BTB/BHT/call; это честная характеристика workload'а, а не ошибка модели.
- `mispred` BPU-off = 0/нет (предсказателя нет); `always-NT` колонки — эталонный прокси
  по retired-трейсу, не DUT-счётчик.

## 4a. M5 на combined fixed RTL (proposal D-01+D-02 fix A + recovery; НЕ применён)

Ниже — **перемеренные** `run_perf.sh` числа на combined fixed RTL (proposal
`scr1/bpd_docs/proposals/integrated_full.patch`, worktree `/home/toast/pvo_integrated`, HEAD
`c715c9a` + пакет; main RTL не изменён). §4 выше относится к **baseline RTL**; при принятии D-01
fix таблицы §4/claims нужно заменить этими числами. Источник: `proposals/INTEGRATED.md` §7,
логи `/tmp/int_perf*` (baseline-контроль `/tmp/int_perf_base*` воспроизвёл §4 точно).

| Workload | Cycles on baseline | Cycles on fixed RTL | Δ | Изменение |
|---|---:|---:|---:|---|
| loops | 30 374 | 30 374 | 0 | без изменений |
| pattern | 23 536 | 23 536 | 0 | без изменений |
| callret | 36 915 | 36 915 | 0 | без изменений |
| sort | 59 508 | 59 508 | 0 | без изменений |
| lfsr | 52 091 | **51 598** | −493 (−0.946%) | IPC 0.823→0.831 |
| mix | 26 560 | **26 049** | −511 (−1.924%) | IPC 0.736→0.750 |
| stress | 356 361 | **352 611** | −3 750 (−1.052%) | IPC 0.849→0.858 |
| **P01–P05 agg** | 228 984 | **227 980** | **−20.32%→−20.67%** | IPC 0.771→0.775 |
| **selected + stress** | 585 345 | **580 591** | **−23.98%→−24.60%** | IPC 0.819→0.825 |

MPKI (61.8 / 61.9) и dir accuracy (77.3% / 77.7%) не изменились; регрессий > +0.5% нет;
determinism/self-check/ISS lock-step/memory/on-off stream — PASS. D-01 contract (suppressed
high-half safe steer) слегка улучшает `lfsr`/`mix`/`stress` и не меняет остальные workload'ы.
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
# (watchdog по умолчанию 500 us = 50000 тактов < sort 59509 / lfsr 52092 / stress 356362)
# BPU-off baseline: те же образы на off-сборке с base=self; off sort/lfsr >=1200000, off stress >=5000000.
# Off core-UVM cycles = Verilator BPU-off base + 1 такт; off mispred — static-NT прокси (не 0).
```

Все 7 прогонов: `UVM_ERROR : 0`, `UVM_FATAL : 0`, `PASS: <instret> instructions`,
self-check `a0 == 0`; `BPU_COV_SUMMARY` и `BPU_COV_CG id=CG-10` напечатаны. Логи:
`scr1/build/perf/uvm_cg10/<workload>.log`.

| Workload | `BPU_WORKLOAD` | `BPU_BASE_CYCLES` | UVM cycles | UVM instret | UVM mispred | `BPU_COV_CG id=CG-10` | `BPU_COV_SUMMARY` (covered_bins / avg_cg_cov, cycles/instret/mispred) |
|---|---|---:|---:|---:|---:|---|---|
| loops | `loops` | 44 250 | 30 375 | 28 228 | 1 043 | `bins=7/136 cov=11.72% samples=1` | `covered_bins=357 avg_cg_cov=50.05% cycles=30375 instret=28228 mispred=1043` |
| pattern | `pattern` | 32 480 | 23 537 | 18 896 | 2 181 | 〃 | `covered_bins=356 avg_cg_cov=50.13% cycles=23537 instret=18896 mispred=2181` |
| callret | `callret` | 44 764 | 36 916 | 25 211 | 1 223 | 〃 | `covered_bins=443 avg_cg_cov=56.99% cycles=36916 instret=25211 mispred=1223` |
| sort | `sort` | 73 889 | 59 509 | 41 905 | 1 676 | 〃 | `covered_bins=367 avg_cg_cov=50.54% cycles=59509 instret=41905 mispred=1676` |
| lfsr | `lfsr` | 61 152 | 52 092 | 42 877 | 2 929 | 〃 | `covered_bins=413 avg_cg_cov=53.79% cycles=52092 instret=42877 mispred=2929` |
| mix | `mix` | 30 842 | 26 561 | 19 542 | 1 860 | 〃 | `covered_bins=430 avg_cg_cov=54.97% cycles=26561 instret=19542 mispred=1860` |
| stress | `stress` | 482 604 | 356 362 | 302 578 | 18 754 | 〃 | `covered_bins=419 avg_cg_cov=54.15% cycles=356362 instret=302578 mispred=18754` |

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

**Merged CG-10 (coverage closure, цикл 5; `run_cov.sh`):** 6 on-бенчмарков (`wl_loops`,
`wl_pattern`, `wl_callret`, `wl_sort`, `wl_lfsr`, `wl_mix`) с реальными `BPU_BASE_CYCLES` из §4
+ `ISA_BENCH_BASE` для 3 plain-прогонов (`bpu_rvc_loop` 48107, `bpu_alias_loop` 354,
`bpu_misfetch` 121 — plain-прогон заменяется тем же с base, без роста числа записей) дают в
default **72-прогоне** **CG-10 41/136** (`cp_workload` **7/10** — isa + 6 бенчмарков без stress;
`cp_mpki` 6/6, `cp_delta_cycles` 3/5, `cp_ipc` 4/5, `x_workload_delta` **9/50**,
`x_workload_mpki` **12/60**; 7+6+3+4+9+12=41). Новые 2 теста цикла 6 — plain-прогоны с
`workload=isa`, CG-10 бинов не добавляют (41/136 без изменений). `-a` добавляет `wl_stress`
(`TEST_TIMEOUT_NS=4000000`, **73 прогона / 64 hex** на C31-baseline; baseline `-a` **не перезапускался** — ожидаемо) → **44/136**
(`cp_workload` 8/10, `x_workload_delta` 10/50, `x_workload_mpki` 13/60). **Full package на C31-baseline, `-a`:**
**78/78 PASS**, 68 hex, `wl_stress` 352612, **CG-10 44/136**, merged **710/962 = 73.80%**, Score
**86.0599**, remaining **114**, adjusted **86.17%** (`/tmp/int2_cov_a.log`, `INTEGRATED_C31.md`). Отдельный BPU-off
baseline (циклы 4–5; не перезапускался в цикле 6): 8 off-covdbs (7 off-бенчмарков +
1 off-default) дают **off-only 25/136**; **union с default 72 on + 8 off = 57/136**;
**union с `-a` 73 on + 8 off = 59/136** (S3 integrated, 71 covdbs, базовая линия до
циклов 4–5; не смешивается с default all-on).
Остаток CG-10: 24 out-of-scope (`coremark`/`embench`, P06/P07), 2 structural (`cp_ipc.gt_1p0`
— single-issue IPC≤1; `cp_delta.gt_p5` — регрессия, запрещена §8.5), 51 per-workload
delta/mpki cross (честно только другим CFG/P09-sweep), 15 off-baseline и 3 stress-бина.
Run-integration: `PERF_TESTS_DIR` (default `scr1/build/perf/tests`, образы строит `run_perf.sh`),
`BENCH_RUNS`, `BENCH_STRESS`, `ISA_BENCH_BASE` в `scr1/tb/uvm/core/run_cov.sh`. Логи/ковдбы:
`/tmp/cg10_patch_work` (63-прогон с `-a`), `/tmp/cg10_on2`, `/tmp/cg10_off_uvm`; исторический
отчёт цикла 5 — `/tmp/cov_final2_work` (67 прогонов); текущий цикл 6 —
`/tmp/c31int_cov_work` (C31-baseline 72 прогона, `PERF_TESTS_DIR=/tmp/cg10_perf`; log `/tmp/c31int_cov.log`; 63 уникальных hex = 57 BPU non-stress + 6 benchmark); baseline `-a` (73) и off-union не перезапускались — числа 44/136 и 59/136 исторические/ожидаемые без изменений (CG-10 бины те же). **Full package:** `/tmp/int2_cov_work` (77 прогонов, 67 hex, default 41/136, 707/962) и `/tmp/int2_cov_work_a` (`-a` 78 прогонов, 68 hex, **44/136**, 710/962); off-union с пакетом не перезапускался.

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
| Predictor-only снижает циклы vs No-BPU на Embench: −5.38% (q2) / −6.32% (q4) ([`embench_suite.md`](embench_suite.md), [`all_measurements.md`](all_measurements.md) §0,§2) | **Не воспроизводилось** (Embench вне скоупа) | На наших synthetic/micro workload'ах Δ −13.88…−31.36%, агрегат −20.32% (P01–P05) / −23.98% (+stress). Направление качественно подтверждено (predictor-on быстрее на всех), но числа не сравнимы: другой набор workload'ов, branch-heavy синтетика. |
| MPKI и branch-density по 16 Embench-бенчам ([`all_measurements.md`](all_measurements.md) §2) | **Не проверялось** | Embench-IoT не запускался (P07 deferred); наши MPKI 37–115 на micro/synthetic, всегда указаны как DUT-счётчик. |
| Точность направления bimodal-2b **87.9%** на 5.03M условных веток Embench; always-NT 44.2% ([`trace_accuracy.md`](trace_accuracy.md) §2) | **Не воспроизводилось** (offline trace model/Embench не запускались) | **RM-02 offline (`bpsim`) dropped by user — вне scope; offline-модель accuracy claims не валидирует.** Accuracy/MPKI подтверждаются независимыми ISS/RVFI, BPU-off baseline и M5-измерениями (DUT-счётчики; `isa_tests.md`, этот отчёт). Наш прокси: direction accuracy 77.3% (P01–P05) / 77.7% (+stress), always-NT 29.6% / 27.5% — другой workload и другая метрика, поэтому claim не опровергнут и не подтверждён; качественно predictor сильно выше always-NT. |
| Рекомендуемая конфигурация BHT 128 / BTB 64 / RAS 4 / gshare off; доп. выигрыш BHT4096 (−2.9%) и пр. ([`recommended_config.md`](recommended_config.md), [`all_measurements.md`](all_measurements.md) §3) | **Частично проверено (M6)** | M5-снимок: только default/off. M6 `config_matrix.md`: CFG-09 (128/64/64/4) == CFG-01 на всех 7 microbenchmark (0 циклов разницы), CFG-11 (4096) также == CFG-01; sweet spot воспроизведён на microbenchmark. Исходные claims BHT4096 −2.9% и Embench-числа не воспроизводились (P09 full deferred). |
| CoreMark/Dhrystone/кремний (Nexys, 30 МГц), gshare, queue=2/4 свипы ([`all_measurements.md`](all_measurements.md) §1,§3) | **Не проверялось / вне скоупа; queue 2 — M6** | CoreMark out of scope (A-10), кремний/board не использовался, gshare выключен в baseline. M6: CFG-12 (queue 2) — queue-depth effect, не BPU-регрессия (см. `config_matrix.md` §3.5). |
| Целевой gate §8.5: ΔCycles ≤ +0.5% на каждом workload и положительный агрегат; детерминизм | **Подтверждено** (in-scope) | Все 7 workload'ов: Δ ≤ −13.88%; агрегат > 0; два прогона идентичны; self-check и ISS lock-step PASS. |
| P08: baseline без BPU архитектурно эквивалентен BPU-on | **Подтверждено** (in-scope) | Same RTL кроме 7 enable-макросов (patch сохранён); RVFI on/off идентичны и равны ISS; память 1 MiB идентична. |

## 8. Ограничения и что осталось

- **P06 CoreMark** — out of scope (непригоден для дизайна); **P07 Embench-IoT** — deferred;
  **P09 full config sweep** — deferred; M6 `config_matrix.md` добавляет microbenchmark sweep
  CFG-01/02/09/10/11/12 (CFG-09==CFG-01). Никаких benchmark/Embench/CoreMark чисел здесь нет.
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
  72-прогоне (`cp_workload` 7/10, `x_delta` 9/50, `x_mpki` 12/60; `-a` 44/136 = 8/10,
  10/50, 13/60); off-only 25/136; off-union 59/136 (`-a` 73 on + 8 off; default 72 on + 8 off =
  57/136); 24 бина CoreMark/Embench
  out-of-scope, 2 structural, 51 per-workload cross — другой CFG/P09; 15 off-baseline и 3
  stress-бина. Полная закрытость CG-10 не достигалась и в M2 не требуется.
- M5-артефакты закоммичены в `17910f6`; L2-числа не зависят от `tb/uvm/**`. UVM-билд для
  CG-10 использовал состояние `tb_top.sv`/`bp_cov_pkg.sv`, которое теперь закоммичено в
  `484eee4`; `MID_RESET_AT_CYCLE` не включался. Чистый повтор `run_perf.sh -n loops` на
  `c32c8bf` (reviewer-5) совпал с таблицей (on 30374/28227/1043, off 44250, Δ −31.36%);
  сборка с нуля в `/tmp/perf_scratch` дала идентичные числа.
- RTL baseline `scr1/src/**` и существующие тесты/скрипты не изменялись; BPU-off baseline —
  build-local копия `src` с 7 закомментированными макросами (см. `build/perf/src_off.patch`).

## 9. Вывод для M5

В in-scope части M5 (P01–P05, P08, synthetic `bpu_stress`) **performance gate выполнен**:
предсказатель снижает циклы на всех 7 workload'ах (Δ −13.88% … −31.36%, агрегат −20.32%
по P01–P05 и −23.98% с `bpu_stress`), регрессий > +0.5% нет, результаты детерминированы,
BPU-on/off архитектурно идентичны (ISS + память), self-check'и PASS; на момент M5
существующие 41 BPU L2 и 56 ISA тестов PASS (исторически). Текущий BPU-набор — **58 тестов**
(46 рукописных + 12 random), L2 **58/58 PASS**; dmem **348/348** (6×58), imem **345/348**
(6×58; `bpu_overlap_rvi` 3/6 — D-01/OI-11; 57/58 ×6 = 342/342; новые тесты проходят все 6);
ISA **56/56**.
CG-10 подключается штатными плюсаргами и сэмплирует `cg_perf` на каждом workload
(7/136 бинов на прогон; merged 41/136 в default 72-прогоне, `-a` 44/136, off-union 59/136 = `-a` 73 on + 8 off, off-only 25/136, default 72 on + 8 off = 57/136). Claims из
`bpd_docs/` по Embench/CoreMark/точности offline-модели/рекомендованным размерам в этом
релизе не перепроверялись и остаются reference targets; числа M5 получены только из
реальных прогонов, зафиксированных в `scr1/build/perf/perf_runs.csv`.
