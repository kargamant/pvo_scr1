# FIXINT — clean regression on the fixed-RTL verification baseline (`f9eeb05`)

| | |
|---|---|
| **Document** | `SCR1-BPU-FIXINT-001` — durable report of the clean regression after applying D-01/D-02 fixes and integrating the verification collateral |
| **Date** | 2026-12-25 |
| **Repository / tree** | `/home/toast/pvo_verif_bpd`, detached **HEAD `f9eeb05`** (`f9eeb05acfff304e94d6cccbb5ebc3783857d540`) |
| **Design (RTL) baseline** | `bpd@8b25359` + fixed-RTL commits **`7c15546`** (`1 defect early`) and **`7781aa6`** (`2 flush table`); merged into the verification branch by **`b91cee9`**. `git diff origin/bpd..HEAD -- scr1/src` is empty: RTL in `f9eeb05` **is** `bpd@7781aa6` |
| **Approval** | Project owner, 2026-12-22: RTL fixes committed to branch `bpd`; contract changes (steerability gating / BTB flush on `fence.i`) approved |
| **Logs** | `/tmp/fixint_logs/*`, `/tmp/fixint_*`, `/tmp/x4_fixint`, `/tmp/fixint_cg09`, `/tmp/fixint_cfg` — **ephemeral `/tmp` artifacts; this tracked report is the durable record**. Raw logs may disappear; key numbers are reproduced here and in [`verification_report.md`](../verification_report.md) |
| **Status** | Clean regression **all executed gates PASS** on `f9eeb05`; D-01/OI-11 and D-02/OI-13 **Fixed / Closed (verified)**. Release is **NOT READY FOR SIGN-OFF** (M2 waiver approval, C31 follow-up, stronger formal, backend ASIC sign-off, coverage-closing tests, final clean-tree release regression and owner sign-off remain open — see §6). **Snapshot note:** this is the clean-regression report at `f9eeb05` (2026-12-25); **actual baseline is `0b76537`** (COV2 + BINS2 on top of `71a681a`; 83 tests/101 runs, 709/962/136/117; RTL/TB/tests unchanged; COVLINE+COVTOG integrated; codecov **143/143** = 139 default + 4 wait-state runs, scope 97.36/97.21/94.00/83.56, §5.3 targets proven unreachable; BINS2 N-1/N-2 structurally unreachable under contract — waiver candidates; xsim 101/101 unchanged; see `COV2.md`, `BINS2.md`, `INT4.md`; earlier `171a073` 69/87 see `INT3.md`); later 2026-12-25 work is recorded in `verification_report.md`/`owner_decisions.md`: RAS check done, interim xsim flow run (now 101/101, 890 s; SCOPE 96.87/96.90/96.00/32.16%), waiver review prepared (118/11/9; not approved), C31F/WTESTS integrated in `171a073`, backend FPGA core-cluster measured (`proposals/BACKEND.md`; fixed vs pre-fix; ASIC sign-off open, no PDK/OpenSTA/SAIF; raw Vivado utilization/power reports not preserved) |

