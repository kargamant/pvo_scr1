# SCR1 Branch Prediction Unit — Verification Report (M7)

| | |
|---|---|
| **Document ID** | `SCR1-BPU-VR-001` |
| **Plan** | [`verification_plan.md`](verification_plan.md) Rev. 1.1 (change order CO-01) |
| **Design baseline** | `bpd@8b25359` (BTFN/BHT/BTB/IBTB/RAS + IFU/EXU integration) |
| **Verification commit** | `2a91266` — данные/изменения циклов 4–5 (4 directed-теста CG-06, `bpu_overlap_rvi`, model fix `f2_high`, `PERF_TESTS_DIR`/`BENCH_RUNS` в `run_cov.sh`, 67-прогон и синхронизация доков); RTL `scr1/src/**` не изменён (`git diff 8b25359 -- scr1/src` пуст) |
| **Result commits** | L2/ISA `484eee4`; coverage round1 `84a2577`; M5 `17910f6`/`4d5a0a1`; config/codecov `84a2577`/`c32c8bf`; M6 fixes `45a8d88`; formal retriage `fd739c4`; M7 report `eddb118`; CG-09 `a5a8128`; formal EXU `e733db5`; coverage round2/A-035 `0e6c52c`; formal sync `b15de4d`; M6 48-test re-run `9232b25`; I-side TB fix/A-028 `1d5d84d`; C29/CFG-14 X-sweep `914889b`; reviewer-9 fixes `2e8b8ff`; цикл 4/5 coverage closure `2a91266` (RTL identical во всех) |
| **Date / Status** | 2026-12-18 / **NOT READY FOR SIGN-OFF** |
| **Prepared by** | Verification lead, SCR1 BPU |

> **Verdict: NOT READY FOR SIGN-OFF.** Подтверждённых RTL-дефектов target baseline нет, ядро
> функционально проверено (53/53 L2 full-trap, 56/56 ISA, dmem 318/318 + imem 288/288 (+24/24 subset) sweep, 36/36 SVA без
> отказов), но M2 (coverage/waivers), M4 (formal), M6 (code coverage/CG-09) и M7 (CO-01)
> открыты; M3/M5 закрыты не полностью. Отчёт **не является sign-off**.

---

## 1. Executive summary

| Область | Фактический результат | Статус |
|---|---|---|
| L1 leaf env | `bp_smoke` 2 568 / `bp_sva_directed` 2 967 проверок, 0 mismatches; B02–B04, B07, B09, B11 PASS; B12 1M — **12 355 091** проверка, 0 mismatches, 184 с | MET |
| L2 BPU | **53/53 PASS** full-trap (`FULL_TRAPS=1`), **53/53** memory images (1 MiB); 41 рукописных + 12 random | MET |
| ISA (T-C26) | **56/56 PASS**, 14 592 инструкции, 68 trap-записей, 0 mismatches, 56/56 memory | MET |
| Wait-state sweep (T-C27) | **dmem 318/318** (6×53) + **imem 288/288** (6×48 на 48-наборе) + **imem 24/24** (6×4 новых теста цикла 4), full-trap + memory; I-side TB `imem_hready` fix; A-028 hold-ветка exercised | MET |
| Functional coverage | **704/962 = 73.18%** бинов (67 прогонов), xcrg Score 85.799; adjusted 704/824 = **85.4%**; **138 proposed waiver (не одобрены) + 120 remaining** | **OPEN** |
| SVA (L3) | 36/36 ID, **0 failures** в обязательных прогонах; A-016 hits=1; **A-028 hold-ветка exercised** (I-side wait; `req_no_ack>0`: `bpu_safe`=473, `bpu_ras`=136/124, `IMEM_STALL=1`=14604; fails=0; свойство исправлено: next-cycle redirect/stop легален); **A-035 directed gap закрыт** (`bpu_rvclo_odd`, `unaligned=1`) | MET (cover fallback) |
| Formal (M4) | FV-001..006/013 **PROVEN unbounded** (малые конфигурации); FV-012 partial; IFU FV-007/008/009(IFU)/011/014 **bounded PASS depth 6..10** (covers 13/13 depth 10); **FV-010 bounded PASS** (EXU harness depth 4/5, covers 29/29, 5/5 mutations; не unbounded) + EXU-side FV-009/F-018/F-019; default sizes/4-state/FV-016 target-mismatch open | **OPEN** |
| Performance (M5) | P01–P05 Δcycles **−20.32%**, +stress **−23.98%**; IPC 0.615→0.771; MPKI 61.8; dir accuracy 77.3% vs 29.6% always-NT; 7/7 быстрее; P08 идентичен | MET (in-scope) |
| Config matrix (M6) | **52/52 build+smoke PASS** (48-тестовый набор, re-run `9232b25`); CFG-01/02/09/12 48/48, CFG-13 24/24 RVC-free, прочие 10/10, 37 комбинаций 6/6; CFG-09 == CFG-01 | MET (оговорки) |
| CG-09 / code coverage | CG-09 **31/34** config-matrix merged (13 core-UVM конфигов; 3 structural cross — proposed waivers, не одобрены; default 67-run 12/34); 104/104 L2 (48 BPU на момент re-run `9232b25` + 56 ISA; после циклов 4–5 набор 53 теста, codecov не перезапускался); BPU line 95.35 / branch 95.12 / expr 92.45 / toggle **49.10**; IFU 94.57/93.79/90.35/74.51; EXU 91.21/88.00/79.43/76.39; BPU+IFU+EXU 93.36/91.96/85.97/64.34; FSM и MC/DC не измерены | **OPEN** |
| Дефекты RTL | Подтверждённых дефектов target baseline **нет** (§5.2) | — |

**Что не закрыто и почему.** (1) **M2:** 138 proposed waiver не одобрены (нужен approval lead +
design owner, §5.5/§12.3), 120 достижимых бинов не закрыты (default 67-прогон; 3 structural
CG-09 cross + 2 CG-06 q0 head-redirect + 3 CG-04 model-audit W1/W2 + 1 valid `rvi×p0×rvclo_low`
перенесены в proposed waivers; 5-бин обоснование `x_rvc_pc1_class` отозвано — см. `bp_coverage.md`;
config-matrix CG-09 merged 31/34); M2-цель ≥95% по CG-01..07/09/11..13 не достигнута только по
CG-09 default-run (CG-01/05/07/11/13 — 100% при waivers; CG-12 — 13/13=100% без waivers;
CG-02 100% (77/77), CG-03 100% (122/122), **CG-04 95.5% (64/67), CG-06 97.9% (95/97)** — при
waivers; CG-08 97.3% вне M2; CG-09 38.7% default-run / 91.2% config-matrix merged (31/34;
31/31 = 100% при 3 structural proposed waivers, не одобрены)).
(2) **M4:** FV-010 реализован как **bounded PASS** (EXU harness, BMC depth 4/5; covers 29/29;
5/5 мутаций; k-induction не индуктивен — не unbounded); EXU-сторона FV-009/F-018/F-019 —
bounded. Остаются: default BHT 1024/BTB 256/IBTB 64 не доказаны (таймауты z3); IFU только
bounded depth 10; FV-016 target-mismatch direct-BTB и IRQ/retire-нюанс (наблюдения F-019);
FV-014 safe-class; 4-state X; утверждение assumptions A-env-1..7/A-exu-1..5 и unbounded/обоснование bound. (3) **M6:** CG-09 config-matrix merged 31/34
(3 structural proposed waivers, не одобрены; default-run 12/34); code-coverage targets
§5.3 не met (toggle 49.10%, IFU/EXU ниже целей, FSM не измерен — Verilator internal error,
MC/DC не измерен); waiver/exclusion-файл не утверждён; CFG-14 выполнен в 4-state xsim
(`run_x4.sh`, 54/54, 47/48 тестов, `bpu_stress` исключён) — формальный 4-state остаётся
открыт; CFG-15 — 6 directed на комбинацию; P09 full deferred; CFG-12 queue 2 — waiver не одобрен;
codecov 104/104 относится к 48-тестовому BPU-срезу (сейчас 53 теста; не перезапускался).
(4) **M3:** C29/CFG-14/TP-057 закрыты на уровне 4-state симуляции (`run_x4.sh`; 1 399 905
X-проверка, xfail=0), I-side wait-state и A-028 закрыты (TB `imem_hready` fix; L2 dmem 318/318 +
imem 288/288 (+24/24 subset); `req_no_ack>0`), A-035 directed gap снят; остаются C31 (interrupts, OI-03, P2),
B10 (trace replay, P2), формальный 4-state (FV-012) и RAS flush — A-05/OI-09.
(5) **M5:** claims `bpd_docs/` (Embench −5.38/−6.32%, 87.9%, BHT4096 −2.9%, CoreMark/кремний)
**не воспроизводились и не подтверждены**; P06/P07 out/deferred; P09 full deferred; CG-10
41/136 в default 67-прогоне (`-a` stress → 44/136; off-union 59/136 = `-a` 68 on + 8 off, off-only 25/136, default 67 on + 8 off = 57/136; 24 бина
CoreMark/Embench out-of-scope, 51 per-workload cross — другой CFG/P09).
(6) **M7:** CO-01 owner sign-off pending; отчёт/checklist подготовлены и закоммичены
(`eddb118`, синхронизация `b15de4d`); независимый reviewer-7 подтвердил технические
результаты, его замечания по stale-докам/гейту обработаны; финальный clean-tree
regression на release commit и ревью/sign-off владельцем не выполнялись.

---

## 2. Scope, baseline, reference models

### 2.1 Scope

**In scope:** закоммиченный `bpd@8b25359` — BTFN, BHT, BTB, IBTB, RAS, steer-классы
`safe`/`rvc_low`/`rvi_unaligned`, head-предсказание, redirect priority и интеграция в
`scr1_pipe_ifu`/`scr1_pipe_exu`; план Rev. 1.1. **CO-01** (§0.2.1): L1 — grey-box unit-окружение
пяти листовых блоков; интегрированная логика (очередь, steer, head, redirect) проверяется core
predictor harness на реальном IFU/EXU; функции, матрица и exit criteria не менялись.
**Уровни:** L1 (`tb/uvm/bp`), L2 lock-step (`sim/bpu_l2`) + core UVM (`tb/uvm/core`), L3 SVA,
L4 formal, L5 performance, L6 config.

**Out of scope:** синтез/STA/area/power; кремний/плата; CoreMark и Embench (A-10/OI-01);
прерывания (OI-03, P2); `SCR1_NO_DEC_STAGE`/F18 (A-02/OI-02, CFG-16); gshare (A-09);
полная формальная проверка RV32IMC; B10 trace replay (P2); P06/P07; полный P09.

### 2.2 Baseline and hygiene

- `git diff 8b25359 -- scr1/src` на `914889b`/`5312897` пуст; RTL не изменялся. Build-local копии RTL —
  только BPU-off baseline (`src_off`, 7 enable-макросов, diff сохранён) и config matrix (патч
  только `scr1_arch_description.svh`); репозиторный RTL не тронут.
- Существующие тесты/скрипты/доки не переписывались; новые артефакты — отдельные файлы. Автор
  один, соавторов нет.
- На момент финальной синхронизации рабочее дерево чистое; отчёт/checklist закоммичены
  (`eddb118`, `b15de4d`, `d7f4411`; финальная правка — следующим коммитом). RTL/тесты/
  скрипты не затронуты; release commit и clean-tree прогон — условие (f) §7.4.
- Результаты собраны на разных коммитах при неизменном RTL; привязка — `verification_commit.txt`,
  `cfg_manifest.txt`, логи. Однокоммитный регресс на release tree ещё не выполнялся.

### 2.3 Reference models and checkers

| ID | Модель / checker | Назначение и независимость |
|---|---|---|
| RM-01 | SV predictor reference model (`bp_ref_pkg.sv`) | L1: per-cycle outputs/state + end-of-test table compare; core harness: BHT/BTB/IBTB/RAS, head, steer/redirect; написана по плану/спецификации, не по RTL; события обучения/RAS выводятся независимо |
| RM-02 | Offline trace model (`bpsim`-класс) | accuracy/MPKI, cross-check RM-01; **в релизе не перезапускалась**, RM-01↔RM-02 (TP-064) не выполнялся |
| RM-03 | Независимая ISA-модель (ISS, `rv32_iss.c`, DPI + standalone) | L2: retire stream (pc, pc_next, rd, wdata, trap) + memory; full-trap CSR/trap extension; negative controls компарaтора — 12/12 (§4.3) |
| RM-04 | BPU-off baseline (build-local, 7 макросов) | Δcycles/MPKI; RVFI on/off байт-идентичны и равны ISS, memory идентичен |
| RM-05 | Formal leaf models (`fv_bht/btb/ibtb/ras.sv`) | FPV-эквивалентность/инварианты; написаны заново; 39/39 covers, 4/4 мутации; 2-state |
| — | SVA (`bp_assertions.sv`, `bp_core_assertions.sv`) | intent-проверки (протокол/приоритеты/инварианты), не дублируют RM; 36 ID |

