# INT2 — полный интегрированный owner-пакет на C31-baseline (62 теста / 77 прогонов)

> **APPLIED/INTEGRATED on the verification baseline (2026-12-24):** the package is now
> integrated — RTL in `bpd` `7c15546` (`1 defect early`, D-01/OI-11) and `7781aa6`
> (`2 flush table`, D-02/OI-13), merged by `b91cee9`; verification collateral (model,
> assertions, formal, scripts, 4 new tests + special `bpu_overlap_rvi_imemwait0`) in
> `f9eeb05`. Clean regression on `f9eeb05` **PASS** — see [`FIXINT.md`](FIXINT.md):
> 62 tests / 77 core runs (67 unique hex), **707/962 = 73.49%**, score **85.8847**,
> **138/117**, adjusted **85.80%**; L2 62/62, imem 372/372, dmem 372/372, ISA 56/56, core
> 77/77, X 69/69 (+L1 130/0), matrix 52/52 (CFG-13 30/30), CG-09 13/13 → 31/34, codecov
> 118/118 (Verilator provisional), formal PASSED; optional `-a` **78/78 → 710/962 = 73.80%,
> 86.0599, CG-10 44/136, 114 remaining, 86.17%**. **The `-a` / off-union runs were not
> re-executed in the clean `f9eeb05` run** (only the default 77-run set was); this file and
> `integrated_c31.patch` are retained as the **historical validation record** for the
> C31-baseline `0e5f86b` package. The verdict/status fields below describe that historical
> validation run, not a new proposal.

**Historical validation worktree:** `/home/toast/pvo_int2` (detached HEAD `0e5f86b` = C31-integrated baseline 58 тестов/72 прогона).
**Историческая валидация:** `0e5f86b` + `integrated_c31.patch`; на момент валидации коммитов/push не было и RTL существовал только как proposal (сейчас пакет применён/интегрирован — см. верхний блок). **Дата:** 2026-12-20.
**Артефакты:** этот отчёт и `integrated_c31.patch` (historical validation artifacts); 8 новых тестов тогда были untracked в рабочем дереве, теперь в `f9eeb05`.

---

## 1. Применённый пакет и `integrated_c31.patch`

1. На `0e5f86b` применён `scr1/bpd_docs/proposals/integrated_full.patch`
   (sha256 `3b385e24d44ae4ee0af8e2ccb83fba855e9be215df5894f0cfc18d4abf40cf02`, 1040 строк,
   23 файла = 15 modified tracked + 8 new test files): `git apply --check` OK, `git apply` без
   конфликтов. Содержимое = combined D-01+D-02 fix A (RTL/formal/UVM/model) + 3 SMC-регрессии
   `bpu_smc_btb*` + recovery `bpu_steer_rvc_misfetch` + special
   `bpu_overlap_rvi_imemwait0` + правки `run_x4.sh`/`run_cov.sh`.
2. **Счётчики скриптов под C31-baseline.** `run_x4.sh` после пакета содержал pre-C31 комментарии
   «63-run (52 plain + 11 special)»; обновлено на фактические **69-run (58 plain + 11 special)**
   (3 места: header, `--tests`, `build_default_list`). Список динамический; план проверен:
   `/tmp/x4_int2/tests.list` = 69 строк, 58 без plusargs + 11 special, 61 уникальный hex.
   `run_cov.sh`: захардкоженных общих счётчиков нет (только специальный entry + `PLAIN_ALSO`
   `bpu_overlap_rvi`); фактический план `tests.list` = **77 прогонов / 67 hex** (см. §3.1).
3. **`integrated_c31.patch`** сгенерирован как diff от `0e5f86b`:
   `git add -N <8 new tests>; git diff > integrated_c31.patch; git reset`.
   - sha256 **`1e4b808a6ecafa1fdc7c5dd8ac610762085bc66fe27e83b0e6dcfa9c70c8396b`**;
   - `git apply --stat`: **23 files changed, 568 insertions(+), 43 deletions(-)** (15 tracked +
     8 new tests; включает обновление комментариев `run_x4.sh`; 4 ISS/TB + 3 C31-теста уже в
     baseline `0e5f86b` и в diff не входят);
   - `git apply --check` на чистом архиве `0e5f86b` (`git archive 0e5f86b` → `/tmp/int2_applycheck2`):
     **OK**;
   - `git -C /home/toast/pvo_int2 diff --stat` (tracked, после `git reset`): 15 files,
     161 insertions(+), 43 deletions(-).
   - Состав: RTL 4 (`scr1_pipe_{btb,exu,ifu,top}.sv`), formal 3 (`fv_{btb,exu,ifu}.sv`),
     UVM/TB/model/scripts 8 (`bp_core_assertions.sv`, `bp_pred_pkg.sv`, `bp_ref_pkg.sv`,
     `bp_x_leaf_tb.sv`, `tb_bp_top.sv`, `core/tb_top.sv`, `core/run_cov.sh`, `sim/run_x4.sh`),
     новые тесты 8 (`bpu_smc_btb.S/.ld`, `bpu_smc_btb_cond.S/.ld`, `bpu_smc_btb_rvclo.S/.ld`,
     `bpu_steer_rvc_misfetch.S/.ld`).
