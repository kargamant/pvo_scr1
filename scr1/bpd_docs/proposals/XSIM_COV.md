# XSIM_COV_REPORT — interim xsim 2023.2 code coverage (`--cc_type sbct`)

> **Post-COV2 status note (baseline `0b76537`, 2026-12-25; COV2 integrated in `6e5aba7`):**
> this report is for baseline `71a681a`; **xsim was not re-run after COV2**. Its result
> **101/101 PASS (890 s)** and **all xsim numbers below are unchanged** (baseline 83 BPU
> tests / 101 core runs; RTL/TB/tests unchanged). COV2 adds **wait-state coverage runs**
> (`COV_WAIT=1` default: `bpu_wfi_halt`, `bpu_imem_err` × `IMEM_PATTERN=FFFFFFF0`,
> `00000000`) **only to the Verilator `run_codecov.sh`**; the xsim flow
> (`run_xsim_codecov.sh`) was **not updated** and has no `COV_WAIT`. COV2 coverage numbers
> (Verilator 143 L2 runs = 139 default + 4 wait; scope **97.36/97.21/94.00/83.56**; RTL
> 69.51/62.80/71.31/62.55; BPU 95.45/95.24/92.86/85.54; IFU 96.74/97.24/96.49/80.91; EXU
> 98.90/98.00/91.23/83.04) are **Verilator-only** and do not replace xsim numbers. **Plan
> (not done):** if wait-state coverage is wanted on the interim xsim tool, add the same two
> tests under the two `IMEM_PATTERN` patterns to `run_xsim_codecov.sh` (101 → 105 runs) and
> re-run; see [`COV2.md`](COV2.md) and [`../code_coverage.md`](../code_coverage.md).

**Дата:** 2026-12-25  
**Baseline (current):** `71a681a` (COVLINE + COVTOG integrated; RTL unchanged == `bpd@7781aa6`; **83 BPU tests / 101 core runs** = 71 plain + 30 special). Historical: `171a073` (69 tests / 87 runs); `/home/toast/pvo_xsimcov`, detached HEAD `f4f4864777b7` (fixed-RTL baseline, 62 tests / 77 runs).
**Инструмент:** Vivado Simulator / `xelab` / `xcrg` 2023.2 (build 4029153), `--cc_type sbct` = statement, branch, condition, toggle  
**Статус:** flow реализован и выполнен на полном default-наборе **101/101 PASS** (baseline `71a681a`, **890 s**); исторические 87/87 и `-a` 78/78 — historical. Это **interim-измерение**, не M6 closure.

**Коротко (current default 101; statement / branch / condition / toggle bits):** SCOPE **309/319 (96.87%) / 250/258 (96.90%) / 72/75 (96.00%) / 17202/53488 (32.16%)** (fileavg 50.42%); BPU **52/56 (92.86%) / 36/38 (94.74%) / 12/12 (100.00%) / 14894/49364 (30.17%)** (fileavg 48.04%); IFU **138/143 (96.50%) / 118/122 (96.72%) / 49/49 (100.00%) / 1086/2186 (49.68%)**; EXU **119/120 (99.17%) / 96/98 (97.96%) / 11/14 (78.57%) / 1222/1938 (63.05%)**; RTL **1867/2488 (75.04%) / 1080/1697 (63.64%) / 158/281 (56.23%) / 25363/73282 (34.61%)** (fileavg 44.77%); ALL **5112/6277 (81.44%) / 1930/2906 (66.41%) / 410/613 (66.88%) / 28397/101630 (27.94%)** (fileavg 35.77%). FSM и MC/DC не измеряются; xcrg dashboard Toggle — per-file average, не bit-weighted. **Historical 87/87 (`171a073`)**: SCOPE 94.36/91.86/94.67/6.99; BPU 92.86/94.74/100/3.31; IFU 95.80/93.44/97.96/47.44; EXU 93.33/88.78/78.57/55.26; RTL 68.77/58.99/46.62/15.39; ALL 78.92/63.49/62.11/14.04. **Historical 77/77**: SCOPE 94.36/91.86/93.33/6.35; BPU 92.86/94.74/100/2.77; IFU 95.80/93.44/97.96/47.44; EXU 93.33/88.78/71.43/51.29; RTL 66.52/55.86/45.20/14.07; ALL 77.99/61.63/60.46/13.06.

> **Границы измерения.** xsim 2023.2 `--cc_type sbct` не поддерживает FSM и MC/DC; они **не измерены** (отложены до появления инструмента, **не waiver**). Condition coverage xsim — это outcome-покрытие условий, **не MC/DC**. В текущем наборе появились gap-closing тесты COVLINE/COVTOG (кодовое покрытие; toggle/error/TDU/CSR/WFI), но functional-бины не изменились (709/962, 136/117), и §5.3 не выполнен. Числа Verilator 5.055 (current, после COV2: 143 L2 = 139 default + 4 wait, 83 BPU + 56 ISA; scope 97.36/97.21/94.00/83.56) остаются отдельными provisional-числами; они не заменены и не совпадают с xsim по определениям метрик и набору тестов. xsim после COV2 не перезапускался; COV_WAIT есть только в Verilator-скрипте.

**Артефакты (current):** этот отчёт; рабочие логи/БД/HTML — `/tmp/int4_xsim_cc/work101/` (101 прогон; `report/`, `logs/`, `run_meta.json`); stdout — `/tmp/int4_logs/xsim_cc.log`. Historical: `/tmp/int3_xsim_cc/work87/` (87), `/tmp/xsimcov_work/` (77), `/tmp/xsimcov_work_a/` (78, `-a`), `/tmp/xsimcov_smoke/`, `/tmp/xsimcov_full.log`, `/tmp/xsimcov_full_a.log`; [`xsimcov.patch`](xsimcov.patch) (diff от `f4f4864`, historical first version).

## 1. Фактические числа xsim (current default 101 прогонов, baseline `71a681a`)

| группа | файлов | statement | branch | condition | toggle bits | toggle xcrg-fileavg |
|---|---:|---:|---:|---:|---:|---:|
| ALL | 44 | 5112/6277 (81.44%) | 1930/2906 (66.41%) | 410/613 (66.88%) | 28397/101630 (27.94%) | 35.77% |
| RTL | 32 | 1867/2488 (75.04%) | 1080/1697 (63.64%) | 158/281 (56.23%) | 25363/73282 (34.61%) | 44.77% |
| RTL_TB | 43 | 5112/6277 (81.44%) | 1930/2906 (66.41%) | 410/613 (66.88%) | 28375/86458 (32.82%) | 36.60% |
| SCOPE | 7 | 309/319 (96.87%) | 250/258 (96.90%) | 72/75 (96.00%) | 17202/53488 (32.16%) | 50.42% |
| BPU | 5 | 52/56 (92.86%) | 36/38 (94.74%) | 12/12 (100.00%) | 14894/49364 (30.17%) | 48.04% |
| IFU | 1 | 138/143 (96.50%) | 118/122 (96.72%) | 49/49 (100.00%) | 1086/2186 (49.68%) | 49.68% |
| EXU | 1 | 119/120 (99.17%) | 96/98 (97.96%) | 11/14 (78.57%) | 1222/1938 (63.05%) | 63.05% |
| RTL_OTHER | 25 | 1558/2169 (71.83%) | 830/1439 (57.68%) | 86/206 (41.75%) | 8161/19794 (43.19%) | 43.19% |
| TB | 11 | 3245/3789 (85.64%) | 850/1209 (70.31%) | 252/332 (75.90%) | 3012/13176 (22.86%) | 12.81% |
| UVM_LIB | 1 | 0/0 (0.00%) | 0/0 (0.00%) | 0/0 (0.00%) | 22/15172 (0.14%) | 0.14% |
| UNMAPPED | 0 | 0/0 (0.00%) | 0/0 (0.00%) | 0/0 (0.00%) | 0/0 (0.00%) | 0.00% |