**Валидация моделей (BPU-RISK-01/TP-064):** formal leaf-модели — 4/4 мутации + covers; L2
компаратор — 12 negative controls ([`isa_tests.md`](isa_tests.md)); SVA — 3 ручные мутации RTL в
`/tmp` пойманы, но не заскриптованы. Мутация самой RM-01 против scoreboard и cross-model
RM-01↔RM-02 **не документированы** — открытый пункт (условие (g)).

---

## 3. Verification environment

| Компонент | Где | Назначение | Ключевые команды / артефакты |
|---|---|---|---|
| L1 leaf env | `tb/uvm/bp/` | 5 листовых DUT-блоков, RM-01, per-cycle + table compare, leaf SVA A-001..011/019/031/032, directed B02–B04/B07/B09, random B11/B12 | `./scr1/tb/uvm/bp/run.sh build`; `run UVM_TESTNAME=bp_smoke`; [`environment.md`](../tb/uvm/bp/docs/environment.md), [`bp_tests.md`](../tb/uvm/bp/docs/tb/bp_tests.md) |
| Core predictor harness (CO-01) | `tb/uvm/core/` + `pred_if.sv` + `bp_pred_pkg.sv` | observation-only пробы; RM-01 от retire/head; проверка запросов/head/steer/redirect; сэмплер CG-01..07,09,11..13 | [`bp_pred_harness.md`](../tb/uvm/bp/docs/tb/bp_pred_harness.md), [`bp_coverage.md`](../tb/uvm/bp/docs/tb/bp_coverage.md) |
| Core UVM | `tb/uvm/core/` | полное ядро, DPI-ISS `sb_l2`, preload/`prog_if`; хуки `MID_RESET`, `DMEM_STALL`, `SB_ALLOW_DUT_TRAP` | `./scr1/tb/uvm/core/run.sh build`; `run <hex> PRELOAD`; [`scripts.md`](../tb/uvm/bp/docs/tb/scripts.md) |
| L2 lock-step | `sim/bpu_l2/` | Verilator TB + RVFI tap + standalone ISS; strict full-trap compare, 1 MiB memory, TB PASS, commit check | `./scr1/sim/bpu_l2/build_l2.sh`; `./scr1/sim/bpu_l2/run_l2.sh` |
| ISA + sweep | `sim/bpu_l2/run_isa.sh`, `run_l2_sweep.sh`, `sim/build_isa_tests.sh` | 56 ISA full-trap; 6 dmem × 48 = 288 | [`isa_tests.md`](isa_tests.md) |
| SVA (L3) | `bp_assertions.sv`, `bp_core_assertions.sv` | 36 ID, cover/procedural счётчики, `BPU_SVA_SUMMARY` | [`assertions.md`](../tb/uvm/bp/docs/assertions.md) |
| Formal (L4) | `bpd_docs/formal/` | Yosys 0.71 + z3 5.4.1; miters BHT/BTB/IBTB/RAS/IFU; 2-state | [`formal/README.md`](formal/README.md), [`formal/REPORT.md`](formal/REPORT.md); `./run_formal.sh`, `./run_integration.sh` |
| Coverage model/merge | `bp_cov_pkg.sv`, `core/run_cov.sh`, xcrg | 13 CG / 84 CP / 39 cross / 962 бина; событийное сэмплирование; bin-таблица отдельно от Score | `./scr1/tb/uvm/core/run_cov.sh -o /tmp/uvm_cov -w /tmp/cov_work`; [`bp_coverage.md`](../tb/uvm/bp/docs/tb/bp_coverage.md) |
| Config matrix | `sim/run_cfg.sh`, `sim/run_cfg_cg09.sh` | 52 конфигурации: build-local патч, strict L2, micro sweep; CG-09 core UVM/xsim (13 конфигов: all-on + off CFG-02..08, merged 31/34) | [`config_matrix.md`](config_matrix.md); `bash scr1/sim/run_cfg.sh -p 4 -j 5` (prerequisite: один раз `run_perf.sh`); `bash scr1/sim/run_cfg_cg09.sh -p 3` |
| Performance | `sim/run_perf.sh`, `sim/tests/benchmarks/perf/` | P01–P05, lfsr, `bpu_stress`; BPU-on/off; self-check, ISS, memory, determinism | [`performance.md`](performance.md); `bash scr1/sim/run_perf.sh` |
| Code coverage | `sim/run_codecov.sh`, `codecov_report.py`, `scr1_ahb_wrapper_cov.c` | Verilator 5.055 line/branch/expr/toggle на 104 L2 (48 BPU + 56 ISA; re-run `9232b25`) | [`code_coverage.md`](code_coverage.md); `bash scr1/sim/run_codecov.sh --with-isa` |

**Инструменты:** xsim 2023.2 (UVM/SVA/SFC/xcrg; `--relax` для baseline IFU, RTL не менялся);
Verilator 5.055 (L2/perf/config/codecov; 2-state, не эталон SVA/SFC); formal — Yosys 0.71
(WASI), z3 5.4.1, `yosys-smtbmc`, без `sby`; xpack `riscv-none-elf-gcc` 15.2.0. Ограничения
инструментов — §9.6.

---

## 4. Results by milestone and area

### 4.1 M1 — environment readiness and L1 leaf blocks (MET)

- L1 `bp_smoke` (B01): PASS, 2 568 проверок, 0 mismatches, SVA failures=0; `bp_sva_directed`:
  PASS, 2 967 проверок, 0 mismatches ([`assertions.md`](../tb/uvm/bp/docs/assertions.md)).
- L1 directed B02–B04, B07, B09 (`bp_loop_directed`, `bp_pattern_directed`,
  `bp_callret_directed`, `bp_alias_directed`, `bp_reset_directed`): PASS, SVA failures=0; B07
  расширен до 4-way BTB-алиасинга ([`test_conditions.md`](../tb/uvm/bp/docs/test_conditions.md)).
- L1 random B11 (`bp_random_test`): SEED=1..4 × 1000 циклов, PASS; B12 (`bp_stress_test`): 20k —
  249 507 проверок; **1M (SEED=7): PASS, 12 355 091 проверка, 0 mismatches, 184 с**.
- Core predictor harness: 0 mismatches, SVA failures=0; RM-01 сверяет BHT/BTB/IBTB/RAS, head,
  steer, redirect. L1-скелет `cg_bp_ops` не входит в M2-модель (по CO-01 13 CG сэмплируются
  core monitor).

### 4.2 M2 — functional coverage and SVA (OPEN)

#### 4.2.1 Merged functional coverage (67 прогонов)

Источник: `/tmp/cov_final2_work/` (67-прогон циклов 4–5: `report/cov_summary.txt`,
`report/xcrg_func_cov_report.txt`, `tests.list`, `logs/`; в репо-каноне — `scr1/build/uvm_cov/...`);
7 тестов цикла 2 и late-reset hook — `0e6c52c`; I-side wait TB fix и 2 спецпрогона — `1d5d84d`;
4 теста цикла 4 (`bpu_redirect_occ`, `bpu_trap_q0`, `bpu_trap_q4`, `bpu_misfetch_occ`),
`bpu_overlap_rvi`, model fix `f2_high`, `PERF_TESTS_DIR`/`BENCH_RUNS` и 67-прогон выполнены на
дереве, закоммиченном в `2a91266` (`67/67 PASS`, `704/962`, score `85.799`; RTL идентичен
`2e8b8ff`/`9232b25`/`bpd@8b25359`; build marker `2e8b8ff`, т.к. коммит сделан после прогона);
детали и обоснования — [`bp_coverage.md`](../tb/uvm/bp/docs/tb/bp_coverage.md).

`Coverage Score` xcrg — среднее по CP/cross, **не доля бинов**; гейт — по бинам
(Expected/Covered) и waivers. Raw = **704/962 = 73.18%**; Score **85.799** (65.28→85.799);
adjusted = covered/(total−waived) = **704/824 = 85.4%** (**138 proposed waivers**:
130 цикла 1 — включая 1 валидный `x_rvc_pc1_class` после пересмотра, прежнее 5-бин обоснование
отозвано; 3 цикла 2; 2 цикла 4 CG-06 `(pred_head_taken,steer_misfetch)×q0`; 3 цикла 5:
CG-04 W1 `imem_wait×yes` + W2 `{rviun_straddle,rvclo_low}×misfetch` (2)); remaining 186→159→120).
**Цикл 2:** +7 directed-тестов и late-reset хук `+LATE_RESET_AT_END`; закрыто 18 бинов.
**Цикл 3:** I-side wait (+2 спецпрогона, +6 бинов). **Цикл 4:** 4 directed-теста закрыли
7 бинов CG-06 `x_reason_occ` (`exu_indirect×q4`, `trap×q0`, `trap×q4`, `flush×q1`, `flush×q3`,
`steer_misfetch×{q2,q3}`); +2 proposed waiver; 56→60 прогонов, 48→52 теста. **Цикл 5:**
+`bpu_overlap_rvi` (53 теста = 41 рукописный + 12 random), 60→67 прогонов (6 on-бенчмарков
`wl_loops..wl_mix` + реальные base для 3 plain-прогонов), 666→704 бинов: CG-02 +3 (model fix
`f2_high = head_pc[1]`; 74→77/92, remaining 0), CG-03 +3 (`bpu_overlap_rvi`;
119→122/181, remaining 0), CG-04 +1 (`bpu_overlap_rvi`: `rvi×p1×btb_safe`; 63→64/74),
CG-06 +7 (цикл 4), CG-10 +24 (17→41/136; `-a` stress → 44/136; off-union 59/136 = `-a` 68 on + 8 off; off-only 25/136; default 67 on + 8 off = 57/136).
Итог: 137→138 proposed waivers, remaining 159→120.

| CG | Covered/Total (bin%) | Score base→итог | Waivers* | Reach. | Rem. | Adjusted | M2-цель ≥95% |
|---|---|---:|---:|---:|---:|---:|---|
| 01 `cg_pred_fetch` | 63/68 (92.6%) | 91.87→94.39 | 5 | 63 | 0 | **63/63 = 100%** | при 5 waivers |
| 02 `cg_head_predict` | 77/92 (83.7%) | 82.60→91.35 | 15 | 77 | 0 | **77/77 = 100%** | ≥95% при 15 waivers |
| 03 `cg_resolve_train` | 122/181 (67.4%) | 82.96→86.42 | 59 | 122 | 0 | **122/122 = 100%** | ≥95% при 59 waivers |
| 04 `cg_steer` | 64/74 (86.5%) | 90.03→93.45 | 7 | 67 | 3 | 64/67 = **95.5%** | ≥95% при 7 waivers |
| 05 `cg_ras` | 92/100 (92.0%) | 71.52→90.45 | 8 | 92 | 0 | **92/92 = 100%** | ≥95% при 8 waivers |
| 06 `cg_redirect` | 95/122 (77.9%) | 80.08→89.09 | 25 | 97 | 2 | 95/97 = **97.9%** | ≥95% при 25 waivers |
| 07 `cg_alias` | 34/40 (85.0%) | 63.39→94.64 | 6 | 34 | 0 | **34/34 = 100%** | ≥95% при 6 waivers |
| 08 `cg_ifu_if` | 36/39 (92.3%) | 82.50→94.17 | 2 | 37 | 1 | 36/37 = **97.3%** | вне M2 (M3) |
| 09 `cg_config` | 12/34 (35.3%) | 38.89→38.89 | 3 | 31 | 19 | 12/31 = **38.7%** (default-run; M6 config-matrix merged **31/34** = 91.2%, adjusted 31/31 = 100% при 3 waivers) | нет (default-run); 100% при 3 waivers в matrix |
| 10 `cg_perf` | 41/136 (30.1%) | 26.94→58.00 | 0 | 136 | 95 | 41/136 = **30.1%** (`-a` 44/136; off-union 59/136 = `-a` 68 on + 8 off; off-only 25/136; default 67 on + 8 off = 57/136) | вне M2 (M5) |
| 11 `cg_reset_init` | 20/25 (80.0%) | 40.74→88.89 | 5 | 20 | 0 | **20/20 = 100%** | ≥95% при 5 waivers |
| 12 `cg_err_neg` | 13/13 (100.0%) | 14.58→100.00 | 0 | 13 | 0 | **13/13 = 100%** | MET |
| 13 `cg_ibtb` | 35/38 (92.1%) | 82.50→95.62 | 3 | 35 | 0 | **35/35 = 100%** | при 3 waivers |
| **TOTAL** | **704/962 (73.18%)** | **65.28→85.799** | **138** | **824** | **120** | **704/824 = 85.4%** | **нет** (waivers не одобрены) |

