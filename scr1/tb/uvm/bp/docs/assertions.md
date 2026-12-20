# SVA-утверждения BPU-A-001..036 и их интеграция

[Обзор окружения](./environment.md) · [План верификации §6](../../../../bpd_docs/verification_plan.md) · [Моменты выборки](./timing.md) · [Общий харнесс](./tb/bp_pred_harness.md)

Набор реализует все 36 утверждений плана (§6.2) с парными cover-свойствами и
процедурными счётчиками попаданий. RTL baseline `bpd@8b25359` не изменялся: все новые
наблюдения — пассивные пробы в `pred_if.sv` и `tb_top.sv`; на L1 используются `bp_if` и
`bp_state_if`.

## Состав файлов

| Файл | Роль |
|---|---|
| [`bp_assertions.sv`](../bp_assertions.sv) | Модуль `bp_assertions` (L1): BPU-A-001..011, A-019, A-031, A-032 |
| [`bp_core_assertions.sv`](../bp_core_assertions.sv) | Модуль `bp_core_assertions` (ядро): BPU-A-012..018, A-020..030, A-032 (квалификация retired-indirect), A-033..036 |
| [`bp_sva_pkg.sv`](../bp_sva_pkg.sv) | Directed-тест `bp_sva_directed` и последовательность `bp_sva_seq` для L1 (не меняет `bp_pkg.sv`/`bp_smoke`) |
| [`pred_if.sv`](../pred_if.sv) | Добавлены observation-only пробы IFU/EXU/IMEM/RVFI для core-утверждений |
| [`core/tb_top.sv`](../../core/tb_top.sv) | `assign` проб и инстанцирование `u_bp_core_assertions` |
| [`bp/tb_bp_top.sv`](../tb_bp_top.sv) | Инстанцирование `u_bp_assertions` |
| [`bp/run.sh`](../run.sh), [`core/run.sh`](../../core/run.sh) | Компиляция assert-модулей, `tee` лога, возврат кода ошибки при `BPU_SVA_SUMMARY ... failures!=0` |

## Моменты выборки и семантика

- **L1.** Все свойства — `@(posedge clk) disable iff (!bp.rst_n)`; SVA и процедурные
  счётчики снимают **preponed**-значения (входы, поданные `bp_driver` на `negedge`, и
  состояние регистров до фронта). Обновления таблиц на фронте проверяются на следующем
  такте через `|=>`/`$past`. Условие «после снятия сброса» — `$past(!bp.rst_n)`.
  Содержимое таблиц читается через `bp_state_if` (плоские срезы), выходы — через `bp_if`.
- **Ядро.** Все свойства — `@(posedge clk) disable iff (!pred.rst_n)` по пробам
  `pred_if`, которые назначаются в `tb_top` из существующих сигналов IFU/EXU/pipe без
  драйверов. Комбинационные запросы/решения (`btb_steer_req`, `bp_redirect_req`,
  `bp_steer_commit/misfetch`, `bp_mispredict`, `exu_redirect`) проверяются на том же такте;
  последствия (`head_pc`, `q_rptr`, `straddle_pend`, `entered_high`, `new_pc_unaligned`,
  указатель очереди после flush) — на следующем.
- **Вспомогательные регистры.** Из-за ограничений xsim 2023.2:
  - `$past()` от среза упакованного 2D-массива в L1 ненадёжен — для политики RAS (A-019)
    используются функции поэлементного сравнения полного массива;
  - `$past()` от массива с переменным индексом в A-006 заменён на снимок предыдущего
    такта (`prev_bht_*`);
  - вложенный `$past($past(...))` не поддерживается — для сверки с RVFI-потоком (A-030)
    используются задержанные регистры `instret_d1/d2`, `rst_d1/d2`;
  - для A-014 реализован независимый теневой FIFO запрос→ответ (`sh_*`), с которым
    сверяется голова steer-FIFO DUT на каждом ответе.

## Fallback по cover-свойствам (xsim 2023.2)

`cover property` в xsim 2023.2 **не исполняется**: при `xelab` выдаётся
`WARNING: [XSIM 43-4127] The "System Verilog Cover" is not supported yet for simulation.
The statement will be ignored`. В соответствии с планом (A-07/A-08, §5.4) в исходниках
сохранены `cover property` с теми же условиями (для формальных/покрытийных инструментов),
а в симуляции роль cover-счётчиков выполняют процедурные `hits`-счётчики в `always`-блоке
каждого модуля. Они печатаются в `final` строками:

```
BPU_SVA_SUMMARY L1 failures=N
BPU_SVA_COVER L1 BPU-A-xxx hits=K fails=F
BPU_SVA_DETAIL L1 ...
BPU_SVA_SUMMARY CORE failures=N
BPU_SVA_COVER CORE BPU-A-xxx hits=K fails=F
BPU_SVA_DETAIL CORE ...
BPU_SVA_PERF CORE cycles=... instret=... branch_jump=... mispredict=...
```

Счётчик `hits` инкрементируется, когда сценарий-предусловие свойства реально наблюдался
(для импликаций — при истинном предусловии, для сценариев покрытия — на соответствующем
событии); `fails` — число срабатываний `assert property ... else $error(...)`.
`run.sh` после прогона проверяет лог и завершается с ненулевым кодом, если
`BPU_SVA_SUMMARY ... failures=[1-9]`.

## Таблица утверждений