**Historical (87 прогонов, baseline `171a073`):** ALL 4930/6247 (78.92%) / 1840/2898
(63.49%) / 377/607 (62.11%) / 14229/101370 (14.04%); RTL 1711/2488 (68.77%) / 1001/1697
(58.99%) / 131/281 (46.62%) / 11281/73282 (15.39%); SCOPE 301/319 (94.36%) / 237/258
(91.86%) / 71/75 (94.67%) / 3741/53488 (6.99%); BPU 52/56 / 36/38 / 12/12 / 1633/49364
(3.31%); IFU 137/143 / 114/122 / 48/49 / 1037/2186 (47.44%); EXU 112/120 / 87/98 / 11/14
(78.57%) / 1071/1938 (55.26%); RTL_OTHER 1410/2169 / 764/1439 / 60/206 / 7540/19794;
TB 3219/3759 / 839/1201 / 246/326 / 2926/12916.

**Historical (77 прогонов, fixed-RTL `f4f4864`):** ALL 4872/6247 (77.99%) / 1786/2898
(61.63%) / 367/607 (60.46%) / 13238/101370 (13.06%); RTL 1655/2488 (66.52%) / 948/1697
(55.86%) / 127/281 (45.20%) / 10312/73282 (14.07%); SCOPE 301/319 (94.36%) / 237/258
(91.86%) / 70/75 (93.33%) / 3398/53488 (6.35%); BPU 52/56 / 36/38 / 12/12 / 1367/49364
(2.77%); IFU 137/143 / 114/122 / 48/49 / 1037/2186; EXU 112/120 / 87/98 / 10/14 (71.43%)
/ 994/1938 (51.29%); RTL_OTHER 1354/2169 / 711/1439 / 57/206 / 6914/19794; TB 3217/3759 /
838/1201 / 240/326 / 2904/12916; UVM_LIB 22/15172.

Группы (как в `scr1/sim/codecov_report.py` и отчёте xcrg):
- **RTL** — все 32 файла `scr1/src/**`, попавшие в xcrg-отчёт.
- **SCOPE** = **BPU + IFU + EXU** (7 файлов, scope §5.3): BPU = `scr1_pipe_bpred.sv`, `scr1_pipe_bht.sv`, `scr1_pipe_btb.sv`, `scr1_pipe_ibtb.sv`, `scr1_pipe_ras.sv`; IFU = `scr1_pipe_ifu.sv`; EXU = `scr1_pipe_exu.sv`.
- **RTL+TB** — RTL и тестбенч (32 RTL + 11 TB), без UVM-библиотеки; удобно для сравнения с Verilator «RTL+TB».
- **TB** = 11 файлов `scr1/tb/**` и `scr1/sim/bpu_l2/rvfi_tap.sv` (включая `tb_top.sv`, `scr1_memory_tb_ahb.sv`, `bp_core_assertions.sv`, `bpu_uvm_pkg.sv`, `bp_*_pkg.sv`, интерфейсы).
- **UVM_LIB** — 1 файл встроенного `xlnx_uvm_package.sv` из поставки Vivado (`/proj/xbuilds/...`): statement/branch/condition = 0, только toggle-биты; в RTL-итоги не входит.
- **ALL** — все 44 файла, которые xcrg вывел в отчёте (32 RTL + 11 TB + 1 UVM_LIB).

**xcrg dashboard (официальная сводка xcrg, current 101):** files=44, modules=50, instances=5959;
Statement=81.4402, Branch=66.4143, Condition=66.8842, Toggle=35.77 (per-file average). Historical 87:
instances=5133; Statement=78.9179, Branch=63.4921, Condition=62.1087, Toggle=32.41. Historical 77:
instances=4543; Statement=77.9894, Branch=61.6287, Condition=60.4613, Toggle=30.58. В терминале xcrg `Statement` называется `Line Coverage Score`; в HTML — `Statement Coverage Score`.

> **Важно про Toggle в xcrg.** `Toggle Coverage Score` в dashboard — это **среднее арифметическое per-file toggle-процентов** (проверено на smoke: 21.99 при точном среднем 21.997), а не отношение покрытых toggle-точек к общим. В таблице выше `toggle bits` — честное отношение `covered/total` по битовым направлениям; `toggle xcrg-fileavg` — среднее per-file (для ALL совпадает с dashboard с точностью до округления). Для scope/RTL значимая величина — `toggle bits`; xcrg-число для ALL завышено за счёт маленьких файлов с высоким процентом. Для этого запуска: xcrg dashboard Toggle=30.58%, bit-weighted ALL=13.06%.

**Что именно вошло в отчёт (current):** 44 файла = 32 RTL + 11 TB + 1 UVM_LIB; xcrg
сгенерировал 44 per-file HTML-страницы; merged DB и HTML — в
`/tmp/int4_xsim_cc/work101/` (instances=5959 из-за `*_mcopyN` копий); логов прогонов: 101.
Historical 87: `/tmp/int3_xsim_cc/work87/` (instances=5133, 87 логов).
Historical 77: `/tmp/xsimcov_work/work/` (merged DB 4.5 MB, HTML 838.6 MB, instances=4543,
77 логов).

**Цели §5.3 (line≥99, branch≥98, condition≥95, toggle≥90, FSM 100%):** по scope (BPU+IFU+EXU) xsim на baseline `71a681a` даёт statement 96.87%, branch 96.90%, condition 96.00%, toggle bits 32.16%; BPU 92.86/94.74/100.00/30.17%, IFU 96.50/96.72/100.00/49.68%, EXU 99.17/97.96/78.57/63.05%. **Цели не достигнуты** (BPU condition 100% — это 12 точек, при 0 condition-точках в RAS и без MC/DC; не считать выполнением condition-цели; line/branch/condition/toggle ни в одном scope не достигают всех порогов). FSM не измерялся.

Полные per-file данные (включая TB/UVM_LIB): `/tmp/int3_xsim_cc/work87/report/codecov_files.csv`; машиночитаемая сводка: `codecov_summary.csv` / `.json`; человекочитаемая: `codecov_summary.md` / `.txt`. Сверка парсера: 44/44 per-file `covered/total` совпали с `files.html` scores (расхождение ≤0.02 п.п.), суммы по Statement/Branch/Condition совпадают с xcrg dashboard.

### 1.1 Per-file RTL (32 файла, current 101; порядок — как в отчёте xcrg)

