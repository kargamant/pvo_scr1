# Integrated D-01 + D-02 fix A + recovery + special + 3 SMC regressions — end-to-end validation

> **Note (2026-12-20):** this validation was run on the **pre-C31 baseline (55 tests /
> 69 runs)**; `integrated_full.patch` is not applied to main. With the C31-integrated
> baseline (58 tests / 72 runs, data commit `6382ef0`) applying
> `integrated_full.patch` gives **62 tests / 77 runs** — **validated in `INTEGRATED_C31.md`
> (`integrated_c31.patch`, apply-check `0e5f86b`): L2 62/62, imem 372/372, dmem 372/372,
> ISA 56/56, X 69/69, CFG 52/52 (CFG-13 30/30), codecov 118/118, coverage
> 707/962/85.8847/138/117/85.80%**. All numbers below are the historical pre-C31 baseline
> evidence (59/74, `integrated_full.patch`).


> Durable snapshot (`f258089`). Замечания §8.8 о необновлённых M5-доках относятся к моменту
> прогона worktree; в `f258089` добавлены `performance.md` §4a и синхронизированы report/plan/
> checklist/proposals. Актуальные числа — §7; baseline `performance.md` §4 остаётся baseline RTL.

**Worktree:** `/home/toast/pvo_integrated` (detached HEAD `c715c9a`; no commits/pushes made; other
worktrees untouched; main baseline `scr1/src/**` not modified by this run).
**Applied package (step 1):**
1. `git apply scr1/bpd_docs/proposals/combined.patch` — D-01/OI-11 + D-02/OI-13 fix A RTL,
   verification/formal/model updates, 3 SMC regressions `bpu_smc_btb*` (19 files in the patch:
   13 tracked + 6 new test files; sha256 `61c1a9c9…`).
2. `rec_new/bpu_steer_rvc_misfetch.S/.ld` copied into `scr1/sim/tests/bpu/` (new recovery test).
3. `git apply scr1/bpd_docs/proposals/rec_special.patch` — special
   `bpu_overlap_rvi_imemwait0` + `run_x4.sh`/`run_cov.sh` counters
   (`run_x4.sh` 62→63 / 51+11→52+11 at that commit; sha256 `7156c4bf…`).

**Full owner package diff:** `integrated_full.patch` (23 files: 15 modified tracked + 8 new test
files), sha256 `3b385e24d44ae4ee0af8e2ccb83fba855e9be215df5894f0cfc18d4abf40cf02`, 1040 lines.
`git apply --check` on fresh clean `c715c9a` **OK** and on fresh clean `3872bad` **OK**
(`/tmp/int_apply_c715`, `/tmp/int_apply_3872`). Regeneration recipe used:
`git add -N <8 new tests>; git diff > integrated_full.patch; git reset`.
After `git reset`, `git diff --stat` (tracked) is 15 files, 161 insertions(+), 43 deletions(-);
`git apply --stat integrated_full.patch` is 23 files, 568 insertions(+), 43 deletions(-).
`integrated_full.patch` and this report are the only non-test untracked deliverables; the 8 new
test files are untracked in the working tree as intended for an uncommitted owner package.

**Verdict:** the full integrated package passes every gate that was run on the unified tree:
**59 tests / 74 core-UVM runs / 707-962 bins, score 85.8847, 138 waivers / 117 remaining,
adjusted 85.80%**, L2 59/59, imem 354/354, dmem 354/354, ISA 56/56, core 74/74, X-sweep 66/66
(+L1 130/0), config matrix 52/52, CG-09 13/13 merged 31/34, code coverage 115/115, formal
leaf/EXU/IFU PASSED, M5 re-measured on fixed RTL. **No gate failed.** Remaining issues are
pre-existing/not-in-scope (synthesis/timing/area, FV-016 corrupt/non-SMC, §5.3 code-coverage
targets, FSM/MC-DC, `-a`/off-union CG-10, full CFG-15 scope) and documentation sync (M5 numbers
changed; see §8).

---

## 1. Test set / run counts (actual)

- Build: `scr1/sim/build_bpu_tests.sh -o /tmp/int_bpu` → **59 tests**
  (47 hand-written incl. `bpu_stress` + 12 random; baseline 55 + 3 SMC + recovery).
  (`/tmp/int_build_bpu.log`)