Столбцы: **ID** → где проверяется (файл/модуль, ключевые сигналы) → формулировка →
закрытие (SVA / fallback) → cover-счётчик → результат на обязательных прогонах
(`bp_smoke`; `bp_sva_directed`; `bpu_safe`, `bpu_rvclo`, `bpu_straddle`, `bpu_ibtb` —
hits/fails).

| ID | Где (файл, сигналы) | Формулировка | Как закрыто | Cover/счётчик | Результат |
|---|---|---|---|---|---|
| BPU-A-001 | L1 `bp_assertions.sv`: `state.bht_valid`, `bp.bht_valid/bht_valid2`, `$past(!rst_n)` | После снятия сброса `valid` BHT и оба выхода чтения равны 0 | SVA | `cp_bpu_a_001` + `cov_l1[1]` | smoke 1/0; directed 3/0 |
| BPU-A-002 | L1: `state.btb_valid`, `bp.btb_hit` | После сброса BTB `valid=0` и `hit=0` | SVA | `cp_bpu_a_002` + `cov_l1[2]` | 1/0; 3/0 |
| BPU-A-003 | L1: `state.ras_valid/ras_ra`, `bp.ras_valid/ras_data_o` | После сброса RAS пуст, top=0 | SVA | `cp_bpu_a_003` + `cov_l1[3]` | 1/0; 3/0 |
| BPU-A-004 | L1: все выходы `bp_if`; поля данных — только при `hit/valid`; `$isunknown` | Нет X/Z на выходах предсказателя после сброса и при валидных данных | SVA (fallback: хит-счётчик по валидным выходам) | `cp_bpu_a_004` + `cov_l1[4]` | 3/0; 31/0 |
| BPU-A-005 | L1: `state.bht_valid`, `bp.bht_valid*`; `$past(valid)&~valid` | `valid` BHT «залипает» до сброса; выход `valid` равен хранимому | SVA | `cp_bpu_a_005` + `cov_l1[5]` | 1/0; 8/0 |
| BPU-A-006 | L1: `state.bht_sat`, `bp.bht_upd_*`; снимок `prev_bht_*` | Насыщение 11/00 без переноса; обычный шаг ±1 | SVA (`sat11`, `sat00`, `step`) | `cp_bpu_a_006` + `cov_l1[6]`, детали `sat11/sat00` | smoke 0; directed 2/0 (sat11=1, sat00=1) |
| BPU-A-007 | L1: `bp.bht_rindex*`, `state.bht_valid/sat` | `valid` = хранимый valid; `taken` = MSB счётчика (оба порта) | SVA | `cov_l1[7]` | 1/0; 8/0 |
| BPU-A-008 | L1: `bp.bht_upd_vd`, `state.bht_valid/sat` | Первое обновление необученной записи: `valid=1`, `10` при taken, `01` при not-taken | SVA | `cov_l1[8]`, детали taken/nt | 1/0 (только taken); 2/0 (1/1) |
| BPU-A-009 | L1: `bp.btb_query_pc`, `state.btb_valid/tag`, `bp.btb_hit` | `btb_hit` ⇔ `valid & tag==PC[31:10]` по индексу слова | SVA (равенство) | `cp_bpu_a_009` + `cov_l1[9]`, tag-miss | smoke 0; directed 4/0 (tag_miss=3) |
| BPU-A-010 | L1: `bp.btb_target/safe/is_cond/rvclo/bht_index`, `state.btb_*` | При hit поля равны хранимой записи | SVA | `cp_bpu_a_010` + `cov_l1[10]` | 0; 4/0 |
| BPU-A-011 | L1: `bp.btb_upd_*`, `state.btb_valid/tag/target/...` | Обновление только по импульсу train; пишется ровно адресованная запись с полями (включая `bht_index=PC[10:1]`) | SVA (нет spurious valid; one-entry; поля) | `cp_bpu_a_011` + `cov_l1[11]` | 1/0; 3/0 |
| BPU-A-012 | Ядро `bp_core_assertions.sv`: `btb_steer_req`, `btb_hit/safe/rvclo/is_cond`, `bht_valid2/taken2`, `entered_high`, `handshake`, `fsm_fetch`, `pc_new_req_i2`, `straddle_pend`, `exu_redirect` | `steer_req` ⇔ hit & steerable (`safe` или `rvclo&~entered_high`) & dir_ok & handshake & fsm_fetch & ~redirect & ~straddle_pend | SVA (обе импликации) | `cp_bpu_a_012` + `cov_c[12]`, детали safe/rvclo | safe 200/0; rvclo 200/0; straddle 0; ibtb 0 |
| BPU-A-013 | Ядро: `btb_steer_req`, `q_flush_req`, `bp_steer_commit/misfetch`, `q_steered*_head`, `head_consumed`, `btf_is_branch` | Steer не флашит очередь; слово ветви доставляется к голове с маркером и коммитится/misfetch | SVA (2 свойства) | `cp_bpu_a_013` + `cov_c[13]` | 198/0; 198/0; 198/0; 5/0 |
| BPU-A-014 | Ядро: `sh_*` (теневой FIFO), `steer_resp/rvclo/straddle/unal`, `straddle_tgt_unal_resp`, `q_wr_en/full/none`, `q_wptr`, `q_steered*_vec` | Флаг steer привязан ровно к слову запроса: голова FIFO совпадает с теневым FIFO; маркеры записи в очередь равны флагам ответа (full — обе половины, HI — записанная) | SVA + теневой FIFO | `cp_bpu_a_014` + `cov_c[14]` | 200/0; 200/0; 199/0; 10/0 |
| BPU-A-015 | Ядро: `bp_redirect_req`, `head_consumed/vd/err`, независимый декод `head_instr`, `bp_any_taken/target`, `pc_new_req_i2/i2`, `btf_taken`, `bp_steer_misfetch` | Редирект по предсказанию taken только для валидной управляющей инструкции на голове; для misfetch — not-taken; цель = `any_target`/seq | SVA | `cp_bpu_a_015` + `cov_c[15]` | 10/0; 10/0; 10/0; 22/0 |
| BPU-A-016 | Ядро: `bp_steer_misfetch`, `bp_predict_taken/any_taken`, `pc_new_i2`, `bp_seq_pc`, `head_pc/rvc` | Steered-голова с предсказанием not-taken редиректит на последовательный PC с учётом RVC (+2/+4) | SVA | `cp_bpu_a_016` + `cov_c[16]` | **покрыто `bpu_misfetch`**: hits=1, fails=0; 82 инструкции, 117 циклов, 0 mismatches, SVA failures=0 |
| BPU-A-017 | Ядро: `exu_redirect`, `bp_redirect_req`, `btb_steer_req`, `btb_straddle_arm`, `straddle_apply`, `pc_new_i2 == exu_redirect_pc` | EXU-редирект подавляет предсказательный редирект/steer в том же такте и выигрывает цель | SVA | `cp_bpu_a_017` + `cov_c[17]`; деталь conflict | 4/0; 4/0; 4/0; 12/0 |
| BPU-A-018 | Ядро: `exu_redirect`, `exu_queue_vd`, `branch/jump_req`, `mispredict`, `jb_taken/new_pc`, `exu_pc`, `instr_rvc`, `exu_redirect_pc` | Цель редиректа промаха = взятая цель или последовательный PC (RVC-aware), адрес полуword-выровнен | SVA | `cp_bpu_a_018` + `cov_c[18]`, детали taken/seq | 3/0; 3/0; 3/0; 11/0 |
| BPU-A-019 | L1: `bp.ras_*`, `state.ras_valid/ra`; функции сдвига | Согласованность top/valid; push/overflow/pop/pop-empty/push+pop/flush по политике §2.4(8) | SVA (6 свойств + функции) | `cp_bpu_a_019` + `cov_l1[19]`, детали push/pop/pushpop/pop_empty/flush/overflow | smoke 2/0 (push,pop); directed 13/0 (все 6 сценариев) |
| BPU-A-020 | Ядро: `ras_push/pop`, `head_consumed/err`, `exu_redirect`, независимый декод call/return, `ras_valid` | Push только на call, pop только на return при валидном top; call/return без redirect обязаны push/pop | SVA (4 свойства) | `cp_bpu_a_020` + `cov_c[20]`, детали call/ret | 2/0; 2/0; 2/0; 14/0 |
| BPU-A-021 | Ядро: `head_consumed`, `head_pc/rvc`, `exu_redirect`, `exu_queue_vd`, `exu_pc`, `bp_redirect_req`, `bp_steer_commit`, `btf_pc`, `bp_any_target`, `bp_seq_pc` | Тень head PC: потреблённая на голове инструкция на следующем такте имеет тот же PC в EXU (`exu_pc`); правила next-state (seq/commit/redirect/exu/stable) | SVA (6 свойств) | `cp_bpu_a_021` + `cov_c[21]`, commit | 668/0; 668/0; 868/0; 124/0 |
| BPU-A-022 | Ядро: `q_ocpd_h`, `q_is_empty`, `q_rptr/wptr/next`, `q_flush_req`, `pc_new_req_i2` | Занятость ≤ числа полуслов, пусто ⇔ 0; flush/redirect сбрасывает указатели и валидность | SVA (3 свойства) | `cp_bpu_a_022` + `cov_c[22]`, max_q_occ | 14/0; 14/0; 14/0; 34/0 (max occupancy 8) |
| BPU-A-023 | Ядро: `bht_upd_vd/index/taken`, `instret`, `exu_queue_vd`, `branch/jump_req`, `exu_exc_req`, `exu_bp_index`, `exu_pc`, `jb_taken` | Обучение BHT только на завершённых условных ветвях (без trap); индекс = перенесённый с выборки и = PC ветви; исход = фактическое направление | SVA (4 свойства) | `cp_bpu_a_023` + `cov_c[23]`, taken/nt | 202/0; 202/0; 202/0; 10/0 |
| BPU-A-024 | Ядро: `btb_upd_*`, `instret`, `exu_exc_req`, `jb_taken/new_pc`, `branch/jump_req`, `sum2_op`, `exu_pc`, `instr_rvc` | BTB обновляется только на завершённых взятых прямых переходах (cond taken / direct jump), не на not-taken/return/indirect/trap; поля `target/safe/is_cond/rvclo` верны | SVA (3 свойства) | `cp_bpu_a_024` + `cov_c[24]`, cond/jump | 204/0; 204/0; 204/0; 10/0 |
| BPU-A-025 | Ядро: `mispredict`, `jb_taken/new_pc`, `exu_bp_predicted_taken`, `exu_bp_ras_vd/target`, `exu_bp_ibtb_vd/target`, `exu_queue_vd` | `mispredict` = (направление не совпало) & ~(совпала цель RAS) & ~(совпала цель IBTB); маски подавляют ложный target-mispredict; неверная взятая цель RAS даёт промах | SVA (4 свойства) | `cp_bpu_a_025` + `cov_c[25]`, исправные/ras_hit/ibtb_hit | 209/0; 209/0; 209/0; 29/0 |
| BPU-A-026 | Ядро: события предсказателя, `exu_queue_vd`, `mprf_w_req`, `csr_w_req`, `dmem_wr`, `instret`, `csr_access_init` | При predictor-only активности (EXU пуст) нет архитектурных записей; записи GPR/CSR/DMEM возможны только при валидной инструкции в EXU | SVA (4 свойства) | `cp_bpu_a_026` + `cov_c[26]`, pred_only_idle | 211/0; 211/0; 408/0; 47/0 (idle=4..12) |
| BPU-A-027 | Ядро: EXU branch-mispredict redirect, `bp_redirect_req`, `pc_new_req_i2`, `q_is_empty`, `head_consumed` | Нет цикла редиректов: после EXU-редиректа промаха следующий такт без редиректа (предсказательного/EXU), очередь пуста, голова не потребляется | SVA | `cp_bpu_a_027` + `cov_c[27]` | 3/0; 3/0; 3/0; 11/0 |
| BPU-A-028 | Ядро: `imem_req/ack/addr`, `imem_resp_received`, `imem_pend_cnt`, `handshake`, `pc_new_req_i2`, `stop_fetch` | Ответ IMEM требует незавершённого (или того же такта) запроса; запрос без ack удерживается с неизменным адресом, **кроме** redirect/stop в том же **или следующем** такте (непринятый запрос легально заменяется); hold-ветка exercised I-side wait | SVA (2 свойства) | `cp_bpu_a_028` + `cov_c[28]`, hs/req_no_ack | 487/0; 486/0; 684/0; 169/0; default `req_no_ack=0`; I-side wait `req_no_ack>0` (`bpu_safe` 473, `bpu_ras` 136/124, burst 14604), fails=0 |
| BPU-A-029 | Ядро: `btb_steer_req \| btb_straddle_arm`, `pc_new_req_i2`, `exu_redirect`, `straddle_pend`, `q_flush_req`, `stop_fetch` | Steer/arm не выдаётся для уже сброшенного слова / при pending-редиректе, остановке или отложенном straddle | SVA | `cp_bpu_a_029` + `cov_c[29]`, conflict | 200/0; 200/0; 199/0; 10/0 |
| BPU-A-030 | Ядро: локальные `perf_cycles/instret/branch/mispred`; `instret`, `exu_branch_req/jump_req`, `mispredict`, `rvfi_valid`, `instret_d1/d2` | TB-счётчики монотонны и согласованы с retired-потоком; `instret`-счётчик сверяется с независимым RVFI-потоком (задержка 2 такта) | SVA (4 свойства) + fallback-счётчики (т.к. `SCR1_BP_PROFILE` не включён в сборке) | `cp_bpu_a_030` + `cov_c[30]`, `BPU_SVA_PERF` | 667/0; 667/0; 867/0; 123/0 |
| BPU-A-031 | L1: `bp.ibtb_query_pc`, `state.ibtb_valid/tag/target`, `bp.ibtb_hit/target` | `hit` ⇔ valid & совпадение полусловного тега (PC[31:7], индекс PC[6:1]); цель = хранимая | SVA (2 свойства) | `cp_bpu_a_031` + `cov_l1[31]`, halfword/tag_miss | smoke 0; directed 5/0 (halfword_query=3, tag_miss=19) |
| BPU-A-032 | L1 `bp_assertions.sv`: `bp.ibtb_upd_*`, `state.ibtb_*`; ядро: `ibtb_upd_*`, `instret`, `jump_req`, `sum2_op`, `exu_exc_req`, `exu_pc`, `jb_new_pc` | L1: обновление только по импульсу train; ровно одна запись с индексом/тегом/целью. Ядро: источник — завершённый косвенный переход (jalr/c.jr/c.jalr, без trap), PC call-site и разрешённая цель | SVA (L1 2 свойства; ядро 3 свойства) | `cp_bpu_a_032` + `cov_l1[32]`/`cov_c[32]`, ind_upd | L1 1/0, 2/0; ядро 2/0; 2/0; 2/0; 14/0 |
| BPU-A-033 | Ядро: независимый декод `head_instr` (return/indirect/direct), `ras_predict_vd`, `ibtb_predict_vd`, `ras_valid/top`, `ibtb_hit/target`, `bp_any_taken/target`, `bp_redirect_req`, `btf_taken/pc` | Приоритет источников: RAS для return (бьёт IBTB даже при его попадании); IBTB только для не-return indirect hit; direct — BTFN/BHT; для не-управляющих инструкций нет предсказания/редиректа | SVA (7 свойств) | `cp_bpu_a_033` + `cov_c[33]`, ras/ibtb/direct/nonctrl | 670/0; 670/0; 870/0; 126/0 (ibtb=5 в ibtb) |
| BPU-A-034 | Ядро: `btb_straddle_arm`, `btb_hit/safe/rvclo/is_cond`, `bht_valid2/taken2`, `handshake`, `fsm_fetch`, `pc_new_req_i2`, `straddle_pend/tgt/unal`, `straddle_apply`, `fetch_pc`, `entered_high`, `straddle_tgt_unal_resp`, `new_pc_unaligned` | Arm только для класса rvi_unaligned (`~safe & ~rvclo`) с dir gate/handshake/no redirect; pending применяется на следующем handshake к сохранённой цели; флаг выравнивания (target[1]) попадает в `entered_high`/`new_pc_unaligned` | SVA (8 свойств) | `cp_bpu_a_034` + `cov_c[34]`, unaligned | safe 0; rvclo 0; straddle 398/0; ibtb 20/0 (unaligned=10) |
| BPU-A-035 | Ядро: `btb_steer_req`, `btb_rvclo_fetch`, `btb_hit`, `entered_high`, `handshake`, `fsm_fetch`, `pc_new_req_i2`, `bp_rvclo_pos/squash`, `q_steered_rvclo_head`, `head_rvc/pc`, `new_pc_unaligned`, `steer_unal_resp` | RVC-low steer только при `~entered_high` и отсутствии EXU-редиректа; маркировка по половинам корректна (high-half не коммитится); флаг выравнивания цели попадает в `entered_high`/`new_pc_unaligned` | SVA (5 свойств) | `cp_bpu_a_035` + `cov_c[35]`, unaligned/squash | rvclo 200/0; **`bpu_rvclo_odd` 4/0 (`A035[unaligned]=1`, squash=3, target[1]=1)**; rand1/3/4/5/6 `unaligned>0`; rand2 = 0 |
| BPU-A-036 | Ядро: `bp_rvclo_squash`, `bp_straddle_squash`, `bp_steer_commit`, `bp_rvclo_pos`, `bp_straddle_pos`, `q_rd_vd`, `q_rd_squash*`, `q_rptr/next`, `q_flush_req`, `head_pc/rvc`, `btf_pc` | rvc_low commit сдвигает rptr на +2 полуслова, straddle — на +3; squash только для взятой ветви нужного класса/половины; следующий head = цель ветви (не пропущенная половина); нет одновременных squash | SVA (7 свойств; при совпадении EXU-редиректа flush имеет приоритет, squash-сигналы игнорируются) | `cp_bpu_a_036` + `cov_c[36]`, rvclo/straddle | rvclo 198/0; straddle 198/0; ibtb 5/0 |

