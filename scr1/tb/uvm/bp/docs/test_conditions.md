# Условия направленных тестов предсказателя

[Обзор окружения](./environment.md) · [План верификации](../../../../bpd_docs/verification_plan.md) ·
[Исходники тестов](../../../../sim/tests/bpu/)

Короткая сводка конкретных условий **41 теста** (29 рукописных + 12 случайных программ,
`scr1/sim/tests/bpu/`). Все тесты завершаются через `a0` (0 — PASS), без libc; сборка —
`sim/build_bpu_tests.sh`. Архитектурная проверка — строгий lock-step против независимой
ISS: по умолчанию full-trap режим (все записи, handler-поток, trap-записи, точная длина,
memory image 1 MiB; legacy envelope — `FULL_TRAPS=0`); см. [scripts](./tb/scripts.md); для
тестов с явным self-check он дополняет ISS. `bpu_rand*` и `bpu_print` собственного
содержательного self-check не имеют: для них эталон — ISS (и консольный тракт для print).

| Тест | Конкретные условия | Профиль / что проверяется |
|---|---|---|
| `bpu_safe` | `blt` на выровненном слове (safe-класс), цикл 200 итераций, взятый переход + NT-выход; маркер fall-through `a0=2` | BTB early steer safe-класса, BHT, warm start; self-check счётчика/аккумулятора, маркер не должен исполниться |
| `bpu_rvclo` | сжатый переход в младшей половине слова, 200 итераций, только RVC; маркер `a0=2` | rvc_low steer, ворота `entered_high`, обучение BTB с `rvclo=1`; self-check |
| `bpu_straddle` | 32-битный взятый переход через границу слова (`pc[1]=1`), 200 итераций; три 2-байтовых инструкции ставят 4-байтовый переход на нечётную половину; маркер `a0=2` | rvi_unaligned: arm на слове N, apply на N+1, squash `+3`, выравнивание цели; self-check |
| `bpu_midword` | два сжатых перехода в одном слове: фаза A — младший taken (старший пропускается, `+2`); фаза B — младший NT, старший taken; poison `s1=31` при неверном пропуске | squash соседней половины, poison-инструкции не исполняются, цели в середине слова; self-check |
| `bpu_entered_high` | фаза 2 прыгает в то же слово на старшую половину; в фазе 1 младший RVC-переход обучен; `s0` должен стать 31, `s2` — остаться 1 | подавление rvc_low steer при `entered_high`; self-check `s2/s0`, иначе fail/watchdog |
| `bpu_ras` | цепочка вызовов глубиной 5 (`f1..f5` > глубины 4), два прохода; сумма 30 | push/pop, переполнение/вытеснение, повторное обучение стека; отсутствие flush на промахе; self-check суммы |
| `bpu_ibtb` | косвенные вызовы по таблице из 3 целей, 2 прохода: в первом цель меняется (miss/промах), во втором повторяется (hit); результат 12 | IBTB hit/miss, обучение разрешённой целью, восстановление после неверной цели; self-check |
| `bpu_btb_alias` | две взятые ветви с одним BTB-индексом `pc[9:2]` и разными тегами: near-блок `0x800`, far-блок `0x80000`; исполняются поочерёдно; poison-маркеры `a0=2/3` | сравнение тега BTB; при отсутствии сравнения — ложный hit и steer на far-цель; self-check |
| `bpu_rvc_loop` | 4000 итераций `c.jal worker` (полностью сжатый цикл), одно и то же слово переиспользуется; `a1=a2=4000`, `s0=0` | повторная выборка/очередь, steer-флаг, entered-high, RVC-вызовы; self-check счётчиков |
| `bpu_indirect` | jump table `jtab` — 4 цели × 16 итераций; `jtab2` — 2 цели × 6 итераций; вызовы по указателю из разных мест; цепочка вызовов глубиной 5 (`d1..d5`); self-check `s2=78`, `s3=5` | косвенные переходы/вызовы, разные цели на сайте, IBTB/RAS-приоритет; self-check аккумуляторов |
| `bpu_bht_weak` | условный переход: NT, NT, T; первый исход → `01`, второй → `00`, третий → `01` (без переноса); плюс always-taken циклы; self-check | тёплый старт BHT, слабые состояния, насыщение/отсутствие wrap |
| `bpu_print` | запись `'A'` и `'\n'` по адресу `0xF0000000` | тракт консольного вывода (окружение); self-check только `a0=0` |
| `bpu_trap` | `ecall` из `main`; `handle_trap` проверяет `mcause==11` и `mepc==trap_site`, затем выход через `SIM_EXIT` с `a0=0`; при неверном cause/EPC — `a0=1` | trap/exception: `trap=1` в записи ecall, вектор `0x1C0`, trap tail, `mcause/mepc`; self-check + строгий trap-handling lock-step |
| `bpu_alias_loop` | 24 итерации: B(NT) на `0x1800` → dec `0x1804` → jump `0x1808`→A `0x1000` → A(taken) обратно на B; B и A делят BHT-индекс 0 и BTB-индекс 0 при разных тегах (bit11, `0x1800` vs `0x1000`); `norvc`; self-check `s0→0`, `a0=0` | runtime-алиасинг BHT/BTB, обучение/переобучение, mispredict/wrong-path recovery на реальных IFU/EXU (48 промахов) |
| `bpu_misfetch` | overlapping-слово `0x2000`: RVI `beq s2,x0,-512` (safe, target `0x1E00`, bht_index bit1=0) + RVC `c.bnez s0,+2` в старшей половине (A, PC `0x2002`, bht_index bit1=1); JAL `0x1E04`→`0x2002` (BTB-steered chain, entered_high=1); 2 прохода, self-check `a0=0`, `norvc` | **BPU-A-016 / TP-023 steer misfetch**: head-side BHT NT при fetch-side taken; hits=1; 82 инструкции, 117 циклов, 0 mismatches |
| `bpu_stress` | LFSR seed `0x1234`, 20000 итераций, вспомогательный вызов с циклом 4 итерации; ~302k инструкций; self-check `s2=108750`, `s3=1250`, `a0=0` | длинная ветвистая нагрузка, метрики MPKI/IPC, стабильность предсказания; реальный checksum self-check |
| `bpu_rand1..12` | генератор `gen_bpu_random.py`, сиды 1..12; внешний цикл 40–120 итераций (в `rand1` — 57); случайная смесь taken/NT, forward-прыжков, RVC и вызовов; структурное завершение; `a0=0` — только маркер выхода | случайные комбинации классов, алиасинг, косвенные цели; проверка — ISS lock-step (содержательного self-check нет) |