> **SNAPSHOT NOTE (2026-12-25, added at baseline `171a073`).** This document is a **snapshot at
> `f9eeb05` / 62 tests / 77 core runs / 67 hex** and its numbers are **historical** after the
> integration of C31F + WTESTS into **`171a073`**. **Actual baseline at the time of this note was `171a073`** — **69 BPU
> tests / 87 core runs (62 plain + 25 special) / 74 unique hex**, with RTL unchanged
> (`== bpd@7781aa6`): L2 **69/69**, ISA **56/56**, dmem/imem **414/414** (6×69), core **87/87 →
> 709/962 = 73.70%**, Score **86.1011**, **136 proposed / 117 remaining**, adjusted **85.84%**;
> `-a`-equivalent **712/962 = 74.01%**, Score **86.2763**, CG-10 44/136, remaining 114, adjusted
> 86.20%; CG-13 **37/38**; X L1 **130/0** + core **76/76**; CFG **52/52** (69/69; CFG-13 37/37;
> 290 s); codecov **125/125** (provisional); xsim **87/87** (701 s; SCOPE 94.36/91.86/94.67/6.99%);
> formal re-run + **FORMAL4**. See [`INT3.md`](INT3.md) and [`FORMAL4.md`](FORMAL4.md).
> **T-1/T-3 are now integrated** (T-1 `bpu_smc_ibtb_other` covers CG-13 `other×hit`/`hit×btb_wins`
> — **W-35/W-37 covered and removed**; 138→**136** proposed); T-4 structurally unreachable
> (N-3 candidate); T-2 plan; **W-33 keep** with corrected rationale. Items listed as "not checked"
> below that are now done in `171a073`: xsim flow (87/87), C31 follow-up integrated/verified with
> documented limitations, RAS check done, T-1/T-3 integrated, FORMAL4 (default-size bounded, fix A
> formally proven, variant B proposal). **Backend:** unchanged (RTL identical); FPGA core-cluster
> measured 2026-12-25 (`BACKEND.md`), **ASIC sign-off remains open** (no PDK/OpenSTA/SAIF).
> **M4 OPEN; M7 NOT READY.**
>
> **Snapshot note update (2026-12-25, after baseline `71a681a`).** This document remains a
> **snapshot at `f9eeb05` / 62 tests / 77 runs**; its numbers are historical. **Baseline at that update was
> `71a681a`** (historical; superseded by the 0b76537 update below) — COVLINE + COVTOG integrated (14 new tests): **83/101 — 83 BPU tests / 101 core runs
> (71 plain + 30 special) / 56 ISA** — L2 **83/83**, imem/dmem **498/498** (6×83), ISA **56/56**,
> core **101/101 → 709/962 = 73.70%** (functional coverage **unchanged**; 0 closed/0 new bins),
> Score 86.1011, **136 proposed/117 remaining**, adjusted 85.84%; `-a`-equivalent **712/962 =
> 74.01%**, Score 86.2763, CG-10 44/136, 114 remaining, 86.20%; X L1 **130/0** + core **90/90**
> (74 plain + 16 special); CFG **52/52** (CFG-01/02/09/12 83/83, CFG-13 44/44, 273 s); CG-09
> **13/13 → 31/34**; Verilator codecov **139/139** (RTL 69.16/62.50/71.04/62.53; BPU
> 95.45/95.24/92.86/85.54; IFU 95.65/96.55/94.44/80.75; EXU 98.90/98.00/91.23/83.04; scope
> 96.92/96.86/92.97/83.53; targets §5.3 not met); xsim **101/101** (890 s; SCOPE
> 96.87/96.90/96.00/32.16%); formal re-run unchanged; **TB-only fix** in
> `scr1_memory_tb_ahb.sv` (pipelined SIM_IRQ read; 10/10 isolated, 498/498 sweeps; RTL/ISS
> unchanged); M5 unchanged (CFG-01 cycles 696; aggregates 227980/580591). Durable reports:
> [`INT4.md`](INT4.md), [`COVLINE.md`](COVLINE.md), [`COVTOG.md`](COVTOG.md). Earlier `171a073`
> 69/87 (709/962/86.1011/136/117/85.84%, codecov 125/125, xsim 87/87, X 76/76) is also historical
> (`INT3.md`).
>
> **Snapshot note update (2026-12-25, after COV2 + BINS2; HEAD `0b76537`).** This document remains
> a **snapshot at `f9eeb05` / 62 tests / 77 runs**; its numbers (707/962, 85.8847, 138/117, 85.80%,
> 118/118, 372/372, 77/77, etc.) are **historical** and are not rewritten. **Actual baseline is
> `0b76537`** (branch `verif_bpd`; RTL `scr1/src/**` unchanged == `bpd@7781aa6`; RTL/TB/tests
> unchanged since `71a681a`): **83 BPU tests / 101 core runs (71 plain + 30 special) / 56 ISA**;
> core **101/101 → 709/962 = 73.70%**, Score **86.1011**, **136 proposed/117 remaining**, adjusted
> **85.84%** (unchanged; 0 closed/0 new bins); `-a`-equivalent **712/962 = 74.01%**, Score
> **86.2763**, CG-10 44/136, 114 remaining, 86.20%.
> **COV2 (`6e5aba7`, [`COV2.md`](COV2.md), `cov2.patch`):** `run_codecov.sh` default now runs
> **139 L2 (83 BPU + 56 ISA) + 4 additive wait-state L2 runs** (`COV_WAIT=1`: `bpu_wfi_halt`,
> `bpu_imem_err` × `IMEM_PATTERN=FFFFFFF0`, `00000000`; `COV_WAIT=0` disables) — **143/143 PASS**,
> ~2m40s; RTL/TB/tests unchanged. New codecov (provisional): RTL **69.51/62.80/71.31/62.55**;
> BPU 95.45/95.24/92.86/85.54; IFU **96.74/97.24/96.49/80.91**; EXU 98.90/98.00/91.23/83.04;
> scope **97.36/97.21/94.00/83.56** (221/227, 279/287, 642/683, 8542/10222); IFU line 450 /
> branch 450 else / 7 expr closed; sha `41e33a26…` / `19a06684…`. The earlier `71a681a` 139-run
> codecov numbers (96.92/96.86/92.97/83.53) are **historical (pre-COV2)**. Upper-bound proof:
> §5.3 targets are unreachable in current scope (line ≥99 and toggle ≥90 structurally impossible;
> branch ≥98 / expr ≥95 need debug/DM + TB warm reset; FSM not measured) — owner decision on
> target/waiver/exclusions required; xsim 101/101 (890 s) not rerun for COV_WAIT.
> **BINS2 (`0b76537`, [`BINS2.md`](BINS2.md), `bins2.patch`, `bins2_diag/`):** N-1 CG-04
> `rvc×p1×rviun_straddle` and N-2 CG-06 `steer_misfetch×halfword` are structurally unreachable
> under the contract (SMC only with `fence.i`, D-02 fix A); SMC without `fence.i` (outside
> contract) removes the barrier (diagnostics `bpu_smc_rvc_p1_nofence` hit=2, `bpu_smc_misfetch_half`
> hit=1; with `fence.i` hit=0); N-2 rationale corrected ("SMC does not remove barrier" is true
> in-contract only). Diagnostics live in `proposals/bins2_diag/` and are **not baseline tests**;
> baseline stays 83/101, 709/962, 136/117, 85.84%. Recommendation: reclassify N-1/N-2
> remaining→waiver; if approved: proposed **136→138**, remaining **117→115**, adjusted
> **709/824 = 86.04%**; with N-3: **139/114/86.15%** (not approved). Durable reports:
> [`COV2.md`](COV2.md), [`BINS2.md`](BINS2.md), [`INT4.md`](INT4.md).
>
> **Scope note.** This report records one clean regression run of the fixed-RTL baseline
> (`b91cee9` + collateral `f9eeb05`) executed 2026-12-25. It is **not** a sign-off and does not
> replace the final clean-tree regression on the release commit. It does not change the
> owner decisions of 2026-12-21 (scope, required follow-up work) or the waiver status.