| группа | файл | statement | branch | condition | toggle bits |
|---|---|---|---:|---:|---:|
| RTL_OTHER | `src/top/scr1_top_ahb.sv` | 0/0 (0.00%) | 0/0 (0.00%) | 0/0 (0.00%) | 1036/1580 (65.57%) |
| RTL_OTHER | `src/core/scr1_core_top.sv` | 0/0 (0.00%) | 2/2 (100.00%) | 0/0 (0.00%) | 268/862 (31.09%) |
| RTL_OTHER | `src/core/scr1_scu.sv` | 29/51 (56.86%) | 18/38 (47.37%) | 0/3 (0.00%) | 60/244 (24.59%) |
| RTL_OTHER | `src/core/primitives/scr1_reset_cells.sv` | 15/15 (100.00%) | 16/22 (72.73%) | 0/6 (0.00%) | 98/100 (98.00%) |
| RTL_OTHER | `src/core/pipeline/scr1_pipe_top.sv` | 0/0 (0.00%) | 0/0 (0.00%) | 0/0 (0.00%) | 1370/2464 (55.60%) |
| IFU | `src/core/pipeline/scr1_pipe_ifu.sv` | 138/143 (96.50%) | 118/122 (96.72%) | 49/49 (100.00%) | 1086/2186 (49.68%) |
| BPU | `src/core/pipeline/scr1_pipe_bpred.sv` | 6/6 (100.00%) | 9/9 (100.00%) | 8/8 (100.00%) | 430/466 (92.27%) |
| BPU | `src/core/pipeline/scr1_pipe_ibtb.sv` | 7/7 (100.00%) | 5/5 (100.00%) | 1/1 (100.00%) | 4265/7612 (56.03%) |
| BPU | `src/core/pipeline/scr1_pipe_ras.sv` | 14/18 (77.78%) | 8/10 (80.00%) | 0/0 (0.00%) | 126/200 (63.00%) |
| RTL_OTHER | `src/core/pipeline/scr1_pipe_idu.sv` | 324/412 (78.64%) | 69/120 (57.50%) | 2/2 (100.00%) | 194/194 (100.00%) |
| EXU | `src/core/pipeline/scr1_pipe_exu.sv` | 119/120 (99.17%) | 96/98 (97.96%) | 11/14 (78.57%) | 1222/1938 (63.05%) |
| RTL_OTHER | `src/core/pipeline/scr1_pipe_ialu.sv` | 75/85 (88.24%) | 69/88 (78.41%) | 6/25 (24.00%) | 1158/1650 (70.18%) |
| RTL_OTHER | `src/core/pipeline/scr1_pipe_lsu.sv` | 22/22 (100.00%) | 27/27 (100.00%) | 26/27 (96.30%) | 102/102 (100.00%) |
| RTL_OTHER | `src/core/pipeline/scr1_pipe_mprf.sv` | 4/4 (100.00%) | 7/7 (100.00%) | 0/0 (0.00%) | 1025/2086 (49.14%) |
| RTL_OTHER | `src/core/pipeline/scr1_pipe_csr.sv` | 173/209 (82.78%) | 124/174 (71.26%) | 3/3 (100.00%) | 727/2398 (30.32%) |
| RTL_OTHER | `src/core/pipeline/scr1_ipic.sv` | 124/134 (92.54%) | 68/78 (87.18%) | 2/2 (100.00%) | 182/904 (20.13%) |
| RTL_OTHER | `src/core/pipeline/scr1_pipe_tdu.sv` | 215/236 (91.10%) | 64/96 (66.67%) | 8/24 (33.33%) | 182/1068 (17.04%) |
| RTL_OTHER | `src/core/pipeline/scr1_pipe_hdu.sv` | 97/158 (61.39%) | 55/116 (47.41%) | 3/17 (17.65%) | 128/814 (15.72%) |
| RTL_OTHER | `src/core/scr1_tapc.sv` | 38/91 (41.76%) | 23/86 (26.74%) | 0/8 (0.00%) | 3/90 (3.33%) |
| RTL_OTHER | `src/core/scr1_tapc_shift_reg.sv` | 4/16 (25.00%) | 2/10 (20.00%) | 0/0 (0.00%) | 2/284 (0.70%) |
| RTL_OTHER | `src/core/scr1_tapc_synchronizer.sv` | 37/52 (71.15%) | 17/26 (65.38%) | 0/0 (0.00%) | 2/72 (2.78%) |
| RTL_OTHER | `src/core/scr1_dmi.sv` | 16/30 (53.33%) | 9/15 (60.00%) | 0/4 (0.00%) | 2/482 (0.41%) |
| RTL_OTHER | `src/core/scr1_dm.sv` | 117/362 (32.32%) | 59/294 (20.07%) | 3/43 (6.98%) | 44/1550 (2.84%) |
| RTL_OTHER | `src/top/scr1_tcm.sv` | 14/17 (82.35%) | 8/13 (61.54%) | 2/4 (50.00%) | 262/348 (75.29%) |
| RTL_OTHER | `src/top/scr1_dp_memory.sv` | 3/8 (37.50%) | 3/7 (42.86%) | 0/0 (0.00%) | 72/142 (50.70%) |
| RTL_OTHER | `src/top/scr1_timer.sv` | 80/83 (96.39%) | 54/60 (90.00%) | 4/5 (80.00%) | 258/718 (35.93%) |
| RTL_OTHER | `src/top/scr1_imem_router.sv` | 26/26 (100.00%) | 19/23 (82.61%) | 5/6 (83.33%) | 134/270 (49.63%) |
| RTL_OTHER | `src/top/scr1_dmem_router.sv` | 42/49 (85.71%) | 26/32 (81.25%) | 11/14 (78.57%) | 136/396 (34.34%) |
| RTL_OTHER | `src/top/scr1_imem_ahb.sv` | 30/33 (90.91%) | 27/33 (81.82%) | 3/5 (60.00%) | 200/274 (72.99%) |
| RTL_OTHER | `src/top/scr1_dmem_ahb.sv` | 73/76 (96.05%) | 64/72 (88.89%) | 8/8 (100.00%) | 516/702 (73.50%) |
| TB | `tb/uvm/core/scr1_memory_tb_ahb.sv` | 206/287 (71.78%) | 72/138 (52.17%) | 11/25 (44.00%) | 548/1218 (44.99%) |
| TB | `tb/uvm/bp/bp_core_assertions.sv` | 304/553 (54.97%) | 132/135 (97.78%) | 80/94 (85.11%) | 1636/8036 (20.36%) |
| TB | `sim/bpu_l2/rvfi_tap.sv` | 31/36 (86.11%) | 13/22 (59.09%) | 2/6 (33.33%) | 374/674 (55.49%) |
| UVM_LIB | `/proj/xbuilds/SWIP/9999.0_0820_0302/installs/lin64/Vivado/2024.1/data/system_verilog/uvm_1.2/xlnx_uvm_package.sv` | 0/0 (0.00%) | 0/0 (0.00%) | 0/0 (0.00%) | 22/15172 (0.15%) |
| TB | `tb/uvm/core/tb_top.sv` | 94/139 (67.63%) | 14/24 (58.33%) | 3/6 (50.00%) | 454/2262 (20.07%) |
| BPU | `src/core/pipeline/scr1_pipe_bht.sv` | 12/12 (100.00%) | 8/8 (100.00%) | 2/2 (100.00%) | 4/6148 (0.07%) |
| BPU | `src/core/pipeline/scr1_pipe_btb.sv` | 13/13 (100.00%) | 6/6 (100.00%) | 1/1 (100.00%) | 10069/34938 (28.82%) |
| TB | `tb/uvm/core/bpu_uvm_pkg.sv` | 160/262 (61.07%) | 33/100 (33.00%) | 4/13 (30.77%) | 0/64 (0.00%) |
| TB | `tb/uvm/bp/bp_ref_pkg.sv` | 153/171 (89.47%) | 27/35 (77.14%) | 32/38 (84.21%) | 0/0 (0.00%) |
| TB | `tb/uvm/bp/bp_pred_pkg.sv` | 194/201 (96.52%) | 49/69 (71.01%) | 0/2 (0.00%) | 0/922 (0.00%) |
| TB | `tb/uvm/bp/bp_cov_pkg.sv` | 2103/2140 (98.27%) | 510/686 (74.34%) | 120/148 (81.08%) | 0/0 (0.00%) |
| TB | `tb/uvm/bp/pred_if.sv` | 0/0 (0.00%) | 0/0 (0.00%) | 0/0 (0.00%) | 0/0 (0.00%) |
| TB | `tb/uvm/core/rip_if.sv` | 0/0 (0.00%) | 0/0 (0.00%) | 0/0 (0.00%) | 0/0 (0.00%) |
| TB | `tb/uvm/core/prog_if.sv` | 0/0 (0.00%) | 0/0 (0.00%) | 0/0 (0.00%) | 0/0 (0.00%) |

Historical per-file data (77 runs) is retained in `/tmp/xsimcov_work/work/report/codecov_summary.md`
and differs only in rows changed by the new tests/ISS model (BPU `bht`/`btb`/`ibtb`/`ras`
toggle, `scr1_pipe_ifu.sv` unchanged, `scr1_pipe_exu.sv` condition/toggle, `csr`, `ipic`,
`timer`, `mret`-related RTL_OTHER rows; exact 77 values in §1 historical summary).
The current 101-run per-file scores are in `/tmp/int4_xsim_cc/work101/report/codecov_files.csv`.

## 2. Feasibility: 2 теста и устройство xsim/xcrg

Smoke-прогон: `bpu_alias_deep` и `bpu_alias_mix` (`-n "bpu_alias_deep bpu_alias_mix"`), `/tmp/xsimcov_smoke`. Сборка `xvlog+xelab`: **26 s**; тесты: **5 s** (`bpu_alias_deep`) и **5 s** (`bpu_alias_mix`); всего 37 s; **2/2 PASS**; xcrg merge/report rc=0; 44/44 per-file HTML; ALL: statement 4199/6247 (67.22%), branch 1337/2898 (46.14%), condition 183/607 (30.15%), toggle bits 7371/101370 (7.27%) (xcrg dashboard toggle 21.99).

