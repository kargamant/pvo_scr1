# Backend-отчёт: синтез, STA/тайминг, площадь, энергопотребление (Q14)

Дата: 2026-12-25.
Ветка/база: `/home/toast/pvo_backend`, detached HEAD `04e6324` (RTL `scr1/src/**`
побайтно равен `bpd@7781aa6`; проверено `git diff 7781aa6..HEAD -- scr1/src` —
пусто). RTL не изменялся, коммитов/push нет, другие worktree не затрагивались.

**Главный вывод.** На fixed RTL baseline получены фактические (измеренные)
результаты FPGA-потока Vivado 2023.2 для кластера `scr1_top_axi` (Nexys4DDR,
`xc7a100tcsg324-1`, 30 MHz): площадь, post-route setup/hold timing и
vectorless-оценка мощности; плюс кросс-проверка Yosys и сравнение fixed vs
pre-fix (`8b25359`). **Это FPGA-измерения, а не ASIC sign-off**: ASIC PDK,
OpenROAD/OpenSTA, ASIC power-инструментов и SAIF-активности в окружении нет
(проверено ещё раз, см. §7). Для ASIC нужны целевая технология/PDK и отдельные
STA/power с реальной активностью.

## 1. Краткая сводка (fixed, post-route, 30 MHz)

| Метрика | fixed (`04e6324`) | pre-fix (`8b25359`) | Δ (fixed − pre-fix) |
|---|---:|---:|---:|
| Slice LUTs (post-route) | **13 824** (13 404 logic + 420 mem) | 14 060 (13 640 + 420) | **−236 (−1.68 %)** |
| Slice Registers (FF) | **7 738** | 7 756 | **−18 (−0.23 %)** |
| Block RAM Tiles | 16 | 16 | 0 |
| DSP48E1 | 4 | 4 | 0 |
| WNS CPU_CLK (setup, ns) | **+2.578** | +1.664 | **+0.914** |
| WHS CPU_CLK (hold, ns) | +0.054 | +0.074 | −0.020 |
| TNS / THS (ns) | 0.000 / 0.000 | 0.000 / 0.000 | 0 |
| Fmax (extrapolated from WNS) | ≈ **32.5 MHz** | ≈ 31.6 MHz | +0.9 MHz |
| Total on-chip power (vectorless, W) | **0.126** | 0.128 | −0.002 |
| — Dynamic (W) | 0.041 | 0.044 | −0.003 |
| — Device static (W) | 0.085 | 0.085 | 0 |

Пояснения к цифрам:
* Timing — post-route, slow/fast corners, из `timing_route_summary.rpt`; 30 MHz
  (33.333 ns) — частота проекта Nexys4DDR (`SCR1_PTFM_CORE_CLK_FREQ=30000000`).
  WNS положительный, все user constraints met; TNS=THS=0, failing endpoints=0.
  Fmax — оценка `1/(T−WNS)`, а не результат перебора частот.
* Power — Vivado `report_power` **vectorless** после route (без SAIF/VCD),
  confidence **Medium**. Это оценка, не измерение на кристалле/плате.
* Δ площади/мощности малы; LUT-дельта в основном сосредоточена в EXU/ALU
  (граничная оптимизация), а не в BPU: BPU-блоки post-route изменились на
  +10 LUT / 0 FF (см. §5). Yosys даёт для fixed −28 LUT (0 FF), т.е. знак и
  величина LUT-дельты зависят от маппера; надёжно виден только вывод «эффект
  фиксов на площадь мал (≤ ~2 % LUT, ≤ 0.3 % FF)».
* `+2.578 ns` WNS на 30 MHz — запас всего ~7.7 % периода; на частотах выше
  ~32.5 MHz этот конкретный place/route не закрывается (см. §4.2, §8).

## 2. Target, конфигурация, ограничения

**Плата/проект.** Digilent Nexys4DDR, part `xc7a100tcsg324-1`; board-проект
`fpga/nexys4ddr/scr1/` (top `nexys4ddr_scr1`, в нём инстанс `i_scr1` =
`scr1_top_axi`). В проекте: `clk_wiz_0` 30 MHz CPU / 200 MHz DDR, MIG DDR2,
AXI SmartConnect, UART, GPIO, TCM 64 KiB, таймер, JTAG. Частота CPU —
`SCR1_PTFM_CORE_CLK_FREQ = 32'd30000000` (`fpga/nexys4ddr/scr1/src/scr1_arch_custom.svh`),
в XDC — `CPU_CLK_VIRT` period `33.333 ns`.

