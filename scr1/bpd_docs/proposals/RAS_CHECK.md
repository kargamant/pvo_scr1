# RAS flush на `fence.i` — проверка (Q6, owner 2026-12-21)

**Worktree:** `/home/toast/pvo_ras` (HEAD `f4f4864`, detached; RTL `scr1/src/**` не изменялся).
**Артефакты:** этот отчёт, `proposals/ras_fencei_test.patch` (только новый directed-тест), логи в `/tmp/ras_*`.
**Краткий вывод:** архитектурной ошибки нет. `fence.i` RAS не сбрасывает (`ras_flush_i = 1'b0`,
`scr1/src/core/pipeline/scr1_pipe_ifu.sv:1313`), поэтому устаревшие записи RAS после `fence.i`/SMC
сохраняются и реально используются как предсказанная цель возврата. Но EXU сравнивает
предсказанную цель с фактической (`ras_hit`, `scr1/src/core/pipeline/scr1_pipe_exu.sv:874-875`):
при несовпадении возникает `mispredict` и redirect на архитектурно вычисленную цель. В тесте это
видно как `ras_miss=2` при 0 архитектурных расхождениях (L2 87 инструкций / 0 mismatches, память
идентична; core UVM 88 инструкций / 0 mismatches, SVA failures=0; «poison»-адреса stale-цели не
исполняются). Эффект — только неверное предсказание возврата (пузырь), не архитектурно неверное
исполнение. Формулировки для A-05/OI-09/RISK-05 и замечание по возможному `ras_flush` на `fence.i`
— в §7–§8.

---

## 1. Что именно проверялось

1. RTL-анализ всех путей, по которым RAS влияет на выборку и разрешение возврата:
   `scr1_pipe_ras.sv`, `scr1_pipe_ifu.sv` (`ras_push/pop/flush`, `ras_top`, `ras_valid`,
   `bp_any_taken/target`, `bp_redirect_req`), `scr1_pipe_exu.sv` (`ras_hit`, `bp_mispredict`,
   `bp_mispred_ret`, redirect, `pc_curr_next/transfer`), `scr1_pipe_bpred.sv`,
   `scr1_pipe_idu.sv` (sum2_op для JALR/C.JR), SVA `BPU-A-020/A-025/A-033` и документация
   A-05/OI-09/RISK-05/TP-036.
2. Directed-тест `scr1/sim/tests/bpu/bpu_ras_fencei.S` (новый, 63-й BPU-тест):
   - **A)** `jal x1, callee_a` оставляет адрес возврата R1 на RAS; callee уходит не по `ret`,
     а прямым `j`; выполняется `fence.i`; затем `ret` с изменённым `ra` (цель ≠ stale R1).
     По stale-цели R1 размещён «poison»-код (выставляет `a0=0x51`, `s0=0xBAD`).
   - **B)** SMC меняет структуру call/return: callee патчит собственный `ret` в `jr a2`
     (`0x00060067`), выполняет `fence.i`, патченная инструкция уводит на `stage_b`, оставляя R1b
     на RAS; затем `ret` с изменённым `ra` (цель ≠ stale R1b). Poison для R1b — `a0=0x52`.
   Цель: (a) архитектурная корректность по L2 full-trap ISS compare + память; (b) зафиксировать,
   что stale-RAS предсказание было и что EXU его исправил (profile-счётчики, RPC-трасса);
   (c) убедиться, что архитектурно исполняется фактическая цель, а poison-адрес — нет.
3. Валидация: сборка 63 BPU-тестов, полный L2 63/63, выборочно 5 тестов, core UVM xsim на новом
   тесте, profile-сборка `-DSCR1_BP_PROFILE -DSCR1_BP_HEADPC`.

---

## 2. RTL-анализ: что происходит с RAS при `fence.i` и почему это безопасно

### 2.1 `fence.i` не трогает RAS

- `scr1_pipe_ifu.sv:1313`: `.ras_flush_i (1'b0)` — «never flush (EXU verifies the target)».
- `scr1_pipe_ras.sv:61-63`: единственный путь очистки — `ras_flush_i`; при `1'b0` стек только
  сдвигается push/pop. Следовательно, `fence.i` (и SMC) **не сбрасывает** RAS: записи, оставшиеся
  от вызовов/нестандартных переходов/неверного пути, сохраняются.
