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
| 08 | `cg_ifu_if` | 7 / 3 | 39 | 39 | `head_consumed`, `imem_resp_vd`, `imem_wait`, `dmem_wait`, либо `q_flush_req` (событийная выборка, не каждый такт) | `q_ocpd_h` (слова = ceil/2), `fsm_fetch`, `handshake`, `imem_resp_vd`, `imem_wait`, `dmem_wait`, `entered_high`, `head_rvc/pc`, `q_flush_req`; `flush_while_full` = flush при `q_ocpd_h>=8` | реализовано; `imem_wait` включает штатное ожидание ответа (см. ограничения) |
| 09 | `cg_config` | 9 / 3 | 34 | 34 | один раз при создании модели (конфигурация сборки) | `ifdef` `SCR1_BPRED_EN/BP_DYNAMIC/BP_RAS_EN/BP_BTB/BP_IBTB`; размеры из `bp_cfg` (заполняется из `SCR1_*` в `tb_top`) | реализовано; один билд = одна точка конфигурации |
| 10 | `cg_perf` | 4 / 2 | 136 | 136 | один раз в `report_phase` (конец прогона) | `+BPU_WORKLOAD` (default `isa`), MPKI = 1000×mispredict/instret, IPC = instret/cycles; delta — при `+BPU_BASE_CYCLES` | реализовано частично: один прогон = один workload; delta без базы не набирается |
| 11 | `cg_reset_init` | 4 / 2 | 25 | 25 | снятие reset (`rst_n` 0→1); `after=x_free` — второй сэмпл того же события при известных выходах | pre-state по RM-01 до reset; `model_clean()`; X-free по валидным выходам и control-контексту (`btb_hit`, `bht_valid`, `ras_valid`, `ibtb_hit`, `bp_any_taken`, `bp_redirect_req`, …) | реализовано; в текущем flow только POR/early/clean; warm/mid/late — после T-C32 |
| 12 | `cg_err_neg` | 4 / 0 | 13 | 13 | trap (`exu_exc_req/take_exc/take_irq & exu_redirect`), `fence.i` (`exu_fencei & exu_redirect`), stall-события (`imem_wait`/`dmem_wait`) | `exu_exc_code` (11 ecall, 3 breakpoint, 2 illegal), `exu_trap_val`, инструкция по PC из истории `head_consumed` (класс illegal); `exu_fencei`; `imem_wait`, `dmem_wait` | реализовано; illegal_class — приближение; ebreak/illegal/misaligned/fence_i требуют тестов |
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
11. **CG-04/08/12 stall**: `imem_wait` = fetch активен, нет handshake и нет ответа
    (`fsm_fetch & ~handshake & ~imem_resp_vd`), т.е. включает штатную латентность
    ответа; `dmem_wait` = `pipe2dmem_req_o & ~dmem_hready`. Настоящий backpressure
    (wait-state sweep T-C27) в текущих прогонах не включался.
12. **CG-10**: одна точка на прогон; `cp_delta_cycles` требует `+BPU_BASE_CYCLES`.
    Бенчмарки (T-P01..P09) в core UVM не запускались; workload по умолчанию `isa`.

## Текущие результаты (xsim 2023.2, обновлено после реализации модели)

Команда:

```bash
OUT=/tmp/uvm_cov ./scr1/tb/uvm/core/run.sh build
for t in bpu_safe bpu_rvclo bpu_straddle bpu_ibtb bpu_trap bpu_alias_loop \
         bpu_rand1 bpu_entered_high bpu_ras bpu_btb_alias bpu_midword \
         bpu_rvc_loop bpu_indirect bpu_bht_weak bpu_rand2; do
  OUT=/tmp/uvm_cov ./scr1/tb/uvm/core/run.sh run \
    "$PWD/scr1/build/bpu_tests/$t.hex" PRELOAD BPU_COV_VERBOSE > /tmp/uvm_cov_runs/$t.log
done
```

Все 15 прогонов: `UVM_ERROR=0`, `UVM_FATAL=0`, `BPU_SVA_SUMMARY CORE failures=0`,
`sb_l2`: `0 mismatches`; `run.sh` возвращает 0.