## Результаты обязательных прогонов (xsim 2023.2)

Команды:

```bash
./scr1/tb/uvm/bp/run.sh build
./scr1/tb/uvm/bp/run.sh run UVM_TESTNAME=bp_smoke
./scr1/tb/uvm/bp/run.sh run UVM_TESTNAME=bp_sva_directed
./scr1/tb/uvm/core/run.sh build
for t in bpu_safe bpu_rvclo bpu_straddle bpu_ibtb; do
  ./scr1/tb/uvm/core/run.sh run <repo-root>/pvo_verif_bpd/scr1/build/bpu_tests/$t.hex PRELOAD
done
```

| Прогон | RM/ISS | SVA failures | Код `run.sh` |
|---|---|---|---|
| L1 `bp_smoke` | PASS: 2568 проверок, 0 расхождений | 0 | 0 |
| L1 `bp_sva_directed` | PASS: 2967 проверок, 0 расхождений | 0 | 0 |
| core `bpu_safe` | PASS: 667 инструкций, 0 mismatches | 0 | 0 |
| core `bpu_rvclo` | PASS: 667 инструкций, 0 mismatches | 0 | 0 |
| core `bpu_straddle` | PASS: 867 инструкций, 0 mismatches | 0 | 0 |
| core `bpu_ibtb` | PASS: 123 инструкции, 0 mismatches | 0 | 0 |