- `fence.i` в EXU: `exu2ifu_fencei_o = exu_queue_vd & exu_queue.fencei_req`
  (`scr1_pipe_exu.sv:938`), redirect на `inc_pc` (`scr1_pipe_exu.sv:806,813-817,829-833`) и flush
  BTB (`scr1_pipe_ifu.sv:1032`). RAS в этом redirect не участвует и не очищается.
- `ras_push`/`ras_pop` (`scr1_pipe_ifu.sv:1305-1306`) гейтируются `~exu2ifu_pc_new_req_i` и
  `bp_instr_consumed`; это защищает от update в такте redirect, но не откатывает уже сделанные
  спекулятивные/нестандартные update (A-05).

### 2.2 RAS — только подсказка для fetch; архитектурный PC от неё не зависит

- `ras_predict_vd = ras_is_return & ras_top_valid` (`scr1_pipe_ifu.sv:1303`).
- `bp_any_taken/target` (`:1327-1330`) использует `ras_top` только для возврата; при
  `bp_instr_consumed` и отсутствии EXU-redirect это даёт `bp_redirect_req` (`:1339-1340`) —
  **fetch redirect**, а не изменение архитектурного потока.
- Предсказание возврата едет рядом с инструкцией в EXU: `ifu2exu_bp_ras_vd_o/target_o`
  (`:1322-1323`) → `bp_ras_vd_ff/bp_ras_target_ff` (`scr1_pipe_exu.sv:436-437`).
- EXU сравнивает предсказанную цель с фактической:
  `ras_hit = exu_bp_ras_vd & (jb_new_pc == exu_bp_ras_target)` (`:874`).
- Для возврата `jb_taken = 1`, а `bp_dir_pred = 0`:
  - JALR имеет `sum2_op = SCR1_SUM2_OP_REG_IMM` (`scr1_pipe_idu.sv:365-374`), поэтому статическое
    зеркало `bp_taken` (`scr1_pipe_exu.sv:851-852`) для JALR/C.JR равно 0;
  - `bpred` (`scr1_pipe_bpred.sv:76-77,110`) не считает JALR/C.JR переходом и не выдаёт
    `bp_predict_taken` (только JAL/ветви/C.J/C.JAL), т.е. и динамический `bp_dir_pred = 0`.
  Тогда `bp_mispredict = (1 ^ 0) & ~ras_hit & ~ibtb_hit` (`:875`). Для возврата IBTB не
  предсказывает (`ibtb_is_ind` исключает return), `ibtb_hit = 0`. Значит **любое несовпадение
  stale RAS-цели с фактической целью возврата даёт `bp_mispredict = 1`**.
- `bp_mispredict` входит в `exu2ifu_pc_new_req_o` (`:829-842`), а `exu2ifu_pc_new_o` при
  `jb_taken` = `ialu_addr_res & SCR1_JUMP_MASK = jb_new_pc` (фактическая цель, `:806,820-825`).
  `pc_curr_next` при `pc_curr_transfer` использует именно `exu2ifu_pc_new_o` (`:789-790,813-826`),
  а не предсказание. Redirect EXU подавляет IFU-предсказание в том же такте и сбрасывает
  молодые инструкции (SVA A-017, A-018, A-021).
- Исключение для невалидной/нелегальной инструкции: если encoding только *похож* на return, но
  IDU помечает illegal, EXU всё равно возьмёт исключение и сделает redirect на trap vector;
  stale-fetch при этом уничтожается. Для легальных return/JALR/C.JR декоды IFU и IDU
  согласованы, `jb_taken = 1`.

### 2.3 Чем это отличается от D-02 (stale BTB)

D-02 (SMC + `fence.i` для прямых JAL/ветвей/RVC) — **архитектурный** дефект baseline, потому что
для прямых переходов EXU не сравнивает цель с BTB-предсказанием (нет target-compare; FV-016
limitation), и stale BTB-цель реально исполняется. Для RAS target-compare есть: `ras_hit`
сравнивает `jb_new_pc` с `exu_bp_ras_target` и снимает/поднимает `mispredict`. Поэтому stale RAS
остаётся только источником неверного предсказания, которое EXU исправляет.

### 2.4 Оговорка про `fence.i`

Сам по себе `fence.i` не создаёт новую stale-запись RAS: он лишь не очищает уже существующую
(от нестандартного выхода из callee, tail-jump, SMC, изменившего структуру call/return, или
спекулятивного update на неверном пути). Тест покрывает и «stale + fence.i» (A), и SMC,
меняющий `ret`→`jr` с `fence.i` (B).