| Тест | Циклов | Instret | Mispred | Covered bins / 962 | Avg CG cov | SVA |
|---|---|---|---|---|---|---|
| `bpu_safe` | 697 | 668 | 3 | 334 (34,7%) | 49,30% | 0 |
| `bpu_rvclo` | 696 | 668 | 3 | 343 (35,7%) | 49,15% | 0 |
| `bpu_straddle` | 896 | 868 | 3 | 339 (35,2%) | 49,06% | 0 |
| `bpu_ibtb` | 186 | 124 | 11 | 398 (41,4%) | 54,14% | 0 |
| `bpu_trap` | 158 | 103 | 1 | 257 (26,7%) | 39,89% | 0 |
| `bpu_alias_loop` | 326 | 184 | 48 | 292 (30,4%) | 45,25% | 0 |
| `bpu_rand1` | 3499 | 3315 | 17 | 407 (42,3%) | 54,58% | 0 |
| `bpu_entered_high` | 108 | 78 | 5 | 321 (33,4%) | 45,35% | 0 |
| `bpu_ras` | 193 | 132 | 5 | 362 (37,6%) | 52,15% | 0 |
| `bpu_btb_alias` | 303 | 193 | 21 | 368 (38,3%) | 52,35% | 0 |
| `bpu_midword` | 106 | 78 | 4 | 314 (32,6%) | 45,06% | 0 |
| `bpu_rvc_loop` | 36107 | 24078 | 3 | 352 (36,6%) | 49,61% | 0 |
| `bpu_indirect` | 560 | 400 | 32 | 439 (45,6%) | 56,88% | 0 |
| `bpu_bht_weak` | 112 | 82 | 4 | 335 (34,8%) | 49,01% | 0 |
| `bpu_rand2` | 3298 | 2728 | 13 | 404 (42,0%) | 54,52% | 0 |

Числа выше — **на один прогон** (xsim не объединяет покрытие между отдельными
запусками; merged DB — задача M6). Ниже — лучший результат по каждому CG среди этих
15 прогонов (по числу покрытых бинов; в скобках — тест; `samples` — число событий
выборки в этом прогоне):

| CG | Covergroup | Лучший тест | Covered / total | CG cov (xsim) | samples | Ключевые попадания |
|---|---|---|---|---|---|---|
| 01 | `cg_pred_fetch` | `bpu_indirect` | 51 / 68 | 82,47% | 411 | все 9 классов (кроме части кроссов), BTB hit/miss, safe/unsafe, 5 dir_gate, steer/no_steer |
| 02 | `cg_head_predict` | `bpu_ibtb` | 52 / 92 | 74,27% | 30 | все 6 источников (вкл. `ibtb`, `ras`, `btb_cond`), все 4 action, steered/no |
| 03 | `cg_resolve_train` | `bpu_indirect` | 83 / 181 | 67,81% | 95 | 10 классов, BHT 5 состояний, transition-бины, BTB allocate/update/keep, mispred none/direction/return/indirect |
| 04 | `cg_steer` | `bpu_rand1` | 58 / 74 | 87,80% | 2978 | все 4 класса, commit/misfetch/aborted, rvc/pc1, queue_occ, entered_high |
| 05 | `cg_ras` | `bpu_indirect` | 50 / 100 | 67,73% | 411 | push/pop/none, depth 0..4, call/ret kinds, overflow/underflow; `wrong_path_update=yes` не набран |
| 06 | `cg_redirect` | `bpu_indirect` | 57 / 122 | 67,73% | 97 | exu_dir/ret/indirect, pred_head_taken, steer_misfetch, trap, all priorities; `flush`, `exu_target` — редко/не набраны |
| 07 | `cg_alias` | `bpu_btb_alias` | 18 / 40 | 59,82% | 66 | btb_same_idx 1/2/3+, bht_same_idx, same_word, hit/miss_tag, addr_dist |
| 08 | `cg_ifu_if` | `bpu_rand2` | 33 / 39 | 82,50% | 3290 | queue_occ 0..4, fetch_state 3, stall none/imem, entered_high, cross_word, pcoff, flush_while_full=no |
| 09 | `cg_config` | любой | 13 / 34 | 38,89% | 1 | только дефолтная конфигурация (все on, BHT 1024, BTB 256, RAS 4, Q 4) |
| 10 | `cg_perf` | любой | 5 / 136 | 8,06% | 1 | workload=`isa`, mpki-бин, ipc-бин; delta и остальные workload — вне этого flow |
| 11 | `cg_reset_init` | любой | 8 / 25 | 40,74% | 2 | por × early × clean; after=clean и x_free; warm/mid/late — вне flow |
| 12 | `cg_err_neg` | `bpu_trap` | 3 / 13 | 14,58% | 31 | ecall (trap_kind), imem_stall; illegal/ebreak/fence_i/misaligned — нужны тесты |
| 13 | `cg_ibtb` | `bpu_indirect` | 28 / 38 | 80,94% | 133 | indirect_jalr/cjr/cjalr/return/other, hit/miss, все 4 приоритета, alias, target_var, halfword_pc |

Наблюдения по осмысленности сэмплирования:
- `cg_pred_fetch`: 488 сэмплов на 698 циклов `bpu_safe` (≈ одно событие на fetch-word), а
  не каждый такт; `cg_redirect` — 14 сэмплов на 698 циклов; `cg_ifu_if` — 689 событий
  (потребления/ответы/ожидания), `cg_ras` — 670 (по потреблению головы), `cg_alias` — 210
  (retired control transfers).
