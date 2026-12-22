# C31_REPORT — BPU-T-C31 / OI-03 (P2): IRQ-тесты во время предсказания

**Worktree:** `/home/toast/pvo_c31` (detached HEAD `16af645`, design baseline `bpd@8b25359`; RTL `scr1/src/**` не изменялся).  
**Артефакты:** `C31_REPORT.md`, `c31.patch` (7 файлов, 571 insertion / 5 deletions: 4 изменённых ISS/TB файла + 3 новых теста). Коммитов/push нет; main и другие worktree не тронуты.  
**Логи:** `/tmp/c31_*` (см. §6).

## 1. Итог

- В эталонную ISS (`rv32_iss.[ch]`) добавлена модель прерываний: `irq_pending` (MSIP/MTIP/MEIP), `rv32_set_irq()`, чтение `mip`, тихий вход в IRQ в `rv32_step` (без RVFI trap-записи, приоритет ext(11) > soft(3) > timer(7), direct/vectored mtvec), обновление `mepc/mcause/mtval/mstatus` и `mret` (существовавший).
- Оба frontend'а ISS (`iss_main.c` для L2 и `dpi_iss.c` для core UVM) отслеживают IRQ-линии по MMIO-записям: `0xF0000200` (MSIP), `0xF0000100` (MEIP), timer `0x00490010/0x00490014` (MTIP = `mtimecmp==0`); SIM/timer адреса не пишутся в RAM (в `dpi_iss.c` исправлена порча `mem[0x200]`). `dpi_iss.c` теперь включает `full_traps` в `iss_init/iss_reset` (core UVM ISS стал full-trap, как и L2).
- Добавлены 3 directed-теста: `bpu_irq_soft.S`, `bpu_irq_ext.S` (включая проверку приоритета external > software), `bpu_irq_timer.S`.
- Валидация на baseline RTL `16af645`: **L2 58/58 PASS** (включая 3 новых, full-trap, 0 mismatches, MEM identical), **ISA 56/56 PASS**, **core UVM 3/3 single PASS** и полная core-регрессия **66/66 PASS** (без benchmark-набора; см. §4 про 72-прогон), **imem×dmem sweep 36/36 pattern runs = 108/108 PASS**, **X4 core 3/3 PASS**, **CFG-01/02/13 smoke PASS**.

## 2. Изменения в ISS/TB

### 2.1 `scr1/sim/rvfi_coverif/rv32_iss.[ch]`

- `rv32_iss_t`: `irq_pending` (биты 3/7/11), минимальная модель IPIC (`ipic_idxr/ier/imr/iinvr`).
- `rv32_set_irq(s, pending)` — маска `0x888`; в `rv32_reset` `irq_pending=0`, IPIC-регистры в 0.
- `csr_read_val`: `mip` (0x344) возвращает `irq_effective(s)` = pending-биты, причём MEIP гейтится `ipic_ier[0]` (см. ниже); добавлены CSR IPIC `0xBF0..0xBF7` (CISV/CICSR/IPR/ISVR/EOI/SOI/IDX/ICSR — минимально: IDX, ICSR IER/IMR/IINV, IPR line0 level; SOI/EOI/ISVR не моделируются).
- `rv32_step`: при `full_traps && mstatus.MIE && (mie & irq_effective())` в начале шага:
  - `code = 11` если pending&enable ext, иначе `3` если soft, иначе `7` (timer) — совпадает с `scr1_pipe_csr.sv` (`csr_eirq_pnd_en` > `csr_sirq_pnd_en` > `csr_tirq_pnd_en`);
  - `mepc = pc & ~1`, `mcause = 0x80000000|code`, `mtval=0`, `MPIE=MIE`, `MIE=0`;
  - `pc = mtvec_base` (direct) или `mtvec_base + 4*code` (vectored, `SCR1_MTVEC_MODE_EN`);
  - **RVFI-запись для входа в IRQ не выдаётся**; в этом же шаге исполняется первая инструкция обработчика и выдаётся как обычная (`trap=0`, `pc=mtvec`, `pc_next` — её последовательный/переходный next). `mret` (уже был) возвращает `pc=mepc`, `MIE=MPIE`, `MPIE=1`; запись `mret` имеет `pc_next=pc+4` (как RVFI tap), следующая запись — инструкция по `mepc`.