\* — proposed waivers, **не одобрены**; в xcrg остаются uncovered. Approval — verification lead
+ design owner (§5.5/§12.3).

**Замечания.** (1) 120 remaining: CG-02 0, 03 0, 04 3, 06 2, 08 1, 09 19, 10 95
(CG-01/05/07/11/12 — 0 remaining; CG-09 default-run remaining 19, config-matrix merged remaining
0 reachable); конкретные бины и что нужно — [`bp_coverage.md`](../tb/uvm/bp/docs/tb/bp_coverage.md).
(2) CG-04 Score 90.03→93.45 (I-side wait + `bpu_overlap_rvi`; было 87.65 без imem; dmem-бины
закрыты `+DMEM_STALL=1`; 7 waivers включают W1/W2 и валидный `rvi×p0×rvclo_low`; прежнее
5-бин обоснование `x_rvc_pc1_class` отозвано counterexample). (3) CG-09 здесь 12/34
(default-run, одна сборка); отдельный M6 config-matrix merged (13 сборок) даёт 31/34
(3 structural proposed waivers; §4.6.2). (4) CG-10 41/136 в default 67-прогоне (6 on-бенчмарков
`wl_loops..wl_mix` + 3 isa-base прогона; `-a` добавляет `wl_stress` → 44/136; off-baseline:
off-only 25/136; union с default 67 on + 8 off = 57/136; union с `-a` 68 on + 8 off = 59/136
(S3 integrated, 71 covdbs, базовая линия до циклов 4–5); 24 бина CoreMark/Embench out-of-scope, 2 structural, 51 per-workload cross —
другой CFG/P09). (5) Модель содержит 962 бина против ≈957 в
Appendix B (CG-02 +3, CG-03 +2); задокументировано, план не обновлялся. (6) **Неоднозначность
M2-метрики:** §12.1 требует «≥95%» без указания Score/бинов; по Score ≥95% только CG-13
(95.62; CG-07 94.64, CG-01 94.39 при 100% достижимых бинов), по бинам adjusted ≥95% при
принятии waivers — CG-01/02/03/04/05/06/07/11/12/13 (CG-12 — 13/13 без waivers; CG-06 — 95/97
при 25 waivers; CG-09 — 100% в config-matrix при 3 waivers). Отчёт трактует M2 по бинам/waivers; **нужно подтверждение
lead/owner**. (7) Прогон: 67 записей = 58 уникальных hex (49 обычных + 18 специальных: 12 прежних + 6 on-бенчмарков; `-a` → 68/59 с `wl_stress`; I-side wait
спецпрогоны `bpu_ras_imemwait`/`bpu_ras_imem_dmemwait`; 4 теста цикла 4 — plain);
все 53 теста кроме `bpu_stress`); `bpu_stress` исключён по умолчанию (таймаут core UVM
500 µs); чистый POR `bpu_safe` и `bpu_ras` теперь входят в plain-набор, special-прогоны
добавлены поверх; stress проверен в L2/M5.

#### 4.2.2 SVA (BPU-A-001..036) — PARTIAL

36/36 ID реализованы (L1: A-001..011, A-019, A-031, A-032; core: A-012..018, A-020..030,
A-032..036), **0 failures** в обязательных прогонах (`bp_smoke`, `bp_sva_directed`, core
`bpu_safe`/`bpu_rvclo`/`bpu_straddle`/`bpu_ibtb`, 67/67 coverage-прогон, 53/53 L2;
L1 `bp_smoke` перезапущен — PASS 2568 проверок, 0 mismatches, L1 SVA 0). Таблица
hits/fails по ID — [`assertions.md`](../tb/uvm/bp/docs/assertions.md).

- **A-016** (steer misfetch): `bpu_misfetch` — **hits=1, fails=0** (82 инструкции, 117 циклов,
  0 mismatches); механизм — halfword/BHT-index bit1 mismatch, не BHT-алиас.
- **A-028** hold-ветка: в default-прогонах без wait-state `req_no_ack=0`; после I-side TB
  fix (`imem_hready`) в прогонах с `+IMEM_STALL=55555555/AAAAAAAA/7FFFFFFF/00000000/1/3`
  `req_no_ack>0` (`bpu_safe` 473, `bpu_ras` 136/124, `IMEM_STALL=1` 14604), `A-028 fails=0`; consequent свойства допускает next-cycle
  redirect/stop (старый запрос не принят); ветка **exercised, не вакуумна**; условие
  «ответ требует запроса» покрыто (`hits>0`).
- **A-035**: directed gap **закрыт** `bpu_rvclo_odd`: `A035[unaligned]=1` (hits=4, fails=0),
  цель `word+2` (target[1]=1), `entered_high=1`; ранее в `bpu_rvclo`/`bpu_safe`/`bpu_misfetch`
  было `unaligned=0`; random (`bpu_rand1/3/4/5/6`) также даёт `unaligned>0`. Остаётся
  A-028 hold-ветка exercised (I-side wait; fails=0); A-035 закрыт.
- **Cover fallback:** `cover property` в xsim 2023.2 не исполняется (`XSIM 43-4127`) →
  процедурные `hits`; `cover property` сохранены для formal/coverage (A-07/A-08).
- **Мутации SVA:** 3 ручные мутации RTL в `/tmp` (BHT saturation, rvclo squash, BTB training
  scope) пойманы; скрипты не архивированы.

### 4.3 M3 — core-level functional verification (PARTIAL)

| Проверка | Результат | Evidence |
|---|---|---|
| L2 BPU (53 теста) | **53/53 PASS** full-trap, **53/53 memory images** (1 MiB), 0 mismatches, TB `OK PASS`, включая `bpu_trap`, `bpu_trap_p2`, `bpu_trap_q0`, `bpu_trap_q4`, `bpu_overlap_rvi`, `bpu_redirect_prio` и 3 misaligned | `scr1/build/l2` (build marker `2e8b8ff`), `L2 summary: 53 passed, 0 failed` (RTL идентичен); [`environment.md`](../tb/uvm/bp/docs/environment.md) |
| Состав | 13 базовых (C01–C13: safe, rvclo, straddle, midword, entered_high, ras, ibtb, bht_weak, btb_alias, rvc_loop, stress, indirect, print) + 3 extra (`bpu_alias_loop`, `bpu_misfetch`, `bpu_trap`) + 13 coverage-directed (цикл 1) + 7 directed (цикл 2: `bpu_alias_mix`, `bpu_jalr_static`, `bpu_wrong_path_ras`, `bpu_rvclo_odd`, `bpu_misfetch_rvi`, `bpu_redirect_prio`, `bpu_trap_p2`) + 4 directed (цикл 4: `bpu_redirect_occ`, `bpu_trap_q0`, `bpu_trap_q4`, `bpu_misfetch_occ`) = **41 рукописных** + 12 random | [`test_conditions.md`](../tb/uvm/bp/docs/test_conditions.md) |
| 13 coverage-directed | `bpu_callret_kinds`, `bpu_alias_deep`, `bpu_trap_ebreak`, `bpu_trap_illegal_{raw0,all1,funct3,opcode}`, `bpu_trap_misalign_{t2,other}`, `bpu_trap_store_misalign`, `bpu_fencei`, `bpu_reset_{trained,steered}` — PASS в core UVM и L2 | [`test_conditions.md`](../tb/uvm/bp/docs/test_conditions.md) |
| ISA (C26) | **56/56 PASS**, 14 592 инструкции, 68 trap-записей, 0 mismatches, 56/56 memory (262 144 слова); rv32ui 39, rv32mi 8, rv32um 8, rv32uc 1 | [`isa_tests.md`](isa_tests.md) |
| Wait-state sweep (C27) | **dmem 318/318 PASS** (6 паттернов × 52) + **imem 288/288** (6×48 на 48-наборе) + **imem 24/24** (6×4 новых теста цикла 4); паттерны `FFFFFFFF`, `55555555`, `AAAAAAAA`, `7FFFFFFF`, `FFFFFEFE`, `00000000`; full-trap + memory | `run_l2_sweep.sh`; [`scripts.md`](../tb/uvm/bp/docs/tb/scripts.md) |
| Core UVM coverage-прогон (C28) | **67/67 PASS**: `UVM_ERROR=0`, `UVM_FATAL=0`, `BPU_SVA_SUMMARY CORE failures=0`, `sb_l2 0 mismatches`; 704/962 бинов, score 85.799 | `/tmp/cov_final2_work/` (67-прогон циклов 4–5; build marker `2e8b8ff`); [`bp_coverage.md`](../tb/uvm/bp/docs/tb/bp_coverage.md) |
| Negative controls | 12 synthetic corruption в L2 (full-trap ISA, BPU envelope, memory) — все обнаружены | [`isa_tests.md`](isa_tests.md) |

**Хуки и режимы.** `FULL_TRAPS=1` (default) — полный CSR/trap-режим ISS, сравнение
handler-потока, всех trap-записей, точной длины и memory; `FULL_TRAPS=0` — legacy envelope
(trap-запись + tail `0x1C0`→`SIM_EXIT`, memory compare для trap-теста пропускается), только
для отладки/совместимости. UVM core scoreboard — legacy DPI-ISS; misaligned — opt-in
`+SB_ALLOW_DUT_TRAP` (сравниваются pc/pc_next, trap tail до `0x1C0`, `a0==0`;
`mcause/mtval` проверяет handler). `+MID_RESET_AT_CYCLE/LEN` — mid-run reset (`mid_rst_n`;
RM-01 сохраняет pre-reset состояние; `sb_l2` перезапускает ISS-окно). `+DMEM_STALL` — реальный
dmem wait-state; `+IMEM_STALL` — I-side wait-state после TB `imem_hready` fix (`1d5d84d`;
копия `tb/uvm/core/scr1_memory_tb_ahb.sv` используется core/L2/cfg/perf/codecov; RTL не
изменён; default `FFFFFFFF` бит-в-бит эквивалентен). `+LATE_RESET_AT_END` — reset после
`SIM_EXIT`; `+X_INJECT`/`X4_MONITOR` — только в `/tmp`-копии `tb_top` через `run_x4.sh`
(C29/CFG-14; repo `tb_top` не изменён).

**Открытые пункты M3:** C29/CFG-14/TP-057 закрыты на уровне 4-state симуляции (`run_x4.sh`
с per-run `xsim.dir` и plusarg-гейтом: L1 X-bench 130/0, core all-on 54/54, X-монитор
`xfail=0`, инъекция X на гейтированные входы листьев; 47/48 тестов на 48-тестовом наборе (`bpu_stress` исключён; цикл 4 не перезапускал X-sweep);
формальный 4-state остаётся открыт — [`x4_xcheck.md`](x4_xcheck.md)). Остаются C31 (interrupts,
OI-03, P2), B10 (trace replay, P2, не реализован), формальный 4-state X (FV-012), RAS flush —
принятое ограничение A-05/OI-09 (`ras_flush=0`, wrong-path push/pop не откатываются;
архитектурная корректность подтверждена, качество возвратов характеризуется; flush/restore —
future release). I-side wait-state и A-028 закрыты (L2 imem 288/288; core `req_no_ack>0`,
fails=0); A-035 directed gap закрыт (`bpu_rvclo_odd`).

**Ограничения ISA-набора:** `ma_fetch` не берёт misaligned-fetch trap при RVC; `csr` — только
M-mode/часть; `illegal` — только `.word 0`; `scall` идёт в `_report` напрямую; `ma_addr` —
RV32 misaligned; `mcsr` не проверяет illegal CSR writes; IRQ/CSR timing/compressed reserved
encodings не покрыты; wait-state sweep для ISA не выполнялся. Подробно — [`isa_tests.md`](isa_tests.md) §7.

### 4.4 M4 — formal verification (OPEN)

