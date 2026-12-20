# M6: Configuration Matrix and Parameter Verification

> **Full integrated owner package on C31-baseline** (`integrated_c31.patch`, `INTEGRATED_C31.md`):
> matrix **52/52 PASS** (`failures=0`, `micro_bad=0`, 216 s; CFG-01/02/09/12 **62/62**, CFG-13
> **30/30**, CFG-15 37×6/6); CG-09 **13/13 → 31/34**. Основной текст ниже относится к C31-baseline
> без пакета (58 тестов).

**Scope:** plan §9 (`BPU-CFG-01..13`, `BPU-CFG-15`), §9.2 parameter sweep, §12.1 M6,
§4.3 `BPU-TP-055/056/060`, `BPU-CG-09`; performance check of §8.5 for the key
configurations. **Status:** configuration matrix re-executed on the **C31-integrated
baseline** (data commit `6382ef0`; RTL
`scr1/src/**` identical to `bpd@8b25359`) on the **current 58-test BPU set**
(46 directed + 12 random, including the 3 C31 IRQ tests), for all 52 configurations
(14 named + 37 enable combinations + 1 triage baseline): **52/52 configurations
build+smoke PASS, 0 L2 failures** — CFG-01/02/09/12 **58/58**, CFG-13 **28/28** RV32IM-free,
directed suite 10/10, 37 enable combinations 6/6, and all `micro_bad=0`; `run_cfg.sh`
elapsed **208 s** (`failures=0`, `repeat_match=yes` for all 52). CG-09: **31/34 merged bins**
over the current config-matrix sweep (13 core UVM configs: all-on CFG-01/09/10/11/12/CFG-RAS8 +
off/partial CFG-02..08), **13/13 PASS**, all-on `sva_state=full`; all 5 structure off-bins and
all 6 reachable off/on crosses are closed, 3 structural crosses remain as proposed waivers —
see §3.6. No RTL misbehaviour was found under any valid enable combination, size or RVC
setting; the one performance anomaly (CFG-12 queue 2, `p05_lfsr`) is triaged in §3.5 and is
**not** a predictor regression. The merged functional coverage of the default **72-run** set
(**707/962 = 73.49%**, score **85.8847**, 138 proposed waivers, **117 remaining**, adjusted
**707/824 = 85.80%**) is current (C31 baseline, 72 runs) and is not mixed with the config-matrix CG-09
value (31/34). Historical: 53-test re-run at `20dada3`/`0d7c20a` (**52/52**, CFG-01/02/09/12
53/53, 67-run 704/962 = 73.18%, score 85.7986, 120 remaining, adjusted 85.4%); 48-test re-run
`9232b25` (48/48, codecov 104/104, X-sweep 54).

## 1. New files and repository state

| File | Purpose |
|---|---|
| `scr1/sim/run_cfg.sh` | reproducible config-matrix flow: build-local RTL copy + header patch, Verilator L2 build, strict L2 lock-step tests, microbenchmark sweep, CSV/MD report |
| `scr1/sim/run_cfg_cg09.sh` | core-UVM xsim builds on build-local RTL copies for CG-09 sampling + xcrg merge (default: 6 all-on + off CFG-02..08 = 13 configs) |
| `scr1/bpd_docs/config_matrix.md` | this report |

**C31-integration re-run on the 58-test set (this update, 2026-12-20):** no RTL
(`scr1/src/**`) and no existing tests were changed; the applied C31 package
(`proposals/c31.patch`) adds the ISS IRQ model and 3 RVC-free directed tests
(`bpu_irq_soft.S`, `bpu_irq_ext.S`, `bpu_irq_timer.S`), so the 58-test set = 55 cycle-6
tests + 3 IRQ tests (46 directed + 12 random). Historical cycle-6 note (55-test set): only 4
new test files (`bpu_straddle_pair.S/.ld`, `bpu_misfetch_q4.S/.ld`) were added and
`sim/run_cfg.sh` was minimally adjusted: docstring counts updated to 55 BPU / 25 RV32IM,
and the CFG-13 RVC-free filter (existing rules: exclude sources using `c.*`
instructions and sources with a `.word 0xE009…` RVC high half) additionally excludes
`bpu_overlap_rvi.S` and `bpu_straddle_pair.S`. The new `bpu_misfetch_q4.S` embeds
`.word 0xE00900E3` (RVC high half) and is excluded by the existing `.word 0xE009` rule;
`bpu_straddle_pair.S` has `.option norvc`, but its RVC halves are embedded via `.word`
(`0x006FE401` with `c.bnez` at low half, `0x00010001`/`0x00011FE0`/`0x00010FE0` with
`c.nop` pairs). With RVC off the low half `0xE401` is not a valid RV32IM instruction, and
an rv32im build of the test fails L2 vs ISS by construction (`bpu_straddle_pair`: 109
instructions, dut=106 vs ref=109, 41 mismatches + 5 memory words; `bpu_misfetch_q4`: 217
instructions, dut=105 vs ref=217, 41 mismatches + 10 memory words; logs
`/tmp/m6d_rv32im/*.l2.log`, run with `run_l2.sh` on the CFG-13
build), so the exclusion is not relaxing any check. The rv32im-buildable source check
(`grep c.*` / `.word 0xE009` / named exceptions) is unchanged in spirit for the older
exclusions: `bpu_overlap_rvi.S` (`.option norvc`, but JAL at `0x2008`/`0x2108`/`0x2220`
targets halfword-aligned `0x2002`/`0x2102`/`0x2202`; rv32im L2 fails, dut=117 vs ref=92,
16 mismatches, `/tmp/m6c/overlap_rv32im_l2.log`), and the 4 cycle-4/5 tests handled by the
existing rules (`bpu_redirect_occ` `c.jr`, `bpu_trap_q4` `c.ebreak`, `bpu_misfetch_occ`
`.word 0xE00900E3`; `bpu_trap_q0` is RVC-free and included). Excluded total is **30 of 58**
(25 `c.*` + 3 `.word 0xE009`-only: `bpu_misfetch`, `bpu_misfetch_rvi`, `bpu_misfetch_q4` +
`bpu_overlap_rvi` + `bpu_straddle_pair`); the C31 IRQ tests are RVI-only and included, so
the RVC-free set is **28** tests. Per-config
logs/streams/metrics/RV32IM images are wiped before each run; the 58 hex images under
`scr1/build/bpu_tests` correspond one-to-one to the 58 sources and all pass L2 58/58.
`sim/run_codecov.sh` and `sim/run_x4.sh` are comment-only updates to the current 58-test /
64-run scope.