**Важное наблюдение по baseline-конфигурации:** в `SCR1_CFG_RV32IMC_MAX` (и custom по умолчанию) определён `SCR1_IPIC_EN`, поэтому `irq_lines` идут в IPIC, а `mip.MEIP` = `ipic2csr_irq_m_req_o` (IPR & IER). Простая запись `sw 1, 0xF0000100` **не поднимает MEIP**, пока IPIC-линия 0 не разрешена (`IDX=0`, `ICSR.IE=1`, CSR `0xBF6/0xBF7`). Тест `bpu_irq_ext.S` программирует IPIC; ISS моделирует этот минимальный путь (IER[0] гейтит MEIP). В сборках без IPIC (`SCR1_IPIC_EN` undefined) внешняя линия идёт напрямую — модель `irq_effective` для этого не переключается (в текущем baseline все конфиги с IPIC).

### 2.2 `scr1/sim/bpu_l2/iss_main.c`

- Статические `irq_pending`, `mtimecmp`; `st()`:
  - `0xF0000200`: MSIP = записанный бит 0; `0xF0000100`: MEIP = записанный бит 0; SIM-страница не пишется в RAM;
  - `0x00490010/0x00490014`: обновление `mtimecmp[31:0]/[63:32]`, `MTIP = (mtimecmp == 0)`; timer-диапазон не пишется в RAM;
- после `rv32_reset` начальный `irq_pending = 1<<7` (после reset `mtimecmp=0`, `timer_irq=1`; `crt.S` пишет `mtimecmp=-1` и снимает pending); `rv32_set_irq(&s, irq_pending)` перед каждым `rv32_step`.

### 2.3 `scr1/tb/uvm/core/dpi_iss.c`

- Тот же `st()` (раньше писал всё в `mem[(a)&0xFFFFF]`, т.е. store в `0xF0000200` портил `mem[0x200]` — исправлено);
- `iss_init`/`iss_reset`: `rv32_set_full_traps(&iss, 1)`, `irq_pending=1<<7`, `mtimecmp=0`; `iss_step`: `rv32_set_irq(&iss, irq_pending)` перед `rv32_step`.
- Scoreboard `bpu_uvm_pkg.sv` не менялся: full-trap ISS выдаёт те же записи для существующих trap/misalign-тестов (trap-запись + trap-tail путь scoreboard продолжает работать; проверено полной регрессией).

### 2.4 Тайминг IRQ и RVFI — что выяснено на baseline

1. **Timer/`csrsi`:** pending уже поднят (запись `mtimecmp`/SIM-строки при `MIE=0`), затем `csrsi mstatus,8`. В EXU запись `mstatus`/`mie` идёт 2 такта (`exu_rdy=0` при `csr2exu_mstatus_mie_up`), поэтому IRQ берётся на retire-такте `csrsi` с `mepc` = адрес инструкции сразу после `csrsi`; RVFI: запись `csrsi`, затем первая инструкция обработчика. ISS (проверка в начале следующего шага) совпадает.
2. **Store в SIM-строку при `MIE=1`:** граница IRQ микрoархитектурно зависит от заполнения EXU в такте, когда зарегистрированная линия становится видимой (`take_irq = irq & ~exu_busy`):
   - в большинстве режимов (включая default `FFFFFFFF/FFFFFFFF`) после trigger-store успевает retire следующая инструкция, и IRQ берётся на её retire с `mepc` = адрес **после** неё (в soft-прототипе: DUT `#157` выполнял `0x3FE`, handler `#158`, `mepc=0x402`; ISS с задержкой на 1 инструкцию совпадал);
   - при `imem=7FFFFFFF, dmem=00000000` (random ack) следующая инструкция ещё не была в EXU, когда линия стала видимой: DUT взял IRQ **до** неё (`mepc=0x3FE`, handler `#157`), т.е. граница сдвинулась на инструкцию;
   - для external через IPIC добавляются 2 синхрофлопа (`SCR1_IPIC_SYNC_EN`) + IPR/IER, поэтому число инструкций до IRQ зависит от темпа retire.
   Поэтому строгий timing-free ISS не может одновременно совпадать с обоими вариантами store-with-MIE=1; тесты используют детерминированную архитектурную границу: линия поднимается при `MIE=0` (во время активной работы предиктора), затем `csrsi mstatus,8` непосредственно перед taken-branch циклом; IRQ берётся на границе `csrsi` (`mepc` = голова цикла), а ветви/предсказание активны до, во время и после. Это не дефект RTL: RISC-V допускает прерывание на любой границе инструкций, `mepc` его фиксирует.

