# C31INT_REPORT — интеграция C31/OI-03 (P2) в baseline и полный re-baseline

**Worktree:** `/home/toast/pvo_c31int` (detached HEAD `89154fe`, design baseline `bpd@8b25359`).
**Дата:** 2026-12-20. Коммитов/push нет; main и другие worktree не тронуты.
**Статус:** C31/OI-03 **Integrated / Closed (P2)**; baseline **58 тестов / 72 прогона**;
D-01/OI-11 и D-02/OI-13 остаются OPEN, sign-off — **NOT READY**.

## 1. Что применено

- `git apply scr1/bpd_docs/proposals/c31.patch` (sha256 `3117082f…d1d6`, 7 файлов, 722 строки):
  изменены 4 ISS/TB файла — `scr1/sim/rvfi_coverif/rv32_iss.c`, `rv32_iss.h`,
  `scr1/sim/bpu_l2/iss_main.c`, `scr1/tb/uvm/core/dpi_iss.c`; добавлены 3 теста —
  `scr1/sim/tests/bpu/bpu_irq_soft.S`, `bpu_irq_ext.S`, `bpu_irq_timer.S`.
- `git diff -- scr1/src` **пуст** (RTL не изменялся; `git diff 8b25359 -- scr1/src` пуст).
- ISS IRQ model: `irq_pending`/`rv32_set_irq()`, тихий вход в IRQ (без RVFI trap-записи),
  приоритет ext(11)>soft(3)>timer(7), direct/vectored `mtvec`, `mepc/mcause/mtval/mstatus`,
  минимальная IPIC-модель line0; `iss_main.c`/`dpi_iss.c` отслеживают SIM soft/ext
  (`0xF0000200`/`0xF0000100`) и timer `mtimecmp` (`0x00490010/14`, MTIP=`mtimecmp==0`), не
  пишут SIM/timer в RAM (исправлена порча `mem[0x200]` в `dpi_iss.c`), в core UVM включён
  `full_traps`.

## 2. Полный re-baseline (58 тестов; 55 + 3 IRQ; RTL baseline)