Сводка cover-попаданий (hits/fails; `-` — ID не проверяется на этом уровне):

| ID | bp_smoke | bp_sva_directed | bpu_safe | bpu_rvclo | bpu_straddle | bpu_ibtb |
|---|---|---|---|---|---|---|
| A-001 | 1/0 | 3/0 | - | - | - | - |
| A-002 | 1/0 | 3/0 | - | - | - | - |
| A-003 | 1/0 | 3/0 | - | - | - | - |
| A-004 | 3/0 | 31/0 | - | - | - | - |
| A-005 | 1/0 | 8/0 | - | - | - | - |
| A-006 | - | 2/0 | - | - | - | - |
| A-007 | 1/0 | 8/0 | - | - | - | - |
| A-008 | 1/0 | 2/0 | - | - | - | - |
| A-009 | - | 4/0 | - | - | - | - |
| A-010 | - | 4/0 | - | - | - | - |
| A-011 | 1/0 | 3/0 | - | - | - | - |
| A-012 | - | - | 200/0 | 200/0 | - | - |
| A-013 | - | - | 198/0 | 198/0 | 198/0 | 5/0 |
| A-014 | - | - | 200/0 | 200/0 | 199/0 | 10/0 |
| A-015 | - | - | 10/0 | 10/0 | 10/0 | 22/0 |
| A-016 | - | - | - | - | - | - |
| A-017 | - | - | 4/0 | 4/0 | 4/0 | 12/0 |
| A-018 | - | - | 3/0 | 3/0 | 3/0 | 11/0 |
| A-019 | 2/0 | 13/0 | - | - | - | - |
| A-020 | - | - | 2/0 | 2/0 | 2/0 | 14/0 |
| A-021 | - | - | 668/0 | 668/0 | 868/0 | 124/0 |
| A-022 | - | - | 14/0 | 14/0 | 14/0 | 34/0 |
| A-023 | - | - | 202/0 | 202/0 | 202/0 | 10/0 |
| A-024 | - | - | 204/0 | 204/0 | 204/0 | 10/0 |
| A-025 | - | - | 209/0 | 209/0 | 209/0 | 29/0 |
| A-026 | - | - | 211/0 | 211/0 | 408/0 | 47/0 |
| A-027 | - | - | 3/0 | 3/0 | 3/0 | 11/0 |
| A-028 | - | - | 487/0 | 486/0 | 684/0 | 169/0 |
| A-029 | - | - | 200/0 | 200/0 | 199/0 | 10/0 |
| A-030 | - | - | 667/0 | 667/0 | 867/0 | 123/0 |
| A-031 | - | 5/0 | - | - | - | - |
| A-032 | 1/0 | 2/0 | 2/0 | 2/0 | 2/0 | 14/0 |
| A-033 | - | - | 670/0 | 670/0 | 870/0 | 126/0 |
| A-034 | - | - | - | - | 398/0 | 20/0 |
| A-035 | - | - | - | 200/0 | - | - |
| A-036 | - | - | - | 198/0 | 198/0 | 5/0 |