## 3. Directed-тесты

Все тесты: RVI-only (`.option norvc`, подходят для CFG-13 RVC-free), `mtvec` — direct mode на 64-байт-выровненный `irq_handler` (`.balign 64`, требование SCR1: base[5:0]=0), handler сохраняет/восстанавливает `t0..t2` на стеке, проверяет `mcause`, `mepc`, `mip` (маска), `mstatus` (`MIE=0, MPIE=1`), инкрементирует `s1`, очищает линии, делает `mret`; при ошибке `a0=7` и `j SIM_EXIT`. Main проверяет счётчики и `a0=0`, `j SIM_EXIT`.

| Тест | Сценарий | Проверки/счётчики |
|---|---|---|
| `bpu_irq_soft.S` | `MSIE=1`, MIE=0; warmup: taken-branch цикл 24 (BTB/BHT), `call/ret` (RAS), indirect jump; `sw 1, 0xF0000200` при MIE=0; taken-branch цикл 16 при pending; `csrsi mstatus,8` → IRQ, `mepc=5f` (голова цикла); после `mret` цикл 16; затем `call/ret` + цикл 16; `csrci`. | `mcause=0x80000003`, `mip&8=8`, `mepc=5f`; `s1=1`, `s0=2`, `s8=16`, `s10=16`, `s6=24`, `a0=0`. SIM-store не алиасит RAM (MEM identical). |
| `bpu_irq_ext.S` | IPIC line0: `csrw 0xBF6,0`, `csrw 0xBF7,2` (IE=1, level); `MEIE=1`, MIE=0; warmup цикл 24 + `call/ret` + indirect; **фаза 1:** `sw 1, 0xF0000100` при MIE=0, цикл 16 (IPIC синхронизация + предсказание), `csrsi mstatus,8` → IRQ, `mepc=4f` (голова цикла), `mcause=0x8000000B`, `mip&0x808=0x800`; **фаза 2 (приоритет):** MIE=0, `MSIE+MEIE`, `sw 1` в `0xF0000200` и `0xF0000100`, цикл 16, `csrsi mstatus,8` → IRQ `mepc=7f`, `mcause=0x8000000B` (external > software), `mip&0x808=0x808`; handler очищает обе линии. После: цикл 16 + `call/ret`. | `s1=2` (2 входа), `s0=2`, `s8=16`, `s6=24`, `s10=16`, `a0=0`; проверены обе фазы `mip/mcause/mepc`, приоритет ext>soft. |
| `bpu_irq_timer.S` | `crt.S` ставит `mtimecmp=-1`; `MTIE=1`, MIE=0; warmup цикл 24 + `call/ret`; arm timer: `sw 0, 0x00490014` (hi=0), `sw 0, 0x00490010` (lo=0) → `timer_irq=1` при MIE=0; `csrsi mstatus,8` → IRQ сразу на границе `csrsi`, `mepc=2f` (голова цикла); handler проверяет `mcause=0x80000007`, `mip&0x80=0x80` и снимает pending записью `0xFFFFFFFF` в `0x00490010` (hi=0 → cmp≠0); после `mret` цикл 16, `call/ret` + цикл 16. | `s1=1`, `s0=2`, `s8=16`, `s10=16`, `s6=24`, `a0=0`. |

