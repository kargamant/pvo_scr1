# Revised exception list (waivers) — BPU functional coverage

> **Актуальный список — BINS2 (`0b76537`, 2026-12-25; COV2 `6e5aba7`):** **136 proposed
> waivers / 117 remaining**; covered **709/962 = 73.70%**, Score **86.1011**, adjusted
> **709/826 = 85.84%** — **без изменений** (baseline 83 BPU tests / 101 core runs; RTL
> unchanged == `bpd@7781aa6`). **BINS2** ([`BINS2.md`](BINS2.md)): **N-1** (`CG-04
> rvc×p1×rviun_straddle`) и **N-2** (`CG-06 steer_misfetch×halfword`) доказаны структурно
> недостижимыми **при контракте** (SMC обязан сопровождаться `fence.i`; D-02 fix A
> сбрасывает BTB на `fence.i`); вне-контрактные SMC-**без**-`fence.i` диагностики (только
> `proposals/bins2_diag/`, не baseline) дают **hit=2** (N-1) / **hit=1** (N-2), с
> `fence.i` — hit=0. **Rationale N-2 исправлен:** «SMC не снимает BHT-барьер» верно
> только in-contract (SMC+fence.i); без `fence.i` stale BTB-запись `is_cond=0` снимает
> барьер. **Рекомендация: reclassify N-1/N-2 remaining→waiver** (не утверждено).
> Условные counts при approval: **N-1+N-2 → 138 proposed / 115 remaining / adjusted
> 86.04%**; **+N-3 → 139/114/86.15%**; N-3 alone → 137/116/85.94%. Baseline остаётся
> **136/117/85.84%**; covered 709/962 не меняется. W-35/W-37 covered/removed (CG-13
> 37/38, only W-36); T-2 config-scoped plan; CG-09 3 cross not approved; `-a`:
> 712/962 = 74.01%, Score 86.2763, CG-10 44/136, remaining 114, adjusted 86.20%. Ниже —
> 136-список (W-35/W-37 COVERED/removed) и исторический 138-список; детали BINS2 —
> **Addendum 3** в конце. Связанные документы: [`WAIVERS_REVIEW.md`](WAIVERS_REVIEW.md),
> [`REMAINING_117.md`](REMAINING_117.md).

> **Baseline `71a681a` (COVLINE+COVTOG; functional counts unchanged by COV2/BINS2):**
> **136 proposed waivers / 117 remaining**; covered **709/962 = 73.70%**, Score
> **86.1011**, adjusted **709/826 = 85.84%** — **functional bins не изменились** после
> интеграции COVLINE/COVTOG (0 closed/0 new; `cg_err_neg` уже 13/13, TDU/access-fault
> bins вне модели). **W-35 (`other×hit`) и W-37 (`hit×btb_wins`) — COVERED**
> тестом `bpu_smc_ibtb_other` (T-1, интегрирован в `171a073`; hit=1) и **удалены из
> proposed**; CG-13 `cg_ibtb` 37/38, остаётся только **W-36 `miss×ibtb_wins`**.
> **N-3 (`imem×yes`, T-4) — кандидат** (структурно недостижим, RTL rationale), не
> утверждён: при принятии **137 proposed / 116 remaining / 85.94%**; **T-2 (CG-07,
> 6 бинов)** — config-scoped план (BHT16/BTB256); **W-33** — keep с исправленным
> rationale. Waivers **не утверждены**; CG-09 3 cross не утверждены. `-a`-эквивалент:
> 712/962 = 74.01%, Score 86.2763, CG-10 44/136, remaining 114, adjusted 86.20%.
> Исторический 138-список (77-run baseline, 707/962, 85.8847, 138/117) сохранён ниже:
> W-35/W-37 помечены как COVERED/removed, актуальные числа — в этом блоке и в
> Addendum в конце. Отчёт-владелец: [`WAIVERS_REVIEW.md`](WAIVERS_REVIEW.md).
> Полный перечень remaining: [`REMAINING_117.md`](REMAINING_117.md).

Дата: 2026-12-25. База: `/home/toast/pvo_waiv`, HEAD `f4f4864` (fixed-RTL baseline,
clean regression 2026-12-25; historical input).

## 1. Как читать таблицу

`Count` — число бинов ровно в этой строке. **Актуально: сумма = 136 proposed** (138
исторических минус покрытые W-35/W-37); в таблице §2 ниже CG-13 = 1 (только W-36), а
W-35/W-37 в §3 помечены COVERED/removed. Исторический аудит: каждый из 138 бинов сверен
с clean-отчётом `/tmp/fixint_cov_work/report/xcrg_func_cov_report.txt` (merged 77
прогонов, 707/962, xcrg Score 85.8847): все 138 имели **Hit Count = 0**; сумма uncovered
= 255 = 138 + 117. **Актуально (171a073, 87 прогонов, 709/962, Score 86.1011):**
uncovered = 253 = **136 + 117**; W-35/W-37 получили hit=1 и удалены из proposed;
остальные 136 имеют hit=0; per-CG uncovered: 01:5, 02:15, 03:59, 04:8, 05:8, 06:26,
07:6, 08:3, 09:22, 10:95, 11:5, 12:0, 13:1.

Классы и вердикты (`Verdict`):