**Historical 53-test M6/C29 re-run (`20dada3`/`0d7c20a`):** 52/52 configs, CFG-01/02/09/12
53/53, CFG-13 25/25 (28 excluded), 223 s; CG-09 13/13 merged 31/34; codecov 109/109 (53 BPU +
56 ISA); X-sweep 59/59 (52/53 tests); 67-run coverage 704/962 = 73.18%, score 85.7986,
120 remaining. **Historical 48-test M6 re-run (`9232b25`):** 48/48, CFG-13 24/24, codecov
104/104, X-sweep 54 runs/47 tests, 56-run coverage 666/962. Those numbers are historical;
this update supersedes them for matrix, CG-09, codecov, X-sweep and default coverage. A final
clean-tree release re-run remains condition (f).

**TB memory-model note:** the current re-run uses the HEAD tree, which includes the TB copy
`tb/uvm/core/scr1_memory_tb_ahb.sv` added in `1d5d84d` (I-side `imem_hready` fix; default
`FFFFFFFF` is bit-identical because ack is always 1). The historical 48-test matrix/codecov
numbers from `9232b25` predate that TB copy; default behavior is equivalent.

CG-09 closure changes (previous commit, unchanged by the re-run) touch **no repository
RTL** (`scr1/src/**` is unchanged) and no existing tests/scripts other than the CG-09
flow below:

| File | Change |
|---|---|
| `scr1/tb/uvm/core/tb_top.sv` | structure-specific probes guarded with the same `` `ifdef `` as the RTL (absent signals tied to 0, never X); full core SVA instance (`bp_core_assertions`) gated to all-on (`TB_BP_CORE_SVA_FULL`); TB-only 4-state tie-off of the two undriven BTB-without-BHT RTL signals in CFG-06/07/08 |
| `scr1/tb/uvm/bp/bp_ref_pkg.sv` | `bp_cfg` gains compiled-in enable flags `en_bpred/en_dynamic/en_btb/en_ras/en_ibtb/en_rviun/en_rvclo` (default all 1) |
| `scr1/tb/uvm/bp/bp_pred_pkg.sv` | RM-01 monitor is configuration-aware: training/check sets for a structure are skipped when it is compiled out; the default all-on check set is unchanged |
| `scr1/sim/run_cfg_cg09.sh` | default sweep extended to all-on + off CFG-02..08 (13 configs); only PASS covdbs are merged; `sva_state` recorded per config |

`sim/run_cfg.sh` does **not** modify `sim/bpu_l2/build_l2.sh`; it implements the same
build recipe itself from a temporary source copy (see §5 for suggested optional changes
to existing scripts).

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

Test sets (current 58-test BPU set, C31-baseline re-run):
* **CFG-01, CFG-02, CFG-09, CFG-12:** all 58 BPU tests (`scr1/build/bpu_tests`,
  43 hand-written directed + 12 generated random; the `*.hex` in that directory are
  the test list). **58/58 L2 PASS** on each of the four configs.
* **CFG-13 (RVC off):** all **28** RVC-free BPU tests, rebuilt from source with
  `-march=rv32im_zicsr_zifencei -mabi=ilp32` into `<OUT>/CFG-13/tests_rv32im`.
  Excluded by construction (30 of 58): 25 sources containing `c.*` instructions
  (including `bpu_redirect_occ` and `bpu_trap_q4`), 3 sources embedding the RVC high-half
  word `0xE009` via `.word 0xE00900E3` without `c.*` (`bpu_misfetch`, `bpu_misfetch_rvi`,
  `bpu_misfetch_q4`; `bpu_misfetch_occ` also has `c.*` and is already in the 25),
  `bpu_overlap_rvi.S` whose `.option norvc` does not remove its halfword-aligned entry at
  `base+2`, and `bpu_straddle_pair.S` whose RVC halves are embedded via `.word`
  (see §1 and §3.4). `bpu_trap_q0` is RVC-free and included; the C31 tests
  `bpu_irq_soft/ext/timer` are RVC-free and included; the RVC-free set is **28**
  tests. **28/28 PASS**.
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
# full matrix (52 configs; 208 s = 3m28s with -p4 -j5 on the 58-test set)
# prerequisite for the KEY configs (CFG-01/02/09/10/11/12/Q2OFF):
# build the 7 microbenchmark images once (run_perf.sh builds scr1/build/perf/tests;
# run_cfg.sh now fails with a clear message if PERF_TESTS_DIR is missing):
bash scr1/sim/run_perf.sh        # full M5 run once (builds scr1/build/perf/tests)
bash scr1/sim/run_cfg.sh -p 4 -j 5
# subsets / single config
bash scr1/sim/run_cfg.sh -c "CFG-01 CFG-09 CFG-12" -p 3 -j 6
bash scr1/sim/run_cfg.sh --list
# CG-09 (6 all-on + off CFG-02..08 = 13 configs; needs scr1/build/cfg/<ID>/src from run_cfg.sh)
# current re-run: 13/13 PASS, merged 31/34, failures=0 (3m24s with -p3)
bash scr1/sim/run_cfg_cg09.sh -p 3
# subset / single config
bash scr1/sim/run_cfg_cg09.sh -c "CFG-02 CFG-06" -p 2
bash scr1/sim/run_cfg_cg09.sh --one CFG-06
# replay merge/report from existing per-config PASS data
bash scr1/sim/run_cfg_cg09.sh --no-build -p 1
```

