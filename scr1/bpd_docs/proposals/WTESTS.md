> **Reproduce note (2026-12-25):** applying `c31f.patch` + `wtests.patch` to `46639aa` reproduces all baseline files except `run_cov.sh`; commit `171a073` additionally adds 3 `run_cov.sh` lines (`bpu_irq_reset_pending_mid`, `bpu_irq_reset_pending_late` + `PLAIN_ALSO`), needed for the 87-run set. Use commit `171a073` (or `INT3.md` §1.2) to reproduce the integrated baseline exactly.

# WTESTS_REPORT — T-1/T-3/T-4 (Q9 waiver minimization + Q10 «добить тесты»)

> **INTEGRATED in `171a073` (2026-12-25):** `wtests.patch` + `run_cov.sh` применены в
> baseline вместе с C31F: **T-1** `bpu_smc_ibtb_other` и **T-3**
> `bpu_ras_early_trained` (+ special `_mid`; `PLAIN_ALSO`) в baseline;
> **69 BPU tests / 87 core runs** (62 plain + 25 special); RTL unchanged ==
> `bpd@7781aa6`. **T-1** закрыл W-35/W-37: CG-13 **37/38** (`x_class_hit` 10/10 incl.
> `other×hit` hit=1; `x_hit_prio` 7/8 incl. `hit×btb_wins` hit=1; only `miss×ibtb_wins`
> W-36 remains) → **136 proposed / 117 remaining**, adjusted **709/826 = 85.84%**;
> covered **709/962 = 73.70%**, Score **86.1011**; `-a`-эквивалент 712/962 = 74.01%,
> Score 86.2763, CG-10 44/136, remaining 114, adjusted 86.20%. **T-3** тест PASS, но
> бин `early×trained` недостижим → **W-33 keep** с исправленным rationale (TB/model edge
> timing). **T-4** `imem×yes` структурно недостижим → **N-3** кандидат (не утверждён;
> 137/116/85.94% при принятии). **T-2** CG-07 — config-scoped план (не реализован).
> Clean regression: L2 69/69, imem/dmem 414/414, ISA 56/56, core 87/87, CFG-13 37/37.
> Waivers/CG-09 3 cross не утверждены. Текст ниже — pre-integration evidence
> (64 tests / 80 runs); актуальные числа — этот блок и `INT3.md`/`WAIVERS_REVIEW.md`
> Addendum 2.
>
> **Дата:** 2026-12-25. **База (historical pre-integration):** `/home/toast/pvo_wtests`,
> HEAD `04e6324` (detached; fixed-RTL baseline: 62 BPU tests / 77 core runs). **RTL `scr1/src/**` не изменялся; коммитов/push нет; другие worktree не затрагивались.** Новые тесты/скрипты — в `wtests.patch` (diff от `04e6324`); apply-check на чистом `04e6324` — OK.

**Краткий итог:** реально закрыт **T-1** — 2 бина CG-13 (`x_class_hit: other×hit`, `x_hit_prio: hit×btb_wins`) тестом `bpu_smc_ibtb_other`. **T-3** реализован (no-crt тест `bpu_ras_early_trained`, L2/core PASS, mid-reset `warm×mid×trained`), но целевой бин `early×trained` **не достигается** из-за порядка обновления модели/момента сброса в TB (`bp_pred_pkg.sv:107-118`), не из-за crt0. **T-4** (`imem×yes`) **структурно недостижим** в этой интеграции: `imem_wait` требует `req_fifo_full` (`scr1_imem_ahb.sv:85`), а при `q_ocpd_h=8` AHB request-FIFO пуст (redirect-term даёт `req=1`, но `ack=1`); 448 full-queue redirect в sweep 28 паттернов `+IMEM_STALL` — ни одного `ack=0`. **T-2** (CG-07, BHT16/BTB256) не реализован — план/ограничение ниже (нужна новая CFG-сборка + coverage merge + directed alias-тест).

---

## 1. T-1 — `bpu_smc_ibtb_other` (CG-13 `other×hit`, `hit×btb_wins`) — ЗАКРЫТО

**Файлы:** `scr1/sim/tests/bpu/bpu_smc_ibtb_other.S`, `bpu_smc_ibtb_other.ld` (в `wtests.patch`).

