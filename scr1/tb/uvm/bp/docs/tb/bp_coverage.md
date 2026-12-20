# bp_coverage — функциональное покрытие предсказателя (core harness)

[Обзор окружения](../environment.md) · [Харнесс предсказателя](./bp_pred_harness.md) ·
[Скрипты](./scripts.md) · [План §5 и Appendix B](../../../../../bpd_docs/verification_plan.md) ·
[Модель покрытия](../../bp_cov_pkg.sv) · [Монитор](../../bp_pred_pkg.sv)

Целевая модель функционального покрытия плана Rev. 1.1 (§5.1–5.2, Appendix B) реализована
для **core predictor harness** (CO-01): 13 covergroup'ов `cg_pred_fetch` (CG-01) …
`cg_ibtb` (CG-13), 84 coverpoint'а, 39 cross'ов. Модель определена в
[`bp_cov_pkg.sv`](../../bp_cov_pkg.sv) (класс `bp_pred_cov`), сэмплируется из
[`bp_pred_monitor`](../../bp_pred_pkg.sv) на negedge — по значениям, которые DUT
выставляет к ближайшему posedge, пока RM-01 ещё хранит pre-edge состояние. Каждый
`sample()` квалифицирован реальным событием (fetch handshake, потребление головы,
retire управляющего перехода, steer issue/outcome, redirect, RAS-событие, reset,
trap/stall, IBTB query/training); холостые такты не сэмплируются.

L1-окружение (`bp_pkg.sv`) сохраняет свой скелет `cg_bp_ops`; по CO-01 это не второй
сэмплер полной модели, а unit-проверка листовых блоков.

## Интеграция и запуск

- Сборка: [`core/run.sh`](../../../core/run.sh) компилирует `bp_cov_pkg.sv` после
  `pred_if.sv`; монитор импортирует `bp_cov_pkg` и вызывает `cov.sample_cycle(vif, m)`
  на каждом negedge до обновления RM-01.
- В `report_phase` монитор печатает:
  - `BPU_COV_CG id=CG-xx name=... coverpoints=N crosses=N bins=<covered>/<total> cov=...% samples=N`
    для каждого из 13 CG (`cov` — `get_inst_coverage()` xsim; `bins` — оценка по
    coverpoint/cross `get_inst_coverage()` × известное число бинов);
  - `BPU_COV_SUMMARY covergroups=13 coverpoints=84 crosses=39 reachable_bins=962
    covered_bins=... avg_cg_cov=...% cycles=... instret=... mispred=...`;
  - `BPU_COV_NOTE` — отличия числа бинов от Appendix B.
- `+BPU_COV_VERBOSE` (передаётся как `BPU_COV_VERBOSE` в `run.sh run`) печатает
  `BPU_COV_CP cg=... cp=/cross=... bins=... cov=...%` для всех 84 coverpoint'ов и 39
  cross'ов.
- `+BPU_WORKLOAD=<loops|pattern|callret|sort|mix|lfsr|stress|coremark|embench|isa>`
  задаёт workload для CG-10 (по умолчанию `isa`); `+BPU_BASE_CYCLES=<n>` задаёт базу
  для `cp_delta_cycles` (без него бины delta не набираются).
- `run.sh` по-прежнему возвращает ошибку при `UVM_ERROR/UVM_FATAL` и при
  `BPU_SVA_SUMMARY ... failures!=0`; commit-check не изменён.

```bash
OUT=/tmp/uvm_cov ./scr1/tb/uvm/core/run.sh build
OUT=/tmp/uvm_cov ./scr1/tb/uvm/core/run.sh run <abs>/bpu_safe.hex PRELOAD BPU_COV_VERBOSE
```

Новые observation-only пробы в [`pred_if.sv`](../../pred_if.sv) (назначены в
[`core/tb_top.sv`](../../../core/tb_top.sv), DUT не управляется):
`fetch_instr`/`fetch_instr_next` (слова образа программы по адресу текущего fetch-слова
из TB-модели памяти — для классификации перехода и сборки RVI, пересекающего границу
слова), `exu_rd_addr`/`exu_rs1_addr`, `exu_take_exc`/`exu_take_irq`/`exu_mret`/
`exu_fencei`, `exu_exc_code`, `exu_trap_val`, `imem_wait`, `dmem_wait`. Существующие
поля `pred_if` не удалялись и не переименовывались.

## Модель: CG → coverpoint/cross → событие → источник

Bins: «Appendix B» — число бинов по плану; «реализовано» — с учётом отклонений ниже.
Cross-имена в Appendix B не заданы, в коде использованы `x_*`.

| CG | Covergroup | CP / X | Bins Appendix B | Bins реализовано | Событие выборки | Источник значений | Статус |
|---|---|---|---|---|---|---|---|
| 01 | `cg_pred_fetch` | 7 / 4 | 68 | 68 | `handshake & fsm_fetch & !pc_new_req_i2` (каждое принятое fetch-слово без одновременного redirect) | `fetch_pc`, `fetch_instr*`, `entered_high`, `btb_hit/safe/is_cond/rvclo`, `bht_valid2/taken2`, `btb_steer_req`, `btb_straddle_arm`; класс — декодер `ctrl9`/`fetch_decode` | реализовано |
| 02 | `cg_head_predict` | 6 / 4 | 89 | 92 | `head_consumed` для управляющего перехода (класс ≠ non_ctrl) | `head_pc/instr/rvc`, `bp_any_taken`, `bht_valid`, `ras_predict_vd`, `ibtb_predict_vd`, `q_steered*_head`, `bp_steer_commit/misfetch`, `bp_redirect_req`; `classify` RM-01 | реализовано; `cp_head_src` +bin `ibtb` (+cross +2) |
| 03 | `cg_resolve_train` | 8 / 5 | 179 | 181 | `instret & (exu_branch_req \| exu_jump_req)` (retired control transfer) | `exu_pc`, `exu_branch/jump_req/sum2_op/instr_rvc`, `exu_rd/rs1_addr`, `jb_taken/new_pc`, `exu_bp_predicted_taken/ras_vd/ras_target/ibtb_vd`, `mispredict`, `btb_upd_vd`; pre-state BHT/BTB из RM-01 (`m.bht_*`, `m.btb_*`) | реализовано; `cp_bht_next` +2 перехода |
| 04 | `cg_steer` | 9 / 5 | 74 | 74 | (a) fetch decision (`handshake & fsm_fetch & !pc_new_req_i2`): issued/class/safe/rvc/pc1/occ/entered_high; (b) steer issue (`btb_steer_req \| btb_straddle_arm`); (c) outcome (`head_consumed & (bp_steer_commit \| bp_steer_misfetch)`); (d) abort — pending steer сброшен `pc_new_req_i2`; (e) `imem_wait` | `btb_hit/safe/rvclo/straddle_steerable`, `bp_rvclo_pos`, `bp_straddle_pos`, `q_steered*_head`, `head_pc/rvc`, `entered_high`, `q_ocpd_h`, `pc_new_req_i2` | реализовано; outcome/abort — через очередь pending steers |
| 05 | `cg_ras` | 8 / 3 | 100 | 100 | `head_consumed` (событие push/pop/none) + повторная выборка `wrong_path_update=yes`, когда pending RAS-обновление сброшено `exu_redirect` до retire | `ras_push/pop`, `head_instr/rvc/pc`, `head_consumed`, `exu_redirect`; глубина — `m.ras_valid`; kind — декодер `call_kind`/`ret_kind`; overflow/underflow — по глубине RM-01 | реализовано; `push_and_pop` в интеграции недостижим (call/return взаимоисключающи) |
| 06 | `cg_redirect` | 7 / 4 | 122 | 122 | `exu_redirect` или «сырое» условие head-redirect (`head_consumed & ((bp_any_taken & ~bp_steer_commit) \| bp_steer_misfetch)`) — включая случай, подавленный EXU | `exu_redirect`, `exu_exc_req/take_exc/take_irq/mret/fencei`, `exu_pc/branch/jump/sum2/rvc/rd/rs1`, `exu_bp_ras_vd/ibtb_vd`, `mispredict`, `bp_any_taken`, `bp_steer_commit/misfetch`, `head_pc`, `pc_new_i2`, `q_ocpd_h`; `in_trap` — флаг по trap/mret | реализовано; `exu_and_bpu` — по независимому raw-условию (DUT гасит `bp_redirect_req` при `exu_redirect`) |
| 07 | `cg_alias` | 5 / 2 | 40 | 40 | каждый retired control transfer (`instret & (branch \| jump)`) | TB-таблица наблюдаемых PC переходов: число различных сайтов на тот же BTB/BHT индекс и в том же слове; `btb_read(pc)` RM-01 до обновления (hit/miss по тегу); `addr_dist` — минимальное расстояние до другого сайта | реализовано (приближение: сайты — retired-переходы; hit/miss по тегу — на retire, не на fetch) |
| 08 | `cg_ifu_if` | 7 / 3 | 39 | 39 | `head_consumed`, `imem_resp_vd`, `imem_wait`, `dmem_wait`, либо `q_flush_req` (событийная выборка, не каждый такт) | `q_ocpd_h` (слова = ceil/2), `fsm_fetch`, `handshake`, `imem_resp_vd`, `imem_wait`, `dmem_wait`, `entered_high`, `head_rvc/pc`, `q_flush_req`; `flush_while_full` = flush при `q_ocpd_h>=8` | реализовано; `imem_wait` — реальный backpressure (`ifu2imem_req & ~imem_ack`); штатная латентность не считается (см. ограничения) |
| 09 | `cg_config` | 9 / 3 | 34 | 34 | один раз при создании модели (конфигурация сборки) | `ifdef` `SCR1_BPRED_EN/BP_DYNAMIC/BP_RAS_EN/BP_BTB/BP_IBTB`; размеры из `bp_cfg` (заполняется из `SCR1_*` в `tb_top`) | реализовано; один билд = одна точка конфигурации |
| 10 | `cg_perf` | 4 / 2 | 136 | 136 | один раз в `report_phase` (конец прогона) | `+BPU_WORKLOAD` (default `isa`), MPKI = 1000×mispredict/instret, IPC = instret/cycles; delta — при `+BPU_BASE_CYCLES` | реализовано частично: один прогон = один workload; delta без базы не набирается |
| 11 | `cg_reset_init` | 4 / 2 | 25 | 25 | снятие reset (`rst_n` 0→1); `after=x_free` — второй сэмпл того же события при известных выходах | pre-state по RM-01 до reset; `model_clean()`; X-free по валидным выходам и control-контексту (`btb_hit`, `bht_valid`, `ras_valid`, `ibtb_hit`, `bp_any_taken`, `bp_redirect_req`, …) | реализовано; POR/early/warm/mid/clean покрыты (`bpu_reset_*`); `late` (reset после завершения программы) закрыт `+LATE_RESET_AT_END` (`bpu_late_trained/steered`); `late×clean` — proposed waiver; 20/20 при waiver |
| 12 | `cg_err_neg` | 4 / 0 | 13 | 13 | trap (`exu_exc_req/take_exc/take_irq & exu_redirect`), `fence.i` (`exu_fencei & exu_redirect`), stall-события (`imem_wait`/`dmem_wait`) | `exu_exc_code` (11 ecall, 3 breakpoint, 2 illegal), `exu_trap_val`, инструкция по PC из истории `head_consumed` (класс illegal); `exu_fencei`; `imem_wait`, `dmem_wait` | реализовано; `ebreak`/illegal/misaligned/`fence.i` покрыты directed; `imem_stall`/`both` закрыты I-side wait спецпрогонами (`bpu_ras_imemwait`/`imem_dmemwait`); CG-12 13/13 |
| 13 | `cg_ibtb` | 6 / 2 | 38 | 38 | query: `head_consumed` управляющего перехода (IBTB опрашивается на голове); training: `instret & ibtb_upd_vd` | `head_instr`/`head_pc` (`ibtb_class_head`), `ibtb_hit`, `ras_predict_vd`, `ibtb_predict_vd`, `bp_any_taken`; история целей по PC (`ibtb_upd_pc/target`), alias по IBTB-индексу (`m.ibtb_idx`), `ibtb_read` RM-01 до обновления | реализовано; `target_var` — по различным разрешённым целям из training-событий |
| **Итого** | **13** | **84 / 39** | **≈957** | **962** | | | **13/13 CG, 84/84 CP, 39/39 cross** |