Проверенные свойства xsim/xcrg 2023.2 (важно для воспроизводимости):
1. **Где лежит БД.** `xelab --cc_type sbct --cc_dir <ccdir> --cc_db tb` создаёт seed-БД `<ccdir>/xsim.codeCov/tb/xsim.CCInfo`. Каждый `xsim tb -R` **перезаписывает** её данными одного прогона; если удалить этот seed перед запуском, xsim отрабатывает, но code-coverage БД не пишет (наблюдалось в первой попытке smoke). Поэтому flow сохраняет seed в `<OUT>/xsim_cc_seed/xsim.codeCov` и **восстанавливает его перед каждым тестом**, а после теста копирует БД в `WORK/db/<label>/xsim.codeCov/tb`.
2. **Нет накопления между тестами.** `bpu_alias_mix`, запущенный на seed и запущенный после `bpu_alias_deep`, дал идентичный `xsim.CCInfo` (md5 `fa284d0672f7…`, 422 980 байт); seed md5 `0ef7cc045703…`. То есть один прогон = одна БД, merge нужен для объединения тестов.
3. **Merge.** `xcrg -merge_cc` принимает повторяющиеся пары `-cc_dir <dir> -cc_db tb` (пути к каталогам, внутри которых лежит `xsim.codeCov/tb/xsim.CCInfo`). Для 2 тестов merged DB создалась, rc=0, отчёт полный. xcrg создаёт копии инстансов (`*_mcopyN`) и суммирует `Total Instances` по числу БД (2 теста: 118 = 2×59); это **не** уникальные инстансы дизайна. Файловые `Total Statements/Branches/Conditions/Bits` при этом остаются статическими точками файла, а `Covered` — объединением по инстансам/тестам.
4. **HTML-only отчёт.** `xcrg -report_format text` для code coverage печатает `WARNING: Text based reporting is not supported for Code Coverage yet`; `-report_format all` и default HTML падают в segfault на одиночной БД (см. п. 5). HTML парсится `xsim_codecov_report.py`; `files.html` содержит сводку по всем 44 файлам, а `fileN.html` — точные `Total/Covered` (включая `Total Bits`, `Bits 0->1`, `Bits 1->0`).
5. **Одиночная БД и xcrg 2023.2.** `xcrg -cc_db tb -cc_dir <dir> -cc_report <out>` на **одной** БД падает `SIGSEGV` в `ISIM::CodeCoverageInfo::getToggleHitCountAtWord01` при генерации `file10.html` (успевает написать `dashboard.html`, `files.html` и файлы 1–9; `file10.html` и далее отсутствуют). На merged-БД из ≥2 тестов отчёт генерируется полностью (smoke 2 теста и полный 77 — rc=0, 44/44 страниц). Поэтому при `-n` с одним тестом полный HTML-отчёт не гарантируется; для штатного flow (87 тестов) это не мешает.

**Команды инструментов (как в скрипте):**

```bash
# build (файлы/флаги как в tb/uvm/core/run.sh; добавляется только хвост --cc_*)
xvlog -sv --relax -L uvm -d SCR1_CFG_RV32IMC_MAX -d SCR1_RVFI_TAP \
  -i scr1/src/includes -i scr1/src/tb -i scr1/tb/uvm/core -i scr1/tb/uvm/bp <files...>
xelab -L uvm tb_top -s tb --sv_root "$OUT" --sv_lib libiss \
  --cc_type sbct --cc_dir "$OUT/xsim_cc" --cc_db tb
# один тест (пример; порядок plusargs как в run.sh/run_cov.sh)
xsim tb -R --testplusarg PROG=prog.hex --testplusarg PRELOAD \
  --testplusarg BPU_COV_VERBOSE --testplusarg UVM_TESTNAME=bpu_l2_test
# merge + HTML report по всем сохранённым per-test БД
xcrg -merge_cc -cc_dir "$WORK/db/<label1>" -cc_db tb -cc_dir "$WORK/db/<label2>" -cc_db tb ... \
  -cc_merge_dir "$WORK/merged" -cc_merge_db merged -cc_report "$WORK/report" -log "$WORK/xcrg.log"
# машинночитаемая сводка
python3 scr1/sim/xsim_codecov_report.py "$WORK/report" --scr1 "$PWD/scr1" --meta "$WORK/run_meta.json"
```

## 3. Полный прогон default 101 (current baseline `71a681a`)

**Набор тестов:** `101` прогонов = `71` plain + `30` special; уникальных hex-образов: `88`
(82 BPU-теста без `bpu_stress` + 6 benchmark-образов `p01_loops..p05_mix`);
`bpu_stress` в default не входит и добавляется только `-a`. Новые 14 тестов COVLINE +
COVTOG: 8 COVTOG (`bpu_btb_toggle`, `bpu_ibtb_toggle`, `bpu_addr_toggle`,
`bpu_ras_toggle`, `bpu_data_toggle`, `bpu_straddle_toggle`, `bpu_mret_toggle`,
`bpu_trap_csr`) и `bpu_wfi_halt` — plain; 5 COVLINE — special: `bpu_tdu_trigger`,
`bpu_tdu_dtrigger`, `bpu_illegal_csr` (`SB_FULL_TRAPS`), `bpu_imem_err` (`SB_FULL_TRAPS`
+ `IMEM_ERR_LO=9000 IMEM_ERR_HI=9004`), `bpu_dmem_err` (`SB_FULL_TRAPS` +
`DMEM_ERR_LO=9000 DMEM_ERR_HI=9004`). Env `IMEM_ERR_*`/`DMEM_ERR_*` экспортируется в
окружение xsim для DPI-ISS (как в `run_cov.sh`), те же значения уходят plusargs в TB.
Historical `171a073` 87-run set: 62 plain + 25 special, 74 unique hex.

Plain-тесты (71): `bpu_alias_deep`, `bpu_alias_loop`, `bpu_alias_mix`, `bpu_addr_toggle`, `bpu_bht_weak`,
`bpu_btb_alias`, `bpu_btb_toggle`, `bpu_callret_kinds`, `bpu_data_toggle`, `bpu_entered_high`, `bpu_fencei`,
`bpu_ibtb`, `bpu_ibtb_toggle`, `bpu_indirect`, `bpu_irq_ext`, `bpu_irq_ipic`,
`bpu_irq_reset_pending`, `bpu_irq_soft`, `bpu_irq_timer`, `bpu_irq_timer_mtime`,
`bpu_irq_vectored`, `bpu_irq_wfi`, `bpu_jalr_static`, `bpu_midword`,
`bpu_misfetch_occ`, `bpu_misfetch_q4`, `bpu_misfetch_rvi`, `bpu_mret_toggle`,
`bpu_overlap_rvi`, `bpu_print`, `bpu_rand1`, `bpu_rand10`, `bpu_rand11`, `bpu_rand12`,
`bpu_rand2`, `bpu_rand3`, `bpu_rand4`, `bpu_rand5`, `bpu_rand6`, `bpu_rand7`,
`bpu_rand8`, `bpu_rand9`, `bpu_ras`, `bpu_ras_early_trained`, `bpu_ras_toggle`,
`bpu_redirect_occ`, `bpu_redirect_prio`, `bpu_reset_steered`, `bpu_reset_trained`,
`bpu_rvclo`, `bpu_rvclo_odd`, `bpu_rvc_loop`, `bpu_safe`, `bpu_smc_btb`,
`bpu_smc_btb_cond`, `bpu_smc_btb_rvclo`, `bpu_smc_ibtb_other`,
`bpu_steer_rvc_misfetch`, `bpu_straddle`, `bpu_straddle_pair`, `bpu_straddle_toggle`,
`bpu_trap`, `bpu_trap_csr`, `bpu_trap_ebreak`, `bpu_trap_illegal_all1`,
`bpu_trap_illegal_funct3`, `bpu_trap_illegal_opcode`, `bpu_trap_illegal_raw0`,
`bpu_trap_p2`, `bpu_trap_q0`, `bpu_trap_q4`, `bpu_wfi_halt`, `bpu_wrong_path_ras`.

Special-прогоны (30; тот же hex с plusargs или отдельный negative/benchmark):