## 4. Результаты валидации (baseline RTL `16af645`)

| Прогон | Команда/лог | Результат |
|---|---|---|
| L2 full-trap, 3 новых | `run_l2.sh -b /tmp/c31_l2 -t /tmp/c31_bpu -n ...` → `/tmp/c31_l2_irq_single.log` | **3/3 PASS**: soft 279, ext 370, timer 245 инструкций; 0 trap-записей; 0 mismatches; MEM PASS (262144 слова) |
| L2 full, 58 тестов | `run_l2.sh -b /tmp/c31_l2 -t /tmp/c31_bpu` → `/tmp/c31_l2_full.log` | **58/58 PASS** (55 существующих + 3 новых), 21 с |
| ISA pretests, 56 | `run_isa.sh -b /tmp/c31_l2 -t /tmp/c31_isa` → `/tmp/c31_isa_run.log` | **56/56 PASS** (full-traps ISS с IRQ-моделью; trap/exception ISA-тесты не сломаны) |
| imem×dmem wait sweep, 3 новых | `SWEEP_IMEM=1 run_l2_sweep.sh -b /tmp/c31_l2 -t /tmp/c31_irq_only` → `/tmp/c31_irq_sweep_full.log` | **36/36 pattern runs, 108/108 test runs PASS** (6 imem × 6 dmem; 0 mismatches, MEM identical) |
| Core UVM single 3 | `run.sh run /tmp/c31_bpu/bpu_irq_*.hex` → `/tmp/c31_core_verbose_bpu_irq_*.log` | **3/3 PASS**, UVM_ERROR=0, SVA failures=0: soft 280 compared / cycles 375 / instret 281 / mispred 6; ext 371 / 522 / 372 / 7; timer 246 / 319 / 247 / 4 (`BPU_COV_SUMMARY`; `BPU_SVA_PERF` на 1 цикл/инструкцию меньше: 374/280/6, 521/371/7, 318/246/4) |
| Core UVM representative | `bpu_safe, bpu_trap, bpu_fencei, bpu_misfetch, bpu_overlap_rvi, bpu_trap_misalign_t2 (+SB_ALLOW_DUT_TRAP), bpu_trap_p2, bpu_redirect_prio` → `/tmp/c31_core_rep_*.log` | **8/8 PASS**, 0 UVM_ERROR, 0 SVA; full-trap dpi_iss не ломает trap/tail/misalign-тесты |
| Core UVM coverage, 66 прогонов (без benchmark) | `run_cov.sh` (TESTS_DIR=/tmp/c31_bpu) → `/tmp/c31_cov.log`, `/tmp/c31_cov_work/report/cov_summary.txt` | **66/66 PASS**; merged **689/962 = 71.62%**, xcrg Coverage Score **84.8334**; по CG: CG-01 `cg_pred_fetch` 63/68, CG-02 `cg_head_predict` 77/92, CG-03 `cg_resolve_train` 122/181, CG-04 `cg_steer` 66/74, CG-05 `cg_ras` 92/100, CG-06 `cg_redirect` 96/122, CG-07 `cg_alias` 34/40, CG-08 `cg_ifu_if` 36/39, CG-09 `cg_config` 12/34, CG-10 `cg_perf` 23/136 (benchmark-прогоны отсутствуют; ожидаемо 41/136 с ними), CG-11 `cg_reset_init` 20/25, CG-12 `cg_err_neg` 13/13, CG-13 `cg_ibtb` 35/38. Остальные CG совпадают с baseline-подмножеством; **C31-тесты дают +0 бинов** (функциональные IRQ-тесты, не coverage-closure). |
| Core UVM coverage, 72 прогона (с benchmark `PERF_TESTS_DIR=/tmp/int_perf/tests`) | `run_cov.sh --no-build` → `/tmp/c31_cov_full.log`, `/tmp/c31_cov_work_full/report/cov_summary.txt` | **72/72 PASS**; merged **707/962 = 73.49%**, xcrg Coverage Score **85.8847**; CG-10 `cg_perf` **41/136**; остальные CG: CG-01 63/68, CG-02 77/92, CG-03 122/181, CG-04 66/74, CG-05 92/100, CG-06 96/122, CG-07 34/40, CG-08 36/39, CG-09 12/34, CG-11 20/25, CG-12 13/13, CG-13 35/38; **совпадает с историческим baseline 707/962 (score 85.8847), +0 бинов** |
| X4 core (4-state + X-inject) 3 новых | `run_x4.sh core --tests "bpu_irq_soft bpu_irq_ext bpu_irq_timer"` → `/tmp/c31_x4.log`, `/tmp/x4_c31/summary.txt` | **3/3 PASS**, xfail=0, SVA failures=0, inject=1: soft cycles=375 xchecks=3614 inj_cycles=377; ext 522/4973/524; timer 319/3070/321 (`inj[bht/btb/ibtb/ras]` ненулевые) |
| CFG smoke (3 новых) | `run_cfg.sh -c "CFG-01 CFG-02 CFG-13"` с `TESTS_DIR=/tmp/c31_irq_only` → `/tmp/c31_cfg.log`, `/tmp/c31_cfg/*/result.txt` | **CFG-01 3/3 PASS**, **CFG-02 3/3 PASS**, **CFG-13 28/28 PASS** (CFG-13: RVC-free набор пересобран `-march=rv32im_zicsr_zifencei`; новые тесты RVI-only и в него вошли и прошли); build_ok/smoke PASS |