### Отличия от Appendix B

1. **CG-02 `cp_head_src`**: добавлен бин `ibtb` (6 бинов вместо 5), cross
   `cp_head_src × cp_head_dir` — 12 вместо 10. Причина: Appendix B не содержит источника
   IBTB, хотя §2.4/ F-027 делают IBTB источником head-предсказания для non-return
   indirect. `btb_cond` трактуется как conditional-переход, предсказанный taken при
   активном BTB-steer флаге слова (`q_steered*_head`); `bht` — trained conditional без
   активного steer; `btf_static` — прямые jump'ы и untrained fallback; `ras` — возврат с
   валидным RAS; `none` — непресказанный возврат/indirect. Если требуется строго 5 бинов
   Appendix B, `ibtb` можно свести в `btb_cond` одной строкой в `bp_cov_pkg.sv`.
2. **CG-03 `cp_bht_next`**: добавлены достижимые переходы `inc_00_01` (`00`+taken→`01`)
   и `dec_11_10` (`11`+not-taken→`10`), итого 10 бинов вместо 8. Оба перехода следуют из
   контракта насыщающегося счётчика (§2.4 п.10) и реально наблюдаются (`bpu_rand1`: 8/10).
3. **CG-03 `cp_class`**: разбиение на 10 непересекающихся классов: `call` = RVI ABI-вызов
   (`jal`/`jalr` с rd x1/x5), `ret` = RVI `jalr` с rs1 x1/x5 и rd не link; сжатые
   вызовы/возвраты остаются в `cjal`/`cjalr`/`cjr`; остальные RVI `jal`/`jalr` — в
   `jal`/`jalr`. В Appendix B разбиение не оговорено; выбран вариант, при котором все 10
   бинов достижимы.
4. **CG-03 `cp_mispred.target`**: реализован (mispredict при совпадении направления у
   direct-перехода), но в этом RTL недостижим: цель BTFN = PC+imm всегда совпадает с
   фактической; для RAS/IBTB ошибка цели классифицируется как `return`/`indirect`.
   Кандидат на waiver после подтверждения формальным/кодовым аргументом.
5. **CG-06 `exu_and_bpu`**: в RTL `bp_redirect_req` комбинационно гасится при
   `exu_redirect`; чтобы бины приоритета были осмысленными, `bpu_raw` вычисляется как
   независимое условие head-redirect (по наблюдаемым `bp_any_taken`, `bp_steer_commit`,
   `bp_steer_misfetch`), и `exu_and_bpu` фиксирует одновременное намерение BPU и EXU
   (в `bpu_alias_loop` достигнуты все 3 приоритета). При этом SVA BPU-A-017 проверяет
   подавление фактического `bp_redirect_req`.
6. **CG-01 `cp_steer × cp_dir_pred.not_taken`** структурно недостижим: ранний steer
   разрешён только при `dir_ok` (jump или BHT trained&taken), т.е. steer ⇒ dir_pred=taken.
   Аналогично `rvc_low` достижим только `rvc=1, pc1=0`, `rvi_unaligned` — только
   `rvc=0, pc1=1`, `safe` — `rvi/pc1=0` или `rvc/pc1=1`; остальные комбинации cross
   `cp_rvc × cp_pc1 × cp_steer_class` — кандидаты на waiver.
7. **CG-05 `push_and_pop`**: в интеграции call и return — взаимоисключающие классы
   инструкций, поэтому одновременный push+pop на одном такте недостижим (в L1 RAS-блоке
   он достижим и покрыт отдельно). Кандидат на waiver для core-уровня.
8. **CG-07 `cp_addr_dist`**: не определён при единственном сайте (нет второго сайта) —
   сэмпл не попадает ни в один бин; при наличии второго сайта — минимальное |PC−PC'| по
   сайтам с тем же BTB-индексом. `cp_btb_hit_miss_by_tag` берётся из `btb_read(pc)` RM-01
   на retire до обновления (первый taken — `miss_tag`, повторный — `hit_tag`).
9. **CG-11 `x_free`**: BTB-массивы `safe/is_cond/rvclo/target` в RTL намеренно не
   сбрасываются (валидность сбрасывается отдельно), поэтому X-free проверяется на
   валидных выходах и control-контексте, а не на всех полях BTB. Это ограничение RTL/модели,
   не маскирование: X на `btb_hit`/`bht_valid`/`ras_valid`/`ibtb_hit`/`bp_any_taken`
   приведёт к отсутствию попадания `x_free`.
10. **CG-12 `cp_illegal_class`**: приближение — `raw_zero`/`raw_all1` по точным битам
    инструкции; `illegal_funct3` = известный major opcode/RVC-квадрант с нелегальным
    funct3/funct7; `illegal_opcode` = неизвестный opcode/квадрант. Инструкция ловится
    по PC из истории `head_consumed` (сырых битов инструкции в EXU нет).
11. **CG-04/08/12 stall (исправлено по reviewer-4, I-side wait fix `1d5d84d`):** `imem_wait` =
    реальный backpressure `ifu2imem_req_o & ~imem2ifu_req_ack_i`; `dmem_wait` =
    `pipe2dmem_req_o & ~dmem_hready`. Wait-state включаются `+DMEM_STALL=<hex>` и
    `+IMEM_STALL=<hex>` (`bpu_ras_dmemwait`, `bpu_ras_imemwait`, `bpu_ras_imem_dmemwait`;
    I-side работает после TB `imem_hready` fix в `tb/uvm/core/scr1_memory_tb_ahb.sv` — раньше
    `imem_hready` оставался 1 в DATA при `ack=0`, мастер читал X/битую выборку, отсюда дедлок
    xsim и порча fetch в Verilator; исторически L2 imem sweep 6×48 = 288/288 PASS; текущий 6×58 = **345/348** (57/58 тестов × 6 = 342/342; `bpu_overlap_rvi` 3/6 — D-01/OI-11, см. §сводка и report §5.1; cycle-6 и C31 тесты проходят все 6 паттернов)). Закрыты:
    `cp_stall.imem_wait`, `imem_wait×no`, `cp_stall.imem`, `imem×no`, `imem_stall`, `both`
    (CG-12 13/13); CG-04 score 93.01. Остаются remaining: `imem_wait×yes` (модель форсит
    `f4_issued=0` при stall-сэмпле) и `imem×yes` в `x_stall_flush`; `dmem×yes` — proposed
    waiver. «Латентность» stall не засчитывается.
12. **CG-10**: одна точка на прогон; `cp_delta_cycles` требует `+BPU_BASE_CYCLES`.
    В default добавлены 6 on-бенчмарков (реальные base из `performance.md` §4) + 3 isa-base
    plain-прогона; `-a` добавляет `wl_stress` (`TEST_TIMEOUT_NS=4000000`). BPU-off baseline:
    off-only **25/136**; union с default 67 on + 8 off = **57/136**; union с `-a` 68 on + 8 off =
    **59/136** (S3 integrated, 71 covdbs, базовая линия до циклов 4–5; отдельный merge, не
    смешивается с all-on default). CoreMark/Embench (P06/P07) — out-of-scope; per-workload cross
    (51) требуют другого CFG/P09-sweep.

**D-01/OI-11 note:** покрытие/covdb **707/962** и **72 прогона** относятся к default I-side (без wait); `bpu_overlap_rvi` легален и закрывает CG-03/CG-04 бины, но под I-side wait-state (imem **345/348**; `bpu_overlap_rvi` 3/6 FAIL) проявляется подтверждённый дефект baseline RTL D-01/OI-11 (safe-class BTB steer при `entered_high=1`; см. `verification_report.md` §5.1). Cycle-6 (`bpu_straddle_pair`, `bpu_misfetch_q4`) и C31 (`bpu_irq_soft/ext/timer`) тесты проходят все 6 I-side паттернов (включая `55555555`/`AAAAAAAA`/`00000000`) — D-01 затрагивает только `bpu_overlap_rvi`. На I-side wait CG-03 closure не распространяется; RTL не исправлялся — design-owner fix/decision.

## Merged-покрытие (M6): команды, baseline и итог

Скрипт [`core/run_cov.sh`](../../../core/run_cov.sh) собирает core, гоняет набор тестов,
сохраняет `xsim.covdb`/логи каждого прогона, мержит через `xcrg` и печатает:
- `Coverage Score` xcrg — **среднее по CP/cross** (не доля бинов);
- таблицу по CG **по бинам**: `covered/total`, `bin%`, `score%` — из `Expected/Covered`
  в таблицах CP/cross отчёта `xcrg_func_cov_report.txt` (сохраняется в
  `$WORK/report/cov_summary.txt`).

