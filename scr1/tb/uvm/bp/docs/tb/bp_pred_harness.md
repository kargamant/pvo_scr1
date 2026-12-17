# pred_if, bp_pred_monitor — общий харнесс предсказателя на уровне ядра

[Обзор окружения](../environment.md) · [Исходный код](../../pred_if.sv) · [bp_pred_pkg](../../bp_pred_pkg.sv) · [core/tb_top](../../../core/tb_top.sv)

Общий харнесс нужен для того, что нельзя проверить на листовых блоках: **head-предсказание,
ранний steer классов safe/rvc_low/rvi_unaligned, ворота `entered_high`, очередь и
приоритеты редиректов**. Эти правила живут в `scr1_pipe_ifu`, поэтому харнесс работает на
реальном закоммиченном ядре и наблюдает предсказатель через observation-only пробы.

## Как устроен

- `pred_if` — набор наблюдаемых сигналов (см. `pred_if.sv`): head PC/instr/rvc/vd/err,
  BTFN-выходы, BHT (head и fetch-side), BTB (fetch), IBTB (head), RAS (valid/top/push/pop/
  link), `bp_any_*`, `btb_steer_req`, `bp_steer_commit/misfetch`, `bp_redirect_req`, входы
  обучения, `exu_redirect`, `handshake`, `fsm_fetch`, `pc_new_req_i2`, `straddle_pend`,
  `entered_high`, `exu_pc`, `jb_taken`, `jb_new_pc`, `mispredict`.
- Все сигналы назначаются в `tb/uvm/core/tb_top.sv` из существующих сигналов
  `i_top.i_core_top.i_pipe_top.i_pipe_ifu` / `i_pipe_exu`; **драйверов предсказателя нет**,
  RTL не изменён.
- `bp_pred_monitor` входит в `bpu_env` (core UVM): получает `pred_vif` и `bp_cfg` через
  `uvm_config_db`, ведёт экземпляр `bp_ref_model`.
- `pred_if` не является драйвером: real EXU сам разрешает переходы, обучает таблицы и
  выдаёт редиректы; монитор лишь наблюдает и сверяет.

## Проверки (каждый такт, после `posedge + 1`)

| Проверка | Ожидание RM-01 |
|---|---|
| Обучение BHT | `bht_upd_vd/index/taken` = retired conditional branch (`instret & branch_req`) по `PC[BHT_IDX_W:1]`; несёт ли `exu_bp_index` тот же индекс |
| Обучение BTB | `btb_upd_vd/pc/target/safe/is_cond/rvclo` = retired taken direct transfer (взятая условная ветвь или прямой jump `PC_IMM`), поля выводятся из retire-состояния EXU |
| Обучение IBTB | `ibtb_upd_vd/pc/target` = retired indirect transfer (`REG_IMM`) с разрешённой целью |
| RAS push/pop/link | `ras_push` = call & `head_consumed` & `~exu_redirect`; `ras_pop` = return & `ras_valid` (RM) & `head_consumed` & `~exu_redirect`; `ras_link` = head PC + 2/4; декодирование — по `classify` RM-01 |
| BHT head read | `valid`, `taken` по индексу head PC |
| BTFN | `taken`, `target`, `is_branch`; `vd = head_vd & ~head_err`, направление — по RM-чтению BHT |
| BTB fetch | `hit`, при hit — `target`, `safe`, `is_cond`, `rvclo`, `bht_index` |
| BHT fetch-side | `valid2`, `taken2` по RM `bht_index` (только при BTB hit) |
| IBTB head | `hit`, при hit — `target` |
| RAS | `valid`, при valid — `top` |
| Combined head | `bp_any_taken`, `bp_any_target` по `classify(head instr)` и приоритету **RAS > IBTB > BTFN** |
| Fetch steer | `btb_steer_req` = hit & (safe | rvclo & ~entered_high) & dir_ok & handshake & fsm_fetch & ~pc_new_req_i2 & ~straddle_pend |
| Steer outcome | `steer_commit`/`steer_misfetch` выводятся независимо из контекста очереди (`q_steered_*`, `bp_rvclo_pos`, `bp_straddle_pos`), `eres.is_branch`, `head_consumed` и RM-решения BTFN: commit = steer_hit & taken, misfetch = steer_hit & not-taken; оба взаимоисключающи |
| Head redirect | `bp_redirect_req = head_consumed & ~exu_redirect & ((any_taken & ~e_commit) | e_misfetch)`, где `any_taken`, `e_commit`, `e_misfetch` — независимые ожидания RM-01 |