---

## 3. Directed-тест `bpu_ras_fencei.S`

Файл: `scr1/sim/tests/bpu/bpu_ras_fencei.S` (`.option norvc`, RVI). Линковка стандартная
(`link.ld`), адреса ниже — из собранного ELF (`/tmp/ras_bpu/bpu_ras_fencei.elf`).

Сценарий (адреса сборки в `/tmp/ras_bpu`):

| Метка | Адрес | Назначение |
|---|---|---|
| `main` | `0x368` | `s0=0` (poison-маркер), `s1=0` (счётчик корректных возвратов) |
| `jal x1, callee_a` | `0x374` | push R1 = `after_call_a` (`0x378`) на RAS |
| `after_call_a` | `0x378` | **poison A**: `s0=0xBAD`, `a0=0x51`, `j done` |
| `callee_a` | `0x388` | `j stage_a` — не `ret`, поэтому R1 остаётся на RAS |
| `stage_a` | `0x38c` | `fence.i`; `la x1, real_ret_a` (`0x39c`); `ret` (`0x398`) |
| `real_ret_a` | `0x39c` | инкремент `s1`, проверка `s1==1` |
| `jal x1, smc_callee` | `0x3a8` | push R1b = `after_call_b` (`0x3ac`) на RAS |
| `after_call_b` | `0x3ac` | **poison B**: `s0=0xBAD`, `a0=0x52`, `j done` |
| `smc_callee` | `0x3bc` | `la a2, stage_b`; `sw` патча `0x00060067` (`jr a2`) в `patch_site` (`0x3dc`); `fence.i` |
| `patch_site` | `0x3dc` | изначально `ret`, после SMC+fence.i — `jr a2` |
| `stage_b` | `0x3e0` | `la x1, real_ret_b` (`0x3ec`); `ret` (`0x3e8`) |
| `real_ret_b` | `0x3ec` | инкремент `s1`, проверка `s1==2`, `s0==0`, `a0=0` |

Ключевые ожидания:
- В A: RAS top = `0x378` (stale). `ret` в `0x398` предсказывает `0x378`, фактическая цель
  `0x39c`; EXU должен сделать mispredict/redirect на `0x39c`. Если бы stale-цель исполнилась,
  `a0=0x51` и тест упал бы.
- В B: после `fence.i` должен исполниться патченный `0x3dc` = `jr a2` → `0x3e0`; RAS top =
  `0x3ac`. `ret` в `0x3e8` предсказывает `0x3ac`, фактическая цель `0x3ec`. Если бы SMC/fence.i
  не перечитал инструкцию, старый `ret` ушёл бы на `0x3ac` (`a0=0x52`).
- Позитивный контроль: `s1` доходит до 2; `s0==0`; `a0==0`; ловушек нет.

Замечание по отладке: первая версия теста ставила `patch_site` на адрес `0x3DA` (2 mod 4), и
`sw` в него давал store-misaligned trap — это дефект теста, не RTL; добавлены `.balign 4` перед
`smc_callee`/`patch_site`. Финальная версия проходит без ловушек.

---

## 4. Результаты

### 4.1 Сборка и регрессии

- `scr1/sim/build_bpu_tests.sh -o /tmp/ras_bpu` → **63 tests built** (62 baseline + `bpu_ras_fencei`),
  лог `/tmp/ras_build_tests.log`.
- `scr1/sim/bpu_l2/build_l2.sh -o /tmp/ras_l2` на HEAD `f4f4864` (RTL без изменений),
  лог `/tmp/ras_build_l2.log`.
- Полный L2: **63 passed, 0 failed**, лог `/tmp/ras_l2_full.log`.
- Выборочно `bpu_ras_fencei`, `bpu_fencei`, `bpu_wrong_path_ras`, `bpu_callret_kinds`,
  `bpu_smc_btb`: **5/5 PASS**, лог `/tmp/ras_l2_selected_final.log`.
- Новый тест (L2 full-trap compare): **87 инструкций, 0 trap, 0 mismatches; MEM PASS
  (262144 слова / 1 MiB идентичны)** — `/tmp/ras_l2_selected_final.log`, `/tmp/ras_l2_new.log`.

### 4.2 Core UVM (xsim 2023.2), новый тест

Сборка/прогон: `OUT=/tmp/ras_uvm_core scr1/tb/uvm/core/run.sh build` и
`run.sh run /tmp/ras_bpu/bpu_ras_fencei.hex`; лог `/tmp/ras_core_new.log`.