Использование:
```bash
# полный набор по умолчанию: все bpu_tests/*.hex КРОМЕ bpu_stress (он не влезает
# в 500 us core-UVM таймаут; stress проверяется в L2), включая bpu_misfetch и
# специальные прогоны (dmem wait-state, mid-run reset, misaligned +SB_ALLOW_DUT_TRAP)
OUT=scr1/build/uvm_cov ./scr1/tb/uvm/core/run_cov.sh
# включить stress (ожидаем FAIL по таймауту): -a / --all или STRESS=1
OUT=scr1/build/uvm_cov ./scr1/tb/uvm/core/run_cov.sh -a
# подмножество / пропуски / свои прогоны с plusargs
./scr1/tb/uvm/core/run_cov.sh -n "bpu_callret_kinds bpu_alias_deep" --no-build
SKIP_TESTS="bpu_rand1 bpu_rand2" ./scr1/tb/uvm/core/run_cov.sh
COV_EXTRA_RUNS="myrun=bpu_safe:DMEM_STALL=1,BPU_COV_VERBOSE" ./scr1/tb/uvm/core/run_cov.sh -n "myrun"
```
`tests.list` в `$WORK` фиксирует фактические `label test plusargs`; логи —
`$WORK/logs/<label>.log`, merged DB — `$WORK/merged/xsim.covdb/merged`, отчёт —
`$WORK/report/xcrg_func_cov_report.txt`. В default-наборе **72 записи = 54 обычных + 18
специальных**. **54 обычных** = 51 прогон без плюсаргов + 3 plain-прогона с
`+BPU_BASE_CYCLES` (`bpu_rvc_loop`, `bpu_alias_loop`, `bpu_misfetch`; plain-прогон
заменяется тем же с base, без роста числа записей). **18 специальных** = 9 дополнительных
к plain (`bpu_ras_dmemwait` с `DMEM_STALL=1`, `bpu_ras_imemwait` с `IMEM_STALL=55555555`,
`bpu_ras_imem_dmemwait` с `IMEM_STALL=55555555,DMEM_STALL=1`, `bpu_reset_trained_mid`,
`bpu_reset_steered_mid`, `bpu_reset_early`, `bpu_reset_midclean`, `bpu_late_trained=
bpu_fencei:LATE_RESET_AT_END`, `bpu_late_steered=bpu_safe:LATE_RESET_AT_END`) + 3
special-only misaligned (`bpu_trap_misalign_t2/other`, `bpu_trap_store_misalign` с
`+SB_ALLOW_DUT_TRAP`) + 6 on-бенчмарков (`wl_loops`, `wl_pattern`, `wl_callret`, `wl_sort`,
`wl_lfsr`, `wl_mix` с `+BPU_WORKLOAD`/`+BPU_BASE_CYCLES`; образы из `PERF_TESTS_DIR`).
Это **63 уникальных hex**: 57 BPU-тестов (58 минус `bpu_stress`) + 6 benchmark-образов;
`bpu_stress` — только с `-a` (тогда **73 записи = 54 обычных + 19 специальных, 64 hex**; в
C31-цикле baseline `-a` не перезапускался — ожидаемо, CG-10 44/136; full package `-a`:
78/78, 710/962, score 86.0599, CG-10 44/136, remaining 114, adjusted 86.17%). Чистый `bpu_safe` и `bpu_ras` входят в обычный набор
(`PLAIN_ALSO`), special-прогоны добавлены поверх; special-only остаются misaligned
negative-тесты с `+SB_ALLOW_DUT_TRAP`. Исторически 67 записей = 49 обычных + 18
специальных (46 без плюсаргов + 3 isa-base), 58 уникальных hex.

### Baseline → итог (merged, 962 бина)

Baseline — исторический 26-тестовый набор без `bpu_stress`/`bpu_misfetch` (до A-016; отчёт `/tmp/cov_all`):
**533/962 = 55.41% бинов**, xcrg `Coverage Score` 65.28. Итог после directed-тестов,
`bpu_misfetch`, directed-циклов, хуков + I-side wait + циклов 4/5/6 + C31 IRQ (**72 прогона**: 54 обычных
+ 18 специальных, **63 уникальных hex**): **707/962 = 73.49% бинов**,
`Coverage Score` **85.8847** (≈85.885). Все 72 прогона: `UVM_ERROR=0`, `UVM_FATAL=0`,
`BPU_SVA_SUMMARY CORE failures=0`, `sb_l2 0 mismatches`. 7 тестов цикла 2 и late-reset
hook — `0e6c52c`; I-side wait TB fix и 2 спецпрогона — `1d5d84d`; 4 теста цикла 4
(`bpu_redirect_occ`, `bpu_trap_q0`, `bpu_trap_q4`, `bpu_misfetch_occ`) — цикл 4;
цикл 5: model fix `f2_high`, `bpu_overlap_rvi`, 6 benchmark-прогонов,
`PERF_TESTS_DIR`/`BENCH_RUNS` в `run_cov.sh`; цикл 6: `bpu_straddle_pair`,
`bpu_misfetch_q4`; C31: `bpu_irq_soft/ext/timer` (+3 теста, +0 бинов; 58 тестов, 72 прогона,
63 уникальных hex). 72-прогон выполнен на C31-baseline (data commit `6382ef0`,
HEAD `89154fe` + `c31.patch`; RTL identical `bpd@8b25359`; лог `/tmp/c31int_cov.log`).

| CG | Baseline covered/total (bin%) | Итог covered/total (bin%) | Score baseline → итог | Waived | Reachable | Remaining | Adjusted covered/reachable |
|---|---|---|---|---|---|---|---|
| 01 `cg_pred_fetch` | 59/68 (86.8%) | 63/68 (92.6%) | 91.87 → 94.39 | 5 | 63 | 0 | **63/63 = 100%** |
| 02 `cg_head_predict` | 66/92 (71.7%) | 77/92 (83.7%) | 82.60 → 91.35 | 15 | 77 | 0 | **77/77 = 100%** |
| 03 `cg_resolve_train` | 109/181 (60.2%) | 122/181 (67.4%) | 82.96 → 86.42 | 59 | 122 | 0 | **122/122 = 100%** |
| 04 `cg_steer` | 61/74 (82.4%) | 66/74 (89.2%) | 90.03 → 94.35 | 7 | 67 | 1 | 66/67 = **98.5%** |
| 05 `cg_ras` | 54/100 (54.0%) | 92/100 (92.0%) | 71.52 → 90.45 | 8 | 92 | 0 | **92/92 = 100%** |
| 06 `cg_redirect` | 71/122 (58.2%) | 96/122 (78.7%) | 80.08 → 89.32 | 25 | 97 | 1 | 96/97 = **99.0%** |
| 07 `cg_alias` | 18/40 (45.0%) | 34/40 (85.0%) | 63.39 → 94.64 | 6 | 34 | 0 | **34/34 = 100%** |
| 08 `cg_ifu_if` | 32/39 (82.1%) | 36/39 (92.3%) | 82.50 → 94.17 | 2 | 37 | 1 | 36/37 = 97.3% |
| 09 `cg_config` | 12/34 (35.3%) | 12/34 (35.3%) | 38.89 → 38.89 | 3 | 31 | 19 | 12/31 = 38.7% (default-run); **M6 config-matrix merged 31/34** — 0 reachable remaining (3 structural = proposed waivers; см. §CG-09 config-matrix) |
| 10 `cg_perf` | 14/136 (10.3%) | 41/136 (30.1%) | 26.94 → 58.00 | 0 | 136 | 95 | 41/136 = 30.1% (M5; `-a` stress 44/136; off-union 59/136 = `-a` 73 on + 8 off; off-only 25/136; default 72 on + 8 off = 57/136) |
| 11 `cg_reset_init` | 7/25 (28.0%) | 20/25 (80.0%) | 40.74 → 88.89 | 5 | 20 | 0 | **20/20 = 100%** |
| 12 `cg_err_neg` | 2/13 (15.4%) | 13/13 (100.0%) | 14.58 → 100.00 | 0 | 13 | 0 | **13/13 = 100%** |
| 13 `cg_ibtb` | 28/38 (73.7%) | 35/38 (92.1%) | 82.50 → 95.62 | 3 | 35 | 0 | **35/35 = 100%** |
| **TOTAL** | **533/962 (55.41%)** | **707/962 (73.49%)** | **65.28 → 85.885** | **138** | **824** | **117** | **707/824 = 85.80%** |

Примечания к таблице:
- `Waived` — бины, структурно недостижимые в данном RTL/интеграции (ниже таблица
  обоснований); `Remaining` — достижимые/потенциально достижимые бины, не закрытые в
  этом цикле (план ниже). `Adjusted` = covered/(total−waived); **это не заменяет**
  итоговый M2 gate и не является одобрением waivers: по нему CG-01/05/07/11/13
  закрыты на 100% *при принятии* proposed waivers, **CG-02 100% (77/77), CG-03 100%
  (122/122), CG-04 98.5% (66/67)**, CG-06 99.0% (96/97), CG-08 97.3% (36/37),
  CG-12 100%, CG-09 38.7% default-run (config-matrix 31/31 = 100% при 3 waivers);
  CG-10 30.1% (M5; `-a` 44/136; off-union 59/136 = `-a` 73 on + 8 off; off-only 25/136; default 72 on + 8 off = 57/136). Waivers не одобрены, M2 открыт.
- `Coverage Score` xcrg — среднее по CP/cross; e.g. CG-01 score 94.39 <95 при 100%
  достижимых бинов, потому что 3 cross-бина `x_instr_dir` и по одному в `cp_dir_gate`
  / `x_steer_dir` — waivers. Гейтить M2 нужно по бинам/waivers, а не по score.
- **Цикл 2 (7 новых directed-тестов + late-reset хук):** закрыто 18 бинов
  (660−642): CG-07 +5 (`bpu_alias_mix`), CG-03 +1 (`bpu_jalr_static`), CG-02 +1
  (`bpu_misfetch_rvi`), CG-06 +7 (`bpu_redirect_prio`: exu_ret/trap/flush ×
  exu_and_bpu, trap×p2, trap×q3, flush×q4; `bpu_misfetch_rvi`: steer_misfetch×p0;
  `bpu_misfetch_rvi` также cond_rvi×steer_misfetch), CG-11 +4 (`bpu_late_trained/
  steered`: late, warm×late, late×trained, late×steered). Добавлено 3 proposed waiver
  (134→137): CG-05 `cp_wrong_path_update.yes`, CG-08 `x_stall_flush dmem×yes`,
  CG-11 `x_stage_before late×clean` (обоснования ниже). Remaining 186→165.
- **Цикл 3 (I-side wait TB fix + 2 спецпрогона, 54→56):** закрыто 6 бинов
  (666−660): CG-04 +2 (`cp_stall.imem_wait`, `x_stall_issued imem_wait×no`),
  CG-08 +2 (`cp_stall.imem`, `x_stall_flush imem×no`), CG-12 +2
  (`cp_stall_kind.imem_stall`, `both`). Remaining 165→159; proposed waivers
  без изменений (137). CG-04 score 93.01 (после I-side wait; был 87.65 без imem).
