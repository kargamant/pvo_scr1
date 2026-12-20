# TP-064 / BPU-RISK-01 / condition (g) — RM-01 mutation controls

> **Durable evidence:** эта копия (`proposals/MUT.md`) — отчёт о реализации/валидации RM-01 mutation controls; код и доки применены в main коммитом `e330793`; worktree `/home/toast/pvo_mut` (`d23671e` + `mut.patch`) — исторический артефакт валидации. Формулировки ниже («No commit/push», «mut.patch», «MUT_REPORT.md») описывают состояние worktree на момент валидации.

Worktree: `/home/toast/pvo_mut` (HEAD `d23671e`, detached; baseline RTL `scr1/src/**`
unchanged — `git diff d23671e -- scr1/src` empty). No commit/push performed.
Date: 2026-12-20. Deliverables: this report, `/home/toast/pvo_mut/mut.patch`,
logs `/tmp/mut_*` (L1: `/tmp/mut_base_*`, `/tmp/mut_mut_*`; core: `/tmp/mut_core_*`).

## 1. Result

**TP-064 / BPU-RISK-01 — Implemented / Verified via RM-01/scoreboard mutation
sensitivity.** A negative-control plusarg `+BP_MODEL_MUTATE=<kind>` was added to the L1
reference model / scoreboard. With the plusarg absent or `none`, behavior is unchanged
(0 mismatches, same checks as baseline). Each of 9 mutation kinds is caught by the L1
scoreboard with a non-zero mismatch count and `rc=1`:

- **5/5 per-block** model-computation mutations: `bht`, `btb`, `ibtb`, `ras`, `btfn`
  (per-cycle DUT-vs-model mismatches, `model_fault_hits > 0`);
- **4/4 table-compare** mutations: `table_bht`, `table_btb`, `table_ibtb`, `table_ras`
  (per-cycle outputs unchanged; the end-of-test table compare in `check_phase` catches
  1 mismatch each).

Existing model-validation evidence remains: formal leaf 4/4, EXU 7/7, IFU 2/2 mutations,
ISA comparator 12 negative controls, SVA 3 manual RTL mutations.

**Scope decision (binding correction, user: "drop `bpsim`"):** RM-02 offline (`bpsim`-class)
is **dropped / out of scope** for this release; it was not implemented/rerun and the
**RM-01↔RM-02 cross-model comparison was not performed and is not claimed** (not applicable
without RM-02). Accuracy claims are not validated by an offline model; they rest on
independent ISS/RVFI, BPU-off baseline and M5 measurements (`performance.md`,
`isa_tests.md`), without overclaim. TP-064 is closed on the RM-01/scoreboard mutation
evidence above, not on cross-model comparison.

## 2. Implementation

Files changed (TB only; RTL untouched):

- `scr1/tb/uvm/bp/bp_ref_pkg.sv`:
  - `bp_mut_e` enum + `bp_mut_parse()` / `bp_mut_name()` (`none`/empty/`off`/`0` → off;
    unknown → `MUT_NONE` at parse, rejected as fatal by scoreboard);
  - `bp_ref_model`: `bp_mut_e mut = MUT_NONE`, `int unsigned n_mut_hits = 0` (counts actual
    fault activations). Default state and all unmutated code paths are unchanged.
  - per-block faults: `bht` in `bht_read()` (invert `taken_o` on a valid entry); `btb` in
    `btb_read()` (`target_o ^= 4` on a hit); `ibtb` in `ibtb_read()` (`target_o ^= 4` on a
    hit); `ras` in `ras_update()` (`r[0] ^= 4` on push); `btfn` in `btfn_eval()` (invert
    `cond_taken` for conditional branches `instr_b || instr_cb`). Each increments
    `n_mut_hits` when it actually fires.