- ISA build: `build_isa_tests.sh -o /tmp/int_isa` → **56 tests**.
- **Core UVM `tests.list` = 74 runs** = **52 plain + 22 special**
  (13 base special runs incl. `bpu_overlap_rvi_imemwait0` + 6 CG-10 benchmark runs
  `wl_loops/pattern/callret/sort/lfsr/mix` + 3 ISA-baseline replacement runs
  `bpu_rvc_loop`/`bpu_alias_loop`/`bpu_misfetch`).
  Unique hex in `tests.list` = **64** (58 non-stress BPU tests + 6 benchmark images).
  `bpu_stress` is not run by the default 74-run set (only `-a`/`STRESS=1`), same convention as
  baseline 69-run set; it is validated by L2/imem/dmem/codecov/config and M5.
  Baseline for comparison was 69 runs / 60 unique hex.
- X-sweep core plan = **66 runs = 55 plain + 11 special** (58 unique non-stress tests;
  `bpu_stress` excluded); L1 leaf bench separate.

## 2. Validation results (integrated tree)

| Gate | Result | Evidence |
|---|---|---|
| L2 full-trap + memory (`FULL_TRAPS=1`) | **59/59 PASS**, 0 mismatches | `/tmp/int_l2.log` |
| imem wait-state sweep 6 patterns × 59 | **354/354 PASS** (`FFFFFFFF, 55555555, AAAAAAAA, 7FFFFFFF, FFFFFEFE, 00000000`) | `/tmp/int_imem_*.log` |
| dmem wait-state sweep 6 patterns × 59 | **354/354 PASS** | `/tmp/int_dmem_*.log` |
| ISA lock-step full-trap + memory | **56/56 PASS** | `/tmp/int_isa.log` |
| Core UVM (74 runs, all-on CFG-01) | **74/74 PASS**, 0 UVM_ERROR/FATAL, 0 SVA failures, 0 mismatches; 293 434 retired instructions across logs | `/tmp/int_cov.log`, `/tmp/int_uvm_work/logs/` |
| X-sweep L1 (4-state X leaf bench) | **PASS** checks=130 fail=0, SVA failures=0, inj_cycles=17 | `/tmp/int_x4.log`, `/tmp/x4_int/logs/l1_x_leaf.log` |
| X-sweep core (CFG-14/CFG-01 all-on) | **66/66 PASS**, `pass=66 fail=0`, 0 mismatches, 0 SVA failures, `xfail=0` in 66/66, 1 379 197 X-checks, 137 689 cycles, 116 519 instructions | `/tmp/int_x4.log`, `/tmp/x4_int/summary.txt` |
| Config matrix | **52/52 configs build+smoke PASS**, 0 test failures, `micro_bad=0`, `repeat_match=yes` all 52, streams identical vs CFG-01 for all RVC configs, elapsed 228 s | `/tmp/int_cfg.log`, `/tmp/int_cfg/cfg_results.csv`, `/tmp/int_cfg/summary.md` |
| CG-09 config coverage | **13/13 PASS**, merged **31/34** bins, `failures=0`; all-on `sva_state=full` | `/tmp/int_cg09.log`, `/tmp/int_cfg_uvm/report/xcrg_func_cov_report.txt` |
| Code coverage (`run_codecov.sh --with-isa`) | **115/115 L2 PASS** (59 BPU + 56 ISA), exit 0; numbers in §4 | `/tmp/int_codecov.log`, `/tmp/int_codecov/work/` |
| Formal leaf | **PASSED**: leaf unbounded small configs, covers 59/59 (11+10+8+10+10+10), mutations 4/4 | `/tmp/int_formal_leaf.log` |
| Formal EXU | **PASSED** (bounded): BMC depth 4, covers 32/32 (depth 5), mutations 7/7 | `/tmp/int_formal_exu.log` |
| Formal IFU integration | **PASSED** (bounded): BMC depth 8 PASSED, covers **17/17** depth 10 (525 326 ms), mutations 2/2 | `/tmp/int_formal_ifu.log` |
| M5 performance (fixed RTL) | **PASS** (`run_perf.sh` self-check/ISS lock-step/memory/on-off stream/determinism); numbers in §7 | `/tmp/int_perf.log`, `/tmp/int_perf/perf_runs.csv`, `/tmp/int_perf/perf_summary.md` |

