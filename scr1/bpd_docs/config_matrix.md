# M6: Configuration Matrix and Parameter Verification

**Scope:** plan §9 (`BPU-CFG-01..13`, `BPU-CFG-15`), §9.2 parameter sweep, §12.1 M6,
§4.3 `BPU-TP-055/056/060`, `BPU-CG-09`; performance check of §8.5 for the key
configurations. **Status:** configuration matrix executed for all 52 configurations
(14 named + 37 enable combinations + 1 triage baseline): **52/52 build+smoke PASS,
0 L2 failures**. CG-09: **20/34 merged bins** (all size/depth/queue bins; off-structure
bins remain — see §3.6). No RTL misbehaviour was found under any valid enable
combination, size or RVC setting; the one performance anomaly (CFG-12 queue 2,
`p05_lfsr`) is triaged in §3.5 and is **not** a predictor regression.

## 1. New files and repository state

| File | Purpose |
|---|---|
| `scr1/sim/run_cfg.sh` | reproducible config-matrix flow: build-local RTL copy + header patch, Verilator L2 build, strict L2 lock-step tests, microbenchmark sweep, CSV/MD report |
| `scr1/sim/run_cfg_cg09.sh` | core-UVM xsim builds on build-local RTL copies for CG-09 sampling + xcrg merge |
| `scr1/bpd_docs/config_matrix.md` | this report |

No repository RTL (`scr1/src/**`), existing tests (`tb/uvm/**`, `sim/bpu_l2/**`,
`sim/tests/**`) or existing docs/scripts were modified. `sim/run_cfg.sh` does **not**
modify `sim/bpu_l2/build_l2.sh`; it implements the same build recipe itself from a
temporary source copy (see §5 for suggested optional changes to existing scripts).

