# Условия направленных тестов предсказателя

[Обзор окружения](./environment.md) · [План верификации](../../../../bpd_docs/verification_plan.md) ·
[Исходники тестов](../../../../sim/tests/bpu/)

Короткая сводка конкретных условий **58 тестов** (46 рукописных + 12 случайных программ,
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

13 новых программ цикла 1 (`scr1/sim/tests/bpu/`, сборка тем же `build_bpu_tests.sh`; на
момент цикла 1 — 48 тестов; сейчас 58 тестов: 13 directed цикла 1 + 7 цикла 2 + 4 цикла 4 +
1 цикла 5 (`bpu_overlap_rvi`) + 2 цикла 6 (`bpu_straddle_pair`, `bpu_misfetch_q4`) +
3 C31 (`bpu_irq_soft`, `bpu_irq_ext`, `bpu_irq_timer`) + `bpu_stress` и др.). Все 13 PASS в core UVM (`UVM_ERROR/UVM_FATAL=0`,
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
| `bpu_reset_trained` (special-прогон `bpu_reset_trained_mid`) | один взятый `beqz`, затем 480 NOP; TB-хук `+MID_RESET_AT_CYCLE=100 +MID_RESET_LEN=4` сбрасывает ядро в mid-run; plain-прогон также входит в default; self-check `a0=0` (2 прохода) | CG-11 warm × mid, `state_before=trained`, `after=clean/x_free`, `x_free` |
| `bpu_reset_steered` (special-прогон `bpu_reset_steered_mid`) | цикл `bnez` 120 итераций (BTB/BHT-обучение + early steer); `+MID_RESET_AT_CYCLE=80 +MID_RESET_LEN=4`; plain-прогон также входит в default; self-check `a0=0` | CG-11 warm × mid, `state_before=steered`, `after=clean/x_free`; 299 инструкций, 530 циклов |

## Directed-тесты второго цикла закрытия покрытия (7 новых; было 48 тестов)

7 новых программ (`scr1/sim/tests/bpu/`; на момент цикла 2 — всего 48 hex = 36 рукописных + 12 random; после цикла 4 — 52).
Все 7 PASS в core UVM (`UVM_ERROR/UVM_FATAL=0`, `BPU_SVA_SUMMARY CORE failures=0`,
`sb_l2 0 mismatches`) и **7/7 PASS в L2 full-trap** (0 mismatches, memory image 1 MiB
идентичен; включая `bpu_redirect_prio` и `bpu_trap_p2` — по 1 trap-record).
L2 полный на цикле 2: **48/48 PASS**; dmem sweep 6×48 = **288/288 PASS**; ISA 56/56 PASS. После цикла 4 (52 теста): L2 **52/52 PASS**, dmem sweep 6×52 = **312/312 PASS**; после цикла 5 (53 теста): L2 **53/53 PASS**, dmem sweep 6×53 = **318/318 PASS**; полный imem sweep 6×53 = **315/318** (исторически; `bpu_overlap_rvi` FAIL 3/6: `55555555`, `AAAAAAAA`, `00000000` — **D-01/OI-11**, подтверждённый дефект baseline RTL, см. `verification_report.md` §5.1). После цикла 6 (55 тестов): L2 **55/55**, dmem **330/330**, imem **327/330** (54/55×6 = 324/324; новые тесты проходят все 6; affected tests = `bpu_overlap_rvi` only) (см. ниже). После C31 (58 тестов): L2 **58/58**, dmem **348/348**, imem **345/348** (57/58×6 = 342/342; cycle-6 и C31 тесты проходят все 6; affected tests = `bpu_overlap_rvi` only).

| Тест | Конкретные условия | Профиль / что проверяется |
|---|---|---|
| `bpu_alias_mix` (+`.ld`) | 5 взятых условных ветвей на `0x8000/0x8400/0x8800/0x8C00/0x9000`: общий BTB-индекс `pc[9:2]=0`, но BHT-индексы `0` (bit10=0: A,B,C) и `0x200` (bit10=1: X,D); порядок исполнения X,A,B,X,C,X,D (X трижды — модель сэмплирует *retiring* сайт, поэтому уникальный BHT-сайт должен ретириться после роста BTB-счётчика); self-check `s0=7, a0=0` | CG-07 `x_bht_n_btb_n`: закрыты все 5 remaining (`n1×{n3,n4plus}`, `n2×{n3,n4plus}`, `n3_4×n4plus`); 96 инструкций, 147 циклов; инкрементально закрыто 10/16 бинов cross (6 structural — proposed waivers) |
| `bpu_jalr_static` | `jalr x0, t1, 0` (класс `jalr`, rd=x0, rs1=t1, не return) с одной статической целью, один и тот же PC исполнен дважды; 1-й раз IBTB miss → indirect mispredict, 2-й — IBTB hit с верной целью → mispredict none; self-check `s0=2, a0=0` | CG-03 `x_class_mispred: jalr×none`; 71 инструкция, 109 циклов; IBTB hit=1 |
| `bpu_wrong_path_ras` | одно слово: low-half `c.beqz s0, after` (s0=0 → taken; BTFN forward NT → direction mispredict) + high-half `c.jal wrong_fn` (call на неверном пути); c.jal head-consume в такте redirect'а; self-check `s0=1, a0=0` (wrong_fn не исполняется); negative/наблюдательный тест | CG-05 `cp_wrong_path_update`: **не достижим** в этой интеграции — см. proposed waiver; тест подтверждает гейтирование `ras_push & ~exu_redirect` (RAS-событий 1 = только `crt call main`) |
| `bpu_rvclo_odd` | low-half `c.bnez s1, odd_tgt` (слово `pre_w` — RVI nop, затем `w` word-aligned RVC low half) с целью `odd_tgt = word+2` (target[1]=1); первый проход обучает BTB (rvclo=1, target odd) и BHT; возврат на `pre_w` делает выборку `w` последовательной (pc_new_req=0) → BTB steer с `btb_target[1]=1`, целевое слово входит с high half (`entered_high=1`); self-check `s0=2, a0=0` | **BPU-A-035 directed gap закрыт**: `A035[unaligned]=1`, `A035` hits=4/fails=0; CG-04 rvclo steer/commit; 79 инструкций, 112 циклов |
| `bpu_misfetch_rvi` (+`.ld`) | overlapping-слово `0x2000` (то же `0xE00900E3`): low half — RVI `beq s2,x0,-512` (T), high half — RVC `c.bnez s0,+2` (A, taken при s0=1); фаза 1 вход на `0x2002` (entered_high=1) обучает BTB safe=1, `bht_index=(0x2002>>1)` (bit1=1, BHT[1]=taken), target=0x2004; NT-ветвь на `0x3000` (BHT index 0) выставляет BHT[0]=valid-NT; фаза 2 через `pre_w=0x1FFC` (NOP) → последовательная выборка `0x2000`, BTB hit + fetch-side BHT[1]=taken → safe steer; head T (RVI, `pc[1]=0`) с head-side BHT[0]=NT → `bp_steer_misfetch`, redirect на seq `0x2004`; `s2=1` делает T архитектурно not-taken (DUT и ISS согласны); self-check `s1=2, a0=0` | CG-02 `cond_rvi×steer_misfetch`; CG-06 `steer_misfetch×p0`; BPU-A-016 hits=1; 82 инструкции, 116 циклов |
| `bpu_redirect_prio` | (1) `fence.i` + сразу `j` (predicted-taken head) → `flush×exu_and_bpu`; (2) `jalr x0,x1,0` (ret, осушает RAS) затем `c.jr x1` при **пустом RAS** (predicted NT, actual taken → mispredict `return_m`) + `c.j` в старшей половине того же слова (predicted-taken head в такте redirect'а) → `exu_ret×exu_and_bpu`; (3) aligned `ecall` + сразу `j` → `trap×exu_and_bpu`; `handle_trap` проверяет `mcause==11`/`mepc`, ставит `mepc=trap1_cont`, возвращает `ret` → `trap_entry` делает `mret`; self-check `s0=3, a0=0` | CG-06 `x_reason_prio`: `exu_ret/trap/flush × exu_and_bpu`; CG-12 trap; 68 инструкций, 258 циклов, 1 trap-record |
| `bpu_trap_p2` | `ecall` в старшей половине слова (после `c.nop`; `pc[1]=1`), `handle_trap` проверяет `mcause==11` и `mepc==trap_site`, ставит `mepc=trap_cont` (aligned), `ret` → `mret`; self-check `s0=1, a0=0` | CG-06 `x_reason_pcoff: trap×p2` (источник trap на PC+2, вектор `0x1C0` word-aligned); 58 инструкций core (144 L2), 238 циклов, 1 trap-record |

## Directed-тесты четвёртого цикла закрытия покрытия (4 новых; всего 52 теста на момент цикла 4)

4 новых программы (`scr1/sim/tests/bpu/`; на момент цикла 4 — всего **52 hex = 40 рукописных + 12 random**; после цикла 5 — 53).
Все 4 PASS в core UVM (`UVM_ERROR/UVM_FATAL=0`, `BPU_SVA_SUMMARY CORE failures=0`,
`sb_l2 0 mismatches`) и в L2 full-trap. Два trap-теста содержат ровно один trap, потому
что окно сравнения core scoreboard (`sb_l2`) заканчивается на первом reference trap и
запрещает повторный trap в tail (`bpu_trap_q0`, `bpu_trap_q4` — по 1 trap-record).
L2 полный (цикл 4): **52/52 PASS**; после цикла 5 — **53/53 PASS**; dmem sweep 6×53 = **318/318 PASS** (6 паттернов); imem-подмножество новых тестов цикла 4 — 6 паттернов × 4 = **24/24 PASS** (исторически); полный imem sweep 6×53 (M6/C29 re-run; исторически) = **315/318** — 52/53 тестов × 6 = 312/312, `bpu_overlap_rvi` FAIL 3/6 (`55555555`, `AAAAAAAA`, `00000000`; **D-01/OI-11**, подтверждённый дефект baseline RTL, не waiver).

| Тест | Конкретные условия | Профиль / что проверяется |
|---|---|---|
| `bpu_redirect_occ` | (A) 14 `c.nop` в насыщенном RVC-потоке → `c.jr x9` (2-байтный indirect на свежем сайте, IBTB miss → indirect mispredict): consume при `q_ocpd_h=8`, redirect на следующем такте при `q=7` → `exu_indirect×q4`; (B) `j` на `fence.i` (fence.i первым словом, `q_ocpd_h=2` при redirect) → `flush×q1`; (C) 14 `c.nop` → `fence.i` (`q_ocpd_h=6` при redirect) → `flush×q3`; self-check `s0=3, a0=0` | CG-06 `x_reason_occ`: `exu_indirect×q4`, `flush×q1`, `flush×q3`; 103 инструкции, 138 циклов, 0 traps |
| `bpu_trap_q0` | illegal-слово `.word 0xFF002CE3` (opcode BRANCH, funct3=010, imm=-8): IFU bpred видит B-тип с отрицательным imm → BTFN predicted-taken; на head-consume `bp_redirect_req` флашит очередь, на следующем такте EXU traps (illegal) при `q_ocpd_h=0`; `handle_trap` проверяет `mcause==2`, `mepc==ill_site`, ставит `mepc=ill_cont`; self-check `s0=1, a0=0` | CG-06 `x_reason_occ`: `trap×q0`; CG-12 illegal; 56 инструкций, 239 циклов, 1 trap-record (87 trap-tail) |
| `bpu_trap_q4` | `c.ebreak` (2-байтный breakpoint) после 14 `c.nop` в насыщенном RVC-потоке: consume при `q_ocpd_h=8`, на такте trap redirect `q=7` → `ceil(7/2)=4`; `handle_trap` проверяет `mcause==3`, `mepc==cebrk_site`, ставит `mepc=c_cont`; self-check `s0=1, a0=0` | CG-06 `x_reason_occ`: `trap×q4`; CG-12 breakpoint; 71 инструкция, 255 циклов, 1 trap-record (87 trap-tail) |
| `bpu_misfetch_occ` (+`.ld`) | то же overlapping-слово `0x2000`, что в `bpu_misfetch_rvi` (T = RVI `beq s2,x0,-512` в младшей половине, A = `c.bnez s0,+2` в старшей), но фаза 2 входит в RVC-`nop` sled `0x1FC0..0x1FFF` с разными смещениями (3,5,...,17 полуслов до `0x2000`): BTB hit + fetch-side BHT[1]=taken steer-ит слово, head T с head-side BHT[0]=NT даёт `bp_steer_misfetch`; 8 фаз; self-check `s1=10, a0=0` | CG-06 `x_reason_occ`: `steer_misfetch×q2` (`q_ocpd_h=4`), `steer_misfetch×q3` (`q_ocpd_h=6`); 257 инструкций, 317 циклов |

## Directed-тесты шестого цикла (2 новых; всего 55 тестов на момент цикла 6)

2 новые программы (`scr1/sim/tests/bpu/bpu_straddle_pair.S/.ld` и
`bpu_misfetch_q4.S/.ld`; на момент цикла 6 — всего **55 hex = 43 рукописных + 12 random**).
Обе PASS в L2 full-trap (0 mismatches, 0 traps, memory image 1 MiB identical) и в core UVM
(0 mismatches, SVA failures=0), а также на всех 6 I-side wait-паттернах (см. ниже).
Цикл 6 выполнен на HEAD `c1f4793` / data commit `e08ca8d` (RTL не менялся).
L2 полный (цикл 6): **55/55 PASS**; dmem sweep 6×55 = **330/330 PASS**; imem sweep 6×55 =
**327/330** (54/55 тестов × 6 = 324/324; `bpu_overlap_rvi` FAIL 3/6: `55555555`, `AAAAAAAA`,
`00000000` — **D-01/OI-11**, подтверждённый дефект baseline RTL; новые тесты проходят все 6
паттернов, включая три проблемных, и D-01 не затрагивают — см. `verification_report.md` §5.1).

| Тест | Конкретные условия | Профиль / что проверяется |
|---|---|---|
| `bpu_straddle_pair` (+`.ld`) | overlap-слово `0x2000` (фаза A, `rvc×p0×rviun_straddle`): младшая половина — RVC `c.bnez s0,+8` (`0xE401`, s0=0 → NT), старшая — младшие 16 бит RVI `JAL` (`target 0x2200`); T1a `JAL 0x1FE0006F` на `0x2002` обучает BTB-запись слова `0x2000` как `rviun_straddle`; последовательная выборка `0x2000` (через `pre_rvc` `0x1FFC`) видит на fetch RVC-низ (`rvc=1, pc1=0, class=rviun_straddle`), затем RVI JAL на `0x2002` коммитит straddle steer на `0x2200`. Фаза B (`0x2100`, `rvi×p0×rviun_straddle`): младшая половина — RVI `beq x30,x6,+8` (`0x006F0463`, taken), старшая — RVI `JAL` (`target 0x2200`); `0x2102` обучает запись `0x2100` как `rviun_straddle`, BHT[0x80] предварительно обучен taken на `0x2900` (тот же `PC[10:1]`), голова `beq` предсказана taken и редиректит на `0x2108`, флаша спекулятивный straddle-путь. Диспетчер `0x2200` (`hdl_entry`) ведёт фазы A/B и выход; self-check `s1==4` на `.fin`, `a0==0`, `SIM_EXIT` | CG-04 `x_rvc_pc1_class`: `rvi×p0×rviun_straddle`, `rvc×p0×rviun_straddle` (2 бина); 109 инструкций, 0 traps, 0 mismatches; PASS все 6 imem-паттернов (включая `55555555`/`AAAAAAAA`/`00000000`, т.е. D-01 не проявляется) |
| `bpu_misfetch_q4` (+`.ld`) | overlap-слово `0x2000`: младшая половина — RVI `beq s2,x0,-512` (T; s2=1 → NT, BHT[0]=NT), старшая — RVC `c.bnez s0,+2` (A; s0=1 → taken на `0x2004`); вход на `0x2002` обучает BTB-запись слова `0x2000` (safe=1, is_cond=1, target `0x2004`, stored `bht_index=1`, BHT[1]=taken); не-взятая ветвь на `0x3000` выставляет BHT[0]=NT; в цикле 16 фаз перед словом `0x2000` идут четыре RVI `DIV` на `0x1FF0/0x1FF4/0x1FF8/0x1FFC` (EXU busy → `idu2ifu_rdy=0`), пока они выполняются, front-end заполняет 4-словную очередь, а T на голове потребляется при `q_ocpd_h=8` (q4): head-side BHT[0]=NT против taken steer даёт `bp_steer_misfetch` и редирект на последовательный `0x2004`. 16 итераций повторяют полный цикл redirect при разных фазах шины (в т.ч. под I-side wait); self-check `s1` доходит до 18, `a0=0`, `SIM_EXIT` | CG-06 `x_reason_occ`: `steer_misfetch×q4` (`q_ocpd_h=8`); 217 инструкций, 0 traps, 0 mismatches; PASS все 6 imem-паттернов (D-01 не проявляется) |

## C31/OI-03 — Directed-тесты IRQ во время предсказания (3 новых; всего 58 тестов = 55 + 3)

3 новые программы (`scr1/sim/tests/bpu/bpu_irq_{soft,ext,timer}.S`; C31/OI-03, P2,
Integrated; RVI-only `.option norvc`, подходят для CFG-13; `mtvec` — direct на
64-байт-выровненный handler, `.balign 64`). Все PASS в L2 full-trap (0 mismatches, memory
identical), core UVM (`UVM_ERROR=0`, `SVA failures=0`, 0 mismatches), X4 (xfail=0) и CFG
CFG-01/02/09/12/13. Предиктор активен до/во время/после IRQ (BTB/BHT, RAS call/ret,
indirect jump); handler сохраняет `t0..t2`, проверяет `mcause`, `mepc`, `mip`, `mstatus`
(`MIE=0, MPIE=1`), инкрементирует `s1`, очищает линии и делает `mret`; self-check `a0==0`.
Тайминг: pending поднимается при `MIE=0`, затем `csrsi mstatus,8` перед taken-branch
циклом → IRQ берётся на границе `csrsi` (`mepc` = голова цикла) детерминированно во всех
wait-паттернах. C31-baseline (58 тестов): L2 **58/58**, dmem **348/348**, imem **345/348**
(все 3 IRQ-теста проходят все 6 паттернов; D-01 `bpu_overlap_rvi` 3/6 остаётся), core
**72/72** → 707/962 (+0 бинов), X **64/64**, CFG **52/52** (CFG-13 28/28).

| Тест | Конкретные условия | Профиль / что проверяется |
|---|---|---|
| `bpu_irq_soft.S` | MSIE=1, MIE=0; warmup: taken-branch цикл 24 (BTB/BHT), call/ret (RAS), indirect jump; `sw 1, 0xF0000200` при MIE=0; taken-branch цикл 16 при pending; `csrsi mstatus,8` → IRQ, `mepc=5f`; после `mret` цикл 16 + call/ret. Проверки: `mcause=0x80000003`, `mip&8=8`, `mepc=5f`, `s1=1, s0=2, s8=16, s10=16, s6=24, a0=0` | F-019 machine software interrupt во время предсказания; SIM-store не алиасит RAM; L2 279 / core 280 instr, 375 cycles, 6 mispred; X4 cycles 375, xchecks 3614 |
| `bpu_irq_ext.S` | IPIC line0: `csrw 0xBF6,0`, `csrw 0xBF7,2` (IE=1, level); MEIE=1, MIE=0; warmup цикл 24 + call/ret + indirect; **фаза 1:** `sw 1, 0xF0000100` при MIE=0, цикл 16 (IPIC sync + prediction), `csrsi mstatus,8` → IRQ, `mepc=4f`, `mcause=0x8000000B`, `mip&0x808=0x800`; **фаза 2 (priority):** MIE=0, MSIE+MEIE, `sw 1` в `0xF0000200` и `0xF0000100`, цикл 16, `csrsi` → IRQ `mepc=7f`, `mcause=0x8000000B` (external > software), `mip&0x808=0x808`; handler очищает обе линии; после: цикл 16 + call/ret. Проверки: `s1=2 (2 входа), s0=2, s8=16, s6=24, s10=16, a0=0` | F-019 machine external interrupt через IPIC (SCR1_IPIC_EN), приоритет ext > soft; L2 370 / core 371 instr, 522 cycles, 7 mispred; X4 522 cycles, 4973 xchecks |
| `bpu_irq_timer.S` | `crt.S` ставит `mtimecmp=-1`; MTIE=1, MIE=0; warmup цикл 24 + call/ret; arm timer: `sw 0, 0x00490014` (hi=0), `sw 0, 0x00490010` (lo=0) → `timer_irq=1` при MIE=0; `csrsi mstatus,8` → IRQ на границе `csrsi`, `mepc=2f`; handler проверяет `mcause=0x80000007`, `mip&0x80=0x80`, снимает pending записью `0xFFFFFFFF` в `0x00490010`; после `mret` цикл 16 + call/ret. Проверки: `s1=1, s0=2, s8=16, s10=16, s6=24, a0=0` | F-019 machine timer interrupt (MTIP = `mtimecmp==0`); L2 245 / core 246 instr, 319 cycles, 4 mispred; X4 319 cycles, 3070 xchecks |

Ограничения: `mtime` не моделируется (только `MTIP` по `mtimecmp==0`); IPIC-модель
минимальна (line0/level); vectored `mtvec` поддержан в ISS, тестами не проверен; NMI/debug/
WFI/late-reset с pending IRQ не проверялись; IPIC line0 и store→IRQ timing caveat — см.
`verification_report.md` §5.1, `proposals/C31.md`, `C31INT_REPORT.md`.

## Directed-тест пятого цикла (1 новый; всего 53 теста на момент цикла 5)

`bpu_overlap_rvi` (+`bpu_overlap_rvi.ld`; `scr1/sim/tests/bpu/`; на момент цикла 5 — всего **53 теста = 41 рукописный + 12 random**; после цикла 6 — 55/43; после C31 — 58/46).
Overlap-слово содержит два RVI-перехода по `base` и `base+2` (как overlap-техника `bpu_misfetch`),
у которых общий BTB idx/tag (`pc[9:2]`, `pc[31:10]`), но разные `safe`/`bht_index`/target; три секции
(`pair_cond_rvi`, `pair_jal`, `pair_call`) дают BTB update `update×{cond_rvi,jal,call}` и
`x_rvc_pc1_class: rvi×p1×btb_safe`; завершение через `SIM_EXIT` (`a0=0` из `_start`), проверка —
строгий ISS lock-step / core UVM scoreboard.
Результат: L2 full-trap **PASS** (92 инструкции на xpack 15.2.0 / 91 на system gcc 13.2; 0 mismatches, 0 trap, memory image 1 MiB identical), core UVM **PASS** (93 инструкции, SVA failures=0, 0 mismatches). Self-check = `a0==0`/`SIM_EXIT` + строгий ISS lock-step; исполнение всех трёх пар подтверждено trace/coverage. **D-01/OI-11:** под I-side wait (`IMEM_PATTERN=55555555/AAAAAAAA/00000000`) тест архитектурно расходится с ISS (high-half RVI на `0x2002`/`0x2102`; причина — safe-class steer при `entered_high=1`, baseline RTL; исторически imem 315/318, текущий 345/348; см. report §5.1); default/FFFFFFFF и X-sweep проходят. L2 полный на момент цикла 5: **53/53 PASS**;
sweep 6×53 = **318/318 PASS** (dmem; 6 паттернов). После цикла 6: L2 **55/55**, dmem **330/330**, imem **327/330**; после C31: L2 **58/58**, dmem **348/348**, imem **345/348** (см. выше).

**Self-check новых тестов цикла 6 архитектурный** (`a0`/`s1`/`SIM_EXIT` + строгий ISS lock-step); принадлежность CG-бинов подтверждена независимыми xcrg-хитами (`rvi×p0×rviun_straddle=2`, `rvc×p0×rviun_straddle=1`, `steer_misfetch×q4=16`), а не self-check. Оба теста не зависят от D-01 (PASS всех 6 imem-паттернов на baseline и fixed RTL).

Хуки core UVM (по умолчанию выключены, существующие прогоны не меняются):
`+MID_RESET_AT_CYCLE=<n>` / `+MID_RESET_LEN=<n>` (mid-run reset, `tb_top`, sb_l2 уже
перезапускает ISS-окно на каждом reset), **`+LATE_RESET_AT_END`** (новый, CG-11 `late`:
`tb_top` ждёт архитектурный retire `SIM_EXIT` (PC `0xF8`), через `+LATE_RESET_DELAY`
(8) тактов сбрасывает ядро на `+MID_RESET_LEN` (4) такта и отпускает; `bpu_uvm_pkg`
удерживает objection до завершения повторного прогона; `bp_cov_pkg` выставляет
`prog_done` по retire с PC `0xF8`; специальные прогоны default-run:
`bpu_late_trained=bpu_fencei:LATE_RESET_AT_END` (state_before=trained) и
`bpu_late_steered=bpu_safe:LATE_RESET_AT_END` (steered) — оба PASS, 0 mismatches, SVA 0;
`late×clean` структурно недостижим — см. proposed waiver), `+IMEM_STALL=<hex>` / `+DMEM_STALL=<hex>`
(паттерны wait-state AHB-модели), `+SB_ALLOW_DUT_TRAP` (negative-тесты, где упрощённый
ISS не моделирует исключение; проверяется trap tail до `SIM_EXIT` и `a0==0`).


## B10 trace capture / replay (Integrated/Verified; `B10.md`, `proposals/B10INT.md`; baseline commit `8544964`; validation worktree `/home/toast/pvo_b10int` at `53720a1` historical)

Core `+BP_TRACE=<file>` (opt-in, full all-on `TB_BP_CORE_SVA_FULL`/CFG-01) пишет trace v1 leaf-портов
`PIFU.i_bht/i_btb/i_ibtb/i_ras/i_bpred` + финальные таблицы (BHT 1024/BTB 256/IBTB 64/RAS 4); L1
`UVM_TESTNAME=bp_trace_replay +BP_TRACE=<file>` (сборка с `bp_trace_pkg.sv` в `run.sh`) сверяет outputs
с core DUT (4-state `!==`), DUT vs RM-01 scoreboard и таблицы DUT/RM-01 с core dump; negative control
`+BP_TRACE_MUTATE=output|table_bht|table_btb|table_ibtb|table_ras` или `b10_mutate_trace.py` → FAIL rc=1.
Результаты: callret 622 цикла → 5927 output checks/0 mism, scoreboard 8068/0, tables 2604+2604/0;
`bpu_ras`/`bpu_ibtb`/`bpu_wrong_path_ras`/`bpu_trap`/`bpu_print` PASS; интеграционная валидация на baseline
(58/72): L1 9/9, capture/replay 3/3 на новых трассах (побитно идентичны B10; callret sha256 `eb6b5603…`),
core 72/72 → 707/962/85.8847/138/117/+0 бинов, X 64/64; full package 62/77 PASS: L2 62/62,
core 77/77 → 707/962/85.8847/+0 бинов, X 69/69, replay 5/5 на combined RTL (`proposals/B10INT.md`).
Ограничения: full all-on only; X-входы санитизируются в 0, core-X-выходы маскируются; mid/late reset с
`+BP_TRACE` не проверялись; leaf-блоки/таблицы (не IFU control/архитектурный поток); trace ~1,7 КБ/цикл,
в патч не включён; +0 бинов, core 58/72 не меняется; TP-064 implemented/verified (RM-01 mutation controls); RM-02 offline (`bpsim`) dropped by user — scope note; TP-071 profile counters — open.

**TP-064 / BPU-RISK-01 (RM-01 mutation controls, negative-control only):** `+BP_MODEL_MUTATE=<kind>`
в L1 (`bp_ref_pkg.sv`/`bp_pkg.sv`; default off; `none`/отсутствие = PASS, тесты не менялись, +0 бинов).
Per-block: `bht`→`bp_loop_directed` 20 mismatches (pattern 68, random 23), `btb`→loop 2 / alias 8,
`ibtb`→alias 4, `ras`→`bp_callret_directed` 21 (random 287), `btfn`→loop 4 / pattern 2; table-compare:
`table_bht`→loop 1 (sat[64] dut=00 exp=01), `table_btb`→loop 1 / alias 1, `table_ibtb`→alias 1,
`table_ras`→random 1 (ra[0] dut=00000fbc exp=00000fb8; на пустой таблице — инверсия valid[0]);
все caught rc=1, `model_fault_hits>0`; независимость: `bht`/`btb`/`btfn` на callret и `ibtb`/`ras`
на loop — PASS. **RM-02 offline (`bpsim`) dropped by user — out of scope; RM-01↔RM-02 cross-model
не заявляется.** Детали/логи — `proposals/MUT.md`, `/tmp/mut_*`.
**Combined RTL (full package):** capture/replay PASS на `bpu_callret_kinds` (622), `bpu_trap` (160),
`bpu_print` (95), `bpu_safe` (699), `bpu_wrong_path_ras` (92) — D-02 tie-off `btb_flush_i=0` не мешает;
flush-события `fence.i` (SMC) в trace v1 не наблюдаются (не заявляется).