## L1 — листовые тесты (`tb/uvm/bp`, CO-01)

| Тест (ID) | Конкретные условия | Проверка |
|---|---|---|
| `bp_smoke` (B01) | 12 циклов: reset, idle, BHT warm+read, BTB/IBTB train+query, RAS push/top/pop | RM-01 + table compare + SVA; 2568 проверок |
| `bp_loop_directed` (B02) | 4×taken→11, затем taken/NT-выход 11→10→01→00; BTFN backward/forward/jal/c.beqz; BTB miss/train/hit/tag-miss | RM-01 + SVA (25 тактов + 10 idle) |
| `bp_pattern_directed` (B03) | BHT TT/TN/NT/NN, alternating 6 пар, серия taken; BTB safe/unsafe cond и jump/rvclo | RM-01 + SVA (47 тактов + 10 idle) |
| `bp_callret_directed` (B04) | RAS unmatched pop, push 1..6 (overflow), 7 pop, push+pop, flush; BTFN jal/jalr/c.jal/c.jr | RM-01 + SVA (41 такт + 10 idle) |
| `bp_alias_directed` (B07) | BTB 4-way `0x200/0x600/0xA00/0xE00`; BHT `0x400`/`0xC00`; IBTB `0x300`/`0x380`; hit/miss/overwrite | RM-01 + SVA (~30 тактов + 10 idle) |
| `bp_reset_directed` (B09) | train → reset 2 цикла → post-reset untrained/miss/empty → retrain | RM-01 + SVA (27 тактов + 10 idle) |
| `bp_random_test` (B11) | LCG `SEED` (default 1), `CYCLES` (default 600), reset каждые 257 циклов | RM-01 + table compare; проверены SEED=1..4×1000 |
| `bp_stress_test` (B12) | тот же LCG, default `CYCLES=1 000 000` (`SEED=7`), stress-режим (`idx_max=31`, `pc_max=127`); быстрый прогон `CYCLES=20000` | RM-01 + table compare; 20k — 249 507 проверок, 0 mismatches; полный 1M — PASS, 12 355 091 проверка, 0 mismatches, SVA failures=0, 184 с |

Дополнительно: 56 ISA-претестов, wait-state sweep и trap/exception сценарии — предмет M3
(см. план §4); в этот набор они не входят.

## Directed-тесты закрытия покрытия M2/M6 (добавлены в этом цикле)

13 новых программ (`scr1/sim/tests/bpu/`, сборка тем же `build_bpu_tests.sh`; всего 41
тест с учётом `bpu_stress`). Все 13 PASS в core UVM (`UVM_ERROR/UVM_FATAL=0`,
`BPU_SVA_SUMMARY CORE failures=0`, `sb_l2 0 mismatches`) и **все 13/13 PASS в L2 full-trap**
(включая три misaligned: по 1 trap-record, handler-поток и memory image сравниваются).
В core UVM misaligned запускаются с opt-in `+SB_ALLOW_DUT_TRAP` (компактный DPI-ISS
не моделирует misaligned; handler проверяет `mcause/mtval`, `a0==0`).