### Coverage: ожидание и факт

- 66-прогонный набор (без 6 benchmark-прогонов) даёт **689/962**, score 84.8334; разница с историческим 707/962 — только CG-10 `cg_perf` (23/136 вместо 41/136).
- **72-прогонный набор с benchmark-картинками** (`PERF_TESTS_DIR=/tmp/int_perf/tests`): **72/72 PASS**, merged **707/962 = 73.49%**, xcrg Coverage Score **85.8847**, CG-10 `cg_perf` **41/136**; совпадает с историческим baseline (707/962, 85.8847). По CG: CG-01 63/68, CG-02 77/92, CG-03 122/181, CG-04 66/74, CG-05 92/100, CG-06 96/122, CG-07 34/40, CG-08 36/39, CG-09 12/34, CG-10 41/136, CG-11 20/25, CG-12 13/13, CG-13 35/38.
- Вклад C31-тестов в покрытие: **+0 бинов** (новые условия — IRQ entry/строки MMIO — не входят в covergroup-модель BPU; тесты проверяют F-019 через ISS lock-step и self-check). Waiver-отчёт (`codecov_report.py`/waivers) в этом цикле не перезапускался; по составу бинов ожидается без изменений (138 proposed / 117 remaining, adjusted 707/824 = 85.80%); новые waivers не требуются.

## 5. Не проверено / ограничения / риски

