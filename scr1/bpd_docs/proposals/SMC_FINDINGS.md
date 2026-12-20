# SMC + `fence.i` stale BTB — D-02/OI-13 findings

**Статус:** подтверждённый дефект baseline RTL (S2; S1 если SMC — продуктовое требование);
RTL не исправлен; proposal фикса A — `D02_FIX.md`/`d02fix.patch`; combined — `COMBINED.md`.

## Вердикт

Легальный self-modifying код (`sw` новой инструкции + `fence.i`) оставляет старую BTB-цель;
fetch уходит на stale target; EXU для direct jump/branch не сравнивает BTB target
(`bp_mispredict` direction-only), не редиректит; исполняется stale-инструкция. Это
эмпирическое подтверждение FV-016 limitation (BPU-A-025/F-016).

## Root cause (RTL)

- BTB без flush/invalidate: `scr1/src/core/pipeline/scr1_pipe_btb.sv:20-32,57-78` (только
  reset/update).
- `fence.i` только redirect на `inc_pc` и flush IFU-очереди: `scr1_pipe_exu.sv:803,814,830`.
- Direct jumps статически taken (`scr1_pipe_bpred.sv:110`); EXU mispredict =
  `(jb_taken ^ bp_dir_pred) & ~ras_hit & ~ibtb_hit` (`scr1_pipe_exu.sv:872/874`) без сравнения
  `jb_new_pc` с BTB target (RAS/IBTB target сравниваются, direct-BTB — нет).

## Evidence (диагностические тесты `smc_diag/`, baseline)

| Тест | CFG-01 | CFG-02 (BPU off) | CFG-06 / 15-03 (BTB only) | CFG-15-21 (BTB+BHT) | CFG-15-22 (+RVCLO) |
|---|---|---|---|---|---|
| `bpu_smc_btb` (direct JAL OLD→NEW) | **FAIL** (2 mismatch; rec77 stale instr под shadow PC NEW, a0=-7 vs 0) | PASS | **FAIL** (150 vs 81 records; TB может PASS — авторитетен L2) | **FAIL** | **FAIL** |
| `bpu_smc_btb_cond` (taken cond branch) | FAIL | PASS | PASS | FAIL | FAIL |
| `bpu_smc_btb_rvclo` (RVC-low `c.j`) | FAIL | PASS | PASS | PASS | FAIL |

ISA `fence_i` (riscv-tests) не ловит: патчит не-control `addi` + `jalr` (indirect → I-BTB, не
BTB), stale BTB-сайт не тренируется; `bpu_fencei` — голый `fence.i`. RVC-high stale target — по
RTL-анализу тот же путь (исполнением не проверялся).

## Severity / решение owner

S2 (S1 если SMC — продуктовое требование). Варианты: (A) flush/invalidate BTB на `fence.i`
(проверено — `D02_FIX.md`; закрывает SMC-путь, но не corrupt/non-SMC limitation); (B) EXU
target compare (закрывает и FV-016 limitation; не реализовано); (C) scope decision/waiver по
SMC. SMC в scope: ISA `fence_i` self-modifying PASS, явного exclusion в плане нет.

## SMC-прототип покрытия (`smc_diag/bpu_smc_rvc_p1.S/.ld`)

Stale BTB от RVI-odd JAL + SMC на `c.nop | c.jr a2` (цель = старой цели BTB) → fetch word
`entered_high=1`, RVC c.jr high; архитектурный поток точен. На baseline: L2 56/56, core PASS,
imem 6/6, single-test hit=2 (`rvi×p0×rviun`? нет — `rvc×p1×rviun`), CG-01 `cjr×taken` hit=1;
selective 709/962, 137 waivers, 116 remaining, adjusted 85.94%. **Не интегрирован**: на
проверенном fix A single-test hit=0/+0, selective 707/962; зависит от stale BTB. Oстальные
бины: `steer_misfetch×halfword` SMC не закрывает (`bpu_smc_misfetch_half` PASS, но
`bp_steer_hit=0`; stored/head BHT index совпадают); `imem×yes` — timing invariant.
`bpu_smc_rvc_p1` не входит в `combined.patch`.

## Не проверено

RVC-high stale target исполнением; все 37 CFG-15; RTL-фикс D-02 не применялся (proposal);
синтез/area/timing; полная матрица CFG-09..12.