| Прогон | Команда / лог | Результат |
|---|---|---|
| L2 full-trap, 58 | `run_l2.sh -b /tmp/c31int_l2 -t /tmp/c31int_bpu` → `/tmp/c31int_l2_full.log` | **58/58 PASS**, 0 mismatches, MEM identical |
| L2 dmem sweep 6×58 | `run_l2_sweep.sh -b /tmp/c31int_l2 -t /tmp/c31int_bpu` → `/tmp/c31int_dmem_sweep.log` | **348/348 PASS** (58/58 на каждом из 6 паттернов) |
| L2 imem sweep 6×58 | `SWEEP_IMEM=1 SWEEP_PATTERNS="FFFFFFFF" SWEEP_IMEM_PATTERNS="FFFFFFFF 55555555 AAAAAAAA 7FFFFFFF FFFFFEFE 00000000" run_l2_sweep.sh …` → `/tmp/c31int_imem_sweep.log` | **345/348**; `bpu_overlap_rvi` FAIL 3/6 (`55555555`, `AAAAAAAA`, `00000000`) — **D-01/OI-11**; 57/58 тестов проходят все 6 (342/342); **новые 3 IRQ-теста PASS все 6**; 0 других FAIL |
| ISA 56 | `run_isa.sh -b /tmp/c31int_l2 -t /tmp/c31int_isa` → `/tmp/c31int_isa_run.log` | **56/56 PASS**, 0 mismatches, 14 592 instr, 68 trap, 56/56 memory |
| Core UVM coverage, 72 | `PERF_TESTS_DIR=/tmp/cg10_perf TESTS_DIR=/tmp/c31int_bpu ALLOW_COMMIT_MISMATCH=1 run_cov.sh -o /tmp/c31int_cov -w /tmp/c31int_cov_work` → `/tmp/c31int_cov.log` | **72/72 PASS** (0 mismatches, UVM_ERROR=0, UVM_FATAL=0, SVA failures=0). `tests.list` = **72** (51 plain-строк без плюсаргов + 3 isa-base с `+BPU_BASE_CYCLES` = 54 обычных + 18 специальных: 9 доп. + 3 special-only misaligned + 6 benchmark); **63 уникальных hex** = 57 BPU non-stress + 6 benchmark; `bpu_irq_soft/ext/timer` PASS |
| Functional coverage | `/tmp/c31int_cov_work/report/cov_summary.txt`, `xcrg_func_cov_report.txt` | **707/962 = 73.49%**, xcrg Score **85.8847**, **138 proposed waivers / 117 remaining**, adjusted **707/824 = 85.80%**, **+0 бинов**; per-CG как baseline: CG-01 63/68, CG-02 77/92, CG-03 122/181, CG-04 66/74, CG-05 92/100, CG-06 96/122, CG-07 34/40, CG-08 36/39, CG-09 12/34 (default-run), CG-10 41/136, CG-11 20/25, CG-12 13/13, CG-13 35/38 |
| X-sweep full | `TESTS_DIR=/tmp/c31int_bpu ./scr1/sim/run_x4.sh all --build --jobs 4 --out-base /tmp/x4_c31int` → `/tmp/c31int_x4.log`, `/tmp/x4_c31int/summary.txt` | L1 **130/0** PASS; core **64/64 PASS** (54 plain + 10 special; 57/58 тестов, `bpu_stress` excluded), xfail=0, SVA 0, UVM 0; 117 007 instr, 145 099 cycles, 1 437 492 X-checks, 145 251 inj cycles; **`bpu_irq_*` PASS** (soft 280/375/3614, ext 371/522/4973, timer 246/319/3070) |
| Config matrix | `TESTS_DIR=/tmp/c31int_bpu PERF_TESTS_DIR=/tmp/cg10_perf run_cfg.sh -o /tmp/c31int_cfg -p 4 -j 5` → `/tmp/c31int_cfg.log` | **52/52 configs PASS**, `failures=0`, `micro_bad=0`, `repeat_match=yes` у всех 52, **208 s**; CFG-01/02/09/12 **58/58**; CFG-13 **28/28** (25 + 3 IRQ; 30 исключены); CFG-15 6/6 × 37; microbenchmark-числа CFG-01/02/09/10/11/12/Q2OFF совпадают с baseline (M5 не затронут) |
| CG-09 | `BPU_TESTS_DIR=/tmp/c31int_bpu CFG_SRC_ROOT=/tmp/c31int_cfg run_cfg_cg09.sh -o /tmp/c31int_cg09 -p 3` → `/tmp/c31int_cg09.log` | **13/13 PASS**, `failures=0`, merged **31/34** (3 structural proposed waivers), all-on `sva_state=full` ×6, ~3m24s |
| Code coverage | `TESTS_DIR=/tmp/c31int_bpu ISA_DIR=/tmp/c31int_isa run_codecov.sh -o /tmp/c31int_codecov --with-isa --no-build` → `/tmp/c31int_codecov.log`, `/tmp/c31int_codecov/work/` | **114/114 L2 PASS** (58 BPU + 56 ISA), 2m12s; новые totals ниже; targets §5.3 не met |

### 2.1 Code coverage: новые totals и дельты vs baseline 111/111 (55 BPU + 56 ISA)

| Scope | Line | Branch | Expr | Toggle |
|---|---|---|---|---|
| All instrumented (RTL+TB) | 64.86% (1301/2006) | 58.07% (1284/2211) | 68.06% (1841/2705) | 53.67% (19888/37056) |
| RTL only (`scr1/src/**`) | 63.24% (1082/1711) | 56.53% (1112/1967) | 67.36% (1717/2549) | 53.41% (17964/33636) |
| BPU predictor blocks | 95.35% (41/43) | 95.12% (39/41) | 92.45% (49/53) | **49.70%** (2153/4332) |
| IFU | 94.57% (87/92) | 93.79% (136/145) | 90.35% (309/342) | 74.71% (1920/2570) |
| EXU | 91.21% (83/91) | 88.00% (88/100) | **81.91%** (231/282) | **76.81%** (2544/3312) |
| BPU+IFU+EXU (scope §5.3) | 93.36% (211/226) | 91.96% (263/286) | **87.00%** (589/677) | **64.78%** (6617/10214) |