Детали, assumptions, история контрпримеров, мутации — [`formal/REPORT.md`](formal/REPORT.md),
[`formal/README.md`](formal/README.md), [`formal/RESULTS.log`](formal/RESULTS.log),
[`formal/RESULTS_extra.log`](formal/RESULTS_extra.log).

| ID | Свойство / блок | Результат | Covers | Ограничения |
|---|---|---|---|---|
| FV-001 | BHT outputs/state = модель, произвольные read/update | **PROVEN unbounded**, `P_SIZE=16` (BMC d12 + k-induction) | 11/11 | default 1024 — timeout z3; параметрический аргумент не доказан |
| FV-002 | BHT warm start / saturation / sticky valid | **PROVEN unbounded**, `P_SIZE=16` | 11/11 | default не доказан |
| FV-003 | BTB hit ⇔ valid & tag; поля = запись | **PROVEN unbounded**, `P_SIZE=8` (BMC d4 + ind) | 10/10 | default 256 не завершён; невалидные данные don't-care |
| FV-004 | BTB update пишет ровно обученную запись; иначе не пишет | **PROVEN unbounded** (в составе FV-003) | 10/10 | «no write otherwise» — для valid/полей валидных записей |
| FV-005 | BTB нет false hit при alias | **PROVEN unbounded** (в составе FV-003) | 10/10 | `P_SIZE=8` |
| FV-006 | RAS LIFO/overflow/underflow/push+pop/flush = модель | **PROVEN unbounded**, `P_DEPTH=2,4,8` (BMC d12 + ind) | 10/10 ×3 | `P_DEPTH=2` FAIL — артефакт Yosys 0.71, не RTL; в IFU `flush=0` (A-05) |
| FV-007 | Steer request ⇒ все условия; никогда при redirect | **BOUNDED PASS**, target config, depth 6..10 | 13/13 (d10) | не unbounded; BHT16/BTB8/IBTB8/RAS4; A-env-1..7 |
| FV-008 | EXU redirect выигрывает у predictor redirect/steer | **BOUNDED PASS**, depth 6..10 | 13/13 | не unbounded; проверено на реальном IFU RTL |
| FV-009 | Нет потерянного EXU redirect | **BOUNDED PASS**: IFU-сторона depth 6..10; EXU-сторона [`fv_exu.sv`](formal/fv_exu.sv) depth 4/5 | 13/13; EXU 29/29 | не unbounded; временная liveness EXU↔IFU не сшита формально |
| FV-010 | Training только на retired control transfer; индекс | **BOUNDED PASS** (EXU harness, BMC depth 4 и 5; covers 29/29; 5/5 мутаций) | 29/29 | не unbounded (k-induction failed); BHT-таблица 1024 не инстанцирована (только выходы EXU); BTB/IBTB P_SIZE=8; A-exu-1..5; FV-016 target-mismatch/IRQ-нюанс открыт |
| FV-011 | Head PC shadow consistency и границы очереди | **BOUNDED PASS** depth 6..10 (A-env-1..7) | 13/13 | ранее depth-8 FAIL — artifact (см. ниже) |
| FV-012 | Reset очищает valid; 4-state X-free | **PARTIAL**: листовые reset — **PROVEN** (2-state); IFU reset — **BOUNDED PASS** d10; EXU reset — **BOUNDED PASS** d4/5 | 11/10/8/10; IFU 13/13; EXU 29/29 | 4-state X формально не проверялся |
| FV-013 | IBTB hit/tag/target/update = модель; нет false hit | **PROVEN unbounded**, `P_SIZE=8` (BMC d4 + ind) | 8/8 | default 64 не завершён; невалидные данные don't-care |
| FV-014 | Steer-классы: gating, arm/apply, commit/squash | **BOUNDED PASS** depth 6..10 | 13/13 | не unbounded; безопасность safe-класса частична; straddle-commit cover — шаг 9 |

**Сводка.** Листовые covers **39/39**; мутации **4/4 CAUGHT** (BHT saturation, BTB tag, IBTB
tag, RAS push shift); IFU covers **13/13** на depth 10 (~301 с); EXU covers **29/29** на depth 5
(10.7 с), мутации **5/5 CAUGHT** (BHT index/taken/non-control, BTB not-taken, IBTB direct). Target config:
`-DSCR1_CFG_RV32IMC_MAX` (`SCR1_NO_DEC_STAGE` не определён), BHT16/BTB8/IBTB8/RAS4; BMC depth 6
(15.2 с), 7 (41.9 с), 8 (43.8 с), 9 (95.7 с), 10 (215.8 с) — PASSED bounded. Assumptions:
листовые — только начальный reset; IFU — A-env-1..7 (reset; IMEM отвечает только на pending;
легальные классы BTB; `pbuf` off; PC bit0=0; контракт `stop_fetch`/`idu2ifu_rdy`;
когерентность обучения EXU↔поток). Cover-свойства достигнуты под теми же assumptions;
**утверждение assumptions ревью не выполнялось**.

**Контрпримеры:** depth-8 `q_ocpd_h=15` — out-of-contract несогласованное обучение BTB/IBTB
(PC `0x74`→target `0x40004` при фактической цели `0x68E`; обучение для невыбранного PC
`0x40004`); снят A-env-7, после чего depth 8 PASS; **дефект target baseline не подтверждён**.
F18/`SCR1_NO_DEC_STAGE` — отдельный counterexample (`ifu_head_pc=0xb02b6`, `q_rptr=3 > q_wptr=2`),
исключённая конфигурация A-02/OI-02. Нечётный PC `0x3` — A-env-5; `stop_fetch` вне контракта —
A-env-6. **Не сделано:** unbounded/k-induction (IFU и EXU: k-induction не индуктивен); bounds >10;
default sizes BHT1024/BTB256/IBTB64; 4-state X; FV-014 safe-class; FV-016 target-mismatch
direct-BTB и F-019 IRQ/retire-нюанс; F18 formal; утверждение assumptions A-env-1..7/A-exu-1..5;
мутация IFU-харнесса (EXU 5/5 mutations уже выполнены и воспроизведены reviewer-7).

### 4.5 M5 — performance, in-scope (MET)

Подробно — [`performance.md`](performance.md); артефакты — `scr1/build/perf/perf_runs.csv`,
`perf_summary.md`, `build_info.txt`, `src_off.patch`.

| Workload | Instret | Cycles off | Cycles on | Δcycles | IPC off→on | MPKI on | Dir acc on | always-NT |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| P01 loops | 28 227 | 44 250 | 30 374 | **−31.36%** | 0.638→0.929 | 37.0 | 88.5% | 11.5% |
| P02 pattern | 18 895 | 32 480 | 23 536 | **−27.54%** | 0.582→0.803 | 115.4 | 73.4% | 17.3% |
| P03 callret | 25 210 | 44 764 | 36 915 | **−17.53%** | 0.563→0.683 | 48.5 | 55.1% | 45.1% |
| P04 sort | 41 904 | 73 889 | 59 508 | **−19.46%** | 0.567→0.704 | 40.0 | 82.7% | 28.0% |
| P05 lfsr | 42 876 | 61 152 | 52 091 | **−14.82%** | 0.701→0.824 | 68.3 | 71.4% | 52.5% |
| P05 mix | 19 541 | 30 842 | 26 560 | **−13.88%** | 0.634→0.736 | 95.2 | 72.8% | 33.4% |
| stress | 302 577 | 482 604 | 356 361 | **−26.16%** | 0.627→0.849 | 62.0 | 77.9% | 26.5% |
| **P01–P05 агрегат** | 176 653 | 287 377 | 228 984 | **−20.32%** | 0.615→0.771 | 61.8 | 77.3% | 29.6% |
| **P01–P05 + stress** | 479 230 | 769 981 | 585 345 | **−23.98%** | 0.622→0.819 | 61.9 | 77.7% | 27.5% |

- **P08 (BPU-off):** build-local копия (`src_off.patch`, 7 макросов); RVFI on/off байт-идентичны
  и равны ISS, 1 MiB memory идентичен, self-check PASS; repo RTL не тронут.
- **Gate §8.5:** все 7 workload'ов быстрее (−13.88…−31.36%), регрессий > +0.5% нет, агрегат
  положительный, два прогона идентичны, self-check/ISS/memory PASS.
- **CG-10:** 7/136 на прогон; merged **41/136** в default 67-прогоне (`cp_workload` 7/10 — isa+6 бенчмарков без stress, `cp_mpki` 6/6, `cp_delta` 3/5, `cp_ipc` 4/5, `x_delta` 9/50, `x_mpki` 12/60), `-a` → 44/136 (8/10, 10/50, 13/60); off-baseline: off-only 25/136, union с default 67 on + 8 off = 57/136, union с `-a` 68 on + 8 off = **59/136** (S3 integrated, 71 covdbs, базовая линия до циклов 4–5); 24 бина CoreMark/Embench out-of-scope, 2 structural, 51 per-workload cross — другой CFG/P09.
- **P06** out of scope; **P07** deferred; **P09** частично (M6 micro sweep CFG-01/02/09/10/11/12;
  CFG-09 == CFG-01; полный P09 deferred). M5-прогон `17910f6`/`4d5a0a1`; чистый повтор
  `run_perf.sh -n loops` на `c32c8bf` и сборка с нуля в `/tmp/perf_scratch` совпали.
- **Claims `bpd_docs/` — не подтверждены:** Embench predictor-only −5.38% (q2) / −6.32% (q4) —
  **не воспроизводилось** (Embench вне скоупа; наши −13.88…−31.36% на другом наборе);
  MPKI/branch density Embench — **не проверялось**; direction accuracy 87.9% на 5.03M веток —
  **не воспроизводилось** (offline `bpsim`/трейсы не перезапускались; наш DUT-прокси 77.3% vs
  29.6% always-NT — другой workload/метрика); BHT 128/BTB 64/RAS 4/gshare off — CFG-09 == CFG-01
  на microbenchmark (частично); BHT4096 −2.9% — **не воспроизводилось**; CoreMark/кремний, gshare —
  **не проверялись / вне скоупа**.

### 4.6 M6 — configuration matrix, CG-09 and code coverage (PARTIAL)

#### 4.6.1 Configuration matrix (52/52)

Источник: [`config_matrix.md`](config_matrix.md); `scr1/build/cfg/cfg_results.csv`,
`metrics.csv`, `micro_summary.csv`, `summary.md`, `configs.tsv`, `cfg_manifest.txt`. Проверено
по CSV: 52 конфигурации, `build_ok=1`/`smoke=PASS` у всех, `tests_pass == tests_run`,
`repeat_match=yes` у всех, retire-stream идентичен CFG-01 для всех RVC-on.

> **M6 re-run (`9232b25`):** матрица 52 конфигураций, CG-09 (13 конфигов) и code coverage
> перезапущены на **48-тестовом наборе** (re-run `9232b25`; циклы 4–5 не перезапускали matrix, сейчас 53 теста): `52/52`, CFG-01/02/09/12 `48/48`, CFG-13
> `24/24` RVC-free (исключены `bpu_misfetch`/`bpu_misfetch_rvi` с RVC high-half `.word 0xE009`),
> CFG-15 `6/6`×37, `micro_bad=0`; CG-09 merged `31/34`; codecov `104/104` (48 BPU + 56 ISA).
> После I-side TB fix (`1d5d84d`) default FFFFFFFF бит-в-бит эквивалентен; полный
> matrix/codecov на release-коммите — условие (f).

| Группа | Конфигурации | Тесты | Результат |
|---|---|---|---|
| Ключевые | CFG-01, 02, 09, 12 | 48 BPU + 7 micro (48-набор) | 48/48 каждый; PASS |
| No-RVC | CFG-13 | 24 RVC-free (`-march=rv32im_zicsr_zifencei`) | 24/24 PASS; `bpu_safe` 694 цикла; 22 RVC-зависимых + `bpu_misfetch`/`bpu_misfetch_rvi` исключены по построению |
| Прочие / RAS / triage | CFG-03..08, 10, 11, RAS8, Q2OFF | 10 directed | 10/10 каждый; PASS |
| Enable-комбинации | CFG-15-00..36 (37 валидных) | 6 directed | 6/6 × 37 PASS |
| CFG-14 (4-state xsim) | all-on 54 прогона | 47/48 тестов (`bpu_stress` исключён) | **PASS** — `run_x4.sh`, X-injection + X-монитор; 1 399 905 X-check, xfail=0; [`x4_xcheck.md`](x4_xcheck.md); формальный 4-state открыт |
| CFG-16 (no-decode) | — | — | **исключён** (F18, A-02/OI-02); не собирался |