| Код | Класс | Что означает | Вердикт |
|---|---|---|---|
| **S** | структурно недостижимо (RTL/логика) | инвариант RTL/модели при действующем контракте ISA | **keep** |
| **S-K** | структурно при действующем контракте | недостижимо, пока SMC обязан сопровождаться `fence.i`; SMC без `fence.i` вне контракта | **keep** (с оговоркой) |
| **S-CFG** | недостижимо в целевой конфигурации | зависит от CFG (`CFG_RV32IMC_MAX`/harness); в другой легальной CFG может быть достижимо | **keep / reclassify** |
| **M** | артефакт модели сэмплирования | bin нельзя выставить текущей моделью `bp_cov_pkg.sv` (значение поля не присваивается в этом сэмпле) | **reclassify** (не design-waiver) |
| **I** | недопустимая конфигурация по контракту | комбинация enable-макросов запрещена контрактом (`scr1_arch_description.svh`) | **reclassify** (invalid-config) |
| **CFG** | config-scoped | достижимо в нетстированной легальной CFG (например BHT16/BTB256) | **drop→test** (config) или reclassify |
| **T** | достижимо легальным тестом | достижимо существующим/новым тестом; обоснование «structural» неверно/неполно | **drop→test** |

«Evidence» — конкретные места RTL/модели/документов. Ссылки `file:line` даны по HEAD
`f4f4864`. Для CG-10 и CG-09 см. также [`REMAINING_117.md`](REMAINING_117.md) и
[`WAIVERS_REVIEW.md`](WAIVERS_REVIEW.md) §4–§6.

## 2. Сводка по CG (текущие 138 proposed waivers → пересмотренные вердикты)

| CG | Всего | keep (S/S-K/S-CFG) | drop→test | reclassify (M/I/harness) | Комментарий |
|---|---:|---:|---:|---:|---|
| 01 `cg_pred_fetch` | 5 | 5 | 0 | 0 | S; 2 бина S-K (SMC без `fence.i`) |
| 02 `cg_head_predict` | 15 | 15 | 0 | 0 | S; часть S-K |
| 03 `cg_resolve_train` | 59 | 59 | 0 | 0 | S; уточнить текст `x_class_mispred` |
| 04 `cg_steer` | 7 | 3 | 0 | 4 | 4 = 3 `none×*` + W1 `imem_wait×yes` — M |
| 05 `cg_ras` | 8 | 8 | 0 | 0 | S |
| 06 `cg_redirect` | 25 | 23 | 0 | 2 | 2 = `×q0` — S-CFG/harness (debug/TDU idle) |
| 07 `cg_alias` | 6 | 0 | 6 | 0 | CFG-scoped (BHT<BTB); fallback keep |
| 08 `cg_ifu_if` | 2 | 1 | 0 | 1 | `dmem×yes` — S-CFG/harness; `p0×yes` — S |
| 09 `cg_config` | 3 | 0 | 0 | 3 | I: invalid config combos |
| 11 `cg_reset_init` | 5 | 3 | 1 | 1 | `early×trained` — T (нужен no-crt тест); `late×clean` — keep, уточнено |
| 13 `cg_ibtb` | 1 | 1 | 0 | 0 | в актуальном 136-списке остаётся только W-36; W-35/W-37 **COVERED/removed** (T-1, `bpu_smc_ibtb_other`) |
| **TOTAL** | **136** | **118** | **7** | **11** | актуально (138 исторических − 2 покрытых W-35/W-37); 129 = 118 keep + 11 reclassify остаётся кандидатом в исключения |

> Если CG-07 и `early×trained` решено не трогать (нет ресурса на config/инфраструктуру),
> они остаются keep (S-CFG / S-CFG-harness): тогда **keep/reclassify = 138**, drop = 0,
> и список всё равно минимизирован по составу (reclassify 11, корректные обоснования).
> Минимальный практический выигрыш без новых тестов: **2 бина CG-13** (drop→test),
> что даёт 136 waivers.

## 3. Полный перечень (138 бинов, 37 групп; исторический — W-35/W-37 теперь COVERED/removed)

### CG-01 `cg_pred_fetch` — 5

| ID | CP / cross и бины | Кол-во | Класс | Evidence | Вердикт |
|---|---|---:|---|---|---|
| W-01 | `cp_dir_gate.cond_bht_untrained` | 1 | S | BTB-запись `is_cond=1` создаётся только на retire взятой условной ветви; в том же retire BHT выставляет `valid` по тому же `bht_index` (`pc[10:1]`); BTB/BHT сбрасываются только общим reset (`scr1_pipe_btb.sv:79`, `scr1_pipe_exu.sv:941-952`, `bp_cov_pkg.sv:142-148`). `btb_hit & is_cond & !bht_valid2` невозможно. | **keep** |
| W-02 | `x_steer_dir: steer × not_taken` | 1 | S | `btb_steer_req` требует `btb_dir_ok = !is_cond \| (bht_valid_fetch & bht_taken_fetch)` (`scr1_pipe_ifu.sv:1052-1075`); при `btb_hit` `dir_pred` для cond равен тем же `bht_valid2/bht_taken2`, для jump = 1 ⇒ steer ⇒ `dir=taken`. | **keep** |
| W-03 | `x_instr_dir: (jalr,cjr,cjalr) × taken` | 3 | S-K | BTB обучается только на взятых условных и прямых jump (`btb_train_taken`, `scr1_pipe_exu.sv:940-944`); косвенные не аллоцируют BTB (`btb_hit=0` ⇒ `dir_pred=not_taken`). Оговорка: SMC без `fence.i` мог бы оставить stale BTB; при действующем контракте (`fence.i` обязателен) D-02 fix A флашит BTB (`scr1_pipe_ifu.sv:1032`). | **keep** (contract-scoped) |