4. **RTL/formal/model идентичны combined.patch.** Проверено: `0e5f86b` + `combined.patch`
   (`/tmp/int2_combined_check`) даёт побайтно те же 4 RTL-файла (sha256 совпали), а также те же
   `fv_btb.sv`, `bp_core_assertions.sv`, `core/tb_top.sv`. Значит M5-числа fixed RTL
   (`INTEGRATED.md` §7, `performance.md` §4a) применимы без перезапуска.

---

## 2. Итоговый вердикт

**Все гейты, которые запускались, PASS; ни один гейт не упал.**
Фактические числа на C31-baseline с пакетом: **62 теста**, **77 core-UVM прогонов** (67 уникальных
hex), **707/962 = 73.49%**, score **85.8847**, **138/117**, adjusted **85.80%**, **+0 бинов**;
L2 **62/62**; imem **372/372**; dmem **372/372**; ISA **56/56**; X-sweep core **69/69** (+ L1
**130/0**); config matrix **52/52** (CFG-01/02/09/12 **62/62**, CFG-13 **30/30**, CFG-15 37×6/6);
CG-09 **13/13 → 31/34**; code coverage **118/118** (62 BPU + 56 ISA); formal leaf/EXU/IFU **PASSED**;
M5 не перезапускался (RTL identical combined).

| Гейт | Результат | Основной лог |
|---|---|---|
| Сборка тестов | 62 BPU (50 рукописных + 12 random) + 56 ISA | `/tmp/int2_build_tests.log`, `/tmp/int2_build_isa.log` |
| L2 full-trap + memory | **62/62 PASS**, 0 mismatches, MEM identical | `/tmp/int2_l2.log` |
| imem sweep (6 паттернов × 62) | **372/372 PASS** (6/6 pattern runs) | `/tmp/int2_imem_sweep.log` |
| dmem sweep (6 паттернов × 62) | **372/372 PASS** (6/6 pattern runs) | `/tmp/int2_dmem_sweep.log` |
| ISA lock-step | **56/56 PASS**, 0 mismatches | `/tmp/int2_isa_run.log` |
| Core UVM (77 прогонов) | **77/77 PASS**, 0 UVM_ERROR/FATAL, 0 SVA failures, 0 mismatches | `/tmp/int2_cov.log`, `/tmp/int2_cov_work/` |
| X-sweep L1 | **PASS** checks=130 fail=0, SVA 0 | `/tmp/int2_x4.log`, `/tmp/x4_int2/logs/l1_x_leaf.log` |
| X-sweep core | **69/69 PASS**, xfail=0, SVA 0, inject=1 | `/tmp/int2_x4.log`, `/tmp/x4_int2/summary.txt` |
| Config matrix | **52/52 PASS**, failures=0, micro_bad=0, repeat=yes (216 с) | `/tmp/int2_cfg.log`, `/tmp/int2_cfg/` |
| CG-09 | **13/13 PASS**, merged **31/34**, failures=0 | `/tmp/int2_cg09_clean.log`, `/tmp/int2_cg09/` |
| Code coverage | **118/118 L2 PASS** (62 BPU + 56 ISA), exit 0 | `/tmp/int2_codecov.log`, `/tmp/int2_codecov/work/` |
| Formal leaf | **PASSED**: covers **59/59** (11+10+8+10+10+10), mutations **4/4** | `/tmp/int2_formal_leaf.log` |
| Formal EXU | **PASSED** (bounded): BMC depth 4, covers **32/32** (d5), mutations **7/7** | `/tmp/int2_formal_exu.log` |
| Formal IFU | **PASSED** (bounded): BMC depth 8, covers **17/17** (d10), mutations **2/2** | `/tmp/int2_formal_ifu.log` |
| M5 | **не перезапускался** (RTL identical combined; см. §3.9) | `INTEGRATED.md` §7, `performance.md` §4a |

---

## 3. Детали фактических результатов

### 3.1 Набор тестов и прогонов (факт)

- `build_bpu_tests.sh -o /tmp/int2_bpu`: **62 теста** (50 рукописных incl. `bpu_stress` + 12 random;
  baseline 58 + 3 SMC + recovery).