- **52 = 14 именованных + 37 комбинаций + 1 triage baseline**; CFG-01 входит в 37.
- **CFG-12 anomaly (p05_lfsr):** 70 089 vs CFG-02 61 152 = **+14.61%**; функционально чисто
  (48/48 на 48-наборе, stream идентичен, детерминизм, mispred 2929 как у CFG-01, растёт только `fe_bubble`
  24 985 vs 6314). Против fair-baseline **CFG-Q2OFF** (queue 2, all off) CFG-12 быстрее на всех
  7 workload'ах: `p0 agg` −14.00%, `all agg` **−16.38%**; queue-2 сам по себе медленнее queue-4
  (p05_lfsr +26.79%, `all agg` +7.77%). **Queue-depth эффект, не BPU-регрессия**; записано как
  performance-configuration limitation / waiver candidate (не одобрен).
- **CFG-09 == CFG-01** на 7 microbenchmark (0 циклов) → sweet spot воспроизведён (TP-060).
  CFG-10 (16/16/16/2) регрессирует на p03/p05_lfsr/stress относительно CFG-01 из-за
  aliasing/capacity, но быстрее CFG-02 везде — ожидаемое поведение.
- CFG-15: по плану §9.1 — build+smoke+directed (6 directed на комбинацию); полный 41/ISA на
  каждую комбинацию не запускался (остаточный риск).

#### 4.6.2 CG-09 (`cg_config`)

M6-прогон `run_cfg_cg09.sh` (13 core-UVM сборок: all-on CFG-01/09/10/11/12/RAS8 + off/partial
CFG-02..08; xsim, build-local RTL; xcrg merge): **31/34 bins**, 13/13 PASS (UVM_ERROR 0,
RM-01 0 mismatches; exit gate `failures=0`). Закрыты 9/9 coverpoints: `cp_bpred/dynamic/ras/
btb/ibtb` = 2/2 (off+on), `cp_bht_size` 4/4, `cp_btb_size` 3/3, `cp_ras_depth` 3/3,
`cp_queue_depth` 2/2; crosses `x_bpred_{dynamic,btb,ras}` = 3/4 каждый (закрыты `(0,0)` CFG-02,
`(1,0)` CFG-03, `(1,1)` all-on/CFG-06/CFG-05). Закрыто 11 достижимых бинов (5 off-CP + 6
cross) относительно прежних 20/34. Остались **3 структурно недостижимых cross-бина**
`bpred=0 × {dynamic,btb,ras}=1` (недопустимые enable-комбинации; достижимый максимум 31/34) —
proposed waivers, **не одобрены** (`bp_coverage.md`).

Как off-конфиги стали элаборироваться/проходить: `tb/uvm/core/tb_top.sv` — structure-specific
пробы под тем же `` `ifdef ``, что и RTL (отсутствующие сигналы tied to `0`, не X); RM-01
монитор (`bp_pred_pkg.sv`) конфигурационно-осведомлён через `bp_cfg.en_*` (из `SCR1_BP*` в
`tb_top`) и пропускает проверки выключенной структуры (default all-on набор проверок не
изменён). Полный core SVA (`bp_core_assertions`) инстанцируется только на all-on
(`TB_BP_CORE_SVA_FULL`): 6 all-on конфигов дают `BPU_SVA_SUMMARY CORE failures=0`; CFG-02..08
идут без SVA (`sva_state=disabled`). Для CFG-06/07/08 (BTB без BHT) два RTL-сигнала
(`btb_bht_valid_fetch/btb_bht_taken_fetch`) не драйвятся и в 4-state xsim дают X; `tb_top.sv`
tied to `0` TB-only `force` (repo RTL не изменён). CG-09 sweep проверяет coverage/PASS/RM-01;
полный SVA — default all-on и all-on конфиги. В merged functional run (67-прогон,
default-config) CG-09 = 12/34; цифры не смешиваются (M2-цель по CG-09 — config-matrix merged
31/34). Детали/команды — [`config_matrix.md`](config_matrix.md) §3.6 и
[`bp_coverage.md`](../tb/uvm/bp/docs/tb/bp_coverage.md) §CG-09 config-matrix.

#### 4.6.3 Code coverage (Verilator 5.055, 104/104 L2)

Источник: [`code_coverage.md`](code_coverage.md); `scr1/build/codecov/work/` (`merged.dat`,
`coverage.info`, `annotate/`, `coverage_summary.md`, `file_coverage.csv`, `uncovered*.txt`).
48 BPU + 56 ISA = **104/104 L2 PASS** через `run_l2.sh`; per-test DB; `run_codecov.sh --with-isa` (re-run `9232b25`). Новые 7 тестов не закрыли line/branch/expr; toggle вырос: BPU 48.45→49.10, IFU 73.66→74.51, EXU 75.66→76.39, scope 63.62→64.34.

| Scope | Line | Branch | Expr | Toggle |
|---|---|---|---|---|
| BPU predictor | 95.35% (41/43) | 95.12% (39/41) | 92.45% (49/53) | **49.10%** (2127/4332) |
| IFU | 94.57% (87/92) | 93.79% (136/145) | 90.35% (309/342) | 74.51% (1915/2570) |
| EXU | 91.21% (83/91) | 88.00% (88/100) | 79.43% (224/282) | 76.39% (2530/3312) |
| **BPU+IFU+EXU (scope §5.3)** | **93.36%** (211/226) | **91.96%** (263/286) | **85.97%** (582/677) | **64.34%** (6572/10214) |

**Targets §5.3 (line ≥99, branch ≥98, condition ≥95, toggle ≥90, FSM 100):** BPU line/branch/expr
closable через unreachable waivers (RAS pop+push 2/2/1; bpred constant-param expr 3), **toggle
49.10% не met** (wide storage/address bits BTB/IBTB/RAS, high PC bits, tied `ras_flush_i`,
`rst_n` 1/2, gshare-out 0/20); **IFU не met** (dead 469/553; IMEM error paths — TB всегда OKAY;
discard path требует wait-state; WFI; debug pbuf); **EXU не met** (TDU, debug, WFI, IRQ, illegal
CSR, IMEM error); **FSM не измерен** (`--coverage-fsm` → Internal Error `toUQuad with 4-state
1'bx`, `scr1_memory_tb_ahb.sv:55`; xsim `-cc` не запускался); **MC/DC не измерен**; **waiver/
exclusion-файл не утверждён**. Кандидаты и uncovered-триаж — [`code_coverage.md`](code_coverage.md) §5–6.

### 4.7 M7 — release sign-off (OPEN)

Отчёт и [`verification_checklist.md`](verification_checklist.md) подготовлены. CO-01 owner
sign-off **pending** (Rev. 1.0 approval не покрывает CO-01); A-02/F18 recorded; OI-03 open;
OI-09 future; exit criteria §7.2 не выполнены; **sign-off не рекомендуется** до §7.4.

---

## 5. Defects, findings, waivers, limitations

### 5.1 Подтверждённые дефекты RTL

**Подтверждённых дефектов RTL target baseline `bpd@8b25359` нет.** Все исследованные аномалии
закрыты как артефакты окружения/инструментов, out-of-contract входы или исключённые
конфигурации; ни одна не S1/S2-дефект baseline. Это не означает отсутствия дефектов вообще:
функциональные/формальные пробелы (§5.4, §7) ограничивают уверенность.

### 5.2 Исследованные и отклонённые находки (triage)

| Находка | Классификация / доказательство |
|---|---|
| IFU formal depth-8 `q_ocpd_h=15` (до A-env-7) | **Artifact/out-of-contract:** несогласованное обучение EXU↔IMEM (PC `0x74`→target `0x40004` при фактической цели `0x68E`; обучение для невыбранного PC `0x40004`). После A-env-7 depth 8/9/10 PASS; в ядре `btb_upd_target = jb_new_pc` той же инструкции; дефект target baseline не подтверждён ([`formal/REPORT.md`](formal/REPORT.md) §5) |
| IFU depth-7 в custom config `ifu_head_pc=0xb02b6` | **Excluded F18/OI-02** (`SCR1_NO_DEC_STAGE`, bypass `SCR1_BYPASS_RVI_RDATA_QUEUE` + straddle squash +3 → `q_rptr=3 > q_wptr=2`); не target baseline; formal-проверка F18 не завершена |
| RAS formal `P_DEPTH=2` FAIL | **Артефакт Yosys 0.71:** unit-scope `SCR1_RAS_DEPTH=4` затеняет параметр модуля; DUT элаборировался на 4 записи. Исправлено только в копии include (`ras_inc`); после `P_DEPTH=2/4/8` PROVEN unbounded, covers 10/10; независимая iverilog-проверка неизменённого RTL при depth 2 подтверждает LIFO/overflow/underflow ([`formal/REPORT.md`](formal/REPORT.md) §6) |
| CFG-12 queue 2, `p05_lfsr` +14.61% vs CFG-02 | **Queue-depth эффект, не BPU-регрессия:** против CFG-Q2OFF все 7 workload'ов быстрее (all agg −16.38%); mispred тот же, растёт `fe_bubble`; [`config_matrix.md`](config_matrix.md) §3.5; waiver/decision pending |
| A-016 steer misfetch не покрывался | **Закрыто directed:** `bpu_misfetch`, `BPU-A-016 hits=1`; механизм — halfword/BHT-index bit1 mismatch, не BHT-алиас; [`assertions.md`](../tb/uvm/bp/docs/assertions.md) |
| Нечётный PC `0x3` / `stop_fetch` без барьера | **Out-of-contract входы:** A-env-5 (PC bit0=0), A-env-6 (контракт stop_fetch/IDU); [`formal/REPORT.md`](formal/REPORT.md) §5 |

### 5.3 Waivers и remaining

- **138 proposed waiver** (130 цикла 1 — включая 1 валидный `x_rvc_pc1_class`, прежнее 5-бин обоснование отозвано; 3 structural CG-09 cross `bpred=0 × dynamic/btb/ras=1`; 2 CG-06 q0 head-redirect; 3 CG-04 model-audit W1/W2) —
  **не одобрены**; полный список с обоснованиями —
  [`bp_coverage.md`](../tb/uvm/bp/docs/tb/bp_coverage.md); approval — lead + design owner; в
  xcrg бины остаются uncovered.
- **120 remaining** (default 67-прогон) — не закрыты; распределение по CG — §4.2.1; для CG-09
  config-matrix merged закрывает все 11 достижимых off/cross бинов (31/34; 0 reachable
  remaining; 3 structural — proposed waivers); что нужно — там же и в покрытии.
- **Code coverage:** versioned waiver/exclusion-файла нет; кандидаты (RAS pop+push в IFU, IFU
  469/553, bpred constant-param expr, toggle storage/tied/config nets) перечислены в
  [`code_coverage.md`](code_coverage.md) §5–6, но **не утверждены**.
- **CFG-12** performance limitation — waiver candidate, не одобрен.
- **A-05/OI-09** (RAS flush) — принятое ограничение, зафиксировано планом; RTL не меняется.
- **F18/A-02/OI-02** — записано, конфигурация исключена.

### 5.4 Known limitations и открытые пункты