---

## 1. Commits

| Commit | Kind | Content | Diff |
|---|---|---|---|
| `7c15546` | RTL fix — **`1 defect early`** | **D-01/OI-11:** IFU high-half early BTB steer suppression for safe / `rvc_low`; `entered_high` generated for any BTB (not only under RVCLO); redirect/handshake same-cycle handling (`pc_new_i2[1] & ~imem_handshake_done`); `btb_steerable = (safe \| rvclo) & ~entered_high_ff` (BTB on) | 1 file (`scr1_pipe_ifu.sv`), +29/−22 |
| `7781aa6` | RTL fix — **`2 flush table`** | **D-02/OI-13:** BTB flush/invalidate on `fence.i`; EXU→IFU `exu2ifu_fencei` signal; flush has priority over a same-cycle training write (`btb_wr_en = btb_upd_vd_i & ~btb_flush_i`); `scr1_pipe_{btb,exu,ifu,top}.sv` | 4 files, +31/−5 |
| `b91cee9` | Merge into verification branch | Merge branch `bpd` into verification baseline: fixed RTL (`1 defect early`, `2 flush table`); RTL == `bpd@7781aa6` | merge; RTL diff 60+/27− vs `8b25359` |
| `f9eeb05` | Collateral integration | Fixed-RTL verification collateral (RTL unchanged): reference model `btb_flush` (`bp_ref_pkg`, `bp_pred_pkg`), assertions (**BPU-A-037**, updated A-012), formal harnesses (`fv_btb/exu/ifu`), scripts (`run_x4.sh`, `run_cov.sh`), 4 new tests (`bpu_smc_btb`, `bpu_smc_btb_cond`, `bpu_smc_btb_rvclo`, `bpu_steer_rvc_misfetch`), special `bpu_overlap_rvi_imemwait0` | 19 files, +508/−16 |
| `66c068d` | Owner record | Owner approval 2026-12-22 of RTL fixes to `bpd` and cleanup | docs |