- `scr1/tb/uvm/bp/bp_pkg.sv`:
  - `bp_scoreboard::build_phase`: reads `+BP_MODEL_MUTATE=%s`; `none`/absent = off; unknown
    kind → `uvm_fatal`; prints `NEGATIVE CONTROL: +BP_MODEL_MUTATE=<kind>` when active.
  - `bp_scoreboard::check_phase`: `table_*` faults corrupt only the **expected-table copy**
    used by the end-of-test compare (first valid entry: BHT `sat ^ 01`, BTB/IBTB `target ^ 4`,
    RAS `ra ^ 4`; if the table has no valid entry, entry 0's `valid` bit is inverted). The
    model state and per-cycle `write()` comparisons are untouched, so these kinds measure
    table-compare sensitivity specifically, not model behavior.
  - `report_phase`: prints `mutation=<kind> model_fault_hits=<n>` in addition to
    checks/mismatches.

Default-off guarantee: no plusarg → `mut == MUT_NONE`, `n_mut_hits == 0`, no fault branch is
taken, table compare uses the unmodified expected values. `bp_pred_pkg` (core harness) does
not read `BP_MODEL_MUTATE`; it creates the shared `bp_ref_model` with the default
`MUT_NONE`, so core behavior is unchanged.

Note on counts: `n_err` counts every mismatching check; `uvm_error` messages are emitted
for the first 20 mismatches, and the test's `report_phase` adds one `UVM_ERROR` FAIL line.
Hence `UVM_ERROR = min(n_err, 20) + 1` for failing tests (e.g. 20 mismatches → 21
`UVM_ERROR`; 1 table mismatch → 2 `UVM_ERROR`). `run.sh` returns rc=1 when `UVM_ERROR>0`.

## 3. Baseline regression (no mutation; RTL identical to `d23671e`)

Build: `OUT=/tmp/mut_bp ./scr1/tb/uvm/bp/run.sh build` (xsim 2023.2, xvlog/xelab OK).
All 9 runs: **PASS, rc=0, 0 mismatches, `mutation=none model_fault_hits=0`,
`UVM_ERROR=0`, `UVM_FATAL=0`, `BPU_SVA_SUMMARY L1 failures=0`**.

| # | Test / args | Checks | Mismatches | rc | Log |
|---|---|---|---|---|---|
| 1 | `bp_smoke` | 2 568 | 0 | 0 | `/tmp/mut_base_smoke_run.log` |
| 2 | `bp_loop_directed` | 2 688 | 0 | 0 | `/tmp/mut_base_loop_run.log` |
| 3 | `bp_pattern_directed` | 2 939 | 0 | 0 | `/tmp/mut_base_pattern_run.log` |
| 4 | `bp_callret_directed` | 2 801 | 0 | 0 | `/tmp/mut_base_callret_run.log` |
| 5 | `bp_alias_directed` | 2 744 | 0 | 0 | `/tmp/mut_base_alias_run.log` |
| 6 | `bp_reset_directed` | 2 717 | 0 | 0 | `/tmp/mut_base_reset_run.log` |
| 7 | `bp_random_test SEED=1 CYCLES=400` | 6 357 | 0 | 0 | `/tmp/mut_base_random_run.log` |
| 8 | `bp_stress_test SEED=7 CYCLES=1000` | 14 935 | 0 | 0 | `/tmp/mut_base_stress_run.log` |
| 9 | `bp_trace_replay BP_TRACE=/tmp/b10int_trace_bpu_callret_kinds.log` | 8 068 (SB) + 5 927 outputs + 2 604+2 604 tables | 0 | 0 | `/tmp/mut_base_replay_run.log` |

Replay baseline: 622 cycles aligned, core tables BHT=7/27/35/0 valid, 0 mismatches in
replay-vs-core outputs, DUT-vs-RM01 scoreboard and both table comparisons — unchanged from
the B10 baseline. Checks match the historical baseline numbers (smoke 2568, loop 2688,
pattern 2939, callret 2801, alias 2744, reset 2717, random 6357, stress 14935, replay 8068).

## 4. Mutation matrix

Each run = baseline test + `+BP_MODEL_MUTATE=<kind>`. `caught` = rc=1, `UVM_ERROR>0`,
mismatches > 0, `model_fault_hits > 0`. Logs: `/tmp/mut_mut_<kind>_<test>_run.log`.

### 4.1 Per-block kinds (per-cycle DUT-vs-model mismatches)

| Kind | Test | Result | Checks | Mismatches | `model_fault_hits` | rc | Example first mismatch |
|---|---|---|---|---|---|---|---|
| `bht` | `bp_loop_directed` | **CAUGHT** | 2 688 | 20 | 20 | 1 | `BHT taken: dut=1 exp=0 (idx=64)` |
| `bht` | `bp_pattern_directed` | **CAUGHT** | 2 939 | 68 | 68 | 1 | `BHT taken: dut=1 exp=0 (idx=80)` |
| `bht` | `bp_random_test SEED=1 CYCLES=400` | **CAUGHT** | 6 357 | 23 | 23 | 1 | `BHT taken: dut=1 exp=0 (idx=174)` |
| `btb` | `bp_loop_directed` | **CAUGHT** | 2 688 | 2 | 2 | 1 | `BTB target: dut=000003f8 exp=000003fc` |
| `btb` | `bp_alias_directed` | **CAUGHT** | 2 744 | 8 | 8 | 1 | `BTB target: dut=00000208 exp=0000020c` |
| `ibtb` | `bp_alias_directed` | **CAUGHT** | 2 744 | 4 | 4 | 1 | `IBTB target: dut=00000340 exp=00000344` |
| `ras` | `bp_callret_directed` | **CAUGHT** | 2 801 | 21 | 8 | 1 | `RAS data: dut=00002010 exp=00002014` |
| `ras` | `bp_random_test SEED=1 CYCLES=400` | **CAUGHT** | 6 357 | 287 | 117 | 1 | `RAS data: dut=00001210 exp=00001214` |
| `btfn` | `bp_loop_directed` | **CAUGHT** | 2 688 | 4 | 4 | 1 | `BTFN taken: dut=1 exp=0 (instr=fe000ce3 pc=00000400)` |
| `btfn` | `bp_pattern_directed` | **CAUGHT** | 2 939 | 2 | 2 | 1 | `BTFN taken: dut=1 exp=0 (instr=00000463 pc=00000400)` |

All per-block runs: `UVM_FATAL=0`, `BPU_SVA_SUMMARY L1 failures=0`; FAIL comes from
`BP/SB` comparisons (DUT output vs mutated model expectation), not from a forced error.
`model_fault_hits` equals the number of actual fault activations; mismatch counts can be
larger/smaller than hits because a corrupted state can be read multiple times or a hit can
occur where the compared field is gated (e.g. `ras` push count 8 vs 21 mismatches).

### 4.2 Table-compare kinds (per-cycle outputs unchanged; end-of-test table mismatch)

| Kind | Test | Result | Checks | Mismatches | `model_fault_hits` | rc | Example table mismatch |
|---|---|---|---|---|---|---|---|
| `table_bht` | `bp_loop_directed` | **CAUGHT** | 2 688 | 1 | 1 | 1 | `BHT state sat[64]: dut=00 exp=01` |
| `table_btb` | `bp_loop_directed` | **CAUGHT** | 2 688 | 1 | 1 | 1 | `BTB state target[0]: dut=000003f8 exp=000003fc` |
| `table_btb` | `bp_alias_directed` | **CAUGHT** | 2 744 | 1 | 1 | 1 | `BTB state target[128]: dut=00000e08 exp=00000e0c` |
| `table_ibtb` | `bp_alias_directed` | **CAUGHT** | 2 744 | 1 | 1 | 1 | `IBTB state target[0]: dut=000003c0 exp=000003c4` |
| `table_ras` | `bp_random_test SEED=1 CYCLES=400` | **CAUGHT** | 6 357 | 1 | 1 | 1 | `RAS state ra[0]: dut=00000fbc exp=00000fb8` |
| `table_ras` | `bp_callret_directed` | **CAUGHT** | 2 801 | 1 | 1 | 1 | `RAS state valid[0]: dut=0 exp=1` (empty-table fallback) |
| `table_ras` | `bp_stress_test SEED=7 CYCLES=1000` | **CAUGHT** | 14 935 | 1 | 1 | 1 | `RAS state valid[0]: dut=0 exp=1` (empty-table fallback) |

All table runs: `UVM_ERROR=2` (1 table mismatch + 1 test FAIL), `UVM_FATAL=0`,
`BPU_SVA_SUMMARY L1 failures=0`; the per-cycle checks all pass (0 mismatches in `write()`),
and the single mismatch is emitted in `check_phase`. Semantics: this is **table-compare
sensitivity** — a controlled fault in the expected-table copy, not a bug in the model's
per-cycle behavior. If the table has no valid entry at end of test, the fallback inverts
entry 0's expected `valid` bit; when a valid entry exists, the payload field is corrupted
(`sat`, `target`, `ra`).

### 4.3 Independence / negative controls

These runs prove the scoreboard catches a real divergence, not "any mutation":

| Kind | Test | Result | Checks | Mismatches | `model_fault_hits` | rc | Why it passes |
|---|---|---|---|---|---|---|---|
| `bht` | `bp_callret_directed` | **PASS** | 2 801 | 0 | 0 | 0 | test trains no BHT entries → mutation never fires |
| `btb` | `bp_callret_directed` | **PASS** | 2 801 | 0 | 0 | 0 | test has no BTB hit → mutation never fires |
| `ibtb` | `bp_loop_directed` | **PASS** | 2 688 | 0 | 0 | 0 | test has no IBTB hit |
| `ras` | `bp_loop_directed` | **PASS** | 2 688 | 0 | 0 | 0 | test has no RAS push |
| `btfn` | `bp_callret_directed` | **PASS** | 2 801 | 0 | 0 | 0 | callret BTFN uses direct jumps/calls only, no conditional branch |
| `none` | `bp_loop_directed` | **PASS** | 2 688 | 0 | 0 | 0 | explicit off |
| `none` | `bp_smoke` | **PASS** | 2 568 | 0 | 0 | 0 | explicit off |
| `bogus` | `bp_smoke` | **FATAL (rc=1)** | — | — | — | 1 | `UVM_FATAL: unknown +BP_MODEL_MUTATE=bogus` (plusarg validation) |

Additional independence: `bht` was also caught on random (23 mismatches) and `ras` on
random (287 mismatches); `btb`/`btfn` were caught on a second directed test (alias/pattern).

## 5. Core representative regression (no plusarg; shared `bp_ref_pkg`)

Built `/tmp/mut_core` from this worktree (`OUT=/tmp/mut_core ./scr1/tb/uvm/core/run.sh
build`), ran the three representative hex images from `/tmp/b10_bpu` with `PRELOAD`:

| Test | Cycles | `BP_PRED` checks / mismatches | Covered bins | L2 instr / mismatches | UVM_ERROR/FATAL | SVA failures | Log |
|---|---|---|---|---|---|---|---|
| `bpu_callret_kinds` | 621 | 14 850 / 0 | 500 | 383 / 0 | 0 / 0 | 0 | `/tmp/mut_core_bpu_callret_kinds_run.log` |
| `bpu_safe` | 698 | 19 857 / 0 | 332 | 667 / 0 | 0 / 0 | 0 | `/tmp/mut_core_bpu_safe_run.log` |
| `bpu_irq_soft` | 376 | 10 017 / 0 | 362 | 280 / 0 | 0 / 0 | 0 | `/tmp/mut_core_bpu_irq_soft_run.log` |

Cycles, check counts and covered bins match the prior B10 baseline logs
(`/tmp/b10_core_notrace_*`) exactly. Core harness does not read `+BP_MODEL_MUTATE`; with the
default `MUT_NONE` the shared `bp_ref_model` is unchanged. Mutation in the core harness was
not required and was not tested.

## 6. Documentation updates (in worktree)

- `scr1/bpd_docs/verification_plan.md`: TP-064 row → Implemented/Verified with kinds/matrix;
  RM-02 row → dropped by user / out of scope; checker self-validation + BPU-RISK-01 +
  §6.2 metric + §12.2 checklist + mapping row TP-064; B10 row coverage column
  `RM-01 (RM-02 dropped)`; §8 performance/accuracy text removes offline-model validation
  and states accuracy claims rest on ISS/RVFI/BPU-off/M5.
- `scr1/bpd_docs/verification_report.md`: status/verdict/open-points; RM-02 row; model
  validation paragraph (TP-064 verified via 9/9 RM-01 mutation kinds, formal/EXU/IFU/ISA/
  SVA existing evidence; cross-model not applicable); M5 claims note; §5.1/§5.2/§6.2/
  §7.2/§7.4/R4/R8/tool-limits stale `TP-064/RM-02 open` lines.
- `scr1/bpd_docs/verification_checklist.md`: status banner, B10 rows, M3 summary, added
  TP-064 checkbox and closure-table row; RM-02 dropped note.
- `scr1/bpd_docs/proposals/README.md`, `proposals/B10INT.md`, `x4_xcheck.md`,
  `performance.md`, `trace_accuracy.md`: stale open/offline-model notes updated; historical
  `bpsim` numbers marked out of scope.
- `scr1/tb/uvm/bp/docs/tb/bp_ref_model.md`, `tb/bp_scoreboard.md`, `environment.md`,
  `test_conditions.md`, `assertions.md`, `verification_questions.md`: new
  `+BP_MODEL_MUTATE` commands/kinds/caveat (negative-control only, not for coverage bins,
  +0 bins, default L1 9/9 PASS), table-mutation semantics, and scope note.

Unchanged statuses kept: C31/OI-03 Integrated/Closed P2; B10/TP-063 Integrated/Verified P2;
TP-064 Implemented/Verified (RM-01 mutations); RM-02 offline dropped (scope note, not
claimed); TP-071/F-026 profile counters open; D-01/OI-11 and D-02/OI-13 OPEN; M2/M4/M6/M7
OPEN/PARTIAL; **NOT READY**; baseline 58/72, full package 62/77, `-a` 78/78/710-962,
L1 9/9, codecov 114/114 vs 118/118 — untouched.

## 7. What was not verified / limitations

- Mutation controls are **L1-only negative controls** (`+BP_MODEL_MUTATE` read by
  `bp_scoreboard`); they are not wired into `bp_pred_pkg`/core harness and do not run in
  default regression. Not tested with `bp_trace_replay` under mutation (baseline replay
  was PASS; replay already has its own `+BP_TRACE_MUTATE` negative controls from B10).
- Table mutations are compare-side faults in the expected-table copy, not model-state
  corruption; they prove `check_phase` table compare catches a corrupted expectation, not
  that a live model-state bug is caught only at end of test.
- Only representative core tests were rerun (3/3 PASS, same cycles/checks/bins). L2, ISA,
  codecov, X-sweep, config matrix, coverage merge and formal were **not** rerun: RTL and
  L2/ISA artifacts are identical, and the default `MUT_NONE` path is unchanged.
- `+0` coverage bins; no L1 test was changed; L1 test count remains 9. No commit/push.
- RM-02 offline (`bpsim`) is out of scope by user decision; no RM-01↔RM-02 cross-model
  result exists and none is claimed.
- Logs live under `/tmp/mut_*`; `mut.patch` contains code + docs + this report (not logs).
  `mut.patch` apply-check on clean `d23671e` is recorded in §8.

## 8. Patch

`mut.patch` is the diff from `d23671e` including the new untracked `MUT_REPORT.md`
(`git add -N MUT_REPORT.md` → `git diff d23671e > mut.patch` → `git reset`; `mut.patch`
itself is not in the patch). It contains 17 files: 16 modified (2 TB `.sv` + 14 docs) and
1 new (`MUT_REPORT.md`); no `scr1/src/**` change. `git apply --check` on a clean
`d23671e` archive (`/tmp/mut_apply`) returned **APPLY_CHECK_OK**. `git diff --stat` on the
worktree (untracked `MUT_REPORT.md`/`mut.patch` not shown) reports 16 files, +306/−68.