| Область | Ограничение / открытый пункт | Влияние |
|---|---|---|
| RAS | Нет flush/restore на EXU redirect (`ras_flush=0`), wrong-path push/pop не откатываются (A-05/OI-09) | Архитектурная корректность подтверждена; качество возвратов не восстанавливается; future release |
| 4-state X | C29/CFG-14 закрыты на уровне 4-state симуляции (`run_x4.sh`: X-injection + X-монитор, 54/54, 1 399 905 X-check, xfail=0; L1 130/0); формальный 4-state (FV-012) открыт | X-устойчивость не доказана формально; X на гейтированных внутренних полях benign продемонстрирован и посчитан |
| Formal | FV-010 bounded PASS (EXU d4/5, covers 29/29, 5/5 mutations; не unbounded); EXU-side FV-009/F-018/F-019 bounded; default sizes не доказаны; IFU только bounded d10; FV-016 target-mismatch/IRQ-нюанс; FV-014 safe-class; 4-state; A-env-1..7/A-exu-1..5 не утверждены | Уверенность в training/EXU повышена (bounded), но параметрическая/неограниченная корректность, 4-state и FV-016 остаются ограничены |
| Functional / code coverage | 704/962 (73.18%), adjusted 85.4%; 138 proposed, 120 remaining; CG-09 config-matrix merged 31/34 (3 structural proposed waivers, default-run 12/34); CG-10 41/136 (`-a` 44/136; off-union 59/136 = `-a` 68 on + 8 off, off-only 25/136, default 67 on + 8 off = 57/136); toggle BPU 49.10%, IFU/EXU ниже целей; FSM/MC-DC не измерены; exclusions не утверждены | Полнота сценариев и структурная полнота не подтверждены; M2/M6 не закрыты |
| I-side wait-state / A-028 / A-035 | TB `imem_hready` fix (`1d5d84d`); L2 imem 288/288 + dmem 288/288; core `+IMEM_STALL` PASS, A-028 `req_no_ack>0` (`bpu_safe` 473, `bpu_ras` 136/124, burst 14604), fails=0; **A-028 hold-ветка exercised**; **A-035 directed gap закрыт** (`bpu_rvclo_odd`, `A035[unaligned]=1`) | Закрыто (TB-фикс, default FFFFFFFF бит-эквивалентен); остаётся formal 4-state |
| Trace replay / models / interrupts | B10 (P2) не реализован; TP-063/TP-064 не закрыты; RM-02 offline не перезапускалась; C31/OI-03 — окружение не генерирует прерывания | Нет trace-driven подтверждения RM-01; IRQ-редирект не проверен (P2) |
| Performance | Claims `bpd_docs/` не воспроизводились; P06/P07 out/deferred; P09 full deferred; CFG-12 queue2 (waiver pending); `bpu_stress` не влезает в core UVM 500 µs | Числа M5 — только in-scope micro/synthetic |
| Config / L2 / scope | CFG-14 выполнен (4-state all-on, 54/54, X-монитор; 47/48 тестов, `bpu_stress` исключён); CFG-15 6 directed; CG-09 config-matrix merged 31/34 (3 structural proposed waivers; default-run 12/34); F18 excluded; L2 `FULL_TRAPS=0` — legacy envelope; UVM core scoreboard — legacy DPI-ISS; gshare (A-09), CoreMark/Embench (A-10), silicon/FPGA — вне объёма | Формальный 4-state; нет полного 48/ISA на всех комбинациях/размерах; L2 full-trap — эталон |

### 5.5 Найденные расхождения в документации (исправлены при интеграции M7)

1. **`verification_plan.md` §14, `OI-05`:** ранее «target IFU bounded depth 7; depth-8/FV-010/default
   sizes open» — устарело относительно [`formal/REPORT.md`](formal/REPORT.md). **Исправлено:**
   OI-05 обновлён (IFU depth 6..10 PASS, FV-010/EXU-side bounded d4/5, depth-8 — artifact;
   default sizes/4-state/FV-016/F-014 — open).
2. **`formal/RESULTS_extra.log`:** в блоке «Как повторить» оставалась старая
   строка `DEPTH=8 ... FAIL/counterexample (open triage)`; **исправлено:** секция Reproduce
   обновлена (DEPTH=8/9/10 PASS; исторический след оставлен в HISTORY выше).
3. **M2-метрика:** §12.1 «≥95%» без указания Score/бинов; по бинам adjusted ≥95% —
   CG-01/03/05/13, по Score — только CG-13; нужно решение lead/owner. **Зафиксировано как
   `OI-10`** в плане; факт M2 OPEN не зависит от выбора метрики.
4. **Appendix B:** ≈957 бинов против 962 в реализации (CG-02 +3, CG-03 +2); задокументировано
   в `bp_coverage.md`; в плане добавлена оговорка о 962 фактических бинах.
5. **`config_matrix.md`:** doc-only дополнение о prerequisite `run_perf.sh` для `run_cfg.sh`
   закоммичено вместе с M7; на числа не влияет.

---

## 6. Traceability matrix

### 6.1 Features BPU-F-001..029

Статусы: `V` — проверено; `V*` — проверено с открытым coverage/formal-пробелом; `P` — partial;
`O` — open/not implemented. Детали тестов — [`verification_plan.md`](verification_plan.md) §4.2–4.3,
[`test_conditions.md`](../tb/uvm/bp/docs/test_conditions.md), [`isa_tests.md`](isa_tests.md).

| Feature | Тесты / проверки | CG | SVA / FV | Статус |
|---|---|---|---|---|
| F-001/002 BTFN decode/target/static dir | B02/B03; C01–C12; harness; 56 ISA | 01/02/03 | A-015; FV-010 | V (FV-010 bounded) |
| F-003/004/005/006 BHT structure/warm/sat/valid/ports/training | B03, B05, B11, B12; C08; rand | 03/07 | A-005/006/007/008/012/023; FV-001/002/010 | V* (CG-03/04 rem; FV-010 bounded) |
| F-007/008/009/010 BTB structure/hit/steer/training | B05, B07; C09; `bpu_btb_alias`; harness; A-034..036 | 01/04/07 | A-009/010/011/012/013/014/024; FV-003/004/005/007/014 | V* (CG-04 rem; FV bounded) |
| F-011/012 head prediction / steer commit-misfetch | B02/B05/B08/B13; C01; `bpu_misfetch` (A-016 hits=1); `bpu_rvc_loop` | 02/04/13 | A-015/016/033; FV-007/010 | V* (CG-02/04 rem; FV-010 bounded) |
| F-013/014/015 RAS structure/nesting/wrong-path | B04, B08, B11; C06/C10/C12; `bpu_callret_kinds`; rand | 05/06 | A-019/020; FV-006 | V* (A-05/OI-09; CG-05 rem) |
| F-016/017/018 EXU resolve/mispredict/priority/recovery | B08/B11/B13; C07/C11/C12/C14–25; harness | 03/06/13 | A-017/018/025/027/032; FV-008/010 | V* (FV-016 target-mismatch observation; CG-06 rem) |
| F-019 traps/exceptions | C26 56/56; C30; `bpu_trap*`, `bpu_fencei` | 12 | A-026 | V* (CG-12 rem; C31 IRQ open P2) |
| F-020/028/029 RVC/alignment; RVIUN; RVCLO | B06/B14/B15; C02–C05/C10; `bpu_straddle`/`rvclo`/`entered_high`/`rvclo_odd`; C02–C05/C10 | 01/02/04/08 | A-034/035/036; FV-003/014 | V* (A-035 закрыт; CG-04/08 rem; FV bounded) |
| F-021 IFU integration | B06/B08; C05; C27 dmem 288/288 + imem 288/288; `run_x4.sh` | 08 | A-013/014/021/022; FV-011 | V* (CG-08 rem 1; FV bounded; I-side closed) |
| F-022 reset/init | B01/B09; C32; `bpu_reset_*`; `+LATE_RESET_AT_END`; `run_x4.sh`; CG-11 | 11 | A-001..004; FV-012 | V (C29/CFG-14 sim closed; CG-11 0 rem при 5 waivers; FV 4-state partial) |
| F-023 config/params | 52/52 matrix; 37 combos; CFG-13; RAS8; CG-09 13 configs; CFG-14 4-state | 09 | — (matrix) | P (CG-09 31/34 matrix, 3 structural proposed; CFG-14 sim executed; F18 excl.) |
| F-024/026 non-interference / observability | L2 53/53 + 56/56 + memory; M5 on/off identical; B10 not implemented; A-030 TB counters | — / 10 | A-026/030 | V / P (B10 P2) |
| F-025 performance | P01–P05/P08/stress; CFG-09/10/11/12 sweep | 10 | A-030 | V* in-scope (P06/P07 out; P09 partial; claims unconfirmed) |
| F-027 IBTB | B13 (leaf + `bpu_ibtb`/`bpu_indirect`); C07/C12 | 02/05/13 | A-031/032/033; FV-013 | V |

### 6.2 L1/L2 tests B01–B16

| ID | Уровень / реализация | Результат |
|---|---|---|
| B01–B04, B07, B09 | L1 (`bp_smoke`, `bp_loop/pattern/callret/alias/reset_directed`) | PASS, 0 mismatches, SVA 0; B01 2 568, B02–B04/B07/B09 — [`bp_tests.md`](../tb/uvm/bp/docs/tb/bp_tests.md) |
| B05, B06, B08, B13–B16 | core harness (CO-01) over `bpu_safe`, `bpu_btb_alias`, `bpu_entered_high`, `bpu_straddle`, `bpu_rvclo`, `bpu_midword`, `bpu_rvc_loop`, `bpu_alias_loop`, `bpu_misfetch`, `bpu_ibtb`, `bpu_indirect`, `bpu_rand*`, `bpu_rvclo_odd`, `bpu_misfetch_rvi`, `bpu_alias_mix`; B13 также leaf IBTB | PASS (L2 53/53; core UVM 0 mismatches); [`verification_plan.md`](verification_plan.md) §4.3 |
| B10 `bp_trace_replay` | offline replay (P2) | **NOT IMPLEMENTED** |
| B11 `bp_random_test` | L1 | PASS: SEED=1..4 × 1000 циклов |
| B12 `bp_stress_test` | L1 | PASS: 20k — 249 507 проверок; **1M — 12 355 091 проверка, 184 с** |

### 6.3 C01–C32, P01–P09, CFG-01..16

| ID / группа | Статус | Результат / evidence |
|---|---|---|
| C01–C13 (10 базовых, stress, indirect, print) | Verified | 53/53 L2 full-trap + memory; stress — L2 PASS, core UVM таймаут (нужен `TEST_TIMEOUT_NS`); [`test_conditions.md`](../tb/uvm/bp/docs/test_conditions.md) |
| C14–C25 `bpu_rand1..12` | Verified | 12/12 в 53/53 L2 + core UVM; ISS lock-step |
| extra `bpu_alias_loop`, `bpu_misfetch`, `bpu_trap` + 13 coverage-directed | Verified | 16/16 L2 full-trap + core UVM; A-016 hits=1; [`test_conditions.md`](../tb/uvm/bp/docs/test_conditions.md) |
| C26 ISA (56) | **PASS** | 56/56; 14 592 инструкции; 68 trap; 56/56 memory; [`isa_tests.md`](isa_tests.md) |
| C27 wait-state sweep | **PASS** | dmem 288/288 + imem 288/288 (6×48 каждый); I-side TB fix; A-028 exercised |
| C28 core UVM | PASS | 67/67 coverage-прогон (58 уникальных hex), 0 mismatches; [`bp_coverage.md`](../tb/uvm/bp/docs/tb/bp_coverage.md) |
| C29 4-state X run | **PASS (sim)** | `run_x4.sh`: L1 X-bench 130/0; core all-on 54/54, 1 399 905 X-check, xfail=0; формальный 4-state — OPEN |
| C30 trap/exception directed | PASS | `bpu_trap`, `bpu_trap_*`, `bpu_fencei`, 56 ISA; 0 mismatches |
| C31 interrupts | **OPEN (OI-03, P2)** | окружение не генерирует прерывания |
| C32 mid-run reset | PASS | hooks `MID_RESET` + `LATE_RESET_AT_END`; `bpu_reset_trained/steered/early/midclean`, `bpu_late_trained/steered`; CG-11 `late` 4/5 закрыты, `late×clean` — proposed waiver |
| P01–P05 / P06 / P07 | **PASS / OUT / DEFERRED** | −13.88…−31.36%; агрегат −20.32%; P06 out (A-10/OI-01), P07 не запускался; [`performance.md`](performance.md) |
| P08 / P09 | **PASS / PARTIAL** | P08 build-local 7 макросов, RVFI/memory/ISS идентичны; P09 — M6 micro sweep, полный deferred |
| CFG-01, 02, 09, 12 | **PASS** | 48/48 + 7 micro каждый (48-набор); [`config_matrix.md`](config_matrix.md) |
| CFG-03..08, 10, 11, RAS8, Q2OFF | **PASS** | 10/10 каждый; CFG-10/11 — micro sweep; RAS 2/4/8; triage baseline |
| CFG-13 / CFG-15 / CFG-14 / CFG-16 | **PASS / PASS / PASS(4-state sim) / EXCLUDED** | CFG-13 24/24 RVC-free (694 цикла, stream = CFG-01 на rv32im); CFG-15 37×6/6 directed; CFG-14 4-state all-on 54/54 + X-монитор (`run_x4.sh`; 47/48 тестов на 48-наборе, `bpu_stress` исключён; formal 4-state open); CFG-16 F18 не собирался |

### 6.4 CG, SVA, FV → evidence