```
bpu_ras_dmemwait             bpu_ras                  DMEM_STALL=1
bpu_ras_imemwait             bpu_ras                  IMEM_STALL=55555555
bpu_ras_imem_dmemwait        bpu_ras                  IMEM_STALL=55555555 DMEM_STALL=1
bpu_reset_trained_mid        bpu_reset_trained        MID_RESET_AT_CYCLE=100 MID_RESET_LEN=4
bpu_reset_steered_mid        bpu_reset_steered        MID_RESET_AT_CYCLE=80 MID_RESET_LEN=4
bpu_reset_early              bpu_safe                 MID_RESET_AT_CYCLE=8 MID_RESET_LEN=4
bpu_reset_midclean           bpu_safe                 MID_RESET_AT_CYCLE=20 MID_RESET_LEN=4
bpu_trap_misalign_t2         bpu_trap_misalign_t2     SB_ALLOW_DUT_TRAP
bpu_trap_misalign_other      bpu_trap_misalign_other  SB_ALLOW_DUT_TRAP
bpu_trap_store_misalign      bpu_trap_store_misalign  SB_ALLOW_DUT_TRAP
bpu_late_trained             bpu_fencei               LATE_RESET_AT_END
bpu_late_steered             bpu_safe                 LATE_RESET_AT_END
bpu_overlap_rvi_imemwait0    bpu_overlap_rvi          IMEM_STALL=00000000
bpu_irq_reset_pending_mid    bpu_irq_reset_pending    MID_RESET_AT_CYCLE=700 MID_RESET_LEN=4
bpu_irq_reset_pending_late   bpu_irq_reset_pending    LATE_RESET_AT_END
bpu_ras_early_trained_mid    bpu_ras_early_trained    MID_RESET_AT_CYCLE=11 MID_RESET_LEN=4
bpu_tdu_trigger              bpu_tdu_trigger          SB_FULL_TRAPS
bpu_tdu_dtrigger             bpu_tdu_dtrigger         SB_FULL_TRAPS
bpu_illegal_csr              bpu_illegal_csr          SB_FULL_TRAPS
bpu_imem_err                 bpu_imem_err             SB_FULL_TRAPS IMEM_ERR_LO=9000 IMEM_ERR_HI=9004
bpu_dmem_err                 bpu_dmem_err             SB_FULL_TRAPS DMEM_ERR_LO=9000 DMEM_ERR_HI=9004
wl_loops                     p01_loops                BPU_WORKLOAD=loops BPU_BASE_CYCLES=44250 TEST_TIMEOUT_NS=900000
wl_pattern                   p02_pattern              BPU_WORKLOAD=pattern BPU_BASE_CYCLES=32480 TEST_TIMEOUT_NS=900000
wl_callret                   p03_callret              BPU_WORKLOAD=callret BPU_BASE_CYCLES=44764 TEST_TIMEOUT_NS=900000
wl_sort                      p04_sort                 BPU_WORKLOAD=sort BPU_BASE_CYCLES=73889 TEST_TIMEOUT_NS=1200000
wl_lfsr                      p05_lfsr                 BPU_WORKLOAD=lfsr BPU_BASE_CYCLES=61152 TEST_TIMEOUT_NS=1200000
wl_mix                       p05_mix                  BPU_WORKLOAD=mix BPU_BASE_CYCLES=30842 TEST_TIMEOUT_NS=900000
bpu_rvc_loop                 bpu_rvc_loop             BPU_BASE_CYCLES=48107
bpu_alias_loop               bpu_alias_loop           BPU_BASE_CYCLES=354
bpu_misfetch                 bpu_misfetch             BPU_BASE_CYCLES=121
```

**Команды (current).** Подготовка образов — `/tmp/int4_bpu` (83 теста) и benchmark-образы
(как в `INT4.md`); сборка core UVM — `/tmp/int4_core`
(`OUT=/tmp/int4_core scr1/tb/uvm/core/run.sh build`, stamp `872b1f1`, TB-fixed);
запуск — см. команду ниже (build xelab в `/tmp/int4_xsim_cc`). Historical `171a073`
подготовка: `/tmp/int3_bpu` (69 тестов), `/tmp/int3_core`, `INT3.md`; historical 77-run
подготовка использовала `/tmp/xsimcov_bpu` и `/tmp/xsimcov_perf/tests` (системный
`riscv64-unknown-elf-gcc` 13.2, как в исторических логах `build_bpu.log`):

```bash
export PATH="/home/toast/pvo_scr1/repo/verilator-install/bin:/home/toast/pvo_scr1/ext/xpack-riscv-none-elf-gcc-15.2.0-1/bin:$PATH"
scr1/sim/build_bpu_tests.sh -o /tmp/xsimcov_bpu
# benchmark images (p0*.S + bpu_stress.S), flags as in scr1/sim/run_perf.sh:
SCR1=$PWD/scr1; OUT=/tmp/xsimcov_perf/tests; mkdir -p "$OUT"
COMMON=$SCR1/sim/tests/common; BENCH=$SCR1/sim/tests/benchmarks/perf; BPU=$SCR1/sim/tests/bpu
CFLAGS=(-march=rv32imc_zicsr_zifencei -mabi=ilp32 -nostartfiles -nostdlib -O2 -I "$COMMON" -I "$SCR1/src/includes" -static)
for src in "$BENCH"/p0*.S; do n=$(basename "$src" .S); \
  riscv64-unknown-elf-gcc "${CFLAGS[@]}" -T "$COMMON/link.ld" -o "$OUT/$n.elf" "$COMMON/crt.S" "$src"; \
  riscv64-unknown-elf-objcopy -O verilog "$OUT/$n.elf" "$OUT/$n.hex"; done
n=bpu_stress; riscv64-unknown-elf-gcc "${CFLAGS[@]}" -T "$COMMON/link.ld" -o "$OUT/$n.elf" "$COMMON/crt.S" "$BPU/bpu_stress.S"
riscv64-unknown-elf-objcopy -O verilog "$OUT/$n.elf" "$OUT/$n.hex"
```

Полный прогон и отчёт (current, baseline `71a681a`):

```bash
cd /home/toast/pvo_verif_bpd
TESTS_DIR=/tmp/int4_bpu PERF_TESTS_DIR=/home/toast/pvo_verif_bpd/scr1/build/perf/tests \
  ./scr1/sim/run_xsim_codecov.sh -o /tmp/int4_xsim_cc -w /tmp/int4_xsim_cc/work101 \
  > /tmp/int4_logs/xsim_cc.log 2>&1
```

**Результат (current):** **101/101 PASS**, `failed=0`, elapsed **890 s** (run_meta:
planned=101, passed=101, failed=0, xcrg_rc=0); сумма времени тестов **822 s** (среднее
8.1 s, min 5 s, max wl_sort 33 s); xcrg rc=0. Логи:
`/tmp/int4_xsim_cc/work101/logs/<label>.log`; DB:
`/tmp/int4_xsim_cc/work101/db/<label>/xsim.codeCov/tb/xsim.CCInfo`; `tests.list`,
`timings.tsv`, `run_meta.json` — в `/tmp/int4_xsim_cc/work101`. В логах всех 101:
`UVM_ERROR : 0`, `UVM_FATAL : 0`, `BPU_SVA_SUMMARY CORE failures=0`, 0 mismatches.

**xcrg dashboard (current 101):** files=44, modules=50, instances=5959; Statement=81.4402,
Branch=66.4143, Condition=66.8842, Toggle=35.77 (per-file average; см. §1).

**Historical `171a073` 87-прогонный прогон:** `87/87 PASS`, elapsed **701 s**, сумма
времени тестов 667 s (среднее 7.7 s, max wl_sort 33 s); xcrg dashboard instances=5133;
Statement=78.9179, Branch=63.4921, Condition=62.1087, Toggle=32.41; логи
`/tmp/int3_xsim_cc/work87/`.

**Historical 77-прогонный прогон (`f4f4864`):** `77/77 PASS`; build `xvlog+xelab` = 26 s;
сумма времени тестов = 591 s (среднее 7.7 s, min bpu_alias_deep 5 s, max wl_sort 34 s);
полный elapsed = 632 s; xcrg terminal: Line 77.9894, Branch 61.6287, Condition 60.4613,
Toggle 30.58. Логи `/tmp/xsimcov_work/work/`. **Промежуточный 84/84:** исходный
`run_xsim_codecov.sh` на 69-тестовом наборе (старый 77-список, без 3 specials) дал
84/84 PASS — не канонический; канонический — 87/87 (`INT3.md` §8.1).

### 3.1 Опциональный `-a` (historical: 78 прогонов на 77-наборе, добавлен `wl_stress`)

> **Historical:** `-a` для current 101-набора (и для 87-набора) не перезапускался.
> Актуальный эквивалент — merged 101 + `wl_stress` (`/tmp/int4_cov_a/`): **712/962 =
> 74.01%** (Score 86.2763, CG-10 44/136, remaining 114, adjusted 86.20%) — это
> functional coverage, не xsim code coverage. Ниже — исторический xsim `-a` 78/78.