| Тест | Конкретные условия | Профиль / что проверяется |
|---|---|---|
| `bpu_callret_kinds` | 6 цепочек вызовов глубины 5: call-вид `(c+d)%6` из {`jal x1`, `jal x5`, `jalr x1`, `jalr x5`, `c.jal`, `c.jalr`}, ret-вид `(c+d)%4` из {`jalr x1`, `jalr x5`, `c.jr x1`, `c.jr x5`}; старт с RAS depth 0 (drain через локальный ret); high-half `c.jal`/`c.jr x1`/`c.jalr x6` (вход прыжком на слово+2); `c.jr x6` и `c.jalr` дважды на одном PC; 4 косвенных `jalr`-сайта с одним IBTB-индексом `pc[6:1]==0`; self-check `s2=30, s3=4, s4=2, s5=4, a0=0` | CG-05 все call/ret kind × depth (30+20), CG-01/02/03 `cjalr`, CG-02 high-half классы, CG-13 `indirect_cjr/cjalr` hit/miss, `ibtb_index_alias` a3_4; 383 инструкции, 621 цикл, 0 mismatches |
| `bpu_alias_deep` (+`.ld`) | 5 взятых условных ветвей на `0x2000,0x2800,0x3000,0x3800,0x4000`: один BTB-индекс (pc[9:2]=0) и один BHT-индекс (pc[10:1]=0), разные теги; C и E исполняются дважды через loop-back ветвь на другом индексе; self-check `s0=7, a0=0` | CG-07 `btb_same_idx` n3/n4plus, `bht_same_idx` n3_4/n5plus, `x_btb_n_tag` n3/n4plus hit и miss; 98 инструкций, 144 цикла |
| `bpu_trap_ebreak` | `ebreak`; `handle_trap` проверяет `mcause==3` и `mepc==trap_site`, выход `a0=0` | CG-12 `trap_kind.ebreak`; 55 инструкций |
| `bpu_trap_illegal_raw0` | `.word 0x00000000`; `mcause==2`, `mepc` check | CG-12 `illegal_class.raw_zero` + `trap_kind.illegal` |
| `bpu_trap_illegal_all1` | `.word 0xFFFFFFFF`; `mcause==2` | CG-12 `illegal_class.raw_all1` |
| `bpu_trap_illegal_funct3` | `.word 0x00007003` (LOAD funct3=7); `mcause==2` | CG-12 `illegal_class.illegal_funct3` |
| `bpu_trap_illegal_opcode` | `.word 0x0000002B` (неизвестный opcode); `mcause==2` | CG-12 `illegal_class.illegal_opcode` |
| `bpu_trap_misalign_t2` | `lw t0,2(sp)`; handler проверяет `mcause==4` и `mtval[1:0]==2`; core UVM запускается с `+SB_ALLOW_DUT_TRAP`; L2 full-trap PASS | CG-12 `misaligned.target_2` + `trap_kind` нет (только misalign) |
| `bpu_trap_misalign_other` | `lw t0,1(sp)`; `mcause==4`, `mtval[1:0]!=2`; `+SB_ALLOW_DUT_TRAP`; L2 full-trap PASS | CG-12 `misaligned.other` |
| `bpu_trap_store_misalign` | `sw t0,1(sp)`; `mcause==6`, `mtval[1:0]!=2`; `+SB_ALLOW_DUT_TRAP` | CG-12 `misaligned.other` (store-путь) |
| `bpu_fencei` | `fence.i` без исключения; `a0=0` | CG-12 `trap_kind.fence_i`, CG-06 `reason=flush` |
| `bpu_reset_trained` | один взятый `beqz`, затем 480 NOP; TB-хук `+MID_RESET_AT_CYCLE=100 +MID_RESET_LEN=4` сбрасывает ядро в mid-run; self-check `a0=0` (2 прохода) | CG-11 warm × mid, `state_before=trained`, `after=clean/x_free`, `x_free` |
| `bpu_reset_steered` | цикл `bnez` 120 итераций (BTB/BHT-обучение + early steer); `+MID_RESET_AT_CYCLE=80 +MID_RESET_LEN=4`; self-check `a0=0` | CG-11 warm × mid, `state_before=steered`, `after=clean/x_free`; 299 инструкций, 530 циклов |

Хуки core UVM (по умолчанию выключены, существующие прогоны не меняются):
`+MID_RESET_AT_CYCLE=<n>` / `+MID_RESET_LEN=<n>` (mid-run reset, `tb_top`, sb_l2 уже
перезапускает ISS-окно на каждом reset), `+IMEM_STALL=<hex>` / `+DMEM_STALL=<hex>`
(паттерны wait-state AHB-модели), `+SB_ALLOW_DUT_TRAP` (negative-тесты, где упрощённый
ISS не моделирует исключение; проверяется trap tail до `SIM_EXIT` и `a0==0`).