### CG-02 `cg_head_predict` — 15

| ID | CP / cross и бины | Кол-во | Класс | Evidence | Вердикт |
|---|---|---:|---|---|---|
| W-04 | `x_head_class_action: (jal,cjal,cj) × steer_misfetch` | 3 | S | `bp_steer_misfetch = bp_steer_hit & ~bp_predict_taken` (`scr1_pipe_ifu.sv:1147-1150`); прямые jump'ы предсказываются taken статически (`scr1_pipe_bpred.sv:72-80`, BTFN) ⇒ только `steer_commit`. | **keep** |
| W-05 | `x_head_class_action: (jalr,cjr,cjalr) × (steer_commit, steer_misfetch)` | 6 | S-K | Косвенные не получают BTB-steer (нет BTB-записи/`btb_steer_req`; см. W-03); `bp_steer_hit` требует BTB-steer-флага (`scr1_pipe_ifu.sv:1120-1150`). SMC без `fence.i` — вне контракта (D-02 fix A флашит BTB на `fence.i`). | **keep** (contract-scoped) |
| W-06 | `x_steered_action: no_steer × (steer_commit, steer_misfetch)` | 2 | S | Признак steer-исхода выставляется только для steered-головы (`q_steered*_head`, `bp_steer_hit`); не-steered голова не может дать commit/misfetch (`scr1_pipe_ifu.sv:1120-1150`). | **keep** |
| W-07 | `x_src_dir: (ras,btb_cond,ibtb) × not_taken; none × taken` | 4 | S | `src=ras` только при `ras_predict_vd`; `src=ibtb` только при `ibtb_predict_vd`; `src=btb_cond` только при `steered & bp_any_taken`; все входят в `bp_any_taken` ⇒ `dir=taken` (`scr1_pipe_ifu.sv:1327-1333`, `bp_cov_pkg.sv:990-1010`). `src=none` — нет предсказания (BTFN не предсказывает JALR) ⇒ `dir=not_taken`. | **keep** |

### CG-03 `cg_resolve_train` — 59

| ID | CP / cross и бины | Кол-во | Класс | Evidence | Вердикт |
|---|---|---:|---|---|---|
| W-08 | `cp_mispred.target` | 1 | S | `bp_mispredict = (jb_taken ^ bp_dir_pred) & ~ras_hit & ~ibtb_hit`; класс `target` требует mispredict и `jb_taken==pred` — противоречие; прямые цели `PC+imm` верны, ошибки RAS/IBTB классифицируются `return_m`/`indirect` (`bp_cov_pkg.sv:1140-1165`). | **keep** |
| W-09 | `x_class_actual: (jal,cjal,cj,jalr,cjr,cjalr,call,ret) × not_taken` | 8 | S | JAL/JALR (включая сжатые и ABI call/ret) при retire всегда `jb_taken=1`; `actual=not_taken` — только у условных (`scr1_pipe_exu.sv:846-852`). | **keep** |
| W-10 | `x_class_pred: (jal,cjal,cj) × not_taken` | 3 | S | Прямые jump'ы предсказываются taken статически (`instr_j`/`instr_cj` в `scr1_pipe_bpred.sv`), независимо от BHT/BTB. | **keep** |
| W-11 | `x_class_mispred` (32):<br>• `(cond_rvi,cond_rvc) × {target,return_m,indirect}` (6)<br>• `(jal,cjal,cj) × {direction,target,return_m,indirect}` (12)<br>• `jalr × {direction,target,return_m}` (3)<br>• `cjr × {direction,target}` (2)<br>• `(cjalr,call) × {direction,target,return_m}` (6)<br>• `ret × {direction,target}` (2)<br>• `ret × indirect` (1) | 32 | S | Формула `bp_mispredict` + классификация `bp_cov_pkg.sv:1140-1157`. **Уточнение обоснования:** фактически возможно 18 комбинаций, и все 18 покрыты: cond ⇒ `{none,direction}` (4), прямые jump ⇒ `{none}` (3), `jalr` ⇒ `{none,indirect}`, `cjr` (RVC-return!) ⇒ `{none,return_m,indirect}` (3), `cjalr`/`call` ⇒ `{none,indirect}` (2+2), `ret` ⇒ `{none,return_m}`. В частности `cjr×return_m` (hit=292) и `cjr×indirect` (hit=2) покрыты — прежняя фраза «(jalr,cjr,cjalr,call) ⇒ {none,indirect}; ret ⇒ {none,return_m}» неточна (не учитывала, что `cjr` — return). Перечень 32 uncovered бинов при этом верен. | **keep** (исправить rationale) |
| W-12 | `x_btb_action_class` (15):<br>• `none × (jal,cjal,cj)` (3)<br>• `{allocate,update,keep} × (jalr,cjr,cjalr)` (9)<br>• `{allocate,update,keep} × ret` (3) | 15 | S | `btb_act`: `allocate/update/keep` только при `btb_upd_vd=1` (retire taken branch/direct jump, `exu:940-944`) либо `keep` при pre-hit и невзятом branch/direct jump (`bp_cov_pkg.sv:1166-1188`); косвенные/ret никогда не train и не проходят `keep`-условие ⇒ только `none`; взятый прямой jump всегда train ⇒ `none` для них невозможно. | **keep** |

### CG-04 `cg_steer` — 7