Contract changes approved by owner 2026-12-22 and implemented in the collateral:
`safe`/`rvc_low` BTB steer only when `~entered_high` (RM-01, A-012, new A-037, FV-007/FV-014);
BTB invalidation on `fence.i` in the RM-01 model (mandatory with SMC tests).

History: `bpd@8b25359` is the pre-fix design baseline; `proposals/d01fix*.patch`,
`proposals/d02fix*.patch`, `proposals/combined*.patch`, `INTEGRATED_C31.md`, `D01_FIX.md`,
`D02_FIX.md`, `COMBINED.md`, `RECOVERY.md` remain as proposal/validation history (not applied
proposals any more). `origin/bpd` is at `7781aa6`.

---

## 2. Clean regression — executed gates (all PASS)

Environment: Verilator 5.055, xsim 2023.2 (core UVM / X-sweep / CG-09), Yosys 0.71 + z3 5.4.1
(formal); RTL from `f9eeb05` (= `bpd@7781aa6`). Test set: **62 BPU tests** (50 hand-written +
12 random) + **56 ISA**; core UVM: **77 runs** (55 plain + 22 special; **67 unique hex** = 61
non-stress + 6 benchmark); optional `-a`: **78 runs**, 68 unique hex.

| Gate | Result | Evidence (log) |
|---|---|---|
| L1 leaf/replay | **9/9 PASS**: 8 existing L1 tests (`bp_smoke`, `bp_loop/pattern/callret/alias/reset_directed`, `bp_random_test`, `bp_stress_test`) + `bp_trace_replay` | `/tmp/fixint_logs/l1_*.log`, `replay_callret.log`, `capture_callret.log`, `rc.txt` |
| Trace replay detail | `bpu_callret_kinds`: 622 cycles; outputs **5927 checks / 0 mismatches**; DUT-vs-RM-01 scoreboard **8068 / 0**; tables **1348 entries, 2604+2604 / 0**; capture PASS on `f9eeb05`; negative control `+BP_TRACE_MUTATE=output` **FAIL rc=1, `out_err=1`** | `replay_callret.log`, `capture_callret.log`, `replay_neg_output.log` |
| L2 BPU | **62/62 PASS** (50 hand-written + 12 random), full-trap + memory (1 MiB) | `l2.log` (`L2 summary: 62 passed, 0 failed`), `build_bpu.log` |
| ISA | **56/56 PASS**, full-trap + memory | `isa.log` (`ISA summary: 56 passed, 0 failed`) |
| dmem wait-state sweep | **372/372 PASS** (6 patterns × 62) | `dmem.log` |
| imem wait-state sweep | **372/372 PASS** (6 patterns × 62; D-01 gone, `bpu_overlap_rvi` and all new tests pass all 6) | `imem.log` |
| Core UVM coverage run | **77/77 PASS**; 0 UVM_ERROR/FATAL/SVA/mismatches; **707/962 = 73.49%**, Score **85.8847**, **138 proposed / 117 remaining**, adjusted **707/824 = 85.80%**, **+0 bins** vs C31-baseline 72-run | `cov77.log`, `/tmp/fixint_cov_work/` |
| Optional `-a` (adds `wl_stress`) | **78/78 PASS**, 68 hex; **710/962 = 73.80%**, Score **86.0599**, CG-10 **44/136**, remaining **114**, adjusted **86.17%** | `cov78.log`, `/tmp/fixint_cov_work_a/` |
| X-sweep (4-state, C29/CFG-14) | L1 **130/0**; core **69/69 PASS** (58 plain + 11 special; 61 non-stress tests), `xfail=0`, SVA failures 0; injection active, 0 X/SVA/UVM/ISS errors | `x4.log`, `/tmp/x4_fixint/summary.txt` |
| Config matrix | **52/52** build+smoke PASS, `failures=0`, `micro_bad=0`, `repeat_match=yes`, **206 s**; CFG-01/02/09/12 **62/62**, CFG-13 **30/30**, CFG-15 **37×6/6** | `cfg.log`, `/tmp/fixint_cfg/` |
| CG-09 (`cg_config`) | **13/13 PASS**, merged **31/34**, `failures=0` (3 structural cross bins remain proposed waivers, not approved) | `cg09.log`, `/tmp/fixint_cg09/` |
| Code coverage (Verilator 5.055, provisional) | **118/118** L2 PASS (62 BPU + 56 ISA); see §3 | `codecov.log`, `/tmp/fixint_codecov/` |
| Formal (bounded / small-config) | leaf **PASSED** (59 covers = BHT 11 + BTB 10 + IBTB 8 + RAS 2/4/8 10 each; mutations 4/4); EXU BMC d4/d5 covers **32/32**, mutations **7/7**; IFU BMC d8 covers **17/17** depth 10, mutations **2/2**) | `formal_leaf.log`, `formal_exu.log`, `formal_ifu.log`, `rc_c.txt` |
| M5 fixed-RTL | No re-run required (RTL identical to the measured fixed RTL); CFG-01 microbenchmark row confirmed the fixed-RTL cycles/aggregates — see §4; MPKI/dir-accuracy values are from `performance.md` §4 and were not re-measured in this regression | `cfg.log` |

