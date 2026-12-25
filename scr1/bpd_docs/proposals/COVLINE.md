# COVLINE — закрытие uncovered точек IFU/EXU (Q10 «добить тесты»)

> **INTEGRATED in `71a681a` (2026-12-25; INT4, [`INT4.md`](INT4.md)).** The 6 tests and
> ISS/TB/run_cov/run_l2 changes are integrated; **83 BPU tests / 101 core runs** (71 plain
> + 30 special; 69 + 6 COVLINE + 8 COVTOG), RTL unchanged == `bpd@7781aa6`. Integrated
> results (logs `/tmp/int4_logs/*`): L2 **83/83**, imem **498/498**, dmem **498/498**,
> ISA **56/56**, core **101/101**; Verilator codecov **139/139** — BPU
> 95.45/95.24/92.86/**85.54**, IFU **95.65/96.55/94.44/80.75**, EXU
> **98.90/98.00/91.23/83.04**, scope **96.92/96.86/92.97/83.53**, RTL
> 69.16/62.50/71.04/62.53; xsim codecov **101/101** (890 s); X4 L1 **130/0**, core
> **90/90**; CFG **52/52** (273 s, CFG-13 **44/44** — `bpu_imem_err`/`bpu_mret_toggle`
> excluded as RVC-semantic; CFG-01/02/09/12 83/83). **Functional coverage unchanged**:
> 709/962, 136 proposed/117 remaining (COVLINE adds no functional bins). A TB-only fix
> (`scr1_memory_tb_ahb.sv` pipelined SIM_IRQ read) was also integrated after COVTOG found
> it under random dmem ack; RTL unchanged. See also [`COVTOG.md`](COVTOG.md) and
> [`WAIVERS_REVIEW.md`](WAIVERS_REVIEW.md) Addendum 3.

> **COV2 note (2026-12-25; integrated `6e5aba7`):** **wait-state coverage runs are added
> on top** by COV2: `run_codecov.sh` default is now **139 default + 4 wait-state = 143 L2
> PASS** (IFU **96.74/97.24/96.49/80.91**; scope **97.36/97.21/94.00/83.56**; RTL
> 69.51/62.80/71.31/62.55; closed IFU line 450, branch 450 else, 7 expr, 4 toggle). The
> COVLINE/INT4 numbers in this document are the **139-default** integrated results and
> remain valid for that baseline; COV2 numbers, structural proofs and upper bounds are in
> [`COV2.md`](COV2.md) and [`../code_coverage.md`](../code_coverage.md). RTL/TB/tests
> unchanged; baseline still 83 BPU / 101 core runs; functional 709/962, waivers 136/117.

Рабочая копия: `/home/toast/pvo_covline`, HEAD `872b1f1` (baseline 69 BPU-тестов / 87 прогонов,
RTL == `bpd@7781aa6`). RTL `scr1/src/**` не изменялся (проверка: `grep -c '^diff --git a/scr1/src/' covline.patch == 0`).
Коммитов/push нет; другие worktree не затрагивались.

## 1. Краткий итог

Добавлено **6 directed-тестов** (69 → 75 BPU-тестов; +56 ISA = 131 тест в coverage-наборе):

| Тест | Что закрывает |
|---|---|
| `bpu_tdu_trigger.S` | TDU mcontrol instruction-address trigger из M-mode (action=0 → breakpoint exception): EXU breakpoint code/tval, TDU CSR read/write, HDU `exu2hdu_ibrkpt_hw_o`, trap entry/mret |
| `bpu_tdu_dtrigger.S` | TDU load и store watchpoint (mcontrol load/store bits): data-trigger breakpoint, `mtval` = эффективный адрес, подавление store до срабатывания |
| `bpu_illegal_csr.S` | 6 фаз illegal CSR (read/write unimplemented 0xFFF, write read-only `mvendorid`, CSRRC, CSRRW rd=x16..31, CSRRS rs1=x16..31): `csr2exu_rw_exc_i`, `mcause=2`, `mtval` = слово инструкции |
| `bpu_wfi_halt.S` | WFI halted-state: нет pending IRQ → halt; timer IRQ (MIE=0, MTIE=1) будит WFI без взятия прерывания; `wfi_halted_ff`/`wfi_run_start_ff`/`wfi_halt_req`/`wfi_run_req`, `pc_new` mux по `wfi_run_start_ff` |
| `bpu_imem_err.S` | AHB ERROR на IMEM-выборке: (1) jump на error-адрес 0x9000 → instruction access fault (`mcause=1`,`mtval=0x9000`, длина 4); (2) RVI на 0x8FFE, чья старшая половина в error-слове 0x9000 → `instr_fault_rvi_hi=1`, `mtval=0x9000` (inc_pc), длина 2, инструкция не исполняется |
| `bpu_dmem_err.S` | AHB ERROR на DMEM: `lw`/`sw` по 0x9000 → load/store access fault (`mcause=5/7`, `mtval=0x9000`), запись подавлена, rd не изменён; `lb` по 0x9002 → `mtval=0x9002` |

Инфраструктура (только ISS/TB, RTL не менялся):
- `scr1/sim/rvfi_coverif/rv32_iss.[ch]`: модель TDU CSRs (`tselect/tdata1/tdata2/tinfo`, 4 mcontrol-триггера + icount) и M-mode trigger hit для exec/load/store (action=0 → breakpoint, hit bit); модель AHB error-диапазонов `imem_err_lo/hi`, `dmem_err_lo/hi` (cause 1/5/7, tval, без записи/чтения памяти и без записи rd; отдельная семантика straddle-RVI). API: `rv32_set_mem_err()`.
- `scr1/sim/bpu_l2/iss_main.c`, `scr1/tb/uvm/core/dpi_iss.c`: читают `IMEM_ERR_LO/HI`, `DMEM_ERR_LO/HI` из env (по умолчанию 0 = выключено).
- `scr1/tb/uvm/core/scr1_memory_tb_ahb.sv`: plusargs `+IMEM_ERR_LO/HI`, `+DMEM_ERR_LO/HI` (default off); в error-слове `HRESP=ERROR`, `HRDATA=0` (don't-care, без X-загрязнения), запись в DMEM подавлена. Без plusargs поведение идентично baseline.
- `scr1/sim/bpu_l2/run_l2.sh`: для `bpu_imem_err`/`bpu_dmem_err` автоматически подставляет документированный диапазон `9000..9004`, если env не задан; env пробрасывается и в DUT (plusargs), и в ISS. Для остальных тестов инъекция выключена.
- `scr1/tb/uvm/core/bpu_uvm_pkg.sv`: опциональный `+SB_FULL_TRAPS` (default off) — UVM scoreboard сравнивает весь поток, включая обработчики/mret (как L2 full-trap), а не только tail до reset-вектора 0x1C0. Default envelope-режим сохранён.
- `scr1/tb/uvm/bp/{pred_if.sv,bp_core_assertions.sv}`, `scr1/tb/uvm/core/tb_top.sv`: в BPU-A-028 добавлено исключение для остановки fetch по IMEM error (`imem_err_stop` / `$past`), т.к. при error IFU штатно сбрасывает незавершённый запрос; остальные assertion-свойства не менялись.

## 2. Валидация (фактические прогоны)

| Проверка | Результат | Лог |
|---|---|---|
| Сборка BPU-тестов | 75/75 собрано (69 baseline + 6 новых) | `/tmp/covline_build_bpu.log` |
| L2 full-trap + memory, весь набор 75 BPU | **75 passed, 0 failed**, 0 mismatches, память 1 MiB идентична; новые: `bpu_illegal_csr` 6 trap, `bpu_tdu_trigger` 1 trap, `bpu_tdu_dtrigger` 2 trap, `bpu_wfi_halt` 0 trap, `bpu_imem_err` 2 trap, `bpu_dmem_err` 3 trap | `/tmp/covline_l2_final75.log` |
| L2 ISA 56 (full-trap) | **56 passed, 0 failed** | `/tmp/covline_isa_final.log` |
| Core UVM xsim (6 новых + 5 baseline) | **11/11 PASS**, `UVM_ERROR: 0`, `UVM_FATAL: 0`, `BPU_SVA_SUMMARY CORE failures=0` | `/tmp/covline_uvm_final_summary.log`, `/tmp/covline_uvm_final_*.log` |
| Coverage-прогон: 75 BPU + 56 ISA = 131 тест | **131 passed, 0 failed**, `run_codecov: PASS` | `/tmp/covline_codecov_final.log` |

Новые UVM-прогоны выполнялись как:
`OUT=/tmp/covline_uvm [IMEM_ERR_LO=9000 IMEM_ERR_HI=9004 | DMEM_ERR_LO=9000 DMEM_ERR_HI=9004] bash scr1/tb/uvm/core/run.sh run <hex> PRELOAD SB_FULL_TRAPS [IMEM_ERR_LO=9000 IMEM_ERR_HI=9004]`
(для error-тестов env нужен DPI-ISS, plusargs — TB; для L2 оба подставляются `run_l2.sh`).
Baseline UVM-тесты (`bpu_trap`, `bpu_irq_wfi`, `bpu_irq_timer`, `bpu_misfetch_occ`, `bpu_trap_store_misalign`) прогнаны в default envelope-режиме без изменений.

Совместимость с baseline: инъекция ошибок и `SB_FULL_TRAPS` по умолчанию выключены; все 69 baseline L2-тестов и 56 ISA прошли; 5 representative baseline UVM-тестов прошли. Полный UVM-прогон всех 69 baseline не делался (только 5 + 6 новых).

## 3. Кодовое покрытие Verilator: до / после

Методика одинаковая: `VERILATOR=5.055`, `--coverage-line --coverage-branch --coverage-expr --coverage-toggle`, L2 full-trap, `IMEM_PATTERN=DMEM_PATTERN=FFFFFFFF`, набор baseline — 125 тестов (`/tmp/int3_codecov`), новый — 131 тест (`/tmp/covline_codecov`).

| Scope | Line | Branch | Expr | Toggle |
|---|---|---|---|---|
| **RTL only (scr1/src/**)** | 65.65 (1124/1712) → **69.16 (1184/1712)** | 59.04 (1162/1968) → **62.50 (1230/1968)** | 68.14 (1741/2555) → **71.04 (1815/2555)** | 55.21 (18575/33646) → **56.42 (18984/33646)** |
| **IFU (scr1_pipe_ifu.sv)** | 94.57 (87/92) → **95.65 (88/92)** | 93.79 (136/145) → **96.55 (140/145)** | 90.35 (309/342) → **94.44 (323/342)** | 74.96 (1928/2572) → **76.13 (1958/2572)** |
| **EXU (scr1_pipe_exu.sv)** | 91.21 (83/91) → **98.90 (90/91)** | 88.00 (88/100) → **98.00 (98/100)** | 82.11 (234/285) → **91.23 (260/285)** | 77.25 (2560/3314) → **78.70 (2608/3314)** |
| **BPU+IFU+EXU (scope §5.3)** | 93.39 (212/227) → **96.92 (220/227)** | 91.99 (264/287) → **96.86 (278/287)** | 87.12 (595/683) → **92.97 (635/683)** | 65.96 (6742/10222) → **66.72 (6820/10222)** |

Побочный эффект новых тестов (RTL-файлы вне IFU/EXU, из `file_coverage.csv`):
- `scr1_pipe_tdu.sv`: line 40.62 → **90.62**, branch 37.14 → **78.57**, expr 53.70 → **61.11**;
- `scr1_pipe_lsu.sv`: line 90.91 → **100.00**, branch 77.42 → **93.55**, expr 88.64 → **97.73**;
- `scr1_pipe_csr.sv`: line 76.07 → **77.91**, branch 72.39 → **74.23**, expr 80.45 → **85.71**;
- `scr1_pipe_idu.sv`, `scr1_pipe_top.sv`, `scr1_imem_ahb.sv`, `scr1_imem_router.sv`, `scr1_dmem_ahb.sv`, `scr1_dmem_router.sv`: +line/branch/expr (error/trap/CSR-пути).

### 3.1. Закрытые точки (baseline → final, diff по `uncovered.txt`)

**EXU** (line 8→1, branch 12→2, expr 51→25 незакрытых записей):
- line: закрыты **607, 612, 639, 652, 653, 725, 805**; осталась только 803.
- branch: закрыты **607(case), 612(case), 639(case), 640(cond_then+cond_else), 644(cond_else), 652(case), 653(case), 725(if), 805(case)**; остались 597(cond_then), 803(case).
- expr (26 закрытых): `391` (`wfi_halt_req`, `wfi_halted_ff`, `wfi_run_start_ff`), `494`, `572` (`csr2exu_rw_exc_i`, `exu2hdu_ibrkpt_hw_o`), `639` (`instr_fault_rvi_hi==0/1`), `643`, `683` (wfi/queue term), `686` (оба), `690` (wfi+ip_ie), `711`, `716` (`wfi_halt_req`, `wfi_run_req`), `730` (оба), `826` (`wfi_run_start_ff`), `842` (`wfi_run_start_ff`), `1051` (`tdu2exu_ibrkpt_exc_req_i`, `tdu2lsu_dbrkpt_exc_req_i`), `1135` (`tdu2exu_ibrkpt_exc_req_i`), `1143` (`rd_addr[4]`), `1149` (`rs1_addr[4]`), `1213` (`tdu2exu_ibrkpt_exc_req_i==0`).

**IFU** (line 5→4, branch 9→5, expr 33→19):
- line: закрыта **477** (error-ветка `q_wr_size=FULL`); остались 450, 471, 913, 927.
- branch: закрыты **477(if), 630(cond_then), 760(cond_then), 908(cond_then)**; остались 450(else), 471(case), 555(default), 913(if), 927(if).
- expr (14 закрытых): `437`, `489`, `611`, `613` (оба), `630`, `655`, `657` (`imem_resp_er && !discard`), `659` (`ack==0`), `748` (`imem_resp_er`), `904`, `908`, `909` (оба: `q_err_head==1` и `q_err_head==0 && q_head_is_rvi && q_err_next`).

## 4. Что осталось незакрытым и почему

### EXU (25 expr, 2 branch, 1 line)
- **Debug/HDU-only**: line 803 (`dbg_run_start_npbuf`), branch 597 (`hdu2exu_dbg_halt2run_i`), expr 380/391/597/683/690/770/826/842/1099/1199/1250 с `hdu2exu_dbg_*`, `hdu2exu_no_commit_i`, `hdu2exu_dmode_sstep_en_i`, `hdu2exu_irq_dsbl_i`, `hdu2exu_pc_advmt_dsbl_i`, `dbg_run_start_npbuf`. Это достижимо только в debug mode (DM/JTAG: halt/run/step/program buffer). Попытка войти в debug mode через TDU action=1 из M-mode приводит к останову без возможности resume (нет DM-драйвера), поэтому не тестировалась; честный limitation.
- `683` первый терм (`wfi_run_start_ff==1 && csr2exu_ip_ie_i==0`) требует снятия pending IRQ в цикле после wake — не достигалось; остальные термы там debug-only.
- `826/842` — комбинации `csr2exu_mstatus_mie_up_i==1` с `exu_queue_vd==0`/`init_pc`/`take_irq`/`take_exc`; часть комбинаций взаимоисключающая по построению (mstatus/mie/mret-update происходят при валидной инструкции в EXU), часть требует иной последовательности, чем в тестах; не являются целью Q10.

### IFU (4 line, 5 branch, 19 expr)
- **Debug program buffer**: line/branch 913, 927 и выполненные ветки — `hdu2ifu_pbuf_fetch_i` / pbuf-инструкции из HDU; требуют DM/JTAG (debug mode + program buffer), недостижимо из M-mode программы.
- **Структурно недостижимо в текущей конфигурации**:
  - line/branch 471 (`SCR1_IFU_INSTR_NONE` внутри `if (imem_resp_ok & ~discard_req)`): при `imem_resp_ok & ~discard_req` `instr_type` всегда один из валидных типов, `NONE` невозможен;
  - branch 555 (`default` в `case (q_wr_size)` под `q_wr_en`): `q_wr_en = imem_resp_vd & ~q_flush`; при `imem_resp_vd=1` `q_wr_size` всегда `WR_HI`/`WR_FULL` (NONE только при discard_req, но тогда `imem_resp_vd=0`).
- **IMEM discard / multiple outstanding**: line 450 (`else` при `discard_req=1`), expr 393/450/656/657 (`imem_resp_discard_req==1`), 748 (`imem_resp_ok && discard_req`), 769 (`discard_cnt[0/1/2]==1`), 732 (`pnd==7`), 776 (7 термов `imem_pnd_txns_q_full`) — в полном 131-тесте с `IMEM_PATTERN=FFFFFFFF` `imem_resp_discard_cnt` остаётся 0, `imem_pnd_txns_cnt` не достигает 7. Причина: в сборке определён `SCR1_IMEM_AHB_OUT_BP`, AHB-мост IMEM держит фактически один незавершённый запрос (`imem_req_ack = ~req_fifo_full`, FIFO 1-deep), поэтому `imem_pnd_txns_cnt` почти всегда 0/1, а `q_full` (все биты 3-битного счётчика = 7) и `discard_cnt ≥ 2` не достигаются; `discard_req=1` требует redirect/error в окне одного in-flight запроса.
  - Эксперимент (не входит в официальные цифры, `IMEM_PATTERN=FFFFFFF0`, 4 теста: `bpu_misfetch bpu_redirect_occ bpu_misfetch_occ bpu_irq_wfi`, `/tmp/covline_cov_stall/`): с wait-states линии/ветки discard становятся достижимыми — покрылись line 450 (`else`), expr 393/450/656/657 и `discard_cnt[0]==1` (line 769). Т.е. эти точки не «мертвы», а требуют ненулевых IMEM wait states, не входящих в стандартный coverage-прогон (`IMEM_PATTERN=FFFFFFFF`). `q_full` (732/776) не достигнут и с wait-states в этом эксперименте; выглядит структурно исключённым при 1-deep мосте (для него нужен другой AHB-конфиг/глубина очереди).
- **BPU steering expr, не относящиеся к error/debug**: 1053 (`btb_is_cond_fetch && !btb_bht_valid_fetch`), 1243 (`ibtb_rd_link && rd!=x1/x5`), 1301 (`ras_rd_link && !rvc_jr_link`) — остались как в baseline; это corner-комбинации предсказателя, не входившие в цель (RAS 54/61 — отдельный агент/toggle).
- **RAS 54/61** (line/branch/expr simultaneous pop+push, flush tied 0) — не трогали, как указано в задании.

### Прочее
- Toggle-покрытие улучшилось умеренно (RTL +409 бит, IFU +30, EXU +48, scope +78); toggle-цели не ставились (отдельная задача).
- `bpu_imem_err`/`bpu_dmem_err` требуют плюсаргов/переменных окружения; в L2 они подставляются автоматически по имени теста в `run_l2.sh`, в UVM — передаются явно (см. §2). Без них тесты не являются самостоятельными (так задумано: инъекция default-off).
- ISAS 56 не сломаны; `rv32_iss` расширен обратно-совместимо (новые поля/функции; при выключенных range/trigger поведение baseline не меняется).

## 5. Влияние на baseline counts

- Новые тесты аддитивны: `build_bpu_tests.sh` теперь собирает **75** тестов (69 baseline + 6 новых); существующие 69 файлов и их имена не менялись, `run_l2.sh`/`run_isa.sh` для baseline работают как раньше.
- Coverage-набор: было 125 тестов (69+56), стало **131** (75+56); все 131 проходят L2 full-trap + memory compare.
- UVM: default-режим scoreboard не изменён; `+SB_FULL_TRAPS` включается только по плюсаргу. Для новых trap-тестов в UVM он необходим (иначе envelope-проверка ожидает reset-вектор 0x1C0 и запрещает повторные trap).
- RTL не изменялся (`git diff -- scr1/src` пуст).

## 6. Что не проверялось

- Полный UVM-прогон всех 69 baseline-тестов (прогнаны 5 representative + 6 новых = 11; L2 — все 75).
- Полный 87-прогонный regression (в этом репозитории нет его runner-скрипта/списка; менялись только аддитивные тесты и default-off TB-опции).
- X4/FPGA и прочие платформы; formal; синтез — вне задачи.
- Комбинация flush/pop/push RAS, TDU icount-trigger (action=0/1), debug-mode entry, WFI с взятием IRQ при MIE=1 — не моделировались/не тестировались (для WFI с MIE=1 таймерный ISS timing-free не даёт lock-step; WFI halt+wake с MIE=0 покрывает halt/run_start пути).
- Coverage с wait-states не включён в официальные цифры (только отдельный эксперимент `/tmp/covline_cov_stall`).

## 7. Артефакты

- `COVLINE_REPORT.md` — этот отчёт.
- `covline.patch` — diff от `872b1f1` (16 файлов: 6 новых тестов, 10 изменённых ISS/TB/скриптов; RTL отсутствует). Проверка: `git archive 872b1f1 | tar -x -C /tmp/covline_applycheck && git apply --check covline.patch` → **OK**.
- `git diff --stat` (без patch/отчёта): 16 files changed, 825 insertions(+), 15 deletions(-) (`/tmp/covline_diff_stat.txt` после финального патча — см. `covline.patch`; stat в отчёте на момент генерации).
- Логи/данные:
  - `/tmp/covline_l2_final75.log` — L2 75/75;
  - `/tmp/covline_isa_final.log` — ISA 56/56;
  - `/tmp/covline_uvm_final_summary.log`, `/tmp/covline_uvm_final_*.log` — UVM 11/11 PASS, 0 errors/SVA;
  - `/tmp/covline_codecov_final.log`, `/tmp/covline_codecov/work/{coverage_summary.md,file_coverage.csv,uncovered.txt,uncovered_toggle.txt,annotate,logs}` — финальное покрытие 131 теста;
  - `/tmp/int3_codecov/work/{coverage_summary.md,uncovered.txt,file_coverage.csv}` — baseline 125 тестов;
  - `/tmp/covline_cov_stall/` — эксперимент с IMEM wait states (не в официальных цифрах);
  - `/tmp/covline_build_bpu.log`, `/tmp/covline_build_isa.log`, `/tmp/covline_build_l2.log`, `/tmp/covline_uvm_build3.log`.