```bash
TESTS_DIR=/tmp/xsimcov_bpu PERF_TESTS_DIR=/tmp/xsimcov_perf/tests \
  ./scr1/sim/run_xsim_codecov.sh --no-build -o /tmp/xsimcov_work -w /tmp/xsimcov_work_a -a \
  > /tmp/xsimcov_full_a.log 2>&1
```

Результат: **78/78 PASS**, failed=0; elapsed **799 s**; сумма времени тестов **778 s**; xcrg rc=0; xcrg terminal: Line Coverage Score 78.0375, Branch Coverage Score 61.6632, Condition Coverage Score 60.4613, Toggle Coverage Score 30.71. Сводка (ALL/RTL/SCOPE/BPU/IFU/EXU; 77 → 78):

| группа | 77 statement | 78 statement | 77 branch | 78 branch | 77 condition | 78 condition | 77 toggle bits | 78 toggle bits |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| ALL | 4872/6247 (77.99%) | 4875/6247 (78.04%) | 1786/2898 (61.63%) | 1787/2898 (61.66%) | 367/607 (60.46%) | 367/607 (60.46%) | 13238/101370 (13.06%) | 13527/101370 (13.34%) |
| RTL | 1655/2488 (66.52%) | 1655/2488 (66.52%) | 948/1697 (55.86%) | 948/1697 (55.86%) | 127/281 (45.20%) | 127/281 (45.20%) | 10312/73282 (14.07%) | 10359/73282 (14.14%) |
| RTL_TB | 4872/6247 (77.99%) | 4875/6247 (78.04%) | 1786/2898 (61.63%) | 1787/2898 (61.66%) | 367/607 (60.46%) | 367/607 (60.46%) | 13216/86198 (15.33%) | 13505/86198 (15.67%) |
| SCOPE | 301/319 (94.36%) | 301/319 (94.36%) | 237/258 (91.86%) | 237/258 (91.86%) | 70/75 (93.33%) | 70/75 (93.33%) | 3398/53488 (6.35%) | 3398/53488 (6.35%) |
| BPU | 52/56 (92.86%) | 52/56 (92.86%) | 36/38 (94.74%) | 36/38 (94.74%) | 12/12 (100.00%) | 12/12 (100.00%) | 1367/49364 (2.77%) | 1367/49364 (2.77%) |
| IFU | 137/143 (95.80%) | 137/143 (95.80%) | 114/122 (93.44%) | 114/122 (93.44%) | 48/49 (97.96%) | 48/49 (97.96%) | 1037/2186 (47.44%) | 1037/2186 (47.44%) |
| EXU | 112/120 (93.33%) | 112/120 (93.33%) | 87/98 (88.78%) | 87/98 (88.78%) | 10/14 (71.43%) | 10/14 (71.43%) | 994/1938 (51.29%) | 994/1938 (51.29%) |

xcrg dashboard (78): files=44 modules=50 instances=4602; Statement=78.0375 Branch=61.6632 Condition=60.4613 Toggle=30.71.

`wl_stress` занял 189 s (352 611 cycles); он не изменил SCOPE/BPU/IFU/EXU (стрессовый workload не добавил новых точек в scope), а добавил к ALL +3 statement, +1 branch, +289 toggle bits (из них TB: +3 statement, +1 branch, +242 toggle bits; RTL_OTHER: +47 toggle bits).

Полные 78-run отчёт/логи: `/tmp/xsimcov_work_a/report/`, `/tmp/xsimcov_work_a/logs/`; `wl_stress` log — `/tmp/xsimcov_work_a/logs/wl_stress.log`.

## 4. Что означают метрики xsim и ограничения

- **Statement** (`--cc_type s`): `Total Statements` / `Covered Statements` по файлу; в HTML — `Statement Coverage Score`, в терминале xcrg — `Line Coverage Score`. Считаются исполняемые statements, не строки: например, `scr1_pipe_idu.sv` — 412 statements на 401 строку. Это не то же самое, что Verilator `line`.
- **Branch** (`--cc_type b`): `Total Branches` / `Covered Branches`; ветви/исходы условных конструкций. `Total Branches` — статические точки файла, объединённые по инстансам/тестам.
- **Condition** (`--cc_type c`): `Total Conditions` / `Covered Conditions`; в отчёте строки вида `(<expr>)__TRUE` / `(<expr>)__FALSE` с числом вычислений. Это **outcome coverage условий, не MC/DC**: нет понятия unique-cause/masking и нет требования независимых векторов. Более того, xsim не покрывает condition-точками все булевы условия: например, `scr1_pipe_ras.sv` при наличии `if (ras_pop_i)`, `if (ras_pop_i && ras_push_i)`, `if (ras_flush_i)` имеет в отчёте **`No Conditions in File` (0 условий)**. Поэтому BPU condition = 12 точек (bpred/bht/btb), IFU 49, EXU 14; сравнивать это с Verilator `expr` (56/342/285) нельзя. Condition-числа xsim **не заменяют MC/DC** и не должны интерпретироваться как его приближение.
- **Toggle** (`--cc_type t`): битовые направления. В per-file отчёте `Total Bits` = 2 × число битов сигналов; отдельно `Bits 0->1` и `Bits 1->0`; покрытие считается по этим направлениям (например, IDU: 97+97=194, covered 188). Таблица переменных (`Total Toggles Variables / Covered Variables`) дополнительно помечает сигнал покрытым, когда покрыты все его биты в обоих направлениях. xsim включает в toggle-знаменатель **биты массивов/таблиц** (BHT/BTB/IBTB/RAS storage и т.п.), из-за чего знаменатель BPU огромен: 49 364 битовых направлений (24 682 бита) против 4 336 toggle-точек Verilator; отсюда крайне низкий BPU toggle. Конкретно, `scr1_pipe_bht.sv`: 6 148 bit-directions (4/6148 = 0.07%), в таблице переменных — `valid_q`/`sat_q` (массивы BHT), против 80 toggle-точек (79/80 = 98.75%) у Verilator; `scr1_pipe_btb.sv`: 34 938 против 2 468. Это другое определение, а не ошибка и не прямое сравнение с Verilator.
- **FSM / MC/DC / expression**: `--cc_type sbct` их не предоставляет; `xelab -help` перечисляет только `(s)Statement, (b)Branch, (c)Condition, (t)Toggle`; `xcrg -help` не имеет FSM/MC-DC-опций. FSM и MC/DC **не измерены** (deferred, не waiver); FSM-цель §5.3 (100%) не проверялась.
- **xcrg HTML quirks:** текстовый отчёт не поддерживается; одиночная БД вызывает segfault при генерации `file10.html` (см. §2); `Total Instances` в dashboard/HTML после merge растёт как N×инстансы (mcopy), поэтому это не уникальные инстансы; `Toggle Coverage Score` в dashboard — среднее per-file, не глобальные биты.
- **Что не входит:** `bpu_stress` (если не `-a`), ISA-тесты L2 (56 тестов в Verilator-наборе 139) и debug/HDU-пути не запускались в xsim; **101 прогон** — это core UVM default из `run_cov.sh` на 88 hex-образах (historical 87 — на 74 hex, 77 — на 67 hex).

## 5. Сравнение с Verilator 5.055 (provisional, 139 default тестов; COV2 — 143 с wait)

> **Post-COV2 note:** Verilator current is the **143-run** set (139 default + 4 wait-state;
> scope **97.36/97.21/94.00/83.56**; RTL 69.51/62.80/71.31/62.55; IFU 96.74/97.24/96.49/80.91;
> BPU/EXU unchanged; see [`../code_coverage.md`](../code_coverage.md) and
> [`COV2.md`](COV2.md)). The table below compares xsim 101 (unchanged) against the
> **139-default** Verilator run and is retained for continuity; COV2 numbers are
> Verilator-only (xsim not re-run; COV_WAIT not in the xsim flow). No xsim re-run / table
> change was made.

Числа Verilator взяты из `scr1/bpd_docs/code_coverage.md` (139-default baseline `71a681a`,
139/139 L2 PASS: 83 BPU + 56 ISA; line/branch/expr/toggle; `/tmp/int4_codecov/work/`) и
**не пересчитывались** в этой задаче. Historical Verilator 125/125 (`171a073`) и 118/118
(`f9eeb05`) числа — в §1/истории `code_coverage.md`. Сравнение качественное/количественное, совпадения не
ожидается.