- **CG-01..13:** покрытие/adjusted/remaining — таблица §4.2.1. Статусы: CG-01/05/07/11/13 — 100% только при waivers (5/8/6/5/3); **CG-12 — 13/13 = 100% без waivers**; **CG-02 100% (77/77, 15 waivers)**, **CG-03 100% (122/122, 59)**, **CG-04 95.5% (64/67, 7)**, **CG-06 97.9% (95/97, 25)**, CG-08 97.3% (2, вне M2) — ≥95% при waivers; CG-10 30.1% (`-a` 44/136; off-union 59/136 = `-a` 68 on + 8 off, off-only 25/136, default 67 on + 8 off = 57/136) — M5 partial; CG-09 default-run 38.7%, M6 config-matrix merged 31/34 (91.2%, 31/31 при 3 structural proposed waivers); default-run 12/34. Первичные тесты и обоснования — [`bp_coverage.md`](../tb/uvm/bp/docs/tb/bp_coverage.md).
- **SVA BPU-A-001..036:** 36/36 ID, 0 failures; L1 A-001..011/019/031/032 (`bp_assertions.sv`), core A-012..018/020..030/032..036 (`bp_core_assertions.sv`); A-016 hits=1; A-028 hold-ветка exercised (`req_no_ack>0`, fails=0; свойство исправлено: next-cycle redirect/stop легален); A-035 directed gap закрыт (`bpu_rvclo_odd`, `unaligned=1`); L1 `bp_smoke` PASS; cover fallback; мутации — [`assertions.md`](../tb/uvm/bp/docs/assertions.md).
- **FV-001..014:** FV-001/002 BHT, FV-003/004/005 BTB, FV-006 RAS, FV-013 IBTB — PROVEN unbounded; FV-007/008/009(IFU)/011/014 IFU — BOUNDED PASS d6..10; FV-010 + EXU-side FV-009/F-018/F-019 — BOUNDED PASS d4/5; FV-012 partial (leaf + IFU/EXU reset); covers 39/39 + 13/13 + 29/29, мутации 4/4 + 5/5; default sizes/4-state/FV-016/F-014 safe-class open — §4.4 и [`formal/REPORT.md`](formal/REPORT.md).

---

## 7. Exit criteria and sign-off

Полный checklist — [`verification_checklist.md`](verification_checklist.md).

### 7.1 Milestones

| Milestone | Статус | Комментарий |
|---|---|---|
| M1 Plan & environment | **MET** | L1/L2/core UVM, RM-01/ISS, SVA, coverage model, formal harness |
| M2 Block-level closure | **OPEN** | coverage 704/962 (73.18%), adjusted 85.4%; 138 proposed waivers не одобрены; 120 remaining; CG-01..07/11..13 ≥95% при waivers (CG-02/03 100%, CG-04 95.5%, CG-06 97.9%); <95%: CG-09 default-run 38.7% (config-matrix 31/34, 31/31 при 3 waivers); CG-10 30.1% (вне M2/M5; `-a` 44/136; off-union 59/136 = `-a` 68 on + 8 off, off-only 25/136, default 67 on + 8 off = 57/136) |
| M3 Core-level functional closure | **PARTIAL** | 53/53 + 56/56 + dmem 318/318 + imem 288/288 (+24/24 subset) + 41+12 + A-016 + A-035 + A-028 + B12 1M + C29/CFG-14 (4-state sim); остаются C31/B10/формальный 4-state/RAS |
| M4 Formal closure | **OPEN** | leaf FV proven; IFU bounded d6..10; FV-010 bounded d4/5 (not unbounded); EXU-side FV-009/F-018/F-019 bounded; default sizes/4-state/FV-016/F-014 safe-class/assumptions open |
| M5 Performance closure | **MET (in-scope)** | P01–P05/P08/stress; CG-10 41/136 (`-a` 44/136; off-union 59/136 = `-a` 68 on + 8 off, off-only 25/136, default 67 on + 8 off = 57/136); CFG-12 waiver pending; claims unconfirmed; P06/P07 out, P09 partial |
| M6 Coverage closure | **PARTIAL** | 53/53 (48-test matrix re-run `9232b25`; циклы 4–5: +5 тестов, matrix не перезапускался); CG-09 31/34 config-matrix (3 structural proposed waivers, not approved; default-run 12/34); codecov 104/104 (48 BPU-срез; сейчас 53 теста), targets not met (toggle BPU 49.10); waivers not approved; CFG-14 4-state sim executed |
| M7 Release sign-off | **OPEN** | CO-01 owner pending; exit criteria not met |

### 7.2 Exit checklist (§12.2)