| ID | CP / cross и бины | Кол-во | Класс | Evidence | Вердикт |
|---|---|---:|---|---|---|
| W-13 | `x_class_outcome: none × {commit,misfetch,aborted}` | 3 | M | `cp_outcome` сэмплируется только в блоках commit/misfetch (`bp_cov_pkg.sv:1085-1102`) и abort (`:1109-1117`), где `f4_class` всегда 0/1/2 (`btb_safe/rviun_straddle/rvclo_low`); `none` в outcome-выборке не присваивается ⇒ bin невыставим **моделью**. | **reclassify** (model artifact) |
| W-14 | `x_rvc_pc1_class: rvi × p0 × rvclo_low` | 1 | S-K | BTB per-word (`PC[9:2]`/`PC[31:10]`, `scr1_pipe_btb.sv:50-58`); `btb_rvclo=1` только у обученной RVC-low ветви (`rvclo = rvc & ~pc[1]`, `scr1_pipe_exu.sv:952`); при `entered_high=0` низкое полуслово того же слова — RVC (`w0[1:0]!=11`), поэтому fetch не может одновременно декодировать RVI (`rvc=0,p0`) и получить `rvclo_low`. SMC без `fence.i` — вне контракта (D-02 fix A флашит BTB). | **keep** (contract-scoped) |
| W-15 | `x_stall_issued: imem_wait × yes` (W1) | 1 | M | В stall-сэмпле модель принудительно ставит `f4_issued=0` (`bp_cov_pkg.sv:865-879`), а `f4_stall=1` бывает только в этом сэмпле (в fetch/abort `f4_stall=0`); ⇒ пара `(imem_wait, issued=yes)` невыставима моделью. RTL-аргумент также верен: `f4_issued = btb_steer_req \| btb_straddle_arm`, оба гейтированы `imem_handshake_done` (`ifu:657,1063-1066,1080-1082`, `imem_wait = req & ~ack`). | **reclassify** (model artifact; RTL-инвариант подтверждает) |
| W-16 | `x_class_outcome: {rviun_straddle,rvclo_low} × misfetch` (W2) | 2 | S | Для `rvclo_low` (`rvc & ~pc[1]`) и `rviun_straddle` (`~safe & ~rvclo`) stored `bht_index=pc[10:1]` совпадает с head index (`btb:79`, `ifu:988-1000,1125-1137,1247`); fetch/head BHT читают один entry (GSHARE off); direct jump всегда taken; смена BHT между fetch и head-consume требует redirect/флаша очереди. Эмпирика merged: misfetch=0 при commit 13973/8050 и aborted 2659/5533. SMC не снимает барьер при действующем контракте SMC+fence.i (вне-контрактный SMC без fence.i снимает барьер через stale BTB `is_cond=0` — см. BINS2/Addendum 4; `SMС_FINDINGS.md:47-49`). | **keep** |

### CG-05 `cg_ras` — 8

| ID | CP / cross и бины | Кол-во | Класс | Evidence | Вердикт |
|---|---|---:|---|---|---|
| W-17 | `cp_event.push_and_pop` (1) + `x_event_depth: push_and_pop × {d0,d1,d2,d3,d4}` (5) | 6 | S | В интеграции call и return — взаимоисключающие классы инструкций; `cp_event` считается по одной голове (`bp_cov_pkg.sv:1024-1046`); одновременный push+pop на одном такте невозможен (в L1 RAS-блоке достижим и покрыт отдельно). | **keep** |
| W-18 | `x_event_depth: pop × d0` | 1 | S | `ras_pop = ras_is_return & ras_top_valid & ...` (`ifu:1306`); при `pop=1` valid уже выставлен ⇒ `depth_before≥1`. | **keep** |
| W-19 | `cp_wrong_path_update.yes` | 1 | S | `ras_push/ras_pop` гейтируются `~exu2ifu_pc_new_req_i` (`ifu:1305-1306`); `head_consumed` при `idu2ifu_rdy=0` не идёт; молодой call/ret либо ретирится (pending снимается по `pc==exu_pc`, `bp_cov_pkg.sv:1260-1265`), либо сам даёт redirect — его pending снимается до wrong-path сэмпла; `ras_flush_i=0` (`ifu:1313`). Тест `bpu_wrong_path_ras` подтверждает гейт (RAS-событий 1 = только `crt call main`). | **keep** |

### CG-06 `cg_redirect` — 25