| scope | Verilator line / xsim stmt | Verilator branch / xsim branch | Verilator expr / xsim cond | Verilator toggle / xsim toggle bits |
|---|---:|---:|---:|---:|
| RTL | 69.16% (1184/1712) / 1867/2488 (75.04%) | 62.50% (1230/1968) / 1080/1697 (63.64%) | 71.04% (1815/2555) / 158/281 (56.23%) | 62.53% (21039/33646) / 25363/73282 (34.61%) |
| RTL_TB | 70.06% (1416/2021) / 5112/6277 (81.44%) | 63.55% (1414/2225) / 1930/2906 (66.41%) | 71.57% (1948/2722) / 410/613 (66.88%) | 61.83% (23077/37326) / 28375/86458 (32.82%) |
| BPU | 95.45% (42/44) / 52/56 (92.86%) | 95.24% (40/42) / 36/38 (94.74%) | 92.86% (52/56) / 12/12 (100.00%) | 85.54% (3709/4336) / 14894/49364 (30.17%) |
| IFU | 95.65% (88/92) / 138/143 (96.50%) | 96.55% (140/145) / 118/122 (96.72%) | 94.44% (323/342) / 49/49 (100.00%) | 80.75% (2077/2572) / 1086/2186 (49.68%) |
| EXU | 98.90% (90/91) / 119/120 (99.17%) | 98.00% (98/100) / 96/98 (97.96%) | 91.23% (260/285) / 11/14 (78.57%) | 83.04% (2752/3314) / 1222/1938 (63.05%) |
| SCOPE | 96.92% (220/227) / 309/319 (96.87%) | 96.86% (278/287) / 250/258 (96.90%) | 92.97% (635/683) / 72/75 (96.00%) | 83.53% (8538/10222) / 17202/53488 (32.16%) |

Historical 87/125 comparison (`code_coverage.md` `171a073`): RTL 65.65/59.04/68.14/55.21 vs
xsim 68.77/58.99/46.62/15.39; SCOPE 93.39/91.99/87.12/65.96 vs 94.36/91.86/94.67/6.99;
BPU toggle 51.98 vs 3.31; IFU 74.96 vs 47.44; EXU 77.25 vs 55.26. Historical 77/118
(`f9eeb05`): RTL 63.26/56.55/67.44/53.47 vs xsim 66.52/55.86/45.20/14.07; SCOPE
93.39/91.99/87.12/64.99 vs 94.36/91.86/93.33/6.35; BPU toggle 50.16 vs 2.77; IFU 74.73
vs 47.44; EXU 76.83 vs 51.29.

Выводы:
- **Statement xsim vs line Verilator**: разные знаменатели и определения (xsim считает statements, включая несколько на строку; 2488 RTL statements против 1712 line-точек Verilator). Проценты не взаимозаменяемы.
- **Branch** ближе по смыслу (1697 против 1968 RTL-точек), но xsim ниже на RTL; набор тестов разный (**101 core-прогон** с 6 benchmark против **139 L2-тестов** с 56 ISA).
- **Condition vs expr**: xsim condition — не MC/DC и существенно более разреженный (281 RTL-точка против 2555 expr Verilator; RAS = 0 condition). Это не свидетельство лучшего/худшего покрытия, а разные метрики.
- **Statement/branch на scope численно близки к Verilator line/branch** (96.87/96.90% против 96.92/96.86%), но знаменатели и определения разные (319/258 точек против 227/287; xsim statement считает case-присваивания и т.п.), а condition/toggle радикально расходятся по определениям — совпадение процентов не означает эквивалентности.
- **Toggle**: xsim включает биты массивов/таблиц (BPU 49 364 против 4 336), поэтому BPU/RTL toggle у xsim радикально ниже; IFU/EXU знаменатели сопоставимы (2 186/1 938 против 2 572/3 314), но определения и стимулы разные. Обе метрики далеки от цели §5.3 (90% для BPU toggle и т.д.).
- **Где пробелы (по файлам, current 101):** в BPU statement/branch-пробелы только в `scr1_pipe_ras.sv` (14/18 statement, 8/10 branch); bpred/bht/btb/ibtb — 100% statement и branch. IFU 96.50/96.72/100.00/49.68%, EXU 99.17/97.96/78.57/63.05% (statement/branch/condition/toggle bits). Вне scope ожидаемо низки DM/TAPC/CSR: `scr1_dm.sv` statement 32.32%, `scr1_tapc.sv` 41.76%, `scr1_pipe_csr.sv` 82.78%; TDU вырос до 91.10% (COVLINE). Toggle-пробелы — прежде всего массивы BHT/BTB/IBTB (`bht` 4/6148 = 0.07%, `btb` 10069/34938 = 28.82%, `ibtb` 4265/7612 = 56.03%) и широкие шины.
- **FSM/MC-DC**: у Verilator 5.055 FSM не измерен (internal error), MC/DC отсутствует; у xsim 2023.2 FSM и MC/DC не поддерживаются. Обе оценки — **не M6 closure**; цель §5.3 (line≥99, branch≥98, condition≥95, toggle≥90, FSM 100) не достигнута; нужны дополнительные тесты и отдельный согласованный waiver/exclusion список (текущие **136 proposed / 117 remaining** waivers не утверждены; N-3 candidate 137/116/85.94% не утверждён).

## 6. Воспроизводимость, проверки и что осталось

**Новые файлы (RTL/тесты не изменялись):**
- `scr1/sim/run_xsim_codecov.sh` — build с `--cc_type sbct --cc_dir --cc_db`,
  **default-список 101** (синхронизирован с `run_cov.sh` в `71a681a`: +5 COVLINE specials
  с env/plusargs, 8 COVTOG + wfi_halt/trap_csr plain, `PLAIN_ALSO`), `-n/-a/--no-build`,
  `TESTS_DIR`/`PERF_TESTS_DIR`/`SKIP_TESTS`/`COV_EXTRA_RUNS`, per-test DB,
  `xcrg -merge_cc`, HTML + parser; current sha256[:12] `2cb86a2a38af` (historical
  87-list `b14f799bbdfb`, 77-list `cfedfb82b764`).
- `scr1/sim/xsim_codecov_report.py` — парсер xcrg HTML → `codecov_summary.csv/.json/.md/.txt`
  и `codecov_files.csv`; current sha256[:12] `e537e6921011` (historical `e298d51f44e0`).
- `XSIM_COV_REPORT.md` — этот отчёт.
- `scr1/tb/uvm/core/run_cov.sh` изменён WTESTS/C31F (не xsim-задачей): добавлены 3 specials
  и `PLAIN_ALSO`; `run_xsim_codecov.sh` синхронизирован с ним.

**Current run (101, baseline `71a681a`; INT4):** сборка `/tmp/int4_xsim_cc` (stamp
`872b1f1`, RTL/TB identical to `71a681a`), `-w /tmp/int4_xsim_cc/work101`;
`run_meta.json`: planned=101, passed=101, failed=0, elapsed=890 s, xcrg_rc=0.
**Historical 87 run** (`171a073`) — `/tmp/int3_xsim_cc/work87`; **77 run** —
`/tmp/xsimcov_work`; **78 `-a`** — `/tmp/xsimcov_work_a`.

**Default `run.sh` / `run_cov.sh`:** `run.sh` не модифицировался; историческая проверка
после 77-прогона:

```
run.sh build: "built: /tmp/xsimcov_runsh", rc=0
run.sh run bpu_safe: rc=0; PASS: 667 instructions; UVM_ERROR : 0; UVM_FATAL : 0; BPU_SVA_PERF CORE cycles=696 instret=667 branch_jump=209 mispredict=3
run_cov.sh (TESTS_DIR=/tmp/xsimcov_bpu, --no-build, -n bpu_safe): rc=0; COV RUN PASS bpu_safe: covergroups=13 coverpoints=84 crosses=39 reachable_bins=962 covered_bins=326 avg_cg_cov=47.47% cycles=697 instret=668 mispred=3; merged functional coverage: Number of Tests=1, Coverage Score=47.4689, TOTAL bins 313/962 (32.54%)
```

**Артефакты current (101, `/tmp/int4_xsim_cc/work101/`):**