```
[TEST] PASS: 88 instructions
BP_PRED: 1147 cycles, 19295 checks, 0 mismatches (events: BHT=4 BTB=8 IBTB=3 RAS=5)
[L2] 88 instructions compared, 0 trap-tail records, 0 mismatches
UVM_WARNING : 0    UVM_ERROR : 0    UVM_FATAL : 0
BPU_SVA_SUMMARY CORE failures=0
BPU_SVA_DETAIL CORE ... A020[call=3 ret=2] ... A025[misp=4 ok=11 ras_hit=0 ibtb_hit=0]
                    ... A033[ras=3 ibtb=0 direct=13 nonctrl=75] ...
BPU_SVA_PERF CORE cycles=123 instret=88 branch_jump=15 mispredict=4
```

`A020[call=3 ret=2]`: 3 call-push (crt `call main`, `jal x1, callee_a`, `jal x1, smc_callee`),
2 return-pop (два `ret` после `fence.i`); патченный `ret` в `0x3dc` после SMC учтён не как
return (стал `jr a2`). `A025[misp=4 ok=11 ras_hit=0]`: 4 промаха, ни одного RAS-попадания —
возвраты после `fence.i` предсказывались по stale-вершине и промахивались. Все 15 SVA-групп
`fails=0`.

### 4.3 Profile-сборка: stale-RAS prediction/mispredict

Сборка `/tmp/ras_l2_prof`: та же RTL-база, TB-опции `-DSCR1_BP_PROFILE -DSCR1_BP_HEADPC`
(только наблюдение; файлы TB не менялись, сборка вне worktree). Запуск нового теста напрямую
(лог `/tmp/ras_prof_new.log`, `res.txt` = PASS):

```
BP_PROFILE cycles=123 instret=88 branches=15 mispred=4 fe_bubble=23
BP_PROFILE2 bp_redir=12 exu_redir=7 bub_bp=14 bub_exu=5 bub_other=4
BP_PROFILE3 btb_steer_commit=0 steer_misfetch=0
BP_PROFILE_IBTB hit=0
BP_MISPRED_SPLIT total=4 dir=1 indirect=1 ras_miss=2
```

`ras_miss=2` — ровно два возврата после `fence.i` (A и B) были предсказаны как RAS-возвраты с
валидной, но устаревшей вершиной, и промахнулись; EXU их исправил (`exu_redir=7`). Это прямое
доказательство, что (1) RAS на `fence.i` не сброшен, (2) stale-вершина реально использовалась,
(3) `mispredict` классифицирован как RAS-miss, а не подавлен.

RPC-трасса (`RPC <pc>`, только архитектурно retired):

- 88 записей; адреса poison `0x378` и `0x3ac` **отсутствуют** (`poison_retired_count=0`);
- A: `0x38c fence.i` → `0x390` → `0x394` → `0x398 ret` → **`0x39c real_ret_a`**;
- B: `0x3d8 fence.i` → `0x3dc` (патченный `jr a2`) → `0x3e0 stage_b` → `0x3e4` → `0x3e8 ret` →
  **`0x3ec real_ret_b`** → `0x3f0..0x400` → `0x408 done` → `0xf4 SIM_EXIT`.

То есть после stale-RAS fetch/redirect DUT не исполняет stale-цель и приходит в фактическую цель;
архитектурный поток совпадает с ISS.

---

## 5. Вывод

1. **RAS не сбрасывается на `fence.i`** (`ras_flush_i=0`) — подтверждено RTL и profile-счётчиком
   `ras_miss=2` в сценарии, где возвраты после `fence.i` имеют заведомо неверную stale-вершину.
2. **Архитектурной ошибки нет.** Stale RAS-цель влияет только на предсказание fetch; EXU
   сравнивает её с фактической целью (`ras_hit`, `bp_mispredict`) и при несовпадении делает
   redirect на `jb_new_pc`. Тест: L2 87 инстр./0 mismatches, память идентична; core UVM
   88 инстр./0 mismatches, 19295 проверок предиктора/0 mismatches, SVA failures=0; poison-код
   не исполняется. Это **проверенное ограничение / mispredict-only**, а не дефект (в отличие от
   D-02 stale BTB, где target-compare для прямых переходов отсутствует).