- **Цикл 4 (4 новых directed-теста, 56→60 прогонов, 48→52 теста):** закрыто 7 бинов
  CG-06 `x_reason_occ` (673−666): `exu_indirect×q4`, `trap×q0`, `trap×q4`,
  `flush×q1`, `flush×q3` (`bpu_redirect_occ`, `bpu_trap_q0`, `bpu_trap_q4`) и
  `steer_misfetch×{q2,q3}` (`bpu_misfetch_occ`). Два бина `x_reason_occ`
  (`pred_head_taken×q0`, `steer_misfetch×q0`) перенесены в proposed waivers
  (137→139; структурная недостижимость при q=0 для head-redirect — см. таблицу
  waivers); remaining 159→150. CG-06: 95/122, score 89.09, **95/97 = 97.9%**;
  CG-08 без изменений: 36/39, score 94.17, 36/37 = 97.3%, remaining 1
  (`imem×yes`). На момент цикла 4: L2 52/52 full-trap, dmem sweep 6×52 = 312/312 + imem-подмножество 24/24.
- **Цикл 5 (model audit + CG-10 benchmarks + CG-03 overlap + пересмотр waivers):**
  на момент цикла 5: 52→53 теста (41 рукописный + 12 random; +`bpu_overlap_rvi`),
  60→67 прогонов (49 обычных + 18 специальных, 58 уникальных hex;
  6 benchmark-прогонов), **666→704 бинов**:
  * CG-02 +3 — исправлена per-head семантика модели `f2_high = vif.head_pc[1]`
    (было `entered_high` текущей выборки); `x_high_class` 16/16, **74→77/92, remaining 0**;
  * CG-03 +3 — `bpu_overlap_rvi` (overlap-слово с двумя RVI по `base`/`base+2`, общий
    BTB idx/tag, разные `safe`/`bht_index`/target): `x_btb_action_class:
    update×{cond_rvi,jal,call}`; **119→122/181, remaining 0**;
  * CG-04 +1 — `bpu_overlap_rvi` закрывает `x_rvc_pc1_class: rvi×p1×btb_safe` (2 hits);
    **63→64/74**; при этом прежнее 5-бин обоснование `x_rvc_pc1_class` **отозвано**
    (см. таблицу waivers), валидным waiver остаётся 1 бин `rvi×p0×rvclo_low`;
  * CG-10 +24 — 6 on-бенчмарков (`wl_loops..wl_mix`, реальные `BPU_BASE_CYCLES` из
    M5 BPU-off; `+BPU_WORKLOAD`): **17→41/136**; `-a` (`wl_stress`, 68 прогонов) → 44/136;
    отдельный off-union → 59/136 (`-a` 68 on + 8 off; off-only 25/136; default 67 on + 8 off = 57/136; не смешивается с all-on default);
  * CG-06 +7 — цикл 4 (4 directed-теста).
  Итог цикла 5: **704/962 = 73.18%**, score **85.799**; proposed waivers **137→138**:
  +2 CG-06 (цикл 4), +3 CG-04 (model audit: W1 `x_stall_issued imem_wait×yes`;
  W2 `{rviun_straddle,rvclo_low}×misfetch`), −5 старое обоснование `x_rvc_pc1_class`
  (опровергнуто: `rvi×p0×rviun_straddle` — 23 743 hits на `wl_stress`/`-a`,
  `rvi×p1×btb_safe` — 2 hits на `bpu_overlap_rvi`; BTB-запись per-word), +1 валидный
  `rvi×p0×rvclo_low`; remaining **159→120** (CG-02 0, CG-03 0, CG-04 3, CG-06 2, CG-08 1,
  CG-09 19, CG-10 95).
- **C31/OI-03 (3 directed-теста `bpu_irq_soft/ext/timer`, 55→58 тестов, 69→72 прогона,
  63 уникальных hex):** **+0 бинов** — 707/962, score 85.8847, 138/117, adjusted 85.80%
  без изменений; per-CG как baseline; тесты проверяют F-019 (IRQ во время предсказания)
  через ISS lock-step/self-check; новых waivers нет.
- **Цикл 6 (2 directed-теста `bpu_straddle_pair`, `bpu_misfetch_q4`, 53→55 тестов,
  67→69 прогонов, 60 уникальных hex):** закрыто **3 бина** (704→**707**):
  * CG-04 +2 (`x_rvc_pc1_class`): `rvi×p0×rviun_straddle` (**hit=2**),
    `rvc×p0×rviun_straddle` (**hit=1**) — `bpu_straddle_pair`; 64→**66/74 (89.2%)**,
    score 93.45→**94.35**;
  * CG-06 +1 (`x_reason_occ`): `steer_misfetch×q4` (**hit=16**, `q_ocpd_h=8`) —
    `bpu_misfetch_q4`; 95→**96/122 (78.7%)**, score 89.09→**89.32**;
  * новых waivers **нет** (138 без изменений; 3 бина остаются remaining-кандидатами, не
    proposed waivers: CG-04 `rvc×p1×rviun_straddle` hit=0, CG-06
    `steer_misfetch×halfword` hit=0, CG-08 `imem×yes` hit=0). **D-02/SMC note (не
    интегрировано):** SMC-прототип `bpu_smc_rvc_p1` (`scr1/bpd_docs/proposals/smc_diag/bpu_smc_rvc_p1.S/.ld`) закрывает CG-04
    `rvc×p1×rviun` (hit=2) и CG-01 `cjr×taken` (hit=1) на baseline — L2 56/56, core PASS, imem
    6/6; selective 69+1 = **709/962**, тогда **137 proposed waivers** (CG-01 5→4, `cjr×taken`
    больше не waiver) и **116 remaining**, adjusted 709/825=85.94%. **Не интегрирован:** bin
    `rvc×p1×rviun` использует stale BTB после `fence.i` (D-02); на проверенном proposal фикса A
    (flush/invalidate BTB на `fence.i`, не применён) `bpu_smc_rvc_p1` single-test hit=0,
    selective 707/962 (+0 бинов) — не интегрировать; 3 регрессии `bpu_smc_btb*` также +0 бинов
    (при интеграции L2 58/core 72/X 64, coverage 707/962); текущие **138 waivers/117 remaining
    не меняются** (при EXU target compare stale-fetch путь остаётся). `steer_misfetch×halfword`
    SMC не закрывает (`bpu_smc_misfetch_half` PASS, но `bp_steer_hit=0`; stored/head BHT index
    совпадают); `imem×yes` — timing invariant (не SMC);
  * **Historical pre-C31 note:** числа 55-set / 58-set (+3 SMC) / 56/71 / 59/74 относятся к
    pre-C31 baseline 55 тестов и оставлены без изменений; полный пакет на C31-baseline **проверен**
    (`integrated_c31.patch`, `INTEGRATED_C31.md`): **62 теста / 77 прогонов**, default 707/962;
    опционально `-a`: **78/78 → 710/962**, Score 86.0599, CG-10 **44/136**, remaining **114**,
    adjusted 86.17% (68 hex). `integrated_full.patch` 59/74 — pre-C31 historical.
  * **Combined D-01+D-02 fix A + recovery** (`proposals/RECOVERY.md`, не применён): 55-set без recovery 704/962/85.7401/138/120; с легальным тестом `bpu_steer_rvc_misfetch` (CG-02 `cond_rvc|steer_misfetch`, CG-06 `steer_misfetch×p2`; PASS на baseline/combined) и special `bpu_overlap_rvi_imemwait0` (`q0|h1` hit=5) → **56 тестов/71 прогон, 707/962, score 85.8847, 138/117, adjusted 85.80%**, без новых waivers; 58-set (+3 SMC) coverage 704/962 (+0 бинов); в минимальном 56/71 варианте полный X4 63/66, dmem 336/354, matrix/codecov 56 отдельно не перезапускались; full integrated 59/74: 707/962/85.8847/138/117/85.80%, L2 59/59, imem 354/354, dmem 354/354, ISA 56/56, core 74/74, X 66/66 (+L1 130/0), matrix 52/52 (CFG-13 27/27), CG-09 13/13 (31/34), codecov 115/115; M5 fixed-RTL PASS: `lfsr` 52091→51598, `mix` 26560→26049, `stress` 356361→352611; P01–P05 agg −20.32→−20.67%, +stress −23.98→−24.60%, IPC 0.775/0.825, MPKI/accuracy неизменны; `performance.md` §4a, при принятии заменить §4/claims; см. report §5.1;
  * remaining **120→117** (CG-04 1, CG-06 1, CG-08 1, CG-09 19, CG-10 95); adjusted
    **707/824 = 85.80%**; CG-04 adjusted **66/67 = 98.5%**, CG-06 **96/97 = 99.0%**;
  * score **85.799→85.8847**; `tests.list` = 72 записи (54 обычных + 18 специальных),
    63 уникальных hex.
- CG-10 `covered=41/136` (default 72 прогона, без stress): `cp_workload` **7/10** (`isa,
  loops, pattern, callret, sort, mix, lfsr`; stress только `-a` → 8/10; **coremark/embench
  out-of-scope P06/P07**), `cp_mpki` 6/6, `cp_delta_cycles` 3/5, `cp_ipc` 4/5,
  `x_workload_delta` **9/50**, `x_workload_mpki` **12/60** (7+6+3+4+9+12=41). `-a` (`wl_stress`,
  70 прогонов) → 44/136 (`cp_workload` 8/10, `x_delta` 10/50, `x_mpki` 13/60). Отдельный BPU-off
  baseline (циклы 4–5, не перезапускался в цикле 6; новые тесты не добавляют CG-10 бинов):
  off-only **25/136** (8 off-covdbs); union с default 72 on + 8 off = **57/136**; union
  с `-a` 73 on + 8 off = **59/136** (S3 integrated, 71 covdbs, базовая линия до циклов 4–5; не
  смешивается с all-on default). Остаток default 95: 24 out-of-scope (coremark/embench), 2
  structural (`cp_ipc.gt_1p0` — single-issue IPC≤1; `cp_delta.gt_p5` — регрессия, запрещена §8.5),
  51 per-workload cross (честно только другим CFG/P09-sweep), 15 off-baseline-бинов,
  3 stress-бина (закрываются `-a`).
- **CG-09: две разные цифры, не смешиваются.** Строка таблицы выше и TOTAL — это
  72-прогон **default-run** (одна сборка, all-on): CG-09 12/34 (5 on-CP + 4 size +
  3 cross). Отдельный M6 **config-matrix merged** (13 сборок: 6 all-on + off
  CFG-02..08, xcrg merge) даёт **31/34** — 0 достижимых remaining, 3 структурных
  cross-бина в proposed waivers; для цели M2 по CG-09 честно считать
  config-matrix merged (см. §CG-09 config-matrix ниже).

## Proposed waivers (структурно недостижимые бины; ожидают approval)