- **Combined fixed RTL (`/home/toast/pvo_integrated`)**: не проверялось — по инструкции другие worktree не трогались; в `/home/toast/pvo_integrated` нет готового build-каталога. Изменения D-01/D-02/recovery затрагивают BTB/IFU/EXU и не меняют CSR/IRQ-логику; owner'у рекомендуется прогнать 3 новых теста (L2/core/X) на combined-сборке.
- **mtime не моделируется**: только `MTIP = (mtimecmp==0)` по записям `MTIMECMPLO/HI` (hi/lo пишутся); нет инкремента `mtime`, делителя/control, общего сравнения `mtime>=mtimecmp`, `MTIMELO/HI` read. Тесты используют детерминированный `mtimecmp=0`/`-1`, поэтому этого достаточно; для произвольных timer-сценариев модель надо расширять.
- **IPIC модель минимальна**: только line0, level mode, IER/IDX/ICSR/IPR (read); нет SOI/EOI/ISVR/CISV-сервиса, edge mode, приоритета/векторов нескольких линий, синхронизационных задержек в ISS. Внешний IRQ в baseline требует разрешения IPIC-линии 0 (см. §2.1); `sw 1, 0xF0000100` без `ICSR.IE` не даёт MEIP.
- **Тайминг store→IRQ при MIE=1** не моделируется (см. §2.4): тесты используют arm-при-MIE=0 + `csrsi`. Прямой store-with-MIE=1 сценарий наблюдался в двух вариантах границы в зависимости от wait-state паттерна; это свойство микроархитектуры SCR1, а не ошибка RTL.
- **Vectored mtvec** поддержан в ISS (`base+4*code`), но directed-тестами не проверен (тесты используют direct mode).
- **Приоритет**: проверен ext > soft (фаза 2 `bpu_irq_ext.S`, `mcause=0x8000000B`, `mip=0x808`); одновременные soft+timer или ext+timer не проверялись отдельно (в handler'е очищаются все линии).
- Не проверялись: NMI/debug (HDU/TDU), WFI с pending IRQ, CLKCTRL/clock gating, mid/late reset с pending IRQ, несколько внешних линий IPIC/vectored IPIC, IRQ во время synchronous trap/exception одновременно.
- Core UVM `bpu_stress` в `run_cov` по умолчанию не входит (L2 58/58 включает `bpu_stress` и PASS); полный CFG-матрикс не перезапускался (только CFG-01/02/13 smoke для новых тестов); полный X4 61/61 не перезапускался (только 3 новых).
- `dpi_iss.c` теперь всегда включает full-traps: проверено 66 core-прогонами + representative (0 ошибок), но это изменение поведения core-ISS по сравнению с legacy-режимом (scoreboard trap-tail совместим).

## 6. Логи и команды (артефакты)

- `/tmp/c31_l2_irq_single.log`, `/tmp/c31_l2_full.log`, `/tmp/c31_isa_run.log`, `/tmp/c31_isa_build.log`
- `/tmp/c31_irq_sweep_full.log`, `/tmp/c31_irq_only/`
- `/tmp/c31_core_bpu_irq_*.log`, `/tmp/c31_core_verbose_bpu_irq_*.log`, `/tmp/c31_core_rep_*.log`, `/tmp/c31_uvm/`
- `/tmp/c31_cov.log`, `/tmp/c31_cov_work/report/cov_summary.txt`, `/tmp/c31_uvm_cov/`
- `/tmp/c31_cov_full.log`, `/tmp/c31_cov_work_full/report/cov_summary.txt` (72-прогон, если завершён)
- `/tmp/c31_x4.log`, `/tmp/x4_c31/summary.txt`
- `/tmp/c31_cfg.log`, `/tmp/c31_cfg/{CFG-01,CFG-02,CFG-13}/result.txt` и `logs/`
- `/tmp/c31_bpu/` (58 hex), `/tmp/c31_l2/` (Verilator L2 build), `/tmp/c31_isa/` (56 ISA)

## 7. Рекомендация по интеграции (P2 / OI-03)

1. Принять `c31.patch` в main: 4 файла ISS/TB + 3 теста `bpu_irq_{soft,ext,timer}.S`; baseline-набор L2 55→58 тестов, core UVM 69→72 прогона (с benchmark-набором); 72-прогон подтвердил coverage **707/962 (73.49%), score 85.8847, CG-10 41/136, +0 бинов** (waiver-набор ожидается без изменений).
2. Обновить план/статусы: BPU-T-C31 — Implemented (verified на baseline RTL), OI-03 — Closed; отметить в отчёте ограничения (§5), особенно IPIC-требование для external IRQ и минимальную timer/IPIC-модель ISS.
3. После интеграции перезапустить M6/C29/codecov/X на объединённой сборке; owner'у combined D-01/D-02 прогнать 3 новых теста на combined RTL (ожидается PASS, конфликтов нет — изменения в BPU-путях, не в CSR/IRQ).