All config builds use a build-local copy of `scr1/src` under
`scr1/build/cfg/<ID>/src`, and patch **only** `includes/scr1_arch_description.svh`:
the seven enable macros (`SCR1_BPRED_EN`, `SCR1_BP_DYNAMIC`, `SCR1_BP_BTB`,
`SCR1_BP_RAS_EN`, `SCR1_BP_IBTB`, `SCR1_BP_RVIUN`, `SCR1_BP_RVCLO`), the sizes
(`SCR1_BP_BHT_SIZE`, `SCR1_BP_BTB_SIZE`, `SCR1_BP_IBTB_SIZE`, `SCR1_RAS_DEPTH`,
`SCR1_IFU_QUEUE_SIZE_WORD`), and for CFG-13 `` `undef SCR1_RVC_EXT`` after the
configuration block. Each directory stores `config.patch` (exact unified diff),
`cfg_manifest.txt` (repo commit, header/patch sha256, Verilator version, flags) and
the exact source tree. `BPU-CFG-16` (no-decode stage, F18) is excluded and was not
built; gshare stays commented out (A-09).

## 2. Method

### 2.1 `run_cfg.sh`

For every configuration:
1. copy `scr1/src` → `<OUT>/<ID>/src`, patch the header, save the diff and manifest;
2. `verilator -cc` with the same flags as `sim/bpu_l2/build_l2.sh` plus
   `-DSCR1_BP_PROFILE` (TB-side cycle/mispredict counters only, no RTL change):
   `-DSCR1_TRGT_SIMULATION -DSCR1_CFG_RV32IMC_MAX -DSCR1_RVFI_TAP -DSCR1_BP_PROFILE`;
3. run tests through the unmodified `sim/bpu_l2/run_l2.sh` with
   `ALLOW_COMMIT_MISMATCH=1` (the build is a config-local copy, identified by
   `verification_commit.txt = cfg-local:<ID>@<commit>` and the manifest). `run_l2.sh`
   enforces the strict gate: full-trap ISS retire-stream compare (all fields, exact
   length, trap tail), final 1 MiB memory compare, TB self-check `OK PASS`, simulator
   exit 0/timeout;
4. run `bpu_safe` directly with `+BP_PROFILE` for cycles/instret/IPC/MPKI, twice
   (repeat_match) to confirm deterministic cycles;
5. for key configs CFG-01/02/09/10/11/12 and the triage config CFG-Q2OFF, run the 7
   performance workloads (`p01_loops`, `p02_pattern`, `p03_callret`, `p04_sort`,
   `p05_mix`, `p05_lfsr`, `bpu_stress`) through the same L2 gate and record metrics.

Test sets:
* **CFG-01, CFG-02, CFG-09, CFG-12:** all 41 BPU tests (`scr1/build/bpu_tests`).
* **CFG-13 (RVC off):** all 22 RVC-free BPU tests, rebuilt from source with
  `-march=rv32im_zicsr_zifencei -mabi=ilp32` into `<OUT>/CFG-13/tests_rv32im`
  (sources containing `c.*` instructions excluded; `bpu_misfetch.S` also excluded
  because it embeds an RVC high-half word via `.word 0xE00900E3`).
* **CFG-03..08, CFG-10, CFG-11, CFG-RAS8, CFG-Q2OFF:** directed suite of 10 tests
  (`bpu_safe bpu_misfetch bpu_ras bpu_indirect bpu_ibtb bpu_rvc_loop bpu_straddle
  bpu_btb_alias bpu_bht_weak bpu_trap`).
* **CFG-15-00..36 (37 combos):** directed suite of 6 tests (`bpu_safe bpu_misfetch
  bpu_ras bpu_indirect bpu_ibtb bpu_rvc_loop`), defaults sizes (1024/256/64/4, q4).
* **CFG-RAS8** is a matrix extension for §9.2/TP-056 (RAS depth 8 is listed in §9.2
  but has no separate row in §9.1; CFG-10 covers RAS 2, CFG-01/09/11/12/13 cover
  RAS 4). **CFG-Q2OFF** (queue 2, all BPU off) is a triage baseline for CFG-12.

### 2.2 Commands

```bash
# full matrix (52 configs, ~4 min with -p4 -j5)
# prerequisite for the KEY configs (CFG-01/02/09/10/11/12/Q2OFF):
# build the 7 microbenchmark images once (run_perf.sh builds scr1/build/perf/tests;
# run_cfg.sh now fails with a clear message if PERF_TESTS_DIR is missing):
bash scr1/sim/run_perf.sh        # full M5 run once (builds scr1/build/perf/tests)
bash scr1/sim/run_cfg.sh -p 4 -j 5
# subsets / single config
bash scr1/sim/run_cfg.sh -c "CFG-01 CFG-09 CFG-12" -p 3 -j 6
bash scr1/sim/run_cfg.sh --list
# CG-09 (6 all-on configs; needs scr1/build/cfg/<ID>/src from run_cfg.sh)
bash scr1/sim/run_cfg_cg09.sh -p 3
# replay merge/report from existing per-config data
bash scr1/sim/run_cfg_cg09.sh --no-build -p 1
```

Artifacts: `scr1/build/cfg/cfg_results.csv`, `metrics.csv`, `micro_summary.csv`,
`summary.md`, `configs.tsv`, per-config `result.txt`/`logs/`/`streams/`/`cfg_manifest.txt`;
CG-09: `scr1/build/cfg_uvm/cg09_summary.txt` and `report/xcrg_func_cov_report.txt`.

## 3. Results

### 3.1 Full config matrix

All runs: RTL commit `84a2577` (CFG-01/02/13 rebuilt at `c32c8bf`; `git diff` for
`src/` between these commits is empty; CFG-Q2OFF at `c32c8bf`); Verilator 5.055;
`IMEM_PATTERN=DMEM_PATTERN=FFFFFFFF`. `Cycles/IPC/MPKI` are from `bpu_safe`
(instret=667, branches=209), `repeat_match=yes` for every configuration, and
`stream vs CFG-01` compares the bpu_safe retire stream sha256 (identical for all
RVC-on configurations). Every configuration also passed the full-trap ISS compare
and 1 MiB memory compare in `run_l2.sh`.

| ID | Enables B/D/BT/R/IB/RU/RC | BHT/BTB/IBTB/RAS/Q | RVC | Build s | L2 tests (pass/run) | Smoke | Cycles | IPC | MPKI | Stream vs CFG-01 |
|---|---|---|---|---:|---|---|---:|---:|---:|---|
| CFG-01 | 1/1/1/1/1/1/1 | 1024/256/64/4/4 | 1 | 11 | 41/41 | PASS | 696 | 0.9583 | 4.498 | identical |
| CFG-02 | 0/0/0/0/0/0/0 | 1024/256/64/4/4 | 1 | 9 | 41/41 | PASS | 1093 | 0.6102 | 0.000 | identical |
| CFG-03 | 1/0/0/0/0/0/0 | 1024/256/64/4/4 | 1 | 10 | 10/10 | PASS | 894 | 0.7461 | 5.997 | identical |
| CFG-04 | 1/1/0/0/0/0/0 | 1024/256/64/4/4 | 1 | 11 | 10/10 | PASS | 894 | 0.7461 | 5.997 | identical |
| CFG-05 | 1/1/0/1/0/0/0 | 1024/256/64/4/4 | 1 | 11 | 10/10 | PASS | 893 | 0.7469 | 4.498 | identical |
| CFG-06 | 1/0/1/0/0/0/0 | 1024/256/64/4/4 | 1 | 9 | 10/10 | PASS | 894 | 0.7461 | 5.997 | identical |
| CFG-07 | 1/0/1/0/1/0/0 | 1024/256/64/4/4 | 1 | 11 | 10/10 | PASS | 894 | 0.7461 | 5.997 | identical |
| CFG-08 | 1/0/1/0/0/1/1 | 1024/256/64/4/4 | 1 | 11 | 10/10 | PASS | 894 | 0.7461 | 5.997 | identical |
| CFG-09 | 1/1/1/1/1/1/1 | 128/64/64/4/4 | 1 | 12 | 41/41 | PASS | 696 | 0.9583 | 4.498 | identical |
| CFG-10 | 1/1/1/1/1/1/1 | 16/16/16/2/4 | 1 | 11 | 10/10 | PASS | 696 | 0.9583 | 5.997 | identical |
| CFG-11 | 1/1/1/1/1/1/1 | 4096/256/64/4/4 | 1 | 9 | 10/10 | PASS | 696 | 0.9583 | 4.498 | identical |
| CFG-12 | 1/1/1/1/1/1/1 | 1024/256/64/4/2 | 1 | 8 | 41/41 | PASS | 697 | 0.9570 | 4.498 | identical |
| CFG-13 | 1/1/1/1/1/1/1 | 1024/256/64/4/4 | 0 | 10 | 22/22 | PASS | 694 | 0.9611 | 4.498 | n/a |
| CFG-RAS8 | 1/1/1/1/1/1/1 | 1024/256/64/8/4 | 1 | 11 | 10/10 | PASS | 696 | 0.9583 | 4.498 | identical |
| CFG-Q2OFF | 0/0/0/0/0/0/0 | 1024/256/64/4/2 | 1 | 9 | 10/10 | PASS | 1094 | 0.6097 | 0.000 | identical |
| CFG-15-00 | 0/0/0/0/0/0/0 | 1024/256/64/4/4 | 1 | 9 | 6/6 | PASS | 1093 | 0.6102 | 0.000 | identical |
| CFG-15-01 | 1/0/0/0/0/0/0 | 1024/256/64/4/4 | 1 | 10 | 6/6 | PASS | 894 | 0.7461 | 5.997 | identical |
| CFG-15-02 | 1/0/0/1/0/0/0 | 1024/256/64/4/4 | 1 | 11 | 6/6 | PASS | 893 | 0.7469 | 4.498 | identical |
| CFG-15-03 | 1/0/1/0/0/0/0 | 1024/256/64/4/4 | 1 | 12 | 6/6 | PASS | 894 | 0.7461 | 5.997 | identical |
| CFG-15-04 | 1/0/1/0/0/0/1 | 1024/256/64/4/4 | 1 | 12 | 6/6 | PASS | 894 | 0.7461 | 5.997 | identical |
| CFG-15-05 | 1/0/1/0/0/1/0 | 1024/256/64/4/4 | 1 | 11 | 6/6 | PASS | 894 | 0.7461 | 5.997 | identical |
| CFG-15-06 | 1/0/1/0/0/1/1 | 1024/256/64/4/4 | 1 | 12 | 6/6 | PASS | 894 | 0.7461 | 5.997 | identical |
| CFG-15-07 | 1/0/1/0/1/0/0 | 1024/256/64/4/4 | 1 | 11 | 6/6 | PASS | 894 | 0.7461 | 5.997 | identical |
| CFG-15-08 | 1/0/1/0/1/0/1 | 1024/256/64/4/4 | 1 | 11 | 6/6 | PASS | 894 | 0.7461 | 5.997 | identical |
| CFG-15-09 | 1/0/1/0/1/1/0 | 1024/256/64/4/4 | 1 | 12 | 6/6 | PASS | 894 | 0.7461 | 5.997 | identical |
| CFG-15-10 | 1/0/1/0/1/1/1 | 1024/256/64/4/4 | 1 | 11 | 6/6 | PASS | 894 | 0.7461 | 5.997 | identical |
| CFG-15-11 | 1/0/1/1/0/0/0 | 1024/256/64/4/4 | 1 | 12 | 6/6 | PASS | 893 | 0.7469 | 4.498 | identical |
| CFG-15-12 | 1/0/1/1/0/0/1 | 1024/256/64/4/4 | 1 | 13 | 6/6 | PASS | 893 | 0.7469 | 4.498 | identical |
| CFG-15-13 | 1/0/1/1/0/1/0 | 1024/256/64/4/4 | 1 | 11 | 6/6 | PASS | 893 | 0.7469 | 4.498 | identical |
| CFG-15-14 | 1/0/1/1/0/1/1 | 1024/256/64/4/4 | 1 | 11 | 6/6 | PASS | 893 | 0.7469 | 4.498 | identical |
| CFG-15-15 | 1/0/1/1/1/0/0 | 1024/256/64/4/4 | 1 | 13 | 6/6 | PASS | 893 | 0.7469 | 4.498 | identical |
| CFG-15-16 | 1/0/1/1/1/0/1 | 1024/256/64/4/4 | 1 | 13 | 6/6 | PASS | 893 | 0.7469 | 4.498 | identical |
| CFG-15-17 | 1/0/1/1/1/1/0 | 1024/256/64/4/4 | 1 | 13 | 6/6 | PASS | 893 | 0.7469 | 4.498 | identical |
| CFG-15-18 | 1/0/1/1/1/1/1 | 1024/256/64/4/4 | 1 | 13 | 6/6 | PASS | 893 | 0.7469 | 4.498 | identical |
| CFG-15-19 | 1/1/0/0/0/0/0 | 1024/256/64/4/4 | 1 | 12 | 6/6 | PASS | 894 | 0.7461 | 5.997 | identical |
| CFG-15-20 | 1/1/0/1/0/0/0 | 1024/256/64/4/4 | 1 | 12 | 6/6 | PASS | 893 | 0.7469 | 4.498 | identical |
| CFG-15-21 | 1/1/1/0/0/0/0 | 1024/256/64/4/4 | 1 | 11 | 6/6 | PASS | 697 | 0.9570 | 5.997 | identical |
| CFG-15-22 | 1/1/1/0/0/0/1 | 1024/256/64/4/4 | 1 | 13 | 6/6 | PASS | 697 | 0.9570 | 5.997 | identical |
| CFG-15-23 | 1/1/1/0/0/1/0 | 1024/256/64/4/4 | 1 | 13 | 6/6 | PASS | 697 | 0.9570 | 5.997 | identical |
| CFG-15-24 | 1/1/1/0/0/1/1 | 1024/256/64/4/4 | 1 | 11 | 6/6 | PASS | 697 | 0.9570 | 5.997 | identical |
| CFG-15-25 | 1/1/1/0/1/0/0 | 1024/256/64/4/4 | 1 | 11 | 6/6 | PASS | 697 | 0.9570 | 5.997 | identical |
| CFG-15-26 | 1/1/1/0/1/0/1 | 1024/256/64/4/4 | 1 | 13 | 6/6 | PASS | 697 | 0.9570 | 5.997 | identical |
| CFG-15-27 | 1/1/1/0/1/1/0 | 1024/256/64/4/4 | 1 | 11 | 6/6 | PASS | 697 | 0.9570 | 5.997 | identical |
| CFG-15-28 | 1/1/1/0/1/1/1 | 1024/256/64/4/4 | 1 | 12 | 6/6 | PASS | 697 | 0.9570 | 5.997 | identical |
| CFG-15-29 | 1/1/1/1/0/0/0 | 1024/256/64/4/4 | 1 | 10 | 6/6 | PASS | 696 | 0.9583 | 4.498 | identical |
| CFG-15-30 | 1/1/1/1/0/0/1 | 1024/256/64/4/4 | 1 | 12 | 6/6 | PASS | 696 | 0.9583 | 4.498 | identical |
| CFG-15-31 | 1/1/1/1/0/1/0 | 1024/256/64/4/4 | 1 | 12 | 6/6 | PASS | 696 | 0.9583 | 4.498 | identical |
| CFG-15-32 | 1/1/1/1/0/1/1 | 1024/256/64/4/4 | 1 | 12 | 6/6 | PASS | 696 | 0.9583 | 4.498 | identical |
| CFG-15-33 | 1/1/1/1/1/0/0 | 1024/256/64/4/4 | 1 | 12 | 6/6 | PASS | 696 | 0.9583 | 4.498 | identical |
| CFG-15-34 | 1/1/1/1/1/0/1 | 1024/256/64/4/4 | 1 | 11 | 6/6 | PASS | 696 | 0.9583 | 4.498 | identical |
| CFG-15-35 | 1/1/1/1/1/1/0 | 1024/256/64/4/4 | 1 | 13 | 6/6 | PASS | 696 | 0.9583 | 4.498 | identical |
| CFG-15-36 | 1/1/1/1/1/1/1 | 1024/256/64/4/4 | 1 | 13 | 6/6 | PASS | 696 | 0.9583 | 4.498 | identical |

Observations on the enable space: with no BTB (BTFN/BHT/RAS-only) `bpu_safe` stays
at 894/893 cycles; enabling BTB without BHT (`1/0/1/*`) still gives 894/893 because
head-side BHT is untrained (static forward) and BTB only helps if a direction is
available; enabling BHT+BTB (`1/1/1/*`) gives 696/697 cycles. RAS reduces one
return mispredict (894→893, 697→696). This monotonic structure is consistent with the
documented design and no combination behaves anomalously. CFG-15-00 duplicates
CFG-02 and CFG-15-36 duplicates CFG-01 (both identical results); CFG-01 is one of the
37 combinations as stated in §9.1.

### 3.2 Microbenchmark sweep (TP-060, §8.5)

All 7 workloads per config passed the L2 full-trap + memory gate. Cycles and delta vs
CFG-02 (queue 4, BPU off; `p0 agg` = 6 P01–P05/lfsr workloads):

| ID | p01_loops | p02_pattern | p03_callret | p04_sort | p05_mix | p05_lfsr | bpu_stress | p0 agg | all agg |
|---|---|---|---|---|---|---|---|---|---|
| CFG-01 | 30374 (-31.36%) | 23536 (-27.54%) | 36915 (-17.53%) | 59508 (-19.46%) | 26560 (-13.88%) | 52091 (-14.82%) | 356361 (-26.16%) | 228984 (-20.32%) | 585345 (-23.98%) |
| CFG-02 | 44250 (+0.00%) | 32480 (+0.00%) | 44764 (+0.00%) | 73889 (+0.00%) | 30842 (+0.00%) | 61152 (+0.00%) | 482604 (+0.00%) | 287377 (+0.00%) | 769981 (+0.00%) |
| CFG-09 | 30374 (-31.36%) | 23536 (-27.54%) | 36915 (-17.53%) | 59508 (-19.46%) | 26560 (-13.88%) | 52091 (-14.82%) | 356361 (-26.16%) | 228984 (-20.32%) | 585345 (-23.98%) |
| CFG-10 | 30374 (-31.36%) | 22517 (-30.67%) | 37643 (-15.91%) | 59508 (-19.46%) | 26560 (-13.88%) | 55103 (-9.89%) | 359487 (-25.51%) | 231705 (-19.37%) | 591192 (-23.22%) |
| CFG-11 | 30374 (-31.36%) | 23536 (-27.54%) | 36915 (-17.53%) | 59508 (-19.46%) | 26560 (-13.88%) | 52091 (-14.82%) | 356361 (-26.16%) | 228984 (-20.32%) | 585345 (-23.98%) |
| CFG-12 | 37372 (-15.54%) | 24560 (-24.38%) | 39112 (-12.63%) | 63830 (-13.61%) | 28192 (-8.59%) | 70089 (+14.61%) | 430736 (-10.75%) | 263155 (-8.43%) | 693891 (-9.88%) |
| CFG-Q2OFF | 44250 (+0.00%) | 32482 (+0.01%) | 45756 (+2.22%) | 74089 (+0.27%) | 31867 (+3.32%) | 77537 (+26.79%) | 523857 (+8.55%) | 305981 (+6.47%) | 829838 (+7.77%) |

* **CFG-09 (recommended 128/64/64/4, gshare off) reproduces CFG-01 exactly** on all
  7 workloads (0 cycles difference) and gives −20.32% p0 aggregate / −23.98% all
  aggregate vs CFG-02: the sweet spot in §8.5/`recommended_config.md` is reproduced
  on the in-scope microbenchmark set (TP-060). **CFG-11 (4096/256/64/4)** is also
  identical to CFG-01 on these workloads (capacity not stressed by the small
  microbenchmarks).
* **CFG-10 (16/16/16/2, small/alias)** regresses on `p03_callret` (37643 vs 36915,
  +1.97% vs CFG-01), `p05_lfsr` (55103 vs 52091, +5.78%) and `bpu_stress` (+0.88%)
  due to aliasing/capacity (MPKI on `p05_lfsr` 103.4 vs 68.3; `p03_callret` 77.4 vs
  48.5), but still improves vs CFG-02 on every workload (−9.89%…−30.67%). Expected
  small-config behaviour, not a defect.
* **CFG-12 (queue 2)** is triaged in §3.5.

### 3.3 RAS depth 2/4/8 (TP-056)

* CFG-10: `SCR1_RAS_DEPTH=2`; CFG-01/09/11/12/13: RAS 4; **CFG-RAS8: RAS 8**.
* `bpu_ras` is in the directed suite (and in the 41-test suite of CFG-01/02/09/12);
  it passed on RAS 2/4/8 (and on all 37 enable combos, including RAS-only
  CFG-15-02 `1/0/0/1/0/0/0`). All retire streams are identical to CFG-01/ISS.
* Formal corroboration: `bpd_docs/formal/REPORT.md` FV-006 proves RAS LIFO,
  overflow, underflow, push+pop and flush = model **unbounded** for `P_DEPTH=2, 4, 8`
  (the earlier `P_DEPTH=2` failure was triaged as a Yosys unit-scope parameter
  artifact, not RTL). No RAS anomaly found in simulation or formal.

### 3.4 CFG-13 — RV32IM (no RVC)

* `-DSCR1_CFG_RV32IMC_MAX` defines `SCR1_RVC_EXT` inside the header, so the temp
  copy gets `` `undef SCR1_RVC_EXT`` after the config block; repo header untouched.
* 22 RVC-free BPU tests rebuilt with `-march=rv32im_zicsr_zifencei`:
  `bpu_alias_deep bpu_alias_loop bpu_bht_weak bpu_btb_alias bpu_fencei bpu_ibtb
  bpu_indirect bpu_print bpu_ras bpu_reset_steered bpu_reset_trained bpu_safe
  bpu_stress bpu_trap_ebreak bpu_trap bpu_trap_illegal_all1 bpu_trap_illegal_funct3
  bpu_trap_illegal_opcode bpu_trap_illegal_raw0 bpu_trap_misalign_other
  bpu_trap_misalign_t2 bpu_trap_store_misalign`.
* Result: **22/22 PASS** (full-trap ISS + memory), `bpu_safe` 694 cycles,
  instret 667. On the same RV32IM image, CFG-01 (RVC on) also takes 694 cycles and
  produces the **same retire stream** (sha256 `a6d61d24…`), so the RVC-off build is
  architecturally identical for RVI-only code.
* Excluded RVC-dependent tests: 18 sources using `c.*` instructions (including
  `bpu_rvc_loop`, `bpu_rvclo`, `bpu_straddle`, `bpu_entered_high`, `bpu_midword`,
  `bpu_callret_kinds`, random tests) plus `bpu_misfetch` (embeds the RVC high-half
  word `0xE00900E3`). Therefore the RVC-wall/RVC-low-steer behaviour is not
  exercised under CFG-13 by construction — that is the purpose of the RVC-on
  configs. Full 41-test regression on CFG-13 is not claimed.

### 3.5 Anomaly triage — CFG-12 (queue 2) on `p05_lfsr`

Finding: CFG-12 (`all on`, queue 2) with `p05_lfsr` takes 70089 cycles vs CFG-02
(queue 4, BPU off) 61152 cycles = **+14.61%** — above the §8.5 "+0.5% vs baseline"
rule if the default-queue no-BPU baseline is used. Functional checks are clean:
41/41 L2 PASS, retire stream identical, deterministic cycles; mispred count is the
same as CFG-01 (2929), only `fe_bubble` grows (24985 vs 6314).

Attribution with a fair baseline **CFG-Q2OFF** (queue 2, all BPU off; same RTL):
queue-2 by itself is much slower than queue-4 on branch-heavy code:
`p05_lfsr` 77537 vs 61152 (+26.79%), `bpu_stress` +8.55%, `p03_callret` +2.22%,
`p05_mix` +3.32% (`p0 agg` +6.47%, `all agg` +7.77%).
Against the fair queue-2 baseline, CFG-12 **improves every workload**:
p01 −15.54%, p02 −24.39%, p03 −14.52%, p04 −13.85%, p05_mix −11.53%,
p05_lfsr **−9.61%**, bpu_stress −17.78% (`p0 agg` −14.00%, `all agg` −16.38%).
Conclusion: the +14.61% is not a BPU regression but a queue-depth-2 front-end
latency effect (shallow queue exposes redirect/refetch bubbles; BPU redirects make
the exposure visible on branch-dense `p05_lfsr`). It is recorded as a
**performance-configuration limitation / waiver candidate**, not an RTL bug.
Recommendation: evaluate §8.5 acceptance for CFG-12 against CFG-Q2OFF (or exclude
queue 2 from the microbenchmark no-regression gate), and keep queue 4 for
performance sign-off.

No other configuration anomaly was found: all 37 valid enable combinations and all
tested sizes/RAS depths/RVC setting pass the architectural gate; no miscompare, no
trap mismatch, no non-determinism (all `repeat_match=yes`).

### 3.6 CG-09 (`cg_config`) via core UVM

`sim/run_cfg_cg09.sh` builds the core UVM env (xsim 2023.2) against the same
build-local patched RTL copies (throw-away root under `build/cfg_uvm/<ID>/root`;
repo `tb/uvm` unmodified) and runs `bpu_safe` once per config with
`BPU_COV_VERBOSE`. `cg_config` is sampled once at model creation from `bp_cfg`
(filled from `SCR1_*` macros/sizes in `tb_top.sv`).

* All-on configs elaborated and ran cleanly (UVM_ERROR 0, BPU_SVA failures=0):
  **CFG-01, CFG-09, CFG-10, CFG-11, CFG-12, CFG-RAS8** — 6/6 PASS.
* Per config: `BPU_COV_CG id=CG-09 … bins=13/34 cov=38.89% samples=1`
  (`bins` here is the model's rounded weighted estimate, not a literal bin count;
  the all-on config actually hits 12/34 bins: 5 on-CP + 4 size + 3 cross; merged is 20/34).
* **Merged xcrg (`build/cfg_uvm/report/xcrg_func_cov_report.txt`): 20/34 bins**:
  * `cp_bht_size` 4/4 (16/128/1024/4096), `cp_btb_size` 3/3 (16/64/256),
    `cp_ras_depth` 3/3 (2/4/8), `cp_queue_depth` 2/2 (2/4) — **all size/depth/queue
    bins are hit**;
  * on-bins: `cp_bpred/dynamic/ras/btb/ibtb` = 1/2 each (on hit, off missing);
    crosses `x_bpred_{dynamic,btb,ras}` = 1/4 each (only `(1,1)` hit).
* **Missing 14 bins:** 5 "off" coverpoint bins (`bpred=0, dynamic=0, ras=0, btb=0,
  ibtb=0`), 6 reachable crosses (`(0,0)` and `(1,0)` in each of the three crosses),
  and 3 **structurally unreachable** crosses (`bpred=0` with `dynamic/btb/ras=1` are
  not valid enable combinations → reachable maximum is 31/34).
* **Why the off/structure bins were not closed:** the committed core UVM
  `tb/uvm/core/tb_top.sv` taps predictor internals (`PIFU.entered_high_ff`,
  `ibtb_hit_head`, `ras_*`, `btb_*`, etc.) without `` `ifdef `` guards, so it does
  not elaborate when any structure is disabled (CFG-02 fails xvlog with
  `VRFC 10-2991` on `i_pipe_ifu.ras_top_valid`, `btb_hit_fetch`, …). Fixing this
  requires guarding those taps in `tb/uvm/core/tb_top.sv` (existing tb file, outside
  this task's write scope) or a separate config-sampling bench; recomputing CG-09
  for CFG-02..08 with guarded taps should reach 31/34 (the remaining 3 requiring a
  waiver as invalid crosses). The existing 41-test merged functional run
  (`scr1/build/cov_m6_report/`) is default-config only and reports CG-09 12/34.

## 4. Plan traceability and remaining work

| Item | Status | Evidence / note |
|---|---|---|
| TP-055 (BPU off == baseline; BTFN; BHT; BTB; RAS; full) | **Closed** | CFG-02/03/04/05/06/01 + all 37 combos (incl. BTFN+RAS-only CFG-15-02, BHT-only, BTB+IBTB, etc.): all build+directed PASS, ISS full-trap + memory clean, stream identical; CFG-02 is architecturally identical and expectedly slower (1093 vs 696 cycles on bpu_safe; +26.8% on p05_lfsr for queue4) |
| TP-056 (BHT 16/128/1024/4096, BTB 16/64/256, RAS 2/4/8, queue 2/4) | **Closed for build+smoke+directed+key micro** | CFG-10/09/01/11 (BHT), CFG-10/09/01 (BTB), CFG-10/01/RAS8 (RAS), CFG-12/01 (queue); RAS 2/4/8 also formal FV-006; not every value × 41-test suite (only key configs run full 41) |
| TP-060 (sweet spot 128/64/64/4, gshare off) | **Closed** | CFG-09 cycles identical to CFG-01 on all 7 workloads; −20.32% p0 agg vs CFG-02 |
| CG-09 | **Partial: 20/34** (all size/queue/RAS bins; 11 reachable structure bins + 3 unreachable crosses remain) | §3.6; requires guarded core UVM taps or dedicated config bench |
| CFG-14 (4-state xsim) | **Not run** | outside this task (xsim 2023.2 4-state run); M6 remaining |
| CFG-16 (no-decode, F18) | **Excluded** | known incompatibility F18; not built |
| CFG-15 (37 combos) | **Closed for build + 6-test directed** | all 37 combos build+smoke+directed PASS; full 41-test/ISA regression per combo not run (plan requires build+smoke+directed) |
| CFG-13 (RVC off) | **Closed for 22 RVC-free tests** | 22/22 PASS; RVC-dependent tests excluded by construction; full 41 not applicable |

## 5. Suggested changes to existing files (not made)

1. `sim/bpu_l2/build_l2.sh`: accept optional `RTL_ROOT`/`SRC_DIR` (and `EXTRA_DEFS`)
   so config builds reuse the committed script instead of a parallel recipe.
2. `sim/bpu_l2/run_l2.sh`: optionally forward extra simulator plusargs / keep the
   `BP_PROFILE` line in a side log (currently `run_cfg.sh` re-runs `bpu_safe` directly
   to read cycles, because `run_l2.sh` discards simulator stdout).
3. `tb/uvm/core/tb_top.sv`: guard predictor-internal taps with the same `` `ifdef ``
   conditions as the RTL so the core UVM env (and CG-09) elaborates for CFG-02..08;
   this is the main blocker for closing CG-09.
4. `sim/verilator_wrap/scr1_ahb_wrapper.c`: call
   `Verilated::threadContextp()->coveragep()->write()` at exit (or under
   `#ifdef VM_COVERAGE`) so `sim/run_codecov.sh` can reuse the committed wrapper; for
   now the new `sim/scr1_ahb_wrapper_cov.c` is used.