**Статус:** это **предложения** (138 бинов: 130 цикла 1 — включая 1 валидный `x_rvc_pc1_class` после пересмотра, прежнее 5-бин обоснование отозвано; 3 цикла 2; 2 цикла 4; 3 цикла 5 W1/W2), требующие approval verification lead + design
owner по §5.5/§12.3 плана; они не одобрены, M2 не закрыт, и в xcrg-отчёте эти бины
остаются uncovered. Каждый — с кодовым/логическим обоснованием по текущему RTL
(`scr1/src/**`, baseline `bpd@8b25359`) и модели `bp_cov_pkg.sv`.

| CG | Бины (кол-во) | Обоснование |
|---|---|---|
| 01 | `cp_dir_gate.cond_bht_untrained` (1) | BTB-запись с `is_cond=1` создаётся только на retire взятой условной ветви; в том же retire BHT выставляет `valid` по тому же `bht_index` (stored = `pc[10:1]`), а сбрасываются BTB/BHT только общим reset. `btb_hit & is_cond & !bht_valid2` недостижимо. |
| 01 | `x_steer_dir: steer×not_taken` (1) | `btb_steer_req` требует `btb_dir_ok = !is_cond \| (bht_valid_fetch & bht_taken_fetch)`; при `btb_hit` `dir_pred` для cond равен тем же `bht_valid2/bht_taken2`, для jump — 1. Steer ⇒ `dir_pred=taken`. |
| 01 | `x_instr_dir: (jalr,cjr,cjalr)×taken` (3) | BTB обучается только на взятых условных ветвях и прямых jump'ах (`jump_req & sum2_op==PC_IMM`); косвенные `jalr/c.jr/c.jalr` никогда не аллоцируют BTB (`btb_hit=0` ⇒ `dir_pred=not_taken`). |
| 02 | `x_head_class_action: (jal,cjal,cj)×steer_misfetch` (3) | `bp_steer_misfetch = bp_steer_hit & ~bp_predict_taken`; для прямых jump'ов `bp_predict_taken=1` всегда (BTFN), поэтому только `steer_commit`. |
| 02 | `x_head_class_action: (jalr,cjr,cjalr)×(steer_commit,steer_misfetch)` (6) | Косвенные переходы не получают BTB-steer (см. CG-01), следовательно `bp_steer_hit=0` для них. |
| 02 | `x_steered_action: no_steer×(steer_commit,steer_misfetch)` (2) | Признак steer-исхода выставляется только для steered-головы (`q_steered*_head`); не-steered голова не может дать commit/misfetch. |
| 02 | `x_src_dir: (ras,btb_cond,ibtb)×not_taken, none×taken` (4) | `src=ras` только при `ras_predict_vd=1`; `src=ibtb` только при `ibtb_predict_vd=1`; `src=btb_cond` только при `steered & bp_any_taken=1`; все они входят в `bp_any_taken` ⇒ `dir=taken`. `src=none` — нет предсказания, а BTFN не предсказывает JALR (`bp_predict_taken=0`) ⇒ `dir=not_taken`. |
| 03 | `cp_mispred.target` (1) | `bp_mispredict = (jb_taken ^ bp_dir_pred) & ~ras_hit & ~ibtb_hit`; классификация `target` требует `mispredict` и `jb_taken==pred` — противоречие. Для прямых jump'ов цель `PC+imm` всегда верна; ошибки RAS/IBTB классифицируются как `return`/`indirect`. |
| 03 | `x_class_actual: (jal,cjal,cj,jalr,cjr,cjalr,call,ret)×not_taken` (8) | JAL/JALR (включая сжатые) при retire всегда `jb_taken=1`; `actual=not_taken` бывает только у условных ветвей. |
| 03 | `x_class_pred: (jal,cjal,cj)×not_taken` (3) | Прямые jump'ы предсказываются taken статически (`instr_j`/`instr_cj` в `scr1_pipe_bpred`), независимо от BHT/BTB. |
| 03 | `x_class_mispred` (32) | Классы и допустимые mispred: cond ⇒ {none,direction}; прямые jump'ы ⇒ {none}; не-return indirect (jalr,cjr,cjalr,call) ⇒ {none,indirect}; ret ⇒ {none,return_m}. Остальные комбинации (direction/target/return_m/indirect для cond; direction/target/return_m/indirect для jump; direction/target/return_m для indirect; direction/target/indirect для ret) структурно невозможны по формуле `bp_mispredict` и классификации в `bp_cov_pkg.sv`. |
| 03 | `x_btb_action_class` (15) | `none` для прямых jump'ов (jal,cjal,cj) невозможен: взятый прямой jump всегда `btb_upd_vd=1` (allocate/update/keep). `allocate/update/keep` для чисто косвенных классов (jalr,cjr,cjalr,ret) невозможны: BTB не обучается на `REG_IMM` (`btb_act` бывает только `none`). |
| 04 | `x_class_outcome: none×*` (3) | `cp_outcome` сэмплируется только при `steer_commit/misfetch`, где класс берётся из `rvclo_pos/straddle_pos`, иначе `btb_safe`; `none` в outcome-выборке недостижим. |
| 04 | `x_rvc_pc1_class: rvi×p0×rvclo_low` (1) | BTB хранит per-word index/tag (`PC[9:2]`/`PC[31:10]`), а не половину PC; `btb_rvclo=1` возможно только для обученной RVC-ветви при `pc[1]=0` (`rvclo = rvc & ~pc[1]`, `scr1_pipe_exu.sv:944`); при `entered_high=0` низкое полуслово того же слова — RVC (`w0[1:0] != 11`), поэтому fetch не может одновременно декодировать RVI (`rvc=0`, `pc[1]=0`) и получить `rvclo_low`-class. **Прежнее обоснование `x_rvc_pc1_class` (5 бинов) отозвано:** оно ошибочно считало, что класс и `pc1/rvc` относятся к одной и той же ветви; counterexample — `rvi×p0×rviun_straddle` (23 743 hits на `wl_stress`; BTB-запись того же слова обучена high-half переходом) и `rvi×p1×btb_safe` (2 hits на `bpu_overlap_rvi`). `rvc×p1×rviun_straddle` (1) — remaining, не waiver (`rvc×p0×rviun_straddle` закрыт `bpu_straddle_pair`, hit=1). |
| 04 | `x_stall_issued: imem_wait×yes` (W1, 1) | `f4_issued = btb_steer_req \| btb_straddle_arm`, оба гейтированы `imem_handshake_done = ifu2imem_req_o & ack` (`scr1_pipe_ifu.sv:657,1063-1066,1080-1082`); `imem_wait = ifu2imem_req_o & ~ack` ⇒ `imem_wait=1 ⇒ steer_issue=0`. Форс `f4_issued=0` в stall-сэмпле (`bp_cov_pkg.sv:866-879`) не скрывает достижимого; в merged `imem_wait×no=260`, `imem_wait×yes=0`. |
| 04 | `x_class_outcome: {rviun_straddle,rvclo_low}×misfetch` (W2, 2) | Для `rvclo_low` (`rvc & ~pc[1]`) и `rviun_straddle` (`~safe & ~rvclo`, `safe=~(pc[1]^rvc)`) stored `bht_index = pc[10:1]` совпадает с head index (bit1=0/1 соответственно, `scr1_pipe_btb.sv:79`, `scr1_pipe_ifu.sv:1125,1133,940,944`); fetch-side и head-side BHT читают один entry (`SCR1_BP_GSHARE` off); direct jump всегда taken; условная ветвь не может сменить MSB на NT между fetch и head-consume без mispredict-редиректа, флашащего очередь (`scr1_pipe_exu.sv:826-839,872/874`, `scr1_pipe_ifu.sv:487,1338`), а две ветви с одним индексом не head-consumed в соседних тактах. Эмпирика merged 72-прогона: misfetch=0 (`rviun_straddle` commit 13 973 / aborted 2 659; `rvclo_low` commit 8 050 / aborted 5 533; более ранние 788/28 и 5474/4060 — до цикла 5; `x_class_outcome` hit=0 для `{rviun_straddle,rvclo_low}×misfetch`). Для GSHARE-сборок (вне target) оговорка. |
| 05 | `cp_event.push_and_pop` (1), `x_event_depth: push_and_pop×*` (5) | В интеграции call и return — взаимоисключающие классы инструкций; одновременный push+pop на одном такте невозможен (в L1 RAS-блоке достижим и покрыт отдельно). |
| 05 | `x_event_depth: pop×d0` (1) | `ras_pop = ras_is_return & ras_top_valid & ...`; при `pop=1` valid уже выставлен ⇒ `depth_before≥1`; `pop` при `d0` невозможен. |
| 06 | `cp_reason.exu_target` (1) | `reason=exu_target` требует `exu_redirect & mispredict & jump & !sum2`; для прямого jump'а `bp_dir_pred=1`, `jb_taken=1`, цель `PC+imm` верна ⇒ `bp_mispredict=0`. Недостижимо. |
| 06 | `x_reason_prio` (12) | `only_bpu` = `bpu_raw & !exu_red`; причины `exu_dir/exu_target/exu_ret/exu_indirect/trap/flush` выставляются только при `exu_red=1` ⇒ `only_bpu` для них невозможен; `pred_head_taken` и `steer_misfetch` выставляются только при `!exu_red` ⇒ `only_exu/exu_and_bpu` для них невозможны; `exu_target×*` — см. выше. |
| 06 | `x_reason_align` (3) | `exu_target×*` (2) — см. выше; `trap×halfword` — вектор исключения `mtvec` всегда 4-байтно выровнен (`pc_new_i2` для trap word-aligned), цель halfword недостижима. |
| 06 | `x_reason_pcoff: exu_target×*` (2) | См. `exu_target`. |
| 06 | `x_reason_occ: exu_target×*` (5) | См. `exu_target`. |
| 06 | `x_reason_occ: (pred_head_taken, steer_misfetch)×q0` (2) | Оба reason'а выставляются только в ветке `!exu_red`, которая требует `bp_redirect_req` (или `bp_steer_misfetch`), а он — `bp_instr_consumed = ifu2idu_vd_o & idu2ifu_rdy_i`. В целевом `CFG_RV32IMC_MAX` (`SCR1_NO_DEC_STAGE` не определён) ветка IFU «else» выдаёт `ifu2idu_vd_o` только при `~q_is_empty` (`scr1_pipe_ifu.sv`); `q_is_empty = (q_rptr==q_wptr)`, поэтому `bp_instr_consumed ⇒ q_ocpd_h∈[1,8] ⇒ q_occ=ceil(q/2)≥1`. Debug-путь `hdu2ifu_pbuf_fetch_i` в harness не активен (debug/TDU idle; A-env-4). Следовательно head-redirect при `q_ocpd_h=0` невозможен в текущем harness/целевом `CFG_RV32IMC_MAX` (debug/TDU idle; debug-ветка `hdu2ifu_pbuf_fetch_i` скомпилирована, но в harness не активна) — waiver harness-scoped; бины не ослаблены, `bp_steer_hit`/`bp_redirect_req` не менялись. |
| 07 | `x_bht_n_btb_n` (6) | Для данного PC сайты с тем же BHT-индексом `pc[10:1]` имеют тот же BTB-индекс `pc[9:2]` (BHT-индекс включает BTB-индекс), поэтому `bht_n ≤ btb_n`. Невозможны: `n2×n1`, `n3_4×(n1,n2)`, `n5plus×(n1,n2,n3)`. |
| 08 | `x_pcoff_cross: p0×yes` (1) | `f8_cross = !head_rvc && head_pc[1]`; при `p0` (`head_pc[1]=0`) cross всегда 0. |
| 11 | `x_kind_stage: por×(mid,late)` (2) | POR — снятие первого reset до первой инструкции; stage всегда `early` для POR. |
| 11 | `x_stage_before: early×(trained,steered)` (2) | `early` = `n_instret==0` на момент reset; до retire инструкций BTB/BHT/RAS не обучены, `ever_steered=0` ⇒ state `clean`. |
| 13 | `x_class_hit: other×hit` (1) | `ibtb_hit` — сырое совпадение tag=`pc[31:7]` и idx=`pc[6:1]`; PC инструкций 2-байтно выровнены (`pc[0]=0`), значит совпадение однозначно определяет PC. Один и тот же PC не может быть одновременно обученным косвенным сайтом и классом `other` (direct branch/jump). |
| 13 | `x_hit_prio: miss×ibtb_wins` (1) | `ibtb_wins` требует `ibtb_predict_vd = ibtb_is_ind & ibtb_hit_head`; при `hit=0` предсказание невозможно. |
| 13 | `x_hit_prio: hit×btb_wins` (1) | `btb_wins` требует `!is_ret && !is_ind` (класс `other`), что при `hit=1` невозможно по уникальности PC (см. `other×hit`). |
| 09 | `x_bpred_dynamic`, `x_bpred_btb`, `x_bpred_ras`: `bpred=0 × {dynamic,btb,ras}=1` (3) | Недопустимые по контракту зависимостей комбинации enable-макросов: `SCR1_BP_DYNAMIC`, `SCR1_BP_BTB`, `SCR1_BP_RAS_EN` требуют `SCR1_BPRED_EN` (см. `scr1_arch_description.svh`); compile-time enforcement в RTL отсутствует, но пространство валидных конфигураций (37 combos; CFG-02..08/CFG-15) таких сборок не содержит. Остальные 3 бина каждого cross покрыты config-matrix merged (31/34). |
| 05 | `cp_wrong_path_update.yes` (1) | `ras_push/ras_pop` в RTL гейтируются `~exu2ifu_pc_new_req_i`, а `head_consumed` разрешён только при `idu2ifu_rdy = exu2idu_rdy = exu_rdy & ~exu_queue_barrier`. Молодой call/ret может быть head-consumed в цикле, когда старшая инструкция в EXU готова, — это ровно цикл её redirect'а, и push/pop гасится. Если call/ret consumed в цикле без redirect (EXU пуст или retire без redirect), на следующем цикле он сам в EXU: либо ретирится (pending удаляется по `pc==exu_pc`), либо сам даёт redirect — но тогда его собственный `pending.pc==exu_pc` снимается до wrong-path сэмпла. `ras_pend` не может остаться живым к `exu_redirect`; RAS в RTL вообще не флашится (`ras_flush_i=0`). Тест `bpu_wrong_path_ras` подтверждает гейт (RAS-событий 1 = только `crt call main`). |
| 08 | `x_stall_flush: dmem×yes` (1) | `q_flush_req = pc_new_req_i2 \| pipe2ifu_stop_fetch_i`; `pc_new_req_i2 = exu_redirect \| bp_redirect_req`. При `dmem_wait = pipe2dmem_req_o & ~dmem_hready`: `pipe2dmem_req_o = lsu2dmem_req_o = exu2lsu_req & ~lsu_exc_req & lsu_fsm_idle`; `lsu_rdy = dmem_resp_received = 0`, `lsu_exc_req = 0` (исключён `~lsu_exc_req`), значит `exu_rdy = 0`, `exu2idu_rdy = 0`, `head_consumed = 0`, `bp_redirect_req = 0`, `exu_redirect = 0`; `stop_fetch` в core-потоке не активен. Следовательно `dmem_wait=1 ⟹ q_flush_req=0` — одновременные `dmem` stall и flush while full невозможны в этой интеграции при debug/TDU idle (`fetch_pbuf`/debug-путь в целевом CFG скомпилирован, но в harness не активен — A-env-4/A-exu-2). |
| 11 | `x_stage_before: late×clean` (1) | `late` требует `prog_done` (retire с PC `0xF8` = SIM_EXIT). До SIM_EXIT выполняется `crt`: `call main` (push RAS; BTB alloc взятым JAL) и `bne a1,a2,3b` (retire условной ветви → BHT valid), т.е. к моменту `prog_done` в RM-01 уже есть valid BHT/BTB/RAS; `state_before_class` вернёт `trained`/`steered`, но не `clean`. RM-01 сбрасывается только reset'ом, а reset до `prog_done` даёт `mid`, не `late`. Это недостижимость **в текущем harness/crt0** (все тесты линкуются с `crt.S`); для произвольной программы без crt, прыгающей сразу на `SIM_EXIT`, бин структурно не исключён. |