| ID | CP / cross и бины | Кол-во | Класс | Evidence | Вердикт |
|---|---|---:|---|---|---|
| W-20 | `cp_reason.exu_target` | 1 | S | `reason=exu_target` требует `exu_redirect & mispredict & jump & !sum2` (`bp_cov_pkg.sv:900-915`); для прямого jump `bp_dir_pred=1`, `jb_taken=1`, цель `PC+imm` верна ⇒ `bp_mispredict=0`. | **keep** |
| W-21 | `x_reason_prio` (12):<br>• `exu_dir × only_bpu` (1)<br>• `exu_target × {only_bpu,only_exu,exu_and_bpu}` (3)<br>• `(exu_ret,exu_indirect) × only_bpu` (2)<br>• `(pred_head_taken,steer_misfetch) × {only_exu,exu_and_bpu}` (4)<br>• `(trap,flush) × only_bpu` (2) | 12 | S | `only_bpu = bpu_raw & !exu_red`; exu-причины выставляются только при `exu_red=1` (`bp_cov_pkg.sv:899-921`), `pred_head_taken/steer_misfetch` — только при `!exu_red` ⇒ соответствующие prio невозможны; `exu_target` — см. W-20. | **keep** |
| W-22 | `x_reason_align: exu_target × {halfword,word}` | 2 | S | См. W-20 (reason `exu_target` недостижим). | **keep** |
| W-23 | `x_reason_align: trap × halfword` | 1 | S | Вектор исключения `mtvec` всегда 4-байтно выровнен (`mtvec.base[5:0]=0`, `scr1_csr.svh:148-149`); цель trap word-aligned ⇒ `tgt_pc[1]=0`. | **keep** |
| W-24 | `x_reason_pcoff: exu_target × {p0,p2}` | 2 | S | См. W-20. | **keep** |
| W-25 | `x_reason_occ: exu_target × {q0,q1,q2,q3,q4}` | 5 | S | См. W-20. | **keep** |
| W-26 | `x_reason_occ: (pred_head_taken,steer_misfetch) × q0` | 2 | S-CFG | Оба reason'а — только в ветке `!exu_red`, требующей `bp_instr_consumed = ifu2idu_vd_o & idu2ifu_rdy_i`; в `CFG_RV32IMC_MAX` (`SCR1_NO_DEC_STAGE` **не определён**, `arch_description.svh:70-85`) активна else-ветка IFU: `ifu2idu_vd_o` только при `~q_is_empty` (`ifu:899-915`) ⇒ `q_ocpd_h≥1` ⇒ `q_occ=ceil(q/2)≥1`. Debug-путь `hdu2ifu_pbuf_fetch_i` в harness не активен (A-env-4). В CFG с `SCR1_NO_DEC_STAGE` (напр. `CFG_RV32IC_BASE/EC_MIN`) bypass-путь `ifu:840-858` теоретически может дать `q0`; в M6/CG-09 используются сборки `-d SCR1_CFG_RV32IMC_MAX`. | **keep / reclassify** (target-CFG + debug-idle scoped) |

### CG-07 `cg_alias` — 6

| ID | CP / cross и бины | Кол-во | Класс | Evidence | Вердикт |
|---|---|---:|---|---|---|
| W-27 | `x_bht_n_btb_n`: `n2×n1` (1); `n3_4×{n1,n2}` (2); `n5plus×{n1,n2,n3}` (3) | 6 | CFG | Для данного PC `bht_n` — число сайтов с тем же `bht_idx=(pc>>1)&mask(bht_w)`, `btb_n` — с тем же `btb_idx=(pc>>2)&mask(btb_w)` (`bp_ref_pkg.sv:164-169`, `bp_cov_pkg.sv:1205-1225`). Если `bht_w ≥ btb_w`, BHT-индекс включает BTB-индекс ⇒ `bht_n ≤ btb_n` (все проверенные CFG: 1024/256, 128/64, 4096/256, 16/16). **Но** при легальной CFG с `bht_w < btb_w` (например BHT16/BTB256, BHT128/BTB256) `bht_n > btb_n` достижимо. В default/M6-конфигурациях — структурно; в общем случае — config-scoped. | **drop→test** (config-scoped; 1 сборка + directed-тест) / fallback **reclassify** как config-scoped P09 |

### CG-08 `cg_ifu_if` — 2

| ID | CP / cross и бины | Кол-во | Класс | Evidence | Вердикт |
|---|---|---:|---|---|---|
| W-28 | `x_pcoff_cross: p0 × yes` | 1 | S | `f8_cross = !head_rvc && head_pc[1]`; при `p0` (`head_pc[1]=0`) cross всегда 0 (`bp_cov_pkg.sv:880-890`). | **keep** |
| W-29 | `x_stall_flush: dmem × yes` | 1 | S-CFG | `dmem_wait=1` ⇒ `lsu_rdy=0` ⇒ `exu_rdy=0` ⇒ `head_consumed=0` ⇒ `bp_redirect_req=0`, `exu_redirect=0` (`ifu:489-610`, `exu:1035`); `q_flush_req` остаётся только `stop_fetch=wfi_run2halt` (`top:305`), но WFI в EXU не совмещает `dmem_wait` (EXU не выдаёт load-запрос). Debug/TDU idle (A-env-4). | **keep / reclassify** (harness/debug scoped) |

### CG-09 `cg_config` — 3

| ID | CP / cross и бины | Кол-во | Класс | Evidence | Вердикт |
|---|---|---:|---|---|---|
| W-30 | `x_bpred_dynamic`: `off×on` (1); `x_bpred_btb`: `off×on` (1); `x_bpred_ras`: `off×on` (1) | 3 | I | `SCR1_BP_DYNAMIC`, `SCR1_BP_BTB`, `SCR1_BP_RAS_EN` по контракту требуют `SCR1_BPRED_EN` (`scr1_arch_description.svh:159-197`); compile-time enforcement отсутствует, но валидное пространство конфигураций (37 combos CFG-15) таких сборок не содержит. `config_matrix.md` §3.6; merged CG-09 = 31/34, достижимый максимум 31/34. | **reclassify** (invalid-config; в M2 учитывать как исключённые 3 бина: 31/31) |

### CG-11 `cg_reset_init` — 5