**Почему не полный board-проект.** В установленном Vivado 2023.2 нет board
файлов Digilent: `get_board_parts *nexys*` пуст (0 из 57 board parts), а
`nexys4ddr_scr1.tcl` требует `board_part digilentinc.com:nexys4_ddr:part0:1.1`
и создаёт BD с MIG/DDR2 IP. Поэтому измеряется **сам кластер `scr1_top_axi`**
(тот же инстанс, что в board-top): core + debug/SCU/IPIC/TDU + TCM + timer +
AXI bridges, на том же part и той же частоте CPU 30 MHz. Это
**core-cluster-only, не board build**: BD (DDR2 MIG, interconnect, UART),
пины платы, I/O-задержки и MMCM-дерево в измерение не входят.

**Конфигурация RTL (FPGA-проект).** `SCR1_ARCH_CUSTOM=1`,
`SCR1_CFG_RV32IMC_MAX` (RV32IMC), `SCR1_TRGT_FPGA_XILINX`;
`SCR1_FAST_MUL`, `SCR1_MPRF_RST_EN`, `SCR1_MCOUNTEN_EN`, `SCR1_DBG_EN`,
`SCR1_TDU_EN` (4 trigger), `SCR1_TDU_ICOUNT_EN`, `SCR1_IPIC_EN`,
`SCR1_IPIC_SYNC_EN`, `SCR1_TCM_EN`; BPU: `SCR1_BPRED_EN`, `SCR1_BP_RAS_EN`
(depth 4), `SCR1_BP_DYNAMIC` (BHT=1024, 2-бит счётчики, GSHARE off),
`SCR1_BP_BTB` (256), `SCR1_BP_IBTB` (64), `SCR1_BP_RVIUN`, `SCR1_BP_RVCLO`,
`SCR1_IFU_QUEUE_SIZE_WORD=4`.

**Ограничения (`scr1/bpd_docs/backend/core_clk.xdc`).**
* `CPU_CLK` 30 MHz (33.333 ns) на порту `clk`.
* `JTAG_TCK` 100 ns (10 MHz) на порту `tck` + `set_clock_groups -asynchronous
  {CPU_CLK} {JTAG_TCK}` — как `JTAG_TCK` в board XDC (там он на `JC[3]` и
  false-path к CPU). Board I/O delays на JTAG не накладывались.
* `rtc_clk` в board-top связан с `1'b0`; в кластерном top это входной порт без
  clock-констрейнта (1 незатактированный регистр `i_timer/rtc_sync_reg[0]`).
* AXI/JTAG data-порты кластера — без `set_input_delay`/`set_output_delay`
  (в board-проекте это внутренние цепи BD, а не пины). Поэтому WNS/WHS — это
  **register-to-register** timing домена CPU_CLK; I/O paths не проверяются.
* Из-за 543 I/O-портов кластера против 210 user I/O у `xc7a100t-csg324`
  synthesis выполнен с **`-mode out_of_context`** (без IBUF/OBUF; иначе
  `place_design` падает `[Place 30-415] IO Placement failed due to
  overutilization`). Это также означает, что clock-skew/insertion delay в
  OOC оцениваются от порта: Vivado предупреждает `[Timing 38-242] HD.CLK_SRC
  ... not set` для `clk`/`tck`. В board-сборке дерево тактирования (MMCM +
  BUFG в BD) другое — абсолютные WNS/WHS могут отличаться.
* Стратегии синтеза/имплементации взяты из `nexys4ddr_scr1.tcl`:
  synth `Flow_PerfOptimized_high`, impl `Performance_ExtraTimingOpt`
  (в 2023.2 применились без fallback).

## 3. Методика и окружение

* Vivado v2023.2 (64-bit), SW Build 4029153 (13 Oct 2023), xc7a100tcsg324-1.
  Project-mode batch flow: `synth_design` → `opt_design` → `place_design` →
  `phys_opt_design` → `route_design`; отчёты `report_utilization`,
  `report_timing_summary`, `report_timing`, `report_power`, `check_timing`,
  `report_clock_utilization`, `report_design_analysis`.
* Yosys:
  * 0.71 (yowasp/WASM, `~/.local/bin/yosys`) — `read_verilog -sv; hierarchy;
    proc; opt; stat` (RTLIL cell counts). Его ABC-шаг (`synth`/`synth_xilinx`)
    в этом окружении молча завершается с кодом 0 сразу после `Running ABC
    command`, не выдавая netlist; это ограничение сборки, не дизайна.
  * 0.33 native (`/home/toast/verif-diplom/build/tools-yosys/bin/yosys`, с
    `yosys-abc`) — полный `synth_xilinx -family xc7` и generic `synth` на
    core-only top. Использован как второй, независимый маппер.
  * Top для Yosys — `scr1_core_top` (core + debug/SCU/IPIC/TDU; без TCM/timer/
    AXI bridges): полный `scr1_top_axi` Yosys не маппит из-за
    `req_status[ptr].field` (массивы packed-структур с переменным индексом) в
    `scr1_mem_axi.sv`.
  * Yosys 0.71 не читает RTL как есть; `yosys_prep.py` делает временную
    семантически-эквивалентную копию (см. README). Репозиторный RTL не
    меняется.