> **Примечание к formal-логу:** итоговая строка `/tmp/int_formal_ifu.log`
> `FORMAL_INTEGRATION: PASSED (bounded BMC depth 8; covers=1 mutations=1; NOT unbounded)`
> печатает счётчики integration-обвязки (1 cover/1 mutation); авторитетны детальные строки
> того же лога: `ifu.COV HIT 17/17` (depth 10) и обе мутации `CAUGHT` (2/2); см.
> `scr1/bpd_docs/formal/REPORT.md`.

### 2.1 Core UVM details

- 74/74 PASS; all logs contain `UVM_ERROR : 0`, `UVM_FATAL : 0`, `BPU_SVA_SUMMARY CORE
  failures=0`, `0 mismatches`; total 293 434 instructions.
- New tests in core UVM (all PASS, 0 errors/SVA/mismatches):
  - `bpu_smc_btb`: 82 instr, 121 cycles, 2787 checks, events BHT=2 BTB=7 IBTB=3 RAS=2;
  - `bpu_smc_btb_cond`: 82 instr, 122 cycles, 2816 checks, BHT=4 BTB=7 IBTB=3 RAS=2;
  - `bpu_smc_btb_rvclo`: 81 instr, 120 cycles, 2763 checks, BHT=2 BTB=7 IBTB=3 RAS=2;
  - `bpu_steer_rvc_misfetch`: 72 instr, 104 cycles, 2421 checks, events BHT=3 BTB=6 IBTB=3 RAS=2;
  - special `bpu_overlap_rvi_imemwait0`: 92 instr, 247 cycles, 6 mispred, PASS
    (`IMEM_STALL=00000000`, xsim cmdline verified by `run_x4` separately; in `run_cov.sh`
    plain `bpu_overlap_rvi` is kept and the special is an additional run).

### 2.2 Merged functional coverage (74 runs, xcrg)

**707/962 = 73.49%**, **Score 85.8847**; **138 proposed waivers (unchanged)**, **117 remaining**
(CG-04 1, CG-06 1, CG-08 1, CG-09 19, CG-10 95), reachable 824, adjusted
**707/824 = 85.80%** — exactly the baseline numbers, **no new waivers required**.
Report: `/tmp/int_uvm_work/report/xcrg_func_cov_report.txt`, bin summary
`/tmp/int_uvm_work/report/cov_summary.txt`.

| CG | Name | covered/total | bin % | score % |
|---|---|---:|---:|---:|
| CG-01 | cg_pred_fetch | 63/68 | 92.65 | 94.39 |
| CG-02 | cg_head_predict | **77/92** | 83.70 | 91.35 |
| CG-03 | cg_resolve_train | 122/181 | 67.40 | 86.42 |
| CG-04 | cg_steer | **66/74** | 89.19 | 94.35 |
| CG-05 | cg_ras | 92/100 | 92.00 | 90.45 |
| CG-06 | cg_redirect | **96/122** | 78.69 | 89.32 |
| CG-07 | cg_alias | 34/40 | 85.00 | 94.64 |
| CG-08 | cg_ifu_if | **36/39** | 92.31 | 94.17 |
| CG-09 | cg_config | 12/34 | 35.29 | 38.89 |
| CG-10 | cg_perf | 41/136 | 30.15 | 58.00 |
| CG-11 | cg_reset_init | 20/25 | 80.00 | 88.89 |
| CG-12 | cg_err_neg | **13/13** | 100.00 | 100.00 |
| CG-13 | cg_ibtb | 35/38 | 92.11 | 95.62 |
| **TOTAL** | | **707/962** | **73.49** | **85.8847** |

Recovered-bin check (differential xcrg merges of the 74 per-test DBs):
- recovery `bpu_steer_rvc_misfetch`: `x_head_class_action` (`cond_rvc|steer_misfetch`) hit=1
  (full merged report line 989); excluding recovery drops `x_head_class_action` 23→22 and
  `x_reason_pcoff` covered 14→13 (16 total), i.e. the second recovered bin is
  `steer_misfetch×p2` (head_pc=0x2002). Single-test report also shows
  `x_head_class_action` `cond_rvc|steer_misfetch` hit=1.
- special `bpu_overlap_rvi_imemwait0`: `x_occ_high` `q0|h1` hit=**5** in merged report;
  excluding the special drops `x_occ_high` 10/10→9/10.
- 3 SMC regressions add 0 coverage bins (as expected); without recovery+special the integrated
  set is 704/962.