- Целевые сценарии подтверждаются адресно: `bpu_rvclo` даёт `rvclo_low` (и `safe`),
  `bpu_straddle` — `rviun_straddle`, `bpu_safe` — `btb_safe`, `bpu_ibtb` — `ibtb_wins`
  и 100% `cp_ibtb_priority`, `bpu_trap` — `ecall`, `bpu_alias_loop` — `exu_and_bpu` и
  все 3 приоритета, `bpu_rand1` — все 4 класса steer и 8/10 BHT-переходов.
- `bpu_safe` без `+PRELOAD` (активная загрузка) также проходит; `run.sh` commit-check и
  возврат ошибок сохранены.

## Ограничения и что осталось до закрытия M2 (≥95% по CG-01..07/09/11..13)

Модель реализована полностью по структуре (13/13 CG, 84/84 CP, 39/39 cross); ни один
бин Appendix B не выброшен. Текущие проценты — это **фактические** hits на имеющихся
15 прогонах и без объединения; до ≥95% нужно:

1. **Объединение покрытия (merge)** по всем тестам/сидам и конфигурациям (xsim
   coverage DB или единый прогон-регрессия) — без merge каждый прогон показывает
   30–57% avg CG cov, хотя объединение уже сейчас покрывает ~45–50% бинов.
2. **CG-12 negative/illegal/trap**: нужны directed-программы с `ebreak`, illegal
   opcode/funct3, raw 0/FFFF, misaligned target/load/store, `fence.i`; сейчас есть только
   `ecall` (`bpu_trap`). Без них `cp_trap_kind.{ebreak,illegal,fence_i}`,
   `cp_illegal_class.*`, `cp_misaligned.*` не закрыть.
3. **CG-11 reset**: нужен mid-run reset test (T-C32) для `warm`, `mid`, `late`,
   `state_before.{trained,steered}`; текущий flow делает только POR до первой инструкции.
4. **CG-10 perf**: нужны benchmark-прогоны T-P01..P09 (workloads loops/pattern/callret/
   sort/mix/lfsr/stress/coremark/embench) и baseline cycles для `delta_cycles`
   (`+BPU_BASE_CYCLES` или автоматический BPU-off прогон). Сейчас только `isa` и
   mpki/ipc; `cp_delta_cycles` и 9/10 workload пусты.
5. **CG-09 config**: нужны сборки матрицы конфигураций (§9): выключенные `SCR1_BPRED_EN/
   BP_DYNAMIC/BP_RAS_EN/BP_BTB/BP_IBTB`, размеры BHT 16/128/1024/4096, BTB 16/64/256,
   RAS 2/4/8, queue 2/4. Один билд даёт одну точку; бины `off` и других размеров не
   достижимы без matrix-прогонов.
6. **CG-08/CG-04 stall**: нужен wait-state sweep (T-C27, `imem_req_ack_stall`/
   `dmem_req_ack_stall`), чтобы набрать `dmem`/`both`, `flush_while_full=yes`, реальные
   `imem_wait` backpressure-события.
7. **CG-05 wrong-path RAS**: нужен directed-тест с call/return на неверном пути после
   mispredict до retire (T-B08/T-C30-подобный core-сценарий), чтобы набрать
   `cp_wrong_path_update=yes`; `push_and_pop` — waiver для core-уровня (или L1-покрытие).
8. **CG-06**: `exu_target` (ошибка цели прямого перехода) в этом RTL недостижим — waiver
   с кодовым аргументом; `flush`/`trap` и `exu_and_bpu × reason` расширить directed-
   сценариями (fence.i/mret, одновременный EXU-mispredict и head-redirect/steer).
9. **CG-07 alias**: нужны программы с 3–4+ сайтами на одном BTB-индексе и 3–5+ на одном
   BHT-индексе, с чередованием hit/miss по тегу и разными `addr_dist` (в т.ч. ≥4K);
   сейчас `bpu_btb_alias`/`bpu_alias_loop` дают 18/40.
10. **CG-13 IBTB**: нужны 3+ различных цели у одного indirect-сайта, 2+ сайта на одном
    IBTB-индексе (3..4 и ≥5), halfword-PC (pc[1]=1) — часть уже в `bpu_indirect`; для
    полного покрытия — directed `bpu_ibtb`/`bpu_indirect` расширение.
11. **CG-01/02/03/04/05 cross-бины** с недостижимыми комбинациями (см. отклонения и
    анализ достижимости): оформить waiver-лог с обоснованием (call/ret×not_taken,
    steer×dir_not_taken, rvc/pc1×class, push_and_pop, target mispredict и т.п.) после
    подтверждения кодом/формалом; оставшиеся достижимые — добить random-сидами и
    directed-тестами (consecutive words, back-to-back transfers, alias).
12. **CG-08/CG-10**: по CO-01 сэмплируются core-уровнем; CG-10 остаётся частичной до
    M5 (benchmark suite).
13. **Объединённый отчёт/waiver-лог** и проверка достижимости каждого бина (M6) —
    следующий шаг после merge; текущий отчёт честно показывает `covered_bins` и
    `BPU_COV_CP` по каждому CP/cross.