- `build_isa_tests.sh -o /tmp/int2_isa`: **56 ISA**.
- **Core UVM `tests.list` = 77 строк, 67 уникальных hex** (`/tmp/int2_cov_work/tests.list`):
  - 67 hex = **61 BPU non-stress + 6 benchmark** (`p01_loops`, `p02_pattern`, `p03_callret`,
    `p04_sort`, `p05_lfsr`, `p05_mix`; `bpu_stress` в default-набор не входит);
  - по формату `tests.list`: **55** записей без plusargs (plain) + **22** с plusargs:
    10 дополнительных special-прогонов на существующих hex (`bpu_ras` ×3, `bpu_reset_trained`,
    `bpu_reset_steered`, `bpu_safe` ×3, `bpu_fencei`, `bpu_overlap_rvi_imemwait0`) +
    3 special-only (`bpu_trap_misalign_t2`, `bpu_trap_misalign_other`,
    `bpu_trap_store_misalign`) + 3 ISA-base replacement (`bpu_rvc_loop`, `bpu_alias_loop`,
    `bpu_misfetch`) + 6 benchmark;
  - в терминах постановки (58 plain + 19 special): 58 = 55 plain + 3 special-only;
    19 = 10 дополнительных + 3 ISA-base + 6 benchmark. Итого 77 = 58 + 19.
- Новые тесты в наборе: `bpu_smc_btb`, `bpu_smc_btb_cond`, `bpu_smc_btb_rvclo`,
  `bpu_steer_rvc_misfetch` (plain) и special `bpu_overlap_rvi_imemwait0`; C31 `bpu_irq_soft/ext/timer`
  входят как plain.
- X-sweep plan (`/tmp/x4_int2/tests.list`): **69 = 58 plain + 11 special**, **61 уникальный
  non-stress тест**; `bpu_stress` исключён (таймаут-конвенция), новые 4 теста и
  `bpu_overlap_rvi_imemwait0` включены.

### 3.2 L2 / wait-state sweeps / ISA

- **L2 full-trap**: 62/62 PASS, у всех 62 `0 mismatches` и `MEM PASS: 262144 words identical`.
- **imem sweep**: 6 паттернов `FFFFFFFF, 55555555, AAAAAAAA, 7FFFFFFF, FFFFFEFE, 00000000`
  × 62 = **372/372 PASS**, `L2 sweep summary: 6 pattern runs passed, 0 failed`.
  **D-01 fix подтверждён:** `bpu_overlap_rvi` PASS во всех 6 imem-паттернах (на C31-baseline без
  fix было 3/6: FAIL на `55555555/AAAAAAAA/00000000`). Также `bpu_steer_rvc_misfetch`,
  `bpu_smc_btb*` PASS во всех 6.
- **dmem sweep**: 6 паттернов × 62 = **372/372 PASS** (6/6 pattern runs).
- **ISA**: 56/56 PASS, 0 mismatches (full-traps ISS с IRQ-моделью C31 не сломан).

### 3.3 Core UVM (77 прогонов, CFG-01 all-on)

- **77/77 PASS**; во всех 77 логах `UVM_ERROR : 0`, `UVM_FATAL : 0`,
  `BPU_SVA_SUMMARY CORE failures=0`, `0 mismatches` (проверено по всем логам
  `/tmp/int2_cov_work/logs/*.log`). Суммарно 295 105 инструкций (`BPU_SVA_PERF CORE instret`).
- Новые/ключевые прогоны (cycles/instret/mispred из `BPU_COV_SUMMARY`):
  - `bpu_smc_btb`: 120/83/5; `bpu_smc_btb_cond`: 121/83/6; `bpu_smc_btb_rvclo`: 119/82/5;
  - `bpu_steer_rvc_misfetch`: 103/73/4;
  - `bpu_overlap_rvi_imemwait0`: 247/92/6 (PASS; plain `bpu_overlap_rvi`: 141/93/6 — оба в наборе);
  - `bpu_irq_soft`: 375/281/6; `bpu_irq_ext`: 522/372/7; `bpu_irq_timer`: 319/247/4 — PASS.
- Benchmark-прогоны (M5 fixed-RTL контр-числа, `+1` к Verilator L2): `wl_loops` cycles=30375,
  `wl_pattern`=23537, `wl_callret`=36916, `wl_sort`=59509, **`wl_lfsr`=51599**,
  **`wl_mix`=26050** — совпадают с fixed-RTL значениями `INTEGRATED.md` §7.
- **Merged functional coverage (xcrg, 77 tests): 707/962 = 73.49%, Coverage Score 85.8847**;
  **138 proposed / 117 remaining**, reachable 824, adjusted **707/824 = 85.80%** — bin-набор
  совпадает с baseline, **+0 бинов**, новые waivers не требуются.
  Отчёт: `/tmp/int2_cov_work/report/xcrg_func_cov_report.txt`, `cov_summary.txt`.