All executed gate exit codes are 0 (`rc.txt` L1; `rc_b.txt` core build/capture/COV77/COV78/X4/CFG/CG09/CODECOV; `rc_c.txt` formal leaf/EXU/IFU). **Archive note:** `rc_b.txt` contains `REPLAY_RC=2` / `NEG_RC=2` from the first orchestration pass — the L1 replay/negative were started before the L1 build had written `verification_commit.txt`, and `run.sh` returns 2 on a build/HEAD mismatch. They were re-run after the build completed: `replay_callret.log` PASS rc=0 (outputs 5927/0, scoreboard 8068/0, tables 2604+2604/0) and `replay_neg_output.log` FAIL rc=1 (`out_err=1`); reviewer-33 independently reproduced rc=0 / rc=1.

### 3. Code coverage (Verilator 5.055 — provisional)

Source `codecov.log` / `/tmp/fixint_codecov/work/`: 118/118 databases merged.

| Scope | Line | Branch | Expr | Toggle |
|---|---|---|---|---|
| BPU predictor | 95.45% (42/44) | 95.24% (40/42) | 92.86% (52/56) | **50.16%** (2175/4336) |
| IFU | 94.57% | 93.79% | 90.35% | 74.73% |
| EXU | 91.21% | 88.00% | 82.11% | 76.83% |
| **BPU+IFU+EXU (scope §5.3)** | 93.39% (212/227) | 91.99% (264/287) | 87.12% (595/683) | **64.99%** (6643/10222) |