## 3. Config matrix and CG-09 (actual vs expected)

- **52/52** configs: 14 named + 37 `CFG-15-00..36` + triage `CFG-Q2OFF` + `CFG-RAS8`;
  build_ok=1, smoke=PASS, 0 failed tests, `micro_bad=0`, `repeat_match=yes` for all 52.
- `CFG-01/02/09/12`: **59/59** each (smoke cycles 696/1093/696/697; mispred 3/0/3/3).
- `CFG-13` (RV32IM, RVC-free): **27/27 PASS** — **actual, not 25/25**:
  `bpu_smc_btb` and `bpu_smc_btb_cond` are RV32IM-legal (`.option norvc`, no RVC encodings;
  `fence.i` is valid zifencei) and are included; only `bpu_smc_btb_rvclo` (has `c.j`/`c.nop`) and
  recovery `bpu_steer_rvc_misfetch` (`.word 0xE00900E3`) are auto-excluded. Excluded total = **32**
  of 59: 26 `c.*` sources (incl. `bpu_smc_btb_rvclo`), 4 `.word 0xE009`-only sources
  (`bpu_misfetch`, `bpu_misfetch_rvi`, `bpu_misfetch_q4`, `bpu_steer_rvc_misfetch`),
  `bpu_overlap_rvi`, `bpu_straddle_pair`. Filter in `run_cfg.sh` needed no change; the 27/27 set
  and excluded list are in `/tmp/int_cfg/CFG-13/tests_rv32im/` and `/tmp/int_cfg/CFG-13/result.txt`.
  (No test failed; the prompt's 25/25 estimate assumed all SMC tests auto-excluded.)
- `CFG-15-00..36`: **37 × 6/6 = 222/222 PASS**; other 10-test configs **10/10** each.
- `micro_bad=0`; all 7 microbenchmarks per key config L2 PASS; stream hashes identical vs CFG-01
  for all RVC-on configs. `CFG-09 == CFG-01` intact (cycles identical on all 7 workloads).
- **CG-09:** 13/13 configs PASS (`CFG-01..12`, `CFG-RAS8`; all-on configs `sva_state=full`),
  merged **31/34** bins (9 coverpoints 22/22 + 3 crosses 9/12; 3 structural crosses
  `x_bpred_dynamic/btb/ras` 3/4 each remain the proposed waivers), `failures=0`.

## 4. Code coverage (`run_codecov.sh --with-isa`, 115 tests)

**115/115 L2 PASS** (59 BPU incl. stress + 56 ISA), exit 0; per-test DBs and logs under
`/tmp/int_codecov/work/`. To separate RTL changes from test-set changes, a fresh baseline tree
(`git archive c715c9a`) was also run with its own 111-test set (55 BPU + 56 ISA) and identical
script/flags: `/tmp/int_codecov_base/work/` (111/111 PASS). Both runs use Verilator 5.055 with
`--coverage-line --coverage-toggle --coverage-branch --coverage-expr`.

| Scope | Line | Branch | Expr | Toggle |
|---|---|---|---|---|
| All instrumented points (RTL+TB) | 63.63% (1277/2007) | 56.74% (1255/2212) | 67.21% (1822/2711) | 52.95% (19627/37066) |
| RTL only (`scr1/src/**`) | 61.92% (1060/1712) | 55.13% (1085/1968) | 66.46% (1698/2555) | 52.63% (17709/33646) |
| BPU predictor blocks | 95.45% (42/44) | 95.24% (40/42) | 92.86% (52/56) | **50.12%** (2173/4336) |
| IFU (`scr1_pipe_ifu.sv`) | 94.57% (87/92) | 93.79% (136/145) | 90.35% (309/342) | 74.73% (1922/2572) |
| EXU (`scr1_pipe_exu.sv`) | 91.21% (83/91) | 88.00% (88/100) | 79.65% (227/285) | 76.58% (2538/3314) |
| BPU+IFU+EXU (plan §5.3 scope) | 93.39% (212/227) | 91.99% (264/287) | 86.09% (588/683) | 64.89% (6633/10222) |

Baseline 111-test values for comparison: BPU 95.35/95.12/92.45/49.65; IFU
94.57/93.79/90.35/74.71; EXU 91.21/88.00/79.43/76.57; scope 93.36/91.96/85.97/64.69.

Per-file deltas baseline → integrated:
- `scr1_pipe_btb.sv`: line 7/7→**8/8**, branch 5/5→**6/6**, expr 5/5→**8/8**,
  toggle 977/2464→**998/2468** (+21 hit/+4 new points). All new D-02 flush logic
  (`btb_flush_i`, `btb_wr_en`, flush branch) is covered hit; new 4 toggle points (flush input +
  wr_en) all toggle, plus array toggles from SMC/recovery tests: `valid_q[]` 234→249/512,
  `safe_q[]` 202→203/512, `rvclo_q[]` 67→68/512, `is_cond_q[]` unchanged 221/512.
- `scr1_pipe_ifu.sv`: same line/branch/expr counts; toggle 1920/2570→**1922/2572** (+2 hit/+2 new
  points: new `exu2ifu_fencei_i` port toggled both directions; D-01 `entered_high` gating added no
  new uncovered points). Uncovered line/branch/expr list only shifted line numbers (+2 in IFU
  due to inserted comments/ifdef): 5 line / 9 branch / 33 expr points, unchanged content.
- `scr1_pipe_exu.sv`: line 83/91 and branch 88/100 unchanged; expr 224/282→**227/285**
  (+3 hit/+3 new points, all covered: `exu2ifu_fencei_o = exu_queue_vd & exu_queue.fencei_req`);
  toggle 2536/3312→**2538/3314** (+2 hit/+2 new port points).
- `scr1_pipe_ibtb.sv`: toggle 285→**286/516** (`valid_q[]` 60→61/128) from new tests; no other
  change. `scr1_pipe_top.sv`: toggle +2/+2 (new `exu2ifu_fencei` wire toggled). TB toggle +6 hit
  (`tb_l2.sv` +3, `scr1_memory_tb_ahb.sv` +3) from the new tests.
- **No new uncovered line/branch/expr points in new RTL**; `uncovered.txt` changes only by IFU/EXU
  line-number shifts and BTB totals; `uncovered_toggle.txt` changes are the added points above
  plus the new-test toggles. New sha256: `uncovered.txt` `1def71ea…`, `uncovered_toggle.txt`
  `51beed33…`.

**Plan §5.3 target status (unchanged: NOT MET):** BPU line/branch/expr 100% only after the
unreachable waiver (RAS pop+push; bpred constant expr), toggle 50.12% < 90%; IFU
94.57/93.79/90.35/74.73 < targets; EXU 91.21/88.00/79.65/76.58 < targets; scope
93.39/91.99/86.09/64.89. FSM not measured (Verilator 5.055 `--coverage-fsm` internal error,
documented in `code_coverage.md` §3); MC/DC not measured; no approved toggle/waiver exclusion file.
New tests close **no new line/branch/expr points** beyond the new RTL itself; only toggle points
change.

## 5. Formal (re-run on integrated RTL, logs `/tmp/int_formal_*.log`)

- **Leaf** (`run_formal.sh`): PASSED — BHT16/BTB8/IBTB8/RAS2/4/8; BMC + unbounded k-induction on
  small alias-friendly configs; covers **59/59** (11+10+8+10+10+10); mutations **4/4** caught.
- **EXU** (`run_exu_formal.sh`): PASSED (bounded) — BMC depth 4; covers **32/32** (depth 5);
  mutations **7/7**; includes `exu_fencei` assert / DV-D02 changes.
- **IFU integration** (`run_integration.sh`): PASSED (bounded) — BMC depth 8; covers **17/17** at
  depth 10 (525 326 ms); mutations **2/2** (`rvclo_nosteer`, `safe_ends_position`).
- Limits unchanged: default sizes not proven; IFU/EXU bounded only; k-induction not run on
  IFU/EXU; **FV-016 corrupt/non-SMC BTB target limitation remains** (fix A only flushes BTB on
  `fence.i`, no EXU target compare); formal 4-state X open. See `proposals/COMBINED.md`.

## 6. Code/test inventory of the integrated package

`integrated_full.patch` (23 files, 568 insertions, 43 deletions):
- RTL (4): `scr1_pipe_btb.sv`, `scr1_pipe_exu.sv`, `scr1_pipe_ifu.sv`, `scr1_pipe_top.sv`
- formal (3): `fv_btb.sv`, `fv_exu.sv`, `fv_ifu.sv`
- UVM/assertions/model (8): `bp_core_assertions.sv`, `bp_pred_pkg.sv`, `bp_ref_pkg.sv`,
  `bp_x_leaf_tb.sv`, `tb_bp_top.sv`, `core/tb_top.sv`, `core/run_cov.sh`, `sim/run_x4.sh`
- new tests (8): `bpu_smc_btb.S/.ld`, `bpu_smc_btb_cond.S/.ld`, `bpu_smc_btb_rvclo.S/.ld`,
  `bpu_steer_rvc_misfetch.S/.ld` (latter identical to `proposals/rec_new/*`, sha256
  `79b59ecd…`/`a8e60914…`).

## 7. M5 on fixed RTL (owner-relevant: numbers change)

Method: `scr1/sim/run_perf.sh` on the integrated fixed RTL (`/tmp/int_perf`). For an
apples-to-apples baseline, the same script was run on a fresh clean `c715c9a` archive
(`/tmp/int_base_src` → `/tmp/int_perf_base`): it reproduces `performance.md` §4 exactly
(loops 30374, pattern 23536, callret 36915, sort 59508, lfsr 52091, mix 26560, stress 356361;
aggregates 228984 / 585345), confirming the comparison environment. All runs: PASS self-check,
ISS lock-step, memory compare, on/off retire-stream identical, determinism.

| Workload | Cycles off | Cycles on baseline | Cycles on fixed | Δ fixed vs baseline | ΔCycles fixed vs off | IPC on baseline→fixed | Mispred / MPKI / dir acc |
|---|---:|---:|---:|---:|---:|---:|---|
| loops | 44 250 | 30 374 | 30 374 | 0 | −31.36% | 0.929→0.929 | 1043 / 37.0 / 88.5% (unchanged) |
| pattern | 32 480 | 23 536 | 23 536 | 0 | −27.54% | 0.803→0.803 | 2181 / 115.4 / 73.4% (unchanged) |
| callret | 44 764 | 36 915 | 36 915 | 0 | −17.53% | 0.683→0.683 | 1223 / 48.5 / 55.1% (unchanged) |
| sort | 73 889 | 59 508 | 59 508 | 0 | −19.46% | 0.704→0.704 | 1676 / 40.0 / 82.7% (unchanged) |
| **lfsr** | 61 152 | 52 091 | **51 598** | **−493 (−0.946%)** | **−15.62%** | 0.823→**0.831** | 2929 / 68.3 / 71.4% (unchanged) |
| **mix** | 30 842 | 26 560 | **26 049** | **−511 (−1.924%)** | **−15.54%** | 0.736→**0.750** | 1860 / 95.2 / 72.8% (unchanged) |
| **stress** | 482 604 | 356 361 | **352 611** | **−3 750 (−1.052%)** | **−26.94%** | 0.849→**0.858** | 18 754 / 62.0 / 77.9% (unchanged) |
| **P01–P05 agg** | 287 377 | 228 984 | **227 980** | **−1 004 (−0.438%)** | **−20.67%** (was −20.32%) | 0.771→**0.775** | 10 912 / 61.8 / 77.3% (unchanged) |
| **P01–P05+stress** | 769 981 | 585 345 | **580 591** | **−4 754 (−0.812%)** | **−24.60%** (was −23.98%) | 0.819→**0.825** | 29 666 / 61.9 / 77.7% (unchanged) |

Key findings:
- **`stress` also changes**, not only lfsr/mix as stated in `COMBINED.md`/`D01_FIX.md`:
  356361→352611 (−3750 cycles, −1.052%). All three are RVC-containing workloads; the D-01
  high-half-entry fix improves them; loops/pattern/callret/sort are byte-for-byte cycle-identical.
- MPKI, conditional MPKI and direction accuracy are unchanged because instruction counts and
  mispredict counts are unchanged; only cycles/ΔCycles/IPC change. All 7 workloads remain faster
  than BPU-off; no regression > +0.5% (min improvement now −15.54%, max −31.36%).
- Core-UVM (74-run) M5 counters confirm the fixed values with the usual +1 cycle: `wl_lfsr`
  cycles=**51599** (was 52092), `wl_mix` cycles=**26050** (was 26561); instret/mispred unchanged
  (42877/2929, 19542/1860); `wl_loops/pattern/callret/sort` cycles unchanged (30375/23537/36916/59509).
  Core-UVM `stress` is not in the default 74-run set (only with `-a`), so its core-UVM number is
  **not re-run here**; Verilator L2 fixed = 352611 (a core-UVM `-a` run would be expected
  +1 = 352612, not asserted as measured). The per-run `BPU_COV_SUMMARY` `covered_bins/avg_cg_cov`
  strings in `performance.md` §5 differ from the current 74-run logs (e.g. `wl_lfsr`
  `covered_bins=408 avg_cg_cov=53.39%`, `wl_mix` `covered_bins=431 avg_cg_cov=55.15%`) and must
  be regenerated from the new logs rather than hand-edited.

### 7.1 What must be updated in docs when D-01/D-02 fix A is accepted

Baseline numbers in existing docs are baselines (correctly documented); the fixed-RTL numbers
above supersede them in "current/fixed" tables:
- `scr1/bpd_docs/performance.md`: §4 table rows `lfsr`, `mix`, `stress`, aggregates
  `P01–P05` and `P01–P05+stress` (cycles, ΔCycles, IPC, ΔMPKI unchanged); observation bullets
  (−13.88%…−31.36% → **−15.54%…−31.36%**; "mix faster by 13.88%" → **15.54%**); §5 CG-10 table
  `lfsr`/`mix` cycles (51599/26050) and `BPU_COV_SUMMARY` strings; §5 watchdog note
  (`lfsr 52092 / stress 356362` → 51599 / 352612 if core stress is re-run); §7/§8 claim rows and
  verdict lines with −20.32/−23.98, 0.615→0.771, −13.88…−31.36.
- `scr1/bpd_docs/config_matrix.md`: §3.x microbenchmark aggregate table CFG-01/09/11 rows
  (mix 26049, lfsr 51598, stress 352611, aggregates 227980/580591), CFG-10 row (mix 26049,
  lfsr 54611, stress 355737, agg 230702/586439), CFG-12/CFG-Q2OFF rows changed by fix
  (CFG-12: mix 27681, lfsr 69596, stress 426986; CFG-Q2OFF: mix 31867, lfsr 77537, stress
  523857), TP-060 "−20.32%" text and the sentence "0 cycles difference CFG-09==CFG-01" (still
  true, both 227980/580591); CFG-12 queue-2 anomaly remains triaged (`+13.81%` vs CFG-02,
  still above +0.5%; vs CFG-Q2OFF it is −10.24%).
- `scr1/bpd_docs/verification_report.md`: M5 summary/§M5 table (−20.32→−20.67, −23.98→−24.60,
  IPC 0.615→0.775 / 0.622→0.825, lfsr/mix/stress rows, range, §5.1/proposal references,
  line ~909 "wl_lfsr 51599 vs 52092, wl_mix 26050 vs 26561" add stress 352611 vs 356361 and
  note core stress not run), §M7/§8.1 status rows.
- `scr1/bpd_docs/verification_checklist.md` M5 line (−20.32/−23.98, IPC 0.615→0.771).
- `scr1/bpd_docs/proposals/COMBINED.md` and `D01_FIX.md`: M5 impact statement must include
  `stress` (356361→352611) and note lfsr/mix values in Verilator vs core-UVM (+1) convention.
- `scr1/bpd_docs/config_matrix.md` / `code_coverage.md` / `x4_xcheck.md` current-tree numbers
  should be refreshed for the accepted RTL (codecov numbers in §4, X4 66/66 etc.) as part of the
  owner sign-off, not silently mixing baseline and fixed trees.

## 8. Not verified / risks (explicit)

1. **Synthesis / timing / area / power**: not run; no Vivado implementation on fixed RTL.
2. **Formal gaps**: FV-016 corrupt/non-SMC BTB target limitation remains (fix A flushes BTB on
   `fence.i`, no EXU target compare); default BHT/BTB/IBTB sizes not proven; IFU/EXU bounded
   only; formal 4-state X open; D-01 `SCR1_NEW_PC_REG` caveat; I-BTB/RAS are not flushed by
   `fence.i` (BTB only, per design D-02 A); SMC without `fence.i` is outside contract.
3. **Functional coverage**: 707/962 = 73.49%, 117 remaining reachable bins (CG-04 1, CG-06 1,
   CG-08 1, CG-09 19, CG-10 95); 138 proposed waivers are not approved; CG-09 default-run
   12/34 and CG-10 41/136 (no `-a`/off-union; stress not in 74-run); `CG-10` `-a` stress and
   off-union (57/136 / 59/136) not re-run; P06/P07/P09 full out/deferred.
4. **Code coverage §5.3 targets not met**: toggle BPU 50.12%, IFU 74.73%, EXU 76.58%, scope
   64.89%; line/branch/expr misses remain in IFU/EXU (IMEM error injection absent, WFI, debug
   pbuf, TDU, IRQ, discard path); FSM not measured (Verilator internal error); MC/DC not
   measured; no approved exclusion file.
5. **Config matrix scope**: CFG-15 runs only 6 directed tests per combination (not full 59);
   CFG-13 set is 27 RVC-free tests (not 25); CFG-16/no-decode and gshare excluded; CFG-12
   queue-2 +13.81% lfsr anomaly remains triaged, not waived by owner.
6. **X4**: simulation 4-state only (L1 + 66 core all-on); no formal 4-state; `bpu_stress`
   excluded from X4 core (timeout convention).
7. **M5**: Verilator L2 only; `stress` core-UVM row not re-run (no `-a`); P06/P07/P09 not run;
   core-UVM `BPU_COV_SUMMARY` per-workload strings need regeneration; M5 docs not edited in
   this worktree (only reported here).
8. **Working tree hygiene**: no commit/push; `integrated_full.patch` + report untracked; 8 new
   tests untracked; main baseline `scr1/src/**` not changed. Reviewers should apply
   `integrated_full.patch` to a clean `c715c9a`/`3872bad` (checked OK) before any owner commit.

## 9. Recommendation to owner

**Adopt the full integrated package (59 tests / 74 runs; `integrated_full.patch` =
combined RTL + D-01/D-02 model/formal + 3 SMC regressions + recovery test + special run/scripts).**
Rationale:
- Every gate ran end-to-end on the unified tree and passed: L2 59/59, imem 354/354, dmem 354/354,
  ISA 56/56, core 74/74, X 66/66 (+L1 130/0), configs 52/52, CG-09 31/34, codecov 115/115,
  formal leaf/EXU/IFU PASSED, M5 PASS with strictly better cycles.
- Coverage is fully restored to baseline **707/962, 85.8847, 138/117, 85.80%** with **no new
  waivers**; recovery and special account for exactly the 3 bins lost by D-01 fix
  (`cond_rvc|steer_misfetch`, `steer_misfetch×p2`, `q0|h1`).
- The 3 SMC tests add no coverage bins but are the only default-suite regression for D-02 fix A
  (`fence.i` BTB flush) across L2/imem/dmem/core/X/CFG-13; they all pass and have no failures.
- Minimal alternative (56 tests / 71 runs: omit SMC regressions, keep recovery + special) has the
  **same coverage 707/962** and same RTL, but leaves D-02 fix A without default SMC regression
  coverage; only choose it if the owner explicitly scopes SMC out of the product contract.
- Before sign-off, owner should: (a) update M5/performance/config/verification docs with the
  fixed-RTL numbers in §7 (including `stress`); (b) decide on remaining waivers / code-coverage
  targets / FV-016 limitation; (c) run synthesis/timing/area on the fixed RTL; (d) commit as a
  normal reviewed change (this worktree is uncommitted by instruction).

## 10. Artifacts / logs index

- Patch: `/home/toast/pvo_integrated/integrated_full.patch` (sha256 `3b385e24…`).
- Report: `/home/toast/pvo_integrated/INTEGRATED_REPORT.md`.
- Logs: `/tmp/int_build_bpu.log`, `/tmp/int_build_isa.log`, `/tmp/int_build_l2.log`,
  `/tmp/int_l2.log`, `/tmp/int_imem_*.log`, `/tmp/int_dmem_*.log`, `/tmp/int_isa.log`,
  `/tmp/int_cov.log` + `/tmp/int_uvm_work/`, `/tmp/int_x4.log` + `/tmp/x4_int/`,
  `/tmp/int_cfg.log` + `/tmp/int_cfg/`, `/tmp/int_cg09.log` + `/tmp/int_cfg_uvm/`,
  `/tmp/int_codecov.log` + `/tmp/int_codecov/work/` (baseline `/tmp/int_codecov_base/`),
  `/tmp/int_formal_leaf.log`, `/tmp/int_formal_exu.log`, `/tmp/int_formal_ifu.log`,
  `/tmp/int_perf.log` + `/tmp/int_perf/` (baseline `/tmp/int_perf_base/`).