| ID | CP / cross и бины | Кол-во | Класс | Evidence | Вердикт |
|---|---|---:|---|---|---|
| W-31 | `x_kind_stage: por × {mid,late}` | 2 | S | `por` — снятие первого reset (time 0), `n_instret=0` ⇒ stage всегда `early` (`bp_cov_pkg.sv:730-735`). | **keep** |
| W-32 | `x_stage_before: early × steered` | 1 | S | `early` = reset при `n_instret==0`; BTB после reset пуст (`btb:68-74`), `ever_steered` выставляется только при `steer_issue` на fetch (`bp_cov_pkg.sv:808`), который требует обученного BTB (обучение только на retire). | **keep** |
| W-33 | `x_stage_before: early × trained` | 1 | T | **Обоснование «до retire RAS не обучен» неверно:** RAS push происходит на `head_consumed` (`ifu:1305`), **до** retire; `ever_steered` также выставляется на fetch. При текущем crt0 первая `call main` идёт после многих retire, поэтому bin не наблюдался. Но кастомный тест без crt0 (первая инструкция на reset vector `0x200` — call) + `+MID_RESET_AT_CYCLE`, попавший в окно между head-consume и retire, даст `state_before=trained` при `n_instret=0`. Требует нового теста/линковки (не проверено). | **drop→test** (custom no-crt тест + mid-reset timing; иначе reclassify как harness/crt0-scoped с исправленным обоснованием) |
| W-34 | `x_stage_before: late × clean` | 1 | S-CFG | **Усилено:** `late` требует `prog_done` (retire с PC `0xF8`). В `link.ld:24-27` по `0xF8` лежит `0x0000006F` = `JAL x0,0` (self-loop), а reset vector = `0x200` (`arch_description.svh:217`). Чтобы дойти до `0xF8` из `0x200`, нужен control transfer (обучает BTB или IBTB); кроме того, сам `JAL` на `0xF8` при retire обучает BTB (`exu:940-944`) до того, как late reset (через 8 тактов) сэмплирует `state_before`. Поэтому `clean` при `late` невозможен не только из-за crt0, а из-за конвенции SIM_EXIT/linker+reset vector; для произвольной программы без crt0 бин тоже структурно не исключён только при смене конвенции выхода. | **reclassify** (SIM_EXIT/harness-scoped; keep as exclusion; исправить rationale) |

### CG-13 `cg_ibtb` — 3

| ID | CP / cross и бины | Кол-во | Класс | Evidence | Вердикт |
|---|---|---:|---|---|---|
| W-35 | `x_class_hit: other × hit` | 1 | T | **COVERED/REMOVED from proposed (T-1, `bpu_smc_ibtb_other`, integrated `171a073`; hit=1).** Историческое обоснование: SMC+fence.i обучает IBTB косвенным `jalr` в PC X, патчит X на прямой `jal`, выполняет X → class=other, raw `ibtb_hit=1` (IBTB не флашится на `fence.i`); функционально безопасно (`ibtb_predict_vd = ibtb_is_ind & ibtb_hit_head = 0`). | **COVERED** (было drop→test; снято из proposed, CG-13 37/38) |
| W-36 | `x_hit_prio: miss × ibtb_wins` | 1 | S | `ibtb_wins` (prio=1) требует `ibtb_predict_vd=1` ⇒ `ibtb_is_ind & ibtb_hit_head=1` (`ifu:1261`, `bp_cov_pkg.sv:1069-1071`); при `hit=0` предсказание невозможно. | **keep** |
| W-37 | `x_hit_prio: hit × btb_wins` | 1 | T | **COVERED/REMOVED from proposed (T-1, тот же тест; hit=1).** Тот же stale-IBTB сценарий: для class `other` при raw `ibtb_hit=1` и `bp_any_taken=1` prio=2 ⇒ `hit × btb_wins`; `x_hit_prio` 7/8, остаётся только `miss×ibtb_wins` (W-36). | **COVERED** (было drop→test; снято из proposed) |

## 4. Новые кандидаты из remaining (2 бина; решение lead/owner)