3. Наблюдаемая цена: два возврата после `fence.i` дали `ras_miss=2` (промах предсказания и
   пузырь), архитектурный результат корректен. Для сравнения: total mispredict=4
   (dir=1, indirect=1, ras=2).

---

## 6. Рекомендация owner

- **RTL для корректности менять не нужно.** `ras_flush=0` не является архитектурным дефектом;
  формулировку A-05/OI-09/RISK-05 стоит дополнить явным «проверено на `fence.i`/SMC» и
  результатом теста (см. §7).
- **Flush RAS на `fence.i` как «clean-state improvement» — не обязателен и неоднозначен по
  производительности** (см. §8). Если делать улучшение — то в рамках OI-09 (snapshot/restore
  или flush/restore на EXU redirect), с обновлением UVM-модели и ре-базлайном покрытия.
- Новый тест `bpu_ras_fencei.S` рекомендуется включить в BPU-набор (63-й тест); он не требует
  RTL-изменений и проверяет именно `fence.i` + SMC + stale RAS.

---

## 7. Предлагаемые формулировки

**A-05 (дополнить):**
> Вход сброса RAS в интеграции заведён в 0 (`ras_flush=0`); спекулятивные push/pop и записи от
> нестандартных/SMC-изменённых переходов не откатываются, `fence.i` RAS не очищает. Проверено
> directed-тестом `bpu_ras_fencei` (stale-возврат после `fence.i`; SMC-патч `ret`→`jr` + `fence.i`):
> устаревшая вершина RAS используется как предсказанная цель, но EXU сравнивает её с фактической
> (`ras_hit=0` → `bp_mispredict`) и выполняет redirect на архитектурную цель. Архитектурный поток
> совпадает с ISS (L2 87 инстр., 0 mismatches, память идентична; core UVM 88 инстр., 0 mismatches,
> SVA 0 failures; profile `ras_miss=2`). Архитектурной ошибки нет; эффект — только промах
> предсказания возврата. Перекрытие только по качеству предсказания — OI-09.

**OI-09 (уточнить):**
> Кандидат на будущий релиз: snapshot/restore (или flush/restore) RAS на EXU redirect / `fence.i`
> для качества предсказания возвратов. На корректность не влияет: stale RAS всегда исправляется
> EXU target-compare (`ras_hit`). Blanket flush на `fence.i` может ухудшить предсказание валидных
> возвратов в вызовах, пересекающих `fence.i`; при реализации требуется обновление UVM-модели RAS
> и ре-базлайн покрытия (A-05, BPU-A-020).

**RISK-05:** без изменения статуса (принятое ограничение); добавить ссылку на `bpu_ras_fencei`
как evidence «архитектурная корректность при stale RAS после `fence.i` достигнута, влияет только
на качество».

---

## 8. Proposal: `ras_flush` на `fence.i` (не применён)

Однострочный вариант:

```diff
-    .ras_flush_i (1'b0                 ),   // never flush (EXU verifies the target)
+    .ras_flush_i (exu2ifu_fencei_i     ),   // invalidate RAS on FENCE.I
```

Экспериментальная проверка (RTL в worktree **не** менялся: копия `scr1/{src,sim,tb}` в
`/tmp/ras_prop`, однострочный патч только в копии; собрана profile-сборка `/tmp/ras_l2_prop` с
`-DSCR1_BP_PROFILE -DSCR1_BP_HEADPC`):

- новый тест: `PASS`; L2-поток прежний (RPC: poison-адреса не исполняются, те же 88 retired);
  `BP_MISPRED_SPLIT total=4 dir=1 indirect=3 ras_miss=0` (было `indirect=1 ras_miss=2`);
  `bp_redir=10` (было 12), `exu_redir=7` (без изменений), `fe_bubble=21` (было 23) — в этом
  тесте flush убрал лишний спекулятивный fetch на неверную stale-цель, поэтому пузырей даже на
  2 меньше; архитектурный результат тот же.
- полный L2 на proposal-сборке: **63 passed, 0 failed** (`/tmp/ras_l2_prop_full.log`).
- логи: `/tmp/ras_prop_new.log`, `/tmp/ras_l2_prop_full.log`.

Вывод по proposal: на нашем stale-сценарии `ras_miss` 2→0, но оба возврата становятся
`indirect`-mispredict (`exu_bp_ras_vd=0`); `total` остаётся 4. Это меняет классификацию/место
пузыря, а не убирает промах. Более того, в обычном коде с `fence.i` внутри цепочки вызовов
(валидная вершина RAS) blanket flush уничтожит корректные записи и может **увеличить** число
промахов возвратов. Поэтому:
- как fix корректности — не нужен;
- как performance/clean-state — сомнителен без данных; предпочтителен OI-09 snapshot/restore
  (сохранять валидный контекст) либо flush только при доказанной выгоде;