| файл | sha256[:12] |
|---|---|
| `run_meta.json` | `1f77098520f0` |
| `tests.list` | `e3de4faefef5` |
| `timings.tsv` | `05e8222530a3` |
| `report/codecov_summary.csv` | `a5b97ad49c51` |
| `report/codecov_summary.json` | `e6352841bcfd` |
| `report/codecov_summary.md` | `c36f523d96bc` |
| `report/codecov_files.csv` | `775c5f4420f1` |
| `xcrg.stdout.log` | `5b02ad05c724` |
| `report/dashboard.html` | — (9670 B) |
| `report/files.html` | — (22693 B) |

Merged DB: `/tmp/int4_xsim_cc/work101/merged/xsim.codeCov/merged/xsim.CCInfo`; логи —
`/tmp/int4_xsim_cc/work101/logs/`; stdout — `/tmp/int4_logs/xsim_cc.log`.
**Historical `171a073` 87-run artifacts** — `/tmp/int3_xsim_cc/work87/`
(`run_meta.json` `d3ec27674e62`, `tests.list` `5239b96573fb`, `timings.tsv` `505bc5781c39`,
`codecov_summary.csv` `11cfd73a5dae`, `codecov_summary.json` `7d338e5c44c2`,
`codecov_summary.md` `5bd496ec0bd7`, `codecov_files.csv` `332808e784ba`, `xcrg.stdout.log`
`453fdfa18341`).
**Historical 77-run artifacts and hashes:**

| файл | размер | sha256[:12] |
|---|---:|---|
| `/tmp/xsimcov_full.log` | 10.1 KB | `6903db306459` |
| `/tmp/xsimcov_work/work/tests.list` | 3.0 KB | `f7afe2ceb10b` |
| `/tmp/xsimcov_work/work/timings.tsv` | 1.8 KB | `9ddfd33e7058` |
| `/tmp/xsimcov_work/work/run_meta.json` | 223 B | `f7574a8ec057` |
| `/tmp/xsimcov_work/work/merged/xsim.codeCov/merged/xsim.CCInfo` | 4.5 MB | `3d403d1d997c` |
| `/tmp/xsimcov_work/work/report/dashboard.html` | 7.7 KB | `b11c00abc6d8` |
| `/tmp/xsimcov_work/work/report/files.html` | 22.3 KB | `fac4951fdc31` |
| `/tmp/xsimcov_work/work/report/codecov_summary.csv` | 1014 B | `6a70faa9d92a` |
| `/tmp/xsimcov_work/work/report/codecov_summary.json` | 30.3 KB | `b20a993eb974` |
| `/tmp/xsimcov_work/work/report/codecov_summary.md` | 5.6 KB | `b0f6fa098f1b` |
| `/tmp/xsimcov_work/work/report/codecov_files.csv` | 4.5 KB | `70feac5c2d9e` |
| `/tmp/xsimcov_work/work/xcrg.stdout.log` | 1.4 MB | `0096c9fa4be9` |
| `/tmp/xsimcov_work/xvlog.log` | 10.9 KB | `443470c2939c` |
| `/tmp/xsimcov_work/xelab.log` | 9.6 KB | `cd34a418b450` |
| `/tmp/xsimcov_full_a.log` | 10.1 KB | `5348261cf92a` |
| `/tmp/xsimcov_work_a/run_meta.json` | 220 B | `58405a4af7b1` |
| `/tmp/xsimcov_work_a/report/codecov_summary.csv` | 1014 B | `bb68c25ef463` |

**Повторный запуск на release-коммите:** checkout коммита → собрать образы (команды §3) → `TESTS_DIR=... PERF_TESTS_DIR=... scr1/sim/run_xsim_codecov.sh -o /tmp/xsimcov_work` (или `--no-build` для повторного использования собранного snapshot с проверкой commit в `verification_commit.txt`; current run использовал сборку `/tmp/int4_xsim_cc`, stamp `872b1f1`; historical `171a073` run — `--no-build` на `/tmp/int3_xsim_cc/work87`, stamp `46639aa`). Скрипт сверяет `git rev-parse HEAD` с build-коммитом и отказывается работать при несовпадении без `ALLOW_COMMIT_MISMATCH=1`. Для release-коммита без `/tmp`-образов сначала выполните `build_bpu_tests.sh` и сборку benchmark-образов.

**Что осталось / не сделано (честно):**
- FSM coverage и MC/DC не измерялись (инструмент 2023.2 не поддерживает; отложены, не waiver).
- **COV2 wait-state покрытие в xsim не добавлялось:** `COV_WAIT` (4 доп. прогона:
  `bpu_wfi_halt`, `bpu_imem_err` × `IMEM_PATTERN=FFFFFFF0/00000000`) есть только в
  Verilator `run_codecov.sh`; xsim 101/101 (890 s) после COV2 **не перезапускался**, числа
  xsim не изменились, COV2-числа — Verilator-only. План (если нужно): добавить те же 2
  теста × 2 паттерна в `run_xsim_codecov.sh` (101 → 105 прогонов), пересобрать/прогнать и
  сравнить scope xsim; в этой задаче не выполнялось.
- Gap-closing тесты добавлены в `71a681a` (COVLINE/COVTOG: toggle/TDU/error/CSR/WFI), но §5.3 не выполнен (line 96.87, branch 96.90, condition 96.00, toggle 32.16); FSM-переходы/MC/DC не добавлялись. Числа — покрытие текущего default-набора, не закрытие §5.3.
- Waiver/exclusion список не пересматривался в xsim-задаче и не утверждён; актуально
  **136 proposed / 117 remaining** (W-35/W-37 covered; N-3 candidate 137/116/85.94% not
  approved; historical 138/117) — не утверждены.
- Одиночная xsim-БД в xcrg 2023.2 даёт неполный HTML (segfault на `file10.html`); штатный
  101-прогонный merge это обходит (historical 87/77 merge тоже). Текстовый xcrg-отчёт для code coverage недоступен;
  машинночитаемая сводка сделана парсером HTML.
- Verilator provisional-числа (current 139/139, baseline `71a681a`; historical 125/125
  and 118/118) не пересчитывались в xsim-задаче и не заменяются xsim; оба набора следует
  хранить раздельно с явными определениями.
- В этой задаче не выполнялись commit/push, новые worktree и изменения RTL/тестов.



## 7. Robustness hardening (post-reviewer-34, 2026-12-25)

- **`--no-build` portability guard:** `xelab` bakes `--cc_dir` into `xsim.dir`; reusing a
  snapshot copied to a different `OUT` would silently write coverage to the old path and
  merge the untouched seed. The script now requires `$OUT/build_info.txt` and
  `cc_dir == $OUT/xsim_cc`; otherwise it exits 2 with a rebuild hint. Verified: copying
  `/tmp/xsimcov_work` to `/tmp/f2_stale` and running `--no-build` → rc=2
  (`build_info.txt cc_dir=/tmp/xsimcov_work/xsim_cc != /tmp/f2_stale/xsim_cc`).
- **Per-test DB freshness:** before the run the seed `xsim.CCInfo` md5 is recorded; after the
  run the DB md5 must differ from the seed (and file must exist), otherwise the test is
  marked FAIL with an explicit message. (A genuine test always changes coverage data; this
  catches stale-snapshot/`cc_dir` mismatches.)
- **Report parser guard:** files not under `src/`/`tb/`/`sim/` and not
  `xlnx_uvm_package.sv` are classified `UNMAPPED` (no longer silently folded into
  `UVM_LIB`); a separate `UNMAPPED` group is reported; the parser exits **3** if any
  `UNMAPPED` file exists, if no file rows could be parsed, or if all statement/branch counts
  are zero. Verified: running the parser with a wrong `--scr1` on the 2-test report → exit 3
  with `43 file(s) could not be mapped … UNMAPPED`; a report with an empty `files.html`
  (`/tmp/rv36_empty`) → exit 3 with `all parsed coverage counts are zero or no files parsed
  (0 files); report is unusable` (previously an early `SystemExit` returned rc=1).
- **Normal-flow re-check after hardening:** 2-test smoke (`bpu_alias_deep`, `bpu_alias_mix`)
  re-built and re-run → rc=0; ALL 4199/6247, branch 1337/2898, condition 183/607, toggle
  bits 7371/101370, xcrg dashboard toggle 21.99 — identical to the pre-hardening smoke.
  `xsimcov.patch` remains the historical pre-hardening patch; the current scripts are in
  `scr1/sim/run_xsim_codecov.sh` and `scr1/sim/xsim_codecov_report.py`.