| ID | CG / бин | Кол-во | Класс | Evidence | Рекомендация |
|---|---|---:|---|---|---|
| N-1 | CG-04 `x_rvc_pc1_class: rvc × p1 × rviun_straddle` | 1 | S (S-K) | **BINS2 (`0b76537`, [`BINS2.md`](BINS2.md) §2.1):** in-contract противоречие: `rviun_straddle`-запись BTB обучена RVI-high (`pc[1]=1, rvc=0`) ⇒ `w0[17:16]==11`, а `fetch_decode` для `rvc=1, off[1]=1` требует RVC-high в том же слове (`w0[17:16]!=11`); outcome требует `head_is_rvi`, abort копирует issue-сэмпл. Только stale BTB (SMC RVI→RVC **без** `fence.i`, вне контракта); при контракте D-02 fix A сбрасывает BTB на `fence.i`. Диагностика: `bpu_smc_rvc_p1` (с `fence.i`) hit=0; `bpu_smc_rvc_p1_nofence` (без `fence.i`, только `bins2_diag/`) **hit=2**; 11-test targeted merge target 0. | **reclassify remaining→waiver** (структурно при контракте; **не утверждено**; не интегрировать вне-контрактный тест) |
| N-2 | CG-06 `x_reason_align: steer_misfetch × halfword` | 1 | S (S-K) | **BINS2 (`0b76537`, [`BINS2.md`](BINS2.md) §2.2):** halfword-цель `bp_seq_pc` — только `rvclo_low`/`rviun_straddle`; stored `bht_index=pc[10:1]` = head-index (GSHARE off); BFS `(valid,sat,pending_pred,outcome)` не находит BHT hazard без mispredict; invalid BHT + обученный условный BTB невозможен (`bht_valid` ставится тем же `bpu_btb_upd_vd` и сбрасывается только reset'ом). **Rationale исправлен:** «SMC не снимает» верно только in-contract; SMC **без** `fence.i` снимает барьер через stale `is_cond=0` jump-запись (target halfword): диагностика `bpu_smc_misfetch_half` **hit=1**, с `fence.i` (`_fence`) **hit=0**. | **reclassify remaining→waiver** (структурно при контракте SMC+fence.i; **не утверждено**) |
| N-3 | CG-08 `x_stall_flush: imem × yes` | 1 | S (structural, T-4) | **Кандидат в waiver (НЕ утверждён).** T-4: `imem_wait = req & ~ack`, `ack = ~req_fifo_full` AHB-моста (`scr1_imem_ahb.sv:85`); при `q_ocpd_h=8` без redirect запросы IFU не выдаются (`q_has_free_slots=0`), а при заполнении q→8 `pending≥1`; на q=8 redirect request-FIFO пуст ⇒ `ack=1` ⇒ `imem_wait=0`. Sweep 28 паттернов `+IMEM_STALL` (448 full-queue redirect) — ни одного `imem_wait=1` на q=8 (`WTESTS.md` §3). | **candidate N-3** (137/116/85.94%); **не утверждён**; остаётся remaining |
| N-4 | CG-11 `x_stage_before: early × trained` | — | — | См. W-33 (уже в списке 138 как drop→test). | — |

> N-1 и N-2 **не входят** в 138; они перечислены как кандидаты, чтобы получить
> «полный» revised list. В сценариях [`WAIVERS_REVIEW.md`](WAIVERS_REVIEW.md) §7
> показаны числа и с ними, и без них.

## 5. Что НЕ является waiver

- **CG-10 `cg_perf`**: 0 waivers; 95 remaining — это scope/contract/performance, не
  exceptions (см. [`REMAINING_117.md`](REMAINING_117.md) §5 и
  [`WAIVERS_REVIEW.md`](WAIVERS_REVIEW.md) §6).
- **CFG-12 queue-2** (`performance.md`, `config_matrix.md` §3.5): это
  performance-limitation waiver candidate (S3), **не** coverage waiver; в 138 не входит.
  Решение owner/lead отдельно (report §5.5).
- **FSM/MC-DC code coverage**: deferred до появления инструмента (owner 2026-12-21), не
  waiver; xsim interim flow (`--cc_type sbct`) реализован и прогнан 2026-12-25 на
  baseline `171a073` (**87/87**, 701 s; исторически 77/77, `-a` 78/78;
  `proposals/XSIM_COV.md`).
- **CG-09 default-run 19 remaining**: ограничение одной all-on сборки; закрываются
  config-matrix merged (13 сборок), не waiver.

## 6. Проверка соответствия clean-отчёту (2026-12-25)

- **Актуально (171a073, 87 covdbs, 709/962, Score 86.1011):** сумма uncovered по 13 CG
  = **253** = **136 + 117**; по CG: 01:5, 02:15, 03:59, 04:8, 05:8, 06:26, 07:6, 08:3,
  09:22, 10:95, 11:5, 12:0, **13:1** (только `x_hit_prio: miss × ibtb_wins`).
  W-35/W-37 покрыты (hit=1) и удалены из proposed; остальные 136 бинов присутствуют
  в uncovered с Hit Count = 0. Проверено по `/tmp/int3_cov/report/xcrg_func_cov_report.txt`
  и HTML; CG-13 37/38 (`x_class_hit` 10/10, `x_hit_prio` 7/8).
- **Исторический clean report (77 прогонов):**
  `/tmp/fixint_cov_work/report/xcrg_func_cov_report.txt` (xcrg 2023.2, merged;
  `cov_summary.txt` 707/962; xcrg Score 85.8847). Сумма uncovered по 13 CG: **255** =
  138 + 117; по CG: 01:5, 02:15, 03:59, 04:8, 05:8, 06:26, 07:6, 08:3, 09:22, 10:95,
  11:5, 12:0, 13:3; все 138 бинов имели Hit Count = 0. Для крестов с группировкой (`(a,b)×(c,d)`) точные бины подтверждены
  HTML-отчётом, сгенерированным из merged DB:
  `/tmp/waiv_xcrg/html/grp*.html` (см. `WAIVERS_REVIEW.md` §2).
- Расхождение с `performance.md` для CG-10 (историческое разбиение «51 per-workload
  cross + 15 off-baseline + 3 stress») объяснено в `REMAINING_117.md` §5; точная
  раскладка построена по clean-отчёту, числа не подменялись.


---

## Addendum — 2026-12-25: baseline `171a073` (current counts)

- **136 proposed / 117 remaining**; covered **709/962 = 73.70%**, Score **86.1011**;
  adjusted **709/826 = 85.84%**; uncovered **253** (= 136 + 117).
- **W-35, W-37 — COVERED/REMOVED from proposed** (T-1 `bpu_smc_ibtb_other`, integrated
  `171a073`; `other×hit` hit=1, `hit×btb_wins` hit=1; CG-13 37/38, only W-36 remains).
- **W-36** — keep (structural, `miss×ibtb_wins`).
- **W-33** — keep с исправленным rationale (T-3 PASS, bin unreachable, TB/model edge
  timing, не crt0).
- **N-3 (`imem×yes`)** — candidate, structurally unreachable (T-4: `ack=~req_fifo_full`,
  full queue ⇒ empty request FIFO ⇒ `ack=1`); **not approved**; if accepted:
  **137 proposed / 116 remaining / adjusted 85.94%**.
- **T-2 (CG-07, 6 bins)** — config-scoped plan (BHT16/BTB256 CFG + alias test); remains
  proposed.
- **`-a` equivalent** (87 + `wl_stress`): 712/962 = 74.01%, Score 86.2763, CG-10 44/136,
  remaining 114, adjusted 86.20%.
- **Waivers and CG-09 3 cross are not approved.** Historical 77-run 138-list values
  (707/962, 85.8847, 138/117, 85.80%) are retained above and not rewritten.

---

## Addendum 2 — 2026-12-25: baseline `71a681a` (COVLINE + COVTOG integrated)

- **136 proposed / 117 remaining**; covered **709/962 = 73.70%**, Score **86.1011**;
  adjusted **709/826 = 85.84%**; uncovered **253** (= 136 + 117). **Functional bins
  unchanged** after the 14 new COVLINE/COVTOG tests: 0 closed / 0 new bins
  (`/tmp/int4_logs/cov_diff.txt`); per-CG uncovered identical; `cg_err_neg` already
  13/13; TDU/access-fault classes are outside the `bp_cov_pkg` model.
- **W-35/W-37** remain covered/removed; **W-36** keep; **W-33** keep corrected
  rationale; **N-3** candidate not approved (137/116/85.94%); **T-2** config-scoped
  plan (not implemented). Waivers and CG-09 3 cross **not approved**.
- **`-a` equivalent** (101 + `wl_stress`): 712/962 = 74.01%, Score 86.2763,
  CG-10 44/136, remaining 114, adjusted 86.20%.
- The historical 77-run 138-list above is retained and not rewritten; the 136-list
  section (with W-35/W-37 marked COVERED/removed) remains the current list.

---

## Addendum 3 — 2026-12-25: BINS2 (`0b76537`) — N-1/N-2 structural proof, diagnostics, counts

- **Baseline unchanged:** `0b76537`; **83 BPU tests / 101 core runs**; RTL/TB/tests/
  coverage model unchanged. Covered **709/962 = 73.70%**, Score **86.1011**, **136
  proposed / 117 remaining**, adjusted **709/826 = 85.84%**. BINS2 adds only analysis +
  5 diagnostic `.S/.ld` under `proposals/bins2_diag/` (not baseline tests; `bins2.patch`
  apply-check on `22a7325` OK).
- **N-1 `CG-04 rvc×p1×rviun_straddle` — structural in-contract:** `rviun_straddle` is a
  BTB record trained by RVI-high (`w0[17:16]==11`), while `fetch_decode` for `rvc=1,
  off[1]=1` requires the same word's high half to be RVC (`!=11`); the outcome path
  requires `f4_rvc=0`; abort copies the issue sample. Reachable only via stale BTB after
  SMC RVI→RVC **without** `fence.i` (out-of-contract). Diagnostics: with `fence.i`
  (`bpu_smc_rvc_p1`) **hit=0**; without `fence.i` (`bpu_smc_rvc_p1_nofence`, diagnostic
  only) **hit=2** (L2/core PASS); targeted 11-test merge target 0.
- **N-2 `CG-06 steer_misfetch×halfword` — structural in-contract; rationale corrected:**
  halfword target (`bp_seq_pc`) only for `rvclo_low`/`rviun_straddle`; stored
  `bht_index=pc[10:1]` equals head index; BFS over `(valid,sat,pending_pred,outcome)`
  finds no BHT hazard without mispredict; invalid BHT + trained conditional BTB is
  impossible (`bht_valid` set by the same `bpu_btb_upd_vd` cycle, reset-only). **Out-of-
  contract bypass:** stale `is_cond=0` jump BTB record (trained with `c.j`/`jal`) then
  SMC **without** `fence.i` to a conditional branch of the same class → `btb_dir_ok=1`,
  invalid BHT, BTFN → `bp_steer_misfetch`, halfword target. Diagnostics:
  `bpu_smc_misfetch_half` (no `fence.i`) **hit=1**; `bpu_smc_misfetch_half_fence`
  (with `fence.i`) **hit=0**; baseline `steer_misfetch×word`=26, `×halfword`=0.
  **Correction:** «SMC не снимает BHT-барьер» is true only in-contract (SMC+`fence.i`);
  the verdict (structural in-contract) stands. Same wording caveat for **W-16** (keep,
  structural in-contract; say «при контракте SMC+fence.i»).
- **Recommendation:** reclassify **N-1/N-2** remaining→waiver, class S-K; do not add the
  out-of-contract diagnostics to baseline. **Not approved** (lead/owner).
- **Conditional counts (not applied; baseline stays 136/117/85.84%):**

| Scenario | Proposed | Remaining | Covered | Adjusted |
|---|---:|---:|---:|---:|
| Baseline `0b76537` | 136 | 117 | 709/962 | 709/826 = 85.84% |
| N-3 alone | 137 | 116 | 709/962 | 709/825 = 85.94% |
| **N-1+N-2 (recommended)** | **138** | **115** | 709/962 | **709/824 = 86.04%** |
| N-1+N-2+N-3 | 139 | 114 | 709/962 | 709/823 = 86.15% |

- **Other statuses unchanged:** W-35/W-37 covered/removed (CG-13 37/38, W-36 only);
  T-2 (CG-07, 6) config-scoped plan; CG-09 3 cross not approved; `-a` equivalent
  **712/962 = 74.01%**, Score 86.2763, CG-10 44/136, remaining 114, adjusted 86.20%.
- **Evidence:** [`BINS2.md`](BINS2.md), `bins2.patch`, `bins2_diag/`; logs `/tmp/bins2_*`
  (analysis worktree `/home/toast/pvo_bins2`, baseline `22a7325`).