| CG | covered/total | bin % | score % |
|---|---:|---:|---:|
| cg_pred_fetch | 63/68 | 92.65 | 94.39 |
| cg_head_predict | 77/92 | 83.70 | 91.35 |
| cg_resolve_train | 122/181 | 67.40 | 86.42 |
| cg_steer | 66/74 | 89.19 | 94.35 |
| cg_ras | 92/100 | 92.00 | 90.45 |
| cg_redirect | 96/122 | 78.69 | 89.32 |
| cg_alias | 34/40 | 85.00 | 94.64 |
| cg_ifu_if | 36/39 | 92.31 | 94.17 |
| cg_config | 12/34 | 35.29 | 38.89 |
| cg_perf | 41/136 | 30.15 | 58.00 |
| cg_reset_init | 20/25 | 80.00 | 88.89 |
| cg_err_neg | 13/13 | 100.00 | 100.00 |
| cg_ibtb | 35/38 | 92.11 | 95.62 |
| **TOTAL** | **707/962** | **73.49** | **85.8847** |

- Восстановленные recovery/special бины подтверждены в merged-отчёте:
  `x_head_class_action` `cond_rvc|steer_misfetch` hit=**1**; `x_occ_high` `q0|h1` hit=**5**;
  `x_head_class_action` 23/32 covered, `x_reason_pcoff` 14/16 covered (включая `steer_misfetch×p2`).
  Без recovery+special интегрированный набор давал бы 704/962.

### 3.4 X-sweep (4-state + X-inject)

- **L1**: `BPU_X_LEAF_SUMMARY checks=130 fail=0 cycles=16 inj_cycles=17 gated_btb_x=2 gated_ibtb_x=2
  gated_btf_x=3`; `BPU_SVA_SUMMARY L1 failures=0`; `X4 RESULT L1 PASS`.
- **Core**: **69/69 PASS**, `pass=69 fail=0`; во всех 69 `xfail=0`, `SVA failures=0`,
  `inject=1`, `inj_cycles>0` (X4_MONITOR присутствует в 69 core-логах). Агрегаты по summary:
  **1 390 854 X-checks**, **138 905 cycles**, **117 416 instructions**, 139 067 inj_cycles.
- Новые/ключевые: `bpu_smc_btb` (82 instr, cycles=120, xchecks=978), `bpu_smc_btb_cond`
  (82, 121, 988), `bpu_smc_btb_rvclo` (81, 119, 968), `bpu_steer_rvc_misfetch` (72, 103, 846),
  `bpu_overlap_rvi_imemwait0` (92, 247, 1866), `bpu_overlap_rvi` (92, 141, 1178),
  `bpu_irq_{soft,ext,timer}` PASS.
- `bpu_stress` в X4 не входит (таймаут-конвенция; L2/codecov/M5 его покрывают).

### 3.5 Config matrix (52 конфигурации)

- **52/52**: `build_ok=1` (52), `smoke=PASS` (52), `failures=0`, **`micro_bad=0`** у всех 52
  (`*/result.txt`), `repeat_match=yes` у всех 52, `stream_vs_cfg01=identical` у 51 + CFG-13 `n/a` (CFG-01 сам с собой identical);
  elapsed **216 с** (`run_cfg: elapsed=216s configs=52 failures=0`).
- **CFG-01/02/09/12: 62/62** каждый (cycles 696/1093/696/697, mispred 3/0/3/3).
- **CFG-13 (RV32IM, no RVC): 30/30** (cycles 694, mispred 3) — факт: 25 RVC-free базовых +
  3 `bpu_irq_*` + `bpu_smc_btb` + `bpu_smc_btb_cond`; `bpu_smc_btb_rvclo` (содержит `c.j`/`c.nop`)
  и recovery `bpu_steer_rvc_misfetch` (`.word 0xE00900E3`) автоисключены (отфильтрованы сборкой
  под `-march=rv32im_zicsr_zifencei`). Список: `/tmp/int2_cfg/CFG-13/tests_rv32im/` (30 hex),
  `count.txt=30`.
- **CFG-15-00..36: 37 × 6/6 = 222/222** PASS; остальные 10-тестовые конфиги — 10/10.
- Fixed-RTL microbench (CFG-01): `p05_lfsr` 51598, `p05_mix` 26049, `bpu_stress` 352611;
  агрегаты 227 980 / 580 591; CFG-12: mix 27681, lfsr 69596 (+13.81%, triaged), stress 426986 —
  совпадает с fixed-RTL числами `INTEGRATED.md` §7.1.
- Примечание: комментарии в `run_cfg.sh` (55/25 в шапке) остались pre-C31; фильтр динамический,
  факт 30/30. Сам `run_cfg.sh` в пакет не входит и не менялся.

### 3.6 CG-09 (ручной/config coverage)