**Сценарий (легальный SMC + `fence.i`):**
- `W=0x2000` изначально содержит косвенный `jalr ra, t1, 0` (call). Исполнение train'ит I-BTB в PC `0x2000` → `old_entry=0x2240`.
- `old_entry` патчит `W` в прямой `jal x0, new_entry` (`new_entry=0x2340`), делает `fence.i` (флашит BTB, но не I-BTB: у I-BTB нет flush-порта, `scr1_pipe_ifu.sv:1246-1263`, `scr1_pipe_ibtb.sv:44-70`) и уходит на NOP `0x1FFC`, чтобы `W` был достигнут последовательно.
- На голове `W`: класс `other` (прямой JAL), raw `ibtb_hit_head=1`, `bp_any_taken=1` (прямые jump'ы всегда predicted-taken), `ibtb_predict_vd = ibtb_is_ind & ibtb_hit_head = 0` (`scr1_pipe_ifu.sv:1261`) ⇒ I-BTB prediction не используется, цель берётся из прямого JAL. В coverage: `other×hit` и `hit×btb_wins` (prio=2).
- Self-check: `a0==0` только на архитектурной ветке; повторный заход на `old_entry` (если бы stale I-BTB target был использован) помечен `a0=3`. Основной оракул — strict L2 full-trap + 1 MiB memory vs ISS.

**Evidence:**
- L2 default: `/tmp/wtests_l2_t1.log` — `L2 PASS bpu_smc_ibtb_other`: full-trap 81 instructions, 0 mismatches; MEM 262144 words (1048576 bytes) identical.
- L2 c wait-state: `IMEM=55555555,DMEM=1`, `IMEM=AAAAAAAA,DMEM=1`, `IMEM=1,DMEM=55555555` — все PASS (`/tmp/wtests_l2_new_t1_*.log`).
- RV32IM (CFG-13) build: `/tmp/wtests_l2_rv32im_bpu_smc_ibtb_other.log` — PASS.
- Core UVM: `/tmp/wtests_core_t1.log` — `PASS: 82 instructions`, `UVM_ERROR: 0`, `UVM_FATAL: 0`, `BPU_SVA_SUMMARY CORE failures=0`, `sb_l2: 82 instructions compared, 0 trap-tail, 0 mismatches`, cycles=117, instret=83.
- Targeted coverage `/tmp/wtests_cov_t1/` (run_cov `-n "bpu_smc_ibtb_other"`): `report/xcrg_func_cov_report.txt` + `html/grp12.html`:
  - `x_class_hit`: `other × hit` Hit Count = **1**; `other × miss` = 9; `x_class_hit` 4/10.
  - `x_hit_prio`: `hit × btb_wins` Hit Count = **1**; `hit × btb_wins` — covered (uncovered: `miss×ibtb_wins`, `hit×{ras_wins,ibtb_wins,none}`); `x_hit_prio` 4/8.
  - `miss × btb_wins` = 7 (существовавший бин) — не сломан.

---

## 2. T-3 — `bpu_ras_early_trained` (CG-11 `early×trained`) — тест реализован, бин НЕ достижим (TB/model timing)

**Файлы:** `scr1/sim/tests/bpu/bpu_ras_early_trained.S`, `bpu_ras_early_trained.ld`; в `run_cov.sh` добавлены special-run `bpu_ras_early_trained_mid` (`MID_RESET_AT_CYCLE=11,MID_RESET_LEN=4`) и plain-вхождение в `PLAIN_ALSO`.

**Что сделано:**
- No-crt линковка: `.nocrt` на reset vector `0x200` (`SCR1_ARCH_RST_VECTOR='h200`, `scr1_arch_description.svh:217`); `crt.S` линкуется на `0x500`, но не исполняется (заглушка `main` для линковки).
- Первая инструкция на `0x200` — `call body` (ассемблируется как `jalr ra, 0x208(x0)`, rd=ra ⇒ `ras_is_call=1`). RAS push на head-consume подтверждён отладочным монитором (вне worktree): `t=120000 hc=1 raspush=1 instret=0`, retire на следующем такте `t=130000 instret=1 exupc=0x200` (`/tmp/wtests_t3_dbg_N11.log`).
- Plain-прогон и mid-reset прогон (`MID_RESET_AT_CYCLE=11`, 4 такта) проходят.

**Evidence:**
- L2 default: `/tmp/wtests_l2_t3.log` — `L2 PASS bpu_ras_early_trained`: 4 instructions, 0 mismatches; MEM identical. Wait-state прогоны — PASS (`/tmp/wtests_l2_new_t3_*.log`); RV32IM — PASS (`/tmp/wtests_l2_rv32im_bpu_ras_early_trained.log`).
- Core UVM plain: `/tmp/wtests_core_t3_plain.log` — `PASS: 5 instructions`, `UVM_ERROR: 0`, `BPU_SVA_SUMMARY CORE failures=0`, 0 mismatches.
- Core UVM mid-reset N=11: `/tmp/wtests_cov_t3/logs/bpu_ras_early_trained_mid.log` — PASS 5 instructions, `UVM_ERROR: 0`, `BPU_SVA... failures=0`, 0 mismatches.
- Merged targeted coverage `/tmp/wtests_cov_t3/` (plain + mid): `html/grp10.html`, `x_stage_before`:
  - `early × clean` hit=4 (покрыт и до T-3),
  - `mid × trained` hit=2 (покрыт и до T-3, `bpu_reset_trained_mid`),
  - **`early × trained` hit=0** — целевой бин не закрыт.
- Sweep `MID_RESET_AT_CYCLE=1..16` (`/tmp/wtests_t3_sw/`): N=1..10 → только `early×clean`; N=11..16 → `early×clean` + `mid×trained`; ни при одном N нет `early×trained`.

**Почему `early×trained` не достигается (исправленное обоснование):**
- В `CFG_RV32IMC_MAX` включены DEC/EXE-стадии, поэтому head-consume и retire разделены одним тактом: `t=120000` (head-consume call, `ras_push=1`, `instret=0`), `t=130000` (`instret=1`). `bp_pred_pkg` обновляет модель RAS не на negedge, а после `@(posedge vif.clk); #1;` (`bp_pred_pkg.sv:107`), и если на этом posedge уже поднят `rst_n=0`, обновление **пропускается** (`bp_pred_pkg.sv:115-119`: «Mid-run reset asserted asynchronously after the negedge capture … keep RM-01 intact … continue»).
- Reset-хук `+MID_RESET_AT_CYCLE` умеет asserts только на posedge:
  - N=10: reset на posedge сразу после head-consume (`t=120000` → posedge) ⇒ model-update пропущен ⇒ на следующем negedge состояние `clean`, `n_instret=0` ⇒ `early×clean`;
  - N=11: reset на следующем posedge (после negedge `t=130000`, где `instret=1` уже увеличил `n_instret`) ⇒ `mid×trained`.
  - Между этими двумя posedge reset-хук не может вставить событие, а `n_instret` уже станет 1. Поэтому **ни один N не даёт `early×trained`** при текущем TB/model.
- Это **не crt0-ограничение** (первая инструкция уже `call` на `0x200`), а порядок «model update после posedge+1ns» vs «reset на posedge» (harness/model-edge timing). Если TB-хук сможет assert'ить reset после `posedge+1ns` (или будет ≥2 такта между head-consume и retire, например другая pipeline-конфигурация), тест даст бин без изменений в тесте.
- **Рекомендация:** оставить W-33 `early×trained` как waiver с исправленным обоснованием «TB reset/model-update ordering» (не «crt0»). Тест `bpu_ras_early_trained` оставить как регресс no-crt reset-vector пути и доказательство; если owner не хочет +2 прогона ради не закрытого бина — тест можно drop'нуть без потери покрытия (T-3 тогда не меняет counts).

---

## 3. T-4 — `imem×yes` (CG-08 `x_stall_flush`) — НЕ достижим (структурно в этой интеграции)

**Что проверено:**
- Использован существующий `bpu_misfetch_q4`: он даёт 16 циклов redirect при полной очереди `q_ocpd_h=8` (misfetch на голове) в каждом прогоне. Special-прогоны с `+IMEM_STALL`; отладочный монитор (в `/tmp/wtests_dbg`, worktree TB не менялся) печатал на каждом `q_flush_req & q_ocpd_h=8`: `req`, `ack` (IFU `imem_req_ack = ~req_fifo_full`), `req_fifo_full`, `wptr/rptr`, `hready`.
- Sweep 28 паттернов `IMEM_STALL` (FFFFFFFF, 7FFFFFFF, 3FFFFFFF, 1FFFFFFF, 0FFFFFFF, F7FFFFFF, EFFFFFFF, DFFFFFFF, BFFFFFFF, 7F7F7F7F, FFFFFF7F/ BF/ DF/ EF/ F7/ FB/ FD, 00000000, 12345678, 87654321, F0F0F0F0, 0F0F0F0F, 33333333, CCCCCCCC, 5555AAAA, AAAA5555, 00FF00FF, FF00FF00; по 16 flush = **448 full-queue redirect**): **ни одного** flush с `ack=0`/`fifo=1`; waits (до 9/прогон) всегда при `q=2/3/6/7`. Логи: `/tmp/wtests_t4_dbg_55555555.log`, `/tmp/wtests_t4_dbg_12345678.log` (16 flush, `flush_ack0=0`, waits=8/7; flush всегда `ack=1 fifo=0 hready=1`).
- Targeted coverage `/tmp/wtests_cov_t4/` (`bpu_misfetch_q4` plain + `IMEM_STALL=55555555`; оба PASS, 0 mismatches/SVA): `html/grp7.html`, `x_stall_flush`:
  - `none × yes` = **32** (full-queue flush есть),
  - `imem × no` = **194** (I-side wait'ы есть),
  - **`imem × yes` = 0**; `dmem×*` = 0.
- `bpu_misfetch_q4` + `IMEM_STALL=00000000` отдельно (`/tmp/wtests_t4/q4_stall0`): `none×yes`=16, `imem×no`=226, `imem×yes`=0.

**Почему структурно недостижимо:**
- `f8_stall = imem` требует `imem_wait = ifu2imem_req_o & ~imem2ifu_req_ack_i` (`bp_cov_pkg.sv:858-860`, `pred_if.sv:1080`), `f8_flush_full = q_flush_req & q_ocpd_h>=8`.
- В `CFG_RV32IMC_MAX`: `SCR1_NEW_PC_REG` **не определён** (проверено `xvlog -d SCR1_CFG_RV32IMC_MAX`), поэтому активна ветка `ifndef` и redirect-term действительно есть: `ifu2imem_req_o = (pc_new_req_i2 & ~imem_pnd_txns_q_full & ~stop) | (...)` (`scr1_pipe_ifu.sv:775-776`). `q_flush_req = pc_new_req_i2 | stop_fetch` (`:489`). Т.е. на redirect при `q=8` IFU действительно выставляет `req=1`.
- Но `ack` IFU — это не AHB `hready`, а `~req_fifo_full` AHB-моста (`scr1_imem_ahb.sv:85`; `SCR1_IMEM_AHB_OUT_BP` определён всегда, `scr1_arch_description.svh:207`, FIFO 1-запись). Для `imem_wait=1` нужен `req_fifo_full=1`, т.е. в мосте уже лежит принятый, но не снятый запрос.
- При `q_ocpd_h=8` и без redirect `q_free_w_next=0` ⇒ `q_has_free_slots=0` (`scr1_pipe_ifu.sv:596-600`) ⇒ новых запросов IFU не выдаёт; при переходе `q: 6→8` приходит response, и `pending≥1` не даёт `q_has_free_slots` (для q=6 без consume `free_w=1`, `1>pending` ложно; при consume очередь уходит ниже 8). Мост снимает FIFO на каждом `hready` response-цикле (`req_fifo_rd`), а при `req_fifo_full=1` новую запись не принимает (`req_fifo_wr = ~full & imem_req`).
- Следовательно, в цикле, когда `q=8` и приходит redirect, request-FIFO пуст → `ack=1` → `imem_wait=0`. А когда `imem_wait=1` (`req_fifo_full=1`), `q≤7`. Это инвариант данной связки IFU+AHB-мост; он согласуется с наблюдавшимся ранее `max q=7 на redirect при IMEM_STALL` и с 448/448 прогонами выше.
- **Вывод:** `imem×yes` недостижим без RTL/TB change (например, более глубокая FIFO запросов/иной ack или изменение модели stall/flush); формулировка «достижим directed-тестом» из `REMAINING_117.md` не подтвердилась — она учитывала redirect-term в IFU, но не `req_fifo_full` в мосте. **Рекомендация:** добавить N-3 в waivers с обоснованием «structural: imem_wait ⇒ bridge req-FIFO full ⇒ not both q=8 & flush»; до решения owner — remaining.

---

## 4. T-2 — CG-07 `x_bht_n_btb_n` (6) — план/ограничение (не реализован в этой итерации)

- **Легальность:** `SCR1_BP_BHT_SIZE` и `SCR1_BP_BTB_SIZE` — независимые параметры (`scr1_arch_description.svh:167,176`); зависимости `BHT≥BTB` в RTL/compile-time нет. Все CFG матрицы (1024/256, 128/64, 16/16, 4096/256) имеют `bht_w≥btb_w`; BHT16/BTB256 (`bht_w=4 < btb_w=8`) легальна, но **отсутствует** в `run_cfg.sh` (CFG-01..13, CFG-RAS8, CFG-Q2OFF, CFG-15-00..36) и в CFG-15 (там перебираются только enables, размеры фиксированы). CG-07 сэмплируется только core-UVM coverage-моделью (`bp_cov_pkg.sv:1205-1233`), не L2.
- **Что нужно для закрытия:** (1) новая CFG-сборка (build-local копия `scr1/src` с `SCR1_BP_BHT_SIZE=16`, `SCR1_BP_BTB_SIZE=256`, как это делает `run_cfg.sh` для CFG-13), (2) core xsim coverage-прогон под этой CFG и merge его covdb с default (иначе бины не попадут в merged-отчёт), (3) directed alias-тест.
- **Эскиз directed-теста** (готов к реализации, если owner одобрит новую CFG): 7 taken-сайтов с одинаковым BHT-индексом `pc[4:1]=0` и разными BTB-индексами `pc[9:2]`: `0x2020` (BTB idx 8), `0x2040` (16), `0x2060` (24), `0x2820` (8; разделяет BTB idx с `0x2020`), `0x2800` (BTB idx 0), `0x2000` (0; разделяет с `0x2800`), `0x3000` (0; разделяет с обоими). Порядок исполнения даёт: `0x2020,0x2040` → `n2×n1`; `+0x2060` → `n3_4×n1`; `+0x2820` → `n3_4×n2`; `+0x2800` → `n5plus×n1`; `+0x2000` → `n5plus×n2`; `+0x3000` → `n5plus×n3`. (Существующие `bpu_alias_*` имеют сайты, кратные 0x400/0x800, т.е. с одинаковым BTB-индексом, и 6 бинов не закрывают.)
- **Ограничение/решение owner:** новая CFG — это расширение scope P09/M6 (не только тест); в таймбокс не включено. Fallback: reclassify `x_bht_n_btb_n` (6) как config-scoped waiver с исправленным обоснованием «structural only for bht_w≥btb_w».

---

## 5. Валидация и counts

**Собрано/прогнано:**
- `build_bpu_tests.sh -o /tmp/wtests_bpu`: **64 tests** (`/tmp/wtests_build_bpu.log`), 62 старых + 2 новых.
- L2 full (`build_l2.sh -o /tmp/wtests_l2`; `run_l2.sh -b /tmp/wtests_l2 -t /tmp/wtests_bpu`): **64/64 PASS**, full-trap + memory identical (`/tmp/wtests_l2_full.log`, 24.6 s).
- Новые тесты дополнительно: 3 mixed imem/dmem wait-паттерна (PASS) и RV32IM/CFG-13 сборка (PASS) — см. §1/§2.
- Core UVM xsim: `OUT=/tmp/wtests_core run.sh build` (build commit `04e6324`); plain-прогоны обоих тестов — 0 mismatches, `UVM_ERROR=0`, `BPU_SVA_SUMMARY CORE failures=0`; T-3 mid-reset — также PASS/0/SVA0.
- Targeted coverage: `/tmp/wtests_cov_t1` (T-1), `/tmp/wtests_cov_t3` (T-3 plain+mid), `/tmp/wtests_cov_t4` (T-4 plain+IMEM_STALL) — все прогоны PASS; HTML/текст-отчёты xcrg в соответствующих каталогах.
- **Полный default core-регресс (80 прогонов = 60 plain + 14 special + 6 bench, `PERF_TESTS_DIR=/tmp/xsimcov_perf/tests`):** см. §5.1 (обновляется после завершения; см. также `/tmp/wtests_cov_full.log`). `-a` (`bpu_stress`) не перезапускался.

### 5.1 Полный регресс (факт)

- **Default core-регресс: 80/80 PASS** (`/tmp/wtests_cov_full.log`; 60 plain + 14 special + 6 bench; `tests.list` = 80 строк; `UVM_ERROR=0`, `BPU_SVA_SUMMARY CORE failures=0`, 0 mismatches во всех логах; `COV RUN FAIL` = 0).
- **Merged functional coverage:** **709/962 = 73.70%** (baseline 707/962 = 73.49%), xcrg `Coverage Score` **86.1011** (baseline 85.8847). Прирост = ровно **+2** бина CG-13:
  - `cg_ibtb` **37/38** (baseline 35/38): `x_class_hit` 10/10 (в т.ч. `other×hit` hit=1), `x_hit_prio` 7/8 (в т.ч. `hit×btb_wins` hit=1; единственный uncovered — `miss×ibtb_wins`, W-36);
  - `cg_reset_init` **20/25** (без изменений): `x_stage_before` uncovered `early×{trained,steered}`, `late×clean`; `early×trained` hit=0 (T-3 не закрыт);
  - `cg_ifu_if` **36/39** (без изменений): `x_stall_flush` uncovered `imem×yes` и `dmem×yes`; `none×yes`=32, `imem×no`=384, `dmem×no`=29 (T-4 не закрыт);
  - `cg_alias` **34/40** (без изменений; CG-07 6 бинов остаются).
- Merged report: `/tmp/wtests_cov_full/report/xcrg_func_cov_report.txt`; HTML: `/tmp/wtests_cov_full/html/` (`grp12.html` — CG-13, `grp10.html` — CG-11, `grp7.html` — CG-08).

### 5.2 Влияние на baseline counts

| Метрика | Baseline | После | Комментарий |
|---|---:|---:|---|
| BPU тесты (сборка) | 62 | **64** | +`bpu_smc_ibtb_other`, +`bpu_ras_early_trained` |
| Core UVM default runs | 77 (58 plain + 13 special + 6 bench) | **80** (60 + 14 + 6) | +2 plain; +1 special `bpu_ras_early_trained_mid`; `run_cov.sh` обновлён; `-a` дал бы 81 |
| L2 full (default) | 62/62 | **64/64** | фактически прогнано, full-trap + memory |
| CFG-13 (RV32IM, RVC-free) | 25 | **27** (оценка) | оба новых теста RVC-free и прошли RV32IM L2 вручную; полный `run_cfg.sh` не перезапускался |
| CFG-15-00..36 | 10 directed/CFG | **10** | `DIRECTED` не менялся; новые тесты не добавлены |
| CFG-01/02/09/12 (all tests) | 62/CFG | **64/CFG** (оценка) | не перезапускалось |
| X-sweep (`run_x4.sh` core default) | 69 (58 plain + 11 special) | **71** (оценка; 60 + 11) | T-3 mid special в `run_x4.sh` не добавлялся; X-sweep не перезапускался |
| Merged functional bins (default 77→80) | 707/962 | **709/962** (факт; см. §5.1) | +2 только от T-1 (`other×hit`, `hit×btb_wins`); xcrg Score 85.8847→86.1011; T-3/T-4 целевые бины не закрыты |

> Если owner решит не добавлять `bpu_ras_early_trained` (T-3 бин не закрыт): 62→63 теста, 77→78 runs (59 plain + 13 special + 6 bench, без mid special), 63/63 L2; T-1-эффект (+2 бина) сохраняется.

---

## 6. Рекомендация owner по waiver/remaining

- **Drop→test реально закрывается только:** CG-13 `x_class_hit: other×hit` (W-35) и `x_hit_prio: hit×btb_wins` (W-37) — тест `bpu_smc_ibtb_other`; факт merged: covered 707→**709** (+2, 709/962), **waivers 138→136**, `cg_ibtb` 35/38→37/38. Полный adjusted 709/826 = **85.84%** (было 707/824 = 85.80%) при прочих равных. `imem×yes` остаётся remaining; CG-07 6 и `early×trained` остаются waived (см. ниже). W-36 `miss×ibtb_wins` остаётся structural waiver.
- **W-33 `early×trained`** — оставить waiver, но **исправить обоснование**: не «crt0», а «TB mid-reset assert'ится только на posedge; model RAS update выполняется после posedge+1ns и пропускается при reset на этом posedge; retire call'а попадает в следующий negedge». При изменении TB-хука/тайминга (reset после posedge+1ns) или pipeline с ≥2 тактами head-consume→retire бин достижим; тогда тест `bpu_ras_early_trained` (уже готов) закроет его.
- **N-3 `imem×yes`** — рекомендую **добавить waiver** (structural, не timing): `imem_wait = req & ~ack` требует `req_fifo_full` AHB-моста; при `q_ocpd_h=8` без redirect запросы не выдаются, а при заполнении `q→8` `pending≥1` не даёт `q_has_free_slots`; следовательно на `q=8` redirect `ack=1`, `imem_wait=0`. До решения — remaining (1 бин).
- **CG-07 `x_bht_n_btb_n` (6)** — остаются config-scoped waiver, пока не одобрена новая CFG BHT16/BTB256 + coverage-прогон (см. §4); обоснование исправить: «structural only for bht_w≥btb_w».
- **N-1/N-2** — без изменений (не входили в T-1..T-4; см. `WAIVERS_REVIEW.md`).

---

## 7. Что не проверялось / ограничения

- Полный `run_cfg.sh` (CFG-01..13, CFG-15-00..36, CFG-RAS8, CFG-Q2OFF), CFG-13 full 27-тестовый L2, CFG-15 — не перезапускались; оценки counts в §5.2.
- `run_x4.sh` (X-injection/X-monitor, 4-state) для новых тестов/полного 71-набора — не перезапускался; X-sweep count оценён.
- `run_cov.sh -a` (`bpu_stress`, +3 CG-10 бина) и CG-10/CG-09 merged — не перезапускались (вне T-1..T-4).
- T-2 (BHT16/BTB256) не строился/не запускался; только план (§4).
- T-4 directed-тест не создавался: существующий `bpu_misfetch_q4` уже даёт full-queue redirect; специальный прогон `+IMEM_STALL=55555555` не добавлен в default regression (бин не закрывает; использован как диагностический).
- Кодовое покрытие xsim (`--cc_type sbct`), FSM/MC-DC (deferred), formal — не перезапускались.
- RTL `scr1/src/**` не менялся; `scr1/tb/uvm/core/run_cov.sh` изменён только добавлением T-3 special/PLAIN_ALSO; TB-хуки и модель покрытия не менялись.

---

## 8. Артефакты, apply-check, diff

- `WTESTS_REPORT.md` — этот отчёт.
- `wtests.patch` — diff от `04e6324`: 4 новых файла тестов + правка `run_cov.sh` (5 files, 198 insertions, 1 deletion). Apply-check на чистом `04e6324` (`git archive 04e6324` → `/tmp/wtests_applycheck`, `git apply --check wtests.patch`): **OK** (`APPLY_CHECK_OK`), затем `git apply` прошёл.
- `git diff --stat`: см. `/tmp/wtests_diffstat.txt` (5 files changed).
- Логи/БД: `/tmp/wtests_build_*.log`, `/tmp/wtests_l2_*.log`, `/tmp/wtests_core_*.log`, `/tmp/wtests_cov_t1/`, `/tmp/wtests_cov_t3/`, `/tmp/wtests_cov_t4/`, `/tmp/wtests_cov_full.log`, `/tmp/wtests_t3_sw/`, `/tmp/wtests_t4/`, `/tmp/wtests_t4_dbg_*.log`, `/tmp/wtests_t3_dbg_N*.log`, `/tmp/wtests_dbg/` (отладочный instrumentation вне worktree).
- **Коммитов/push нет; `git reset` после `git add -N` выполнен.**


---

**Arithmetic note (2026-12-25).** «Waivers 138→136» applies to T-1 only (W-35/W-37
drop→test, 2 bins covered). If N-3 (`imem×yes`) is adopted as a waiver as recommended, the
proposed count becomes **137**; T-3 (`early×trained`, W-33) stays waiver. Integrating T-1+T-3
gives **64 tests / 80 runs**; dropping T-3 gives **63 tests / 78 runs**; baseline before
integration was 62 tests / 77 runs, 707/962, 138 proposed/117 remaining. **Update after
integration (`171a073`, 2026-12-25):** T-1 and T-3 are integrated — baseline is **69 tests /
87 runs**, **709/962 = 73.70%**, Score 86.1011, **136 proposed / 117 remaining**, adjusted
**85.84%** (W-35/W-37 covered; T-4 structurally unreachable -> N-3 candidate; T-2 plan).
The 62/77/707/962/138/117 figures above are the pre-integration snapshot.