Delta vs baseline (`/tmp/int_codecov_base/work/file_coverage.csv`): RTL **+23 line** (IPIC +14,
CSR +9), **+28 branch** (IPIC +17, CSR +11), **+25 expr** (IPIC +4, CSR +14, EXU +7),
**+283 toggle** (+50 IPIC, +63 CSR, +8 EXU, +128 timer, +24 top, +4 core_top, +2 BTB,
+4 top_ahb); TB +2 line/+2 branch/+12 toggle. BPU toggle 2151→2153 (+2, BTB 977→979/2464),
EXU expr 224→231, EXU toggle 2536→2544, IFU без изменений. `uncovered.txt` sha256
`22d4aa32…` (EXU expr −7; было `6e73a966…`), `uncovered_toggle.txt` sha256 `bb082249…`.
Цели §5.3 по-прежнему не met (toggle BPU 49.70%, IFU 74.71%, EXU 76.81%, scope 64.78%;
FSM/MC-DC не измерены).

### 2.2 Formal / M5 / не перезапускалось

- **Formal (M4):** не перезапускался — RTL `scr1/src/**` identical; результаты не затронуты.
- **M5:** не перезапускался — RTL identical; M5-числа (`performance.md` §4/§4a) не меняются;
  M5 fixed-RTL числа из `INTEGRATED.md` (`lfsr` 51598, `mix` 26049, `stress` 352611) не меняются.
- **`-a` / off-union CG-10:** не перезапускались. Default 72 прогона измерен: CG-10 41/136.
  Ожидаемо `-a` 73 прогона/64 hex → 44/136; off-union 59/136 = `-a` 73 on + 8 off, off-only
  25/136, default 72 on + 8 off = 57/136 (исторические числа, CG-10 бины те же).
- **Full integrated package на C31-baseline:** не перезапускался. На 58-тестовой baseline
  применение `integrated_full.patch` (combined + 3 SMC + recovery + special) даст **62 теста /
  77 прогонов** (L2 62/62, imem 372/372, dmem 372/372, ISA 56/56, X 69/69, CFG 52/52
  (CFG-13 30/30), codecov 118/118 = 62 BPU + 56 ISA, coverage 707/962/85.8847/138/117/85.80%)
  — ожидается, не проверено. Валидированные числа `INTEGRATED.md` (59/74, L2 59/59, imem
  354/354, X 66/66, codecov 115/115, CFG-13 27/27) относятся к **pre-C31** baseline 55 тестов.
  Минимальный 56/71 (combined+recovery без SMC) и combined 55/58-set числа — historical
  pre-C31, без изменений.
- **IPIC/timing caveat C31:** `SCR1_IPIC_EN` требует разрешения IPIC line0 (CSR 0xBF6/0xBF7)
  для внешнего IRQ; `mtime` не моделируется (только MTIP по `mtimecmp==0`); store→IRQ при
  MIE=1 микроархитектурно зависим (тесты используют arm при MIE=0 + `csrsi`); vectored
  `mtvec`/NMI/debug/WFI/late-reset с pending IRQ не проверялись.

## 3. Синхронизация документации

Обновлены (24 modified файла + 3 новых теста; `git diff --stat` — см. §4):

- `scr1/bpd_docs/`: `verification_report.md`, `verification_plan.md`,
  `verification_checklist.md`, `config_matrix.md`, `code_coverage.md`, `x4_xcheck.md`,
  `performance.md`, `isa_tests.md`, `formal/REPORT.md`,
  `proposals/{C31,README,INTEGRATED,COMBINED,RECOVERY}.md`.
- `scr1/tb/uvm/bp/docs/`: `environment.md`, `test_conditions.md`, `assertions.md`,
  `verification_questions.md`, `tb/bp_coverage.md`, `tb/scripts.md`.
- Статусы: C31/OI-03 — Integrated/Closed (P2); BPU-T-C31 Implemented; A-03 update — SIM/IPIC
  IRQ generation в baseline; `proposals/c31.patch`/`C31.md` оставлены как historical artifact
  (C31.md status «Integrated in baseline (commit pending)»); D-01/OI-11 и D-02/OI-13 —
  OPEN; B10 — P2 open; M2/M4/M6/M7 — OPEN/PARTIAL; NOT READY FOR SIGN-OFF.