- **13/13 PASS** (`CFG-01..12`, `CFG-RAS8`), all-on конфиги `sva=full`, off/partial `sva=disabled`;
  merged **31/34** bins (9 coverpoints 22/22 + 3 crosses 9/12; 3 структурных cross
  `x_bpred_dynamic/btb/ras` 3/4 — те же proposed waivers), **`failures=0`**, `CG09_RC=0`.
- Замечание по запуску: первые попытки в `/tmp/int2_cg09.log` были некорректны — сначала не был
  задан `BPU_TESTS_DIR=/tmp/int2_bpu` (скрипт по умолчанию ищет `scr1/build/bpu_tests`), затем
  параллельно работал старый процесс с другим `-o` (`/tmp/int2_cfg_uvm`) и тем же логом, что дало
  интерливинг строк. Старый процесс убит; корректный прогон `-o /tmp/int2_cg09` с
  `BPU_TESTS_DIR=/tmp/int2_bpu CFG_SRC_ROOT=/tmp/int2_cfg -p 3` завершился 13/13 PASS / 31/34,
  после чего выполнен чистый перезапуск `--no-build` в отдельный лог
  `/tmp/int2_cg09_clean.log` (`CG09_CLEAN_RC=0`, 13×PASS reused, merged 31/34, failures=0).
  Итог: `/tmp/int2_cg09/cg09_summary.txt`, `/tmp/int2_cg09/report/xcrg_func_cov_report.txt`.

### 3.7 Code coverage (`run_codecov.sh --with-isa`)

**118/118 L2 PASS** (62 BPU incl. `bpu_stress` + 56 ISA), exit 0; `work/cov` = 118 `.dat`.
Verilator 5.055, `--coverage-line --coverage-toggle --coverage-branch --coverage-expr`.

| Scope | Line | Branch | Expr | Toggle |
|---|---|---|---|---|
| All instrumented points (RTL+TB) | 64.87% (1302/2007) | 58.09% (1285/2212) | 68.13% (1847/2711) | 53.75% (19922/37066) |
| RTL only (`scr1/src/**`) | 63.26% (1083/1712) | 56.55% (1113/1968) | 67.44% (1723/2555) | 53.47% (17992/33646) |
| BPU predictor blocks | **95.45%** (42/44) | **95.24%** (40/42) | **92.86%** (52/56) | **50.16%** (2175/4336) |
| IFU (`scr1_pipe_ifu.sv`) | **94.57%** (87/92) | **93.79%** (136/145) | **90.35%** (309/342) | **74.73%** (1922/2572) |
| EXU (`scr1_pipe_exu.sv`) | **91.21%** (83/91) | **88.00%** (88/100) | **82.11%** (234/285) | **76.83%** (2546/3314) |
| BPU+IFU+EXU (§5.3 scope) | **93.39%** (212/227) | **91.99%** (264/287) | **87.12%** (595/683) | **64.99%** (6643/10222) |

**Важно: totals НЕ совпали с C31-baseline — и не должны были.** C31-baseline (114 тестов,
`unfixed` RTL) давал BPU 95.35/95.12/92.45/49.70, IFU 94.57/93.79/90.35/74.71, EXU
91.21/88.00/81.91/76.81, scope 93.36/91.96/87.00/64.78. В этом прогоне изменились **и RTL**
(пакет = combined fixed RTL: новые точки D-02 flush в BTB, `exu2ifu_fencei`, правки IFU), **и
тесты** (C31 IRQ-тесты добавляют попадания). Фактические дельты C31-baseline → int2:
- `scr1_pipe_btb.sv`: line 7/7→**8/8**, branch 5/5→**6/6**, expr 5/5→**8/8** (все новые точки
  покрыты), toggle 979/2464→**1000/2468** (+21 hit/+4 новых);
- `scr1_pipe_exu.sv`: expr 231/282→**234/285** (+3/+3, все покрыты), toggle 2544/3312→
  **2546/3314** (+2/+2), line/branch без изменений;
- `scr1_pipe_ifu.sv`: toggle 1920/2570→**1922/2572** (+2/+2, новый порт `exu2ifu_fencei_i`),
  line/branch/expr без изменений;
- `scr1_pipe_ibtb.sv`: toggle 285→**286/516** (+1 hit); `scr1_pipe_top.sv`: toggle
  1907/3218→1909/3220 (+2/+2); `tb_l2.sv` +3 и `scr1_memory_tb_ahb.sv` +3 toggle hits.
- Относительно **pre-C31 integrated fixed RTL** (115 тестов, `INTEGRATED.md` §4: BPU toggle 50.12
  (2173/4336), EXU expr 79.65 (227/285), EXU toggle 76.58 (2538/3314), scope 86.09/64.89):
  C31 IRQ-тесты дают **+2 toggle hits в BPU, +7 expr hits и +8 toggle hits в EXU**
  (EXU expr 227→234, EXU toggle 2538→2546, BPU toggle 2173→2175) — RTL-точки те же.
  Т.е. EXU/BPU/IFU hit-числа в этом прогоне = fixed RTL + эффект C31 IRQ-тестов.