- при применении обязательны обновление UVM-модели RAS (сейчас модель не знает о flush и
  сравнивает `ras_top`/`ras_pop` по push/pop), прогон core UVM (в этом эксперименте не
  выполнялся) и проверка A-020/SVA + пере-базлайн покрытия (новый flush-путь RAS).

---

## 9. Ограничения / что не проверялось

- Проверялась дефолтная all-on BPU-конфигурация `SCR1_CFG_RV32IMC_MAX` (как в L2/core);
  config-matrix (CFG-01..13, RAS8, off-конфиги), X4/X-injection и code coverage в этом прогоне
  **не** перезапускались (RTL не менялся; новый тест — directed, без изменения RTL).
- Proposal-вариант `ras_flush=(exu2ifu_fencei_i)` проверен только на L2 (63/63) и profile нового
  теста в копии `/tmp/ras_prop`; core UVM (BP_PRED-модель RAS), SVA A-020 и покрытие для него
  не перепроверялись, в worktree он не применён.
- Полный core UVM регресс (baseline 77/77) не перезапускался — прогнан только новый тест;
  полный L2 63/63 прогнан.
- imem/dmem wait-state sweeps не перезапускались (RTL не менялся, baseline 372/372 ранее).
- Formal (bounded/unbounded, FV-*) не перезапускался; вывод основан на RTL-анализе + симуляции.
- Не проверялся отдельно случай, когда stale RAS-цель указывает на несуществующую/недоступную
  память и генерирует fetch error на неверном пути (механизм: ошибка привязана к инструкции и
  уничтожается redirect; экспериментально не покрыто).
- Не проверялся отдельно wrong-path push/pop RAS после mispredicted taken ветви (A-05); это
  соседний сценарий, уже покрытый `bpu_wrong_path_ras`; наш тест покрывает stale-запись от
  нестандартного/SMC-изменённого потока + `fence.i`.
- RTL `scr1/src/**` не изменялся; `proposals/ras_fencei_test.patch` содержит только новый тест.

---

## 10. Файлы и воспроизведение

Изменения в worktree (не закоммичены):
- новый: `scr1/sim/tests/bpu/bpu_ras_fencei.S`
- `proposals/ras_fencei_test.patch` — diff от `f4f4864` (только этот файл; apply-check на чистом индексе `f4f4864`
  выполнен).
- `proposals/RAS_CHECK.md` — этот отчёт (в `proposals/ras_fencei_test.patch` не включён).

Команды (PATH: verilator-install, xpack riscv-none-elf, `~/.local/bin`):
```
scr1/sim/build_bpu_tests.sh -o /tmp/ras_bpu
scr1/sim/bpu_l2/build_l2.sh -o /tmp/ras_l2
scr1/sim/bpu_l2/run_l2.sh -b /tmp/ras_l2 -t /tmp/ras_bpu
scr1/sim/bpu_l2/run_l2.sh -b /tmp/ras_l2 -t /tmp/ras_bpu -n bpu_ras_fencei
# profile-вариант: та же сборка с -DSCR1_BP_PROFILE -DSCR1_BP_HEADPC -> /tmp/ras_l2_prof
OUT=/tmp/ras_uvm_core scr1/tb/uvm/core/run.sh build
OUT=/tmp/ras_uvm_core scr1/tb/uvm/core/run.sh run /tmp/ras_bpu/bpu_ras_fencei.hex
```

Логи:
- `/tmp/ras_build_tests.log` — сборка 63 тестов
- `/tmp/ras_build_l2.log` — сборка L2
- `/tmp/ras_l2_selected_final.log` — 5 выбранных тестов (включая новый)
- `/tmp/ras_l2_full.log` — полный L2 63/63
- `/tmp/ras_l2_new.log` — новый тест (L2)
- `/tmp/ras_prof_new.log` — profile + RPC трасса нового теста
- `/tmp/ras_prop_new.log`, `/tmp/ras_l2_prop_full.log` — proposal-вариант (flush на fence.i, копия RTL в /tmp)
- `/tmp/ras_uvm_build.log`, `/tmp/ras_core_new.log` — core UVM xsim сборка/прогон