## Remaining (достижимые, не закрытые в этом цикле) — 117 бинов

| CG | Бины (кол-во) | Что нужно / почему осталось |
|---|---|---|
| 02 | 0 | Закрыто циклом 5: model fix `f2_high = vif.head_pc[1]`; `x_high_class` 16/16, **77/77 = 100%** (15 waivers). |
| 03 | 0 | Закрыто циклом 5: `bpu_overlap_rvi` (overlap RVI `base`/`base+2`); `x_btb_action_class: update×{cond_rvi,jal,call}`; **122/122 = 100%** (59 waivers). |
| 04 | `x_rvc_pc1_class: rvc×p1×rviun_straddle` (1) | Цикл 6 (`bpu_straddle_pair`) закрыл `rvi×p0×rviun_straddle` (hit=2) и `rvc×p0×rviun_straddle` (hit=1). Остаток — `rvc×p1×rviun_straddle` (hit=0): **достижимость подтверждена SMC-прототипом `bpu_smc_rvc_p1`** (stale BTB после `fence.i`; L2 56/56, core PASS, imem 6/6; hit=2; selective 709/962) — **не интегрирован** до решения owner по D-02 (при фиксе через flush BTB путь исчезает, через EXU target compare — остаётся); при интеграции CG-04 67/74 (adjusted 67/67=100%). `rvi×p1×btb_safe` закрыт `bpu_overlap_rvi`; `rvi×p0×rvclo_low` — валидный waiver (см. таблицу). `x_stall_issued imem_wait×yes` и `x_class_outcome {rviun_straddle,rvclo_low}×misfetch` — W1/W2 proposed waivers. **Текущий baseline: 66/67 = 98.5%** при 7 waivers. |
| 06 | 1 бин: `x_reason_align: steer_misfetch×halfword` (1) | Закрыты в цикле 4: `exu_indirect×q4`, `trap×q0`, `trap×q4`, `flush×q1`, `flush×q3` (`bpu_redirect_occ`, `bpu_trap_q0`, `bpu_trap_q4`), `steer_misfetch×{q2,q3}` (`bpu_misfetch_occ`). Цикл 6 (`bpu_misfetch_q4`) закрыл `steer_misfetch×q4` (hit=16, `q_ocpd_h=8`). `(pred_head_taken,steer_misfetch)×q0` перенесены в proposed waivers (см. выше). Остаток: `steer_misfetch×halfword` (hit=0) — `bp_seq_pc` полуword только для RVC-low/RVI-odd, а для них fetch-side и head-side BHT читают один и тот же индекс; нужна смена BHT между fetch и head-consumed (тот же барьер, что CG-04 `x_class_outcome: {rviun_straddle,rvclo_low}×misfetch`). **SMC не снимает барьер:** попытка `bpu_smc_misfetch_half` PASS, но `bp_steer_hit=0`; stored/head BHT index совпадают (усиленное доказательство). Кандидат в waiver, не proposed waiver. **96/97 = 99.0%** при 25 waivers. |
| 07 | 0 | `bpu_alias_mix` закрыл все 5 remaining; 6 structural — proposed waivers. |
| 08 | `x_stall_flush: imem×yes` (1) | `cp_stall.imem` и `imem×no` закрыты I-side wait спецпрогонами; `imem×yes` (flush while full одновременно с imem stall) не совпал — directed-тайминг или waiver (кандидат в waiver, timing invariant: `imem_wait=1 ⇒ q≤6`, `flush_full ⇒ q≥8`; D-01/D-02 не влияют; не proposed waiver); `dmem×yes` — proposed waiver (см. выше). |
| 09 | default-run 19 remaining (12/31; 3 structural — proposed waivers); **config-matrix merged: 0 достижимых remaining** | Без изменений: M6 config-matrix 13 all-on/off сборок, xcrg merged **31/34**; 3 structural crosses (`bpred=0 × dynamic/btb/ras=1`) — proposed waivers. В default-run (72 прогона) 12/34 и 19 remaining — ограничение одной all-on сборки. §CG-09 config-matrix. |
| 10 | 95 бинов (default 67, без stress; `-a`: 92; off-union: 77) | 24 out-of-scope (CoreMark/Embench, P06/P07); 2 structural (`cp_ipc.gt_1p0` single-issue, `cp_delta.gt_p5` — регрессия, запрещена §8.5); 51 per-workload delta/mpki cross (честно только другой CFG/P09-sweep); 15 off-baseline-бинов (закрываются off-union: 59/136 = `-a` 68 on + 8 off; off-only 25/136; default 67 on + 8 off = 57/136); 3 stress-бина (закрываются `-a`). |
| 11 | 0 | `bpu_late_trained` / `bpu_late_steered` закрыли `late`, `warm×late`, `late×trained`, `late×steered`; `late×clean` — proposed waiver (см. выше). |
| 12 | 0 | `imem_stall` и `both` закрыты I-side wait спецпрогонами (`bpu_ras_imemwait`, `bpu_ras_imem_dmemwait`); CG-12 13/13. |

## Новые directed-тесты и хуки