- `uncovered.txt` sha256 `abdb845579eeff75e1a516fd78f1708d6c5532d9a0884788cac96bfac02fc784`
  (C31-baseline: `22d4aa32…`); `uncovered_toggle.txt` sha256
  `7d5f6ef2f54ef3dba20cc22de8775fb29582d4ae2ed7e28d6ce2661fd95bfacc` (C31-baseline: `bb082249…`).
  В `uncovered.txt` изменения — только сдвиг номеров строк IFU (+2 из-за комментариев/ifdef) и
  счётчики BTB (7/7→8/8 и т.п.); новых непокрытых line/branch/expr в новом RTL нет.
  SHA и списки: `/tmp/int2_codecov/work/`.
- **§5.3 targets — NOT MET** (как и в baseline): BPU line/branch/expr 100% только после
  unreachable-waiver, toggle 50.16% < 90%; IFU 94.57/93.79/90.35/74.73 < targets; EXU
  91.21/88.00/82.11/76.83 < targets; scope 93.39/91.99/87.12/64.99. FSM не измерялся
  (Verilator 5.055 `--coverage-fsm` internal error), MC/DC не измерялся; waiver-файл не утверждён.

### 3.8 Formal (перезапущен на C31-baseline + пакет; `repo_head=0e5f86b…` в provenance)

- **Leaf** (`run_formal.sh`): **PASSED** — BMC+unbounded k-induction для bht16/btb8/ibtb8/ras2/4/8;
  covers **59/59** (11+10+8+10+10+10); mutations **4/4 CAUGHT**.
- **EXU** (`run_exu_formal.sh`): **PASSED (bounded)** — BMC depth 4 PROVEN(B); covers **32/32**
  (depth 5); mutations **7/7 CAUGHT**.
- **IFU** (`run_integration.sh`): **PASSED (bounded)** — BMC depth 8 `ifu.BMC PROVEN(bounded)`
  (28 218 ms); covers **17/17** depth 10 (403 761 ms); mutations **2/2 CAUGHT**
  (`rvclo_nosteer`, `safe_ends_position`). Итоговая строка лога
  `FORMAL_INTEGRATION: PASSED (bounded BMC depth 8; covers=1 mutations=1; NOT unbounded)` печатает
  счётчики обвязки (1 cover/1 mutation); авторитетны детальные строки `ifu.COV HIT 17/17` и обе
  мутации CAUGHT (как и в `INTEGRATED.md` §5).
- Логи: `/tmp/int2_formal_leaf.log`, `/tmp/int2_formal_exu.log`, `/tmp/int2_formal_ifu.log`.
- Ограничения прежние: default sizes не доказаны; IFU/EXU только bounded; k-induction для IFU/EXU
  не запускался; FV-016 corrupt/non-SMC BTB target limitation остаётся (fix A только flush BTB на
  `fence.i`); formal 4-state X открыт.

### 3.9 M5

- **Не перезапускался** (по заданию и потому что RTL идентичен combined validated): проверено
  побайтно, что 4 RTL-файла совпадают с `0e5f86b + combined.patch` (§1.4). Числа fixed RTL:
  `INTEGRATED.md` §7 / `performance.md` §4a (lfsr 51598, mix 26049, stress 352611; агрегаты
  227980/580591; −20.67%/−24.60%). M5 baseline (`performance.md` §4) не затронут.
- Косвенное подтверждение из 77-прогонного core-UVM: `wl_lfsr` cycles=51599, `wl_mix` cycles=26050,
  `wl_loops=30375`, `wl_pattern=23537`, `wl_callret=36916`, `wl_sort=59509` (= Verilator +1).
- Core-UVM `-a` (stress): **78/78 PASS**, `wl_stress` cycles=**352612** (= 352611 + 1); см. §3.10.

### 3.10 Опционально: `-a` (stress) / off-union

- **`run_cov.sh -a`** (на уже собранном `/tmp/int2_cov`, `-w /tmp/int2_cov_work_a`,
  лог `/tmp/int2_cov_a.log`): **78/78 PASS** (77 + `wl_stress`; 68 уникальных hex),
  0 UVM_ERROR/FATAL, 0 SVA failures, 0 mismatches.
  `wl_stress` (core-UVM): cycles=**352612** (= Verilator fixed 352611 + 1), instret=302578,
  mispred=18754 — подтверждает fixed-RTL M5 stress.
  Merged coverage с stress: **710/962 = 73.80%**, score **86.0599**, `cg_perf` **44/136**
  (было 41/136; stress добавляет **+3 бина CG-10**); остальные CG без изменений; proposed
  waivers 138, reachable 824, remaining **114** (CG-10 92), adjusted **710/824 = 86.17%**.
  Это дополнительный прогон; headline-числа default-набора = 77/77, 707/962, 85.8847.