Дополнительные прогоны (не входят в обязательный набор, использованы для покрытия
редких сценариев): `bpu_entered_high`, `bpu_bht_weak`, `bpu_btb_alias`, `bpu_ras`,
`bpu_indirect`, `bpu_rvc_loop`, `bpu_midword`, `bpu_rand1..6` — все PASS, SVA failures=0.
Directed `bpu_rvclo_odd` (нечётная цель rvc_low): PASS, SVA failures=0,
`BPU_SVA_DETAIL CORE ... A035[unaligned=1 squash=3] ... A036[rvclo=3 ...]` — **A-035
directed gap закрыт** (ранее `A035[unaligned]=0` во всех directed).
Из деталей: `A017.conflict` (EXU-редирект одновременно с предсказательным событием)
наблюдался в `bpu_bht_weak` (2), `bpu_btb_alias` (1), `bpu_indirect` (1), `bpu_rand1/3/6` (1);
`A029.conflict` — в `bpu_indirect` (22), `bpu_rvc_loop` (3999); `A034.unaligned` —
в `bpu_ibtb` (10), `bpu_btb_alias` (14), `bpu_rand*`; `A035.unaligned` (цель rvclo на
нечётной половине) — в `bpu_rand1..6` (57..561); `bpu_rvc_loop` — 24 077 инструкций, 0
расхождений/SVA-отказов. `bpu_stress` в текущем core-окружении не доходит до конца за
500 us (42 442 инструкции, 0 mismatches, `done=0`), SVA-отказов 0; это вопрос таймаута
теста/окружения, не утверждений.