**Команды (полностью воспроизводимы):**

```bash
cd /home/toast/pvo_backend
# fixed (04e6324) и pre-fix (8b25359 -> /tmp/backend_prefix/scr1/src)
JOBS=8 scr1/bpd_docs/backend/run_vivado.sh fixed
JOBS=6 scr1/bpd_docs/backend/run_vivado.sh prefix
#   -> scr1/build/backend/vivado_{fixed,prefix}/reports/*.rpt
#   -> /tmp/backend_vivado_{fixed,prefix}.log

# Yosys 0.71: parse/proc/opt/stat
STEPS=parse scr1/bpd_docs/backend/run_yosys.sh fixed
STEPS=parse scr1/bpd_docs/backend/run_yosys.sh prefix
# Yosys 0.33 native: mapped cell counts
YOSYS=/home/toast/verif-diplom/build/tools-yosys/bin/yosys STEPS="xilinx generic" \
  scr1/bpd_docs/backend/run_yosys.sh fixed
YOSYS=/home/toast/verif-diplom/build/tools-yosys/bin/yosys STEPS="xilinx generic" \
  scr1/bpd_docs/backend/run_yosys.sh prefix
#   -> scr1/build/backend/yosys_{fixed,prefix}/{parse,xilinx,generic}.log
```

Логи: `/tmp/backend_vivado_fixed.log`, `/tmp/backend_vivado_prefix.log`,
`/tmp/backend_vivado_{fixed,prefix}_console.log`,
`/tmp/backend_yosys_{parse,xilinx,generic}_{fixed,prefix}.log`.
Артефакты прогонов: `scr1/build/backend/vivado_{fixed,prefix}/reports/`,
`scr1/build/backend/yosys_{fixed,prefix}/` (build-каталог в git не входит).

## 4. Vivado: фактические результаты (fixed RTL)

### 4.1 Площадь

| Ресурс | post-synth | post-route (итог) |
|---|---:|---:|
| Slice LUTs | 14 481 (14 061 logic + 420 mem) | **13 824** (13 404 + 420) |
| Slice Registers (FF) | 7 738 | **7 738** |
| F7 / F8 Muxes | 854 / 323 | 854 / 323 |
| Block RAM Tiles (RAMB36) | 16 | 16 |
| DSP48E1 | 4 | 4 |
| Bonded IOB | 0 (OOC) | 0 (OOC) |

Иерархический breakdown post-route (локальные LUT/FF, `utilization_route_hier.rpt`):

| Модуль | LUT | FF | BRAM | DSP |
|---|---:|---:|---:|---:|
| `scr1_top_axi` (итог) | 13 824 | 7 738 | 16 | 4 |
| ├ `i_core_top` | 13 314 | 7 290 | 0 | 4 |
| │ ├ `i_pipe_top` | 12 457 | 6 683 | 0 | 4 |
| │ │ ├ `i_pipe_exu` | 5 814 | 369 | 0 | 4 |
| │ │ │ ├ `i_ialu` | 3 616 | 129 | 0 | 4 |
| │ │ │ └ `i_lsu` | 275 | 5 | 0 | 0 |
| │ │ ├ `i_pipe_ifu` (всего) | 5 300 | 4 644 | 0 | 0 |
| │ │ │ ├ `i_bht` | 4 002 | 3 072 | 0 | 0 |
| │ │ │ ├ `i_btb` | 705 (361 logic + 344 LUTRAM) | 1 024 | 0 | 0 |
| │ │ │ ├ `i_ibtb` | 174 (98 + 76 LUTRAM) | 64 | 0 | 0 |
| │ │ │ ├ `i_ras` | 153 | 132 | 0 | 0 |
| │ │ │ ├ `i_bpred` | 36 | 0 | 0 | 0 |
| │ │ │ └ (собственно IFU, локально) | 235 | 352 | 0 | 0 |
| │ │ ├ `i_pipe_idu` / `i_pipe_csr` | 241 / 22 | 0 / 262 | 0 | 0 |
| │ │ ├ `i_pipe_mprf` / `i_pipe_tdu` / `i_pipe_hdu` | 544 / 206 / 103 | 992 / 178 / 101 | 0 | 0 |
| │ │ └ `i_pipe_ipic` | 249 | 137 | 0 | 0 |
| │ └ `i_dm` / `i_dmi` / `i_scu` | 388 / 174 / 38 | 360 / 73 / 49 | 0 | 0 |
| └ `i_tcm` (TCM 64 KiB) | 63 | 4 | 16 | 0 |
| └ `i_timer` / `i_imem_axi` / `i_dmem_axi` / routers / reset | 57 / 44 / 189 / 160 / 7 | 189 / 67 / 143 / 5 / 8 | 0 | 0 |