- **Off-union CG-10** (`P06/P07/P09` full out/deferred, off-union 57/136 / 59/136 из
  `INTEGRATED.md`) **не запускались** — вне timebox; отмечено как не проверенное.

---

## 4. Что не проверялось / ограничения / риски

1. **Synthesis / timing / area / power** на fixed RTL: не запускались (нет Vivado P&R/битстрима);
   это proposal-валидация, не sign-off.
2. **Formal gaps**: см. §3.8 (bounded IFU/EXU, default sizes, FV-016 corrupt/non-SMC, 4-state X).
3. **Functional coverage**: 707/962 = 73.49%, 117 remaining reachable bins (CG-04 1, CG-06 1,
   CG-08 1, CG-09 19, CG-10 95); 138 proposed waivers не утверждены; CG-09 default-run 12/34;
   CG-10 41/136 в default-наборе (44/136 с `-a`; off-union не запускался).
4. **Code coverage §5.3 targets не достигнуты** (§3.7); FSM/MC-DC не измерялись; exclusion-файл
   не утверждён.
5. **Config matrix scope**: CFG-15 — только 6 directed тестов на комбинацию (не все 62);
   CFG-13 — 30 RVC-free тестов (не 25); CFG-16/no-decode и gshare исключены; CFG-12 queue-2
   аномалия `lfsr +13.81%` остаётся triaged, не waived.
6. **X4**: только 4-state simulation (L1 + 69 core-прогонов по 61 уникальному non-stress тесту);
   formal 4-state нет; `bpu_stress` исключён из X4.
7. **M5**: не перезапускался; core-UVM `wl_stress` в default-наборе не входит (только `-a`);
   P06/P07/P09 не запускались.
8. **Документы**: `INTEGRATED.md` (pre-C31 59/74) и `C31INT_REPORT`-ссылки в доках не
   обновлялись в этом worktree — этот отчёт является durable C31-baseline evidence; owner должен
   синхронизировать `INTEGRATED.md`/`verification_report.md`/`code_coverage.md`/`x4_xcheck.md`
   при принятии пакета (M5-доки уже содержат §4a).
9. **Гигиена**: коммитов/push нет; `integrated_c31.patch` + `INT2_REPORT.md` untracked; 8 новых
   тестов untracked; main RTL не изменён.
10. **Замечание по окружению**: `run_cfg.sh` шапка содержит pre-C31 «55/25»; `run_x4.sh` шапка
    обновлена до 69; `run_cov.sh` без захардкоженных totals.

---

## 5. Отличия от pre-C31 evidence (59 тестов / 74 прогона, `INTEGRATED.md`)

| Параметр | pre-C31 (`INTEGRATED.md`) | C31-baseline + пакет (этот отчёт) |
|---|---|---|
| Baseline | 55 тестов / 69 прогонов | **58 тестов / 72 прогона** (C31 IRQ + ISS) |
| Тесты | 59 (47+12) | **62 (50+12)** |
| Core UVM прогоны | 74 (52 plain + 22 special), 64 hex | **77** (55 plain-записей + 22 с args; 67 hex) |
| L2 / imem / dmem / ISA | 59/59, 354/354, 354/354, 56/56 | **62/62, 372/372, 372/372, 56/56** |
| X-sweep | 66/66 (+L1 130/0), 58 unique | **69/69 (+L1 130/0), 61 unique** |
| Config matrix | 52/52; CFG-13 **27/27** | 52/52; CFG-13 **30/30** (25+3 IRQ+smc_btb+smc_btb_cond) |
| CG-09 | 13/13, 31/34 | 13/13, 31/34 |
| Codecov | 115/115 | **118/118** (62+56) |
| Coverage | 707/962, 85.8847, 138/117, 85.80% | **707/962, 85.8847, 138/117, 85.80% (+0)** |
| Codecov totals | BPU 95.45/95.24/92.86/50.12; IFU …/74.73; EXU …/79.65/76.58; scope 93.39/91.99/86.09/64.89 | BPU 95.45/95.24/92.86/**50.16**; IFU …/**74.73**; EXU …/**82.11**/**76.83**; scope **93.39/91.99/87.12/64.99** |
| Formal | 59/4/4; 32/7/7; 17/2/2 | **59/4/4; 32/7/7; 17/2/2** |
| M5 | fixed RTL перемерен | не перезапускался (RTL identical; core-UVM контр-числа совпали) |