## Проверка «зубов» (мутации RTL во временной копии, вне репозитория)

RTL в `<repo-root>/pvo_verif_bpd` не менялся; мутации вносились в копии файлов в `/tmp` (скрипты мутаций не архивированы; описание шагов — в таблице ниже)
и собирались отдельно:

| Мутация | Где | Прогон | Результат |
|---|---|---|---|
| Убран предохранитель насыщения BHT (`if (sat_cur != 2'b11)`), счётчик taken переносится 11→00 | `/tmp/mut_l1/src/scr1_pipe_bht.sv` | L1 `bp_sva_directed` | `BPU-A-006: BHT counter wrapped above 11` (2 failures), `BPU_SVA_SUMMARY L1 failures=2` |
| Отключён squash для rvc_low (`q_rd_squash = 1'b0`), rptr идёт +1 вместо +2 | `/tmp/mut_core/src/scr1_pipe_ifu.sv` | core `bpu_rvclo` | `BPU-A-036: rvc_low commit did not skip the co-resident half (+2); rptr=3 next=4`, 2 SVA failure; дополнительно L2-scoreboard поймал 14 архитектурных расхождений |
| BTB обучается на всех взятых переходах (`btb_train_taken = jb_taken`), включая indirect/return | `/tmp/mut_core2/src/scr1_pipe_exu.sv` | core `bpu_ibtb` | `BPU-A-024: BTB update for non-taken/indirect/return/trap transfer` (14 SVA failure) |

## Ограничения, fallback'и и остатки

1. **Cover property** в xsim 2023.2 не исполняется (см. выше) — в симуляции используются
   процедурные счётчики; `cover property` оставлены в исходниках для инструментов, которые
   их поддерживают (формальные/покрытийные flow). Это планируемый fallback A-07/A-08.
2. **BPU-A-016 (steer misfetch)** — покрыто directed-тестом `bpu_misfetch` (hits=1, fails=0). Механизм — не BHT-алиас, а halfword/BHT-index bit1 mismatch: слово 0x2000 перекрывает RVI-ветвь T (safe, stored bht_index с bit1=0) и RVC-ветвь A в старшей половине (head PC 0x2002, индекс с bit1=1); цепочка BTB-steer через JAL забирает слово с entered_high и pc_new_req=0, A предсказывается NT на голове при taken на fetch → `bp_steer_misfetch`. Алиасный flip между fetch и head невозможен: MSB BHT меняет только mispredict-ветвь, её EXU-редирект флашит очередь в том же такте, что и BHT-write. Подробности — в шапке `bpu_misfetch.S`.

