# D-02/OI-13 — проверенный proposal фикса A (flush/invalidate BTB на `fence.i`)

> **Status: Fixed/Closed (verified).** RTL commit `7781aa6` **`2 flush table`** in branch
> `bpd` (D-02/OI-13: BTB invalidate on `FENCE.I`; `exu2ifu_fencei_o`; flush priority over
> same-cycle training write; 4 files +31/−5); contract approved by owner 2026-12-22; merged
> into the verification baseline by `b91cee9`, verification collateral in `f9eeb05`. Clean
> regression on `f9eeb05` **PASS** — see [`FIXINT.md`](FIXINT.md) (62 tests / 77 runs,
> 707/962, 85.8847, 138/117, 85.80%; L2 62/62, imem 372/372, dmem 372/372, ISA 56/56, core
> 77/77, X 69/69, matrix 52/52, CG-09 31/34, codecov 118/118, formal PASSED; SMC regressions
> `bpu_smc_btb`, `bpu_smc_btb_cond`, `bpu_smc_btb_rvclo` PASS). **Scope note:** D-02 flushes
> BTB only — RAS is **not** flushed by `fence.i`; RAS flush on `fence.i` remains a separate
> owner-required check (2026-12-21), not part of this fix. **The proposal evidence below is
> historical** (validated on pre-fix baselines); the defect is no longer open and the package
> is applied/integrated.

**Historical status (at proposal time, pre-fix):** подтверждённый дефект baseline RTL (S2; S1 если SMC — продуктовое требование; OPEN);
proposal **не применён**; RTL main не изменён. Патч: `d02fix.patch` (RTL
`d02fix_rtl_only.patch` + optional `d02fix_optional.patch`); диагностические тесты —
`smc_diag/bpu_smc_btb*.S/.ld`; worktree-источник `/home/toast/pvo_d02fix` (HEAD `6698925`,
detached). Полный combined-патч с D-01 — `combined.patch` (см. `COMBINED.md`).

## Дефект

Легальный self-modifying код (`sw` новой инструкции + `fence.i`) оставляет stale BTB target;
fetch уходит на старую цель, EXU не сравнивает BTB target (`bp_mispredict` direction-only для
direct jump/branch), исполняется stale-инструкция (L2 vs ISS mismatch). Root cause: BTB без
flush/invalidate (`scr1_pipe_btb.sv:20-32,57-78`); `fence.i` только redirect/flush IFU
(`scr1_pipe_exu.sv:803,814,830`); EXU mispredict direction-only (`:872/874`), target сравнивается
только для RAS/IBTB. Подтверждено `bpu_smc_btb` (CFG-01 L2 FAIL, 2 mismatch; CFG-02 PASS;
CFG-06/15-03/15-21/15-22 FAIL; варианты cond/RVC-low; ISA `fence_i` не ловит — патчит `addi` +
`jalr`, не BTB-сайт). Детали — `SMC_FINDINGS.md`.

## Фикс A

- `scr1_pipe_btb.sv`: вход `btb_flush_i`; при flush `valid_q <= '0` с приоритетом над записью,
  `btb_wr_en = btb_upd_vd_i & ~btb_flush_i`; при `btb_flush_i=0` поведение бит-в-бит прежнее.
- `scr1_pipe_exu.sv`: `exu2ifu_fencei_o = exu_queue_vd & exu_queue.fencei_req` (то же условие,
  что у существующего FENCE.I redirect; `bp_mispredict`/EXU-логика не тронуты).
- `scr1_pipe_ifu.sv`: `exu2ifu_fencei_i` → `i_btb.btb_flush_i`; `scr1_pipe_top.sv`: провод.
  Всё под `SCR1_BP_BTB`; при BPU-off новых портов/логики нет. Flush на том же фронте, что
  redirect на `inc_pc`; следующий fetch читает пустой `valid_q`. I-BTB/RAS не сбрасываются
  (I-BTB target проверяется в EXU, RAS не входит в D-02); SMC без `fence.i` — вне контракта.
- **UVM-модель (обязательно с SMC-тестами):** `bp_ref_pkg.btb_flush()` (только valid) +
  сброс BTB в `bp_pred_pkg` на `exu_queue_vd & exu_fencei`; без неё `bpu_smc_rvc_p1` даёт 4
  `BP_PRED` `UVM_ERROR`, с ней 0; на default-тестах эффекта нет (`fence.i` исполняют
  `bpu_fencei`, `bpu_redirect_occ`, `bpu_redirect_prio`; `occ`/`prio` проверены).

## Валидация (55-тестовый baseline)

L2 55/55; dmem 330/330; imem **327/330** (D-01 остаётся); ISA 56/56; core 69/69 (0 mismatches/
SVA0); coverage **707/962 (73.49%)**, Score 85.8847, **138 waivers/117 remaining** без изменений;
X 61/61; CFG smoke CFG-01/02 55/55, CFG-06 10/10, CFG-15-03/21/22 6/6; SMC diagnostics
`bpu_smc_btb`, `_cond`, `_rvclo` **PASS 3/3** на CFG-01/02/06/15-03/15-21/15-22 (18 запусков;
ранее FAIL на CFG-01/06/15-03/15-21/15-22); formal leaf PASSED (59 covers, 4/4 mut; flush tied 0),
EXU D4/D5 PASSED (covers 32/32, mut 7/7; assert `exu_fencei`), IFU PASSED (BMC d8, covers 17/17,
mut 2/2; flush tied 0). Combined с D-01: см. `COMBINED.md` (704/962, imem 330/330).

## Coverage/прототип/регрессии

- `bpu_smc_rvc_p1` на baseline даёт CG-04 `rvc×p1×rviun` hit=2 и CG-01 `cjr×taken` hit=1
  (selective 709/962, 137/116), но зависит от stale BTB; на fix A single-test hit=0/+0, selective
  707/962 (+0) → **не интегрировать**.
- 3 регрессии `bpu_smc_btb*` (`smc_diag/`) — опциональный блок `combined.patch` (в `d02fix.patch` не входят):
  на baseline падают by design; после фикса PASS; coverage +0 бинов; при интеграции (58 тестов)
  L2 58/58, core 72/72, X 64/64.
- Вариант B (EXU target compare) не реализован; **FV-016/BPU-A-025 limitation для corrupt/
  non-SMC BTB target остаётся** (фикс A закрывает SMC+`fence.i` путь).

## Ограничения/не проверено

Синтез/area/timing; полная CFG-15/09..12; формальное доказательство динамики flush-пути (tied 0);
69-прогон с обновлённой моделью не перезапускался (default-эффект не ожидается; combined 69/72
выполнены с обновлённой моделью); SMC без `fence.i` вне контракта.