Versus the C31-baseline (Verilator, 58-test set): **+1 line, +1 branch, +6 expr, +28 toggle**
(D-02/EXU flush path and model/formal collateral); IFU/EXU/scope totals above.
`uncovered.txt` sha256 `abdb8455…`; `uncovered_toggle.txt` sha256 `7d5f6ef2…`.
**§5.3 targets are NOT met** (toggle BPU 50.16%, IFU 74.73%, EXU 76.83%, scope 64.99%).
**FSM and MC/DC were not measured** (Verilator 5.055 cannot; the owner-approved interim tool
is xsim 2023.2 `--cc_type sbct`, to be implemented/run; the FSM/MC-DC-capable tool is deferred,
not waived).

---

## 4. M5 fixed-RTL numbers confirmed by CFG-01 (`cfg.log`)

| Workload | Cycles off (CFG-02) | Cycles on fixed RTL | Δcycles |
|---|---:|---:|---:|
| loops | 44 250 | 30 374 | −31.36% |
| pattern | 32 480 | 23 536 | −27.54% |
| callret | 44 764 | 36 915 | −17.53% |
| sort | 73 889 | 59 508 | −19.46% |
| lfsr | 61 152 | 51 598 | −15.62% |
| mix | 30 842 | 26 049 | −15.54% |
| stress | 482 604 | 352 611 | −26.94% |
| **P01–P05 aggregate** | 287 377 | **227 980** | **−20.67%** |
| **+ stress** | 769 981 | **580 591** | **−24.60%** |

MPKI 61.8 / 61.9 and dir accuracy 77.3% / 77.7% are unchanged from the measured fixed-RTL run in [`performance.md`](../performance.md) §4; they were not re-measured in this clean regression (CFG-01 confirms cycles/instret).
`run_perf.sh` itself was not re-run (RTL is byte-identical to the already measured fixed RTL);
the config-matrix CFG-01 row reproduced the same fixed-RTL cycles.

---

## 5. What was NOT checked in this run

- **xsim code-coverage flow** (`--cc_type sbct`, `xcrg`) — owner interim decision 2026-12-21;
  not implemented/run yet. Verilator numbers above are **provisional**. FSM/MC-DC not measured.
- **Coverage closure tests** — 117 remaining bins not closed; 138 proposed waivers not
  approved; separate revised/minimized waiver list not prepared; CG-09 3 structural proposed
  waivers not approved; CG-12 queue-2 waiver pending.
- **C31/OI-03 follow-up (owner-required 2026-12-21, open)** — vectored `mtvec` DUT test,
  `mtime` model, additional IPIC inputs/lines, NMI/debug/WFI/late-reset with pending IRQ,
  deterministic IRQ timing.
- **RAS flush on `fence.i`** (owner-required 2026-12-21: check) — not implemented/verified.
- **Stronger formal (owner-required 2026-12-21)** — default sizes (BHT 1024/BTB 256/IBTB 64)
  not proven (z3 timeouts on small configs only), FV-016 limitation not removed, 4-state
  formal (FV-012) not done, unbounded/k-induction for IFU/EXU not established, FV-014
  unbounded/GSHARE not addressed, assumptions A-env/A-exu not approved. Current formal is
  2-state and bounded/small-config; FV-001..006/013 unbounded only on small configs.
- **Backend** — synthesis, timing (STA), area, power were **not run** (owner-required for
  sign-off).
- **P06/P07/P09, TP-071/F-026 profile counters** — out of scope by owner 2026-12-21 (P09 only
  partial micro sweep via config matrix); `bpsim`/RM-02 dropped (final); Embench/CoreMark
  claims not reproduced.