| # | Критерий | Статус | Evidence | Gap / action / owner |
|---|---|---|---|---|
| 1 | Feature list frozen; все P1 features verified | **PARTIAL** | §6.1 | CO-01 owner pending; F-023 CG-09 waiver, формальный 4-state, CG-06/09/10 остатки; owner/lead |
| 2 | Coverage 100% bins or approved waivers (waiver log) | **OPEN** | 704/962; adjusted 85.4%; 138 proposed + 120 remaining (CG-09 matrix 31/34, 3 structural proposed) | Approve/close 138 + close 120 or change order; lead + design owner |
| 3 | Code coverage targets met; exclusions reviewed/signed | **OPEN** | BPU 95.35/95.12/92.45/**49.10**; IFU 94.57/93.79/90.35/74.51; EXU 91.21/88.00/79.43/76.39; FSM/MC-DC not measured | Close toggle/IFU/EXU gaps or approve exclusions; FSM (xsim -cc), MC/DC; lead + design owner |
| 4 | All SVA fail-free; cover properties hit | **MET (cover fallback)** | 36/36 ID, 0 failures; A-016 hits=1; A-035 directed gap закрыт; A-028 hold-ветка exercised (`req_no_ack>0`, fails=0); cover fallback | Принять cover-fallback (процедурные счётчики); lead |
| 5 | Formal: P1 proven/bounded, no open CEX, assumptions reviewed | **OPEN** | FV-001..006/013 PROVEN; IFU bounded d6..10; FV-010 + EXU-side FV-009/F-018/F-019 bounded d4/5; defaults not proven; FV-016/F-014 safe-class/4-state open | default sizes/parametric argument, 4-state, unbounded/bound justification, FV-016/F-014, approve A-env-1..7/A-exu-1..5; formal engineer + lead |
| 6 | Regression 100% on release tree hash clean checkout, full matrix, no flakes | **PARTIAL** | 53/53, 56/56, dmem 318 + imem 288 + 24, 52/52 config (48-test re-run), 104/104 (48-test re-run), 67/67 coverage 704/962; RTL identical; repeat_match=yes | Final clean-tree regression at release commit; CFG-15 scope; flake check; lead |
| 7 | Reference models validated (mutation + cross-model); ISA validated | **PARTIAL** | formal 4/4, L2 12 negative controls, 3 manual SVA mutations; RM-01/RM-02 cross-check & model-mutation not documented | Script SVA mutations; RM-01↔RM-02/model-mutation; lead/L1 |
| 8 | Performance validated; §8.5 met or waived; benchmark out of scope | **PARTIAL** | P01–P05/P08/stress −20.32/−23.98%; 7/7 faster; deterministic; claims unconfirmed; CFG-12 +14.61% vs CFG-02 | CFG-12 decision; record P09 partial/P06-P07 out; lead/performance |
| 9 | Config matrix builds & passes; disabled config equals baseline | **MET (scope §9.1)** | 52/52 (48-test re-run); CFG-01/02/09/12 48/48; CFG-13 24/24; combos 6/6; CFG-02 stream identical | CFG-15 6 directed (plan scope, residual risk) |
| 10 | Zero open S1/S2; S3 waived/expiry; all triaged | **PARTIAL** | Подтверждённых S1/S2 нет; CFG-12 — S3-класс limitation без waiver; A-05 принято | Approve CFG-12 waiver/decision; maintain defect/waiver log; lead + design owner |
| 11 | Reset/X pass in 4-state (xsim), no X to architectural outputs | **PARTIAL (sim PASS; formal open)** | xsim 4-state; `run_x4.sh` X-injection: L1 130/0, core 54/54, 1 399 905 X-check, xfail=0; CFG-14; reset hooks; A-004; CG-11 x_free; формальный 4-state (FV-012) open | Решить scope формального 4-state; lead/L2 |
| 12 | Verification report issued | **MET (issued; review pending)** | этот отчёт + checklist | Review/baseline (п.13); sign-off block §10 |
| 13 | Plan/test/coverage docs reviewed & baselined; tree hash recorded | **OPEN** | Rev. 1.1; CO-01 pending; waivers not approved; OI-05/OI-10 updated in M7; report/checklist in M7 commit; release-hash baseline pending | Owner approve CO-01; commit & baseline at release hash; lead/owner |

### 7.3 Sign-off recommendation

> **Sign-off recommendation: DO NOT SIGN OFF yet.** Верификация не удовлетворяет §12.2: M2, M4,
> M6, M7 открыты; M3/M5 закрыты не полностью/с оговорками. Требуется §7.4.

### 7.4 Условия для закрытия

- **(a) CO-01 owner approval** — project owner подписывает CO-01 (Rev. 1.1); Rev. 1.0 не покрывает.
- **(b) M2 closure** — approve 138 proposed waivers (lead + design owner, §5.5/§12.3) и закрыть
  120 remaining **или** change order по M2-цели; подтвердить метрику (бины vs Score).
- **(c) M4 disposition** — default sizes/параметрический аргумент, 4-state X, unbounded IFU/EXU или
  обоснование bound, FV-016 target-mismatch/IRQ-нюанс, FV-014 safe-class, approval
  A-env-1..7/A-exu-1..5 (FV-010 и EXU-side FV-009 уже bounded PASS) — **или** formal waiver.
  Formal engineer + lead + design owner.
- **(d) M6 disposition** — §5.3 targets (toggle/IFU/EXU) или versioned exclusions; FSM (xsim `-cc`)
  и MC/DC; CG-09 31/34 config-matrix (approve 3 structural waivers — guarded taps/off-конфиги
  уже закрыты); CFG-14. Lead + L1/L2 + design owner.
- **(e) M3 closure** — C31 (OI-03), B10 (P2), формальный 4-state (FV-012), RAS flush — закрыть;
  C29/CFG-14/I-side/A-028/A-035 закрыты (симуляция)
  **или** scope decision/waiver; A-05/OI-09 — documented limitation. L2 engineer + lead.
- **(f) Final clean-tree regression at release commit** — 53/53, 56/56, dmem 318 + imem 288 + 24, 52/52 config на 48-наборе (или согласованный scope), coverage merge (67 прогонов), formal, codecov; записать tree hash. Lead.
- **(g) Report review** — review отчёта/checklist, устранить §5.5, обновить OI-05, закоммитить и
  заbaseline-ить документы. Lead + reviewers.

---

## 8. Risks and residual risk

| # | Риск | Вероятность / влияние | Остаточный риск / рекомендация |
|---|---|---|---|
| R1 | Functional coverage не закрыт; 138 waivers не одобрены (M2) | В / В | Sign-off необоснован; приоритет 1 — approve/close 138 + 120 remaining или change order; не выдавать 85.4% adjusted за 100% |
| R2 | Formal-пробелы: default sizes, bounded IFU/EXU, 4-state, FV-016/F-014, assumptions | С / В | FV-010/EXU-side закрыты bounded; параметрическая/неограниченная корректность и 4-state не доказаны; приоритет 2 — параметрический аргумент + 4-state + утверждение assumptions |
| R3 | Code coverage: toggle 49.10%, IFU/EXU ниже целей, FSM/MC-DC нет | В / С | Структурная полнота не подтверждена; приоритет 3 — exclusions + xsim FSM/MC-DC или waiver |
| R4 | M3-остатки: формальный 4-state (C29 sim закрыт), IRQ (OI-03), trace replay (B10), RAS flush | С / С | X-устойчивость проверена в 4-state симуляции (X-injection, 54/54, xfail=0); формальный 4-state/IRQ не проверены; scope decision по P2 |
| R5 | Claims не воспроизведены; CFG-12 queue2; P09 partial | В / С | Не ссылаться на Embench/CoreMark/87.9%/BHT4096 как на подтверждённые; приоритет 5 — CFG-12 decision; отделить reference targets |
| R6 | Config scope: CFG-14 не запущен, CFG-15 6 directed, CG-09 31/34 config-matrix (3 structural waivers proposed) | С / С | Остаточный риск для не-дефолтных конфигураций; approve CG-09 waivers / CFG-14 или принять с оговоркой |
| R7 | Baseline/release hygiene: результаты на разных коммитах; отчёт/checklist добавлены после data-коммита | С / С | Приоритет 6 — release commit + clean-tree regression (f); OI-05/OI-10 обновлены; отчёт/checklist в M7-коммите |
| R8 | Reference-model validation: TP-064/RM-01↔RM-02 не документированы; SVA-мутации не заскриптованы | С / С | Скрытые ошибки RM-01/scoreboard; приоритет 7 — model-mutation и cross-model; заскриптовать мутации |
| R9 | RAS wrong-path (A-05/OI-09); doc-расхождения (OI-05, RESULTS_extra, 957 vs 962) | С–Н / Н | Принятое ограничение (release notes); OI-05/RESULTS_extra исправлены в M7, 957 vs 962 задокументировано; на результаты не влияет |

**Residual risk после (a)–(g):** остаются принятые ограничения (RAS flush, P2/P3 out-of-scope,
F18/gshare, 4-state только симуляция, formal small-config/bounded, microbenchmark-only
performance); они должны быть явно перечислены в sign-off как accepted limitations. Без (a)–(g)
sign-off не рекомендуется.

---

## 9. Evidence index

**Документы (tracked).** План и отчёты: [`verification_plan.md`](verification_plan.md), [`isa_tests.md`](isa_tests.md), [`performance.md`](performance.md), [`config_matrix.md`](config_matrix.md), [`code_coverage.md`](code_coverage.md), formal — [`formal/REPORT.md`](formal/REPORT.md), [`formal/README.md`](formal/README.md), [`formal/RESULTS.log`](formal/RESULTS.log), [`formal/RESULTS_extra.log`](formal/RESULTS_extra.log). Окружение/методика: [`environment.md`](../tb/uvm/bp/docs/environment.md), [`assertions.md`](../tb/uvm/bp/docs/assertions.md), [`test_conditions.md`](../tb/uvm/bp/docs/test_conditions.md), [`verification_questions.md`](../tb/uvm/bp/docs/verification_questions.md), [`bp_coverage.md`](../tb/uvm/bp/docs/tb/bp_coverage.md), [`scripts.md`](../tb/uvm/bp/docs/tb/scripts.md), [`bp_tests.md`](../tb/uvm/bp/docs/tb/bp_tests.md), [`bp_pred_harness.md`](../tb/uvm/bp/docs/tb/bp_pred_harness.md), [`bp_ref_model.md`](../tb/uvm/bp/docs/tb/bp_ref_model.md), [`bp_scoreboard.md`](../tb/uvm/bp/docs/tb/bp_scoreboard.md). Claims (reference only): [`all_measurements.md`](all_measurements.md), [`embench_suite.md`](embench_suite.md), [`trace_accuracy.md`](trace_accuracy.md), [`recommended_config.md`](recommended_config.md).

**Скрипты (tracked):** [`tb/uvm/bp/run.sh`](../tb/uvm/bp/run.sh), [`core/run.sh`](../tb/uvm/core/run.sh), [`core/run_cov.sh`](../tb/uvm/core/run_cov.sh); [`sim/bpu_l2/build_l2.sh`](../sim/bpu_l2/build_l2.sh), [`run_l2.sh`](../sim/bpu_l2/run_l2.sh), [`run_l2_sweep.sh`](../sim/bpu_l2/run_l2_sweep.sh), [`run_isa.sh`](../sim/bpu_l2/run_isa.sh), [`sim/build_isa_tests.sh`](../sim/build_isa_tests.sh), [`sim/build_bpu_tests.sh`](../sim/build_bpu_tests.sh); [`sim/run_perf.sh`](../sim/run_perf.sh), [`sim/run_cfg.sh`](../sim/run_cfg.sh), [`sim/run_cfg_cg09.sh`](../sim/run_cfg_cg09.sh), [`sim/run_codecov.sh`](../sim/run_codecov.sh); [`formal/run_formal.sh`](formal/run_formal.sh), [`formal/run_integration.sh`](formal/run_integration.sh); ISS/компараторы — [`sim/rvfi_coverif/rv32_iss.c`](../sim/rvfi_coverif/rv32_iss.c), [`sim/bpu_l2/iss_main.c`](../sim/bpu_l2/iss_main.c), [`l2_compare.py`](../sim/bpu_l2/l2_compare.py), [`mem_compare.py`](../sim/bpu_l2/mem_compare.py). Назначение — [`scripts.md`](../tb/uvm/bp/docs/tb/scripts.md).

**Артефакты (gitignored, `scr1/build/...`; воспроизводятся скриптами):**
- `/tmp/cov_final2_work/{report/xcrg_func_cov_report.txt,report/cov_summary.txt,tests.list,logs/}` — merged coverage циклов 4–5: 704/962, score 85.799 (67 прогонов; сборка `/tmp/cov_final2`, `PERF_TESTS_DIR=/tmp/cg10_perf`; benchmark-логи также `/tmp/cg10_patch_work/`); предыдущий 56-прогон — `scr1/build/uvm_cov/cov_work/` (666/962); 60-прогон цикла 4 — `/tmp/cg06_cov_work/` (673/962).
- `cfg/{cfg_results.csv,metrics.csv,micro_summary.csv,summary.md,configs.tsv}` + `<ID>/{cfg_manifest.txt,config.patch,logs/}`; `cfg_uvm/` (CG-09).
- `codecov/work/{merged.dat,coverage.info,coverage_summary.md,file_coverage.csv,uncovered*.txt,annotate/,logs/}`.
- `perf/{perf_runs.csv,perf_summary.md,build_info.txt,src_off.patch}` + `uvm_cg10/`; `l2/`, `bpu_tests/`, `isa_tests/`, `uvm_bp/`, `uvm_core/`.
- Временные `/tmp/cg06_cov`, `/tmp/cg06_cov_work`, `/tmp/cg10_patch_work`, `/tmp/cov_final2`, `/tmp/cov_final2_work`, `/tmp/bp_stress_1m.log` — не tracked; ключевые числа зафиксированы в отчётах/логах. Цикл 4–5: merged 67-прогон в `/tmp/cov_final2_work` (704/962, score 85.799).

**Коммиты:** `8b25359` baseline; `ee03f65`/`2a9dd7e`/`5921c5e`/`ae40691`/`c6a7cea` — M1/M2 env, RM-01, harness, SVA; `63d875c`/`02f6327`/`0b609a5` — coverage model, ISS CSR/trap, B12 1M; `5aef547`/`484eee4` — A-016, coverage closure, 13 directed, full-trap L2; `17910f6`/`4d5a0a1` — M5; `bd76e6b`/`c32c8bf`/`45a8d88` — M6, formal RAS/IFU; `84a2577`/`dc97c65` — clean coverage/41-test/246 sweep docs; `81947cd`/`a062fde`/`42b7820` — reviewer-5/links; `fd739c4` — formal retriage; `eddb118` — M7 report/checklist; `a5a8128` — CG-09 config-aware; `e733db5` — formal EXU FV-010; `0e6c52c` — coverage round2/A-035; `b15de4d` — formal sync; `9232b25` — M6 48-test re-run; `1d5d84d` — I-side TB fix/A-028; `914889b` — C29/CFG-14 X-sweep; `2e8b8ff` — reviewer-9 fixes; `2a91266` — цикл 4/5 coverage closure (4+1 directed-тест, CG-10 benchmarks, model fix, 67-прогон; RTL identical).

**Команды воспроизведения** (из корня; детали — [`scripts.md`](../tb/uvm/bp/docs/tb/scripts.md)):

```bash
# L1 / core UVM
./scr1/tb/uvm/bp/run.sh build && ./scr1/tb/uvm/bp/run.sh run UVM_TESTNAME=bp_smoke
./scr1/tb/uvm/bp/run.sh run UVM_TESTNAME=bp_sva_directed
./scr1/tb/uvm/bp/run.sh run UVM_TESTNAME=bp_stress_test SEED=7 CYCLES=1000000
./scr1/tb/uvm/core/run.sh build && ./scr1/tb/uvm/core/run.sh run <abs>/bpu_safe.hex PRELOAD
# L2 / ISA / sweep
./scr1/sim/bpu_l2/build_l2.sh
./scr1/sim/bpu_l2/run_l2.sh -b scr1/build/l2 -t scr1/build/bpu_tests
bash scr1/sim/bpu_l2/run_isa.sh -b scr1/build/l2 -t scr1/build/isa_tests
bash scr1/sim/bpu_l2/run_l2_sweep.sh
# coverage / performance / config / codecov (циклы 4–5: 67-прогон, 704/962)
# prerequisite: bash scr1/sim/run_perf.sh (строит perf-образы P01–P05/lfsr)
PERF_TESTS_DIR=$PWD/scr1/build/perf/tests ./scr1/tb/uvm/core/run_cov.sh -o /tmp/uvm_cov -w /tmp/uvm_cov_work
bash scr1/sim/bpu_l2/run_l2_sweep.sh                    # 6 dmem × 53 = 318
for pat in FFFFFFFF 55555555 AAAAAAAA 7FFFFFFF FFFFFEFE 00000000; do
  for t in bpu_redirect_occ bpu_trap_q0 bpu_trap_q4 bpu_misfetch_occ; do
    IMEM_PATTERN=$pat bash scr1/sim/bpu_l2/run_l2.sh -n $t; done; done   # imem 6×4 = 24
bash scr1/sim/run_perf.sh            # строит perf-образы; нужен для run_cfg.sh
bash scr1/sim/run_cfg.sh -p 4 -j 5 && bash scr1/sim/run_cfg_cg09.sh -p 3
bash scr1/sim/run_codecov.sh --with-isa
# formal
cd scr1/bpd_docs/formal && ./run_formal.sh
./run_integration.sh && DEPTH=10 ./run_integration.sh
```

**Ограничения инструментов.** xsim 2023.2: `cover property` не исполняется (XSIM 43-4127) → процедурные счётчики; `--relax` для baseline IFU; `IMEM_STALL` работает после TB `imem_hready` fix (`tb/uvm/core/scr1_memory_tb_ahb.sv`); UVM core scoreboard — legacy ISS. Verilator 5.055: 2-state; `--coverage-fsm` — Internal Error (`toUQuad with 4-state 1'bx`, `scr1_memory_tb_ahb.sv:55`); AHB TB всегда `HRESP=OKAY`; codecoverage ≠ xsim `-cc`/MC/DC. Yosys 0.71/z3 5.4.1: 2-state; unit-scope `SCR1_RAS_DEPTH`; нет `sby`/других SMT; `->` в immediate assert не поддержан (`!A || B`); default sizes — timeout. Прочее: `bpu_stress` в core UVM требует `TEST_TIMEOUT_NS=4000000` (проходит с `-a`; default без stress); offline `bpsim`, Embench/CoreMark не запускались; gshare выключен.

---

## 10. Sign-off block

| Роль | Подпись | Дата | Статус |
|---|---|---|---|
| Prepared by — verification lead, SCR1 BPU | Verification BPU SCR1 | 2026-12-18 | Отчёт подготовлен (draft; не sign-off) |
| Reviewed by — verification reviewer | — | — | **Pending** (условие (g)) |
| Design owner / project owner | — | — | **Pending** (CO-01, waiver co-approval, F18/A-05) |
| Formal engineer | — | — | **Pending** (M4 disposition) |

**Заявление.** Отчёт подготовлен verification lead и фиксирует фактические результаты на
baseline `bpd@8b25359` / verification data commit `2a91266` (циклы 4–5: 4+1 directed-тест,
`bpu_overlap_rvi`, model fix; 67-прогон; M6 re-run `9232b25`; I-side `1d5d84d`; X-sweep fix
`5312897`; formal EXU `e733db5`; M7 sync `7ec692e`; 2026-12-18). Он **не является
sign-off** и не может использоваться как подтверждение готовности релиза: M2, M4, M6, M7
открыты; M3 и M5 закрыты не полностью/с оговорками; CO-01 owner sign-off отсутствует;
138 proposed waiver не одобрены; 120 бинов coverage не закрыты (default 67-прогон; CG-06
95/97 = 97.9% при 25 waivers; CG-09 config-matrix merged 31/34, 0 reachable remaining); code-coverage targets не
достигнуты; FV-010 bounded d4/5 (не unbounded), default sizes/4-state/FV-016/F-014 safe-class открыты; финальный clean-tree regression на release
commit не выполнялся. Sign-off рекомендуется **отложить** до выполнения §7.4 (a)–(g).