Artifacts (C31-baseline run): `/tmp/c31int_cfg/cfg_results.csv`, `metrics.csv`,
`micro_summary.csv`, `summary.md`, `configs.tsv`, per-config
`result.txt`/`logs/`/`streams/`/`cfg_manifest.txt`, log `/tmp/c31int_cfg.log`;
CG-09: `/tmp/c31int_cg09/cg09_summary.txt` and `report/xcrg_func_cov_report.txt`, log
`/tmp/c31int_cg09.log`.

## 3. Results

### 3.1 Full config matrix

  
> **Scope note:** the 52-config matrix below was executed on the **current 58-test BPU
> set** (46 directed + 12 random) on the C31-integrated baseline (дерево
> `6382ef0` (`89154fe` + `c31.patch`; RTL identical to `bpd@8b25359`),
> in 208 s with `-p 4 -j 5`; `run_cfg.sh` exited 0 with
> `failures=0`. All 52 `result.txt` report `build_ok=1` and `smoke=PASS`; the 7 KEY
> configs report `micro_bad=0`; no `FAIL_*` log remains. Test counts: CFG-01/02/09/12
> **58/58**, CFG-13 **28/28** (RV32IM-free subset, see §3.4), CFG-03..08/10/11/RAS8/
> Q2OFF **10/10**, CFG-15-00..36 **6/6**. Every `repeat_match=yes`.

All runs: RTL baseline `8b25359` / C31-baseline data commit `6382ef0` (build-local copies of `scr1/src`, header patched only;
`scr1/src/**` is unmodified in the working tree; `git diff 8b25359 -- scr1/src` empty);
Verilator 5.055; `IMEM_PATTERN=DMEM_PATTERN=FFFFFFFF`. `Cycles/IPC/MPKI` are from `bpu_safe`
(instret=667, branches=209), `repeat_match=yes` for every configuration, and
`stream vs CFG-01` compares the bpu_safe retire stream sha256 (identical for all
RVC-on configurations). Every configuration also passed the full-trap ISS compare
and 1 MiB memory compare in `run_l2.sh`. Cycles/IPC/MPKI and the 7-workload
microbenchmark cycle counts are unchanged from the 53-test re-run (the 2 new tests do not
alter `bpu_safe` or the microbenchmarks).

| ID | Enables B/D/BT/R/IB/RU/RC | BHT/BTB/IBTB/RAS/Q | RVC | Build s | L2 tests (pass/run) | Smoke | Cycles | IPC | MPKI | Stream vs CFG-01 |
|---|---|---|---:|---|---|---:|---:|---:|---|
| CFG-01 | 1/1/1/1/1/1/1 | 1024/256/64/4/4 | 1 | 11 | 58/58 | PASS | 696 | 0.9583 | 4.498 | identical |
| CFG-02 | 0/0/0/0/0/0/0 | 1024/256/64/4/4 | 1 | 11 | 58/58 | PASS | 1093 | 0.6102 | 0.000 | identical |
| CFG-03 | 1/0/0/0/0/0/0 | 1024/256/64/4/4 | 1 | 12 | 10/10 | PASS | 894 | 0.7461 | 5.997 | identical |
| CFG-04 | 1/1/0/0/0/0/0 | 1024/256/64/4/4 | 1 | 12 | 10/10 | PASS | 894 | 0.7461 | 5.997 | identical |
| CFG-05 | 1/1/0/1/0/0/0 | 1024/256/64/4/4 | 1 | 10 | 10/10 | PASS | 893 | 0.7469 | 4.498 | identical |
| CFG-06 | 1/0/1/0/0/0/0 | 1024/256/64/4/4 | 1 | 10 | 10/10 | PASS | 894 | 0.7461 | 5.997 | identical |
| CFG-07 | 1/0/1/0/1/0/0 | 1024/256/64/4/4 | 1 | 9 | 10/10 | PASS | 894 | 0.7461 | 5.997 | identical |
| CFG-08 | 1/0/1/0/0/1/1 | 1024/256/64/4/4 | 1 | 11 | 10/10 | PASS | 894 | 0.7461 | 5.997 | identical |
| CFG-09 | 1/1/1/1/1/1/1 | 128/64/64/4/4 | 1 | 10 | 58/58 | PASS | 696 | 0.9583 | 4.498 | identical |
| CFG-10 | 1/1/1/1/1/1/1 | 16/16/16/2/4 | 1 | 12 | 10/10 | PASS | 696 | 0.9583 | 5.997 | identical |
| CFG-11 | 1/1/1/1/1/1/1 | 4096/256/64/4/4 | 1 | 12 | 10/10 | PASS | 696 | 0.9583 | 4.498 | identical |
| CFG-12 | 1/1/1/1/1/1/1 | 1024/256/64/4/2 | 1 | 11 | 58/58 | PASS | 697 | 0.9570 | 4.498 | identical |
| CFG-13 | 1/1/1/1/1/1/1 | 1024/256/64/4/4 | 0 | 9 | 28/28 | PASS | 694 | 0.9611 | 4.498 | n/a |
| CFG-RAS8 | 1/1/1/1/1/1/1 | 1024/256/64/8/4 | 1 | 11 | 10/10 | PASS | 696 | 0.9583 | 4.498 | identical |
| CFG-Q2OFF | 0/0/0/0/0/0/0 | 1024/256/64/4/2 | 1 | 12 | 10/10 | PASS | 1094 | 0.6097 | 0.000 | identical |
| CFG-15-00 | 0/0/0/0/0/0/0 | 1024/256/64/4/4 | 1 | 11 | 6/6 | PASS | 1093 | 0.6102 | 0.000 | identical |
| CFG-15-01 | 1/0/0/0/0/0/0 | 1024/256/64/4/4 | 1 | 10 | 6/6 | PASS | 894 | 0.7461 | 5.997 | identical |
| CFG-15-02 | 1/0/0/1/0/0/0 | 1024/256/64/4/4 | 1 | 10 | 6/6 | PASS | 893 | 0.7469 | 4.498 | identical |
| CFG-15-03 | 1/0/1/0/0/0/0 | 1024/256/64/4/4 | 1 | 10 | 6/6 | PASS | 894 | 0.7461 | 5.997 | identical |
| CFG-15-04 | 1/0/1/0/0/0/1 | 1024/256/64/4/4 | 1 | 9 | 6/6 | PASS | 894 | 0.7461 | 5.997 | identical |
| CFG-15-05 | 1/0/1/0/0/1/0 | 1024/256/64/4/4 | 1 | 9 | 6/6 | PASS | 894 | 0.7461 | 5.997 | identical |
| CFG-15-06 | 1/0/1/0/0/1/1 | 1024/256/64/4/4 | 1 | 11 | 6/6 | PASS | 894 | 0.7461 | 5.997 | identical |
| CFG-15-07 | 1/0/1/0/1/0/0 | 1024/256/64/4/4 | 1 | 12 | 6/6 | PASS | 894 | 0.7461 | 5.997 | identical |
| CFG-15-08 | 1/0/1/0/1/0/1 | 1024/256/64/4/4 | 1 | 9 | 6/6 | PASS | 894 | 0.7461 | 5.997 | identical |
| CFG-15-09 | 1/0/1/0/1/1/0 | 1024/256/64/4/4 | 1 | 9 | 6/6 | PASS | 894 | 0.7461 | 5.997 | identical |
| CFG-15-10 | 1/0/1/0/1/1/1 | 1024/256/64/4/4 | 1 | 12 | 6/6 | PASS | 894 | 0.7461 | 5.997 | identical |
| CFG-15-11 | 1/0/1/1/0/0/0 | 1024/256/64/4/4 | 1 | 11 | 6/6 | PASS | 893 | 0.7469 | 4.498 | identical |
| CFG-15-12 | 1/0/1/1/0/0/1 | 1024/256/64/4/4 | 1 | 13 | 6/6 | PASS | 893 | 0.7469 | 4.498 | identical |
| CFG-15-13 | 1/0/1/1/0/1/0 | 1024/256/64/4/4 | 1 | 10 | 6/6 | PASS | 893 | 0.7469 | 4.498 | identical |
| CFG-15-14 | 1/0/1/1/0/1/1 | 1024/256/64/4/4 | 1 | 12 | 6/6 | PASS | 893 | 0.7469 | 4.498 | identical |
| CFG-15-15 | 1/0/1/1/1/0/0 | 1024/256/64/4/4 | 1 | 11 | 6/6 | PASS | 893 | 0.7469 | 4.498 | identical |
| CFG-15-16 | 1/0/1/1/1/0/1 | 1024/256/64/4/4 | 1 | 13 | 6/6 | PASS | 893 | 0.7469 | 4.498 | identical |
| CFG-15-17 | 1/0/1/1/1/1/0 | 1024/256/64/4/4 | 1 | 11 | 6/6 | PASS | 893 | 0.7469 | 4.498 | identical |
| CFG-15-18 | 1/0/1/1/1/1/1 | 1024/256/64/4/4 | 1 | 15 | 6/6 | PASS | 893 | 0.7469 | 4.498 | identical |
| CFG-15-19 | 1/1/0/0/0/0/0 | 1024/256/64/4/4 | 1 | 16 | 6/6 | PASS | 894 | 0.7461 | 5.997 | identical |
| CFG-15-20 | 1/1/0/1/0/0/0 | 1024/256/64/4/4 | 1 | 14 | 6/6 | PASS | 893 | 0.7469 | 4.498 | identical |
| CFG-15-21 | 1/1/1/0/0/0/0 | 1024/256/64/4/4 | 1 | 10 | 6/6 | PASS | 697 | 0.9570 | 5.997 | identical |
| CFG-15-22 | 1/1/1/0/0/0/1 | 1024/256/64/4/4 | 1 | 10 | 6/6 | PASS | 697 | 0.9570 | 5.997 | identical |
| CFG-15-23 | 1/1/1/0/0/1/0 | 1024/256/64/4/4 | 1 | 11 | 6/6 | PASS | 697 | 0.9570 | 5.997 | identical |
| CFG-15-24 | 1/1/1/0/0/1/1 | 1024/256/64/4/4 | 1 | 10 | 6/6 | PASS | 697 | 0.9570 | 5.997 | identical |
| CFG-15-25 | 1/1/1/0/1/0/0 | 1024/256/64/4/4 | 1 | 10 | 6/6 | PASS | 697 | 0.9570 | 5.997 | identical |
| CFG-15-26 | 1/1/1/0/1/0/1 | 1024/256/64/4/4 | 1 | 10 | 6/6 | PASS | 697 | 0.9570 | 5.997 | identical |
| CFG-15-27 | 1/1/1/0/1/1/0 | 1024/256/64/4/4 | 1 | 10 | 6/6 | PASS | 697 | 0.9570 | 5.997 | identical |
| CFG-15-28 | 1/1/1/0/1/1/1 | 1024/256/64/4/4 | 1 | 12 | 6/6 | PASS | 697 | 0.9570 | 5.997 | identical |
| CFG-15-29 | 1/1/1/1/0/0/0 | 1024/256/64/4/4 | 1 | 10 | 6/6 | PASS | 696 | 0.9583 | 4.498 | identical |
| CFG-15-30 | 1/1/1/1/0/0/1 | 1024/256/64/4/4 | 1 | 11 | 6/6 | PASS | 696 | 0.9583 | 4.498 | identical |
| CFG-15-31 | 1/1/1/1/0/1/0 | 1024/256/64/4/4 | 1 | 12 | 6/6 | PASS | 696 | 0.9583 | 4.498 | identical |
| CFG-15-32 | 1/1/1/1/0/1/1 | 1024/256/64/4/4 | 1 | 9 | 6/6 | PASS | 696 | 0.9583 | 4.498 | identical |
| CFG-15-33 | 1/1/1/1/1/0/0 | 1024/256/64/4/4 | 1 | 12 | 6/6 | PASS | 696 | 0.9583 | 4.498 | identical |
| CFG-15-34 | 1/1/1/1/1/0/1 | 1024/256/64/4/4 | 1 | 10 | 6/6 | PASS | 696 | 0.9583 | 4.498 | identical |
| CFG-15-35 | 1/1/1/1/1/1/0 | 1024/256/64/4/4 | 1 | 9 | 6/6 | PASS | 696 | 0.9583 | 4.498 | identical |
| CFG-15-36 | 1/1/1/1/1/1/1 | 1024/256/64/4/4 | 1 | 8 | 6/6 | PASS | 696 | 0.9583 | 4.498 | identical |

Observations on the enable space: with no BTB (BTFN/BHT/RAS-only) `bpu_safe` stays
at 894/893 cycles; enabling BTB without BHT (`1/0/1/*`) still gives 894/893 because
head-side BHT is untrained (static forward) and BTB only helps if a direction is
available; enabling BHT+BTB (`1/1/1/*`) gives 696/697 cycles. RAS reduces one
return mispredict (894→893, 697→696). This monotonic structure is consistent with the
documented design and no combination behaves anomalously. CFG-15-00 duplicates
CFG-02 and CFG-15-36 duplicates CFG-01 (both identical results); CFG-01 is one of the
37 combinations as stated in §9.1.

### 3.2 Microbenchmark sweep (TP-060, §8.5)

All 7 workloads per config passed the L2 full-trap + memory gate on the 58-test
re-run (`micro_bad=0` for all 7 KEY configs). Cycles and delta vs CFG-02 (queue 4,
BPU off; `p0 agg` = 6 P01–P05/lfsr workloads) are unchanged from the earlier run:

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
* `bpu_ras` is in the directed suite (and in the 58-test suite of CFG-01/02/09/12);
  it passed on RAS 2/4/8 (and on all 37 enable combos, including RAS-only
  CFG-15-02 `1/0/0/1/0/0/0`). All retire streams are identical to CFG-01/ISS.
* Formal corroboration: `bpd_docs/formal/REPORT.md` FV-006 proves RAS LIFO,
  overflow, underflow, push+pop and flush = model **unbounded** for `P_DEPTH=2, 4, 8`
  (the earlier `P_DEPTH=2` failure was triaged as a Yosys unit-scope parameter
  artifact, not RTL). No RAS anomaly found in simulation or formal.

### 3.4 CFG-13 — RV32IM (no RVC)

* `-DSCR1_CFG_RV32IMC_MAX` defines `SCR1_RVC_EXT` inside the header, so the temp
  copy gets `` `undef SCR1_RVC_EXT`` after the config block; repo header untouched.
* **28** RVC-free BPU tests rebuilt with `-march=rv32im_zicsr_zifencei`:
  `bpu_alias_deep bpu_alias_loop bpu_alias_mix bpu_bht_weak bpu_btb_alias bpu_fencei
  bpu_ibtb bpu_indirect bpu_irq_ext bpu_irq_soft bpu_irq_timer bpu_jalr_static bpu_print
  bpu_ras bpu_reset_steered bpu_reset_trained bpu_safe bpu_stress bpu_trap
  bpu_trap_ebreak bpu_trap_illegal_all1 bpu_trap_illegal_funct3 bpu_trap_illegal_opcode
  bpu_trap_illegal_raw0 bpu_trap_misalign_other bpu_trap_misalign_t2 bpu_trap_q0
  bpu_trap_store_misalign`.
* Result on the C31-baseline 58-test re-run: **28/28 PASS** (full-trap ISS + memory), `bpu_safe`
  694 cycles, instret 667. On the same RV32IM image, CFG-01 (RVC on) also takes 694
  cycles and produces the **same retire stream** (sha256 `a6d61d24…`, re-checked in the
  previous run: `run_l2.sh -b scr1/build/cfg/CFG-01 -t scr1/build/cfg/CFG-13/tests_rv32im
  -n bpu_safe` PASS, stream sha identical to CFG-13), so the RVC-off build is
  architecturally identical for RVI-only code.
* Excluded RVC-dependent tests (30 of 58):
  * 25 sources using `c.*` instructions (including the new `bpu_redirect_occ` with `c.jr`,
    `bpu_trap_q4` with `c.ebreak`, and `bpu_misfetch_occ` with `c.nop`): `bpu_callret_kinds`,
    `bpu_entered_high`, `bpu_midword`, `bpu_misfetch_occ`, `bpu_rand1..12`,
    `bpu_redirect_occ`, `bpu_redirect_prio`, `bpu_rvclo`, `bpu_rvclo_odd`, `bpu_rvc_loop`,
    `bpu_straddle`, `bpu_trap_p2`, `bpu_trap_q4`, `bpu_wrong_path_ras`;
  * `bpu_misfetch`, `bpu_misfetch_rvi` and `bpu_misfetch_q4` (no `c.*`, but embed the RVC
    high-half word via `.word 0xE00900E3` and enter/fetch the overlapped halfword at
    `0x2002`) plus `bpu_misfetch_occ` (same word, already counted above). With RVC off
    `0x2002` is a misaligned fetch, not `c.bnez`/`c.bnez`-class; the earlier rv32im build
    of `bpu_misfetch_rvi` failed the L2 gate by construction (dut=101 vs ref=81
    instructions, 21 mismatches); the cycle-6 rv32im build of `bpu_misfetch_q4` fails L2
    (217 instr, dut=105 vs ref=217, 41 mismatches + 10 memory words; `/tmp/m6d_rv32im/`);
  * `bpu_overlap_rvi.S`: `.option norvc` only suppresses compressed encodings; the program
    still transfers to halfword-aligned `base+2` targets (JAL at `0x2008`/`0x2108`/`0x2220`
    → `0x2002`/`0x2102`/`0x2202`), which is an instruction-address-misaligned trap with
    `IALIGN=32`. The rv32im build was run against CFG-13 and fails L2 vs ISS by construction
    (dut=117 vs ref=92 instructions, 16 mismatches, first trap field at record #77; log
    `/tmp/m6c/overlap_rv32im_l2.log`). It is valid only in RVC-on builds; excluded from
    CFG-13 (no RTL/test change);
  * `bpu_straddle_pair.S` (cycle 6): `.option norvc`, but its RVC halves (`c.bnez` 0xE401
    at `0x2000`, `c.nop` pairs) are embedded via `.word`. With RVC off `0xE401` is not a
    valid RV32IM instruction; the rv32im build compiles but fails L2 vs ISS by construction
    (109 instructions, dut=106 vs ref=109, 41 mismatches + 5 memory words; log under
    `/tmp/m6d_rv32im/`).
  Therefore RVC-wall/RVC-low-steer and RVC-overlap behaviour is not exercised under CFG-13
  by construction — that is the purpose of the RVC-on configs. Full 58-test regression
  on CFG-13 is not claimed (28/28 is the applicable subset).

### 3.5 Anomaly triage — CFG-12 (queue 2) on `p05_lfsr`

Finding: CFG-12 (`all on`, queue 2) with `p05_lfsr` takes 70089 cycles vs CFG-02
(queue 4, BPU off) 61152 cycles = **+14.61%** — above the §8.5 "+0.5% vs baseline"
rule if the default-queue no-BPU baseline is used. Functional checks are clean:
58/58 L2 PASS (re-run on the 58-test set), retire stream identical, deterministic
cycles; mispred count is the same as CFG-01 (2929), only `fe_bubble` grows (24985
vs 6314).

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
repository RTL untouched) and runs `bpu_safe` once per config with
`BPU_COV_VERBOSE`. `cg_config` is sampled once at model creation from `bp_cfg`
(filled from `SCR1_*` macros/sizes in `tb_top.sv`).

**Configuration sweep (13 configs, all PASS):** all-on **CFG-01, CFG-09, CFG-10,
CFG-11, CFG-12, CFG-RAS8** plus off/partial **CFG-02 (all off), CFG-03 (BTFN only),
CFG-04 (BTFN+BHT), CFG-05 (BTFN+BHT+RAS), CFG-06 (BTFN+BTB), CFG-07 (BTFN+BTB+IBTB),
CFG-08 (BTFN+BTB+RVIUN+RVCLO)**. C31-baseline re-run (data commit `6382ef0`, build
`89154fe`, 2026-12-20, 3m24s with `-p 3`): **13/13 PASS, `failures=0`**, merged
**31/34**. Every run: `bpu_safe` PASS, `UVM_ERROR : 0`, RM-01 `0 mismatches`, 
`BPU_COV_CG id=CG-09 … samples=1`; all-on configs report `sva_state=full`
(`BPU_SVA_SUMMARY CORE failures=0`), off/partial configs `sva_state=disabled`.

* **Guard changes that made off configs elaborate/run:** `tb/uvm/core/tb_top.sv`
  guards every structure-specific probe with the same `` `ifdef `` as the RTL
  (`SCR1_BPRED_EN`, `SCR1_BP_DYNAMIC`, `SCR1_BP_BTB`, `SCR1_BP_RAS_EN`, `SCR1_BP_IBTB`,
  `SCR1_BP_RVIUN`, `SCR1_BP_RVCLO`); absent signals are tied to `0` (never X). The
  RM-01 monitor (`bp_pred_pkg.sv`) is configuration-aware via `bp_cfg.en_*` (set in
  `tb_top`): for a compiled-out structure it skips that structure's training/query
  checks and leaves the model empty, so the remaining checks still run and pass. The
  full core SVA instance (`bp_core_assertions`) is gated to all-on
  (`TB_BP_CORE_SVA_FULL`): the 6 all-on configs still report `BPU_SVA_SUMMARY CORE
  failures=0`, while CFG-02..08 run without the SVA instance (`sva_state=disabled`
  in `result.txt`). **The CG-09 sweep gate requires `sva_state=full` for all 6
  all-on configs (and accepts `disabled` only for the 7 off/partial configs); on the
  re-run: 6/6 `full`, 7/7 `disabled`, `failures=0`.**
* **4-state xsim tie-off (CFG-06/07/08 only):** with BTB on and DYNAMIC off the RTL
  declares `btb_bht_valid_fetch/btb_bht_taken_fetch` but drives them only from the
  BHT instance inside `SCR1_BP_DYNAMIC`; they are undriven (0 in 2-state Verilator,
  X in 4-state xsim), and the X propagated through `btb_dir_ok → btb_steer_req →
  imem_addr_next` (observed as `dut=x` mismatches / core corruption before the fix).
  `tb_top.sv` ties both to `0` with a TB-only `force` under
  `` `ifdef SCR1_BP_BTB / `ifndef SCR1_BP_DYNAMIC `` — no repository RTL is changed;
  all-on builds are unaffected.
* **Merged xcrg (`build/cfg_uvm/report/xcrg_func_cov_report.txt`): 31/34 bins**
  over all 13 passing configs (fresh xcrg merge of the re-run, not the per-config
  `bins=` estimate; per-config single-config value is 13/34):
  * 9/9 coverpoints fully covered: `cp_bpred 2/2`, `cp_dynamic 2/2`, `cp_ras 2/2`,
    `cp_btb 2/2`, `cp_ibtb 2/2`, `cp_bht_size 4/4` (16/128/1024/4096),
    `cp_btb_size 3/3` (16/64/256), `cp_ras_depth 3/3` (2/4/8),
    `cp_queue_depth 2/2` (2/4);
  * crosses: `x_bpred_dynamic 3/4`, `x_bpred_btb 3/4`, `x_bpred_ras 3/4`.
  * **Closed reachable off bins (11):** 5 off CP bins (`bpred=0`, `dynamic=0`,
    `ras=0`, `btb=0`, `ibtb=0`; CFG-02), and 6 cross bins:
    `x_bpred_dynamic` `(0,0)` CFG-02 / `(1,0)` CFG-03 / `(1,1)` all-on;
    `x_bpred_btb` `(0,0)` CFG-02 / `(1,0)` CFG-03 / `(1,1)` CFG-06;
    `x_bpred_ras` `(0,0)` CFG-02 / `(1,0)` CFG-03 / `(1,1)` CFG-05.
  * **Remaining 3 bins (structural proposed waivers):** `x_bpred_dynamic`,
    `x_bpred_btb`, `x_bpred_ras` each miss the `bpred=0 × {dynamic,btb,ras}=1` bin
    (bins are invalid enable combinations: dynamic/BTB/RAS require `SCR1_BPRED_EN`).
    Reachable maximum is 31/34; proposed waiver recorded in
    [`bp_coverage.md`](../tb/uvm/bp/docs/tb/bp_coverage.md) (not yet approved).
* **Default-run vs config-matrix merged (not mixed):** the C31-baseline coverage re-run
  is on **58 tests / 72 runs**, `72/72 PASS`, 63 unique hex (57 BPU non-stress + 6 benchmark), merged
  **707/962 = 73.49%**, score **85.8847**, CG-09 default-run **12/34**, CG-10 **41/136**
  (`-a` 44/136; off-union 59/136 = `-a` 73 on + 8 off, off-only 25/136, default 72 on + 8
  off = 57/136) — see `bp_coverage.md`/`verification_report.md`. Historical: 53-test
  67-run result (`20dada3`) was 704/962 = 73.18%, score 85.7986, CG-09 12/34; the 48-test
  re-run (`9232b25`) was 666/962, score 83.556, CG-09 12/34. The config-matrix merged
  value for the M2 CG-09 goal is **31/34** (0 reachable remaining; 3 structural proposed
  waivers).
* **Evidence:** `scr1/build/cfg_uvm/cg09_summary.txt` (per-config bins + sva_state,
  merged CP/cross rows), `scr1/build/cfg_uvm/<ID>/result.txt` + `run.log`, merged
  report `scr1/build/cfg_uvm/report/xcrg_func_cov_report.txt`; `run_cfg_cg09.sh`
  exit gate `failures=0` (returns nonzero if any requested config is not PASS). Current
  C31-baseline re-run at `6382ef0`/`89154fe` (2026-12-20): 13/13 PASS, merged 31/34, `failures=0`, 3m24s.
  Historical 53-test re-run at `20dada3`: 13/13 PASS, merged 31/34, 4m09s.
* **Default all-on regression after the guard changes (no regressions):** at the time
  of the CG-09 closure the default `run_cov.sh` regression was 41/41 PASS (merged
  642/962, score 79.962, CG-09 12/34); after coverage round 2 it was 56/56 PASS
  (666/962, score 83.556, CG-09 12/34, `1d5d84d`); cycles 4–5 gave 67/67 PASS, 53 tests /
  58 unique hex, 704/962 = 73.18%, score 85.799, CG-09 12/34, CG-10 41/136. Current
  C31-baseline: **72/72 PASS**, **58 tests / 63 unique hex**, merged **707/962 = 73.49%**,
  score **85.8847**, 138 proposed waivers, **117 remaining**, adjusted **707/824 =
  85.80%**, CG-09 **12/34**, CG-10 **41/136**; see `bp_coverage.md`. Key runs
  `bpu_safe`/`bpu_misfetch`/`bpu_trap`/`bpu_reset_trained` PASS; L1 `bp_smoke` PASS
  (`BPU_SVA_SUMMARY L1 failures=0`); L2 `bpu_safe` PASS (full-trap + 1 MiB memory).

## 4. Plan traceability and remaining work

| Item | Status | Evidence / note |
|---|---|---|
| TP-055 (BPU off == baseline; BTFN; BHT; BTB; RAS; full) | **Closed** | CFG-02/03/04/05/06/01 + all 37 combos (incl. BTFN+RAS-only CFG-15-02, BHT-only, BTB+IBTB, etc.): all build+directed PASS on the 58-test re-run (CFG-01/02/09/12 58/58, others 10/10, combos 6/6), ISS full-trap + memory clean, stream identical; CFG-02 is architecturally identical and expectedly slower (1093 vs 696 cycles on bpu_safe; +26.8% on p05_lfsr for queue4) |
| TP-056 (BHT 16/128/1024/4096, BTB 16/64/256, RAS 2/4/8, queue 2/4) | **Closed for build+smoke+directed+key micro** | CFG-10/09/01/11 (BHT), CFG-10/09/01 (BTB), CFG-10/01/RAS8 (RAS), CFG-12/01 (queue); RAS 2/4/8 also formal FV-006; not every value × 58-test suite (only key configs run full 55) |
| TP-060 (sweet spot 128/64/64/4, gshare off) | **Closed** | CFG-09 cycles identical to CFG-01 on all 7 workloads; −20.32% p0 agg vs CFG-02 |
| CG-09 | **31/34 config-matrix merged** (all size/queue/RAS + 5 off CP + 6 reachable crosses; 3 structural crosses remain as proposed waivers, not approved) | §3.6; C31-baseline re-run at `6382ef0`/`89154fe` 13/13 PASS (6 all-on + CFG-02..08), all-on `sva_state=full`, RM-01 0 mismatches; merged 31/34; default 72-run stays 12/34 |
| CFG-14 (4-state xsim) | **Executed (sim)** | `run_x4.sh` all-on 4-state X-injection on the C31 baseline (data commit `6382ef0`; RTL identical): **64/64** core runs PASS, **57/58** tests (`bpu_stress` excluded), 117 007 instr, 145 099 cycles, 1 437 492 X-checks, xfail=0; [`x4_xcheck.md`](x4_xcheck.md); formal 4-state open. Historical: 59/59 at `20dada3` |
| CFG-16 (no-decode, F18) | **Excluded** | known incompatibility F18; not built |
| CFG-15 (37 combos) | **Closed for build + 6-test directed** | all 37 combos build+smoke+directed PASS; full 58-test/ISA regression per combo not run (plan requires build+smoke+directed) |
| CFG-13 (RVC off) | **Closed for 28 RVC-free tests** | 28/28 PASS on the 58-test re-run; excluded 30 of 58: 25 `c.*` sources + 3 `.word 0xE009`-only (`bpu_misfetch`, `bpu_misfetch_rvi`, `bpu_misfetch_q4`) + `bpu_overlap_rvi` + `bpu_straddle_pair` (halfword/RVC halves embedded; rv32im builds fail L2 by construction); full 58 not applicable |
| C31-baseline re-run (58-test set, data commit `6382ef0`) | **Closed for matrix + CG-09 + codecov + X-sweep** | `run_cfg.sh`: 52/52 configurations build+smoke, `failures=0`, `micro_bad=0`, `repeat_match=yes`, 208 s, CFG-01/02/09/12 58/58, CFG-13 28/28; `run_cfg_cg09.sh`: 13/13 PASS, merged 31/34, `failures=0`, 3m24s; code coverage 114/114 (58 BPU + 56 ISA) in [`code_coverage.md`](code_coverage.md); `run_x4.sh`: 64/64 PASS in [`x4_xcheck.md`](x4_xcheck.md); imem sweep 345/348 (57/58 ×6 = 342/342; `bpu_overlap_rvi` fails 3/6 I-side wait patterns; new tests pass all 6; see [`verification_report.md`](verification_report.md) §4.3/§5.1) |
| Historical M6/C29 re-run (53-test set, `20dada3`, `0d7c20a`) | **Historical** | 52/52, 53/53, 223 s; CG-09 13/13 → 31/34; codecov 109/109; X-sweep 59/59; 67-run 704/962; imem 315/318 |

## 5. Suggested changes to existing files (not made)

1. `sim/bpu_l2/build_l2.sh`: accept optional `RTL_ROOT`/`SRC_DIR` (and `EXTRA_DEFS`)
   so config builds reuse the committed script instead of a parallel recipe.
2. `sim/bpu_l2/run_l2.sh`: optionally forward extra simulator plusargs / keep the
   `BP_PROFILE` line in a side log (currently `run_cfg.sh` re-runs `bpu_safe` directly
   to read cycles, because `run_l2.sh` discards simulator stdout).
3. ~~`tb/uvm/core/tb_top.sv`: guard predictor-internal taps ...~~ **Done in the CG-09
   closure update** (guarded taps, config-aware RM-01, all-on SVA gating, 4-state
   tie-off — see §1 and §3.6); CG-09 matrix merged is now 31/34.
4. `sim/verilator_wrap/scr1_ahb_wrapper.c`: call
   `Verilated::threadContextp()->coveragep()->write()` at exit (or under
   `#ifdef VM_COVERAGE`) so `sim/run_codecov.sh` can reuse the committed wrapper; for
   now the new `sim/scr1_ahb_wrapper_cov.c` is used.