Отличия — только ожидаемые следствия C31-интеграции: +3 IRQ-теста, +3 SMC + recovery (62 теста),
+1 special (77 прогонов), imem 3/6 → **6/6** (D-01 fix), CFG-13 27→30, codecov 115→118,
EXU/BPU/IFU hit-числа выросли за счёт IRQ-тестов; coverage/score/waiver-числа идентичны.

---

## 6. Рекомендация owner

**Принять полный пакет на C31-baseline: combined D-01+D-02 fix A RTL/formal/model + 3 SMC
регрессии `bpu_smc_btb*` + recovery `bpu_steer_rvc_misfetch` + special
`bpu_overlap_rvi_imemwait0` + scripts — как 62-тестовый / 77-прогонный набор.**
`integrated_c31.patch` (sha256 `1e4b808a…`) применяется чисто на `0e5f86b` (checked).
Все гейты пройдены: L2 62/62, imem 372/372 (D-01 fix), dmem 372/372, ISA 56/56, core 77/77
(707/962, 85.8847, 138/117, 85.80%, +0 бинов), X 69/69 (+L1 130/0), CFG 52/52 (CFG-13 30/30,
CFG-15 37×6/6, micro_bad=0, repeat=yes), CG-09 13/13 → 31/34, codecov 118/118, formal
leaf/EXU/IFU PASSED; M5 fixed-RTL numbers применимы без перезапуска (RTL identical combined).
До sign-off owner должен: (a) обновить `INTEGRATED.md` (заменить pre-C31 59/74 на 62/77 и
C31-baseline числа этого отчёта), `verification_report.md`/`code_coverage.md`/`x4_xcheck.md`
(codecov totals теперь fixed-RTL + C31-хиты — см. §3.7); (b) решить вопросы waivers (138/117),
§5.3 targets и FV-016; (c) выполнить synthesis/timing/area/power на fixed RTL; (d) закоммитить
пакет обычным review-процессом (этот worktree не коммитил по инструкции).

---

## 7. Артефакты и логи

- `/home/toast/pvo_int2/integrated_c31.patch` (sha256 `1e4b808a6ecafa1fdc7c5dd8ac610762085bc66fe27e83b0e6dcfa9c70c8396b`).
- `/home/toast/pvo_int2/INT2_REPORT.md` (этот файл).
- Сборка: `/tmp/int2_build_tests.log`, `/tmp/int2_build_isa.log`, `/tmp/int2_build_l2.log`;
  `/tmp/int2_bpu/` (62), `/tmp/int2_isa/` (56), `/tmp/int2_l2/`.
- L2/sweeps/ISA: `/tmp/int2_l2.log`, `/tmp/int2_imem_sweep.log`, `/tmp/int2_dmem_sweep.log`,
  `/tmp/int2_isa_run.log`, `/tmp/int2_l2phase.log`.
- Core UVM: `/tmp/int2_cov.log`, `/tmp/int2_cov/`, `/tmp/int2_cov_work/{tests.list,logs/,report/}`;
  опционально `/tmp/int2_cov_a.log`, `/tmp/int2_cov_work_a/`.
- X4: `/tmp/int2_x4.log`, `/tmp/x4_int2/{summary.txt,tests.list,logs/}`.
- Config matrix: `/tmp/int2_cfg.log`, `/tmp/int2_cfg/{cfg_results.csv,summary.md,micro_summary.csv,run.log}`.
- CG-09: `/tmp/int2_cg09_clean.log`, `/tmp/int2_cg09/{cg09_summary.txt,report/,run.log}`;
  грязный лог первых попыток `/tmp/int2_cg09.log` (не evidence).
- Codecov: `/tmp/int2_codecov.log`, `/tmp/int2_codecov/work/{file_coverage.csv,uncovered.txt,uncovered_toggle.txt,coverage_summary.md}`;
  baseline C31: `/tmp/c31int_codecov/work/`.
- Formal: `/tmp/int2_formal_leaf.log`, `/tmp/int2_formal_exu.log`, `/tmp/int2_formal_ifu.log`.
- Apply-check: `/tmp/int2_applycheck2/`, combined-check `/tmp/int2_combined_check/`.

---

## Addendum — опциональный `-a` прогон (78-й прогон, `wl_stress`)

**78/78 PASS** (`COV_A_RC=0`), 0 UVM_ERROR/FATAL, 0 SVA failures, 0 mismatches; 68 уникальных hex;
`wl_stress` cycles=352612 / instret=302578 / mispred=18754. Merged: **710/962 = 73.80%**, score
**86.0599**, `cg_perf` 44/136 (+3 бина), remaining 114 (CG-10 92), adjusted 710/824 = 86.17%.
Лог: `/tmp/int2_cov_a.log`, отчёт: `/tmp/int2_cov_work_a/report/{cov_summary.txt,xcrg_func_cov_report.txt}`.
Default-набор (без `-a`) остаётся 77/77, 707/962, 85.8847.