**BPU vs rest (post-route):** сумма `i_bht + i_btb + i_ibtb + i_ras + i_bpred`
= **5 070 LUT (36.7 % top; 38.1 % core)** и **4 292 FF (55.5 % top; 58.9 %
core)**. Основные потребители BPU: BHT — 4 002 LUT / 3 072 FF (BHT 1024×3 бит
реализован как регистры + большие mux), BTB — 705 LUT (+344 LUTRAM) / 1 024 FF,
IBTB — 174 LUT (+76 LUTRAM) / 64 FF, RAS — 153 LUT / 132 FF, BPred — 36 LUT.
Для сравнения, EXU — 5 814 LUT (42.1 % top), TCM — 16 BRAM (вся BRAM в
кластере), DSP — 4 в ALU (быстрый умножитель).

### 4.2 Тайминг / STA (Vivado post-synth и post-route)

30 MHz, slow/fast corners, `timing_route_summary.rpt`:

| Домен | WNS (ns) | TNS (ns) | Failing / Total endpoints | WHS (ns) | THS (ns) | WPWS (ns) |
|---|---:|---:|---:|---:|---:|---:|
| CPU_CLK post-synth | +11.941 | 0.000 | 0 / 14 675 | +0.217 | 0.000 | 15.416 |
| CPU_CLK **post-route** | **+2.578** | 0.000 | 0 / 14 675 | **+0.054** | 0.000 | 15.416 |
| JTAG_TCK post-synth | +46.772 | 0.000 | 0 / 176 | +0.258 | 0.000 | 49.500 |
| JTAG_TCK post-route | +45.773 | 0.000 | 0 / 176 | +0.144 | 0.000 | 49.500 |
| Inter-clock | — | — | — | — | — | — (домены async) |

`All user specified timing constraints are met`; всего 20 634 endpoints (из них
14 675 в CPU_CLK; 176 в JTAG_TCK; остальные — I/O/rtc/незатактированные, см.
ниже). **WHS post-route = +0.054 ns** — маленький, но положительный; hold
failing endpoints = 0. WPWS = 15.416 ns.

Худший setup-путь post-route (fixed):
`i_core_top/i_pipe_top/i_pipe_exu/exu_queue_reg[rs1_addr][1]/C` →
`i_core_top/i_pipe_top/i_pipe_ifu/imem_addr_ff_reg[3]_rep__1/D`;
data path **30.604 ns** (logic 7.431 ns / 24.3 %, route 23.173 ns / 75.7 %),
**30 logic levels** (CARRY4=9, LUT2=1, LUT3=2, LUT4=5, LUT5=4, LUT6=9),
slack +2.578 ns. Худший hold: `pc_curr_ff_reg[2]_rep` → BTB
`tag_q_reg_64_127_9_11/RAMA/WADR0` (RAMD64E), slack +0.054 ns.

Post-synth худший путь: TDU `csr_tdata2_ff_reg[1][3]` → IFU
`imem_addr_ff_reg[29]`, 21.352 ns (route estimate 13.631 ns), 39 levels, slack
+11.941 ns. То есть **pre-route оценка оптимистична**: после route задержка
трассы выросла, WNS упал с +11.9 до +2.58 ns.

**Fmax:** экстраполяция `1/(33.333−2.578) = 32.5 MHz` (post-route). Это не
sweep: при 30 MHz constraint tool не обязан выжимать максимум, но и запас на
30 MHz всего 2.58 ns; для частот > ~32.5 MHz потребуется отдельный
timing-closure (более жёсткий constraint / directive / pipeline).