- **C31/OI-03: `bpu_irq_soft`, `bpu_irq_ext` (IPIC line0 + приоритет ext>soft),
  `bpu_irq_timer`** (RVI-only, direct `mtvec`; всего **58 тестов = 46 рукописных + 12 random**;
  72 прогона, 63 уникальных hex): IRQ во время предсказания (F-019), self-check + ISS
  lock-step; L2 279/370/245 instr, core 280/371/246 instr, 375/522/319 cycles, X4
  xfail=0; PASS все 6 imem-паттернов; **+0 бинов** (707/962 без изменений).
- **Цикл 6: `bpu_straddle_pair` (+`.ld`) и `bpu_misfetch_q4` (+`.ld`)** (на момент цикла 6 —
  **55 тестов = 43 рукописных + 12 random**; 69 прогонов, 60 уникальных hex):
  * `bpu_straddle_pair` — overlap-слова `0x2000` (фаза A: RVC low `c.bnez` + high-half RVI
    JAL; `rvc×p0×rviun_straddle`) и `0x2100` (фаза B: RVI low `beq` + high-half RVI JAL;
    `rvi×p0×rviun_straddle`), BTB-запись per-word обучена high-half переходом; self-check
    `s1==4`, `a0=0`; 109 инструкций, 0 traps; закрывает CG-04 `rvi×p0×rviun_straddle`
    (hit=2) и `rvc×p0×rviun_straddle` (hit=1); PASS все 6 imem-паттернов.
  * `bpu_misfetch_q4` — overlap-слово `0x2000` (T RVI `beq s2,x0,-512` NT / A RVC
    `c.bnez s0,+2` taken), 16 фаз с двумя RVI `DIV` перед словом (`exu_rdy=0`), полная
    4-словная очередь, T на голове при `q_ocpd_h=8` → `bp_steer_misfetch`; self-check
    `s1==18`, `a0=0`; 217 инструкций, 0 traps; закрывает CG-06 `steer_misfetch×q4`
    (hit=16); PASS все 6 imem-паттернов.
  * Условия — [test_conditions](../test_conditions.md); L2 full-trap + memory PASS; core UVM
    0 mismatches/SVA 0. После C31 (58 тестов): L2 **58/58**, dmem **348/348**, imem
    **345/348** (`bpu_overlap_rvi` 3/6 — D-01/OI-11; 57/58 тестов ×6 = 342/342).
- **Цикл 5: `bpu_overlap_rvi`** (+`.ld`; overlap-слово `base`/`base+2` с двумя RVI-переходами, общий BTB idx/tag, разные safe/bht_index/target; закрывает CG-03 `x_btb_action_class: update×{cond_rvi,jal,call}` и CG-04 `x_rvc_pc1_class: rvi×p1×btb_safe`; L2 full-trap PASS (92 instr на xpack 15.2.0 / 91 на system gcc 13.2; 0 mismatches, 0 trap, MEM identical), core UVM PASS (93 instr, SVA 0, 0 mismatches); self-check = `a0==0`/`SIM_EXIT` + строгий ISS lock-step, исполнение всех трёх пар подтверждено trace/coverage). **На момент цикла 5 — 53 теста = 41 рукописный + 12 random; после цикла 6 — 55/43.**
- **Цикл 4: 4 новых `bpu_*.S`** (на момент цикла 4 — 52 теста = 40 рукописных + 12 random):
  `bpu_redirect_occ` (CG-06 `exu_indirect×q4`, `flush×q1`, `flush×q3`),
  `bpu_trap_q0` (`trap×q0`; illegal B-like word predicted taken → head flush → trap at
  q=0), `bpu_trap_q4` (`trap×q4`; `c.ebreak` в насыщенном RVC-потоке), `bpu_misfetch_occ`
  (+`.ld`; `steer_misfetch×{q2,q3}` через RVC-nop sled перед overlapping-словом `0x2000`).
  Все 4 PASS в core UVM (0 mismatches, SVA 0) и L2 full-trap (исторически 53/53 на момент цикла 5; после цикла 6 — 55/55; после C31 — 58/58); условия —
  [test_conditions](../test_conditions.md).
- **Цикл 2: 7 новых `bpu_*.S`** (на момент цикла 2 — 48 тестов = 36 рукописных + 12 random):
  `bpu_alias_mix` (+`.ld`; CG-07 5 remaining → 0, `x_bht_n_btb_n` 16/16 с 6 waivers),
  `bpu_jalr_static` (CG-03 `jalr×none`), `bpu_wrong_path_ras` (наблюдательный: гейт
  wrong-path RAS, подтверждает proposed waiver CG-05), `bpu_rvclo_odd` (**A-035
  directed gap закрыт: `A035[unaligned]=1`**), `bpu_misfetch_rvi` (+`.ld`; CG-02
  `cond_rvi×steer_misfetch`, CG-06 `steer_misfetch×p0`), `bpu_redirect_prio` (CG-06
  `exu_ret/trap/flush × exu_and_bpu`), `bpu_trap_p2` (CG-06 `trap×p2`). Все PASS в
  core UVM (0 mismatches, SVA 0) и L2 full-trap; условия — [test_conditions](../test_conditions.md).
- **Новый хук `+LATE_RESET_AT_END`** (`tb_top.sv`, opt-in; default off): после retire
  `SIM_EXIT` (PC `0xF8`) через `+LATE_RESET_DELAY` (8) тактов сбрасывает ядро на
  `+MID_RESET_LEN` (4) такта; `bpu_uvm_pkg` держит objection до завершения повторного
  прогона; `bp_cov_pkg` выставляет `prog_done` по retire PC `0xF8` (минимальная
  правка, бины не менялись). Спец-прогоны default: `bpu_late_trained=bpu_fencei:
  LATE_RESET_AT_END` и `bpu_late_steered=bpu_safe:LATE_RESET_AT_END`; оба PASS.
- `run_cov.sh`: `PLAIN_ALSO="bpu_safe bpu_ras bpu_reset_trained bpu_reset_steered
  bpu_fencei"` — special-прогон добавляется к обычному, а не заменяет его (mid-reset
  ярлыки переименованы в `bpu_reset_trained_mid`/`bpu_reset_steered_mid`, чтобы не
  совпадать с plain-ярлыками и не перезаписывать логи/covdb); special-only
  остаются 3 misaligned negative-теста (`+SB_ALLOW_DUT_TRAP`). Default (C31-baseline):
  **72 записи = 54 обычных + 18 специальных** (54 = 51 без плюсаргов + 3 isa-base;
  18 = 9 дополнительных special + 3 special-only misaligned + 6 on-бенчмарков),
  **63 уникальных hex** (57 BPU non-stress + 6 benchmark); `-a` добавляет `wl_stress` →
  **73 записи/64 hex** (не перезапускался). Исторически cycle-6: 69 записей = 51 обычный
  (48 без плюсаргов + 3 isa-base) + 18 специальных, 60 уникальных hex; 67 записей = 49
  обычных + 18, 58 hex. `run_cov.sh`:
  `PERF_TESTS_DIR` (default `scr1/build/perf/tests`, образы P01–P05/lfsr от `run_perf.sh`),
  `BENCH_RUNS` (6 `wl_*` с `+BPU_WORKLOAD`/`+BPU_BASE_CYCLES` из `performance.md` §4),
  `BENCH_STRESS` (`TEST_TIMEOUT_NS=4000000`, только `-a`), `ISA_BENCH_BASE` (3 plain-прогона
  получают реальные BPU-off base: `bpu_rvc_loop` 48107, `bpu_alias_loop` 354, `bpu_misfetch`
  121; без роста числа записей).
- **13 новых `bpu_*.S` (цикл 1)**: `bpu_callret_kinds` (call/ret kind×depth, high-half RVC,
  IBTB class/alias), `bpu_alias_deep` (+`.ld`, 5-сайтный BTB/BHT alias, n3/n4plus,
  hit/miss tag), `bpu_trap_ebreak`, `bpu_trap_illegal_raw0/all1/funct3/opcode`,
  `bpu_trap_misalign_t2/other`, `bpu_trap_store_misalign`, `bpu_fencei`,
  `bpu_reset_trained`, `bpu_reset_steered`. Все PASS в core UVM (0 mismatches,
  SVA failures=0); условия — [test_conditions](../test_conditions.md).
- **Хуки (default off)**: `+MID_RESET_AT_CYCLE/MID_RESET_LEN` (mid-run reset через
  `mid_rst_n` в `tb_top`; `sb_l2` уже перезапускает ISS-окно на каждом reset; RM-01
  сохраняет pre-reset состояние до сэмпла CG-11 `state_before`, затем сбрасывается),
  `+IMEM_STALL/+DMEM_STALL` (wait-state паттерны AHB TB), `+SB_ALLOW_DUT_TRAP`
  (negative-тесты misaligned: ISS-конверт не моделирует исключение; сравниваются
  pc/pc_next, затем trap tail до `0x1C0` и `a0==0`, `mcause/mtval` проверяет handler).
- **`bp_cov_pkg.sv`**: исправлено `ADD_CP(cg_config, cp_ras_depth, 3)` (было 4 при 3
  бинах); бины не удалялись/не ослаблялись. `bp_pred_pkg.sv`: RM-01 не сбрасывается
  до сэмпла `state_before` при асинхронном mid-run reset.
- **`run_cov.sh`**: default исключает `bpu_stress` (`-a` включает), включает
  `bpu_misfetch`, поддержка `SKIP_TESTS`, `COV_EXTRA_RUNS`, `-n`, `tests.list`,
  per-test plusargs, вывод/сохранение bin-таблицы (Expected/Covered) отдельно от xcrg
  `Coverage Score`.

## CG-09 config-matrix (M6, merged 31/34)

CG-09 (`cg_config`) — конфигурационное покрытие: один build = одна точка конфигурации,
поэтому merged по 72-прогонному default-run (одна all-on сборка) физически равен 12/34.
Для M2/M6 CG-09 используется отдельный **config-matrix merged** прогон
[`sim/run_cfg_cg09.sh`](../../../../../sim/run_cfg_cg09.sh): core UVM (xsim 2023.2)
собирается на build-local RTL-копиях из `sim/run_cfg.sh` (repo RTL не меняется) и
запускается `bpu_safe` с `BPU_COV_VERBOSE`; `xsim.covdb` мержатся `xcrg`.

```bash
# prerequisite: build-local RTL copies from run_cfg.sh (already present after M6 matrix)
bash scr1/sim/run_cfg.sh -c "CFG-01 CFG-02 CFG-03 CFG-04 CFG-05 CFG-06 CFG-07 CFG-08 CFG-09 CFG-10 CFG-11 CFG-12 CFG-RAS8" --no-build
# 13 configs: 6 all-on + off/partial CFG-02..08 (default IDS); ~3.5 min at -p 3
bash scr1/sim/run_cfg_cg09.sh -p 3
# evidence: scr1/build/cfg_uvm/cg09_summary.txt,
#           scr1/build/cfg_uvm/report/xcrg_func_cov_report.txt
```

