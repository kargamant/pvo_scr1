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
| BHT head read | `valid`, `taken` по индексу head PC |
| BTFN | `taken`, `target`, `is_branch`; `vd = head_vd & ~head_err`, направление — по RM-чтению BHT |
| BTB fetch | `hit`, при hit — `target`, `safe`, `is_cond`, `rvclo`, `bht_index` |
| BHT fetch-side | `valid2`, `taken2` по RM `bht_index` (только при BTB hit) |
| IBTB head | `hit`, при hit — `target` |
| RAS | `valid`, при valid — `top` |
| Combined head | `bp_any_taken`, `bp_any_target` по `classify(head instr)` и приоритету **RAS > IBTB > BTFN** |
| Fetch steer | `btb_steer_req` = hit & (safe | rvclo & ~entered_high) & dir_ok & handshake & fsm_fetch & ~pc_new_req_i2 & ~straddle_pend |
| Steer outcome | `steer_commit`/`steer_misfetch` взаимоисключающи; оба требуют `head_consumed` и `is_branch`; commit — taken, misfetch — not-taken |
| Head redirect | `bp_redirect_req = head_consumed & ~exu_redirect & ((any_taken & ~steer_commit) | steer_misfetch)` |

Модель продвигается **только** по наблюдаемым импульсам обучения и `ras_push`/`ras_pop`
(снятым до фронта); предсказания DUT в неё не подаются. Поэтому ошибка в обучении,
индексации, тегах, приоритетах или уравнении steer/redirect проявляется как расхождение.

## Результаты (xsim 2023.2, `+PRELOAD`, на момент M2)

| Тест | Циклов | Проверок | Расхождений |
|---|---|---|---|
| `bpu_safe` | 698 | 10 788 | 0 |
| `bpu_rvclo` | 697 | 10 775 | 0 |
| `bpu_straddle` | 897 | 13 368 | 0 |
| `bpu_ibtb` | 187 | 2 449 | 0 |
| `bpu_btb_alias` | 304 | 3 813 | 0 |
| `bpu_bht_weak` | 113 | 1 403 | 0 |
| `bpu_ras` | 194 | 2 489 | 0 |

Архитектурная сверка (retire-поток против DPI ISS) в том же прогоне — 0 mismatches на всех
перечисленных тестах.

## Ограничения

- Проверяются **решения и состояние предсказателя**, а не второй экземпляр IFU: контекст
  очереди/steer (`entered_high`, `handshake`, `fsm_fetch`, `pc_new_req_i2`, `straddle_pend`,
  `steer_commit/misfetch`) снимается с DUT, а RM-01 проверяет, что предсказание и уравнения
  соответствуют состоянию таблиц и правилам. Полная модель очереди IFU в RM-01 не входит.
- Классификация промахов (`bp_mispred_dir/ind/ret`) в tap не заведена: она доступна в RTL
  только при `SCR1_BP_PROFILE`; проверка `bp_mispredict` как формулы — следующий шаг вместе
  с SVA/покрытием.
- Сравнение таблиц в конце теста на core-уровне не делается (оно есть в L1); на core-уровне
  таблицы проверяются косвенно через запросы на каждом такте.
- Полная модель покрытия 13 CG в core-харнессе ещё не подключена; сейчас `bp_pred_monitor`
  только считает проверки/расхождения.
- xsim требует `xvlog --relax` для `scr1_pipe_ifu.sv` из-за forward-деклараций; RTL не
  менялся. Верификация на Verilator-сборке baseline — отдельный L2 lock-step flow.