3. **BPU-A-028, ветка «запрос удерживается до ack» — ЗАКРЫТА (I-side wait fix, `1d5d84d`).**
   В default-прогонах `req_no_ack=0` (TB всегда ack). Корневая причина прежнего дедлока —
   **TB-баг** `scr1_memory_tb_ahb.sv`: `imem_hready` имел default `1` и в `DATA` при
   `imem_req_ack==0` не опускался в 0 (в отличие от dmem): мастер видел `HREADY=1/OKAY` и
   брал `HRDATA='x`. TB-only фикс — копия `tb/uvm/core/scr1_memory_tb_ahb.sv` (`imem_hready=0`
   по умолчанию, 1 в IDLE и в DATA при ack=1), используется core/L2/cfg/perf/codecov;
   `scr1/src/**` не изменён. Свойство `p_req_held` было over-constrained: при stall в такте T
   redirect/stop в T+1 легально заменяет непринятый адрес; consequent теперь допускает
   `pc_new_req_i2 || stop_fetch`, иначе требует `req && addr stable`. Результаты: исторически L2
   imem sweep 6×48 = **288/288 PASS** (и dmem 288/288); C31-baseline: **dmem 6×58 = 348/348**,
   **imem 6×58 = 345/348** (57/58 тестов × 6 = 342/342; `bpu_overlap_rvi` 3/6 — D-01/OI-11,
   см. п.10; cycle-6 `bpu_straddle_pair`/`bpu_misfetch_q4` и C31 `bpu_irq_soft/ext/timer`
   проходят все 6 паттернов, включая `55555555`/`AAAAAAAA`/`00000000`); исторически 54/55×6
   = 324/324 (6×55 = 327/330); исторически 315/318 (53 теста); core xsim
   `bpu_safe/ras/misfetch/trap` с
   `IMEM_STALL=55555555/AAAAAAAA/7FFFFFFF/00000000/1/3` PASS, `req_no_ack>0` (473/473/2/471/14604/7082;
   `bpu_ras` 136, with DMEM=1 124), `A-028 fails=0`; default `FFFFFFFF` бит-в-бит эквивалентен. Ветка **exercised, не вакуумна**.
4. **BPU-A-026**: проверяется отсутствие архитектурных записей при predictor-only
   активности (EXU пуст) и гейтирование записей валидной инструкцией; атрибуция записи
   конкретному предсказательному событию при одновременном retiring-инструменте
   невозможна по наблюдаемым сигналам (запись легитимна для retiring-инструкции).
5. **BPU-A-030**: счётчики `SCR1_BP_PROFILE` в дефолтной сборке не скомпилированы;
   эквивалент — TB-счётчики в assert-модуле, сверяемые с `instret` и независимым
   RVFI-потоком (`rip_vif.valid`), с печатью в `BPU_SVA_PERF`.
6. **BPU-A-013/A-014/A-036**: архитектурное отсутствие дублей/пропусков инструкций
   независимо обеспечивается L2 ISS-scoreboard (`sb_l2`); утверждения дополнительно
   фиксируют flush/маркеры/сдвиг указателя/цель следующей головы.
7. **BPU-A-032**: разделено на L1 (хранение/одна запись на импульс, цель) и ядро
   (квалификация «завершённый косвенный переход без trap», PC/цель).
8. `bpu_stress` не завершается за отведённый core-окружением таймаут (500 µs по умолчанию;
   см. выше) — не связано с SVA; в L2 stress проходит (302 576 инструкций). Для core UVM
   нужен увеличенный `TEST_TIMEOUT_NS`; coverage-регрессия `run_cov.sh` исключает stress.
9. **BPU-A-035 (target[1]=1 / unaligned)**: directed gap **закрыт** тестом
   `bpu_rvclo_odd`: low-half `c.bnez` → цель `word+2` (target[1]=1), BTB-entry rvclo=1;
   на последовательной выборке слова steer срабатывает с `btb_target[1]=1`, цель входит
   в high half (`entered_high=1`), `A035[unaligned]=1`, `fails=0` (5 SVA-свойств A-035
   активны, `A036[rvclo]`=3). Ранее было `A035[unaligned]=0` в `bpu_rvclo`/`bpu_safe`/
   `bpu_misfetch`; random (`bpu_rand1/3/4/5/6`) также даёт `unaligned>0` (rand2=0).
   **A-028 hold-ветка** также закрыта I-side wait fix (`req_no_ack>0`, fails=0);
   A-035/A-028 закрыты.

10. **D-01/OI-11 (OPEN, S2) — safe-class BTB steer при входе в слово с high half под I-side wait:**
    существующие SVA (36 ID, включая A-017/A-033/A-034/A-035/A-036/A-028) этот сценарий не
    ловят: `bpu_overlap_rvi` проходит default L2/core/X-sweep с `BPU_SVA_SUMMARY CORE failures=0`,
    но под `IMEM_PATTERN ∈ {55555555, AAAAAAAA, 00000000}` архитектурно расходится с ISS
    (imem **345/348**; affected tests = `bpu_overlap_rvi` only; cycle-6 и C31 тесты проходят
    все 6 паттернов; корень — `scr1_pipe_ifu.sv:1059`, у safe-класса нет `~entered_high_ff`).
    **Проверенный proposal фикса** (`scr1/bpd_docs/proposals/d01fix.patch`, изолированный worktree, НЕ применён)
    содержит опциональный блок: RM-01/A-012 обновлены на контракт `safe/rvclo ⇒ ~entered_high`
    (на fixed RTL `safe+entered_high` встречается 1453 hits в 11/67 прогонов, 0 fails — старый
    «safe: always» неверен), новая **A-037** (`hits=3 fails=0` в `bpu_overlap_rvi` под
    `IMEM_STALL=55555555`), FV-007/FV-014 обновлены; на 53-наборе fixed RTL: L2 53/53,
    imem 318/318, core 67/67, X 59/59, formal covers 17/17 + mut 2/2; coverage delta −3 бина
    (701/962). До approval owner/change order и re-baseline A-037/RM-обновление в main не
    добавлены. **Предложенная A-037 (пока НЕ добавлена в main как hard assertion, т.к. baseline RTL её нарушает):**
    `safe_class && btb_steer_req && entered_high |-> !btb_steer_req` / подавление safe-steer при
    `entered_high=1` до fix/decision design owner; после RTL-фикса добавить SVA + safe-аналог
    `bpu_entered_high`. До этого «36/36 SVA fail-free» не означает отсутствие дефекта; регрессия —
    `bpu_overlap_rvi` с I-side wait (`imem 345/348`; 57/58 ×6 = 342/342; affected tests =
    `bpu_overlap_rvi` only).