**Конфиги (13/13 PASS, `UVM_ERROR : 0`, RM-01 0 mismatches, `failures=0` exit gate):**
all-on **CFG-01, CFG-09, CFG-10, CFG-11, CFG-12, CFG-RAS8** + off/partial **CFG-02**
(all off), **CFG-03** (BTFN only), **CFG-04** (BTFN+BHT), **CFG-05** (BTFN+BHT+RAS),
**CFG-06** (BTFN+BTB), **CFG-07** (BTFN+BTB+IBTB), **CFG-08** (BTFN+BTB+RVIUN+RVCLO).
Каждый прогон — `bpu_safe` (667 инструкций), per-config `BPU_COV_CG id=CG-09 …
samples=1` (per-config `bins=13/34` — округлённая оценка модели, не число бинов merged;
merged считается только по xcrg).

**Merged xcrg — 31/34 бинов:**

| Coverpoint / cross | Covered/Expected | Бины |
|---|---:|---|
| `cp_bpred` | 2/2 | off (CFG-02), on (CFG-03/…/all-on) |
| `cp_dynamic` | 2/2 | off (CFG-02/03), on (CFG-04/…) |
| `cp_ras` | 2/2 | off (CFG-02/03/04), on (CFG-05/…) |
| `cp_btb` | 2/2 | off (CFG-02/03/04/05), on (CFG-06/…) |
| `cp_ibtb` | 2/2 | off (CFG-02..06), on (CFG-07/08/…) |
| `cp_bht_size` | 4/4 | 16/128/1024/4096 (CFG-10/09/01/11) |
| `cp_btb_size` | 3/3 | 16/64/256 (CFG-10/09/01) |
| `cp_ras_depth` | 3/3 | 2/4/8 (CFG-10/01/CFG-RAS8) |
| `cp_queue_depth` | 2/2 | 2/4 (CFG-12/01) |
| `x_bpred_dynamic` | 3/4 | `(0,0)` CFG-02, `(1,0)` CFG-03, `(1,1)` CFG-01/04/…; **uncovered `(0,1)`** |
| `x_bpred_btb` | 3/4 | `(0,0)` CFG-02, `(1,0)` CFG-03, `(1,1)` CFG-06; **uncovered `(0,1)`** |
| `x_bpred_ras` | 3/4 | `(0,0)` CFG-02, `(1,0)` CFG-03, `(1,1)` CFG-05; **uncovered `(0,1)`** |

- **Закрыто 11 достижимых бинов** (было 20/34 → 31/34): 5 off-CP (`bpred=0`,
  `dynamic=0`, `ras=0`, `btb=0`, `ibtb=0`) и 6 cross-бинов `(0,0)`/`(1,0)` в трёх
  `x_bpred_*`; size/queue/RAS-бины были закрыты и остаются 9/9 CP.
- **Осталось 3 structural cross-бина** `(bpred=0) × {dynamic,btb,ras}=1` — недопустимые
  комбинации enable (структуры требуют `SCR1_BPRED_EN`); proposed waiver (не одобрен),
  см. таблицу Proposed waivers. Достижимый максимум = **31/34**.
- **Как off-конфиги стали элаборироваться/проходить:** `tb/uvm/core/tb_top.sv` —
  structure-specific пробы под тем же `` `ifdef ``, что и RTL; отсутствующие сигналы
  tied to `0` (не X). RM-01 монитор (`bp_pred_pkg.sv`) конфигурационно-осведомлён через
  `bp_cfg.en_*` (заполняется в `tb_top` из `SCR1_BP*`): для выключенной структуры её
  training/query проверки пропускаются, модель остаётся пустой; остальные проверки
  выполняются (12.3k–19.9k checks/config, 0 mismatches). Полный core SVA
  (`bp_core_assertions`) инстанцируется только на all-on (`TB_BP_CORE_SVA_FULL`):
  6 all-on конфигов дают `BPU_SVA_SUMMARY CORE failures=0`; CFG-02..08 идут без SVA
  (`sva_state=disabled`). **CG-09 sweep проверяет coverage/PASS/RM-01; полный SVA —
  default all-on и all-on конфиги.**
- **4-state xsim нюанс CFG-06/07/08:** при BTB on / DYNAMIC off RTL-сигналы
  `btb_bht_valid_fetch/btb_bht_taken_fetch` не драйвятся (0 в 2-state Verilator, X в
  4-state xsim). X через `btb_dir_ok → btb_steer_req → imem_addr_next` ломал прогон
  (`dut=x`, core mismatches); в `tb_top.sv` они tied to `0` TB-only `force` под
  `` `ifdef SCR1_BP_BTB / `ifndef SCR1_BP_DYNAMIC ``; repo RTL не изменён. Детали —
  [`bpd_docs/config_matrix.md`](../../../../../bpd_docs/config_matrix.md) §3.6.
- **Default-run (72 прогона) ≠ config-matrix merged:** default-run CG-09 = 12/34
  (одна all-on точка), merged — 31/34. В таблице выше и в TOTAL оставлен default-run
  12/34; M2-цель по CG-09 считать по config-matrix merged (31/34; 3 structural —
  proposed waivers, не одобрены). Перезапуск `core/run_cov.sh` (72 прогона: 54 обычных +
  18 специальных, 63 уникальных hex) — 72/72 PASS, 0 UVM errors, 0 SVA failures, RM-01
  0 mismatches, 707/962 бинов, CG-09 12/34 (score 85.8847).

## Проверка L1/L2/SVA

- Core UVM: **72/72** прогонов покрытия PASS (см. выше), включая 4 теста цикла 4,
  `bpu_overlap_rvi`, 2 теста цикла 6, 3 C31 IRQ-теста, 6 benchmark-прогонов, 2 late-reset
  и 2 I-side wait прогона; `BPU_SVA_SUMMARY CORE failures=0` и `sb_l2 0 mismatches` во всех.
- L2 lock-step (Verilator, `sim/bpu_l2/run_l2.sh -b build/l2 -t build/bpu_tests`, default
  `FULL_TRAPS=1`): **58/58 PASS** full-trap, **58/58 memory images identical**,
  включая `bpu_trap`, `bpu_trap_p2`, `bpu_trap_q0`, `bpu_trap_q4`, `bpu_overlap_rvi`, `bpu_redirect_prio`,
  `bpu_irq_soft/ext/timer`
  и три `bpu_trap_misalign*` (по 1 trap-record, handler-поток сравнивается полностью,
  `a0==0`). `+SB_ALLOW_DUT_TRAP` нужен только core UVM legacy-ISS; L2 его не требует.
- Wait-state sweep (`run_l2_sweep.sh`): **dmem 6×58 = 348/348 PASS** (full-trap + memory,
  6 паттернов; C31 `bpu_irq_*` — 56-й/57-й/58-й тесты; cycle-6 — 54-й/55-й). Imem: текущий
  полный 6×58 = **345/348** (57/58 тестов × 6 = 342/342; `bpu_overlap_rvi` FAIL 3/6:
  `55555555`, `AAAAAAAA`, `00000000` — **D-01/OI-11**, baseline RTL, report §5.1;
  `imem 348/348 (без дефектов)` не заявляется). Cycle-6 и C31 тесты проходят все 6 imem-паттернов
  (включая три проблемных). Исторически:
  полный 6×48 = 288/288 на 48-тестовом наборе (после TB `imem_hready` fix, A-028 hold-ветка
  exercised) + подмножество цикла 4 **6×4 = 24/24 PASS** (`bpu_redirect_occ`, `bpu_trap_q0`,
  `bpu_trap_q4`, `bpu_misfetch_occ`).
- L1: `bp_smoke` перезапущен — PASS (2568 checks, 0 mismatches, `BPU_SVA_SUMMARY L1
  failures=0`); RTL baseline не тронут (`bpd@8b25359`, RTL идентичен `a5a8128`/`e733db5`).
  ISA: `ALLOW_COMMIT_MISMATCH=1 sim/bpu_l2/run_isa.sh -b build/l2` → **56/56 PASS**
  (full-trap compare, 0 mismatches, memory images идентичны).

## Ограничения

1. `Coverage Score` xcrg — не доля бинов; M2-гейт считать по `covered/(total-waived)`
   и списку remaining/waivers, а не по score.
2. CG-09 config-matrix запущен (13 сборок, merged 31/34; 3 structural — proposed
   waivers, не одобрены; default-run 12/34 не смешивается); CG-10 benchmark в этом
   дереве не запускался (остаётся M5). Core SVA для off-конфигов не инстанцируется
   (полный набор — на all-on/default); CG-09 sweep проверяет coverage/PASS/RM-01.
3. CG-11: `late` реализован хуком `+LATE_RESET_AT_END`; закрыты `late`, `warm×late`,
   `late×trained`, `late×steered`; `late×clean` структурно недостижим (proposed waiver),
   `early/mid` + x_free закрыты.
4. I-side wait-state: TB-баг `imem_hready` (default 1 в DATA при ack=0) исправлен
   TB-копией `tb/uvm/core/scr1_memory_tb_ahb.sv`; `+IMEM_STALL` теперь работает
   (core `req_no_ack>0`, A-028 hold-ветка покрыта, fails=0), исторически L2 imem 288/288;
   текущий полный imem 6×58 = 345/348 (57/58 тестов ×6 = 342/342; `bpu_overlap_rvi` 3/6 —
   D-01/OI-11; новые тесты цикла 6 проходят все 6).
   `dmem×yes` — proposed waiver; `imem×yes` в `x_stall_flush` — remaining; `imem_stall`/
   `both` закрыты. `imem×yes` в `x_stall_flush` остаётся remaining: при `q_ocpd_h>=8`
  в этой интеграции `req_fifo` моста пуст (fetch остановлен при заполненной очереди),
  поэтому `imem_wait` одновременно с flush while full не наблюдался; directed-тесты
  `bpu_imemflush` (32 фазы redirect) с 7 паттернами `+IMEM_STALL` дают max `q_ocpd_h=7`
  на redirect — не waiver, тайминг/хук не доказаны.
5. Waivers не ослабляют бины в модели: они остаются в `xcrg` как uncovered и учтены
   отдельной колонкой; итоговый raw bin% = 73.49%, adjusted (при принятии 138
   proposed waivers) = 85.80% по всем CG (707/824; default-run), 100% для CG-01/02/03/
   05/07/11/12/13, CG-04 98.5%, CG-06 99.0%, CG-08 97.3%, а для CG-09 — 31/31 = 100%
   по config-matrix merged (default-run 12/31 = 38.7%); CG-10 30.1% (`-a` 44/136;
   off-union 59/136 = `-a` 73 on + 8 off; off-only 25/136; default 72 on + 8 off = 57/136). Waivers не одобрены; M2 открыт.
