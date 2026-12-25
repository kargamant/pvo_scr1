# Q10 «добить тесты»: рост toggle-покрытия Verilator (BPU / IFU / EXU)

> **INTEGRATED in `71a681a` (2026-12-25; INT4, [`INT4.md`](INT4.md)).** The 8 tests
> (.S/.ld) are integrated: **83 BPU tests / 101 core runs** (69 + 6 COVLINE + 8 COVTOG;
> 71 plain + 30 special), RTL unchanged == `bpd@7781aa6`. Integrated results (logs
> `/tmp/int4_logs/*`): Verilator codecov **139/139** — BPU toggle **85.54** (3709/4336;
> BTB 94.69, IBTB 62.60, RAS 60.63, bpred 93.54, BHT 98.75), IFU 95.65/96.55/94.44/**80.75**,
> EXU 98.90/98.00/91.23/**83.04**, scope 96.92/96.86/92.97/**83.53**, RTL 69.16/62.50/71.04/62.53;
> xsim **101/101** (890 s); X4 L1 **130/0**, core **90/90**; L2 **83/83**, imem/dmem
> **498/498**, ISA **56/56**; CFG **52/52** (CFG-13 **44/44**; CFG-01/02/09/12 83/83);
> **functional coverage unchanged** (709/962, 136/117). A **TB-only fix**
> (`scr1_memory_tb_ahb.sv` pipelined SIM_IRQ read, found by `bpu_data_toggle` under random
> dmem ack) was required for the clean dmem sweep; RTL unchanged. See
> [`COVLINE.md`](COVLINE.md) and [`WAIVERS_REVIEW.md`](WAIVERS_REVIEW.md) Addendum 3.

> **COV2 note (2026-12-25; integrated `6e5aba7`):** **wait-state coverage runs are added
> on top** by COV2: `run_codecov.sh` default is now **139 default + 4 wait-state = 143 L2
> PASS**; scope **97.36/97.21/94.00/83.56**; RTL 69.51/62.80/71.31/62.55; BPU toggle
> **85.54** unchanged (3709/4336), IFU toggle 80.91 (2081/2572, +4 from discard points);
> EXU toggle 83.04 unchanged. The COVTOG/INT4 numbers in this document are the
> **139-default** integrated results and remain valid for that baseline; COV2 numbers and
> upper bounds are in [`COV2.md`](COV2.md) and [`../code_coverage.md`](../code_coverage.md).
> RTL/TB/tests unchanged; baseline still 83 BPU / 101 core runs; functional 709/962,
> waivers 136/117.

Дата: 2026-12-25. База: `/home/toast/pvo_covtog` @ `872b1f1` (baseline 69 BPU-тестов, 125 L2-тестов с 56 ISA; RTL == bpd@7781aa6). RTL/TB/скрипты не изменялись; коммитов/push нет; новые worktree не создавались. Все числа ниже — фактические результаты прогонов (логи `/tmp/covtog_*`), без оценок и без waiver'ов.

## 1. Итог

| Метрика (toggle, Verilator codecov) | До (`/tmp/int3_codecov`) | После (финальный run5) | Δ |
|---|---:|---:|---:|
| BPU (bpred+bht+btb+ibtb+ras) | 2254/4336 = **51.98%** | 3709/4336 = **85.54%** | **+1455 (+33.56 pp)** |
| IFU (`scr1_pipe_ifu.sv`) | 1928/2572 = **74.96%** | 2047/2572 = **79.59%** | **+119 (+4.63 pp)** |
| EXU (`scr1_pipe_exu.sv`) | 2560/3314 = **77.25%** | 2716/3314 = **81.96%** | **+156 (+4.71 pp)** |
| Scope (BPU+IFU+EXU) | 6742/10222 = **65.96%** | 8472/10222 = **82.88%** | **+1730 (+16.92 pp)** |
| RTL (все `rtl`-файлы) | 18575/33646 = **55.21%** | 20704/33646 = **61.53%** | **+2129 (+6.33 pp)** |

Другие категории покрытия на том же наборе (run5): line scope 93.39→93.83% (BPU 95.45 без изменений, IFU 94.57 без изменений, EXU 91.21→92.31%), branch scope 91.99→92.68% (EXU 88.00→90.00%), expr scope 87.12→87.41% (EXU 82.11→82.81%). Новые тесты — directed, самопроверяемые, plain `.S/.ld` в `scr1/sim/tests/bpu/`; добавляются в `build_bpu_tests.sh` автоматически (скрипт не менялся).

**Ключевой вывод:** BPU-покрытие выведено на практический максимум для этого SoC/TB: все оставшиеся 627 нетогглнутых точек BPU структурно недостижимы (см. §5). Основной вклад дал `bpu_btb_toggle` (+1418 scope в одиночку, BTB 1069→2337); остальные тесты закрыли IBTB/RAS/PC/адресные биты, straddle-target, MRET-new-PC, CSR read data и CSR-exception.

### Per-file toggle (до → после)

| Файл | До | После | Δ |
|---|---:|---:|---:|
| `scr1_pipe_bpred.sv` | 559/604 (92.55%) | 565/604 (93.54%) | +6 |
| `scr1_pipe_bht.sv` | 79/80 (98.75%) | 79/80 (98.75%) | 0 (max: только `rst_n`) |
| `scr1_pipe_btb.sv` | 1069/2468 (43.31%) | **2337/2468 (94.69%)** | **+1268** |
| `scr1_pipe_ibtb.sv` | 287/516 (55.62%) | 323/516 (62.60%) | +36 |
| `scr1_pipe_ras.sv` | 260/668 (38.92%) | 405/668 (60.63%) | +145 |
| `scr1_pipe_ifu.sv` | 1928/2572 (74.96%) | 2047/2572 (79.59%) | +119 |
| `scr1_pipe_exu.sv` | 2560/3314 (77.25%) | 2716/3314 (81.96%) | +156 |

Существенные посигнальные изменения (по `uncovered_toggle.txt`):
- BTB: `valid_q`/`safe_q`/`is_cond_q`/`rvclo_q` — все 512/512 точек каждая (было 258/230/243/81), т.е. все 256 записей переключены в обе стороны; `btb_target_o` 30→38/64, `btb_upd_pc_i` 32→38/64, `rd_tag`/`wr_tag` 14→20/44 (максимум для 1 MiB), `btb_query_pc_i` 30→36/64 (максимум, т.к. вход = `{imem_addr_ff,2'b00}`), `btb_upd_target_i` 62/64 (максимум).
- IBTB: `valid_q` 62→64/128 (предел: нет механизма сброса valid, кроме reset), `ibtb_target_o` 28→38/64, `ibtb_query_pc_i`/`ibtb_upd_pc_i` 32→38/64, `rd_tag`/`wr_tag` 20→26/50 — все достигнутые значения равны достижимому максимуму.
- RAS: `stack_q[].ra[]` и `stack_d[].ra[]` 89→152/256 каждая (4 записи × 19 достижимых бит × 2 направления = 152 — максимум), `ras_data_i` 32→38/64, `ras_data_o` 25→38/64 (максимум; `ras_flush_i` в IFU жёстко tied 0).
- IFU: `straddle_pend_tgt_ff` 19→36/60 (максимум), `ifu_head_pc`/`bp_seq_pc`/`btb_target_fetch`/`ras_top`/`ras_link`/`ibtb_target`/`ifu2exu_bp_*` 25–32 → 38/64 (максимум), `imem_addr_ff`/`next` 30→36/60 (максимум), `ifu2imem_addr_o` 30→36/64 (максимум).
- EXU: все PC/целевые сигналы (`pc_curr_ff`, `inc_pc`, `update_pc`, `exu2csr_pc_next_o`, `exu2pipe_pc_curr_o`, `exu2ifu_bp_*`, `exu2tdu_imon_o.addr`, `bp_*_target*`, `ifu2exu_bp_*`) 32/25/28 → 38/64 (максимум), `csr2exu_new_pc_i` 23→38/64 (максимум), `csr2exu_r_data_i` 52→64/64, `csr2exu_rw_exc_i` 0→2/2, `ialu_addr_op1` 46→50/64.

## 2. Новые тесты (8 файлов `.S` + 6 `.ld`, всего 14 файлов, +1769 строк)

Все — plain assembly (crt.S + link.ld / собственный `.ld`), самопроверка через `a0==0` и SIM_EXIT; L2 full-trap (`run_l2.sh`) и core UVM xsim (`scr1/tb/uvm/core/run.sh`) PASS. Патч: `covtog.patch` (только новые тесты; `git add -N` → `git diff` → `git reset`; `git apply --check --cached covtog.patch` OK на чистом `872b1f1`).

| Тест | Файлы | Что делает / что переключает |
|---|---|---|
| `bpu_btb_toggle` | `.S`, `.ld` | 256 записей BTB (индекс `pc[9:2]`) тремя проходами: P1 (0x7FC00, 256 RVC `c.beqz s0,+2` в младшем полуword: `is_cond=1,safe=0,rvclo=1`), FENCE.I (сброс `valid_q`), P2 (0x80010, 256 32-бит `jal x0,+4`: `is_cond=0,safe=1,rvclo=0`), FENCE.I. Адреса P1/P2 перекрывают биты 10..19 в обе стороны. Итог: все 4 packed-массива BTB 512/512. |
| `bpu_ibtb_toggle` | `.S`, `.ld` | Два плотных блока по 64 `c.jalr t0` (все 64 индекса IBTB) по адресам 0x7FF80 (tag bits 7..18=1, bit19=0) и 0x80000 (bit19=1, bits7..18=0); цели `ret` в 0x7FF00 (bits8..18=1, bits1..7=0, bit19=0) и 0x800FE (bit19=1, bits1..7=1, bits8..18=0); 3 прохода A/B/A → все достижимые биты target/tag в обе стороны, RAS push/pop на каждом вызове. |
| `bpu_addr_toggle` | `.S`, `.ld` | Блоки на walking-1 адресах 0x800,0x2000..0x80000 (биты 11..19) + 2 KiB RVC NOP-sled 0x1000..0x17FF (биты 2..10 последовательным retire-потоком) + взятые 32-бит ветви и `jal` между блоками. Переключает PC/адресные биты в IFU/EXU/BPU. |
| `bpu_ras_toggle` | `.S`, `.ld` | 8 цепочек вложенных вызовов глубины 8 (> RAS depth 4) в блоках 0x7E000, 0x7F040, 0x7F0C0, 0x7F140, 0x7F200, 0x7F400, 0x7F800, 0x80000 (биты 6..19 в обе стороны); RVC `c.jal`/`c.jr` (бит 1 return-address только от depth 0), 8 overflow-вызовов, затем drain стека + underflow `ret`, плюс RVI `jalr` с link-регистрами x1 и x5. Все 4 записи стека видят RA разных глубин. |
| `bpu_data_toggle` | `.S` | Паттерны данных load/store: 0, 0xFFFFFFFF, AAAAAAAA, 55555555, walking-1/0 (32 бита) через `sw/lw`; halfword/byte (0000/FFFF/AAAA/5555, 00/FF/AA/55) через `sh/lh/lhu/sb/lb/lbu` со смещениями 0..3 (бит0/бит1 адреса, sign-extension); sweep адресных бит 2..19 записью/чтением 0x60000^(1<<k) (строго внутри 1 MiB); CSR-паттерны `mscratch` (0, all-ones, AAAAAAAA, 55555555, walking-1/0) через `csr2exu_r_data_i`; timing-free MMIO чтения timer ctrl/div/mtimecmp и SIM IRQ (старшие биты адреса). |
| `bpu_straddle_toggle` | `.S`, `.ld` | 19 straddle-циклов: 32-битная взятая ветвь `blt zero,s0,loop` на нечётном полуword (`pc[1]=1` → BTB-класс `safe=0,rvclo=0`), цели-заголовки циклов в 0x70000, 0x74004/0x74028/0x74050/0x74080, 0x70020..0x70400, 0x70800..0x78000, 0x60000/0x50000/0x30000, 0x80000 — биты 2..19 в обе стороны. 4 итерации на цикл: первая обучает BTB, следующие дают BTB-hit и arm задержанного straddle-redirect с `target[31:2]`. |
| `bpu_mret_toggle` | `.S`, `.ld` | Trap-free цикл: таблица из 20 адресов-продолжений загружается в `mepc`, выполняется `mret` (redirect на `csr2exu_new_pc_i = mepc`). Адреса покрывают биты 1..19 в обе стороны (0x70000, 0x70004/08/10/20/40/80, 0x70100..0x78000, 0x60000/0x50000/0x30000, 0x80000 и полуword 0x70016 с `c.j` для бита 1). |
| `bpu_trap_csr` | `.S` | Однократный trap на чтение несуществующего CSR 0xFFF (`csrr t0,0xFFF`): `mcause=2`, `mepc=trap_site`; handler проверяет и выходит с `a0=0`. Переключает `csr2exu_rw_exc_i` (0→2/2) и illegal-instr trap-value. |

## 3. Верификация новых тестов

Сборка: `RISCV_GCC=riscv-none-elf-gcc RISCV_OBJCOPY=riscv-none-elf-objcopy ./scr1/sim/build_bpu_tests.sh -o /tmp/covtog_bpu` → **built 77 tests** (69 существующих + 8 новых).
L2: `./scr1/sim/bpu_l2/run_l2.sh -b /tmp/covtog_l2 -t /tmp/covtog_bpu -n <test>` (полный trap-compare `FULL_TRAPS=1`, сравнение финальной памяти 1 MiB). Полный прогон `run_codecov.sh --with-isa` (77 BPU + 56 ISA = **133 теста**) — **133 passed, 0 failed** (`/tmp/covtog_codecov_run5.log`), т.е. существующие 69/87 не сломаны.

| Новый тест | L2 full-trap | Core UVM xsim |
|---|---|---|
| `bpu_btb_toggle` | PASS: 1352 inst, 0 traps, 0 mismatches, MEM PASS | PASS: 1353 inst, UVM_ERROR=0, UVM_FATAL=0, SVA failures=0 |
| `bpu_ibtb_toggle` | PASS: 861 inst, 0 traps, 0 mismatches, MEM PASS | PASS: 862 inst, 0/0, SVA failures=0 |
| `bpu_addr_toggle` | PASS: 1139 inst, 0 traps, 0 mismatches, MEM PASS | PASS: 1140 inst, 0/0, SVA failures=0 |
| `bpu_ras_toggle` | PASS: 377 inst, 0 traps, 0 mismatches, MEM PASS | PASS: 378 inst, 0/0, SVA failures=0 |
| `bpu_data_toggle` | PASS: 1043 inst, 0 traps, 0 mismatches, MEM PASS | PASS: 1044 inst, 0/0, SVA failures=0 |
| `bpu_straddle_toggle` | PASS: 350 inst, 0 traps, 0 mismatches, MEM PASS | PASS: 351 inst, 0/0, SVA failures=0 |
| `bpu_mret_toggle` | PASS: 271 inst, 0 traps, 0 mismatches, MEM PASS | PASS: 272 inst, 0/0, SVA failures=0 |
| `bpu_trap_csr` | PASS: 100 inst, 1 trap, 0 mismatches, MEM PASS | PASS: 55 inst, 0/0, SVA failures=0 |

Логи: `/tmp/covtog_codecov_run5.log`, `/tmp/covtog_iso/<test>.l2.log`, `/tmp/covtog_core_<test>.log` (`/tmp/covtog_core_btb.log` для btb), `/tmp/covtog_l2_build.log`, `/tmp/covtog_core_build.log`.

### Что пришлось учесть (ограничения существующих TB, без их изменения)
1. **Core UVM scoreboard останавливает ISS-сравнение на первом trap** и далее допускает только trap-tail без повторных trap (handler должен проверить cause/EPC и выйти через SIM_EXIT с `a0=0`). Поэтому multi-trap resumable-тесты (первая версия data/`trap_ret_toggle`) проходили L2 full-trap, но падали в core UVM (`trap tail record ... traps again`). Итоговые тесты: `bpu_mret_toggle` вообще без trap (MRET-цикл), `bpu_trap_csr` — ровно один trap с выходом из handler; `bpu_data_toggle` без trap.
2. **4-state xsim:** память TB 1 MiB; адреса с битами ≥20 в xsim дают X (в 2-state Verilator адрес усекался и тест проходил L2). Первая версия `bpu_data_toggle` с sweep бит 20..31 давала X-каскад в core UVM (24 UVM_ERROR, mismatch). Итог: sweep только биты 2..19 (внутри 1 MiB), старшие биты адреса — только timing-free MMIO чтения (timer ctrl/div/mtimecmp 0x00490000.., SIM IRQ 0xF0000100/0x200). Аналогично `bpu_straddle_toggle` использует адреса только <1 MiB.

## 4. Вклад тестов (измерено)

Промежуточные полные прогоны Verilator codecov (каждый — реальный прогон всех тестов на тот момент):
- **run1** (69+`btb_toggle`=70 BPU, 126 L2): BPU 3558/4336 (82.06%), IFU 1984, EXU 2618, scope 8160 (79.83%), RTL 20159.
  - `bpu_btb_toggle` один: scope **+1418** (BPU +1304, IFU +56, EXU +58), RTL +1584; BTB 1069→2337.
- **run2** (+`ibtb_toggle`,`addr_toggle`,`ras_toggle`=73 BPU, 129 L2): BPU 3709 (85.54%), IFU 2030, EXU 2687, scope 8426 (82.43%), RTL 20448.
  - Эти три теста вместе: scope **+266** (BPU +151, IFU +46, EXU +69), RTL +289.
- **run3** (+`data_toggle`,`straddle_toggle`=75 BPU, 131 L2): BPU 3709, IFU 2047, EXU 2713, scope 8469 (82.85%), RTL 20701.
  - Эти два: scope **+43** (IFU +17, EXU +26), RTL +253 (в основном TB/память и смежные RTL-файлы от load/store-потока).
- **run5 финал** (+`mret_toggle`,`trap_csr`, data-тест без X/multi-trap =77 BPU, 133 L2): BPU 3709, IFU 2047, EXU 2716, scope 8472 (82.88%), RTL 20704.

Изолированный прогон каждого нового теста на инструментированном бинаре (сравнение множества toggle-точек с baseline; «новые» — точки, которых не было в baseline; множества перекрываются, поэтому сумма > итогового union):

| Тест | Новых BPU | Новых IFU | Новых EXU | Новых scope | Всего новых (вкл. RTL/TB) | Основной эффект |
|---|---:|---:|---:|---:|---:|---|
| `bpu_btb_toggle` | 1304 | 56 | 58 | **1418** | 1632 | BTB packed-массивы 512/512 ×4, tag/target/PC |
| `bpu_ibtb_toggle` | 120 | 102 | 127 | 349 | 586 | IBTB valid/target/tag, RAS depth-1, high PC |
| `bpu_addr_toggle` | 69 | 56 | 58 | 183 | 397 | PC/адресные биты 11..19, sled 2..10 |
| `bpu_ras_toggle` | 257 | 102 | 127 | 486 | 723 | RAS stack entries 152/256, ras_data 38/64, target bits |
| `bpu_data_toggle` | 0 | 0 | 16 | 16 | 170 | `csr2exu_r_data_i` 52→64, load/store/CSR/MMIO, TB/память |
| `bpu_straddle_toggle` | 69 | 73 | 58 | 200 | 414 | `straddle_pend_tgt_ff` 19→36/60 |
| `bpu_mret_toggle` | 61 | 48 | 77 | 186 | 498 | `csr2exu_new_pc_i` 23→38/64, mret-redirect |
| `bpu_trap_csr` | 0 | 0 | 2 | 2 | 8 | `csr2exu_rw_exc_i` 0→2/2 |

(«Всего новых» включает RTL-файлы вне BPU/IFU/EXU и TB; часть точек — общие для нескольких тестов: высокие адреса/PC, которые каждый тест заново проходит по своему `.ld`.)

## 5. Что осталось и почему (честный остаток)

### BPU: 3709/4336 (85.54%) — достигнут практический максимум; остаток 627 точек недостижим
- bpred (39): `bp_pc_i` 26 — бит0 PC всегда 0 + 12 старших бит (20..31) в 1 MiB не бывают 1; `bp_predict_pc_o`/`branch_imm`/`imm_b/c/j_type` по 2 — бит0 (в imm всегда 0, в PC всегда 0); `rst_n` 1.
- bht (1): `rst_n` (один фронт сброса).
- btb (131): `btb_query_pc_i` 28 (вход `{imem_addr_ff,2'b00}` → биты 0,1 всегда 0 + старшие 12 бит); `btb_target_o` 26, `btb_upd_pc_i` 26 (бит0/старшие), `rd_tag`/`wr_tag` по 24 (tag = pc[31:10], биты 20..31 нули), `btb_upd_target_i` 2 (бит0 цели), `rst_n` 1.
- ibtb (193): `valid_q` 64 — нет сброса/инвалидации записей кроме reset (возможен только переход 0→1); `ibtb_query_pc_i`/`ibtb_target_o`/`ibtb_upd_pc_i` по 26 (бит0+старшие), `rd_tag`/`wr_tag` по 24, `ibtb_upd_target_i` 2, `rst_n` 1.
- ras (263): `stack_q[].ra[]`/`stack_d[].ra[]` по 104 — 4 записи × (бит0+12 старших бит) ×2; `ras_data_i`/`ras_data_o` по 26; `ras_flush_i` 2 — вход жёстко tied `1'b0` в IFU (`ras_flush_i (1'b0)`); `rst_n` 1.
Итого BPU: 39+1+131+193+263 = 627; 4336−627 = 3709 — совпадает с достигнутым.

### IFU: 2047/2572 (79.59%), остаток 525
- ~372 — PC/целевые сигналы: достижимый максимум 38/64 (19 бит ×2) или 36/60 для word-адресов/`straddle`; недостижимы бит0 PC и биты 20..31 (1 MiB).
- 70 — debug/HDU program buffer (`hdu2ifu_pbuf_instr_i` 64 + 3×2) — не входит в lock-step профиль (debug-режим/HDU не активируется plain-тестами, ISS не моделирует debug CSRs).
- 20 — `gshare_hash`: `SCR1_BP_GSHARE` не определён в этой сборке, сигнал константный 0.
- 63 — ошибки/очередь/FSM: `q_err` (16), `imem_resp_er` и error/discard-пути, счётчики pending/discard, `ifu2idu_imem_err`/`err_rvi_hi`, `ifu2imem_cmd_o`, FSM/stop-fetch. В этой TB/ISS память никогда не возвращает error-ответ (нет error injection), ошибки IMEM недостижимы; часть счётчиков не выходит за 0..2; `rst_n` 1.

### EXU: 2716/3314 (81.96%), остаток 598
- ~424 — 16 PC/целевых сигналов ×26 недостижимых точек (бит0 + старшие 12 бит).
- 64 — `hdu2exu_dbg_new_pc_i` (64): debug-режим не активируется.
- ~36 — TDU-триггеры (`tdu2exu_ibrkpt_match/ret`, `dbrkpt_match`, exc_req, `exu2hdu_ibrkpt_hw_o`, `exu2tdu_*`): требуют настройки `tselect/tdata*`, которые ISS не моделирует (full-trap lock-step несовместим); `tdu2lsu_dbrkpt_match_i` 8 и т.п.
- ~15 — WFI-состояния (`wfi_halt_*`, `wfi_halted_*`, `wfi_run_*`, `exu2pipe_wfi_run2halt_o`): чтобы реально войти в halted, нужен interrupt, приходящий ПОСЛЕ входа в WFI (асинхронный таймер); ISS timing-free (mtime не тикает), поэтому L2 lock-step с таким тестом несовместим; существующий `bpu_irq_wfi` проверяет только pending-случай (WFI не halts).
- 18 — остальные debug-биты HDU (`dbg_halt2run/run2halt/run_start/sstep/irq_dsbl/no_commit/pbuf_fetch/pc_advmt_dsbl/dbg_run_start_npbuf`).
- 14 — `ialu_addr_op1`: недостижимые старшие биты адреса при xsim-безопасных обращениях (только 1 MiB RAM; выход за 1 MiB в xsim даёт X; SIM/timer-адреса уже дают часть старших битов).
- 9 — `exu_illegal_instr`: часть комбинаций CSR-адреса/полей illegal-инструкции; 4 — `lsu_exc_code` (достижимы только коды misaligned load/store 4 и 6; access-fault/breakpoint коды требуют error-ответа памяти или TDU); 4 — `init_pc_v` (только reset); 4 — `exc_code`/queue exc_code; 2 — `dmem2exu_resp_i` (два ответа OK/ERR, ERR не приходит); 1 — `dmem2exu_req_ack_i`; 1 — `rst_n`.

## 6. Ограничения / что не проверялось
- RTL (`scr1/src/**`), TB и скрипты не изменялись; waiver'ы не добавлялись. Существующие 69 BPU-тестов и 56 ISA-тестов прогнаны в run5 — все PASS.
- `run_xsim_codecov.sh` (xsim coverage) не запускался — приоритет был Verilator; core UVM xsim на новых тестах прогнан (PASS, см. §3).
- Не запускались дополнительные sweep-профили (wait-state patterns) на новых тестах; L2 full-trap с дефолтными паттернами `FFFFFFFF`.
- `covtog.patch` содержит только новые тесты (14 файлов); `COVTOG_REPORT.md` в патч не включён. В рабочем дереве `git status`: 14 untracked новых файлов тестов + `COVTOG_REPORT.md` + `covtog.patch`; `git diff` по отслеживаемым файлам пуст (RTL/TB/скрипты чистые). Коммитов/push нет.
- Время: ~45 мин; все прогоны — реальные, логи сохранены в `/tmp/covtog_*`.

## 7. Артефакты и логи
- `/home/toast/pvo_covtog/covtog.patch` — diff от `872b1f1` (14 новых файлов, +1769 строк; `git apply --check --cached` OK).
- `/home/toast/pvo_covtog/COVTOG_REPORT.md` — этот отчёт.
- `/tmp/covtog_bpu/` — 77 собранных BPU-тестов (ELF/HEX); `/tmp/covtog_l2/` — L2-бинарь; `/tmp/covtog_core/` — core UVM xsim сборка.
- `/tmp/covtog_codecov/` — финальный instrumented бинарь и `work/{file_coverage.csv,uncovered_toggle.txt,uncovered.txt,coverage_summary.md,merged.dat,build_info.txt}` (run5, commit `872b1f1`, RTL unmodified).
- `/tmp/covtog_final_{file_coverage.csv,uncovered_toggle.txt,coverage_summary.md,merged.dat}` — копии финальных отчётов; `/tmp/covtog_run1/` — файлы run1; `/tmp/covtog_run3_file_coverage.csv`, `/tmp/covtog_run3_uncovered_toggle.txt` — run3.
- `/tmp/covtog_codecov_run{1..5}.log`, `/tmp/covtog_core_<test>.log`, `/tmp/covtog_iso/`, `/tmp/covtog_l2_build.log`, `/tmp/covtog_core_build.log`.