`check_timing` (post-route, fixed):
* `no_clock`: 1 — `i_timer/rtc_sync_reg[0]/C` (`rtc_clk` в board-top = 1'b0).
* `unconstrained_internal_endpoints`: 2 (тот же rtc-регистр и связанный путь).
* `no_input_delay`: 168; `no_output_delay`: 174 — AXI/JTAG/IRQ/fuse порты
  кластера без board I/O delays (см. §2).
* `multiple_clock`: 0; `loops`: 0; `latch_loops`: 0; `partial_*_delay`: 0.
* JTAG-домен теперь ограничен (`JTAG_TCK` 100 ns) и не попадает в
  unconstrained; в board-проекте он также false-path к CPU.

### 4.3 Энергопотребление (Vivado `report_power`, vectorless)

| | post-synth | post-route |
|---|---:|---:|
| Total On-Chip Power (W) | 0.125 | **0.126** |
| Dynamic (W) | 0.040 | **0.041** |
| Device Static (W) | 0.085 | **0.085** |
| Junction Temperature (°C) | 25.6 | 25.6 |
| Max Ambient (°C) | 84.4 | 84.4 |
| Confidence Level | Medium | Medium |
| Simulation Activity File | — | — |

On-chip components post-route: Clocks 0.010 W, Slice Logic 0.008 W, Signals
0.013 W, Block RAM 0.010 W, DSPs <0.001 W, Static 0.085 W.

**Важно:** это **vectorless-оценка** Vivado (default switching activity; без
SAIF/VCD, без реальной программы/трафика). Она не равна измеренной мощности
на кристалле/плате; 0.085 W статики — это device static всего `xc7a100t`
(не «мощность ядра»), динамика ядра ~0.041 W при 30 MHz. Для честного
power-анализа нужен SAIF от RTL/gate-sim (например, xsim) и/или измерение на
плате; в этот timebox SAIF не снимался. I/O power в OOC-режиме отсутствует.

## 5. Fixed vs pre-fix (`8b25359`)

Pre-fix RTL взят как `git archive 8b25359 scr1/src`; отличие от fixed — 4 файла
(`scr1_pipe_btb.sv`, `scr1_pipe_exu.sv`, `scr1_pipe_ifu.sv`,
`scr1_pipe_top.sv`, +60/−27 строк): D-01 (entry-alignment/`btb_steerable`) и
D-02 (flush BTB на `fence.i`). Конфигурация, top, part, XDC, flow — идентичны;
pre-fix прогнан тем же `run_vivado.sh prefix` (и тем же Yosys flow).

| Метрика (Vivado) | fixed | pre-fix | Δ |
|---|---:|---:|---:|
| LUT post-synth | 14 481 | 14 768 | −287 (−1.94 %) |
| FF post-synth | 7 738 | 7 756 | −18 |
| LUT post-route | 13 824 | 14 060 | −236 (−1.68 %) |
| FF post-route | 7 738 | 7 756 | −18 |
| BRAM / DSP post-route | 16 / 4 | 16 / 4 | 0 / 0 |
| WNS CPU_CLK post-synth (ns) | +11.941 | +11.697 | +0.244 |
| WHS CPU_CLK post-synth (ns) | +0.217 | +0.205 | +0.012 |
| WNS CPU_CLK post-route (ns) | **+2.578** | +1.664 | **+0.914** |
| WHS CPU_CLK post-route (ns) | +0.054 | +0.074 | −0.020 |
| TNS / THS post-route (ns) | 0 / 0 | 0 / 0 | 0 |
| Power total route (W) | 0.126 | 0.128 | −0.002 |
| — dynamic route (W) | 0.041 | 0.044 | −0.003 |
| — static route (W) | 0.085 | 0.085 | 0 |

**Где именно дельта (post-route, по иерархии):**
* BPU-блоки: BHT 4002 vs 4011 (−9), BTB 705 vs 715 (−10), IBTB 174 vs 136
  (+38), RAS 153 vs 162 (−9), BPred 36 vs 36 (0) → **BPU суммарно +10 LUT
  (0.2 %), 0 FF**; FF BPU 4292 в обоих.
* EXU: 5814 vs 6045 (**−231**), в т.ч. ALU 3616 vs 3810 (−194), LSU 275 vs 315
  (−40); собственно EXU 1923 vs 1920. Это не BPU и не связано напрямую с
  D-01/D-02 (в EXU добавлен только выход `exu2ifu_fencei_o`); разница —
  результат boundary-оптимизации/маппинга. Yosys для EXU/ALU разницы не видит.
* IFU own: 235 vs 225 (+10, локальные LUT в иерархическом отчёте; сумма
  дочерних BPU-блоков 5070/5060, небольшая разница — LUT combining); TCM 63 vs 85 (−22); AXI bridges/routers: −14/−14/
  +14 и т.п. — тоже маппинговая вариативность.
* FF: −18 в основном за счёт EXU (369 vs 382) и мелких изменений.

**Интерпретация.** Фиксы D-01/D-02 не увеличивают площадь: в этом Vivado
прогоне fixed даже немного меньше (−1.7 % LUT, −0.23 % FF), но большая часть
LUT-дельты — в EXU/ALU, а не в изменённых BPU-блоках, и Yosys даёт лишь −0.19 %
LUT. Корректный вывод: **влияние фиксов на площадь мало (в пределах ~2 % LUT)
и в основном обусловлено маппингом; BPU-часть практически не изменилась**.
Тайминг fixed лучше на +0.914 ns WNS post-route (32.5 vs 31.6 MHz Fmax);
hold — в пределах 0.02 ns (оба положительные, но запас мал). Power — в
пределах 0.002 W (vectorless).

## 6. Yosys: кросс-проверка и breakdown

### 6.1 Yosys 0.71 (yowasp): `parse/proc/opt/stat` (core-only, RTLIL)

| | fixed | pre-fix |
|---|---:|---:|
| RTLIL cells (total) | 15 411 | 15 404 |
| memories / memory bits | 8 / 20 152 | 8 / 20 152 |
| `$mux` / `$eq` / `$adffe` | 8 036 / 3 413 / 1 206 | 8 034 / 3 413 / 1 206 |
| `$mul` | 1 | 1 |

Это RTLIL-уровень (до ABC), не LUT/FF; показывает, что чтение/элаборация и
`proc/opt` проходят, и что структурная разница fixed/pre-fix — единицы ячеек
(+7 RTLIL cells). ABC в yowasp-сборке 0.71 не работает (см. §3), поэтому
mapped-числа ниже — на native Yosys 0.33.

### 6.2 Yosys 0.33 native: `synth_xilinx -family xc7` (core-only)

| | fixed | pre-fix | Δ |
|---|---:|---:|---:|
| LUT1..LUT6 (сумма LUT-ячеек) | **14 739** | 14 767 | −28 (−0.19 %) |
| FDCE/FDPE/FDRE/FDSE (FF) | **6 247** | 6 247 | 0 |
| DSP48E1 | 4 | 4 | 0 |
| RAM64M (distributed RAM) | 112 | 112 | 0 |
| CARRY4 | 218 | 218 | 0 |
| IBUF / OBUF | 226 / 108 | 226 / 108 | 0 |
| всего cells | **30 361** | 30 392 | −31 (−0.10 %) |

(В Yosys-прогоне top `scr1_core_top`; IBUF/OBUF включены — это не OOC.
Vivado core-only post-synth, fixed: 13 907 LUT / 7 290 FF; Yosys LUT +6 %,
FF −14 % — разница маппинга памяти/регистров; DSP 4 совпадает. BRAM в
core-top нет.)

Yosys breakdown BPU (fixed, `synth_xilinx`, core-only):

| Блок | LUT* | FF | RAM64M |
|---|---:|---:|---:|
| `scr1_pipe_bht` | 5 816 | 3 072 | 0 |
| `scr1_pipe_btb` | 2 336 | 1 024 | 92 |
| `scr1_pipe_ibtb` | 116 | 64 | 20 |
| `scr1_pipe_ras` | 132 | 132 | 0 |
| `scr1_pipe_bpred` | 49 | 0 | 0 |
| **BPU итого** | **8 449 (57.3 % core LUT)** | **4 292 (68.7 % core FF)** | 112 |

\* Yosys LUT-ячейки (без LUT6_2 dual-output) и его маппинг распределённой
памяти заметно отличаются от Vivado: Yosys кладёт BTB в 92 RAM64M + 2336 LUT,
Vivado — в 344 LUTRAM + 705 LUT (и BHT 5816 vs 4002 LUT). Поэтому для
**абсолютных** чисел площади и BPU-доли авторитетен Vivado (§4.1), а Yosys
используется как независимая проверка порядка величин и как качественное
подтверждение «BPU — крупнейший потребитель LUT/FF».

### 6.3 Yosys 0.33 native: generic `synth` (core-only)

| | fixed | pre-fix | Δ |
|---|---:|---:|---:|
| всего generic cells | 112 384 | 112 158 | +226 (+0.20 %) |
| FF-ячейки | 26 025 | 26 025 | 0 |
| `$_MUX_` | 27 229 | 27 229 | 0 |
| прочая логика | 59 130 | 58 904 | +226 |

Generic `synth` (без Xilinx-примитивов) даёт «сырой» gate-level счётчик; он
подтверждает неизменность числа FF и малую (±0.2 %) разницу логики.

## 7. Что не проверено / ограничения (честно)

1. **ASIC sign-off не выполнен.** В окружении нет ASIC PDK (sky130/gf180/
   nangate/asap7 и т.п.), OpenROAD, OpenSTA/PrimeTime, Synopsys DC/PrimePower,
   Cadence Genus/Innovus. Проверено `command -v` и поиском по
   `/home/toast`, `/opt`, `/usr` — пусто. Поэтому нет ASIC-площади в µm²,
   ASIC STA (setup/hold на целевой технологии), ASIC power/IR-drop.
   FPGA timing ≠ ASIC STA; 7-series LUT/FF/BRAM/DSP ≠ стандартные ячейки.
2. **Не board build.** Нет MIG DDR2, AXI SmartConnect, UART, MMCM, пинов
   платы; нет board I/O timing и проверки реальной частоты 30 MHz на плате;
   bitstream/board-тест не запускались. Оригинальный `nexys4ddr_scr1.tcl`
   не создавался (нет Digilent board files).
3. **OOC-ограничения.** `-mode out_of_context`: 0 IBUF/OBUF, clock
   insertion/skew оцениваются от порта (предупреждения `[Timing 38-242]
   HD.CLK_SRC ... not set`), нет реального MMCM/BUFG-дерева board-проекта;
   WNS/WHS — register-to-register, I/O paths не ограничены (168
   no_input_delay / 174 no_output_delay), `rtc_clk` не затактирован (1
   no_clock + 2 unconstrained internal endpoints — как в board, где rtc_clk=0).
4. **Тайминг на 30 MHz имеет малый запас** (WNS +2.58 ns, WHS +0.054 ns;
   Fmax ≈ 32.5 MHz — экстраполяция). Это не значит «дизайн не работает на
   30 MHz» (проходит), но для >30 MHz/ASIC нужен отдельный timing-closure.
   Place/route при 30 MHz не оптимизировал под максимум; sweep частот не
   делался.
5. **Power — vectorless-оценка** (`report_power` без SAIF), confidence Medium;
   не измерение на плате/кристалле. Нет switching activity от реальной
   программы, нет SAIF/VCD, нет IR-drop/thermal/board power. 0.085 W статики —
   device static всего xc7a100t.
6. **Gate-level simulation** (post-synth/post-route) с 62-тестами не
   запускалась; функциональная верификация — отдельный трек (fixed baseline
   62 теста).
7. **Yosys:** 0.71 (запрошенная версия) не тянет ABC в этой сборке и не
   маппит `scr1_top_axi`; mapped-числа получены native Yosys 0.33 на
   core-only top (`scr1_core_top`), с IBUF/OBUF, и с mapping-отличиями от
   Vivado. Yosys 0.71 `parse/proc/opt/stat` — RTLIL, не площадь.
8. **BPU-off baseline** не измерялся (в задачу как обязательное не входило);
   при необходимости — отдельный прогон с `SCR1_BPRED_EN` off (потребует
   правки конфигурации в temp-копии).
9. **Промежуточные ошибки/обходы** (для прозрачности): (a) полный board-проект
   не создавался — нет board files; (b) первый non-project `read_verilog
   -include_dirs` не поддерживается в 2023.2 → project-mode; (c)
   `report_timing_summary -delay_type max_min` → корректно `min_max`;
   (d) `report_qor` удалён в 2023.2 → убран; (e) `place_design` упал
   `[Place 30-415] IO Placement failed ... 543 I/O ports ... 210 available`
   → `-mode out_of_context`; (f) Yosys 0.71: `$clog2`, unpacked structs,
   `return`, `'{...}`, `$bits(type)`, user-type casts, 2-D packed arrays —
   обойдены в temp-копии (`yosys_prep.py`); ABC 0.71 молча выходит → native
   0.33. Финальные прогоны fixed/prefix: Vivado `rc=0`, Yosys `rc=0`.

## 8. Рекомендация owner

1. **M7 (backend):** считать FPGA-часть backend на fixed baseline **выполненной**
   (площадь/тайминг/power измерены и воспроизводимы), но **не ASIC sign-off**.
   В формулировке статуса явно указать: «FPGA (Vivado 2023.2, xc7a100t,
   30 MHz, core-cluster OOC); ASIC sign-off открыт — нужен PDK/OpenSTA/power».
2. **Перед финальным release** желательно:
   * повторить fixed/pre-fix прогон (или хотя бы fixed) для подтверждения
     LUT-дельты: она мала и частично маппинговая; BPU-часть стабильна;
   * если целевая частота >30 MHz — отдельный timing-closure (поднять
     constraint до 40–50 MHz и оптимизировать критический путь
     EXU→IFU `imem_addr`; в нём 30 уровней логики и 23 ns route);
   * снять SAIF с RTL-симуляции (xsim/UVM) для activity-based power и
     повторить `report_power -activity`; для board-power — измерить на плате;
   * при появлении PDK/OpenROAD/OpenSTA — отдельный ASIC-прогон (площадь в
     µm², STA, power) на тех же RTL-конфигурациях; FPGA-числа в ASIC-отчёт
     не переносить.
3. **Риски/замечания:** WHS +0.054 ns (малый hold-запас, но pass);
   OOC clock skew оценка; power vectorless; JTAG/rtc/I/O не покрыты
   board-constraints (в board-проекте JTAG false-path и rtc_clk=0).
4. **Что не менялось:** RTL `scr1/src/**` не тронут; коммитов/push нет;
   другие worktree не затрагивались. Добавлены только backend-скрипты/доки и
   этот отчёт (см. `backend.patch`).

## 9. Артефакты и воспроизводимость

| Артефакт | Путь |
|---|---|
| Этот отчёт | `/home/toast/pvo_backend/BACKEND_REPORT.md` |
| Патч (новые скрипты/доки от `04e6324`) | `/home/toast/pvo_backend/backend.patch` |
| Скрипты/методика | `scr1/bpd_docs/backend/{README.md,run_vivado.sh,vivado_backend.tcl,core_clk.xdc,run_yosys.sh,yosys_prep.py}` |
| Vivado fixed reports | `scr1/build/backend/vivado_fixed/reports/` |
| Vivado prefix reports | `scr1/build/backend/vivado_prefix/reports/` |
| Yosys fixed/prefix logs | `scr1/build/backend/yosys_{fixed,prefix}/` и `/tmp/backend_yosys_*_{fixed,prefix}.log` |
| Vivado логи | durable tracked: `scr1/bpd_docs/backend/logs/vivado_{fixed,prefix}.log` (включают Post Routing Timing Summary WNS 2.578/1.664, WHS 0.054/0.074; добавлены `git add -f`, т.к. `.gitignore` игнорирует `*.log`); Yosys mapped-логи: `logs/yosys_xilinx_{fixed,prefix}.log.gz` (LUT 14739/14767, FF 6247/6247, cells 30361/30392), `logs/yosys_generic_fixed.log.gz`; ephemeral `/tmp/backend_vivado_{fixed,prefix}_console.log` |

**Проверка патча.** `backend.patch` — diff от `04e6324` только на новые
файлы (7 files): `BACKEND_REPORT.md` + 6 файлов `scr1/bpd_docs/backend/`
(`README.md`, `core_clk.xdc`, `run_vivado.sh`, `run_yosys.sh`,
`vivado_backend.tcl`, `yosys_prep.py`). `git add -N` → `git diff --stat` →
`backend.patch` → `git reset`; после reset новые файлы остаются untracked,
`git diff --stat` пуст (tracked RTL не изменён). Apply-check на чистом
архиве `04e6324` (`git archive 04e6324 | tar -x`):
`git apply --check backend.patch` → **rc=0**, `git apply backend.patch` →
**rc=0**; после применения `scr1/src/**` побайтно совпадает с
`/home/toast/pvo_backend/scr1/src`. RTL-файлы в патч не входят; коммитов/push
не было.


**Durability note (2026-12-25).** Worktree `/home/toast/pvo_backend` с
`scr1/build/backend/vivado_{fixed,prefix}/reports/` и `yosys_{fixed,prefix}/`
был удалён после копирования артефактов в основной репозиторий. Durable и
**закоммичены в git**: этот отчёт (`proposals/BACKEND.md`), `proposals/backend.patch`,
скрипты `scr1/bpd_docs/backend/`, полные Vivado-логи
`scr1/bpd_docs/backend/logs/vivado_{fixed,prefix}.log` (содержат итоговые
WNS/WHS/route timing summaries: fixed WNS 2.578/WHS 0.054, prefix WNS 1.664/WHS
0.074) и Yosys mapped-логи `logs/yosys_xilinx_{fixed,prefix}.log.gz`
(LUT 14739/14767, FF 6247/6247, cells 30361/30392). **Сырые Vivado per-metric
отчёты** (`utilization_route.rpt`, `power_route.rpt`, `timing_route_summary.rpt`)
в репозиторий не копировались и после удаления worktree недоступны, поэтому
числа **LUT 13824/14060, FF 7738/7756, BRAM 16, DSP 4, power 0.126/0.128 W**
подтверждены только этим отчётом (и согласуются с Yosys/логами качественно);
для их независимой повторной проверки нужен перезапуск
`run_vivado.sh fixed|prefix` (~20 мин на вариант). Это ограничение evidence-
durability, а не меняет выводы; при release sign-off рекомендуется сохранить
raw reports в release-артефактах.