- Числа: 55→58 тестов, 55/55→58/58, 69→72 прогона, 69/69→72/72, 60→63 уникальных hex,
  dmem 330/330→348/348, imem 327/330→345/348, X 61/61→64/64, codecov 111/111→114/114,
  CFG-13 25/25→28/28, CFG-01/02/09/12 55/55→58/58, 43+12→46+12, 54 BPU non-stress→57,
  51 обычный→54 (51 plain + 3 isa-base), 27 новых→30, toggle/EXU/scope codecov numbers,
  X4 агрегаты; evidence paths `/tmp/m6d_*` заменены на `/tmp/c31int_*` для текущего прогона.
- Исторические числа (53/48/56/59/74/71, combined 55-/58-set, full integrated, pre-C31
  cycle-6 55/69) сохранены; ключевые historical fix-A/combined числа восстановлены после
  массовой замены (55/55, 330/330, 327/330, 69/69, 61/61, 55-набор без recovery) с пометкой
  pre-C31. Link-check: **401 ссылка, 0 broken**.

**Остаточные старые числа** — только исторические/явно помеченные контексты: cycle-6
55/69/60/111/61/25/330/327; 53-set 53/53/318/315/318/109/59/25; 48-set; combined 55/58-set
(«+3 SMC»), 56/71, 59/74; fix-A snapshot 55/55/330/330/327/330/69/69/61/61 (pre-C31);
`-a` 70/61 историческое в `bp_coverage.md` (cycle-6) и т.п. В актуальных baseline-числах
старых значений нет.

## 4. Изменённые файлы и артефакты

- **Deliverables:** `/home/toast/pvo_c31int/C31INT_REPORT.md` (этот файл),
  `/home/toast/pvo_c31int/c31int.patch` (diff от `89154fe`: 4 ISS/TB + 3 новых `.S` + 20
  изменённых доков; 27 files changed, 1467 insertions(+), 725 deletions(-); sha256
  `652682dc2082d12885bbb0bfe9c1a5d174b2ea23cf8ed5efdcd9795235a13321`; untracked
  `git add -N` → `git diff` → `git reset`; `git apply --check` и `git apply` на чистом
  архиве `89154fe` — OK, применённое дерево побайтно совпало с worktree для всех 27 файлов).
- **Полный список изменённых доков:** см. `git status --short` / §3.
- **Логи:** `/tmp/c31int_l2_full.log`, `/tmp/c31int_dmem_sweep.log`,
  `/tmp/c31int_imem_sweep.log`, `/tmp/c31int_isa_run.log`, `/tmp/c31int_cov.log`,
  `/tmp/c31int_cov_work/`, `/tmp/c31int_x4.log`, `/tmp/x4_c31int/summary.txt`,
  `/tmp/c31int_cfg.log`, `/tmp/c31int_cfg/`, `/tmp/c31int_cg09.log`, `/tmp/c31int_cg09/`,
  `/tmp/c31int_codecov.log`, `/tmp/c31int_codecov/work/`;
  сборки: `/tmp/c31int_l2`, `/tmp/c31int_bpu` (58 hex), `/tmp/c31int_isa` (56 ISA),
  `/tmp/c31int_cov`, `/tmp/c31int_codecov`, `/tmp/x4_c31int`, `/tmp/c31int_cfg`,
  `/tmp/cg10_perf` (6 benchmark hex из `/tmp/int_perf/tests`).
- **Верификация патча:** `git apply --check c31int.patch` на чистом архиве `89154fe` — OK;
  `git diff -- scr1/src` пуст; ссылки — 0 broken.

## 5. Рекомендация

Lead: применить `c31int.patch` в main (после ревью); C31/OI-03 закрыть как Integrated (P2);
D-01/OI-11 и D-02/OI-13 остаются открытыми (design-owner decision/fix) — sign-off по-прежнему
невозможен до их закрытия/решения. После применения D-01/D-02 пакета — полный re-run на
C31-baseline (ожидается 62 теста/77 прогонов, 118/118 codecov, X 69/69, CFG-13 30/30).
