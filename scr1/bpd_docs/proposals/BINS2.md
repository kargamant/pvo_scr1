> **Post-review comment fix (2026-12-25):** comments in `bins2_diag/bpu_smc_rvc_p1_nofence.S` (no fence.i), `bpu_smc_misfetch_half_fence.S` (in-contract WITH fence.i) and `bpu_smc_misfetch_half.S` (0x0001C009) were corrected to match code; diagnostics and hit evidence unchanged (`bins2.patch` regenerated).

# BINS2 — достижимость CG-04 `rvc×p1×rviun_straddle` (N-1) и CG-06 `steer_misfetch×halfword` (N-2)

> **ANALYSIS committed in `0b76537` (2026-12-25; branch `verif_bpd`, current tree
> `0b76537`; COV2 `6e5aba7`).** The analysis and the 5 diagnostic `.S/.ld` files were
> committed by the lead as `0b76537` ("Add N-1/N-2 functional-bin reachability analysis
> (BINS2): structurally unreachable under contract; outside-contract SMC-without-fence.i
> diagnostics confirm barrier; recommend waivers"). **Diagnostics live only in
> `scr1/bpd_docs/proposals/bins2_diag/`**, not in `scr1/sim/tests/bpu`, and are **not**
> baseline tests; `bins2.patch` adds only that evidence. **Baseline unchanged: 83 BPU
> tests / 101 core runs; covered 709/962; 136 proposed / 117 remaining; adjusted
> 709/826 = 85.84%**; RTL/TB/tests/coverage model unchanged. **Recommendation: reclassify
> N-1 and N-2 remaining→waiver** (structurally unreachable in-contract; out-of-contract
> SMC-without-`fence.i` diagnostics: N-1 `bpu_smc_rvc_p1_nofence` **hit=2**, N-2
> `bpu_smc_misfetch_half` **hit=1**; with `fence.i` hit=0). **N-2 rationale corrected:**
> "SMC doesn't lift the barrier" is true **in-contract** (SMC+`fence.i`) only; without
> `fence.i` a stale `is_cond=0` jump BTB record lifts it. **Conditional counts if
> N-1+N-2 approved: 138 proposed / 115 remaining / adjusted 709/824 = 86.04%; with N-3:
> 139/114/86.15%** (N-3 alone 137/116/85.94%; none approved). Pre-commit analysis state
> below (`/home/toast/pvo_bins2`, HEAD `22a7325`) is retained as the proposal record.

**Baseline:** `/home/toast/pvo_bins2` HEAD `22a7325` (83 BPU tests / 101 core runs, RTL == `bpd@7781aa6`, D-01/D-02 fixed, C31 integrated; functional 709/962 = 73.70%, 136 proposed / 117 remaining).
**Дата:** 2026-12-25. **RTL / TB / coverage-модель / baseline-тесты не изменялись.** Новых **in-contract** тестов нет (бины не закрываются легально). `bins2.patch` содержит только 5 диагностических `.S/.ld` вне-контрактных SMC-проб под `scr1/bpd_docs/proposals/bins2_diag/` (не входят в `scr1/sim/tests/bpu`, baseline 83/101 не меняют); apply-check на чистом `22a7325` OK. Логи — в `/tmp/bins2_*`.

## 1. Точные определения бинов и пути сэмплирования

Модель: `scr1/tb/uvm/bp/bp_cov_pkg.sv`; монитор `scr1/tb/uvm/bp/bp_pred_pkg.sv`; RTL `scr1/src/core/pipeline/{scr1_pipe_ifu,scr1_pipe_exu,scr1_pipe_btb,scr1_pipe_bht,scr1_pipe_bpred}.sv`, `scr1/src/includes/scr1_arch_description.svh`.

### N-1 — CG-04 `x_rvc_pc1_class: rvc × p1 × rviun_straddle` (1 бин)
- `cg_steer` (`bp_cov_pkg.sv:182-215`): `cp_rvc={rvi,rvc}`, `cp_pc1={p0,p1}`, `cp_steer_class={btb_safe,rviun_straddle,rvclo_low,none}`; cross 16 бинов.
- Сэмплы CG-04 (`bp_cov_pkg.sv:772-885, 1085-1120`):
  1. **fetch decision (issue/no-issue)** — на `handshake & fsm_fetch & !pc_new_req_i2` (строка 772). `sclass = btb_safe?0 : btb_rvclo?2 : (btb_hit & btb_straddle_steerable)?1 : 3` для `btb_hit`, иначе 3. `srvc/off` — из `fetch_decode(fetch_instr,fetch_instr_next,entered_high)` (строка 655): при `entered_high=1` всегда `off=2`, `rvc = (w0[17:16]!=11)`; при `entered_high=0` сначала низ слова, затем `off=2` для второй инструкции слова (`rvc` = RVC-ли).
  2. **outcome** — на `head_consumed & (bp_steer_commit|bp_steer_misfetch)` (строка 1085): `sclass = bp_rvclo_pos?2 : bp_straddle_pos?1 : 0`; `f4_rvc=head_rvc`, `f4_pc1=head_pc[1]`.
  3. **abort** — `pc_new_req_i2 & steer_pend.size()>0` (строка 1109): копия `rvc/pc1/cls` из pending, созданного только в issue-сэмпле (строка 822, при `steer_issue=btb_steer_req|btb_straddle_arm`).
  4. **imem_wait** (строка 865): `f4_rvc=99`, `f4_pc1=99` — в cross не попадает.
- `btb_rvclo=1` ставится только обучением RVC-переходом в **младшей** половине слова: `exu2ifu_bp_btb_upd_rvclo = instr_rvc & ~pc_curr_ff[1]` (`scr1_pipe_exu.sv:952`); BTB индексируется по слову (`idx=pc[9:2], tag=pc[31:10]`, `scr1_pipe_btb.sv:50-58`), `pc[1]` не входит в ключ. `btb_straddle_steerable = ~btb_safe & ~btb_rvclo` (`scr1_pipe_ifu.sv:1089`), т.е. `rviun_straddle` — только запись, обученная **RVI в старшей половине** (`pc[1]=1, rvc=0`): `safe=~(1^0)=0, rvclo=0`.

### N-2 — CG-06 `x_reason_align: steer_misfetch × halfword` (1 бин)
- `cg_redirect` (`bp_cov_pkg.sv:241-263`): `cp_reason` (8), `cp_target_align` (2: **halfword={0}, word={1}**); cross 16.
- Сэмпл (`bp_cov_pkg.sv:885-932`): при `exu_redirect | bpu_raw`; `bpu_raw = head_consumed & ((bp_any_taken & ~bp_steer_commit) | bp_steer_misfetch)`. `reason=5 (steer_misfetch)` только при `exu_redirect=0 & bp_steer_misfetch=1`; `tgt_pc = vif.pc_new_i2`; `f6_align = tgt_pc[1] ? 0 : 1`. При `exu_redirect=0` RTL: `pc_new_i2 = bp_steer_misfetch ? bp_seq_pc : bp_any_target` (`scr1_pipe_ifu.sv:1348-1356`), `bp_seq_pc = ifu_head_pc + (q_head_is_rvc?2:4)` (`:1153`).
- Halfword-цель (`tgt_pc[1]=1`) из `bp_seq_pc` возможна только для:
  - **RVC-ветви в младшей половине** (`pc[1]=0, rvc=1`): `+2 → pc[1]=1`; класс `rvclo_low` (`bp_rvclo_pos = q_steered_rvclo_head & q_head_is_rvc & ~ifu_head_pc[1]`, `:1135`);
  - **RVI-ветви в старшей половине** (`pc[1]=1, rvc=0`): `+4 → pc[1]=1`; класс `rviun_straddle` (`bp_straddle_pos = q_steered_straddle_head & q_head_is_rvi & ifu_head_pc[1]`, `:1143`).
  Safe-класс (`q_steered_head & bp_ends_on_word`) даёт только word-цель: RVI-low `+4 → p0`, RVC-high `(pc[1]=1)+2 → p0`. Прямые jump'ы всегда `bp_predict_taken=1` (`scr1_pipe_bpred.sv:72-80`), поэтому misfetch возможен только на **условной** ветви.

## 2. Достижимость при действующем контракте — оба бина структурно недостижимы

### 2.1 N-1 (CG-04) — proof
1. В любом из сэмплов с `f4_class=1` (`rviun_straddle`) запись BTB обучена RVI-переходом в **старшей** половине слова W (`PC=W+2`, `rvc=0, pc[1]=1`), значит биты `w0[17:16] == 2'b11` (RVI). `fetch_decode` для `rvc=1` и `off[1]=1` требует, чтобы старшая половина слова была **RVC-инструкцией** (`w0[17:16] != 2'b11`) — как при `entered_high=1`, так и при `entered_high=0` (второй case `fetch_decode`). Это прямое противоречие для статического кода в том же слове W: BTB-ключ (word) и `fetch_decode` читают одно и то же слово.
2. Outcome-путь: `sclass=1` требует `bp_straddle_pos=1`, а он требует `q_head_is_rvi & head_pc[1]` ⇒ `f4_rvc=0` (не `rvc=1`). Abort-путь копирует `rvc/pc1` только из issue-сэмпла, т.е. сводится к п.1. `imem_wait` даёт 99/99.
3. Единственный способ получить class=`rviun_straddle` при `rvc=1,p1=1` — **stale BTB**: слово W обучалось как RVI-odd, затем код слова изменён на RVC-high (SMC). При контракте SMC обязан сопровождаться `fence.i`, а D-02 fix A сбрасывает BTB на `fence.i` (`scr1_pipe_btb.sv:78-84`, `scr1_pipe_exu.sv:938`, `scr1_pipe_ifu.sv:1032`). SMC **без** `fence.i` — вне контракта.
4. **Эмпирика (fixed RTL):**
   - `bpu_smc_rvc_p1` (SMC + `fence.i`, из `bpd_docs/proposals/smc_diag/`): L2 full-trap **PASS** (99 instr, 0 mismatches, 0 traps), core UVM **PASS** (UVM_ERROR=0, SVA failures=0); целевой бин **hit=0**, `x_rvc_pc1_class` 5/16 (`/tmp/bins2_core_bpu_smc_rvc_p1.log`, `/tmp/bins2_single_bpu_smc_rvc_p1/html/grp3.html`).
   - тот же тест без `fence.i` (диагностика вне контракта, `scr1/bpd_docs/proposals/bins2_diag/bpu_smc_rvc_p1_nofence.S`, hex в `/tmp/bins2_work/bpu_smc_rvc_p1_nofence.hex`): L2 PASS (98 instr, 0 mismatches), core PASS; целевой бин **hit=2** (`/tmp/bins2_single_bpu_smc_rvc_p1_nofence/html/grp3.html`). Т.е. бин достижим только вне контракта.
   - 11-тестовый targeted merge (релевантные `bpu_misfetch*`, `bpu_steer_rvc_misfetch`, `bpu_straddle_pair`, `bpu_rvclo*`, `bpu_entered_high`, `bpu_overlap_rvi`, `bpu_safe`): `x_rvc_pc1_class` 12/16, целевой бин 0 (`/tmp/bins2_build/cov_target/report/xcrg_func_cov_report.txt`, html).

### 2.2 N-2 (CG-06) — proof (уточнение прежнего rationale)
1. Как показано в §1, halfword-цель при `reason=steer_misfetch` требует `bp_rvclo_pos=1` (head RVC-low, `pc[1]=0`) либо `bp_straddle_pos=1` (head RVI-high, `pc[1]=1`), и `bp_predict_taken=0` (условная ветвь предсказана not-taken на голове).
2. Для этих классов `q_steered_rvclo_head`/`q_steered_straddle_head` ставятся только при `btb_steer_req`/`btb_straddle_arm`; обучение BTB условной ветвью (`is_cond=1`) → `btb_dir_ok` на fetch требует `bht_valid & bht_taken` по сохранённому `btb_bht_index = PC[10:1]`. Для RVC-low (обучение и голова в PC=W) и RVI-high (обучение и голова в PC=W+2) stored index **совпадает** с head index (`ifu:988-1000,1125-1153`, `btb:79`; GSHARE не включён).
3. Значит, для misfetch нужна смена BHT-состояния по одному индексу с `valid&taken` (fetch) на not-taken (head) **без** redirect/flush. Любой EXU mispredict/redirect в этом окне либо гасит `exu_redirect=0` (тогда reason≠5), либо флашит слово/steer.
4. **Лемма (BHT-гонка исключена при valid BHT):** при конвейере `ifu2exu` (1 цикл от head-consume до retire) и in-order single-issue, голова B предсказывается по состоянию `S_{t}` (до записи инструкции A, retiring в тот же такт), а её update читает `S_{t+1}` (после записи A). При **valid** BHT переход MSB 1→0 на retire возможен только как `10→01` при `actual=not-taken`, при этом на consume B должна была предсказать not-taken (`S_t` MSB=0), а база update `S_{t+1}=10` требует, чтобы A (предыдущая retiring инструкция) записала `10` из `01` при `actual=taken`; но тогда A на своём consume должна была предсказать taken, что требует более раннего `S` с MSB=1 и т.д. Исчерпывающий BFS по конечному автомату `(valid,sat,pending_pred,outcome)` из любого valid-состояния не находит достижимого hazard-перехода без mispredict; старт из invalid допускает hazard (BTFN taken/nt пара), но **любое** обучение BTB условной ветвью одновременно выставляет `bht_valid` по тому же `btb_bht_index` (`scr1_pipe_exu.sv:929-953`), а `bht_valid` сбрасывается только reset'ом (вместе с BTB valid). Чтение `btb_bht_index` для rvclo/straddle совпадает с head index (п.2), поэтому invalid-BHT путь при обученном BTB невозможен.
5. **Единственный обход** — stale BTB с `is_cond=0`: обучить слово **jump'ом** (RVC-low `c.j` / RVI-high `jal`), затем SMC без `fence.i` заменить инструкцию на условную ветвь того же класса. Тогда `btb_dir_ok=1` (jump-запись не гейтится BHT), BHT остаётся invalid, голова предсказывается BTFN not-taken → `bp_steer_misfetch`; цель `bp_seq_pc` — halfword. Это **SMC без `fence.i`, вне контракта**.
6. **Эмпирика (fixed RTL):**
   - Диагностический тест `scr1/bpd_docs/proposals/bins2_diag/bpu_smc_misfetch_half.{S,ld}` (`/tmp/bins2_work/bpu_smc_misfetch_half.hex`) (SMC без `fence.i`; `c.j` в `0x2000` обучает BTB `rvclo_low,is_cond=0,target=0x1E00`; в `0x1E00` запись `0x0001C009` = `{c.nop, c.beqz s0,+2}` в `0x2000`; `s0=1` → NT; переход на `0x1FFC` → последовательный fetch `0x2000` → `bp_steer_misfetch` в `0x2002`):
     - L2 full-trap **PASS**: 75 инструкций, 0 traps, 0 mismatches, память 1 MiB идентична (`/tmp/bins2_l2_smc.log`/`/tmp/bins2_work`). Проверено `run_l2.sh -n bpu_smc_misfetch_half`.
     - core UVM **PASS**: UVM_ERROR=0, UVM_FATAL=0, SVA failures=0; `x_reason_align` uncovered 10/16, **`steer_misfetch × halfword` Hit Count = 1** (`/tmp/bins2_single_half/html/grp5.html`; лог `/tmp/bins2_core_half.log`).
   - Тот же тест с добавленным `fence.i` (`bpu_smc_misfetch_half_fence`): L2 PASS (76 instr), core PASS; `steer_misfetch × halfword` **hit=0** (`/tmp/bins2_single_half_fence/html/grp5.html`) — D-02 flush уничтожает stale `is_cond=0` запись. Т.е. при контракте (SMC+fence.i) бин недостижим; без `fence.i` — достижим.
   - 101-run baseline `/tmp/int4_cov`: `x_reason_align` uncovered = `exu_target×{halfword,word}` (0), `steer_misfetch×halfword` (0), `trap×halfword` (0); covered `steer_misfetch×word`=26. В 11-тестовом targeted merge: `steer_misfetch×word`=26, `×halfword`=0.
7. **Важная поправка к текущему waiver-rationale:** формулировка «SMC не снимает BHT-барьер» неполна. SMC **с** `fence.i` барьер сохраняет (BTB очищен); SMC **без** `fence.i` снимает его через stale `is_cond=0` запись и invalid BHT (п.5–6). Поскольку SMC без `fence.i` вне контракта, вердикт «структурно недостижим при контракте» остаётся, но rationale нужно уточнить (иначе он опровергается диагностикой).

## 3. Влияние на baseline/waivers
- Покрытые бины / baseline counts **не меняются**: 709/962 = 73.70%, Score 86.1011; 136 proposed / 117 remaining; adjusted 709/826 = 85.84%.
- Новых in-contract тестов нет; RTL/TB/coverage-модель/83 теста/101 прогон не тронуты (`git diff` tracked-файлов пуст). `bins2.patch` добавляет только диагностические `.S/.ld` под `scr1/bpd_docs/proposals/bins2_diag/` (`bpu_smc_misfetch_half.S/.ld`, `bpu_smc_misfetch_half_fence.S`, `bpu_smc_rvc_p1_nofence.S/.ld`) — это evidence, не baseline-тесты; `git apply --check` на чистом `22a7325` OK.
- Рекомендация: **N-1 и N-2 — reclassify remaining→waiver** (структурно при контракте; достижимы только SMC без `fence.i`). При approval обоих: proposed **136→138**, remaining **117→115**, adjusted **709/(962−138)=709/824=86.04%** (+0.21 п.п.); covered 709/962 не меняется. Если дополнительно approve N-3: 139/114, 709/823=86.15%.
- N-1/N-2 не закрывать диагностическими SMC-без-fence тестами (нарушают контракт; в baseline не интегрированы).

## 4. Что проверялось / что нет
- Проверено: точные условия бинов и все 5 сэмплов CG-04 + сэмпл CG-06; 101-run baseline-отчёт `/tmp/int4_cov` (bin-level HTML) и per-test скан (кто покрывает `rvc×p1×rvclo_low` — `bpu_ras_imemwait`, через no-issue сэмпл: BTB `rvclo` от low-half `c.jal`, слово входит с high half при I-side wait); 11-тестовый targeted merge (L2/coverage); L2+core для `bpu_smc_rvc_p1` (fence/no-fence) и `bpu_smc_misfetch_half` (fence/no-fence); BFS-модель BHT-гонки.
- Не проверялось: полный 101-run прогон заново (baseline не менялся; использован существующий `/tmp/int4_cov` + собственные targeted L2/core); формальная верификация BHT-леммы (исчерпывающий BFS конечного автомата + RTL-разбор); другие CFG/BPU-off; синтез/тайминг.
