# D-01/OI-11 — проверенный proposal фикса (safe-class BTB steer при `entered_high`)

> **Status: Fixed/Closed (verified).** RTL commit `7c15546` **`1 defect early`** in branch
> `bpd` (D-01/OI-11: IFU high-half early BTB steer suppression for safe/rvc_low,
> `entered_high` for any BTB configuration, same-cycle redirect-handshake correction; 1 file
> +29/−22); contract changes approved by owner 2026-12-22; merged into the verification
> baseline by `b91cee9`, verification collateral in `f9eeb05`. Clean regression on `f9eeb05`
> **PASS** — see [`FIXINT.md`](FIXINT.md) (62 tests / 77 runs, 707/962, 85.8847, 138/117,
> 85.80%; imem 372/372; core 77/77; X 69/69; matrix 52/52; codecov 118/118; formal PASSED).
> **The proposal evidence below is historical** (validated on pre-fix baselines); the defect
> is no longer open and the package is applied/integrated.

**Historical status (at proposal time, pre-fix):** подтверждённый дефект baseline RTL (S2, OPEN); proposal **не применён**; RTL main не
изменён. Патч: `d01fix.patch` (RTL `d01fix_rtl_only.patch` + optional `d01fix_optional.patch`).
Worktree-источник: `/home/toast/pvo_d01fix` (HEAD `c1f4793`, detached).

## Дефект

`bpu_overlap_rvi` (легальный overlap RVI на halfword-aligned PC `0x2002`/`0x2102`) под
I-side wait `IMEM_PATTERN ∈ {55555555, AAAAAAAA, 00000000}` архитектурно расходится с ISS
(imem 6×53 = **315/318**; 55-set = **327/330**; affected tests = `bpu_overlap_rvi` only; новые
тесты цикла 6 проходят все 6). Root cause: `scr1/src/core/pipeline/scr1_pipe_ifu.sv:1059`
`btb_steerable = btb_safe_fetch | (btb_rvclo_fetch & ~entered_high_ff)` — у safe нет
`~entered_high_ff`, а `entered_high_ff` компилируется только под `SCR1_BP_RVCLO`. При stall
handshake слова `0x2000` сдвигается, `~pc_new_req_i2` не маскирует safe-steer, fetch уходит на
цель low-half ветви (0x2008) вместо слова `0x2004`; high-half RVI собирается из чужого слова.
Evidence: BPU-off CFG-02 PASS; минимальный набор BTB+BHT CFG-15-21 FAIL; CFG-01/12/15-23/24/29/35
FAIL; cycle-trace; core xsim `+IMEM_STALL=55555555` FAIL; 36 SVA не ловят.

## Фикс

- `scr1_pipe_ifu.sv`: `entered_high_ff`/`entered_high_next` вынесены из `` `ifdef SCR1_BP_RVCLO ``
  под `` `ifdef SCR1_BP_BTB ``; redirect-ветка `pc_new_i2[1] & ~imem_handshake_done`; при RVCLO
  `btb_steerable = (btb_safe_fetch | btb_rvclo_fetch) & ~entered_high_ff`, без RVCLO
  `btb_safe_fetch & ~entered_high_ff`; `straddle` не гейтится. Trade-off: RVC-high early-steer
  при `entered_high=1` подавляется (ветвь доходит до head, BTFN/BHT redirect); альтернатива
  half-bit BTB описана в proposal.
- **Contract correction (опциональный блок):** старые RM-01/A-012/FV-007 кодировали «safe:
  always». На fixed RTL `safe+entered_high` реально встречается **1453 hits в 11/67 прогонов
  (0 fails)**; обновляются `bp_pred_pkg.sv` (RM-01), `bp_core_assertions.sv` (A-012 + новая
  **BPU-A-037**: safe steer ⇒ `!entered_high`, suppression-ветка, захват `target[1]`),
  `tb_top.sv` probe, `formal/fv_ifu.sv` (FV-007/FV-014). Требуется approval owner/change order
  плана (§2.2/§2.4): «safe и rvc_low: только при `~entered_high`».

## Валидация

- 53-набор (исходная, до цикла 6): L2 53/53; imem **318/318**; core 67/67; X 59/59; formal IFU BMC
  d8 + **covers 17/17** + **mut 2/2**; чувствительные 16/16; CFG-02/05/06/07/08/15-21 PASS; core
  xsim `+IMEM_STALL=55555555` PASS (A-037 hits=3); leaf/EXU PASSED.
- 55-набор combined с D-02 fix A: L2 55/55; **imem 330/330**; dmem 330/330; core 69/69; coverage
  **704/962 (73.18%)**, Score 85.7401, 138/120, adjusted 85.44% (см. `COMBINED.md`).
- Coverage impact D-01 fix: потеряно 3 бина (CG-02 `cond_rvc|steer_misfetch`, CG-06
  `steer_misfetch×p2`, CG-08 `q0|h1`); восстановление — special `bpu_overlap_rvi
  IMEM_STALL=00000000` (+1) и directed-тест/2 waiver по 2 contract-бина; см. `COMBINED.md`,
  `RECOVERY.md`.
- M5 fixed-RTL PASS: `lfsr` 52091→51598 (−0.946%, IPC 0.823→0.831), `mix` 26560→26049 (−1.924%, IPC 0.736→0.750), `stress` 356361→352611 (−1.052%, IPC 0.849→0.858); P01–P05 agg 228984→227980 (−20.32→−20.67%), +stress 585345→580591 (−23.98→−24.60%), MPKI/accuracy неизменны; `performance.md` §4a добавлен; на текущем baseline fixed-RTL числа приняты (§4a; `config_matrix.md` §3.2; `FIXINT.md`).

## Ограничения/не проверено

`SCR1_NEW_PC_REG` (не целевая; redirect-ветка требует отдельной проверки/ifdef); синтез/area/
timing; unbounded/default sizes/GSHARE; полная CFG-15/09..12; D-02 I-BTB/RAS не сбрасываются;
вариант B (EXU target compare) не реализован — FV-016 corrupt/non-SMC limitation остаётся.