- **Final clean-tree release regression** on a release commit, report review, document
  baseline hash and owner sign-off — pending; **sign-off is not recommended yet**.
- Config matrix covers build+smoke+directed, not full ISA on every one of the 52 configs;
  CFG-16 (F18) excluded; `-a`/off-union CG-10 sweep not re-run (historical 59/136).

---

## 6. Status after this regression

- **D-01/OI-11 — Fixed / Closed (verified)** (`7c15546`, merged `b91cee9`; collateral
  `f9eeb05`: A-037, model contract, imem 372/372, L2 62/62, core 77/77).
- **D-02/OI-13 — Fixed / Closed (verified)** (`7781aa6`, merged `b91cee9`; collateral
  `f9eeb05`: model `btb_flush`, formal, `bpu_smc_btb*` 3/3, 62/62, 77/77, imem 372/372).
- **C31/OI-03** — integrated/closed P2, but owner requires follow-up work (open, see §5).
- **B10/TP-063/F-026** — Integrated / Verified P2; **TP-064** Implemented / Verified
  (RM-01 mutation controls); RM-02 dropped; TP-071 profile counters out of scope.
- **M2 OPEN** (707/962; 138 proposed/117 remaining; waivers not approved; minimized list
  required). **M3 PARTIAL** (D-01/D-02 fixed/verified; C31 follow-up open; **RAS check
  completed 2026-12-25: no architectural error, RTL unchanged**; formal 4-state under M4).
  **M4 OPEN** (owner requires stronger formal). **M5 MET** (fixed-RTL in-scope baseline).
  **M6 PARTIAL** (Verilator provisional; **interim xsim flow implemented/run 2026-12-25:
  77/77, `-a` 78/78; SCOPE 94.36/91.86/93.33/6.35%**; coverage-closing tests pending;
  FSM/MC-DC deferred; waivers/exclusions not approved; **waiver review prepared
  2026-12-25: 118 keep/11 reclassify/9 drop→test, recommended 129/131**).
  **M7 OPEN / NOT READY FOR SIGN-OFF** (backend ASIC sign-off pending — FPGA core-cluster measured 2026-12-25, `proposals/BACKEND.md`; and the above items pending, plus final
  clean-tree regression at the release commit).

---

## 7. Reproduce / evidence index

- Logs: `/tmp/fixint_logs/` — `l1_*.log`, `replay_callret.log`, `replay_neg_output.log`,
  `capture_callret.log`, `l2.log`, `isa.log`, `dmem.log`, `imem.log`, `cov77.log`,
  `cov78.log`, `x4.log`, `cfg.log`, `cg09.log`, `codecov.log`, `formal_leaf.log`,
  `formal_exu.log`, `formal_ifu.log`, `rc*.txt`.
- Work dirs: `/tmp/fixint_bpu` (62 BPU hex), `/tmp/fixint_isa` (56 ISA hex), `/tmp/fixint_l2`,
  `/tmp/fixint_bp`, `/tmp/fixint_core`, `/tmp/fixint_cov_work`,
  `/tmp/fixint_cov_work_a`, `/tmp/fixint_cfg`, `/tmp/fixint_cg09`, `/tmp/fixint_codecov`,
  `/tmp/fixint_a.sh`, `/tmp/fixint_b.sh`, `/tmp/fixint_c.sh`, `/tmp/fixint_{a,b,c}_run.log`.
- Durable documentation: [`verification_report.md`](../verification_report.md),
  [`verification_plan.md`](../verification_plan.md),
  [`verification_checklist.md`](../verification_checklist.md),
  [`performance.md`](../performance.md), [`owner_decisions.md`](../owner_decisions.md),
  [`formal/REPORT.md`](../formal/REPORT.md).
- RTL source of record: `scr1/src/core/pipeline/scr1_pipe_{ifu,btb,exu,top}.sv` at `f9eeb05`
  (= `bpd@7781aa6`).