Модель продвигается **только** по независимо выведенным событиям: обучение — из retire-состояния
EXU (класс инструкции, факт/цель перехода, `PC` и индекс), RAS — из декодирования head-инструкции
и `head_consumed`/`exu_redirect`. Импульсы и поля обучения DUT сверяются с этими ожиданиями до
обновления RM-01 (включая легальность: только retired-инструкции, правильный класс/индекс/поля,
ровно один импульс). Предсказания DUT в модель не подаются; контекст очереди/steer
(`q_steered_*`, `head_consumed`, `handshake`, `fsm_fetch`, `pc_new_req_i2`, `straddle_pend`,
`entered_high`) используется как граница IFU. Ошибка обучения, индексации, тегов, RAS,
приоритетов или steer-outcome/redirect проявляется как расхождение.

## Результаты (xsim 2023.2, `+PRELOAD`, после усиления независимости)

| Тест | Циклов | Проверок | События BHT/BTB/IBTB/RAS | Расхождений | SVA failures |
|---|---|---|---|---|---|
| `bpu_safe` | 698 | 19 857 | 202 / 204 / 2 / 2 | 0 | 0 |
| `bpu_rvclo` | 697 | 19 834 | 202 / 204 / 2 / 2 | 0 | 0 |
| `bpu_straddle` | 897 | 24 627 | 202 / 204 / 2 / 2 | 0 | 0 |
| `bpu_entered_high` | 109 | 2 530 | 4 / 7 / 3 / 2 | 0 | 0 |
| `bpu_midword` | 107 | 2 502 | 6 / 7 / 2 / 2 | 0 | 0 |
| `bpu_ibtb` | 187 | 4 547 | 10 / 10 / 14 / 14 | 0 | 0 |
| `bpu_btb_alias` | 304 | 7 362 | 26 / 44 / 18 / 2 | 0 | 0 |
| `bpu_ras` | 194 | 4 668 | 2 / 15 / 12 / 19 | 0 | 0 |
| `bpu_trap` | 159 | 3 717 | 3 / 6 / 0 / 2 | 0 | 0 |
| `bpu_rand1` | 3 500 | 93 099 | 457 / 354 / 116 / 230 | 0 | 0 |

Во всех перечисленных прогонах `sb_l2` не нашёл расхождений (включая `trap=1` и 46
trap-tail записей у `bpu_trap`). `bpu_safe` дополнительно проверен без `+PRELOAD`:
1024 слова загружены через `prog_if` при удерживаемом reset, 1720 циклов, 36 209 проверок,
0 расхождений. `bpu_stress` (302 576 инструкций) требует `TEST_TIMEOUT_NS` больше
стандартных 500 µs и в core UVM не входит в обязательный быстрый набор (L2 lock-step его
проверяет).

## Ограничения

- Проверяются **решения и состояние предсказателя**, а не второй экземпляр IFU: контекст
  очереди/steer (`q_steered_*`, `entered_high`, `handshake`, `fsm_fetch`, `pc_new_req_i2`,
  `straddle_pend`) снимается с DUT, а RM-01 независимо выводит обучение/RAS и проверяет
  предсказание и уравнения. Полная модель очереди IFU в RM-01 не входит; владение
  steer-флагами проверяется отдельными SVA-свойствами (A-013/A-014/A-021/A-022/A-034..036).
- Классификация промахов (`bp_mispred_dir/ind/ret`) в tap не заведена: она доступна в RTL
  только при `SCR1_BP_PROFILE`; формула `bp_mispredict` и маски RAS/IBTB проверяются SVA
  BPU-A-025 (см. [assertions](../assertions.md)).
- Сравнение таблиц в конце теста на core-уровне не делается (оно есть в L1); на core-уровне
  состояние проверяется через независимо выведенные обучения/RAS и запросы на каждом такте,
  а также SVA BPU-A-005..011/A-019/A-031/A-032 на L1 и A-023/A-024/A-032 на ядре.
- Полная модель покрытия 13 CG подключена в `bp_pred_monitor` через `bp_cov_pkg.sv`
  (13 CG / 84 CP / 39 cross / 962 бина; события выборки, источники, отличия от Appendix B
  и текущие hits — в [bp_coverage](./bp_coverage.md)). `bp_assertions`/`bp_core_assertions`
  не менялись; новые пробы `pred_if` — observation-only.
- xsim требует `xvlog --relax` для `scr1_pipe_ifu.sv` из-за forward-деклараций; RTL не
  менялся. Верификация на Verilator-сборке baseline — отдельный L2 lock-step flow.