11. **D-02/OI-13 (OPEN, S2/S1) — SMC + `fence.i` stale BTB target:** существующие 36 SVA
    (включая A-017/A-025/A-033/A-034/A-035/A-036) не ловят уход fetch на старую BTB-цель после
    легального `sw`+`fence.i`: direct JAL/ветвь/RVC-low исполняют stale-инструкцию под shadow PC
    новой цели, при этом `bp_mispredict` direction-only (EXU не сравнивает BTB target — FV-016
    limitation). Подтверждено `bpu_smc_btb` (`scr1/bpd_docs/proposals/smc_diag`): CFG-01/06/15-03/15-21/15-22 L2 FAIL,
    CFG-02 PASS. После RTL-фикса (flush/invalidate BTB на `fence.i` **или** EXU target compare)
    добавить SVA (BTB invalid после `fence.i` / target-mismatch redirect) и регрессию
    `bpu_smc_btb*`; до решения owner диагностические тесты в default не входят. SMC в scope
    (ISA `fence_i` self-modifying); SMC-прототип `bpu_smc_rvc_p1` не интегрирован (709/962,
    137/116; зависит от stale BTB; на proposal fix A hit=0/+0 — не интегрировать). **Проверенный
    proposal фикса A** (`scr1/bpd_docs/proposals/D02_FIX.md`, не применён): BTB flush на `fence.i`
    (`btb_flush_i`, `valid_q<='0` приоритетно; `exu2ifu_fencei_o = exu_queue_vd &
    exu_queue.fencei_req`); SMC diagnostics `bpu_smc_btb*` 3/3 PASS на CFG-01/02/06/15-03/
    15-21/15-22; L2 55/55, core 69/69, coverage 707/962, X 61/61 (pre-C31); formal covers 17/17, mut 2/2/7/7;
    UVM-модель `btb_flush` обязательна с SMC-тестами; FV-016 limitation corrupt/non-SMC остаётся
    (вариант B не реализован). **Combined D-01+D-02 fix A + recovery** (`scr1/bpd_docs/proposals/{COMBINED.md,RECOVERY.md}`, не применён): A-037 1453 suppressed/0 fails, formal covers 17/17, mut 2/2/7/7; SMC regressions PASS; 55-set без recovery 704/962/138/120, imem 330/330; с `bpu_steer_rvc_misfetch` + special `bpu_overlap_rvi_imemwait0` — 56 тестов/71 прогон, 707/962/85.8847/138/117/85.80%, imem 336/336, core 71/71; тест PASS на baseline/combined; historical pre-C31 combined/recovery: 55-set без recovery 704/962/138/120; 58-set (+3 SMC) 58/58, imem 348/348, core 72/72, X 64/64, coverage 704/962; C31-baseline full integrated проверен: 62/77 (L2 62/62, imem 372/372, dmem 372/372, X 69/69, matrix 52/52, codecov 118/118; `INTEGRATED_C31.md`); optional `-a`: 78/78 → 710/962/86.0599/CG-10 44/136/114 remaining/86.17%; в минимальном 56/71 варианте X4 63/66, dmem 336/354, matrix/codecov 56 отдельно не перезапускались; pre-C31 full 59/74 (historical): 707/962/85.8847/138/117/85.80%, L2 59/59, imem 354/354, dmem 354/354, ISA 56/56, core 74/74, X 66/66 (+L1 130/0), matrix 52/52 (CFG-13 27/27), CG-09 13/13 (31/34), codecov 115/115; M5 fixed-RTL PASS (`lfsr` 51598, `mix` 26049, `stress` 352611; P01–P05 −20.67%, +stress −24.60%; `performance.md` §4a, при принятии заменить §4/claims).


B10 trace replay (Integrated/Verified; `B10.md`, `proposals/B10INT.md`) новых SVA не добавляет: `+BP_TRACE`
наблюдает leaf-порты только на чтение; replay-тест сравнивает outputs/scoreboard/таблицы (4-state `!==`)
и имеет negative controls (`+BP_TRACE_MUTATE`/`b10_mutate_trace.py`).

TP-064 / BPU-RISK-01 (RM-01 mutation controls, `+BP_MODEL_MUTATE`, `proposals/MUT.md`) новых SVA
не добавляет и SVA-«зубы» не заменяет: это negative-control мутации эталонной модели/сравнения
таблиц в L1 scoreboard (per-block `bht`/`btb`/`ibtb`/`ras`/`btfn` + table-compare `table_bht`/
`table_btb`/`table_ibtb`/`table_ras`; default off, +0 бинов); 3 ручные RTL-мутации SVA остаются
отдельными проверками. **RM-02 offline (`bpsim`) dropped by user — вне scope; RM-01↔RM-02
cross-model не заявляется.**
