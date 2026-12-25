# SCR1 Branch Prediction Unit — Verification Plan

| | |
|---|---|
| **Document ID** | `SCR1-BPU-VP-001` |
| **Revision** | 1.1 (change order CO-01); status sync Rev. 1.1.4 (2026-12-25) |
| **Date** | 2026-12-17 (status sync 2026-12-25) |
| **Status** | Approved for execution — change order CO-01; status sync Rev. 1.1.4 (2026-12-25, baseline `0b76537`; COV2+BINS2); not sign-off |
| **Owner** | SCR1 BPU verification lead |
| **Classification** | Internal — Verification |

---

## 0. Document Control

### 0.1 Revision history

| Rev. | Date | Author | Change |
|---|---|---|---|
| 1.0 | 2026-12-17 | Verification | Initial release. |
| 1.1 | 2026-12-17 | Verification | Change order CO-01: L1 leaf-block unit boundary and integrated core predictor harness; predictor coverage sampling point; L1 test mapping. |
| 1.1.1 | 2026-12-25 | Verification | Status sync (no scope change): D-01/OI-11 and D-02/OI-13 fixed/verified (`7c15546`/`7781aa6`, merge `b91cee9`, collateral `f9eeb05`); contract updates approved 2026-12-22 (safe/rvc_low gated by `~entered_high`, A-037; BTB flush on `fence.i`); owner decisions 2026-12-21/22 statuses (C31 follow-up, RAS flush check, stronger formal, backend, waiver list, xsim interim, out-of-scope items); clean regression 2026-12-25 (`proposals/FIXINT.md`). |
| 1.1.2 | 2026-12-25 | Verification | Baseline `171a073` integration status sync (no scope change): C31F + WTESTS integrated; **69 BPU tests / 87 core runs / 56 ISA**; clean regression 2026-12-25 — L2 69/69, imem/dmem 414/414, core 87/87 → **709/962 = 73.70%**, Score 86.1011, **136 proposed/117 remaining**, adjusted **85.84%**; `-a`-equivalent **712/962 = 74.01%**, 86.2763, CG-10 44/136, 114 remaining, 86.20%; CG-09 31/34; Verilator codecov 125/125; xsim 87/87 (SCOPE 94.36/91.86/94.67/6.99%); X 130/0 + 76/76; CFG 52/52 (290 s); formal re-run + **FORMAL4** (`proposals/FORMAL4.md`); C31 follow-up integrated/verified with documented limitations; T-1/T-3 integrated (W-35/W-37 covered/removed; W-33 keep; N-3 candidate; T-4 unreachable; T-2 plan); `proposals/INT3.md`; RTL unchanged; M2 OPEN/M3 PARTIAL/M4 OPEN/M5 MET/M6 PARTIAL/M7 OPEN; **not sign-off**. |
| 1.1.3 | 2026-12-25 | Verification | Baseline `71a681a` integration status sync (no scope change): COVLINE + COVTOG integrated (6 + 8 new tests; ISS/TB error-injection + TDU/trigger model + `+SB_FULL_TRAPS` default off; TB-only fix in `scr1_memory_tb_ahb.sv` for pipelined SIM_IRQ read; RTL unchanged == `bpd@7781aa6`); **83 BPU tests / 101 core runs (71 plain + 30 special) / 56 ISA**; L2 **83/83**, imem/dmem **498/498** (6×83), ISA **56/56**, core **101/101 → 709/962 = 73.70%**, Score **86.1011**, **136 proposed/117 remaining**, adjusted **85.84%** (**functional coverage unchanged**: 0 closed/0 new bins); `-a`-equivalent 712/962 = 74.01%, 86.2763, CG-10 44/136, 114 remaining, 86.20%; X L1 **130/0** + core **90/90** (74 plain + 16 special); CFG **52/52** (CFG-01/02/09/12 **83/83**, CFG-13 **44/44**, 273 s); CG-09 **13/13 → 31/34**; Verilator codecov **139/139** provisional (RTL 69.16/62.50/71.04/62.53; BPU 95.45/95.24/92.86/85.54; IFU 95.65/96.55/94.44/80.75; EXU 98.90/98.00/91.23/83.04; scope 96.92/96.86/92.97/83.53; §5.3 not met); xsim **101/101** (890 s; SCOPE 96.87/96.90/96.00/32.16%); formal re-run unchanged + FORMAL4; M5 unchanged (CFG-01 cycles 696; aggregates 227980/580591); M2 OPEN/M3 PARTIAL/M4 OPEN/M5 MET/M6 PARTIAL/M7 OPEN; **not sign-off**; `proposals/INT4.md`, `COVLINE.md`, `COVTOG.md`; historical `171a073` (`proposals/INT3.md`). |
| 1.1.4 | 2026-12-25 | Verification | Baseline `0b76537` status sync (no scope change): **COV2** (`6e5aba7`; `proposals/COV2.md`) — `run_codecov.sh` default **139 L2 (83 BPU + 56 ISA) + 4 additive wait-state L2 runs** (`COV_WAIT=1` default: `bpu_wfi_halt`, `bpu_imem_err` × `IMEM_PATTERN=FFFFFFF0`, `00000000`; `COV_WAIT=0` disables) = **143/143 PASS** (~2m40s; RTL/TB/tests unchanged); new codecov RTL **69.51/62.80/71.31/62.55**; BPU 95.45/95.24/92.86/85.54; IFU **96.74/97.24/96.49/80.91**; EXU 98.90/98.00/91.23/83.04; scope **97.36/97.21/94.00/83.56**; **§5.3 targets (line≥99/toggle≥90 in principle; branch≥98/expr≥95 need debug/DM + TB warm reset; FSM 100% not measured) proven unreachable in current scope — owner decision on target/waiver/exclusions needed**; **BINS2** (`0b76537`; `proposals/BINS2.md`) — N-1 CG-04 `rvc×p1×rviun_straddle`, N-2 CG-06 `steer_misfetch×halfword` **structurally unreachable under contract** (SMC only with `fence.i`, D-02 fix A); SMC without `fence.i` (outside contract) removes barrier — diagnostics `bpu_smc_rvc_p1_nofence` hit=2, `bpu_smc_misfetch_half` hit=1 (with `fence.i` hit=0) only in `proposals/bins2_diag/` (**not baseline tests**); N-2 rationale corrected; recommendation reclassify N-1/N-2 remaining→waiver; conditional counts if approved: proposed **138**, remaining **115**, covered 709/962 unchanged, adjusted **709/824 = 86.04%**; +N-3: **139/114/86.15%**; baseline unchanged 83/101, 709/962/86.1011/136/117/85.84%, `-a` 712/962/86.2763/44/136/114/86.20%; xsim 101/101 not rerun for COV_WAIT; M2 OPEN/M3 PARTIAL/M4 OPEN/M5 MET/M6 PARTIAL/M7 OPEN; **not sign-off**; historical `71a681a` 139-run numbers retained as historical. |

### 0.2 Approval

| Role | Name | Date |
|---|---|---|
| Author / verification lead | Verification BPU SCR1 | 2026-12-17 |
| Project owner (approval, Rev. 1.0) | SCR1 BPU owner | 2026-12-17 |
| Project owner (CO-01 sign-off, Rev. 1.1) | SCR1 BPU owner | 2026-12-21 — approved (owner confirmation) |
| Project owner (RU copy approval) | SCR1 BPU owner | 2026-12-21 — approved; `verification_plan_ru.md` committed |
| Project owner (D-01/D-02 RTL fixes + contract changes) | SCR1 BPU owner | 2026-12-22 — approved (commits `7c15546`/`7781aa6` to `bpd`; contract updates) |

Approval freezes the feature list (§2.9), the configuration matrix (§9) and the exit criteria
(§12) for the release. Changes after approval require a documented change order.

**CO-01 status:** approved by the verification lead on 2026-12-17 and applied to the execution
baseline in Rev. 1.1; the 2026-12-17 project-owner approval above applies to the Rev. 1.0 scope
(features, matrix, exit criteria). Project-owner sign-off for CO-01 (Rev. 1.1) was given on
**2026-12-21** (owner confirmation); the Russian copy (`verification_plan_ru.md`, Rev. 1.0
wording) is committed as approved. Scope decisions taken 2026-12-21 that change the Rev. 1.1
baseline are logged in `owner_decisions.md`.

**Owner decisions (2026-12-21/22, and status at baseline `0b76537`, 2026-12-25; logged in
[`owner_decisions.md`](owner_decisions.md)):** D-01/D-02 RTL fixes committed to `bpd` and
contract changes approved 2026-12-22; **COV2 + BINS2 on top of `71a681a`** (COVLINE/COVTOG integrated in `71a681a`; 6+8 tests;
83 BPU tests / 101 runs; ISS/TB error-injection + TDU/trigger model; `+SB_FULL_TRAPS` default
off; TB-only fix `scr1_memory_tb_ahb.sv`; RTL/TB/tests unchanged; **COV2** `6e5aba7`: codecov
**143/143** = 139 default + 4 wait-state runs, scope **97.36/97.21/94.00/83.56**, **§5.3 targets
proven unreachable in current scope** — owner decision on target/waiver/exclusions needed;
**BINS2** `0b76537`: N-1/N-2 structurally unreachable under contract, SMC-without-`fence.i`
diagnostics only in `proposals/bins2_diag/` (not baseline; baseline 83/101, 709/962/136/117/85.84%
unchanged), recommend reclassify N-1/N-2 remaining→waiver — if approved 138/115, adjusted 86.04%;
+N-3 139/114/86.15%); **C31/OI-03 follow-up** — original
C31 integrated/closed P2; follow-up (vectored `mtvec`, `mtime` model, other IPIC inputs,
NMI/debug/WFI/late-reset with pending IRQ, deterministic timing) **Integrated/Verified in
`171a073`, carried in `71a681a`, with documented limitations**: NMI absent in SCR1
(architectural non-feature), debug entry/exit with pending IRQ unreachable in TB (no JTAG/DM
driver, `tck=0`), store→IRQ at `MIE=1` microarchitecturally timing-dependent (tests use
`MIE=0` → `csrsi`); owner acceptance of the documented limitations remains; **RAS check on
`fence.i` — done 2026-12-25**: no architectural error (stale RAS prediction corrected by EXU;
`ras_miss=2`; RTL unchanged; directed test `bpu_ras_fencei` proposal; optional blanket flush
not adopted; [`proposals/RAS_CHECK.md`](proposals/RAS_CHECK.md)); **formal — stronger required
(M4 OPEN):** FORMAL4 progress (`proposals/FORMAL4.md`): default-size bounded PASS
(BHT1024/BTB256/IBTB64 d3; EXU d4; IFU d1–d6; RAS4 unbounded), fix A formally proven (leaf flush
unbounded P_SIZE=8; EXU/IFU d6 + negative control CAUGHT), variant B shadow-monitor BMC 38/38
proposal only (RTL unchanged); default-size unbounded (except RAS4), FV-016 corrupt/non-SMC
limitation, 4-state FV-012 (tool blocker) remain open; **backend** — unchanged (RTL identical):
FPGA core-cluster measured 2026-12-25 (`proposals/BACKEND.md`; fixed vs pre-fix; durable logs;
raw utilization/power reports not preserved, regenerate ~20 min); **ASIC sign-off open** (no
PDK/OpenSTA/SAIF); **waivers — 136 proposed/117 remaining not approved** (functional unchanged
by COVLINE+COVTOG/COV2/BINS2 — 0 closed/0 new bins; W-35/W-37 covered by T-1 and removed; W-33
keep corrected rationale; **N-1/N-2 waiver candidates (BINS2; not approved; conditional
138/115/86.04%; +N-3 139/114/86.15%)**; N-3 candidate; T-2 plan; CG-09 3 structural proposed);
review 118 keep/11 reclassify/9 drop→test prepared (recount for T-1); **code coverage — Verilator
143/143** (139 default + 4 wait-state; provisional; RTL **69.51/62.80/71.31/62.55**; BPU
95.45/95.24/92.86/85.54; IFU **96.74/97.24/96.49/80.91**; EXU 98.90/98.00/91.23/83.04; scope
**97.36/97.21/94.00/83.56**; **§5.3 targets proven unreachable in current scope** — line
221/227=97.36% / debug max 98.68%; branch 279/287=97.21% / debug max 98.60%; expr
642/683=94.00% / M-mode max 94.14%, debug+warm reset 97.07%; toggle 8542/10222=83.56% / M-mode
max 84.14%, debug 85.63%; FSM 100% not measured, deferred; owner decision on target/waiver/
exclusions needed); **interim xsim 2023.2 `--cc_type sbct`: 101/101 PASS, 890 s; SCOPE
96.87/96.90/96.00/32.16%** (not rerun for COV_WAIT); remaining debug/HDU, structural
`q_full`/`discard_cnt`/1243/1301/1053, toggle structural/open; FSM/MC-DC tool later (deferred,
not waiver); **TP-071/F-026 profile counters and P06/P07/P09 out of scope**; **`bpsim`/RM-02
dropped (final)**; TP-064 implemented/verified; T-1/T-3 integrated, T-4 structurally
unreachable (N-3 candidate), T-2 plan.

### 0.2.1 Change order CO-01 — L1/L2 boundary for integrated predictor logic

| Field | Content |
|---|---|
| ID / date | CO-01, 2026-12-17 |
| Trigger | Plan Rev. 1.0 §3.3.1 assumed a standalone L1 predictor wrapper with fetch/steer/head/queue interfaces. In the committed baseline `bpd@8b25359` no such wrapper exists: BHT/BTB/IBTB/RAS/BTFN are leaf modules, while queue ownership, steer classes, head priority and redirect arbitration are implemented inside `scr1_pipe_ifu`. Building those rules in the testbench would duplicate the DUT rather than verify it, and would not exercise real IFU/EXU recovery timing. |
| Decision | (1) L1 (`tb/uvm/bp`) is the grey-box **leaf-block unit environment** for the five committed predictor blocks: per-cycle RM-01 output compare, end-of-test table compare, leaf assertions, directed/random leaf stimulus. (2) The **core predictor harness** (`pred_if` + `bp_pred_monitor` in `tb/uvm/core`, observation-only probes of the committed IFU/EXU, RM-01 advanced from independently derived events) is the verification environment for integrated predictor logic: head priority, steer request/outcome, commit/misfetch, redirect priority and wrong-path effects. Real IFU/EXU supply fetch/queue/recovery timing; architectural correctness remains verified against the ISS. (3) Predictor coverage events for CG-01..CG-07, CG-09, CG-11..CG-13 are sampled by the core predictor monitor; CG-08/CG-10 remain core-stream/perf events. |
| Impact on tests | BPU-T-B05, B06, B08, B13–B16 are executed by the core predictor harness over the listed directed programs and SVA (mapping in §4.3); B01–B04, B07, B09–B12 remain L1 leaf tests (B10 trace replay is implemented as L1 replay test `bp_trace_replay`, **Integrated/Verified**). No test ID is dropped; its level/implementation changes. |
| Impact on plan sections | §3.3.1, §3.3.2, §4.3 (mapping), §5.1, Appendix B sampling note, §12.1 M2 wording. Feature list §2.9, configuration matrix §9, entry/exit criteria §12.2 unchanged. |
| Approval | Verification lead: approved 2026-12-17 (execution proceeds under Rev. 1.1). Project owner: **approved 2026-12-21** (owner confirmation; plan Rev. 1.1 + CO-01 + RU copy). Later scope decisions (2026-12-21) are recorded in `owner_decisions.md`. |

### 0.3 Verification ID convention

| Prefix | Object | Example |
|---|---|---|
| `BPU-F-nnn` | Feature (specification-level capability) | `BPU-F-004` |
| `BPU-TP-nnn` | Testpoint (observable scenario to verify) | `BPU-TP-017` |
| `BPU-T-nnn` | Test (program / UVM test / formal task) | `BPU-T-012` |
| `BPU-CG-nn` | Covergroup | `BPU-CG-03` |
| `BPU-A-nnn` | Assertion (SVA) | `BPU-A-014` |
| `BPU-FV-nnn` | Formal property | `BPU-FV-007` |
| `BPU-CFG-nn` | Configuration | `BPU-CFG-07` |
| `BPU-RISK-nn` | Risk | `BPU-RISK-04` |

### 0.4 Glossary and acronyms

| Term | Meaning |
|---|---|
| BPU | Branch Prediction Unit |
| BTFN | Backward-Taken / Forward-Not-taken static predictor (BTFN) |
| BHT | Branch History Table — bimodal direction predictor (2-bit counters) |
| BTB | Branch Target Buffer — target cache with early fetch steer |
| RAS | Return Address Stack |
| IFU / EXU / IDU | Instruction Fetch Unit / Execution Unit / Instruction Decode Unit |
| RVI / RVC | 32-bit base encoding / 16-bit compressed encoding |
| Steer | Early fetch redirect performed by the BTB before decode |
| Head | Oldest instruction in the instruction fetch queue |
| Retire | Architectural commit of an instruction |
| Mispredict | Predicted direction/target differing from the resolved outcome |
| MPKI | Mispredictions per 1000 retired instructions |
| IPC | Instructions per cycle |
| ISS | Instruction Set Simulator (independent architectural reference) |
| UVM / CRV / SFC / SVA | Universal Verification Methodology / Constrained-Random Verification / SystemVerilog Functional Coverage / SystemVerilog Assertions |
| FPV | Formal Property Verification |

---

## 1. Introduction

### 1.1 Purpose

This plan defines the verification of the SCR1 branch predictor: what is verified, at which
levels, with which testbench components and reference models, how completeness is measured, and
what constitutes sign-off. It is written against the specification and design description of the
BPU, not against a particular implementation of its tables: an internal re-implementation of the
predictor must not require rewriting this plan.

### 1.2 Scope

**In scope**

- **Design baseline:** the committed state of branch `bpd` at commit `8b25359` (BTFN, BHT, BTB,
  IBTB, RAS, early steer classes `safe` / `rvc_low` / `rvi_unaligned`, IFU/EXU integration).
  **Fixed-RTL baseline (applied 2026-12-22):** `bpd@7c15546` (`1 defect early`) + `bpd@7781aa6`
  (`2 flush table`), merged into the verification branch by `b91cee9`; collateral `f9eeb05`;
  RTL in `f9eeb05` == `bpd@7781aa6`.
  IBTB, RAS, early steer classes `safe` / `rvc_low` / `rvi_unaligned`, IFU/EXU integration).
- BPU functionality: direction prediction (BTFN + BHT), target prediction (BTFN computed target,
  BTB early fetch steer for safe/rvc_low/rvi_unaligned classes, RAS return target, IBTB indirect
  target), training from the execute stage, misprediction resolution and recovery.
- Predictor integration with the IFU fetch pipeline (queue, shadow PC, steer, redirects, stalls)
  and with the EXU (resolve, training, redirect priority).
- RVC (compressed) control transfers, halfword-aligned and straddling instructions, target
  alignment.
- Reset, initialization and X-propagation of predictor state.
- Configuration parameters and their combinations (enables, table sizes, queue depth).
- Performance verification: cycles, IPC, MPKI against the no-BPU baseline and the claims in
  `bpd_docs/`.
- Functional coverage of predictor scenarios, assertions (SVA), formal property verification of
  predictor blocks and arbitration, and a regression/continuous-verification scheme.

**Out of scope**

- Synthesis, static timing, area/power closure — **owner 2026-12-21: required for sign-off;
  FPGA core-cluster measured 2026-12-25 (`proposals/BACKEND.md`); ASIC target/PDK/STA/power 
  sign-off open**; the plan requires the design to be parameterizable
  and buildable in all matrix configurations, and backend evidence (synthesis/STA/area/power) is
  tracked as an open sign-off item, not part of functional verification.
  requires the design to be parameterizable and buildable in all matrix configurations).
- Silicon/board measurements (Nexys A7 numbers in `all_measurements.md` are targets of record, not
  reproduced in simulation; simulation targets are defined in §8.5).
- Caches, AHB/SoC interconnect, debug, and other non-predictor blocks except where they affect
  the predictor-visible interfaces.
- Interrupt-driven redirection: **C31/OI-03 интегрирован в baseline** (SIM soft/ext IRQ + timer
  mtimecmp pending + IPIC line0 в ISS/TB; 3 теста `bpu_irq_soft/ext/timer`; OI-03 closed, P2).
  **Follow-up Integrated/Verified with documented limitations in `171a073`, carried in `71a681a` (C31F; `proposals/C31F.md`):**
  5 tests `bpu_irq_{vectored,timer_mtime,ipic,wfi,reset_pending}` + `mtime`/IPIC16 model;
  baseline is now **83 tests / 101 core runs** (COVLINE+COVTOG in `71a681a`; 69/87 in `171a073`
  historical). **Limitations:** NMI absent in SCR1 (architectural
  non-feature, not claimed); debug entry/exit with pending IRQ unreachable in TB (no JTAG/DM
  driver, `tck=0`); store→IRQ at `MIE=1` microarchitecturally timing-dependent (`exu2csr_take_irq
  = csr2exu_irq & ~exu_busy`) — tests use deterministic `MIE=0`→`csrsi`. Owner acceptance of the
  documented limitations remains (M3 PARTIAL); see report §4.3/§5.1, `proposals/INT4.md`.
- Formal proof of the full RV32IMC ISA (covered by the ISS lock-step regression and formal
  ISA-level work in the wider program).
- **gshare** index mixing (`SCR1_BP_GSHARE` is present in the header but commented out in this
  baseline) — disabled in this baseline; not verified in this release.
- **Benchmark-based performance verification** (CoreMark, Embench) — **out of scope** for this
  release (owner 2026-12-21: P06/P07/P09 out of scope): CoreMark is unsuitable for this design,
  Embench is deferred. The performance gate uses the microbenchmark and synthetic workloads of §8.
- **TP-071/F-026 optional profile counters** — out of scope (owner 2026-12-21); **RM-02 offline
  (`bpsim`) dropped (final)**; P09 full config sweep out of scope (partial micro sweep in M6).

### 1.3 Verification objectives and success criteria

| Objective | Measurable success criterion |
|---|---|
| O1 Architectural transparency | For every program in the regression, the committed instruction stream (pc, next_pc, rd_addr, rd_data, trap) and final memory image match the independent ISS; 0 mismatches |
| O2 Control-transfer correctness | Every control-transfer class is exercised and resolves to the ISA-correct target; 0 scoreboard mismatches and 0 assertion failures |
| O3 Predictor micro-architecture correctness | At block level, DUT prediction outputs and training updates equal the independent predictor reference model for any stimulus; table contents match the model at end of test |
| O4 Completeness | Functional coverage model 100% of defined bins hit or formally waived; code coverage targets met (§5.3); formal properties proven or bounded with justification |
| O5 Performance | On the microbenchmark and synthetic performance suite the BPU reduces cycles vs the no-BPU baseline without regressions beyond tolerance; MPKI/IPC reported; benchmark claims of `bpd_docs/` are reference targets. |
| O6 Robustness | Reset, X-propagation, backpressure, aliasing, deep call nesting, RVC/unaligned targets and configuration matrix pass with no architectural or predictor-model failures |

### 1.4 Intended audience

Verification engineers, RTL designers, the BPU specification owner, and reviewers. Sections 2,
3, 4, 5 and 12 are the review baseline; sections 6–10 are the execution specification.

### 1.5 Document conventions

- "Must" denotes acceptance criteria; "should" is a recommendation with a tracked deviation.
- Every requirement/feature is traceable to at least one testpoint, test, coverage group and
  (where applicable) assertion/formal property (Appendix A).
- Priorities: **P1** — must pass for sign-off; **P2** — should pass, waiver required otherwise;
  **P3** — best-effort, tracked.
- Status values used in the test list and verification report: `Planned`, `In progress`, `Pass`,
  `Open issue`.

---

## 2. DUT Overview

### 2.1 Functional description

The BPU is added to the SCR1 RV32IMC core. It answers two questions for every control
transfer — **direction** (taken / not taken) and **target** (where to fetch if taken) — at two
prediction points (fetch stage and queue head), and it trains from the execute stage. The
design of record is the committed state of branch `bpd` at commit `8b25359`; it contains BTFN,
BHT, BTB, IBTB, RAS and the `SCR1_BP_RVIUN` / `SCR1_BP_RVCLO` predecode-steer classes.

1. **Early prediction (fetch stage, before decode).** A directly-mapped tagged target cache
   (BTB, 256 entries) is read with the fetch PC. On a hit — provided the transfer belongs to a
   steerable class and the direction gate (fetch-side BHT read for conditional branches) allows
   it — the **next fetch address** is steered to the cached target. The branch word itself is
   still fetched and queued with a steer marker, so no queue flush occurs. Three early-steer
   classes are supported; the BTB entry carries `safe`, `is_cond` and `rvclo` class bits:
   - **safe class** (`safe = ~(pc[1] ^ rvc)`: the transfer ends on a fetch-word boundary):
     same-handshake steer;
   - **rvc_low** (`SCR1_BP_RVCLO`): compressed transfer in the lower half of the fetch word
     (`pc[1]=0`), steered only when the fetch-side entry-alignment check (`entered_high` — the
     word was entered at its low halfword, not redirected into its upper halfword) passes;
   - **rvi_unaligned** (`SCR1_BP_RVIUN`, straddle): 32-bit transfer at `pc[1]=1` that crosses a
     fetch-word boundary; its redirect is armed at handshake N and applied at handshake N+1
     (delayed steer), because the target word may land on an odd halfword.
   For rvc_low and straddle steers the target-alignment flag rides along the steer FIFO; on
   commit the co-resident fall-through halfword is skipped (`q_rd_squash` +2 / `q_rd_squash3` +3).
2. **Late prediction (queue head, after decode/queueing).** The head instruction is analysed by
   BTFN (opcode class, computed target `PC + imm`, direction: BHT for conditional branches,
   static backward-taken/forward-not-taken fallback for untrained entries), the RAS (return
   target) and the IBTB (non-return indirect target). If the head predicts taken and the word was
   not already steered, the IFU redirects the fetch address and flushes the queue. A steered word
   whose head prediction is *not taken* is a **steer misfetch** and redirects to the sequential
   PC. **Prediction source priority at the head: RAS (returns) > IBTB (non-return indirect) >
   BTFN/BHT.**
3. **Indirect-target prediction (IBTB).** A 64-entry directly-mapped tagged last-target cache
   for non-return indirect jumps (`jalr` / `c.jr` / `c.jalr`), indexed by the call-site PC at
   halfword granularity. A hit at the head predicts the cached target (head-side redirect like
   the RAS); returns are handled by the RAS with higher priority. IBTB is trained by the EXU with
   the resolved target of each retired indirect jump; a wrong prediction is recovered by the EXU
   redirect.
4. **Resolution and training (execute stage).** The EXU resolves actual direction and target,
   flags a mispredict (direction, or taken target; correct-target matches for RAS/BTB/IBTB
   suppress false target mispredicts), and issues an architectural redirect overriding any
   predictor redirect/steer in the same cycle. BHT is updated at retire with the actual outcome
   using the index carried from fetch; BTB is allocated/updated on retired **taken direct**
   transfers only (conditional taken, `jal`, `c.jal`, `c.j`), with `safe`/`is_cond`/`rvclo`/
   `bht_index` fields; IBTB is trained with the resolved target of each retired indirect jump.

The design has **no rollback logic**: the predictor is only a hint; correctness is guaranteed by
the EXU redirect. The only front-end-updated state is the RAS; its speculative push/pop behaviour
on wrong paths is a documented limitation verified as such (§2.8 A-05).

### 2.2 BPU architecture (block level)

```
                    +---------------------------- IFU fetch stage ----------------------------------+
  fetch PC -------->|  +------------+  hit/target/safe/is_cond/rvclo/bht_index   +---------------+  |
  (imem_addr_ff)    |  | BTB 256    |------------------------------------------->| early steer   |  |
                    |  | direct-map |<-------- BHT fetch-side read (2nd port) ---| classes:      |  |
                    |  +------------+                                             | safe /        |  |
                    |        ^                                                    | rvc_low       |  |
                    |        | train                                              | rvi_unaligned |  |
                    |        |                                                    +-------+-------+  |
                    |        |                                                            | next PC  |
                    |        |                                                           v          |
                    |        |                                                      memory fetch    |
  head PC --------->|  +-----+-----+  +-----------+  +-----------+  +-----------+  +-------------+  |
  (queue head)      |  | BTFN      |  | BHT 1024  |  | RAS 4     |  | IBTB 64   |  | late         |  |
                    |  | decode +  |  | 2b+valid  |  | push/pop  |  | last-tgt  |  | predict +    |  |
                    |  | PC+imm    |  |           |  | return    |  | indirect  |  | redirect     |  |
                    |  +-----------+  +-----------+  +-----------+  +-----------+  +-------------+  |
                    +---------------------------------------------------------------------------------+
                                          ^                     |
                                          | train (retire)      | redirect (priority: EXU > predictor)
                                     +----+---------------------+----+
                                     |            EXU              |
                                     | resolve, mispredict detect, |
                                     | train BHT/BTB/IBTB, redirect|
                                     +-----------------------------+
```

| Block | Function | Key parameters |
|---|---|---|
| **BTFN** | Decode control-transfer opcode (RVI and RVC), compute `PC+imm`, static direction fallback for untrained conditional branches (backward taken, forward not taken), always taken for jumps; predict conditional and RVC transfers | phase parameters for conditional/RVC prediction (enabled in integration) |
| **BHT** | Bimodal direction predictor: `{valid, 2-bit saturating counter}` per entry, index from `PC`, MSB is prediction; two combinational read ports (head-side prediction and fetch-side gate at the stored branch index); warm start on first observation; saturation; valid sticky | `SCR1_BP_BHT_SIZE` = 1024 (index 10 bits); gshare option disabled/out of scope |
| **BTB** | Directly-mapped target cache queried at the fetch PC; entry fields: valid, tag, target, safe, is_cond, rvclo, bht_index; supplies early steer target/class and the fetch-side BHT index | `SCR1_BP_BTB_SIZE` = 256 (index 8 bits, tag = upper PC bits) |
| **IBTB** | Indirect Branch Target Buffer: 64-entry directly-mapped tagged last-target cache for non-return indirect transfers (`jalr`/`c.jr`/`c.jalr`); halfword-granular index/tag; read at queue-head PC, trained at retire with resolved target; RAS has priority for returns | `SCR1_BP_IBTB_SIZE` = 64 (index 6 bits), halfword-granular |
| **RAS** | Return-address stack of depth 4; shift-register LIFO; push return address on `call` (destination `x1`/`x5`), pop on `return`; top is the predicted return target; flush input exists but is tied off in integration | `SCR1_RAS_DEPTH` = 4 |
| **IFU integration** | Fetch queue with shadow head PC, per-entry metadata (`rvc`, steer markers per class), steer FIFO carrying class and target-alignment bits, delayed straddle arm/apply, late-redirect logic, queue flush, entered-high handling, commit squash for rvc_low/straddle, redirect priority | `SCR1_IFU_QUEUE_SIZE_WORD` = 4 (2 also verified); `SCR1_BP_RVIUN`, `SCR1_BP_RVCLO` |
| **EXU integration** | Branch resolution, misprediction detection (direction, target, return, indirect), target-match masks, training channels for BHT/BTB/IBTB, architectural redirect with highest priority | — |

**Early-steer classes (BTB-qualified transfers):**

| Class | Transfer | Enable / gate | Steer timing | Commit effect |
|---|---|---|---|---|
| safe | transfer ends on a fetch-word boundary (`safe = ~(pc[1] ^ rvc)`) | BTB hit, direction gate, handshake, no EXU redirect | same handshake | steered marker; head commit (predicted taken) / misfetch (predicted not taken) |
| rvc_low | compressed transfer in lower half of fetch word (`pc[1]=0`) | `SCR1_BP_RVCLO`; fetch-side `entered_high` alignment check; BTB hit; direction gate; no redirect | same handshake | commit skips co-resident fall-through halfword (`+2`), alignment flag honored |
| rvi_unaligned (straddle) | 32-bit transfer at `pc[1]=1` crossing a fetch-word boundary | `SCR1_BP_RVIUN`; BTB hit; direction gate; no redirect | arm at handshake N, apply at N+1 | commit skips co-resident fall-through halfword (`+3`), target-alignment flag honored |

### 2.3 Interfaces (predictor-relevant)

Signals are grouped at the boundary between the BPU and the rest of the core; implementation-
level names are given in the RTL and in the design description (`scr1/README.md`, `bpd_docs/`).
The verification contract is on *behaviour*, not on internal encoding.

| Interface | Direction | Content | Requirements |
|---|---|---|---|
| **Fetch query / steer** | IFU → BTB; BTB → IFU | fetch PC, hit, target, safe, class, rvclo, stored BHT index; BHT fetch-side valid/taken; steer request; steer class (safe / rvc_low / rvi_unaligned); per-class steer markers and target-alignment flags; delayed straddle arm/apply; next fetch PC | Steer only on hit & steerable class & class gate (**contract change approved 2026-12-22, applied `7c15546`:** `safe` and `rvc_low` gated by `~entered_high`; `straddle` delayed arm/apply; previously "safe always" — pre-fix baseline `bpd@8b25359` violated it for `entered_high=1` under I-side wait, D-01/OI-11 **Fixed/Closed verified**; RM/A-012/A-037/FV-007/FV-014 updated) & direction gate & fetch handshake & no EXU redirect; queue must not be flushed by a steer |
| **Head prediction / redirect** | IFU → BPU; BPU → IFU | head PC, instruction bits, RVC flag, steer markers; predicted taken, predicted PC, is-branch; redirect request with target; IBTB hit/target; RAS top/valid; heads source priority | Predicted-taken head not previously steered may redirect; steered head that predicts not-taken must redirect to sequential PC; source priority RAS > IBTB > BTFN/BHT; EXU redirect has priority and suppresses predictor redirect/steer in the same cycle |
| **Resolve / train** | EXU → BPU | retire-valid, resolved PC, actual taken, actual target, class (conditional/direct/indirect/return), RVC, BTB fields (safe, is_cond, rvclo), carried BHT index, IBTB update (call-site PC, resolved target) | BHT updates only on retired branches with actual outcome using carried index; BTB allocates/updates only on retired taken direct transfers; IBTB trains with resolved target of retired indirect jumps; no update from traps or wrong-path instructions |
| **Architectural redirect** | EXU → IFU | redirect valid, target PC | Overrides all prediction; target is the resolved taken target or the sequential PC; RVC-aware sequential PC; target-match masks suppress false target mispredicts |
| **Configuration** | static per build | BPU enables (`BPRED_EN`, `BP_DYNAMIC`, `BP_BTB`, `BP_RAS_EN`, `BP_IBTB`, `BP_RVIUN`, `BP_RVCLO`), table sizes, RAS depth, queue depth | Every valid matrix configuration builds and passes; all-off (baseline) configuration behaves as the baseline core |
| **Reset** | input | active-low reset | Predictor state and outputs are clean and X-free after reset; no stale state is used before initialization |

### 2.4 Prediction and recovery rules (behavioural summary)

1. BHT entry untrained → BTFN direction; entry trained → counter MSB. BHT warm start and
   saturation are part of the training contract (rule 8).
2. BTB hit requires a valid entry and tag match at the fetch word index; entry fields are
   `valid`, `tag`, `target`, `safe`, `is_cond`, `rvclo`, `bht_index`.
3. Early steer only when: BTB hit; transfer belongs to a steerable class; class gate satisfied
   (**contract change approved 2026-12-22, applied `7c15546`:** `safe` and `rvc_low` only when `~entered_high`; `straddle`: delayed arm/apply; D-01/OI-11 **Fixed/Closed verified**; pre-fix baseline `bpd@8b25359` violated it for `entered_high=1` under I-side wait, §5.1 отчёта**); direction gate satisfied
   (jumps always; conditional only when the fetch-side BHT read is valid and predicts taken);
   fetch handshake complete; no architectural redirect in the same cycle.
4. Late prediction at head: taken → redirect to BTFN target (direct), RAS top (return) or IBTB
   target (non-return indirect) unless the word was already steered; not taken → no redirect,
   except a steered word → redirect to sequential. Head source priority: RAS > IBTB > BTFN/BHT.
5. Steer commit: a steered word whose head prediction is taken does not flush. Steer misfetch:
   a steered word whose head prediction is not taken flushes to sequential. For rvc_low/straddle
   commits the co-resident fall-through halfword is skipped (`+2` / `+3`) and the target-alignment
   flag is honored.
6. EXU mispredict: predicted direction differs from actual, or actual taken with wrong target;
   correct-target matches for RAS/BTB/IBTB suppress a false target mispredict. Redirect to actual
   target or sequential. **SMC + `fence.i` (contract change approved 2026-12-22, applied
   `7781aa6`; D-02/OI-13 Fixed/Closed verified):** `fence.i` invalidates all BTB valid bits
   (`btb_flush_i` from EXU→IFU `exu2ifu_fencei`), with priority over a same-cycle training write;
   I-BTB and RAS are not flushed by `fence.i`; SMC without `fence.i` is outside the contract.
   EXU does not compare corrupt/non-SMC direct-BTB targets (FV-016 limitation remains open, M4).
7. RVC: sequential PC advances by 2 for compressed and 4 for 32-bit instructions; compressed and
   RVI transfers are predicted; 2-byte aligned targets are accepted; straddle (`pc[1]=1`) and
   entered-high cases are handled by the steer classes and BTFN.
8. RAS: depth-4 shift-register LIFO; push on call (destination `x1`/`x5`, including `jalr` and
   compressed calls), pop on return (`jalr x0, x1/x5`, `c.jr x1/x5`); top is the predicted
   return target. Policy of the committed implementation (confirmed for this release): push on a
   full stack shifts entries and drops the oldest bottom entry (top is always the newest);
   pop on an empty stack shifts zeros and makes the top invalid; simultaneous push+pop replaces
   the top (`valid=1`, new return address); the flush input clears the whole stack but is tied
   off in integration (`ras_flush = 0`).
   **Wrong-path pushes/pops are not rolled back**: accepted limitation for this release (no RTL
   change). Verification proves architectural correctness under arbitrary wrong-path/redirect
   scenarios and characterizes the return-prediction quality impact; a flush/restore mechanism on
   EXU redirect is a candidate for a future release (`OI-09`). An RAS desync after wrong-path
   activity is not a blocker unless it causes an architectural mismatch.
9. IBTB: 64-entry directly-mapped tagged last-target cache for non-return indirect transfers,
   halfword-granular index/tag; consulted at the head only for non-return indirect transfers;
   returns use the RAS with higher priority; trained at retire with the resolved target of each
   retired indirect jump; a wrong IBTB target is recovered by the EXU redirect.
10. **Training contract:**
    (i) **BHT warm start** — first resolved outcome of an untrained entry writes the weak state
    matching the outcome (taken → `10`, not-taken → `01`), sets valid (sticky); subsequent
    outcomes increment/decrement by one and saturate at `11`/`00` (no wrap);
    (ii) **BTB training scope** — BTB is allocated/updated at retire only for an actually taken
    direct transfer (conditional taken, `jal`, `c.jal`, `c.j`), with the resolved target and
    `safe`/`is_cond`/`rvclo`/`bht_index` fields; no write for not-taken, returns or indirect
    transfers;
    (iii) **no invalidation on not-taken** — an existing BTB entry is kept valid and unchanged
    when the branch resolves not-taken;
    (iv) **target-match mask of mispredict** — a mispredict is raised when direction differs
    from the prediction, or the transfer is actually taken and the actual target differs from
    the predicted target; if the predicted target (RAS/BTB/IBTB) equals the actual target, no
    target mispredict/redirect is raised.

### 2.5 Configuration parameters

Parameters and defaults are those of the committed `bpd` header (`scr1/src/includes/scr1_arch_description.svh`
at `8b25359`).

| Define / parameter | Default | Meaning | Dependencies | Verifiable values |
|---|---|---|---|---|
| `SCR1_BPRED_EN` | defined | Base static predictor (BTFN) and late redirect | — | on / off |
| `SCR1_BP_DYNAMIC` | defined | Dynamic BHT direction | requires `SCR1_BPRED_EN` | on / off |
| `SCR1_BP_BHT_SIZE` | 1024 | BHT entries (index width `$clog2(size)`) | — | 16, 128, 1024, 4096 |
| `SCR1_BP_GSHARE` | **commented out** | Optional global-history index mixing (`SCR1_BP_GHR_W` = 2 parameter exists) | — | **excluded from this release** |
| `SCR1_BP_RAS_EN` / `SCR1_RAS_DEPTH` | defined / 4 | RAS enable and depth | requires `SCR1_BPRED_EN` | 2, 4, 8 |
| `SCR1_BP_BTB` / `SCR1_BP_BTB_SIZE` | defined / 256 | Early BTB and size | requires `SCR1_BPRED_EN` | 16, 64, 256 |
| `SCR1_BP_IBTB` / `SCR1_BP_IBTB_SIZE` | defined / 64 | Indirect last-target cache and size (halfword-granular index/tag) | requires `SCR1_BP_BTB` (RAS recommended for return priority) | 16, 64 |
| `SCR1_BP_RVIUN` | defined | RVI-unaligned (straddle) predecode early steer | requires `SCR1_BP_BTB` | on / off |
| `SCR1_BP_RVCLO` | defined | RVC-low predecode early steer | requires `SCR1_BP_BTB` | on / off |
| `SCR1_IFU_QUEUE_SIZE_WORD` | **4** | IFU fetch queue depth in words | — | 2, 4 |

*Supported parameterization: any valid combination of the seven enable switches (37 valid combinations including the all-off baseline, see §9) and table sizes within the listed ranges.* gshare is not part of this release. The configuration matrix and its enumeration are in §9.

### 2.6 Reset and initialization

After reset: BHT valid bits clear, BTB valid bits clear, RAS valid entries clear; outputs are
known (no X/Z in 4-state simulation) and no prediction is issued until the pipeline issues a
valid fetch. Reset during operation must return the predictor to the same clean state.

### 2.7 Predictor-visible pipeline timing (for reference)

Fetch → queue → head prediction/redirect → decode/execute → resolve/train/redirect. The exact
cycle of each interface is defined by the pipeline RTL; the verification environment models the
pipeline latency and backpressure at the block-level boundary (§3.3) and uses the real core at
the integration level.

### 2.8 Assumptions, constraints and known limitations

| ID | Item | Handling |
|---|---|---|
| A-01 | In-order single-issue SCR1 pipeline; predictor is a hint with no rollback logic; only the RAS is updated speculatively in the front-end | Scope; wrong-path RAS/BHT behaviour is a first-class testpoint (`BPU-TP-036`, `BPU-RISK-05`) |
| A-02 | `SCR1_NO_DEC_STAGE` configuration is incompatible with the predictor (F18); platform limitation, not a target | Excluded from the configuration matrix; recorded as `OI-02` |
| A-03 | IRQ generation in the test environment | **Update (C31 integrated, OI-03 closed P2; baseline `0b76537`/`71a681a` 83/101; C31F follow-up integrated/verified with documented limitations; 69/87 in `171a073` historical):** baseline env generates SIM soft/ext IRQ (`0xF0000200`/`0xF0000100`) and timer `mtimecmp` pending; ISS models `mip`/IRQ entry (ext>soft>timer), vectored/direct `mtvec`, IPIC 16 lines, `mtime`, WFI, reset-pending; 3 C31 + 5 C31F tests `bpu_irq_{soft,ext,timer,vectored,timer_mtime,ipic,wfi,reset_pending}`; synchronous exceptions in scope; COVLINE adds TDU/trigger + error-injection model (IMEM/DMEM_ERR default off). **Limitations:** NMI absent in SCR1 (non-feature); debug entry/exit with pending IRQ unreachable in TB (no JTAG/DM driver, `tck=0`); store→IRQ at `MIE=1` timing-dependent (tests use `MIE=0`→`csrsi`); owner acceptance remains |
| A-04 | BTB/IBTB data fields (tag/target) are not reset; gated by valid bits; BHT/RAS valid bits are reset | X-check and reset testpoints cover this |
| A-05 | RAS has no flush input in integration (`ras_flush` tied 0); speculative push/pop is not rolled back. Accepted limitation for this release: verification proves architectural correctness under arbitrary wrong-path and characterizes the return-prediction; **checked 2026-12-25 (`proposals/RAS_CHECK.md`):** `fence.i` does not flush RAS, stale top is used as prediction, EXU compares `ras_hit` and corrects to architectural target (`ras_miss=2`, L2/core 0 mismatches, poison not executed); no RTL fix required for correctness; optional blanket flush tested (L2 63/63, total mispredict unchanged) — not adopted quality impact; a flush/restore mechanism on EXU redirect is a candidate for a future release (`OI-09`). **Owner 2026-12-21 required a RAS check on `fence.i`; checked 2026-12-25 (`proposals/RAS_CHECK.md`): no architectural error, stale RAS prediction corrected by EXU (`ras_hit`, `ras_miss=2`), no RTL change required, test proposal `bpu_ras_fencei`; optional blanket flush tested, not adopted.** RAS policy: push on full stack shifts entries and drops the oldest bottom entry; pop on empty shifts zeros and invalidates top; simultaneous push+pop replaces the top; flush clears the whole stack | Known limitation; RAS check completed 2026-12-25 (no architectural error; RTL unchanged); covered by `BPU-TP-036`, `BPU-RISK-05` |
| A-11 | `0b76537` (2026-12-25; RTL/TB/tests unchanged == `71a681a`/`bpd@7781aa6`): **COV2** (`6e5aba7`: `run_codecov.sh` default 139 L2 + 4 wait-state runs = **143/143 PASS**, codecov scope **97.36/97.21/94.00/83.56**; RTL 69.51/62.80/71.31/62.55; IFU 96.74/97.24/96.49/80.91; BPU toggle 85.54; EXU 83.04; **§5.3 targets proven unreachable in current scope — owner decision on target/waiver/exclusions needed**) and **BINS2** (`0b76537`: N-1 CG-04 `rvc×p1×rviun_straddle`, N-2 CG-06 `steer_misfetch×halfword` **structurally unreachable under contract**; SMC without `fence.i` outside contract removes barrier — diagnostics only in `proposals/bins2_diag/`, NOT baseline; N-2 rationale corrected; recommend reclassify N-1/N-2 remaining→waiver; if approved 138/115/86.04%, +N-3 139/114/86.15%). `71a681a` (2026-12-25): COVLINE+COVTOG integrated (6+8 tests; ISS/TB error-injection + TDU/trigger model + `+SB_FULL_TRAPS` default off; TB-only fix `scr1_memory_tb_ahb.sv`; RTL unchanged); earlier `171a073` had C31F + WTESTS integrated (C31F follow-up documented limitations: NMI absent non-feature, debug entry/exit unreachable in TB, MIE=1 store→IRQ timing; T-1 `bpu_smc_ibtb_other` closes 2 CG-13 bins — W-35/W-37 covered/removed; T-3 `bpu_ras_early_trained` integrated but `early×trained` unreachable — W-33 keep corrected rationale; T-4 `imem×yes` structurally unreachable — N-3 candidate; T-2 CG-07 config-scoped plan not implemented). FORMAL4 evidence (`proposals/FORMAL4.md`): default-size bounded PASS, fix A formally proven, variant B proposal (RTL unchanged); re-run in `71a681a` unchanged. Backend: FPGA core-cluster measured 2026-12-25 (`proposals/BACKEND.md`), not ASIC; ASIC sign-off open | Verification/design owner | 2026-12-25 |
| A-06 | Source of truth: **fixed-RTL baseline** `bpd@7c15546` (`1 defect early`) + `bpd@7781aa6` (`2 flush table`), merged by `b91cee9`, collateral `f9eeb05` (RTL == `bpd@7781aa6`); pre-fix baseline `bpd@8b25359` is historical; verification runs on a clean checkout and records tree/commit hash | Baseline/tree hash recorded for every regression run; `BPU-RISK-11`; current HEAD `0b76537` (COV2+BINS2 on `71a681a`; RTL/TB/tests unchanged; clean regression 2026-12-25 on `71a681a` in `proposals/INT4.md` (83/101) carried unchanged; COV2 codecov **143/143** on `6e5aba7`; BINS2 diagnostics only in `proposals/bins2_diag/`); historical `f9eeb05` in `proposals/FIXINT.md` |
| A-07 | Simulator: **xsim 2023.2** is the target simulator; **owner 2026-12-21 interim code-coverage tool is xsim 2023.2 `--cc_type sbct`** (statement/branch/condition/toggle, `xcrg`); FSM/MC-DC tool later (deferred, not waiver). Verilator 5.055 is an auxiliary/open-source regression/coverage flow (provisional, 2-state); not the reference for SVA/SFC/code coverage | SVA/coverage constructs restricted to standard SystemVerilog where tool support differs; `BPU-RISK-08`; Verilator codecov **143/143** (139 default + 4 wait-state; COV2; provisional): RTL **69.51/62.80/71.31/62.55**; BPU 95.45/95.24/92.86/85.54; IFU **96.74/97.24/96.49/80.91**; EXU 98.90/98.00/91.23/83.04; scope **97.36/97.21/94.00/83.56**; **§5.3 targets proven unreachable in current scope** (line/toggle in principle; branch/expr need debug/DM + TB warm reset; FSM 100% not measured; owner decision on target/waiver/exclusions needed); **xsim flow run 2026-12-25 on `71a681a`: 101/101, 890 s; SCOPE 96.87/96.90/96.00/32.16%; not rerun for COV_WAIT**; FSM/MC-DC deferred (not waiver) |
| A-08 | Coverage model (§5) is tool-independent. Where SFC/`covergroup` is supported, groups are realized natively; otherwise the same bins are collected as procedural bin counters/cover properties over the same definitions | Mapping documented in the coverage report; `BPU-RISK-16`, `OI-08` |
| A-09 | gshare (`SCR1_BP_GSHARE` present but commented out; `SCR1_BP_GHR_W` = 2) is disabled in this baseline and not verified in this release | Not in the configuration matrix |
| A-10 | Benchmark-based performance verification (CoreMark, Embench) is **out of scope** for this release (owner 2026-12-21: P06/P07/P09 out of scope); CoreMark is unsuitable for this design, Embench deferred. Performance gates use microbenchmarks and synthetic workloads (§8); claims in `bpd_docs/` are reference targets | `BPU-RISK-07`, `OI-01` |

### 2.9 Feature list (release baseline)

| ID | Feature | Prio | Source |
|---|---|---|---|
| BPU-F-001 | BTFN decodes RVI/RVC control transfers and computes target `PC+imm` | P1 | README, BTFN |
| BPU-F-002 | BTFN static direction fallback (backward taken, forward not taken) when BHT entry untrained | P1 | README, BTFN |
| BPU-F-003 | BHT: 1024 × {2-bit counter, valid}, index `PC[10:1]` (configurable) | P1 | README, BHT |
| BPU-F-004 | BHT warm start (first outcome → weak state matching the outcome), saturation, sticky valid | P1 | BHT spec |
| BPU-F-005 | BHT two read ports: head prediction and fetch-side gate at the BTB-stored index | P1 | README, BHT |
| BPU-F-006 | BHT training at retire with actual outcome and the carried fetch index; no training on traps/non-retired | P1 | README, EXU |
| BPU-F-007 | BTB: 256 directly-mapped entries with valid, tag, target, safe, is_cond, rvclo, bht_index | P1 | README, BTB |
| BPU-F-008 | BTB hit = valid & tag match at fetch word index | P1 | BTB spec |
| BPU-F-009 | BTB early fetch steer for the safe class under hit/class-gate/direction-gate/handshake/no-redirect; no flush; steered marker. **Contract change approved 2026-12-22 / applied `7c15546`:** `safe` and `rvc_low` steer only when `~entered_high` (A-037; D-01/OI-11 Fixed/Closed verified; pre-fix baseline `bpd@8b25359` violated this at high-half entry under I-side wait) | P1 | README, BTB |
| BPU-F-010 | BTB training: allocate/update on retired taken direct transfers only (cond/jal/c.jal/c.j); correct fields incl. safe/is_cond/rvclo/bht_index; no entry for returns/indirect/not-taken | P1 | README, EXU |
| BPU-F-011 | Head-of-queue prediction and late redirect with flush: BTFN target, BHT direction, RAS return target, IBTB indirect target; source priority RAS > IBTB > BTFN/BHT | P1 | README, IFU |
| BPU-F-012 | Steer commit (no flush) and steer misfetch (flush to sequential) at head | P1 | README, IFU/BTB |
| BPU-F-013 | RAS: depth-4 LIFO; push on call (x1/x5, jal/jalr/c.jal/c.jalr), pop on return (jalr/c.jr x1/x5) | P1 | README, RAS |
| BPU-F-014 | RAS predicted return target at head; nested calls/recursion; overflow/underflow policy | P1 | README, RAS |
| BPU-F-015 | RAS behaviour under wrong-path/redirected fetch and the absence of a flush input | P1 | README, RAS/IFU. **A-05/OI-09 accepted limitation** (`ras_flush=0`); **owner 2026-12-21: check RAS on `fence.i` — done 2026-12-25: architectural correctness verified, stale RAS mispredict corrected by EXU; test `bpu_ras_fencei` proposal; no RTL change; optional blanket flush not adopted (`proposals/RAS_CHECK.md`)** |
| BPU-F-016 | EXU resolution: actual direction/target; mispredict detection (direction, target, return, indirect); correct-target mask rules for RAS/BTB/IBTB | P1 | README, EXU |
| BPU-F-017 | EXU redirect priority over predictor redirect/steer in the same cycle | P1 | README, EXU |
| BPU-F-018 | Recovery: correct resume PC for taken/not-taken/RVC size; no architectural side effects; no duplicate/missing instruction | P1 | README, EXU |
| BPU-F-019 | Traps and exceptions: predictor does not disturb trap flow; no training from trapping instructions; redirect priority vs exception | P1 | ISA, README |
| BPU-F-020 | RVC and alignment: compressed transfers, halfword-aligned instr/targets, straddle across fetch word, entered-high, `safe` and `rvclo` class rules (gated by `~entered_high`; contract approved 2026-12-22) | P1 | README, ISA |
| BPU-F-021 | IFU integration: shadow PC, queue metadata, flush, entry at upper halfword, fetch queue depth 2/4, stall/backpressure | P1 | README, IFU |
| BPU-F-022 | Reset and initialization: clean state, X-free outputs, warm/cold reset during operation | P1 | design |
| BPU-F-023 | Configuration/enable matrix and parameterization: any valid combination of the seven enable switches, BHT/BTB/IBTB/RAS sizes, queue depth (2/4); gshare excluded | P1 | README, config |
| BPU-F-024 | Non-interference: predictor never changes architectural state; architectural equivalence with baseline core | P1 | ISA |
| BPU-F-025 | Performance: cycles, IPC, MPKI; reduction vs no-BPU; claims reproduced | P2 | bpd_docs |
| BPU-F-026 | Observability: optional profile/trace counters consistent with the architectural stream | P3 | design/tools. **B10 trace/replay Implemented/Verified (Integrated; baseline `71a681a`; carried from `171a073`):** core `+BP_TRACE` leaf-port trace + L1 `bp_trace_replay`, replay PASS 622 cycles (outputs 5927/0, scoreboard 8068/0, tables 1348/2604+2604/0), negative controls FAIL rc=1, L1 9/9, core **101/101 → 709/962**, X **90/90** — BPU-T-B10/TP-063. **TP-071/F-026 optional profile counters — out of scope (owner 2026-12-21).** |
| BPU-F-027 | IBTB: 64-entry directly-mapped tagged last-target cache for non-return indirect transfers (halfword-granular index/tag); head-side target prediction with RAS priority; trained at retire with resolved target; wrong-target recovery via EXU | P1 | IBTB spec |
| BPU-F-028 | RVIUN: predecode early steer for 32-bit transfers crossing a fetch-word boundary (straddle, `pc[1]=1`); delayed arm/apply redirect, target-alignment flag, commit skip of co-resident fall-through half (`+3`) | P1 | RVIUN spec |
| BPU-F-029 | RVCLO: predecode early steer for compressed transfers in the lower half of the fetch word (`pc[1]=0`), gated by the fetch-side entered-high alignment check; per-halfword steer marking, commit skip (`+2`), alignment | P1 | RVCLO spec |

**Feature status summary (fixed-RTL baseline `0b76537`, RTL/TB/tests unchanged == `71a681a`/`bpd@7781aa6`; clean regression 2026-12-25 carried from `71a681a` plus COV2+BINS2):** all P1 features are
implemented and verified on the fixed-RTL baseline (RTL unchanged; COVLINE+COVTOG integrated:
14 tests, 83 BPU tests / 101 core runs (71 plain + 30 special); L2 83/83, sweeps 498/498, core
101/101 → 709/962 unchanged, X 90/90; **COV2** codecov **143/143** (139 default + 4 wait-state),
scope **97.36/97.21/94.00/83.56**); D-01/OI-11 (safe/rvc_low steer gated by `~entered_high`;
A-037) and D-02/OI-13 (BTB flush on `fence.i`) are **Fixed/Closed (verified)**. **BINS2:** N-1
(N-1 `rvc×p1×rviun_straddle`) and N-2 (`steer_misfetch×halfword`) are structurally unreachable
under the contract; diagnostics in `proposals/bins2_diag/` are not baseline; recommend
reclassify N-1/N-2 remaining→waiver (not approved; conditional 138/115/86.04%; +N-3
139/114/86.15%). Open coverage/formal gaps remain for M2/M4/M6 (see §12, report
[`verification_report.md`](verification_report.md) §7): **§5.3 targets are proven unreachable
in current scope** (line ≥99 / toggle ≥90 in principle; branch ≥98 / expr ≥95 need debug/DM +
TB warm reset; FSM 100% not measured) — **owner decision on target/waiver/exclusions needed**;
C31 IRQ follow-up integrated/verified with documented limitations (owner acceptance remains),
RAS check completed 2026-12-25 and backend ASIC sign-off remains owner-required open work (FPGA
core-cluster measured 2026-12-25, `proposals/BACKEND.md`). COVLINE/COVTOG + COV2 closed IFU
line 450/branch 450/7 expr/4 toggle and earlier IFU/EXU error/trap/TDU/WFI line/branch/expr +
BPU/IFU/EXU toggle; functional coverage unchanged (0 closed/0 new bins); TB-only fix
`scr1_memory_tb_ahb.sv` (RTL/ISS unchanged). F-026: trace/replay verified; optional profile counters
(TP-071) out of scope.

---

## 3. Verification Strategy

### 3.1 Methodology

The verification is **coverage-driven** and combines five complementary methods. Each is chosen
for a specific defect class; no single method is assumed sufficient.

| Method | Target defect class | Reference / oracle | Level |
|---|---|---|---|
| Directed programs (assembly/C) | Known corner cases, RVC/alignment, reset, traps, architecture | ISA ISS and program self-check | Core (L2), block sequences (L1) |
| Constrained-random stimulus (block-level branch-site generator; core-level random programs) | Unknown combinations, aliasing, patterns, timing interactions | Predictor reference model (L1), ISA ISS (L2) | L1, L2 |
| Functional coverage closure | Missing scenarios; drives new constrained sequences | Coverage model (§5) | L1, L2, L5 |
| Assertions (SVA) | Interface protocol, priority, invariants, no-X, training legality | Spec rules (no reference model) | L1/L2 (bind) |
| Formal (FPV) | Exhaustive proofs on small control blocks (BHT/BTB/RAS/arbitration) | Temporal properties | L1 (block) |
| Performance benchmarking | Quality regression vs baseline and claims | No-BPU baseline, independent ISS/RVFI/BPU-off measurements (offline predictor model RM-02 dropped by user) | L5 |

**Verification levels**

| Level | Name | DUT | Environment | Primary check |
|---|---|---|---|---|
| **L1** | BPU leaf block (unit) | Leaf predictor blocks BHT, BTB, BTFN, RAS, IBTB and their interfaces | UVM unit environment (`tb/uvm/bp`), deterministic leaf driver, RM-01, end-of-test table compare, leaf SVA | Per-cycle leaf output equality with RM-01; table-content equality at end; assertions |
| **L2** | Core integration + predictor harness | Full core (IFU+IDU/EXU+BPU) with memory model; observation-only predictor harness on committed IFU/EXU (CO-01) | UVM core environment (`tb/uvm/core`), scripted lock-step flow (`sim/bpu_l2`) | Committed instruction stream + final memory vs independent ISS; per-cycle RM-01 predictor checks (training/RAS/head/steer/redirect); directed/random/ISA programs; benchmark runs |
| **L3** | Assertions | Core / BPU interfaces | SVA bound at interfaces and predictor blocks | Protocol/invariant properties, X checks (§6) |
| **L4** | Formal | BHT, BTB, RAS, steer/arbitration logic | SymbiYosys / SMT-based miter (`bpd_docs/formal`) | Exhaustive/bounded proofs (§7) |
| **L5** | Performance | Core with BPU on/off and configurations | Benchmark regression (`sim/tests/benchmarks`, Embench, CoreMark) | Cycles, IPC, MPKI, delta vs baseline (§8) |
| **L6** | Configuration & regression | All matrix configurations | Regression scripts, CI | Build, smoke, full suites per config (§9, §10) |

**Design baseline and tooling.**

- **Design baseline:** the committed state of branch `bpd` at commit `8b25359`. Every regression
  runs on a clean checkout of that commit and records the commit hash.
- **Simulator:** **xsim 2023.2** is the target simulator for UVM, SVA and coverage runs;
  Verilator 5.x may be used only as an auxiliary open-source regression flow.
- **Coverage:** the coverage model of §5 is tool-independent. Where SFC/`covergroup` is
  supported, groups are implemented natively; otherwise the same bins are collected as
  procedural bin counters/cover properties over the same definitions (§5.1, A-08).
- **Performance:** microbenchmarks and synthetic workloads; benchmark-based verification is out of
  scope for this release (§8).

**Verification flow (per RTL change):** static checks (lint/build) → smoke (L1+L2) → directed
(L1/L2) → block random (L1) → ISA/random lock-step (L2) → assertions (no failures) → nightly full
(including formal, coverage merge, microbenchmark performance). Failures are triaged and assigned (RTL defect,
reference-model defect, testbench defect, specification ambiguity); regression status is reported
against the tree hash.

### 3.2 Reference models and checkers

| ID | Reference / checker | Granularity | Independence statement | Stage |
|---|---|---|---|---|
| RM-01 | **SV predictor reference model** (`bp_ref_model`) | Cycle-level predictor outputs & state | Written from this plan/specification, not from RTL; no shared code with RTL | L1 |
| RM-02 | **Offline predictor model** (Python/C, `bpsim`-class) — **DROPPED by user scope decision (binding correction): not implemented / out of scope in this release** | — | Intended as an independent implementation for cross-checking RM-01 and validating accuracy claims; **RM-01↔RM-02 cross-check not performed / not applicable**; accuracy claims are not validated by an offline model | — |
| RM-03 | **Independent ISA model (ISS)** | Committed instruction stream (pc, next_pc, rd, wdata, trap) and memory | Written from RISC-V ISA; used at core level; DPI and stand-alone builds from one source | L2 |
| RM-04 | **No-BPU baseline build** | Same core with `SCR1_BPRED_EN` undefined | Reference for cycle/MPKI deltas and for "predictor changes nothing architecturally" | L5 |
| RM-05 | **Leaf-block table models** | BHT/BTB/RAS cycle behaviour | Independent behavioural model used by formal miters and by RM-01 | L4 |

**Checker self-validation** (required before sign-off, `BPU-RISK-01`): each reference model is
validated against known-answer tests and mutation runs (a wrong model must be caught).
**Scope change (binding user decision, `drop bpsim`):** RM-02 offline is dropped / out of scope;
the RM-01↔RM-02 cross-model comparison is **not performed and not claimed** (it is not applicable
without RM-02). RM-01/scoreboard sensitivity is instead demonstrated by `+BP_MODEL_MUTATE=<kind>`
negative controls (5 per-block kinds `bht`/`btb`/`ibtb`/`ras`/`btfn` + 4 table-compare kinds
`table_bht`/`table_btb`/`table_ibtb`/`table_ras`; default off; TP-064 Implemented/Verified),
together with the existing formal leaf/EXU/IFU model mutations, ISA comparator negative
controls and manual SVA RTL mutations. An unvalidated reference model is a blocker for claiming
coverage closure.

### 3.3 Verification environment architecture

#### 3.3.1 Block-level UVM environment (`tb/uvm/bp`, L1) — leaf predictor blocks

Per change order CO-01, L1 is a grey-box **leaf-block unit environment** for the five
committed predictor blocks. Integrated predictor logic (queue/steer/head/redirect) is
verified by the core predictor harness in §3.3.2; there is no standalone wrapper in the
baseline RTL.

```
tb_bp_top
  +-- committed leaf blocks: scr1_pipe_bht, scr1_pipe_btb, scr1_pipe_ibtb,
  |                           scr1_pipe_ras, scr1_pipe_bpred (BTFN)
  +-- bp_if (virtual interface: leaf stimulus and observed outputs; 32-bit index buses)
  +-- bp_state_if (flattened table snapshots for end-of-test compare)
  +-- uvm_test (bp_smoke; directed/random leaf tests per §4.3)
        +-- bp_env
              +-- bp_agent (active)
              |     +-- bp_sequencer  <-- bp_sequences (deterministic per-cycle leaf cycles)
              |     +-- bp_driver     (negedge stimulus; all inputs driven every cycle)
              |     +-- bp_monitor    (posedge+1 snapshot; 4-state outputs preserved)
              +-- bp_ref_model  (RM-01: BTFN/BHT/BTB/IBTB/RAS + control-transfer classify)
              +-- bp_scoreboard (per-cycle output compare + end-of-test table compare)
              +-- bp_coverage   (skeleton only; the 13-CG model is sampled by the core
              |                  predictor monitor in §3.3.2 per §5.1 / CO-01)
              +-- bp_assertions (leaf SVA BPU-A-001..011, A-019, A-031, A-032 + covers)
```

- **`bp_driver`**: deterministic per-cycle leaf stimulus applied on `negedge`; every input
  is driven explicitly (reset, query indices/PC, train pulses/fields, RAS controls, BTFN
  instruction). No pipeline-latency or wrong-path model is duplicated in L1: the real
  IFU/EXU in §3.3.2 provide fetch/queue/recovery timing (CO-01).
- **`bp_monitor`**: passive; samples inputs and 4-state outputs at `posedge+1` and publishes
  `bp_cycle`; the scoreboard (not the monitor) checks.
- **`bp_ref_model`**: RM-01 for the leaf structures: BTFN decode/target, BHT valid/2-bit
  counters/warm start, BTB tags/targets/safe/is_cond/rvclo/bht_index, IBTB last-target
  cache (halfword-granular), RAS policy, plus control-transfer classification; configured by
  `bp_cfg` sizes/depths. It is advanced with the exact stimulus applied to the DUT.
- **`bp_scoreboard`**: compares leaf outputs every cycle, then compares every configured
  table entry with the model in `check_phase`; strict 4-state compares with data fields
  gated by `valid`.
- **`bp_sequences`**: `bp_smoke` implemented (M1); leaf directed/random tests per §4.3 (M2).
- **`bp_cfg`**: sizes/depths of BHT/BTB/IBTB/RAS; enable-switch matrix is §9/M6.

#### 3.3.2 Core-level UVM environment (`tb/uvm/core`, L2)

```
tb_core_uvm_top
  +-- core + memory model
  +-- prog_if / prog_agent   : program image load (preload or driven through sequencer)
  +-- rip_if  / retire_agent : committed-instruction monitor (retire stream from the RTL trace interface)
  +-- core_scoreboard        : compare retire stream with ISS via DPI (per instruction)
  +-- core_coverage          : control-flow and microarchitectural event coverage
  +-- perf_monitor           : cycles, instret, branch/mispredict counters (implementation counters)
  +-- core_bind              : SVA at core/BPU interfaces
  +-- pred_if / bp_pred_monitor : observation-only predictor harness (CO-01): RM-01 advanced
  |                               from retire-derived training + head-decoded RAS; per-cycle
  |                               leaf-query, combined head, steer and redirect checks;
  |                               sampling point for CG-01..CG-07, CG-09, CG-11..CG-13
  +-- bp_core_assertions     : core SVA BPU-A-012..036 + covers
```

The L2 environment runs directed and random programs with a DPI-attached ISS. The plan adds
coverage groups of §5, assertions of §6, a root-cause decoder (mismatch → failing instruction +
predicted vs actual), and performance hooks. Under CO-01 it also hosts the **core predictor
harness**: `pred_if` observes the committed IFU/EXU without driving them, and `bp_pred_monitor`
advances RM-01 from independently derived training/RAS events and checks BTF/BHT/BTB/IBTB/RAS
queries, combined head prediction, steer request/outcome and redirect equations every cycle.
Real IFU/EXU behaviour supplies fetch/queue/recovery timing; architectural state is checked
separately against the ISS.

#### 3.3.3 Lock-step scripted flow (`sim/bpu_l2`, L2 fallback)

A non-UVM flow drives programs with the memory model, captures the RTL retire trace, runs the
standalone ISS on the same image and compares the streams. It is used for high-throughput
regression (hundreds of programs, seeds), the ISA pre-tests, wait-state sweeps, and 4-state
runs; it is independent of the UVM environment so that a UVM-specific issue cannot mask or
create a result.

### 3.4 Stimulus strategy

| Class | Description | How generated | Where |
|---|---|---|---|
| Directed (core) | One observable control-flow/architecture scenario per program (loops, patterns, calls, indirect targets, aliasing, RVC/straddle/entered-high, traps, print) | Hand-written assembly (`sim/tests/bpu`), fixed images | L2 |
| Random (core) | Self-terminating programs with random mix of taken/not-taken branches, forward jumps, RVC ops and calls; structural termination (only the bounded outer loop is a back-edge) | `sim/gen_bpu_random.py`, fixed seed list; new seeds per regression | L2 |
| ISA pre-tests | Standard RISC-V ISA tests (56, including `illegal`, `ma_addr`, `ma_fetch`, `mcsr`, `scall`, `sbreak`, `fence_i`, `csr`) | Prebuilt images | L2 |
| Block-level directed (leaf) | Leaf-leaf stimulus for loops, outcome patterns, call/return RAS policy, BTB/BHT/IBTB aliasing, reset/retrain | `bp_tests_pkg` (B02–B04/B07/B09) | L1 |
| Block-level random (leaf) | Seeded random leaf streams over all five blocks, reset injection, table compare | `bp_tests_pkg` B11/B12 | L1 |
| Integrated predictor directed | Real IFU/EXU programs for steer classes (safe/rvc_low/rvi_unaligned), commit/misfetch, wrong-path recovery, head priority, alias loops; checked by the core predictor harness + SVA | `sim/tests/bpu` programs in the CO-01 mapping (§4.3) | L2 predictor harness |
| Trace-driven replay | Real fetch/resolve traces captured from core simulation replayed into RM-01 and compared with DUT block outputs | Trace dump + replay sequence (B10, P2) | L1 | **Implemented/Verified (Integrated in baseline; `B10.md`, `proposals/B10INT.md`):** core `+BP_TRACE` capture входов/выходов leaf-портов + table dump; L1 `bp_trace_replay` сравнивает outputs с core DUT, DUT-vs-RM-01 scoreboard и таблицы DUT/RM-01 с core dump; replay PASS на 6 трассах, negative controls FAIL rc=1; full all-on CFG-01; +0 бинов; trace v1 ~1.7 KB/цикл; ограничения: full all-on only, X-санитизация/маскирование, mid/late reset не комбинировались, leaf-блоки/таблицы |
| Configuration sweep | Same programs across parameter values and enable combinations | Matrix §9 | L6 |
| Environment sweep | Data-memory and instruction-memory wait-state patterns (6 patterns × programs each), after TB `imem_hready` fix (`tb/uvm/core/scr1_memory_tb_ahb.sv`) | `run_l2_sweep.sh` | L2 |
| Negative | Illegal/misaligned/trap instructions, out-of-range/odd targets where architecturally reachable, malformed handshakes at block level | ISA tests, directed, assertion stimulus | L1/L2 |

### 3.5 Checking strategy

1. **Per-cycle prediction equivalence (L1)**: predicted taken/target/class, steer request, head
   redirect cause, training updates and table contents equal RM-01.
2. **Committed-stream equivalence (L2)**: every retired instruction (pc, next_pc, rd_addr,
   rd_wdata, trap) equals ISS; comparison window ends at the first trap in the reference (trap
   tail handled explicitly); zero mismatches over the whole suite.
3. **Program completion**: every test reaches SIM_EXIT in bounded time; watchdog enforced.
4. **End-of-test memory image (L2)**: memory contents compared with the ISS image.
5. **Assertions and formal**: protocol, priority, training legality, no-X, invariants (§6, §7).
6. **X-propagation**: 4-state simulation with predictor outputs, redirects, queue metadata and
   architectural retirement checked for X/Z; internal X that is gated before the boundary is
   classified as benign and recorded.
7. **Performance**: cycles/IPC/MPKI against baseline and claims; no regression beyond tolerance.
8. **Coverage closure**: bins, code coverage, assertion/formal coverage (§5).

### 3.6 Debug and triage

- **Logging**: every test prints a test-specific UVM/`+` log; failures include the first mismatch
  with item fields (DUT vs reference) and the failing PC; lock-step flow writes matched DUT/ref
  streams to files.
- **Waveforms**: optional (Verilator VCD/FST or xsim WLF) for triage only; not a regression
  method.
- **Error taxonomy**: `BPU_E_MODEL` (reference model), `BPU_E_DUT` (RTL), `BPU_E_TB`
  (testbench/config), `BPU_E_SPEC` (ambiguity), `BPU_E_TOOL` (simulator/toolchain).
- **Triage flow**: reproduce with seed/trace → classify → assign to owner → fix + regression +
  coverage check → close with a test that would have caught it (unless already covered).
- **Bug severity**: S1 architectural corruption/hang; S2 functional predictor error with
  architectural or large performance effect; S3 predictor quality/corner-case discrepancy with
  bounded effect; S4 cosmetic/documentation.

### 3.7 Verification IP / reusable components

| Component | Role | Status |
|---|---|---|
| `bp_if`, `bp_driver`, `bp_monitor`, `bp_agent` | L1 UVM leaf agent (deterministic per-cycle stimulus; CO-01) | Implemented (M1) |
| `bp_ref_model`, `bp_scoreboard` | L1 RM-01 + per-cycle and end-of-test table compare | Implemented (M1) |
| `bp_sequences` / `bp_tests_pkg` | L1 leaf directed/random tests (B01–B04, B07, B09, B11, B12) | Implemented (M2) |
| `pred_if`, `bp_pred_monitor` | Core predictor harness (observation-only; training/RAS/steer/redirect) | Implemented (M2, CO-01) |
| `bp_assertions`, `bp_core_assertions` | L1/core SVA BPU-A-001..037 + cover counters (A-037 added with D-01 fix, A-012 updated for `~entered_high` contract) | Implemented (M2; D-01/D-02 collateral `f9eeb05`) |
| `prog_if`, `rip_if`, `retire_agent` | L2 program driver (preload or `prog_if` with reset hold), retire monitor, `a0` gate | Implemented (M2) |
| `dpi_iss` / ISS | L2 architecture reference | Implemented full-trap CSR/trap extension (M3); legacy mode preserved for UVM |
| `sim/bpu_l2` scripts + `l2_compare.py` + `mem_compare.py` | L2 strict lock-step, trap-tail, memory-image compare | Implemented (M2/M3) |
| `gen_bpu_random.py` | Random program generator | Available |
| `run_l2_sweep.sh` | Data wait-state sweep (6 patterns × programs) | Implemented (M3) |
| `run_xsim_codecov.sh`, `xsim_codecov_report.py` | xsim 2023.2 code-coverage flow (`--cc_type sbct`, `xcrg` merge/report) | **Implemented/run 2026-12-25 on `71a681a`: 101/101 PASS, rc=0, 890 s; SCOPE 96.87/96.90/96.00/32.16%** (309/319, 250/258, 72/75, 17202/53488; fileavg 50.42; BPU 92.86/94.74/100/30.17; IFU 96.50/96.72/100/49.68; EXU 99.17/97.96/78.57/63.05; RTL 75.04/63.64/56.23/34.61; ALL 81.44/66.41/66.88/27.94); FSM/MC-DC not measured (tool later, deferred); targets §5.3 not met; remaining toggle/debug/HDU, IFU discard/q_full, RAS structural; historical `171a073`: 87/87 (701 s; SCOPE 94.36/91.86/94.67/6.99%); see `proposals/XSIM_COV.md`, `INT4.md` §5 |
| `run_xsim_full.sh` | xsim/full-regression wrapper | Pending (M6/M7); code-coverage flow = `run_xsim_codecov.sh` above |
| `run_perf.sh`, `perf_metrics.py` | M5 microbenchmarks P01–P05 + BPU-off P08 | Implemented (M5 in-scope, fixed-RTL numbers unchanged and confirmed via CFG-01 row in clean regression 2026-12-25 on `71a681a`: P01–P05 −20.67%, +stress −24.60%; CFG-01 cycles 696; `performance.md` §4); CG-10 41/136 default **101-run**, `-a`-equivalent 44/136 (712/962/86.2763/114 remaining/86.20%); P06/P07/P09 out-of-scope (owner 2026-12-21); historical pre-fix numbers `performance.md` §4a; historical `171a073` 87-run and `f9eeb05` 77/78-run: 41/136, `-a` 44/136 → 710/962/86.0599/86.17% |
| `run_cfg.sh`, `run_cfg_cg09.sh` | Config matrix 52 configs + CG-09 core UVM merge | Implemented (M6): **fixed-RTL clean regression 2026-12-25 on `71a681a`: 52/52 configs PASS on the current 83-test set**, `failures=0`, `micro_bad=0`, `repeat_match=yes`, **273 s**; CFG-01/02/09/12 **83/83**, CFG-13 **44/44** (2 new RVC-dependent tests excluded), CFG-15 37×6/6; CG-09 **13/13 PASS, config-matrix merged 31/34** (3 structural proposed waivers). Historical: `171a073` 69-test set (52/52, 69/69, 37/37, 290 s), 62-test `f9eeb05` (52/52, 62/62, 30/30, 206 s), C31-baseline 58/72 (52/52, 58/58, 28/28, 208 s), 53-test `0d7c20a` |
| `run_codecov.sh`, `codecov_report.py` | Verilator code coverage (line/branch/expr/toggle), provisional | Implemented (M6): **COV2 (`6e5aba7`) — fixed-RTL 2026-12-25 (`0b76537`): 143/143 L2** = 139 default (83 BPU + 56 ISA) + 4 wait-state runs (provisional): RTL **69.51/62.80/71.31/62.55**; BPU 95.45/95.24/92.86/**85.54**, IFU **96.74/97.24/96.49/80.91**, EXU 98.90/98.00/91.23/83.04, scope **97.36/97.21/94.00/83.56**; `uncovered` sha `41e33a26…`, toggle sha `19a06684…`; closed IFU line 450, branch 450 `else`, 7 expr, 4 toggle (+ earlier COVLINE/COVTOG); remaining debug/HDU, structural `q_full`/`discard_cnt`/1243/1301/1053, toggle structural/open; **targets §5.3 not met and proven unreachable in current scope — owner decision on target/waiver/exclusions needed**; FSM/MC-DC not measured; waiver/exclusion list not approved. Historical `71a681a` 139/139 (pre-COV2; RTL 69.16/62.50/71.04/62.53; BPU toggle 85.54; IFU 95.65/96.55/94.44/80.75; EXU 98.90/98.00/91.23/83.04; scope 96.92/96.86/92.97/83.53; sha `41c543c7…`/`b3340fca…`); `171a073` 125/125. **Owner 2026-12-21: interim xsim 2023.2 `--cc_type sbct`** (run 2026-12-25 on `71a681a`: 101/101, 890 s; SCOPE 96.87/96.90/96.00/32.16%); FSM/MC-DC tool later (deferred, not waiver). Historical: `171a073` 125/125 (69 BPU), `f9eeb05` 118/118 (62 BPU), 114/114 (58 BPU, C31-baseline), 109/109 (53 BPU), 111/111 (`e08ca8d`) |
| `bpu_checker`, `bpu_cov` (white-box) | Diagnostic internal checker and coverage counters | Diagnostic only, not gates |
| `bpu_coverage` / black-box scenario coverage | Core-level coverage of control-flow scenarios | Auxiliary diagnostics |
| Formal miters (`bpd_docs/formal`) | L4 FPV (BHT/BTB/RAS/IBTB/arbiter/IFU/EXU) | Partial M4; re-run 2026-12-25 on `f9eeb05`: leaf 59 covers, mut 4/4; EXU BMC d4/d5 covers 32/32, mut 7/7; IFU BMC d8 covers 17/17 depth 10, mut 2/2; FV-001..006/013 unbounded small configs; FV-012 leaf + bounded IFU/EXU reset; IFU FV-007/008/009/011/014 bounded d6..10; **FV-016 coherent learning + limitation (not closed)**; **owner 2026-12-21 requires stronger** (default sizes, remove FV-016 limitation, 4-state); GSHARE/FV-014 unbounded/assumptions open — `formal/REPORT.md` |
| SVA bind (`bp_bind`, `core_bind`) | L3 assertions | Implemented: `bp_assertions.sv`, `bp_core_assertions.sv` (M2) |
| `bp_cov_pkg` + `run_cov.sh` | Full 13-CG coverage model and xcrg merge | Implemented (model + merge); closure/waivers pending M2/M6 |
| `run_isa.sh`, `build_isa_tests.sh` | 56 ISA pretests (full-trap lock-step + memory) | Implemented (M3): **56/56 PASS** (fixed-RTL clean regression 2026-12-25; 14 592 instr, 68 trap, 56/56 memory; historical C31-baseline build `89154fe`/`6382ef0`, 31 s) |

---

## 4. Test Plan

### 4.1 Test categories

| Category | Purpose | Content |
|---|---|---|
| **Basic sanity (smoke)** | Fast confidence after a change | Reset/idle test; one loop program; one call/return program; one random program; `hello` |
| **Intentional (functional)** | Normal operation and data paths | All control-transfer classes, direction/target predictions, training, RVC/alignment, queue/stall |
| **Corner** | Boundary and interaction cases | Straddle, entered-high, steer commit/misfetch, redirect priority, queue full, aliasing, deep nesting, back-to-back branches |
| **Negative** | ISA/trap and protocol-violation handling | Illegal/misaligned/mcsr/`ecall`/`sbreak`, malformed block-level handshakes |
| **Stress** | Long random and adversarial streams | Long random programs (≥1M instructions), long loops/counter saturation, multi-seed block random, wait-state sweep |
| **Performance** | Quality against baseline | Microbenchmarks, CoreMark, Embench-IoT, MPKI/IPC/cycles |
| **Reset / X** | Initialization and unknown propagation | Cold/warm reset mid-run, 4-state runs |
| **Formal** | Exhaustive/bounded proofs | BHT/BTB/RAS/arbiter/queue invariants |

### 4.2 Testpoints

Each testpoint is an observable scenario that must be demonstrated by at least one passing test
and at least one hit coverage bin. Method follows from the listed test and §4.3 (directed, block random, core random, or performance).

| TP | Prio | Feature | Scenario (observable) | Tests | CG |
|---|---|---|---|---|---|
| BPU-TP-001 | P1 | F-001 | BTFN classifies RVI control transfers (cond/jal/jalr) and computes `PC+imm` | T-B02, T-C01..C12 | CG-01/02/03 |
| BPU-TP-002 | P1 | F-001 | BTFN classifies RVC transfers (c.beqz/c.bnez/c.jal/c.j/c.jr/c.jalr) and computes target | T-B06, T-C02..C05, T-C10 | CG-01/02/03 |
| BPU-TP-003 | P1 | F-002 | Untrained conditional branch: forward predicts NT, backward predicts T | T-B02, T-C01, T-C08 | CG-02/03 |
| BPU-TP-004 | P1 | F-003 | Untrained BHT entry falls back to BTFN direction | T-B02, T-B11, T-C01 | CG-02/03 |
| BPU-TP-005 | P1 | F-003 | Trained BHT entry predicts counter MSB | T-B03, T-B11, T-C08 | CG-03 |
| BPU-TP-006 | P1 | F-004 | Warm start: first outcome writes weak state matching outcome | T-B03, T-C08 | CG-03 |
| BPU-TP-007 | P1 | F-004 | Saturation at 11/00; valid sticky; no wrap | T-B03, T-B12, T-P01 | CG-03 |
| BPU-TP-008 | P1 | F-005 | Two read ports: head read at head PC, fetch-side read at stored BTB index | T-B05, T-B11 | CG-01/04 |
| BPU-TP-009 | P1 | F-011 | Head conditional predicted taken -> redirect to computed target | T-B02, T-B05, T-C01 | CG-02 |
| BPU-TP-010 | P1 | F-011 | Head conditional predicted not taken -> fall through, no redirect | T-B02, T-B03 | CG-02 |
| BPU-TP-011 | P1 | F-014 | Head `ret` predicted taken -> redirect to RAS top | T-B04, T-C06, T-C10 | CG-02/05 |
| BPU-TP-012 | P1 | F-011 | Head prediction source priority (RAS for returns, BHT over BTFN) | T-B04, T-B11 | CG-02 |
| BPU-TP-013 | P1 | F-007/F-008 | BTB hit on trained word: valid + tag match, target returned | T-B05, T-B07, T-C09 | CG-01 |
| BPU-TP-014 | P1 | F-008 | BTB miss: no steer, sequential fetch | T-B05, T-C01 | CG-01/04 |
| BPU-TP-015 | P1 | F-008 | BTB tag mismatch at same index: no hit (aliasing) | T-B07, T-C09 | CG-07 |
| BPU-TP-016 | P1 | F-007/F-008 | BTB class/safe/bht_index fields returned correctly for hit | T-B05, T-B07 | CG-01/03 |
| BPU-TP-017 | P1 | F-009 | Steer issued: hit & safe & BHT gate taken & handshake & no redirect | T-B05, T-C09 | CG-01/04 |
| BPU-TP-018 | P1 | F-009 | Steer suppressed: conditional gate not taken / untrained | T-B05, T-B11 | CG-01/04 |
| BPU-TP-019 | P1 | F-009 | Steer suppressed: unsafe transfer (does not end on word boundary) | T-B06, T-B11 | CG-01/04 |
| BPU-TP-020 | P1 | F-009 | Steer issued for direct jumps on hit & safe (direction always taken) | T-B05, T-C01 | CG-01/04 |
| BPU-TP-021 | P1 | F-009/F-017 | Steer suppressed when EXU redirect in same cycle | T-B08, T-B11 | CG-06 |
| BPU-TP-022 | P1 | F-012 | Steer commit: steered branch predicted taken at head, no flush, commits once | T-B05, T-B08, T-C09 | CG-02/04 |
| BPU-TP-023 | P1 | F-012 | Steer misfetch: steered branch predicted not taken at head -> flush to sequential | T-B05, T-B08, T-B11 | CG-02/04/06 |
| BPU-TP-024 | P1 | F-010 | BTB training on taken direct transfers (cond taken, jal, c.jal, c.j) | T-B05, T-B11, T-C09 | CG-03 |
| BPU-TP-025 | P1 | F-010 | No BTB training for not-taken, return, indirect transfers | T-B04, T-B05, T-C07 | CG-03 |
| BPU-TP-026 | P1 | F-010 | BTB training writes correct target/safe/is_cond/bht_index | T-B05, T-B07, T-C09 | CG-03/09 |
| BPU-TP-027 | P1 | F-010/F-023 | BTB aliasing: two branches alternate on same index with different tags; correct hit/miss | T-B07, T-C09 | CG-07 |
| BPU-TP-028 | P2 | F-010/F-020 | BTB `safe` computation correct for RVC/RVI alignment combinations | T-B06, T-B07, T-C02..C05 | CG-04 |
| BPU-TP-029 | P1 | F-013 | RAS push on calls: jal/jalr with x1/x5, c.jal, c.jalr | T-B04, T-C06, T-C10 | CG-05 |
| BPU-TP-030 | P1 | F-013 | RAS pop on returns: jalr x0,x1/x5 and c.jr x1/x5 | T-B04, T-C06, T-C10 | CG-05 |
| BPU-TP-031 | P1 | F-014 | RAS top used as predicted return target at head | T-B04, T-C06, T-C12 | CG-02/05 |
| BPU-TP-032 | P1 | F-013/F-014 | Nested calls/returns up to depth 4 | T-B04, T-C06 | CG-05 |
| BPU-TP-033 | P1 | F-013 | RAS overflow policy (push at depth 4) equals spec | T-B04, T-B11, T-C12 | CG-05 |
| BPU-TP-034 | P1 | F-013 | RAS underflow policy (pop when empty) equals spec | T-B04, T-C06 | CG-05 |
| BPU-TP-035 | P2 | F-014 | Recursion and multiple call sites: different return addresses handled | T-B04, T-C06, T-C10 | CG-05 |
| BPU-TP-036 | P1 | F-015 | RAS behavior under wrong-path fetch/flush and post-recovery consistency | T-B08, T-B11, T-C06 | CG-05/06 |
| BPU-TP-037 | P2 | F-013/F-020 | RAS with compressed calls/returns | T-B04, T-B06, T-C10 | CG-05 |
| BPU-TP-038 | P1 | F-006 | BHT update at retire with actual outcome and carried index (incl. RVC/alias) | T-B03, T-B11, T-C08 | CG-03 |
| BPU-TP-039 | P1 | F-006 | No BHT/BTB update on traps, non-retired or wrong-path instructions | T-B11, T-C26, T-C30 | CG-03/12 |
| BPU-TP-040 | P1 | F-016 | Mispredict detection: direction mismatch (pred T/actual NT and pred NT/actual T) | T-B11, T-C01, T-C14..25 | CG-03/06 |
| BPU-TP-041 | P1 | F-016 | Mispredict detection: target mismatch (BTB/BTFN/RAS wrong target) | T-B08, T-B11, T-C09, T-C12 | CG-03/06 |
| BPU-TP-042 | P1 | F-016 | Correct-target mask: when actual target equals prediction no target mispredict | T-B04, T-B11, T-C06 | CG-03 |
| BPU-TP-043 | P1 | F-016/F-018 | Redirect target: taken -> actual target; not-taken -> sequential; RVC +2/+4 | T-B11, T-C02..C05 | CG-06 |
| BPU-TP-044 | P1 | F-017 | EXU redirect priority over predictor redirect/steer in same cycle | T-B08, T-B11, T-C14..25 | CG-06 |
| BPU-TP-045 | P1 | F-018 | No duplicate/missing instruction after redirect; shadow PC remains consistent | T-B08, T-C11, T-C14..25 | CG-06 |
| BPU-TP-046 | P1 | F-018/F-021 | Redirect during stall/queue-full; fetch backpressure handled | T-B08, T-C27, T-C28 | CG-06/08 |
| BPU-TP-047 | P1 | F-020 | RVC branch at low (pc[1]=0) and high (pc[1]=1) halfword | T-B06, T-C02, T-C04, T-C05 | CG-01/08 |
| BPU-TP-048 | P1 | F-020 | 32-bit transfer straddling fetch-word boundary (pc[1]=1) | T-B06, T-C03 | CG-01/08 |
| BPU-TP-049 | P1 | F-020/F-021 | Entered-high: fetch word entered at upper halfword after redirect | T-B06, T-C05 | CG-08 |
| BPU-TP-050 | P1 | F-020 | Target alignment 2 vs 4 bytes accepted for control transfers | T-B06, T-C04, T-C05 | CG-01/02 |
| BPU-TP-051 | P1 | F-021 | IFU queue depth 2 and 4: occupancy, full, flush | T-B06, T-B08, T-C27, T-C28 | CG-08 |
| BPU-TP-052 | P1 | F-021 | Fetch stall (memory wait) during prediction/steer/redirect | T-C27, T-B12, T-C28 | CG-08 |
| BPU-TP-053 | P1 | F-022 | Reset: POR and mid-operation; clean state; X-free; no stale state | T-B01, T-B09, T-C29 | CG-11 |
| BPU-TP-054 | P1 | F-019 | Traps/exceptions: ecall/ebreak/illegal/misaligned/fence; epc/cause; no training | T-C26, T-C30 | CG-12 |
| BPU-TP-055 | P1 | F-023 | Config: BPU off == baseline; BTFN-only; BHT-only; BTB-only; RAS-only; full | T-B11, T-P09, matrix runs | CG-09 |
| BPU-TP-056 | P1 | F-023 | Parameter values: BHT 16/128/1024/4096, BTB 16/64/256, RAS 2/4/8, queue 2/4 | T-P09, matrix runs | CG-09 |
| BPU-TP-057 | P1 | F-022 | X-propagation: no X on predictor outputs after reset/valid; gated internal X benign | T-C29, T-B01, T-B09 | CG-11 |
| BPU-TP-058 | P2 | F-025 | Performance: cycles/IPC/MPKI on microbenchmarks; no regression | T-P01..P05, T-P08 | CG-10 |
| BPU-TP-059 | P2 | F-025 | Performance: CoreMark/Embench cycles delta; claims reproduced | T-P06, T-P07, T-P08 | CG-10 |
| BPU-TP-060 | P3 | F-025 | Config sweep sweet spot (BHT 128, BTB 64, RAS 4, gshare off) | T-P09 | CG-09/10 |
| BPU-TP-061 | P1 | F-001..F-024 | Predictor equals reference model for arbitrary block stimulus (per cycle) | T-B11, T-B12 | CG-01..07 |
| BPU-TP-062 | P1 | F-003..F-014 | Final BHT/BTB/RAS contents equal reference model at end of block test | T-B02..B08 | CG-03/05/07 |
| BPU-TP-063 | P2 | F-026 | Trace-driven replay of real pipeline traces matches model logs | T-B10 | CG-01..08 | **Implemented / Verified (Integrated; baseline `71a681a`, clean regression 2026-12-25; carried from `171a073`):** `bp_trace_replay` PASS 622 cycles (`bpu_callret_kinds`: outputs 5927/0, scoreboard 8068/0, tables 1348 entries/2604+2604/0; capture PASS); negative control `+BP_TRACE_MUTATE=output` FAIL rc=1 (`out_err=1`); L1 **9/9**, core **101/101** → 709/962/86.1011/136/117/85.84%, X **90/90** (+L1 130/0); `proposals/INT4.md`; history `INT3.md`, `proposals/FIXINT.md`, `B10.md`, `proposals/B10INT.md` |
| BPU-TP-064 | P1 | — | Reference-model sensitivity: injected model mutations are caught by scoreboard | model validation | — | **Implemented / Verified (TP-064; RM-01 mutation controls):** L1 scoreboard `+BP_MODEL_MUTATE=<kind>` (negative-control only; default off, absent/`none` = PASS) injects one fault into RM-01 or its expected-table copy. Per-block kinds: `bht`→`bp_loop_directed` 20 mismatches (also pattern 68, random 23); `btb`→loop 2 / alias 8; `ibtb`→alias 4; `ras`→callret 21 (also random 287); `btfn`→loop 4 / pattern 2; all rc=1, `UVM_ERROR>0`, `model_fault_hits>0`. Table-compare kinds (`table_bht`/`table_btb`/`table_ibtb`/`table_ras`): per-cycle outputs unchanged; end-of-test compare catches 1 mismatch each (e.g. `table_bht`→loop `BHT state sat[64] dut=00 exp=01`; `table_ras`→random `RAS state ra[0] dut=00000fbc exp=00000fb8`). Independence: mutation of an unexercised block passes (`bht`/`btb`/`btfn` on callret; `ibtb`/`ras` on loop); `+BP_MODEL_MUTATE=none`/absent = 0 mismatches. Existing evidence: formal leaf 4/4, EXU 7/7, IFU 2/2 mutations, ISA comparator 12 negative controls, SVA 3 manual RTL mutations. **RM-02 offline (`bpsim`) dropped by user — out of scope; RM-01↔RM-02 cross-model not performed / not applicable.** L1 baseline 9/9 PASS, core representative 3/3 PASS (same cycles/checks/bins), +0 bins, RTL unchanged; `proposals/MUT.md` (durable); historical validation patch `/home/toast/pvo_mut/mut.patch`. |
| BPU-TP-065 | P2 | F-012/F-020 | Back-to-back branches/consecutive words; two transfers in same fetch word | T-B05, T-B06 | CG-07/08 |
| BPU-TP-066 | P2 | F-009/F-012 | Branch immediately after redirect; redirect to a branch | T-B08, T-B11 | CG-06/08 |
| BPU-TP-067 | P1 | F-017 | Simultaneous steer + predictor redirect + EXU redirect priority | T-B08, T-B11 | CG-06 |
| BPU-TP-068 | P2 | F-004/F-006 | Long loops / counter saturation over many iterations | T-B12, T-P01 | CG-03 |
| BPU-TP-069 | P1 | F-023 | Aliasing stress under long random (BHT index and BTB index/tag collisions) | T-B07, T-B12, T-C09 | CG-07 |
| BPU-TP-070 | P2 | F-019/F-021 | Negative/illegal encodings and malformed block-level handshakes | T-C26, T-B12 | CG-12 |
| BPU-TP-071 | P3 | F-026 | Performance counters monotonic and consistent with retired stream | T-P06/P07/P08 | CG-10 | **Out of scope (owner 2026-12-21)** — optional profile counters не реализованы; B10 trace/replay закрывает trace-часть F-026 (BPU-TP-063); не open-item, а scope note |
| BPU-TP-072 | P1 | F-021 | Data-memory wait-state sweep: architectural stream unchanged | T-C27 | CG-08 |
| BPU-TP-073 | P1 | F-027 | IBTB hit at head for non-return indirect jump returns cached target and predicts taken | T-B13, T-C07, T-C12 | CG-02/13 |
| BPU-TP-074 | P1 | F-027 | IBTB miss for non-return indirect: no IBTB redirect (fallback per spec) | T-B13, T-B11 | CG-13 |
| BPU-TP-075 | P1 | F-027 | IBTB tag mismatch / index alias: no false hit; halfword-granular index/tag correct | T-B13, T-C03, T-C12 | CG-13 |
| BPU-TP-076 | P1 | F-027 | IBTB trained at retire with resolved target of retired indirect jump; RAS priority over IBTB for returns | T-B13, T-C06, T-C12 | CG-05/13 |
| BPU-TP-077 | P1 | F-027/F-016 | Head source priority RAS > IBTB > BTFN/BHT; RAS/IBTB target match masks target mispredict; wrong IBTB target recovered | T-B13, T-B11, T-C12 | CG-02/03/13 |
| BPU-TP-078 | P1 | F-028 | RVIUN straddle (RVI at pc[1]=1): delayed arm/apply early steer, target-alignment flag, commit skip (+3), no steer on redirect/unsafe | T-B14, T-C03 | CG-01/04/08 |
| BPU-TP-079 | P1 | F-029 | RVCLO low-half RVC (pc[1]=0): steer gated by entered_high, per-halfword marking, commit skip (+2), alignment | T-B15, T-C02, T-C05 | CG-01/04/08 |
| BPU-TP-080 | P1 | F-009/F-028/F-029 | Steer-class matrix: class {safe, rvc_low, straddle, none} × outcome {commit, misfetch, abort}; BTB fields safe/is_cond/rvclo; no double steer/conflict | T-B16, T-B05, T-B06 | CG-01/02/04 |

### 4.3 Test list

**L1 — block-level UVM tests (`BPU-T-Bxx`)**

| ID | Test | Description / scenario | Features | Checker | Coverage | Prio |
|---|---|---|---|---|---|---|
| BPU-T-B01 | `bp_smoke` | reset, idle, one fetch query, clean outputs | F-022 | RM-01 | CG-11 | P1 |
| BPU-T-B02 | `bp_loop_directed` | loops: always-taken, NT exit, trip count 1..N, backward/forward | F-001/002/011 | RM-01 | CG-01/02/03 | P1 |
| BPU-T-B03 | `bp_pattern_directed` | outcome patterns: TT/TN/NT/NN, alternating, runs, saturation | F-003/004/006 | RM-01 | CG-03 | P1 |
| BPU-T-B04 | `bp_callret_directed` | calls/returns: x1/x5, jal/jalr/c.jal/c.jalr, nesting 1..6, recursion, unmatched ret | F-013/014 | RM-01 | CG-05 | P1 |
| BPU-T-B05 | `bp_btb_directed` | BTB hit/miss, tag mismatch, safe/unsafe, class, steer commit/misfetch | F-007..F-012 | RM-01 | CG-01/02/04 | P1 |
| BPU-T-B06 | `bp_rvc_directed` | compressed transfers, halfword PC, target alignment 2/4, straddle, entered-high | F-020 | RM-01 | CG-01/04/08 | P1 |
| BPU-T-B07 | `bp_alias_directed` | 2/3/4+ branches same BTB index or BHT index; tag conflicts; aliasing update effects | F-006/010/023 | RM-01 | CG-07 | P1 |
| BPU-T-B08 | `bp_wrongpath_directed` | mispredict then wrong-path fetch (pushes/pops/steers on wrong path) then recovery | F-014/015/018 | RM-01 | CG-06 | P1 |
| BPU-T-B09 | `bp_reset_directed` | reset mid-operation; state clean; outputs X-free | F-022 | RM-01 | CG-11 | P1 |
| BPU-T-B10 | `bp_trace_replay` | pipeline trace captured from core simulation replayed into predictor model and DUT; logs and table contents compared | F-026, DVCon-style | RM-01 (RM-02 dropped) | CG-01..08 | P2 | **Implemented / Verified — Integrated (baseline `71a681a`; clean regression 2026-12-25; `proposals/INT4.md`):** core `+BP_TRACE` + L1 `bp_trace_replay`; replay PASS 622 cycles (outputs 5927/0, scoreboard 8068/0, tables 1348/2604+2604/0), capture PASS, negative controls FAIL rc=1; L1 9/9, core 101/101 → 709/962, X 90/90 (+L1 130/0); historical integration `8544964`/`53720a1` (`proposals/B10INT.md`); TP-064 verified (RM-01 mutation controls); RM-02 (`bpsim`) dropped final; TP-071 out-of-scope; limitations: full all-on only, X-sanitization/masking, mid/late reset with trace not checked, leaf blocks/tables |
| BPU-T-B11 | `bp_random_test` | constrained-random branch-site streams, multiple seeds, parameterized latency/back-pressure | F-001..F-015 | RM-01 | all CG | P1 |
| BPU-T-B12 | `bp_stress_test` | long random (≥1M cycles), extreme alias, saturation, reset injection | all | RM-01 | all CG | P2 |
| BPU-T-B13 | `bp_ibtb_directed` | IBTB hit/miss, halfword index/tag, aliasing, training at retire, RAS priority, wrong-target recovery | F-027, F-016/017 | RM-01 | CG-05/13 | P1 |
| BPU-T-B14 | `bp_rviun_directed` | RVI straddle (pc[1]=1) early steer: delayed arm/apply, target alignment, commit/squash, no steer on redirect | F-028, F-020 | RM-01 | CG-01/04/08 | P1 |
| BPU-T-B15 | `bp_rvclo_directed` | RVC-low (pc[1]=0) early steer: entered_high gate, per-halfword flags, commit/squash, alignment | F-029, F-020 | RM-01 | CG-01/04/08 | P1 |
| BPU-T-B16 | `bp_steer_classes` | steer class × outcome matrix (safe/rvc_low/straddle/none), BTB fields (safe/is_cond/rvclo), no double steer/conflict | F-009, F-028, F-029 | RM-01 | CG-01/02/04 | P1 |

**CO-01 mapping for integrated predictor tests.** These IDs stay in the `BPU-T-Bxx` series but
are executed by the core predictor harness (§3.3.2) over the listed directed programs, with the
RM-01 checkers, core SVA and ISS lock-step; they are not re-implemented as leaf-block sequences:

| ID | Core predictor-harness runs (programs) | What the harness checks |
|---|---|---|
| BPU-T-B05 | `bpu_safe`, `bpu_btb_alias`, `bpu_entered_high`, `bpu_straddle` | BTB hit/miss/tag/safe/class fields, steer request, steer commit/misfetch |
| BPU-T-B06 | `bpu_rvclo`, `bpu_straddle`, `bpu_midword`, `bpu_entered_high`, `bpu_rvc_loop` | RVC/RVI transfer classes, halfword PCs/targets, straddle, entered-high |
| BPU-T-B08 | `bpu_btb_alias`, `bpu_straddle`, `bpu_rvclo`, `bpu_alias_loop`, `bpu_misfetch`, `bpu_rand*` (mispredict/recovery runs) | wrong-path fetch/recovery, no stale predictor training, architectural equality |
| BPU-T-B13 | leaf IBTB unit + `bpu_ibtb`, `bpu_indirect` (harness) | IBTB hit/miss, halfword index/tag, training, RAS priority/wrong-target recovery |
| BPU-T-B14 | `bpu_straddle` (harness) | RVI straddle arm/apply, target alignment, commit squash, no steer on redirect |
| BPU-T-B15 | `bpu_rvclo`, `bpu_entered_high` (harness) | RVC-low entered-high gate, steer marking, commit squash, alignment |
| BPU-T-B16 | `bpu_safe`, `bpu_rvclo`, `bpu_straddle`, `bpu_btb_alias`, `bpu_misfetch` (harness) + A-034..036 | steer class x outcome matrix, no double steer/conflict |

B01–B04, B07, B09–B12 remain L1 leaf tests (`bp/uvm/bp`); B10 (trace replay, P2) is implemented as an L1 replay test (`bp_trace_replay`; Integrated/Verified: core `+BP_TRACE` capture + L1 replay, full all-on, +0 bins, L1 9/9, core 72/72, X 64/64).
RM-01 replay of captured predictor events. The full L1/L2 status is tracked in the verification
report, not in this baseline.

**L2 — core-level tests (`BPU-T-Cxx`, `BPU-T-Pxx`)**

| ID | Test / program | Scenario | Features | Checker | Prio | Status |
|---|---|---|---|---|---|---|
| BPU-T-C01 | `bpu_safe.S` | loop with taken branch + NT exit | F-001/002/011/024 | ISS lock-step | P1 | Implemented (verified) |
| BPU-T-C02 | `bpu_rvclo.S` | compressed branch in low halfword | F-020/029 | ISS lock-step | P1 | Implemented (verified) |
| BPU-T-C03 | `bpu_straddle.S` | 32-bit transfer straddling fetch word | F-020/028 | ISS lock-step | P1 | Implemented (verified) |
| BPU-T-C04 | `bpu_midword.S` | target at halfword (mid-word) | F-020 | ISS lock-step | P1 | Implemented (verified) |
| BPU-T-C05 | `bpu_entered_high.S` | fetch word entered at upper halfword | F-020/021 | ISS lock-step | P1 | Implemented (verified) |
| BPU-T-C06 | `bpu_ras.S` | nested calls/returns | F-013/014 | ISS lock-step | P1 | Implemented (verified) |
| BPU-T-C07 | `bpu_ibtb.S` | indirect transfers changing target | F-016/027 | ISS lock-step | P1 | Implemented (verified) |
| BPU-T-C08 | `bpu_bht_weak.S` | weak-state outcome patterns (NT,NT,T; NT,T) | F-003/004/006 | ISS lock-step | P1 | Implemented (verified) |
| BPU-T-C09 | `bpu_btb_alias.S` | two taken branches, same index, different tag | F-007/008/010/023 | ISS lock-step | P1 | Implemented (verified) |
| BPU-T-C10 | `bpu_rvc_loop.S` | compressed call loop 4000 iterations | F-013/014/020 | ISS lock-step | P1 | Implemented (verified) |
| BPU-T-C11 | `bpu_stress.S` | ~300k-instruction branch-heavy workload | F-001..F-024 | ISS lock-step | P1 | Implemented (L2 verified; core UVM needs TEST_TIMEOUT_NS) |
| BPU-T-C12 | `bpu_indirect.S` | indirect jumps 2/4 targets, pointer calls from distinct sites, depth-5 calls | F-016/014 | ISS lock-step | P1 | Implemented (verified) |
| BPU-T-C13 | `bpu_print.S` | console output path | (environment) | PASS convention | P3 | Implemented (verified) |
| BPU-T-C14..C25 | `bpu_rand1..12.S` | 12 random self-terminating control-flow programs | all | ISS lock-step | P1 | Implemented (verified) |
| (extra) | `bpu_alias_loop.S`, `bpu_misfetch.S`, `bpu_trap.S`; 13 coverage-directed (`bpu_callret_kinds`, `bpu_alias_deep`, `bpu_trap_ebreak/illegal_*`, `bpu_trap_misalign_*`, `bpu_fencei`, `bpu_reset_trained/steered`) | runtime alias loop; A-016 steer-misfetch; trap/illegal/misaligned; RAS kinds/deep alias; mid-run reset | F-012/019/020/022 | ISS full-trap + SVA | P1 | Implemented (verified) |
| BPU-T-C26 | ISA pre-tests (56) | standard RISC-V ISA incl. traps/illegal/misaligned | F-019/024 | ISS lock-step | P1 | Implemented (56/56 verified) |
| BPU-T-C27 | wait-state sweep | 83 programs × 6 dmem + 83 × 6 imem patterns (full; previously 69×6, 62×6, 58×6, 53×6, 48×6) | F-021/024 | ISS lock-step | P1 | Implemented (fixed-RTL, clean regression 2026-12-25 on `71a681a`): **dmem 498/498** (6×83) + **imem 498/498** full 6×83 (all 83 tests pass all 6; `bpu_overlap_rvi` 6/6; D-01 fixed `7c15546`; TB-only fix `scr1_memory_tb_ahb.sv` for pipelined SIM_IRQ read under random ack — 10/10 isolated, clean sweeps after fix; all C31F/WTESTS/SMC/recovery/C31/COVLINE/COVTOG tests pass all 6); I-side TB `imem_hready` fix (`1d5d84d`); A-028 hold exercised; historical 414/414 (69-test `171a073`), 345/348 (D-01 open), 372/372 (62-test), 348/348 (58-test) — report §4.6.4, `proposals/INT4.md` §2 |
| BPU-T-C28 | UVM core env | directed/random programs through UVM env | all | ISS scoreboard | P1 | Implemented (fixed-RTL, clean regression 2026-12-25 on `71a681a`): **83 programs (71 directed + 12 random)** verified in core UVM/coverage (**101 runs**: 71 plain + 30 special) + L2 full-trap (**83/83**); includes 6 COVLINE + 8 COVTOG new tests, D-02 `bpu_smc_btb*` (3), recovery `bpu_steer_rvc_misfetch`, special `bpu_overlap_rvi_imemwait0`, C31 `bpu_irq_soft/ext/timer`, C31F 5 tests, T-1 `bpu_smc_ibtb_other`, T-3 `bpu_ras_early_trained` (+`_mid`); merged **709/962 = 73.70%**, Score **86.1011**, 136 proposed/117 remaining, adjusted **85.84%** (**functional unchanged**, 0 closed/0 new bins); `-a`-equivalent 712/962, 86.2763, CG-10 44/136, 114 remaining, 86.20%; historical `171a073` 87-run 709/962, 77-run 707/962, 72-run 707/962 |
| BPU-T-C29 | 4-state X run | programs in xsim (4-state), X monitor | F-022 | X monitor | P1 | Implemented (fixed-RTL, clean regression 2026-12-25 on `71a681a`; `/tmp/int4_logs/x4.log`, `/tmp/x4_int4/summary.txt`): L1 X-bench **130/0**; core all-on **90/90** (74 plain + 16 special; 5 new trap/error specials with `SB_FULL_TRAPS`/env; mid/late specials not in X4 default list), `xfail=0`, SVA failures 0, injection active; CFG-14 executed; formal 4-state (FV-012) open — [`x4_xcheck.md`](x4_xcheck.md) |
| BPU-T-C30 | trap/exception directed | branch+trap/ecall sequences, epc/cause, no training | F-019 | ISS lock-step | P1 | Implemented (bpu_trap + 56 ISA traps + ebreak/illegal/misaligned directed) |
| BPU-T-C31 | interrupt tests | timer/external interrupt during prediction | F-019 | ISS lock-step | P2 | **Implemented / Integrated / follow-up Integrated/Verified with documented limitations (baseline `71a681a`, carried from `171a073`):** `c31.patch` + `c31f.patch` applied; ISS IRQ + vectored `mtvec` + `mtime`/IPIC16 model; 3 C31 + 5 C31F tests (`bpu_irq_{soft,ext,timer,vectored,timer_mtime,ipic,wfi,reset_pending}`) in 83/101 set: L2 83/83, ISA 56/56, dmem/imem 498/498, core 101/101, X 90/90, CFG-13 44/44; A-03 update. **Documented limitations:** NMI absent in SCR1 (non-feature); debug entry/exit with pending IRQ unreachable in TB (no JTAG/DM, `tck=0`); store→IRQ at `MIE=1` timing-dependent (tests use `MIE=0`→`csrsi`); owner acceptance remains; historical 58/72 integration validation — report §5.1 |
| BPU-T-C32 | mid-run / late reset test | reset injected during active loop or after program completion | F-022 | ISS/PASS | P2 | Implemented hooks `+MID_RESET_AT_CYCLE/LEN` (`bpu_reset_early/trained/steered/midclean`) и **`+LATE_RESET_AT_END`** (`bpu_late_trained=bpu_fencei`, `bpu_late_steered=bpu_safe`); CG-11: `late`, `warm×late`, `late×trained`, `late×steered` закрыты; `late×clean` — proposed waiver (20/25 covered, 0 remaining) |
| BPU-T-P01 | `loops` benchmark | 3 nested loops | F-025 | cycles/MPKI | P2 | Implemented (M5, performance.md) |
| BPU-T-P02 | `pattern` benchmark | periodic outcomes | F-025 | cycles/MPKI | P2 | Implemented (M5, performance.md) |
| BPU-T-P03 | `callret`/`fib` benchmark | call/return-heavy | F-025 | cycles/MPKI | P2 | Implemented (M5, performance.md) |
| BPU-T-P04 | `sort` benchmark | data-dependent branches | F-025 | cycles/MPKI | P2 | Implemented (M5, performance.md) |
| BPU-T-P05 | `mix`/`lfsr` benchmark | mixed/noisy patterns | F-025 | cycles/MPKI | P2 | Implemented (M5, performance.md) |
| BPU-T-P06 | CoreMark | standard benchmark (CRC/iterations) | F-025 | cycles/MPKI | P2 | Out of scope (owner 2026-12-21; this release; A-10) |
| BPU-T-P07 | Embench-IoT (16) | standard benchmark suite | F-025 | cycles/MPKI | P2 | Out of scope / deferred (owner 2026-12-21) |
| BPU-T-P08 | BPU-off baseline | same benchmarks with `SCR1_BPRED_EN` undefined | F-023/025 | cycles/MPKI | P1 | Implemented (M5, build-local RTL copy) |
| BPU-T-P09 | config sweep | recommended/min/max sizes across benchmarks | F-023 | cycles | P3 | Partial: CFG-01/02/09/10/11/12 microbenchmark sweep in `config_matrix.md` (fixed RTL, 52/52; CFG-09 == CFG-01); full P09 out of scope/deferred (owner 2026-12-21) |

**L3/L4 — assertions and formal**

| ID | Task | Scope | Features | Prio |
|---|---|---|---|---|
| BPU-T-A01 | SVA suite execution | All assertions in §6 bound at block/core interfaces; 0 failures; cover properties hit | F-009..F-022 | P1 |
| BPU-T-FV01 | BHT miter | RTL BHT vs independent table model | F-003..F-006 | P1 |
| BPU-T-FV02 | BTB properties | Hit/tag/target/fields/update/aliasing | F-007/F-008/F-010 | P1 |
| BPU-T-FV03 | RAS properties | Push/pop/LIFO/overflow/underflow/top | F-013/F-014 | P1 |
| BPU-T-FV04 | Steer/arbitration properties | Steer conditions; EXU priority; no lost redirect | F-009/F-011/F-012/F-017 | P1 |
| BPU-T-FV05 | IFU integration invariants | Head PC consistency, queue bounds, no stale metadata | F-021 | P2 |
| BPU-T-FV06 | Reset/X properties | Outputs known after reset; reset clears valid bits | F-022 | P2 |

### 4.4 Regression suites and seed policy

| Suite | Trigger | Content | Runtime budget | Pass criterion |
|---|---|---|---|---|
| **Smoke** | Every change / PR | 4 directed programs + 2 random seeds + block smoke + build of one matrix config | ≤ 5 min | 100% pass, 0 UVM errors |
| **Nightly** | Nightly | All directed (36), 12 random seeds, ISA (56), wait-state sweep (dmem 6×48 + imem 6×48 = 576), L1 directed + block random (≥5 seeds), 4-state subset/X sweep, microbenchmark/synthetic performance baseline, coverage merge | ≤ 2 h | 100% pass, no new holes |
| **Weekly** | Weekly | Nightly + formal regression (all FV), full config/enable matrix (selected tests per config), microbenchmark/synthetic performance suite, additional random seeds (e.g., 100 core seeds, 20 block seeds) | ≤ 8 h | 100% pass, coverage targets on track |
| **Release/Sign-off** | Milestone | Full matrix × full tests, microbenchmark/synthetic performance suite, full formal, coverage closure report, bug backlog review | planned in schedule | All §12 criteria met |

**Seed policy**: seed lists are stored in the repository; every failure is reproducible with the
recorded seed, configuration and simulator. New random seeds are added each nightly (rotating
window) while the fixed seed list guarantees repeatability. Seed hygiene: any failing seed is
converted into a directed regression test after the fix when it exposes a distinct scenario.

### 4.5 Feature-to-test traceability

Full matrix in Appendix A. Summary: every P1 feature maps to ≥1 L2 directed/random test, ≥1 L1
block test, ≥1 coverage group and (for protocol/invariant features) ≥1 assertion or formal
property.

---

## 5. Functional Coverage Model

### 5.1 Coverage architecture

- **Sampling points (CO-01)**: (a) the core predictor monitor (`pred_if` in `tb/uvm/core`) —
  covergroups CG-01..CG-07, CG-09, CG-11..CG-13, sampled from observed fetch/head/steer/
  resolve/redirect events with event-qualified bins; (b) the core-level committed stream and
  [BPU, IFU, EXU] events — CG-08, CG-10 (events reconstructed from the architectural stream +
  DUT event taps where required). The L1 leaf env provides unit stimulus/checking and the
  end-of-test table compare; it is not a second coverage sampling point.
- **Tooling:** the coverage model is defined independently of the simulator. Where SFC/`covergroup`
  is supported, the groups below are implemented as native covergroups; otherwise the same bins
  are collected as procedural bin counters/cover properties over the same definitions, with the
  mapping documented in the coverage report (`BPU-RISK-16`, `A-08`).
- **Ownership**: coverage model owned by verification; new coverpoints are added by pull request
  with a mapped testpoint and a reachability argument.
- **Merge**: all tests/configs/seeds merge into one coverage database per milestone; coverage is
  reported per covergroup and per configuration.
- **Rule**: no covergroup is signed off unless every bin is either hit or listed with an approved
  waiver (unreachable/mutually exclusive bins must state the reason and a proof or formal
  argument).

### 5.2 Covergroup summary

| ID | Covergroup | Sampling event | Coverpoints | Crosses | Bins incl. crosses | Goal |
|---|---|---|---|---|---|---|
| BPU-CG-01 | `cg_pred_fetch` | Each fetch prediction / steer decision | 7 | 4 | 68 | 100% |
| BPU-CG-02 | `cg_head_predict` | Each prediction at queue head | 6 | 4 | 89 | 100% |
| BPU-CG-03 | `cg_resolve_train` | Each resolved control transfer at retire | 8 | 5 | 179 | 100% |
| BPU-CG-04 | `cg_steer` | Each steer issue / outcome | 9 | 5 | 74 | 100% |
| BPU-CG-05 | `cg_ras` | Each call/return event and per-cycle RAS state | 8 | 3 | 100 | 100% |
| BPU-CG-06 | `cg_redirect` | Each redirect/exception event | 7 | 4 | 122 | 100% |
| BPU-CG-07 | `cg_alias` | Per branch site with concurrent aliasing | 5 | 2 | 40 | 100% |
| BPU-CG-08 | `cg_ifu_if` | Per fetched/queued instruction and stall event | 7 | 3 | 39 | 100% |
| BPU-CG-09 | `cg_config` | At test start / config change | 9 | 3 | 34 | 100% |
| BPU-CG-10 | `cg_perf` | Per microbenchmark/performance run | 4 | 2 | 136 | 100% |
| BPU-CG-11 | `cg_reset_init` | Per reset event | 4 | 2 | 25 | 100% |
| BPU-CG-12 | `cg_err_neg` | Per negative/illegal/trap event | 4 | 0 | 13 | 100% |
| BPU-CG-13 | `cg_ibtb` | Per indirect-target query / training event | 6 | 2 | 38 | 100% |
| **Total** | **13 covergroups** | | **84** | **39** | **≈ 957** (фактически 962: см. `bp_coverage.md`) | 100% |

Detailed coverpoint and bin definitions: Appendix B.

### 5.3 Code coverage and structural coverage

| Metric | Target | Notes |
|---|---|---|
| Line | ≥ 99% | predictor blocks + IFU/EXU predictor integration paths; exclusions with justification |
| Branch | ≥ 98% | unreachable branches due to static configuration must be excluded per build |
| Condition/expression | ≥ 95% | tools available (Verilator/xsim coverage, external cover tools) |
| Toggle | ≥ 90% | predictor blocks; high-fanout config/ifdef nets exempted |
| FSM state/transition | 100% | IFU fetch/queue FSM and redirect logic. **Owner decision 2026-12-21:** interim code-coverage tool is **xsim 2023.2** (`xelab --cc_type sbct`: statement/branch/condition/toggle; `xcrg` report); a tool supporting **FSM and MC/DC will be provided later** — FSM/MC-DC are deferred, not waived, and not accepted as final closure until measured; add tests to close coverage; exceptions minimized/reviewed separately. |
| MC/DC | 100% (or approved exclusions only, minimized after review) | **Owner decision 2026-12-21:** deferred until the later FSM/MC-DC-capable tool arrives; not waived; interim xsim condition coverage is not a substitute; condition-vector tests added to close |
| Code-coverage review | Required | every uncovered line/expression reviewed by owner; waiver recorded |

Exclusions are maintained in a versioned exclusion file; no exclusion is granted for lines that
implement a P1 feature without a coverage bin and a test.

**Current status (baseline `0b76537`, 2026-12-25; COV2 [`proposals/COV2.md`](proposals/COV2.md), [`proposals/INT4.md`](proposals/INT4.md) §4–§5, [`proposals/COVLINE.md`](proposals/COVLINE.md), [`proposals/COVTOG.md`](proposals/COVTOG.md)):**
code coverage **143/143** L2 — **139 default (83 BPU + 56 ISA) + 4 additive wait-state runs**
(COV2 `6e5aba7`: `COV_WAIT=1` default: `bpu_wfi_halt`, `bpu_imem_err` × `IMEM_PATTERN=FFFFFFF0`,
`00000000`; `COV_WAIT=0` disables; configurable `COV_WAIT_PATTERNS`/`COV_WAIT_TESTS`) — with
Verilator 5.055 **provisional**: RTL **69.51/62.80/71.31/62.55**; BPU line 95.45 / branch 95.24
/ expr 92.86 / toggle **85.54**; IFU **96.74/97.24/96.49/80.91**; EXU 98.90/98.00/91.23/83.04;
scope **97.36/97.21/94.00/83.56** (221/227, 279/287, 642/683, 8542/10222); IFU line 450, branch
450 else, 7 expr (393,450,656,657,748,769[0],776), 4 toggle closed; sha `41e33a26…`/`19a06684…`;
RTL/TB/tests unchanged. **Targets above are NOT met and are PROVEN UNREACHABLE in the current
scope (COV2 §4–§5 upper bounds):** line 221/227 = 97.36% (debug max 224/227 = 98.68% ⇒ line ≥99
impossible; 3 structural); branch 279/287 = 97.21%, with debug max 283/287 = 98.60% (≥98 needs
all 4 debug points; 4 structural remain); expr 642/683 = 94.00%, M-mode max 643/683 = 94.14%,
debug+warm reset max 663/683 = 97.07% (≥95 unreachable in M-mode; 20 structural); toggle
8542/10222 = 83.56%, M-mode max 8601/10222 = 84.14%, debug max 8753/10222 = 85.63% (≥90
impossible; ~1469 structural); FSM 100% not measured (no tool; deferred). Structural: `q_full` /
`discard_cnt[1:2]` (`pnd∈{0,1}`), expr 1243/1301 (mutually exclusive predicates), 1053
warm-reset-only. **⇒ §5.3 targets require an owner decision on target/waiver/exclusions
(scope revision) and, for branch/expr, debug/DM + TB warm-reset coverage; they are not
attainable by M-mode tests alone.** **Owner 2026-12-21:** interim tool is xsim 2023.2
(`--cc_type sbct`); **flow implemented and run 2026-12-25: 101/101 PASS, rc=0, 890 s; SCOPE
96.87/96.90/96.00/32.16%** (309/319, 250/258, 72/75, 17202/53488; fileavg 50.42; BPU
92.86/94.74/100/30.17; IFU 96.50/96.72/100/49.68; EXU 99.17/97.96/78.57/63.05; RTL
75.04/63.64/56.23/34.61; ALL 81.44/66.41/66.88/27.94) — **not rerun for COV_WAIT** (only
`run_codecov.sh` changed). Coverage-closing tests **partially done** — COVLINE/COVTOG + COV2
closed IFU line 450/branch 450/7 expr/4 toggle and earlier IFU/EXU error/trap/TDU/WFI
line/branch/expr + toggle (BPU toggle 85.54, IFU 80.75→80.91, EXU 83.04, scope 83.53→83.56; pre-COV2→COV2);
remaining: debug/HDU-only (IFU 913/927, EXU 803/597; 152 toggle), structural `q_full`/
`discard_cnt`/1243/1301, 1053 warm-reset-only, WFI-open 683; FSM and MC/DC are deferred until
the later tool, **not waived**; exclusions are a separate revised/minimized list requiring
approval (review 118 keep/11 reclassify/9 drop→test prepared; T-1 integrated → recount; **not
approved**). Historical: `71a681a` **139/139** (scope 96.92/96.86/92.97/83.53 — **pre-COV2**);
`171a073`: 125/125 (69 BPU); `f9eeb05`: 118/118 (BPU toggle 50.16; IFU 74.73; EXU 76.83; scope
64.99); C31-baseline 114/114.

### 5.4 Assertion and formal coverage

- Every SVA property has a paired `cover property` (a property that was never triggered is
  treated as unverified).
- Formal coverage: each property class has a reachable cover; vacuity checks enabled; assumptions
  reviewed for over-constraint (`BPU-RISK-13`).

### 5.5 Coverage closure and waivers

1. Weekly coverage review: new holes triaged into (a) missing coverage model (fix model), (b)
   missing stimulus (add directed/random test), (c) unreachable (formal proof or code analysis),
   (d) tool exclusion.
2. A hole is closed only when a hit is shown in the merged database with the responsible test
   listed.
3. **Coverage enhancement smell is prohibited**: no stimulus is added solely to toggle a bin
   without a mapped testpoint and a checker.
4. Waivers require verification lead + design owner approval and are recorded in the waiver log
   with reason and expiry (milestone).
5. **Owner 2026-12-21:** the waiver/exclusion list must be a **separate revised/minimized list**;
   check the necessity of all proposed functional waivers and minimize them. At baseline
   `0b76537` (2026-12-25; RTL/TB/tests unchanged == `71a681a`): **136 proposed / 117 remaining**,
   **not approved** (functional coverage unchanged by COVLINE+COVTOG/COV2/BINS2: 0 closed/0 new
   bins); W-35/W-37 covered by T-1 `bpu_smc_ibtb_other` and removed (138→136; CG-13 **37/38**);
   **W-33 keep** with corrected rationale (T-3 integrated; `early×trained` unreachable due to
   model reset-hook ordering); **BINS2 (`0b76537`; [`proposals/BINS2.md`](proposals/BINS2.md)):
   N-1 (`rvc×p1×rviun_straddle`) / N-2 (`steer_misfetch×halfword`) are structurally unreachable
   under the contract (SMC only with `fence.i`, D-02 fix A); SMC without `fence.i` (outside
   contract) removes the barrier — diagnostics only in `proposals/bins2_diag/` (not baseline);
   N-2 rationale corrected (in-contract true, out-of-contract incomplete); recommendation:
   reclassify N-1/N-2 remaining→waiver; if approved: proposed **138**, remaining **115**,
   covered 709/962 unchanged, adjusted **709/824 = 86.04%**; with N-3: **139/114/86.15%** (not
   approved)**; **N-3** `imem×yes` candidate (T-4 structurally unreachable; if only N-3
   approved 137/116, 85.94%); T-2 CG-07 BHT16/BTB256 config-scoped plan (not implemented);
   3 structural CG-09 cross proposed. Review 2026-12-25 (118 keep / 11 reclassify / 9
   drop→test; recommended 129/131) is **not approved**; recount needed for T-1.
   **Code-coverage exclusions:** no versioned/approved list; **COV2 proves that line ≥99 and
   toggle ≥90 are structurally unreachable in current scope, and branch ≥98 / expr ≥95 require
   debug/DM + TB warm reset + exclusions — owner decision on §5.3 targets/waivers/exclusions
   needed** (§5.3).

---

## 6. Assertion Plan (SVA)

### 6.1 Strategy

Assertions check *intent* (illegal combinations, ordering, priority, handshake rules) and do not
duplicate the reference models. They are bound at the BPU/IFU/EXU interfaces and on predictor
block boundaries; micro-architecture assertions on internal table invariants are supplied for
white-box runs and by formal. All assertions are concurrent, sampled on the core clock, with
`disable iff (!rst_n)`. Each assertion has a paired cover property. Assertions are written in
standard SVA for the target simulator (xsim 2023.2); where a tool limitation prevents a construct,
the property is retained as a formal property and an equivalent procedural check is bound in
simulation (recorded per item).

### 6.2 Assertion list (see Appendix C for property sketches)

| ID | Property (informal) | Bind location | Prio |
|---|---|---|---|
| BPU-A-001 | After reset release, BHT valid outputs are 0 | BHT | P1 |
| BPU-A-002 | After reset release, BTB hit is 0 | BTB | P1 |
| BPU-A-003 | After reset release, RAS valid is 0 | RAS | P1 |
| BPU-A-004 | All predictor outputs are known (no X/Z) when valid and after reset | BPU outputs | P1 |
| BPU-A-005 | BHT valid is sticky until reset | BHT | P1 |
| BPU-A-006 | BHT update saturates at 11/00 (no wrap) | BHT | P1 |
| BPU-A-007 | BHT valid output equals stored valid for the read index; taken equals counter MSB | BHT | P1 |
| BPU-A-008 | BHT first update after reset writes weak state matching outcome | BHT | P1 |
| BPU-A-009 | BTB hit implies valid and tag match at query word index | BTB | P1 |
| BPU-A-010 | BTB target/safe/class outputs stable during the cycle and match stored entry | BTB | P1 |
| BPU-A-011 | BTB update only via train event; one entry per event | BTB | P1 |
| BPU-A-012 | Steer request only if hit & safe & dir_ok & fetch handshake & no EXU redirect | IFU/BTB | P1 |
| BPU-A-013 | Steer does not change architectural queue contents (branch word still queued with correct marker) | IFU | P1 |
| BPU-A-014 | Steer flag is attached to exactly the fetch word it was issued for | IFU | P1 |
| BPU-A-015 | Head prediction: predicted-taken redirect only for valid branch instruction at head | IFU/BPU | P1 |
| BPU-A-016 | Steer misfetch: steered head with head prediction not-taken redirects to sequential PC | IFU | P1 |
| BPU-A-017 | EXU redirect suppresses predictor redirect/steer in the same cycle and wins | IFU/EXU | P1 |
| BPU-A-018 | Redirect target equals resolved taken target or sequential PC (RVC-aware) | EXU/IFU | P1 |
| BPU-A-019 | RAS valid/top consistent; push/pop update depth per policy; no pop effect when empty | RAS | P1 |
| BPU-A-020 | RAS push only on calls, pop only on returns (when enabled) | RAS/IFU | P1 |
| BPU-A-021 | Head PC shadow equals the PC of the instruction presented at head/queue output | IFU | P1 |
| BPU-A-022 | Queue pointers/occupancy stay within bounds; flush clears validity | IFU | P1 |
| BPU-A-023 | Training valid only for retired control transfers; BHT index is the fetch-carried index | EXU/IFU | P1 |
| BPU-A-024 | BTB update only for taken direct transfers (no return/indirect/not-taken) | EXU | P1 |
| BPU-A-025 | Mispredict flag true iff direction mismatch or taken target mismatch (mask rules applied) | EXU | P1 |
| BPU-A-026 | No architectural state write caused by predictor-only events | core | P1 |
| BPU-A-027 | No redirect loop: after an EXU redirect, a new redirect requires a new branch resolution | IFU | P2 |
| BPU-A-028 | Fetch handshake/protocol: request held until ack; no response without request | IFU/mem | P2 |
| BPU-A-029 | Steer request is not issued for a word already flushed / redirect pending | IFU | P2 |
| BPU-A-030 | Perf counters monotonic and consistent with retired stream (implementation counters) | TB | P3 |
| BPU-A-031 | IBTB hit implies valid and tag match; target stable; halfword-granular index/tag | IBTB | P1 |
| BPU-A-032 | IBTB update only from retired indirect training event with resolved target; one entry per pulse | IBTB/EXU | P1 |
| BPU-A-033 | Head prediction source priority: RAS for returns beats IBTB; IBTB only for non-return indirect hit; no head redirect for non-branch | IFU/BPU | P1 |
| BPU-A-034 | RVIUN: straddle steer only for RVI at pc[1]=1 / steerable class with handshake and no EXU redirect; pending redirect applied at the next handshake; target-alignment flag honored | IFU | P1 |
| BPU-A-035 | RVCLO: low-half RVC steer only when fetch-side entered-high alignment gate passes and no EXU redirect; per-halfword steer marking correct; alignment flag honored | IFU | P1 |
| BPU-A-036 | Steer commit/squash: rvc_low commit skips co-resident fall-through half (+2), straddle commit skips it (+3); no duplicate/omitted retired instruction, no wrong-halfword retirement | IFU | P1 |

**Assertion review:** each assertion is reviewed against the specification for vacuity and
over-constraint; assertion failures are S1/S2 bugs unless proven a testbench/monitor defect.

---

## 7. Formal Verification Plan (FPV)

### 7.1 Scope and tooling

Formal targets are small control blocks where exhaustive/bounded proof is affordable:
BHT, BTB, RAS, steer/arbitration logic, training legality and (bounded) IFU integration
invariants. Tool: SymbiYosys (`smtbmc` + Z3), miters comparing RTL to independent reference
models; bounds selected per property (typically 8–16 cycles; unbounded proof where induction
succeeds).

### 7.2 Properties

| ID | Property | Block | Type | Goal |
|---|---|---|---|---|
| BPU-FV-001 | BHT output matches model for arbitrary read/update sequences | BHT | equivalence (bounded) | Proven up to bound / unbounded |
| BPU-FV-002 | BHT saturation and warm-start; valid sticky | BHT | invariant | Unbounded |
| BPU-FV-003 | BTB hit ↔ valid & tag match; query target/class/safe match stored entry | BTB | equivalence | Bounded/unbounded |
| BPU-FV-004 | BTB update writes exactly the trained fields; no write otherwise | BTB | invariant | Unbounded |
| BPU-FV-005 | BTB no false hit under tag aliasing | BTB | safety | Bounded |
| BPU-FV-006 | RAS LIFO/overflow/underflow policy equals model | RAS | equivalence | Bounded |
| BPU-FV-007 | Steer request implies all steer conditions; never on redirect | IFU/steer | safety | Unbounded |
| BPU-FV-008 | EXU redirect wins over predictor redirect/steer in same cycle | arbiter | safety | Unbounded |
| BPU-FV-009 | No lost redirect: a pending EXU redirect is never dropped | arbiter | liveness/safety | Bounded |
| BPU-FV-010 | Training only on retired control transfer; index invariant | EXU/train | safety | Bounded |
| BPU-FV-011 | Head PC shadow consistency and queue bounds | IFU | invariant | Bounded |
| BPU-FV-012 | Reset clears valid state; outputs X-free in 4-state (simulation + formal X-checks) | all | reset | Unbounded |
| BPU-FV-013 | IBTB hit/tag/update equivalence with independent last-target model; no false hit under index alias | IBTB | equivalence/safety | Bounded/unbounded |
| BPU-FV-014 | Steer-class rules: safe/rvc_low/straddle steer gating, delayed arm/apply, per-class priority and commit/squash consistency | IFU/steer | safety | Bounded |

**Status (2026-12-25, baseline `0b76537`):** formal results are unchanged from `71a681a` (RTL unchanged; COV2/BINS2 affect only coverage/analysis artifacts and do not change formal): leaf 59 covers / 4/4 mutations, EXU d4/d5 32/32 / 7/7, IFU d8 17/17 / 2/2, bounded/small-config PASSED; **FORMAL4** default-size bounded PASS, fix A formally proven, variant B proposal (RTL unchanged); FV-016 corrupt/non-SMC limitation, default-size unbounded (except RAS4), FV-014 unbounded/GSHARE, FV-009 composition, 4-state (FV-012 tool blocker) and assumptions remain open — **M4 OPEN** (§7.4, [`proposals/FORMAL4.md`](proposals/FORMAL4.md)).

### 7.3 Assumptions and constraints

- Inputs constrained to legal protocol (fetch handshake, resolve/train timing) — assumptions
  listed in the formal harness and reviewed to avoid vacuous proofs; each assumption has a
  corresponding simulation assertion/coverage.
- Environment parameters fixed per run (table sizes, queue depth); proofs repeated for at least
  one small parameter set (aliasing-friendly) and the default.
- Over-constraint review is part of formal sign-off: if removing an assumption breaks a proof,
  the assumption is a design/verification finding, not a waiver candidate.

### 7.4 Formal coverage and sign-off

Each property has a cover trace; vacuity checks enabled; counterexample traces are minimized
and triaged as RTL or assumption defects. Formal sign-off requires: all P1 properties proven
**Current status (2026-12-25, baseline `0b76537`; unchanged from `71a681a` — RTL unchanged; COV2/BINS2 do not change formal; [`proposals/FORMAL4.md`](proposals/FORMAL4.md), [`proposals/INT4.md`](proposals/INT4.md) §8):**
re-run on fixed RTL PASSED bounded/small-config (also re-run in `INT4` on `71a681a`, unchanged;
RTL unchanged): leaf 59 covers, mut 4/4; EXU d4/d5 covers 32/32,
mut 7/7; IFU d8 covers 17/17 depth 10, mut 2/2; FV-001..006/013 unbounded only on small configs.
**FORMAL4:** default-size **bounded PASS** — BHT1024 d3 (1.63 s), BTB256 d3 (22.4 s), IBTB64 d3
(2.59 s), EXU d4 (58.7 s), IFU d1–d6 (79.9 s); RAS4 unbounded PROVEN; **default-size unbounded NOT
proven except RAS4** (depth 4/k-induction TIMEOUT 90 s; IFU d8 TIMEOUT 300 s). **Fix A (SMC +
`fence.i`) formally proven:** BTB-flush leaf `fv_btb_flush.sv` PROVEN unbounded (P_SIZE=8; covers
15/15; 2/2 mutations); EXU-level `btb_flush_i = exu_fencei` BMC d4/d5/d6 PASS, covers 35/35 depth
5, negative control CAUGHT at d6; IFU flush wiring BMC d6 PASS, negative control CAUGHT. **Variant
B** (EXU target compare) shadow-monitor contract BMC d4/d5 PASS, covers 38/38 — proposal only,
RTL unchanged. **Owner 2026-12-21 requires stronger:** default-size unbounded (except RAS4),
remove the FV-016 corrupt/non-SMC limitation (variant B RTL or scope narrowing), 4-state FV-012
(**tool blocker:** only 2-state Yosys 0.71 + z3 5.4.1; no sby/4-state formal), FV-014
unbounded/GSHARE, FV-009 composition, approval of assumptions A-env-1..7/A-exu-1..5. **M4 OPEN.**
(unbounded) or bounded to a depth justified by the state-space argument and documented; all
assumptions approved; all covers hit; no unresolved counterexample.

---

## 8. Performance Verification Plan

### 8.1 Metric definitions

| Metric | Definition |
|---|---|
| `MPKI` | Mispredictions per 1000 retired instructions (all control transfers; subset direction-only reported separately when trace model is used) |
| `direction accuracy` | Correct conditional-branch direction predictions / conditional branches |
| `IPC` | Retired instructions / cycles (program start to exit) |
| `Δcycles` | `(cycles_BPU_on − cycles_BPU_off) / cycles_BPU_off × 100%` |
| `bub_bp`, `bub_exu` | Front-end bubbles due to predictor redirects / EXU mispredict redirects (implementation counters; diagnostic) |
| `steer_commit`, `steer_misfetch` | Early-steer outcomes (implementation counters; diagnostic) |

### 8.2 Baselines and reference bounds

1. **No-BPU baseline** (`SCR1_BPRED_EN` undefined): architectural reference and cycle baseline.
2. **Ideal reference (oracle)**: zero misprediction penalty computed by an ISS-level model
   (no fetch bubbles, branches resolved without penalty) — upper bound on achievable gain.
3. **Offline predictor model (RM-02, `bpsim`) — dropped by user scope decision:** not implemented /
   out of scope; it is not used to validate accuracy claims or the design-space recommendations of
   `recommended_config.md`. Accuracy claims are instead grounded in the independent ISS/RVFI,
   BPU-off baseline and M5 measurements (`performance.md`, `isa_tests.md`), without an offline
   model; no RM-01↔RM-02 cross-model claim is made.

### 8.3 Workloads

| Class | Workloads | Purpose |
|---|---|---|
| Microbenchmarks | loops, pattern, call/return (`fib`), sort, mix, lfsr | Exercise each branch class; isolate predictor effects |
| Synthetic stress | `bpu_stress` (~300k instructions, LFSR-driven) | Long-run branch-heavy regression guard |
| Standard benchmarks | Not part of this release: CoreMark is unsuitable for this design; Embench-IoT (16) is deferred | Reference only; not in the current gate |
| Directed tests | 36 programs (≥25 required) | Correctness-focused; cycles reported as secondary |

Build rules: `CFG=RV32IMC_MAX` with default predictor parameters unless the config matrix says
otherwise; compiler and flags fixed per workload set; any later benchmark run must pass its
self-validation (CRC / expected output) before any cycle number is accepted.

### 8.4 Measurement procedure and reproducibility

1. Build the same image for BPU-on and BPU-off configurations with identical flags.
2. Deterministic simulation (fixed seed; no random ack patterns unless specified as a separate
   noise-sensitivity run).
3. Count cycles from reset release to program exit; record instret and branch/mispredict counters.
4. Run each measurement twice; a difference beyond tolerance triggers re-run (flake rule).
5. Store CSV per run with build/config/seed/date; aggregate per suite; report Δcycles, MPKI, IPC.
6. Compare with the claims in `bpd_docs/` where measurable with the suites in scope (microbenchmark
   and synthetic cycles; implementation counters as diagnostic); offline `bpsim` accuracy/MPKI is
   out of scope (dropped by user). CoreMark and Embench numbers are reference only while benchmark
   verification is out of scope for this release.

### 8.5 Targets and acceptance

Benchmark-based verification (CoreMark, Embench) is out of scope for this release: CoreMark is
unsuitable for this design, Embench is deferred. The performance gate rests on the microbenchmark
and synthetic workloads of §8.3; claims in `bpd_docs/` are reference targets until benchmarks are
included.

| Target | Value / rule |
|---|---|
| No regression vs baseline | For every microbenchmark and `bpu_stress`: Δcycles ≤ +0.5% (noise tolerance) and total aggregate improvement > 0 vs the no-BPU baseline |
| Representative gain | Aggregate microbenchmark + `bpu_stress` cycle improvement reported; the published Embench targets (≈ −5.4% / −6.3% for queue 2 / 4) are reference targets until benchmarks are included |
| CoreMark | Out of scope for this release (unsuitable tester); no CRC/cycle target, not a gate |
| Direction accuracy | No offline trace model (`bpsim` dropped by user); DUT implementation-counter proxy reported on microbenchmarks/synthetics as diagnostic; the published 87.9% aggregate is not validated in this release |
| MPKI | Reported per workload from implementation counters (diagnostic; no offline trace model — `bpsim` dropped by user); no workload regresses beyond tolerance vs baseline |
| New configurations | Parameter sweep reproduces the documented sweet spot (BHT 128, BTB 64, default IBTB 64, RAS 4, gshare off) within tolerance on microbenchmarks |
| Reproducibility | Two independent runs of the same config give identical cycles |

**Current status (fixed-RTL baseline, 2026-12-25, `71a681a`):** confirmed on `71a681a` (CFG-01
row, `/tmp/int4_logs/cfg.log`, `/tmp/int4_cfg/`; [`proposals/INT4.md`](proposals/INT4.md) §7.1,
[`proposals/FIXINT.md`](proposals/FIXINT.md) §4): P01–P05
**−20.67%**, +stress **−24.60%**; `lfsr` 51598 (−15.62%), `mix` 26049 (−15.54%), `stress`
352611 (−26.94%); CFG-01 cycles 696; P01–P05 agg 227980, +stress 580591; all 7 workloads
−15.54…−31.36%; IPC 0.775/0.825; MPKI 61.8/61.9; DUT-proxy
direction accuracy 77.3%/77.7% vs 29.6%/27.5% always-NT; RTL unchanged (M5 numbers identical to
fixed-RTL baseline); historical `171a073`/`f9eeb05` — report §4a / `performance.md` §4a;
P06/P07/P09 out of scope (P09 partial micro sweep); backend
FPGA core-cluster measured 2026-12-25 (`proposals/BACKEND.md`); ASIC sign-off open (no PDK/OpenSTA/SAIF).

### 8.6 Reporting

Per milestone: workload table (cycles, IPC, MPKI, Δ%), comparison with baseline and reference
claims, config sweep summary, known anomalies. Only validated runs are reported; benchmark-based
tables are produced only if benchmark verification is enabled in a future release.

---

## 9. Configuration Matrix and Parameter Verification

The configuration space is defined by the committed header of `bpd@8b25359`. **Any valid
combination** of the enable switches is supported and verified.
Dependencies (from the header): `BP_DYNAMIC`, `BP_BTB`, `BP_RAS_EN` require `BP_BPRED_EN`;
`BP_IBTB`, `BP_RVIUN`, `BP_RVCLO` require `BP_BTB` (IBTB uses RAS for return priority when RAS is
enabled). gshare is present but commented out and is excluded (A-09). With these dependencies
there are **37 valid enable combinations** (the all-off baseline plus the combinations of the
remaining switches). Sizes: BHT 16/128/1024/4096, BTB 16/64/256, IBTB 16/64, RAS 2/4/8, queue 2/4.

### 9.1 Configuration matrix

Enable column notation: `BPRED/DYN/BTB/RAS/IBTB/RVIUN/RVCLO` (1 = enabled, 0 = disabled).

| ID | Configuration | Enables | BHT / BTB / IBTB / RAS | Queue | Purpose |
|---|---|---|---|---|---|
| `BPU-CFG-01` | Default (all on) | 1/1/1/1/1/1/1 | 1024 / 256 / 64 / 4 | 4 | Primary verification and regression target |
| `BPU-CFG-02` | Baseline (all off) | 0/0/0/0/0/0/0 | — | 4 | Architecture/performance reference |
| `BPU-CFG-03` | BTFN only | 1/0/0/0/0/0/0 | — | 4 | Static layer only |
| `BPU-CFG-04` | BTFN+BHT | 1/1/0/0/0/0/0 | 1024 / — / — / — | 4 | Direction only |
| `BPU-CFG-05` | BTFN+BHT+RAS | 1/1/0/1/0/0/0 | 1024 / — / — / 4 | 4 | Direction + returns |
| `BPU-CFG-06` | BTFN+BTB | 1/0/1/0/0/0/0 | 1024 / 256 / — / — | 4 | Early steer only (no BHT/RAS) |
| `BPU-CFG-07` | BTFN+BTB+IBTB | 1/0/1/0/1/0/0 | 1024 / 256 / 64 / — | 4 | Indirect target only |
| `BPU-CFG-08` | BTFN+BTB+RVIUN+RVCLO | 1/0/1/0/0/1/1 | 1024 / 256 / — / — | 4 | Predecode-steer classes only |
| `BPU-CFG-09` | Recommended sizes (all on) | 1/1/1/1/1/1/1 | 128 / 64 / 64 / 4 | 4 | Sweet-spot config (`recommended_config.md`) |
| `BPU-CFG-10` | Small/alias (all on) | 1/1/1/1/1/1/1 | 16 / 16 / 16 / 2 | 4 | Maximum aliasing pressure |
| `BPU-CFG-11` | Large (all on) | 1/1/1/1/1/1/1 | 4096 / 256 / 64 / 4 | 4 | Capacity ceiling |
| `BPU-CFG-12` | Queue depth 2 (all on) | 1/1/1/1/1/1/1 | 1024 / 256 / 64 / 4 | 2 | Queue-depth sensitivity |
| `BPU-CFG-13` | RV32IM (no RVC), all on | 1/1/1/1/1/1/1 | 1024 / 256 / 64 / 4 | 4 | RVC-wall comparison / RVI steer coverage |
| `BPU-CFG-14` | 4-state X run (all on) | 1/1/1/1/1/1/1 | 1024 / 256 / 64 / 4 | 4 | X-propagation (xsim 2023.2) |
| `BPU-CFG-15` | Enable-combination enumeration | all 37 valid combinations | defaults | 4 | Build + smoke/directed for every valid enable combination |
| `BPU-CFG-16` | No-decode stage | — | — | — | **Excluded** — known incompatibility F18 |

Every configuration: build check (must compile), smoke test, selected directed/random suite,
parameter-dependent coverage bins (`CG-09`). Full regression sets run on `CFG-01`, `CFG-02`,
`CFG-09`, `CFG-12`; `CFG-15` runs build + smoke + directed across all 37 valid enable combinations
(`CFG-01` is one of them). `CFG-14` executed via `run_x4.sh` — **64/64** all-on 4-state X-injection runs
(57/58 tests, `bpu_stress` excluded; build `89154fe`/data commit `6382ef0`), **1 437 492 X-check**,
117 007 instr, 145 099 cycles, xfail=0; formal 4-state open — see [`x4_xcheck.md`](x4_xcheck.md).
Historical: 59/59 (52/53 tests, `20dada3`/`0d7c20a`, 1 409 229 X-check).

### 9.2 Parameter sweep strategy

| Parameter | Values | Rationale |
|---|---|---|
| `SCR1_BP_BHT_SIZE` | 16, 128, 1024, 4096 | min/alias, recommended, default, capacity |
| `SCR1_BP_BTB_SIZE` | 16, 64, 256 | min/alias, recommended, default |
| `SCR1_BP_IBTB_SIZE` | 16, 64 | alias vs default |
| `SCR1_RAS_DEPTH` | 2, 4, 8 | underflow/overflow boundaries and depth |
| `SCR1_IFU_QUEUE_SIZE_WORD` | 2, 4 | front-end depth sensitivity |
| Enable switches | all 37 valid combinations of `BPRED_EN/DYNAMIC/BTB/RAS_EN/IBTB/RVIUN/RVCLO` | isolation of each structure and combinations |
| gshare | **excluded** (A-09) | present but disabled in the baseline |

Parameter sweeps are verification stimuli (not a requirement on a specific size); the design must
remain functionally correct for all tested sizes and valid enable combinations, with no
architectural mismatch.

---

## 10. Regression and Continuous Verification

- **Infrastructure**: scripted flow (`sim/bpu_l2`, `sim/build_bpu_tests.sh`,
  `run_prebuilt_isa.sh`, `run_l2_sweep.sh`, `run_xsim_full.sh`, `run_bb_gate.sh`), UVM launchers
  (`bpu_uvm/run.sh`, `tb/uvm/*`), microbenchmark/performance runners, coverage merge scripts, CI job (to be
  wired), nightly dashboard.
- **Matrix**: regression suites (§4.4) × configurations (§9.1) × seeds; nightly merges coverage
  from all runs.
- **Triage**: dashboards show first failing test, mismatch class, seed, config, tree hash; a
  failing test blocks the milestone unless waived by the verification lead with a defect ID.
- **Regression health**: pass rate, test runtime, flake rate, coverage delta, bug open/close
  counts; reviewed weekly.
- **CI gates**: smoke + lint/build on every change; nightly full; weekly formal/performance.

---

## 11. Verification Metrics and Reporting

| Metric | Definition | Target / threshold |
|---|---|---|
| Feature verification status | P1 features with all mapped tests pass + coverage hit | 100% at sign-off |
| Testpoint closure | Testpoints with passing tests and coverage | 100% P1, ≥95% P2 |
| Functional coverage | Hits/bins per covergroup, merged | 100% (or approved waivers) |
| Code coverage | Line/branch/condition/toggle/FSM/MC-DC per §5.3 | targets met with a tool supporting FSM/MC-DC; tests added to close; exclusions minimized and reviewed (owner 2026-12-21) |
| Assertion coverage | Properties attempted & covered; failures | 100% attempted, 0 failures |
| Formal | Properties proven/bounded; covers hit | 100% of property list |
| Tests passing | Passing tests / total per suite and config | 100% |
| Bug metrics | Open bugs by severity; discovery/close rate (bug curve) | 0 open S1/S2; S3 waived |
| Performance | Δcycles, MPKI, IPC vs baseline and claims | §8.5 targets |
| Regression health | Pass rate, flake rate, runtime | 100% pass, 0 flakes, within budget |
| Reference-model validation | Mutation/known-answer results (cross-model RM-01↔RM-02 not applicable — `bpsim` dropped) | 100% of injected model mutations detected (RM-01 9/9 kinds; formal leaf 4/4, EXU 7/7, IFU 2/2) |

Reporting cadence: weekly verification review (coverage, bugs, regressions, risks), milestone
review (exit criteria checklist), final sign-off report (`verification_report.md`) with evidence
links and explicit list of what was not verified.

---

## 12. Entry / Exit Criteria and Sign-off

### 12.1 Milestones

| Milestone | Entry condition | Exit condition |
|---|---|---|
| **M1 — Plan & environment ready** | Plan released; baseline commit buildable | L1 block env compiles and passes `bp_smoke`; L2 lock-step and UVM core env run a directed test; coverage skeleton present |
| **M2 — Block-level closure** | M1 | L1 leaf directed + random suites pass and the integrated predictor-harness tests (CO-01) pass; RM-01 scoreboard/table compare clean; CG-01..CG-07, CG-09, CG-11..CG-13 ≥ 95% (target 100%) sampled by the core predictor monitor; assertions no failures |
| **M3 — Core-level functional closure** | M1 | 25 directed (36 delivered) + 12 random + 56 ISA + sweep pass with 0 mismatches; CG-08, CG-10 partial; RVC/alignment/trap/alias/IBTB/steer-class tests pass |
| **M4 — Formal closure** | M1 | All P1 formal properties proven/bounded with justification; covers hit; assumptions approved |
| **M5 — Performance closure** | M2/M3 | Microbenchmark/synthetic performance suite runs and validates; targets §8.5 met or deviations waived (benchmark-based verification out of scope for this release) |
| **M6 — Coverage closure** | M2–M5 | 100% functional bins (or waivers), code coverage targets, assertion/formal coverage; all P1 testpoints closed |
| **M7 — Release sign-off** | M6 | Exit checklist §12.2 satisfied; sign-off report issued; regression run on the release tree hash passes |

**Status на 2026-12-25 (baseline `0b76537` = COV2+BINS2 on top of `71a681a`; RTL/TB/tests unchanged; clean regression carried from `71a681a`; [`proposals/COV2.md`](proposals/COV2.md), [`proposals/BINS2.md`](proposals/BINS2.md), [`proposals/INT4.md`](proposals/INT4.md), [`proposals/COVLINE.md`](proposals/COVLINE.md), [`proposals/COVTOG.md`](proposals/COVTOG.md), [`proposals/FORMAL4.md`](proposals/FORMAL4.md)):**
M1 MET; **M2 OPEN** (**709/962 = 73.70%**, 101 runs (71 plain + 30 special), Score **86.1011**,
**136 proposed/117 remaining**, adjusted **85.84%**; functional coverage **unchanged** — 0
closed/0 new bins; `-a`-equivalent **712/962 = 74.01%**, 86.2763, CG-10 44/136, 114 remaining,
86.20%; waivers not approved; W-35/W-37 covered/removed; W-33 keep corrected; **BINS2: N-1/N-2
structurally unreachable under contract — waiver candidates (SMC-without-`fence.i` diagnostics
only in `proposals/bins2_diag/`, NOT baseline; N-2 rationale corrected); recommendation:
reclassify N-1/N-2 remaining→waiver — if approved: 138 proposed/115 remaining, covered 709/962
unchanged, adjusted 709/824 = 86.04%; with N-3: 139/114/86.15% (not approved)**; N-3 candidate;
T-2 plan; owner — separate revised/minimized list);
**M3 PARTIAL** (D-01/D-02 fixed/verified; COVLINE+COVTOG integrated; COV2/BINS2 do not change
M3; L2 **83/83**, ISA 56/56, dmem/imem **498/498**, X L1 130/0 + core **90/90**, core **101/101**,
TB-only fix `scr1_memory_tb_ahb.sv`, B10 verified, TP-064 verified, **C31/OI-03 follow-up
Integrated/Verified with documented limitations** (NMI absent non-feature; debug entry/exit
unreachable in TB; MIE=1 store→IRQ timing); T-1/T-3 integrated; T-4 structurally unreachable
(N-3 candidate); open: owner acceptance of limitations, formal 4-state (M4); RAS check done
2026-12-25 (no architectural error)); **M4 OPEN** (bounded/small-config PASSED; re-run in
`INT4` unchanged; FORMAL4: default-size bounded PASS, fix A formally proven, variant B proposal
only; open: default-size unbounded except RAS4, FV-016 limitation, 4-state tool blocker,
FV-014, assumptions); **M5 MET (in-scope, unchanged)** (fixed RTL −20.67% / −24.60%; CFG-01
row identical, cycles 696; aggregates 227980/580591; COV2/BINS2 do not change M5);
**M6 PARTIAL** (matrix **52/52** (83/83; CFG-13 44/44; 273 s), CG-09 **31/34**, **COV2:
Verilator codecov 143/143 = 139 default + 4 wait-state runs** — RTL 69.51/62.80/71.31/62.55;
BPU 95.45/95.24/92.86/85.54; IFU 96.74/97.24/96.49/80.91; EXU 98.90/98.00/91.23/83.04; scope
**97.36/97.21/94.00/83.56**; **§5.3 targets proven unreachable in current scope** — line ≥99 and
toggle ≥90 in principle; branch ≥98 / expr ≥95 need debug/DM + TB warm reset; FSM 100% not
measured, deferred — **owner decision on target/waiver/exclusions needed**; xsim **101/101**
(890 s; SCOPE 96.87/96.90/96.00/32.16%; not rerun for COV_WAIT); coverage-closing tests
partially done — COVLINE/COVTOG + COV2 closed IFU line 450/branch 450/7 expr/4 toggle; remaining
debug/HDU, structural `q_full`/`discard_cnt`/1243/1301/1053, toggle structural/open;
exclusions/waivers not approved (review 118/11/9; T-1 integrated)); **M7 OPEN / NOT READY FOR
SIGN-OFF** (backend unchanged — FPGA core-cluster measured 2026-12-25 (`proposals/BACKEND.md`),
ASIC sign-off open (no PDK/OpenSTA/SAIF); final clean-tree regression at release commit, review
and sign-off pending). Historical: `71a681a` 139/139 codecov (pre-COV2; scope
96.92/96.86/92.97/83.53); `171a073` 69/87 (codecov 125/125; xsim 87/87; X 76/76; CFG 52/52,
290 s; `INT3.md`).

### 12.2 Exit (sign-off) checklist

- [ ] Feature list §2.9 frozen and every P1 feature verified with evidence.
- [ ] Functional coverage 100% of all bins or approved waivers (waiver log attached).
- [ ] Code coverage targets met; exclusions reviewed and signed off.
- [ ] All SVA properties fail-free over the full regression and their cover properties hit.
- [ ] Formal: all P1 properties proven/bounded, no open counterexample, assumptions reviewed.
- [ ] Regression: 100% pass on the release tree hash (clean checkout of the release commit) across the full matrix; no open flakes.
- [ ] Reference models validated (mutation; RM-01↔RM-02 cross-model not applicable — `bpsim` dropped by user); ISA model validated.
- [ ] Performance: microbenchmark/synthetic results validated; targets §8.5 met or deviations waived; benchmark-based verification is out of scope for this release.
- [ ] Configuration matrix builds and passes; disabled config equals baseline.
- [ ] Zero open S1/S2 defects; S3 defects have approved waiver/expiry; all defects triaged.
- [ ] Reset/X checks pass in 4-state (xsim) with no X reaching architectural outputs.
- [ ] Verification report issued: what was verified, evidence links, coverage numbers, bug
      summary, risks, and **explicit list of what was not verified**.
- [ ] Plan/test/coverage documents reviewed and baselined; source tree hash recorded.

**Status checklist (2026-12-25, baseline `71a681a`; details — [`verification_checklist.md`](verification_checklist.md)):**

- [x] CO-01 / Plan Rev. 1.1 / RU copy approved (2026-12-21); RTL fixes and contract changes
      approved 2026-12-22; D-01/OI-11 (imem 498/498, A-037, contract) and D-02/OI-13 (BTB flush
      on `fence.i`, SMC 3/3) **Fixed/Closed (verified)**; RTL unchanged in `71a681a`.
- [x] Clean regression (carried from `71a681a` to `0b76537`; RTL/TB/tests unchanged) + COV2 +
      BINS2: L2 **83/83**, ISA 56/56, dmem/imem **498/498**, X L1 **130/0** + core **90/90**,
      CFG **52/52** (CFG-01/02/09/12 83/83, CFG-13 44/44, 273 s), CG-09 13/13 → **31/34**,
      **COV2 codecov 143/143** (139 default + 4 wait-state; provisional; RTL
      69.51/62.80/71.31/62.55; BPU 95.45/95.24/92.86/85.54; IFU 96.74/97.24/96.49/80.91; EXU
      98.90/98.00/91.23/83.04; scope 97.36/97.21/94.00/83.56), core **101/101** →
      709/962/86.1011/136/117/85.84% (**unchanged**, 0 closed/0 new bins), `-a`-equivalent
      712/962/86.2763/CG-10 44/136/114/86.20%, xsim 101/101 (890 s; SCOPE
      96.87/96.90/96.00/32.16%; not rerun for COV_WAIT), formal bounded PASSED (leaf 59
      covers/4/4; EXU 32/32, 7/7; IFU 17/17, 2/2) + FORMAL4, M5 fixed-RTL unchanged (`lfsr`
      51598, `mix` 26049, `stress` 352611; CFG-01 cycles 696; P01–P05 −20.67%, +stress −24.60%);
      TB-only fix `scr1_memory_tb_ahb.sv` (pipelined SIM_IRQ read; 10/10 isolated, 498/498
      sweeps; RTL/ISS unchanged); **BINS2:** N-1/N-2 structural-unreachable analysis;
      diagnostics only in `proposals/bins2_diag/`, not baseline. Historical `71a681a` 139/139
      codecov (pre-COV2); `171a073` clean regression: L1 9/9, 69/69, 414/414, X 76/76, CFG 52/52
      (290 s), codecov 125/125, xsim 87/87 (701 s), core 87/87.
- [ ] Functional coverage 100% or approved waivers: **OPEN** (136 proposed/117 remaining; separate
      revised/minimized list not approved; W-35/W-37 covered/removed; W-33 keep; N-3 candidate;
      **BINS2 (0b76537): N-1 (`rvc×p1×rviun_straddle`) and N-2 (`steer_misfetch×halfword`) are
      structurally unreachable under the contract (SMC only with `fence.i`, D-02 fix A); SMC
      without `fence.i` (outside contract) removes the barrier — diagnostics only in
      `proposals/bins2_diag/` (`bpu_smc_rvc_p1_nofence` hit=2, `bpu_smc_misfetch_half` hit=1;
      with `fence.i` hit=0), NOT baseline tests; N-2 rationale corrected; recommendation:
      reclassify N-1/N-2 remaining→waiver — if approved 138/115, covered 709/962 unchanged,
      adjusted 86.04%; +N-3: 139/114/86.15%; baseline remains 136/117/85.84%**; T-2 plan;
      COVLINE+COVTOG/COV2/BINS2 added/closed no functional bins).
- [ ] Code coverage targets §5.3 / FSM / MC-DC: **OPEN** (**targets not met AND proven
      unreachable in current scope** — line 97.36<99 (max 97.36 M-mode, 98.68 with debug; 3
      structural), branch 97.21<98 (max 98.60 with debug; 4 structural), expr 94.00<95 (M-mode
      max 94.14, 97.07 debug+warm reset; 20 structural), toggle 83.56<90 (M-mode max 84.14,
      85.63 debug; ~1469 structural), FSM 100% not measured; **COV2: Verilator 143/143** (139
      default + 4 wait-state; provisional; scope 97.36/97.21/94.00/83.56; RTL
      69.51/62.80/71.31/62.55; IFU 96.74/97.24/96.49/80.91); **owner decision on §5.3
      target/waiver/exclusions needed**; xsim 101/101 (890 s; SCOPE 96.87/96.90/96.00/32.16%;
      not rerun for COV_WAIT); FSM/MC-DC deferred, not waived; coverage-closing tests partially
      done — COVLINE/COVTOG + COV2 closed IFU line 450/branch 450/7 expr/4 toggle; remaining
      debug/HDU, structural `q_full`/`discard_cnt`/1243/1301/1053, toggle structural/open;
      exclusions not approved).
- [ ] Formal: **OPEN** (owner requires stronger; FORMAL4: default-size bounded PASS, fix A
      formally proven, variant B proposal; open: default-size unbounded except RAS4, FV-016
      corrupt/non-SMC limitation, 4-state FV-012 tool blocker, FV-014 unbounded/GSHARE,
      assumptions; re-run in INT4 unchanged).
- [x] C31/OI-03 follow-up **Integrated/Verified with documented limitations** in `171a073`,
      carried in `71a681a`
      (C31F: 5 tests + `mtime`/IPIC16/vectored `mtvec`; NMI absent — non-feature; debug
      entry/exit unreachable in TB (no JTAG/DM, `tck=0`); `MIE=1` store→IRQ timing-dependent,
      tests use `MIE=0`→`csrsi`); **owner acceptance of documented limitations remains**.
- [x] RAS flush on `fence.i`: **checked 2026-12-25** (`proposals/RAS_CHECK.md`): no architectural
      error, stale RAS prediction corrected by EXU (`ras_miss=2`); RTL unchanged; directed test
      `bpu_ras_fencei` proposal (`proposals/ras_fencei_test.patch`); optional blanket flush not
      adopted. Closed as verification check; owner may add the test to baseline.
- [ ] Backend (synthesis/STA/area/power): **FPGA core-cluster measured 2026-12-25
      (`proposals/BACKEND.md`: fixed vs pre-fix, Vivado post-route 30 MHz; raw utilization/power
      reports not preserved); ASIC sign-off OPEN** (owner 2026-12-21: required; no
      PDK/OpenSTA/SAIF).
- [ ] Final clean-tree regression on release commit, report review, docs baseline hash, owner
      sign-off: **PENDING**.
- [x] B10/TP-063/F-026 Integrated/Verified; TP-064 Implemented/Verified (RM-01 mutation controls);
      RM-02 `bpsim` dropped (final); TP-071 profile counters, P06/P07/P09 out of scope (owner);
      A-02/F18 excluded; A-05/OI-09 recorded + RAS check completed 2026-12-25; T-1/T-3 integrated;
      COVLINE/COVTOG integrated (`71a681a`); TB-only fix done.

### 12.3 Waiver process

A waiver records: ID, item (bin/line/assertion/property/testpoint), justification, evidence
(proof/unreachable argument/project decision), approver (verification lead + design owner for
functional/architectural waivers), expiry milestone. Waivers are reviewed at each milestone and
must not be used to bypass an S1/S2 defect.
**Owner 2026-12-21:** functional and code-coverage waivers/exclusions are to be prepared as a
separate revised/minimized list; check whether all proposed waivers are needed and reduce them.
At baseline `0b76537` (RTL/TB/tests unchanged == `71a681a`): **136 proposed / 117 remaining**,
**not approved** (functional coverage unchanged by COVLINE+COVTOG/COV2/BINS2 — 0 closed/0 new
bins); W-35/W-37 covered by T-1 `bpu_smc_ibtb_other` and removed; W-33 keep corrected rationale;
N-3 candidate; **N-1/N-2 waiver candidates (BINS2: structurally unreachable under contract;
SMC-without-`fence.i` diagnostics only in `proposals/bins2_diag/`, not baseline; if approved:
138/115, adjusted 86.04%; +N-3: 139/114/86.15%)**; CG-09 3 structural cross; review 118 keep/11
reclassify/9 drop→test prepared (recount for T-1). **Code-coverage exclusions are not approved;
COV2 proves the §5.3 targets are unreachable in the current scope — a separate owner decision on
targets/waivers/exclusions is required** (§5.3, §7.4(d)). D-01/D-02 were fixed, not waived.

---

## 13. Risk Register

| ID | Risk | Prob. | Impact | Mitigation / owner |
|---|---|---|---|---|
| BPU-RISK-01 | Reference predictor model wrong or shares RTL assumptions | M | H | Independent model from spec; validate with known-answer and mutation (model bugs must be caught; TP-064 `+BP_MODEL_MUTATE` controls); RM-01↔RM-02 cross-check **not applicable — RM-02 offline (`bpsim`) dropped by user scope decision**; owner: verification |
| BPU-RISK-02 | Commit-stream comparison misses memory/CSR side effects | L | H | Final memory image compare; ISS memory model; directed store/trap tests; formal non-interference properties |
| BPU-RISK-03 | Block stimulus unrepresentative of real pipeline timing | M | M | Pipeline-emulating driver, wrong-path window/latency; trace-driven replay from core simulation (DVCon-style) |
| BPU-RISK-04 | RVC/straddle/IBTB/steer-class corners hard to hit | M | H | Directed list (TP-047..TP-050, TP-073..TP-080), generator with alignment/encoding/steer-class constraints, dedicated bins (CG-04/13), formal on alignment/steer rules |
| BPU-RISK-05 | RAS desync on wrong-path fetch (no flush input) | H | M | Accepted limitation for this release (no RTL change); verification proves architectural correctness under arbitrary wrong-path/redirect in directed/random and core lock-step tests and characterizes the return-prediction quality impact (TP-036). **RAS check 2026-12-25 (`proposals/RAS_CHECK.md`):** `fence.i` stale RAS prediction corrected by EXU (`ras_hit`, `ras_miss=2`); no architectural error; test proposal `bpu_ras_fencei`; no RTL change required. A flush/restore improvement is a candidate for a future release (`OI-09`); policy of record in A-05 |
| BPU-RISK-06 | Corner "mispredict + trap in the same cycle" | L | H | SVA/formal on redirect priority; directed trap tests; random programs with traps |
| BPU-RISK-07 | Benchmark-based performance evidence unavailable | H | L | Out of scope for this release: performance gate uses microbenchmarks and `bpu_stress` against the no-BPU baseline; published benchmark claims are reference only (`OI-01`, A-10) |
| BPU-RISK-08 | Simulator limitations (xsim 2023.2 target; SVA/coverage support may differ; Verilator is 2-state) | M | M | SVA/coverage in standard constructs; where a tool limitation blocks a construct, use a formal property + procedural equivalent and record it. **Owner 2026-12-21:** interim code coverage via xsim 2023.2 `--cc_type sbct`; FSM/MC-DC tool later (deferred, not waiver); Verilator numbers provisional |
| BPU-RISK-09 | Specification ambiguity (RAS policy, F18, queue parameterization, IBTB/rvi/rvclo semantics) | L | M | Open-issue log; design-owner decisions; documented assumptions; no silent assumptions |
| BPU-RISK-10 | Schedule/effort pressure | M | M | P1 prioritization; reuse of scripts/environment; incremental milestones; smoke gating |
| BPU-RISK-11 | Design baseline drift (results collected from a different tree/commit) | M | H | Verification runs only on a clean checkout of the baseline commit; commit hash recorded per run and checked by the flow (`BPU-RISK-17`) |
| BPU-RISK-12 | Coverage inflation / bins without attached checks | M | M | Coverage review: every bin mapped to a testpoint and checker; no coverage-only stimulus; waiver process |
| BPU-RISK-13 | Over-constrained formal assumptions (vacuous proofs) | M | H | Assumption review; cover traces; attempts to relax assumptions; vacuity checks |
| BPU-RISK-14 | Formal state-space blow-up at IFU integration | M | M | Prove block level first; bounded proofs with justification; assume-guarantee decomposition |
| BPU-RISK-15 | Performance measurement noise / non-determinism | L | M | Deterministic seeds, fixed flags, repeat runs, tolerance, validated workload outputs |
| BPU-RISK-16 | Coverage tooling unavailable (no SFC/`covergroup` support or no license) | M | M | Model is tool-independent; fallback = procedural bin counters/cover properties with identical definitions and mapped tests; mapping documented in the coverage report (`A-08`, `OI-08`) |
| BPU-RISK-17 | Wrong tree used for a regression (uncommitted changes present in a developer workspace) | M | H | Dedicated clean worktree/checkout of the baseline commit; flow records and checks the commit hash; no mixing of workspace results (`A-06`) |
| BPU-RISK-18 | Requirements/scope changes after plan approval cause rework | M | M | Change control: plan changes through a new revision; decision log maintained; work staged to keep edits local |
| BPU-RISK-19 | Backend: FPGA core-cluster measured 2026-12-25 (proposals/BACKEND.md); ASIC sign-off open | М / В | **Owner 2026-12-21: backend required for sign-off**; FPGA measurements done on fixed vs pre-fix RTL (durable logs), ASIC target/PDK/STA/power still required; functional clean regression alone is not sign-off |

---

## 14. Assumptions, Dependencies and Open Issues

| ID | Item | Owner | Status |
|---|---|---|---|
| `OI-01` | Benchmark-based performance verification: CoreMark is unsuitable for this design; Embench-IoT is deferred. Performance gate uses microbenchmarks and `bpu_stress`; `bpd_docs` benchmark numbers are reference targets | Verification | Deferred to a future release |
| `OI-02` | `SCR1_NO_DEC_STAGE` + BPU incompatibility (F18): excluded configuration, platform limitation | Design owner | Recorded |
| `OI-03` | Interrupt-driven redirection (timer/external) not generated by the environment | Verification | **Closed (P2) — Integrated in baseline; follow-up Integrated/Verified with documented limitations (`171a073`, carried in `71a681a`, C31F):** `c31.patch` + `c31f.patch` applied; ISS IRQ + vectored `mtvec` + `mtime`/IPIC16 model + TDU/trigger and error-injection (COVLINE, default off); 3 C31 + 5 C31F tests (`bpu_irq_{soft,ext,timer,vectored,timer_mtime,ipic,wfi,reset_pending}`) in 83/101 baseline: L2 83/83, ISA 56/56, dmem/imem 498/498, core 101/101, X 90/90, CFG-13 44/44. **Documented limitations:** NMI absent in SCR1 (architectural non-feature); debug entry/exit with pending IRQ unreachable in TB (no JTAG/DM driver, `tck=0`); store→IRQ at `MIE=1` timing-dependent (`exu2csr_take_irq = csr2exu_irq & ~exu_busy`), tests use `MIE=0`→`csrsi`. Owner acceptance of documented limitations remains; historical 58/72 integration validation (`C31INT_REPORT.md`) |
| `OI-04` | Block-level UVM environment (`tb/uvm/bp`), RM-01 and tests B01–B16 to be implemented | Verification | Implemented (M1/M2) |
| `OI-05` | Formal properties/miters (BHT, BTB, IBTB, RAS, steer classes, arbiter, IFU/EXU) to be implemented | Verification | Partial (M4); re-run 2026-12-25 on `f9eeb05` and again in `INT4` on `71a681a` (unchanged): leaf 59 covers, mut 4/4; EXU d4/d5 covers 32/32, mut 7/7; IFU d8 covers 17/17 depth 10, mut 2/2; PASSED bounded/small-config; FV-001..006/013 unbounded на малых конфигурациях; FV-014 extended; **FORMAL4:** default-size bounded PASS (BHT1024/BTB256/IBTB64 d3; EXU d4; IFU d1–d6; RAS4 unbounded), fix A formally proven (leaf flush unbounded 15/15, 2/2; EXU/IFU d6 + neg controls CAUGHT), variant B proposal BMC 38/38 (RTL unchanged); **FV-016 coherent learning + limitation (не закрыт, owner decision)**; **owner 2026-12-21 requires stronger:** default sizes unbounded (except RAS4), снять FV-016 limitation (EXU target compare), 4-state (FV-012); FV-014 unbounded/GSHARE, assumptions A-env-1..7/A-exu-1..5 open — §4.4 report, `formal/REPORT.md`, `proposals/FORMAL4.md` |
| `OI-06` | SVA suite (BPU-A-001..037) to be implemented | Verification | Implemented — **37 IDs** (BPU-A-001..036 + **BPU-A-037** for D-01; A-012 updated), **0 failures** in 101 coverage logs, L2 83/83, X 90/90 (carried from 87-run counts: A-037 suppressed=1455/steer=32861, fails=0; A-016 hits=1; A-028 exercised; A-035 closed — historical detail); COVLINE adds BPU-A-028 exception for IMEM-error fetch stop |
| `OI-07` | Final memory image compare and end-of-test memory compare to be implemented | Verification | Implemented (fixed RTL `71a681a`: full-trap L2 **83/83 + 56/56** memory images identical; TB-only fix `scr1_memory_tb_ahb.sv` for pipelined SIM_IRQ read; historical `171a073`: 69/69, 62/62, 58/58, 53/53) |
| `OI-11` | **D-01: baseline RTL BPU/IFU early safe-class BTB steer не подавлялся при входе в fetch-word с high half (`entered_high=1`) под I-side wait states** | Verification + design owner | **Fixed / Closed (verified) 2026-12-22/25** — RTL fix `7c15546` (`1 defect early`: `entered_high` under `SCR1_BP_BTB`, redirect/handshake branch `pc_new_i2[1] & ~imem_handshake_done`, `btb_steerable` gated by `~entered_high_ff`; 1 file, +29/−22), merged `b91cee9` (RTL == `bpd@7781aa6`; unchanged in `71a681a`); contract change (`safe`/`rvc_low` only when `~entered_high`; RM/A-012/A-037/FV-007/FV-014) approved 2026-12-22, integrated `f9eeb05`. Evidence clean regression 2026-12-25 (`proposals/INT4.md`): imem **498/498** (6×83, `bpu_overlap_rvi` 6/6), L2 83/83, core 101/101 → 709/962, A-037 fails=0, X 90/90, formal IFU BMC d8 PASS covers 17/17 mut 2/2; recovery `bpu_steer_rvc_misfetch` + special `bpu_overlap_rvi_imemwait0`; TB-only fix `scr1_memory_tb_ahb.sv` (pipelined SIM_IRQ read; RTL/ISS unchanged). History (pre-fix `bpd@8b25359`): imem 345/348 (`bpu_overlap_rvi` 3/6), proposal `d01fix` — `proposals/D01_FIX.md` historical, report §5.1 |
| `OI-12` | Остаточные coverage-бины | Verification | **Integrated** (cycle 6 `e08ca8d` + T-1/T-3 in `171a073`; COVLINE+COVTOG in `71a681a` and BINS2 in `0b76537` added 0 closed/0 new bins): current baseline `0b76537` 83 tests/101 runs: **709/962 = 73.70%**, Score 86.1011, **136 proposed / 117 remaining**, adjusted 85.84%; W-35/W-37 covered/removed by T-1; W-33 keep corrected rationale; **N-1/N-2/N-3 candidates: BINS2 (`0b76537`) — N-1 `rvc×p1×rviun_straddle` and N-2 `steer_misfetch×halfword` structurally unreachable under the contract (SMC only with `fence.i`, D-02 fix A); SMC without `fence.i` (outside contract) removes the barrier — diagnostics `bpu_smc_rvc_p1_nofence` hit=2, `bpu_smc_misfetch_half` hit=1 (with `fence.i` hit=0) only in `proposals/bins2_diag/` (NOT baseline); N-2 rationale corrected; recommendation: reclassify N-1/N-2 remaining→waiver; if approved: proposed 138 / remaining 115 / adjusted 709/824 = 86.04%; with N-3: 139/114/86.15%; baseline unchanged**; N-3 structurally unreachable — T-4; T-2 plan; `-a`-equivalent 712/962 (74.01%), 86.2763, CG-10 44/136, remaining 114, 86.20%; waivers not approved (owner: separate revised/minimized list) |
| `OI-13` | **D-02: stale BTB target after SMC + `fence.i`** (SMC-модификация кода) | Verification + design owner | **Fixed / Closed (verified) 2026-12-22/25** — RTL fix `7781aa6` (`2 flush table`: `btb_flush_i`, `valid_q <= '0` with priority over write; EXU `exu2ifu_fencei_o = exu_queue_vd & exu_queue.fencei_req`; IFU/top connections; 4 files, +31/−5), merged `b91cee9` (RTL == `bpd@7781aa6`; unchanged in `71a681a`); contract change (BTB flush on `fence.i`) approved 2026-12-22, integrated `f9eeb05` with mandatory UVM model `btb_flush`, formal updates, 3 SMC regressions `bpu_smc_btb*` 3/3 PASS and recovery `bpu_steer_rvc_misfetch`. Evidence clean regression 2026-12-25 (`proposals/INT4.md`): L2 83/83, imem 498/498, core 101/101 → 709/962, X 90/90, FORMAL4 fix A formally proven (leaf flush unbounded, EXU/IFU d6). **Open (M4):** FV-016 corrupt/non-SMC target limitation (variant B proposal only; RTL unchanged). History: CFG-01/06/15-03/15-21/15-22 FAIL pre-fix; `proposals/D02_FIX.md` historical |
| `OI-10` | M2 exit metric ambiguity: plan §12.1 says ≥95% for CG-01..07/09/11..13 without specifying xcrg `Coverage Score` (CP/cross average) vs explicit bin coverage; under approved waivers | Verification lead / owner | Open (decision); current evidence on `0b76537` (RTL/TB/tests unchanged == `71a681a`): **709/962 bins = 73.70%** (101 runs), adjusted **709/826 = 85.84%** with **136 proposed / 117 remaining**, xcrg Score **86.1011**; functional unchanged (0 closed/0 new); `-a`-equivalent 712/962 = 74.01%, 86.2763, CG-10 44/136, 114 remaining, adjusted 86.20%; **BINS2: N-1/N-2 structurally unreachable under contract — waiver candidates; if approved 138/115, adjusted 86.04%; +N-3 139/114/86.15%**; CG-10 30.1% default (M5); CG-09 matrix 31/34 |
| `OI-08` | Coverage implementation tooling: native SFC where available; procedural bin counters otherwise; **owner 2026-12-21: interim code-coverage tool xsim 2023.2 `--cc_type sbct`; FSM/MC-DC tool later (deferred, not waiver)** | Verification | **xsim flow implemented/run 2026-12-25 on `71a681a`: 101/101 PASS, 890 s; SCOPE 96.87/96.90/96.00/32.16%** (`proposals/XSIM_COV.md`, `INT4.md` §5; not rerun for COV_WAIT; historical `171a073`: 87/87, 701 s, SCOPE 94.36/91.86/94.67/6.99%); **FSM/MC-DC deferred**; **COV2: Verilator 5.055 143/143** (139 default + 4 wait-state; RTL 69.51/62.80/71.31/62.55; BPU 95.45/95.24/92.86/85.54; IFU 96.74/97.24/96.49/80.91; EXU 98.90/98.00/91.23/83.04; scope 97.36/97.21/94.00/83.56; targets §5.3 not met and proven unreachable in current scope — owner decision on target/waiver/exclusions needed); coverage-closing tests partially done (COVLINE/COVTOG + COV2); remaining debug/HDU, structural `q_full`/`discard_cnt`/1243/1301/1053, toggle structural/open |
| `OI-09` | RAS flush/restore on EXU redirect / `fence.i` | Design owner + verification | **Checked 2026-12-25 (done):** architectural correctness verified; stale RAS prediction corrected by EXU (`ras_hit`, `ras_miss=2`); no RTL change for correctness; test `bpu_ras_fencei` proposal (not in baseline); optional blanket flush tested, not adopted; flush/restore remains future-release quality item |
| `OI-14` | **C31/OI-03 follow-up** (vectored `mtvec` DUT test, `mtime` model, other IPIC inputs, NMI/debug/WFI/late-reset with pending IRQ, deterministic timing) | Verification + design owner | **Integrated/Verified with documented limitations in `171a073`, carried in `71a681a` (C31F)** — 5 tests + `mtime`/IPIC16/vectored `mtvec`; NMI absent in SCR1 (non-feature); debug entry/exit with pending IRQ unreachable in TB (no JTAG/DM, `tck=0`); `MIE=1` store→IRQ timing-dependent (tests use `MIE=0`→`csrsi`); **owner acceptance of documented limitations remains**; details `proposals/C31F.md`, `INT4.md` §3 |
| `OI-15` | **Backend** (synthesis, STA/timing, area, power) | Design owner + verification | **FPGA core-cluster measured 2026-12-25 (`proposals/BACKEND.md`; unchanged in `71a681a`; fixed vs pre-fix; durable logs); ASIC sign-off OPEN** — required for sign-off (owner 2026-12-21); no PDK/OpenSTA/SAIF; raw utilization/power reports not preserved, regenerate ~20 min |
| `OI-16` | **Code-coverage closure**: interim xsim flow (`--cc_type sbct`), directed/random tests to close toggle/IFU/EXU, FSM/MC-DC later tool, separate revised/minimized exclusion list | Verification + design owner | **Open** (owner 2026-12-21); **COV2 (`6e5aba7`): Verilator 143/143** (139 default + 4 wait-state) provisional (RTL 69.51/62.80/71.31/62.55; BPU toggle 85.54; IFU 96.74/97.24/96.49/80.91; EXU 83.04; scope 97.36/97.21/94.00/83.56); **§5.3 targets proven unreachable in current scope** — line ≥99 / toggle ≥90 in principle; branch ≥98 / expr ≥95 need debug/DM + TB warm reset; FSM 100% not measured (deferred, not waived); **owner decision on target/waiver/exclusions needed**; xsim 101/101 run 2026-12-25 (890 s; SCOPE 96.87/96.90/96.00/32.16%; not rerun for COV_WAIT); coverage-closing tests partially done — COVLINE/COVTOG + COV2 closed IFU line 450/branch 450/7 expr/4 toggle; remaining debug/HDU, structural `q_full`/`discard_cnt`/1243/1301/1053, toggle structural/open; exclusions not approved |
| `OI-17` | **Waiver/exclusion list**: **136 proposed / 117 remaining** at `0b76537` (W-35/W-37 covered/removed; W-33 keep corrected rationale; **BINS2: N-1/N-2 structurally unreachable under contract — waiver candidates, recommend reclassify remaining→waiver; if approved 138/115/86.04%; +N-3 139/114/86.15%**; N-3 candidate; T-2 plan; functional unchanged by COVLINE+COVTOG/COV2/BINS2); code-coverage exclusions (**COV2: §5.3 targets unreachable in current scope — owner target/waiver/exclusions decision needed**) and CFG-12 queue-2 waiver | Verification lead + design owner | **Open** — separate revised/minimized list required (owner 2026-12-21); review 118 keep/11 reclassify/9 drop→test prepared (recount for T-1); **not approved** |
| `OI-18` | **Final release sign-off**: clean-tree regression at release commit (after C31 limitation acceptance, formal stronger (M4: default-unbounded/FV-016/4-state), backend ASIC sign-off (FPGA measured 2026-12-25), coverage-closing tests/waiver approval + **§5.3 target/waiver/exclusion decision (COV2: targets unreachable in current scope)** + **N-1/N-2 waiver decision (BINS2)**; RAS check done 2026-12-25; xsim flow done 2026-12-25; T-1/T-3 integrated; COVLINE/COVTOG integrated 2026-12-25; COV2 integrated `6e5aba7`; BINS2 analysis `0b76537`), report review, document baseline hash | Verification lead + owner | **Open** — M7 NOT READY FOR SIGN-OFF; current clean regression carried from `71a681a` on `0b76537` PASS; codecov 143/143 |
Dependencies: xsim 2023.2 environment; SymbiYosys/Z3; microbenchmark images; clean checkout of the
baseline commit; design owner for specification decisions.

---

## 15. Schedule, Resources and Responsibilities

### 15.1 Roles

| Role | Responsibility |
|---|---|
| Verification lead | Plan ownership, coverage sign-off, waiver approval, status reporting |
| L1 block verification engineer | UVM predictor env, RM-01, block tests, block coverage (RM-02 dropped) |
| L2 core verification engineer | UVM core env, ISS lock-step, directed/random programs, sweeps |
| Formal engineer | BHT/BTB/RAS/arbiter/IFU properties, miters, proofs |
| Performance engineer | Microbenchmarks/synthetic performance, MPKI/IPC/cycles, baseline/reference comparison |
| Design owner | RTL fixes, specification decisions, waiver co-approval |

### 15.2 Effort estimate and schedule (8-week baseline; adjust at M1)

The schedule starts at plan release and assumes a clean checkout of `bpd@8b25359` and the xsim
2023.2 environment at M1. The estimate is a baseline and is adjusted at M1 if tooling or timing
differs.

| Phase | Weeks | Effort (person-days) | Deliverable |
|---|---|---|---|
| P0 Plan release & freeze | W1 | 3 | Released plan, open-issue decisions |
| P1 Block env + RM-01 + sequences | W1–W3 | 12 | `tb/uvm/bp` passing directed + block random; model validation |
| P2 Block coverage closure | W3–W5 | 8 | CG-01..07/09/11/12 closure; assertions on block |
| P3 Core-level expansion & random seeds | W1–W5 | 10 | ≥100 random seeds, traps, reset, memory image compare; UVM core coverage |
| P4 Formal | W2–W6 | 10 | All FV properties proven/bounded; assumptions reviewed |
| P5 Performance (microbenchmarks/synthetic) | W3–W7 | 10 | Microbenchmark/`bpu_stress` baseline and deltas, MPKI/IPC/cycles, target check |
| P6 Config matrix & regression automation | W5–W8 | 8 | CI/nightly, full matrix green, dashboard |
| P7 Coverage closure & sign-off | W7–W8 | 5 | Coverage report, waiver log, sign-off report |
| **Total** | **8 weeks** | **≈ 66 person-days** | |

Milestones: M1 end W2, M2 end W5, M3 end W5, M4 end W6, M5 end W7, M6 end W8, M7 end W8.

---

## 16. References

**Design and specification inputs**

1. RISC-V Unprivileged ISA Specification (RV32IMC).
2. SCR1 BPU design description: `scr1/README.md` and header `scr1/src/includes/scr1_arch_description.svh`
   at commit `8b25359` on branch `bpd` (committed; architecture, prediction points, components,
   configuration).
3. `scr1/bpd_docs/all_measurements.md`, `embench_suite.md`, `trace_accuracy.md`,
   `recommended_config.md` (committed measurement claims and configuration recommendations).
4. `scr1/src/includes/scr1_arch_description.svh` — configuration parameters and defaults.
5. `scr1/README.md` and upstream SCR1 documentation — base core behaviour.

**Methodology and verification-planning references**

6. A. Meyer, *Principles of Functional Verification*, Newnes/Elsevier, 2003 — verification goal,
   reference-model independence, coverage as a negative tool, nine-phase verification plan.
7. S. Vasudevan, *Effective Functional Verification*, Springer, 2006 — Ten Steps, test objects
   and tagging, directed/sweep/negative/random classes, hole analysis, sign-off statement.
8. A. B. Mehta, *ASIC/SoC Functional Design Verification*, Springer, 2018 — 13-point plan, SVA
   methodology, functional coverage, formal scoping, X checks.
9. P. James, *The Five-Day Verification Plan*, SNUG Boston 2000 — testbench list, categories
   (basic sanity / intentional / stress), plan structure.
10. B. I. Martínez Aceves, *Implementation and Evaluation of Branch Predictors on RISC-V*, ITESO —
   2 components × 3 mechanisms (direction/target; speculation/recovery/training), two-axis
    evaluation (accuracy vs hardware).
11. C. Spear, G. Tumbush, *SystemVerilog for Verification*; *UVM 1.2 User's Guide* — UVM
    components, constrained randomization, functional coverage constructs.
12. Y. Karabulut et al., *A Comprehensive Verification Platform for RISC-V based Processors*,
    DVCon Europe — branch-predictor verification flow with configurable predictor models, trace
    comparison and coverage.
13. lowRISC OpenTitan, *AES DV Document* (`hw/ip/aes/dv/README.md`) — industrial DV-document
    structure (goals, testbench architecture, stimulus strategy, coverage, self-checking,
    testplan).
14. Open reference predictor verification plan: *Adaptive Branch Prediction for a 64-bit RISC-V
    Processor — Verification plan and status* (`docs/verification.md`).

---

## Appendix A — Feature-to-test traceability matrix (summary)

Full testpoint definitions are in §4.2; test definitions in §4.3; coverage bins in Appendix B.

| Feature | Testpoints | Tests (L1/L2) | Coverage | SVA / Formal |
|---|---|---|---|---|
| F-001 BTFN decode/target | TP-001, TP-002 | T-B02, T-C01..C12 | CG-01/02/03 | A-015, FV-010 |
| F-002 static direction | TP-003 | T-B02, T-C01, T-C08 | CG-02/03 | — |
| F-003 BHT structure/index | TP-004, TP-005, TP-006 | T-B03, T-B11, T-C08 | CG-03, CG-07 | A-005/007/008, FV-001/002 |
| F-004 warm start/sat/valid | TP-006, TP-007, TP-068 | T-B03, T-B12 | CG-03 | A-005/006/008, FV-002 |
| F-005 dual read ports | TP-008 | T-B05, T-B11 | CG-01, CG-04 | A-012 |
| F-006 BHT training | TP-038, TP-039 | T-B03, T-B11, T-C08, T-C14..25 | CG-03 | A-023, FV-010 |
| F-007 BTB structure/fields | TP-013, TP-016 | T-B05, T-B07 | CG-01, CG-07 | A-009/010, FV-003 |
| F-008 BTB hit/tag | TP-013, TP-014, TP-015 | T-B05, T-B07, T-C09 | CG-07 | A-009, FV-003/005 |
| F-009 early steer | TP-017..TP-022, TP-080 | T-B05, T-B06, T-B08, T-B14..B16, T-C09 | CG-01, CG-04 | A-012/013/014/034..036, FV-007/014 |
| F-010 BTB training | TP-024..TP-028 | T-B05, T-B07, T-C09 | CG-03, CG-07 | A-011/024, FV-004 |
| F-011 head prediction | TP-009, TP-010, TP-012, TP-077 | T-B02, T-B05, T-B13, T-C01 | CG-02/13 | A-015/033, FV-010 |
| F-012 steer commit/misfetch | TP-022, TP-023 | T-B05, T-B08 | CG-02/04 | A-016, FV-007 |
| F-013 RAS structure | TP-029..TP-034, TP-037 | T-B04, T-C06, T-C10, T-C12 | CG-05 | A-019/020, FV-006 |
| F-014 RAS target/nesting | TP-031..TP-035 | T-B04, T-C06, T-C12 | CG-05 | FV-006 |
| F-015 RAS wrong-path | TP-036 | T-B08, T-B11, T-C06 | CG-05/06 | A-019 |
| F-016 EXU resolve/mispredict | TP-040..TP-042, TP-077 | T-B11, T-B13, T-C07, T-C12 | CG-03, CG-06, CG-13 | A-025/032, FV-010 |
| F-017 EXU priority | TP-021, TP-044, TP-067 | T-B08, T-B11, T-C14..25 | CG-06 | A-017, FV-008/009 |
| F-018 recovery | TP-043, TP-045, TP-046 | T-B08, T-C11, T-C14..25 | CG-06 | A-017/018/027 |
| F-019 traps/exceptions | TP-054, TP-070 | T-C26, T-C30 | CG-12 | A-026 |
| F-020 RVC/alignment | TP-047..TP-050, TP-028, TP-078, TP-079 | T-B06, T-B14, T-B15, T-C02..C05, T-C10 | CG-01/02/04/08 | A-034/035/036, FV-003/014 |
| F-021 IFU integration | TP-046, TP-049, TP-051, TP-052, TP-072 | T-B06, T-B08, T-C05, T-C27 | CG-08 | A-013/014/021/022, FV-011 |
| F-022 reset/init | TP-053, TP-057 | T-B01, T-B09, T-C29 | CG-11 | A-001..004, FV-012 |
| F-023 config/params | TP-055, TP-056, TP-060, TP-069 | T-P09, matrix runs | CG-09, CG-07 | — |
| F-024 non-interference | TP-043, TP-045, TP-061 | all L2 | — | A-026 |
| F-025 performance | TP-058, TP-059, TP-060 | T-P01..P09 | CG-10 | — |
| F-026 observability/replay | TP-063, TP-071 | T-B10, T-P06..P08 | CG-10 | A-030 (TP-063 — Implemented/Verified B10; TP-071 — open, profile counters) |
| F-027 IBTB indirect target | TP-073..TP-077 | T-B13, T-C07, T-C12 | CG-02/05/13 | A-031/032/033, FV-013 |
| F-028 RVIUN straddle steer | TP-078, TP-080 | T-B14, T-B16, T-C03 | CG-01/04/08 | A-034/036, FV-014 |
| F-029 RVCLO low-half steer | TP-079, TP-080 | T-B15, T-B16, T-C02, T-C05 | CG-01/04/08 | A-035/036, FV-014 |
| — (model validation) | TP-064 | model validation | — | **Implemented/Verified** — RM-01 mutation controls (`+BP_MODEL_MUTATE`; `proposals/MUT.md`); RM-02 offline dropped (scope note) |

## Appendix B — Coverage model detail (coverpoints and bins)

Detailed definitions (covergroup → coverpoints → bins / crosses). All bins are one-hit unless
stated; transitions are unordered unless noted; illegal bins are explicitly `ignore_bins`.

**BPU-CG-01 `cg_pred_fetch`** (sampled at each fetch prediction decision)
- `cp_instr_class` : {cond_rvi, cond_rvc, jal, cjal, cj, jalr, cjr, cjalr, non_ctrl} (9)
- `cp_pc_offset` : {aligned4, halfword2} (2)
- `cp_dir_pred` : {not_taken, taken} (2)
- `cp_btb_hit` : {miss, hit} (2)
- `cp_btb_safe` : {unsafe, safe} (2)
- `cp_dir_gate` : {cond_bht_taken, cond_bht_not_taken, cond_bht_untrained, jump, not_applicable} (5)
- `cp_steer` : {no_steer, steer} (2)
- crosses: `cp_instr_class × cp_dir_pred` (18), `cp_btb_hit × cp_btb_safe` (4),
  `cp_steer × cp_dir_pred` (4), `cp_pc_offset × cp_instr_class` (18)

**BPU-CG-02 `cg_head_predict`** (sampled at each queue-head prediction)
- `cp_head_class` : {cond_rvi, cond_rvc, jal, cjal, cj, jalr, cjr, cjalr} (8)
- `cp_head_dir` : {not_taken, taken} (2)
- `cp_head_src` : {btf_static, bht, ras, btb_cond, none} (5)
- `cp_steered` : {no, yes} (2)
- `cp_entered_high` : {no, yes} (2)
- `cp_head_action` : {no_redirect, redirect_taken, steer_commit, steer_misfetch} (4)
- crosses: `cp_head_class × cp_head_action` (32), `cp_steered × cp_head_action` (8),
  `cp_entered_high × cp_head_class` (16), `cp_head_src × cp_head_dir` (10)

**BPU-CG-03 `cg_resolve_train`** (sampled at each retired control transfer)
- `cp_class` : {cond_rvi, cond_rvc, jal, cjal, cj, jalr, cjr, cjalr, call, ret} (10)
- `cp_actual` : {not_taken, taken} (2)
- `cp_pred` : {not_taken, taken} (2)
- `cp_bht_state` : {untrained, 00, 01, 10, 11} (5)
- `cp_bht_next` : {warm_taken, warm_nt, inc_01_10, inc_10_11, dec_10_01, dec_01_00,
  sat_11_taken, sat_00_nt} (8)
- `cp_btb_action` : {none, allocate, update, keep} (4)
- `cp_mispred` : {none, direction, target, return, indirect} (5)
- `cp_ras_hit` : {na, hit, miss} (3)
- crosses: `cp_class × cp_actual` (20), `cp_class × cp_pred` (20),
  `cp_class × cp_mispred` (50), `cp_bht_state × cp_actual` (10),
  `cp_btb_action × cp_class` (40)

**BPU-CG-04 `cg_steer`** (sampled at each steer issue and its outcome)
- `cp_steer_issued` : {no, yes} (2)
- `cp_steer_class` : {btb_safe, rviun_straddle, rvclo_low, none} (4)
- `cp_outcome` : {commit, misfetch, aborted} (3)
- `cp_safe` (BTB safe class) : {unsafe, safe} (2)
- `cp_rvc` : {rvi, rvc} (2) ; `cp_pc1` : {0, 1} (2)
- `cp_queue_occ` : {0,1,2,3,4} (5) ; `cp_stall` : {none, imem_wait} (2)
- `cp_entered_high` : {0,1} (2)
- crosses: `cp_steer_class × cp_outcome` (12), `cp_rvc × cp_pc1 × cp_steer_class` (16),
  `cp_queue_occ × cp_steer_issued` (10), `cp_stall × cp_steer_issued` (4),
  `cp_entered_high × cp_steer_class` (8)

**BPU-CG-05 `cg_ras`** (sampled at each call/return and per-cycle RAS state)
- `cp_event` : {none, push, pop, push_and_pop} (4)
- `cp_depth_before` : {0,1,2,3,4} (5) ; `cp_depth_after` : {0,1,2,3,4} (5)
- `cp_call_kind` : {jal_x1, jal_x5, jalr_x1, jalr_x5, cjal, cjalr} (6)
- `cp_ret_kind` : {jalr_x1, jalr_x5, cjr_x1, cjr_x5} (4)
- `cp_overflow` : {no, yes} (2) ; `cp_underflow` : {no, yes} (2)
- `cp_wrong_path_update` : {no, yes} (2)
- crosses: `cp_call_kind × cp_depth_before` (30), `cp_ret_kind × cp_depth_before` (20),
  `cp_event × cp_depth_before` (20)

**BPU-CG-06 `cg_redirect`** (sampled at each redirect/exception event)
- `cp_reason` : {exu_dir, exu_target, exu_ret, exu_indirect, pred_head_taken, steer_misfetch,
  trap, flush} (8)
- `cp_priority` : {only_bpu, only_exu, exu_and_bpu} (3)
- `cp_target_align` : {halfword, word} (2)
- `cp_dist` : {<16, 16..255, 256..4095, >=4096} (4)
- `cp_pc_offset` : {0, 2} (2) ; `cp_queue_occ` : {0,1,2,3,4} (5)
- `cp_in_trap` : {no, yes} (2)
- crosses: `cp_reason × cp_priority` (24), `cp_reason × cp_target_align` (16),
  `cp_reason × cp_pc_offset` (16), `cp_reason × cp_queue_occ` (40)
- цикл 4: закрыты `exu_indirect×q4`, `trap×q0`, `trap×q4`, `flush×q1`, `flush×q3`,
  `steer_misfetch×{q2,q3}`; `(pred_head_taken,steer_misfetch)×q0` — proposed waiver
  (head-redirect требует `bp_instr_consumed ⇒ q_ocpd_h≥1` в целевом `CFG_RV32IMC_MAX`);
  remaining 2: `steer_misfetch×q4`, `steer_misfetch×halfword` (см. `bp_coverage.md`)

**BPU-CG-07 `cg_alias`** (sampled per branch site with concurrent aliasing)
- `cp_btb_same_idx_branches` : {1, 2, 3, >=4} (4)
- `cp_btb_hit_miss_by_tag` : {hit_tag, miss_tag} (2)
- `cp_bht_same_idx` : {1, 2, 3..4, >=5} (4)
- `cp_same_word_branches` : {1, 2} (2)
- `cp_addr_dist` : {<256, 256..1K, 1K..4K, >=4K} (4)
- crosses: `cp_btb_same_idx_branches × cp_btb_hit_miss_by_tag` (8),
  `cp_bht_same_idx × cp_btb_same_idx_branches` (16)

**BPU-CG-08 `cg_ifu_if`** (sampled per fetched/queued instruction and stall event)
- `cp_queue_occ` : {0,1,2,3,4} (5)
- `cp_fetch_state` : {idle, wait_imem, data} (3)
- `cp_stall` : {none, imem, dmem} (3)
- `cp_entered_high` : {0,1} (2) ; `cp_cross_word` : {no, yes} (2)
- `cp_pc_offset` : {0, 2} (2) ; `cp_flush_while_full` : {no, yes} (2)
- crosses: `cp_queue_occ × cp_entered_high` (10), `cp_stall × cp_flush_while_full` (6),
  `cp_pc_offset × cp_cross_word` (4)
- `x_stall_flush`: `imem×no`/`none×*` закрыты; `dmem×yes` — proposed waiver;
  `imem×yes` — remaining (не доказан структурно; max `q_ocpd_h=7` на redirect в
  `bpu_imemflush` под `+IMEM_STALL`)

**BPU-CG-09 `cg_config`** (sampled at test/config start and on config change)
- `cp_bpred` {off,on}; `cp_dynamic` {off,on}; `cp_ras` {off,on}; `cp_btb` {off,on}
- `cp_bht_size` {16,128,1024,4096}; `cp_btb_size` {16,64,256}; `cp_ras_depth` {2,4,8}
- `cp_queue_depth` {2,4}; `cp_ibtb` {off,on} (gshare excluded from this release)
- crosses: `cp_bpred × cp_dynamic` (4), `cp_bpred × cp_btb` (4), `cp_bpred × cp_ras` (4)

**BPU-CG-10 `cg_perf`** (sampled per benchmark run)
- `cp_workload` : {loops, pattern, callret, sort, mix, lfsr, stress, coremark, embench, isa} (10)
- `cp_mpki` : {0..5, 5..10, 10..25, 25..50, 50..100, >100} (6)
- `cp_delta_cycles` : {< -10%, -10..-5%, -5..0%, 0..+5%, > +5%} (5)
- `cp_ipc` : {<0.5, 0.5..0.7, 0.7..0.9, 0.9..1.0, >1.0} (5)
- crosses: `cp_workload × cp_delta_cycles` (50), `cp_workload × cp_mpki` (60)

**BPU-CG-11 `cg_reset_init`** (sampled per reset event)
- `cp_reset_kind` {por, warm}; `cp_stage` {early, mid, late}; `cp_state_before`
  {clean, trained, steered}; `cp_after` {clean, x_free}
- crosses: `cp_reset_kind × cp_stage` (6), `cp_stage × cp_state_before` (9)

**BPU-CG-12 `cg_err_neg`** (sampled per negative/illegal/trap event)
- `cp_illegal_class` {raw_zero, raw_all1, illegal_funct3, illegal_opcode} (4)
- `cp_misaligned` {target_2, other} (2)
- `cp_stall_kind` {imem_stall, dmem_stall, both} (3)
- `cp_trap_kind` {ecall, ebreak, illegal, fence_i} (4)

**BPU-CG-13 `cg_ibtb`** (sampled at each indirect-target query and training event)
- `cp_ibtb_class` : {indirect_jalr, indirect_cjr, indirect_cjalr, return, other} (5)
- `cp_ibtb_hit` : {miss, hit} (2)
- `cp_ibtb_priority` : {ras_wins, ibtb_wins, btb_wins, none} (4)
- `cp_ibtb_index_alias` : {1, 2, 3..4, >=5} (4)
- `cp_ibtb_target_var` : {1, 2, >=3} (3)
- `cp_ibtb_halfword_pc` : {aligned4, halfword2} (2)
- crosses: `cp_ibtb_class × cp_ibtb_hit` (10), `cp_ibtb_hit × cp_ibtb_priority` (8)

*Coverage-sampling note (CO-01)*: covergroups requiring internal predictor events (CG-01..CG-07,
CG-11, CG-12) are sampled by the core predictor monitor over the committed IFU/EXU; CG-09 is
sampled at test/config start; CG-13 at each IBTB query/training event. CG-08/CG-10 are sampled
at core level from the architectural stream + event taps. The L1 leaf environment contributes
unit checking and table compare, not a separate copy of these bins.

## Appendix C — SVA / formal property details (intent sketches)

| ID | Intent sketch (SVA-style) |
|---|---|
| BPU-A-001 | `assert property (@(posedge clk) disable iff(!rst_n) $past(!rst_n) \|-> bht_valid_o==0)` |
| BPU-A-009 | `btb_hit_o \|-> (btb_valid_q[idx] && btb_tag_q[idx]==tag(query_pc))` |
| BPU-A-012 | `steer_req \|-> hit && safe && dir_ok && fetch_hs && !exu_redirect` |
| BPU-A-017 | `exu_redirect \|-> !bp_redirect && !steer_req` |
| BPU-A-021 | `head_valid \|-> ifu_head_pc == instruction_pc_at_head` |
| BPU-A-023 | `train_valid \|-> $past(retire_valid && is_control_transfer)` |
| BPU-A-024 | `btb_upd_vd \|-> resolved_taken && is_direct_transfer` |
| BPU-A-025 | `mispredict == ((actual_taken != pred_taken) \|\| (actual_taken && actual_target != pred_target))` (with target-match masks for RAS/BTB) |
| BPU-FV-001 | Table equivalence miter: `rtl.next_state == model.next_state` for arbitrary stimulus (bounded/unbounded) |
| BPU-FV-008 | `exu_redirect -> next_redirect_target == exu_target` and predictor redirect suppressed |
| BPU-A-031 | `ibtb_hit_o \|-> (ibtb_valid_q[idx] && ibtb_tag_q[idx]==tag(query_pc))` |
| BPU-A-032 | `ibtb_upd_vd \|-> $past(retire_valid && is_indirect_jump)` with resolved target captured |
| BPU-A-033 | `ras_predict_vd \|-> head_is_return` and IBTB prediction only for non-return indirect hit |
| BPU-A-034 | `straddle_steer_arm \|-> (straddle_class && hit && fetch_hs && !exu_redirect)`; pending redirect applied at the next handshake |
| BPU-A-035 | `rvclo_steer_req \|-> (rvclo_class && hit && entered_high && fetch_hs && !exu_redirect)` |
| BPU-A-036 | `bp_straddle_squash \|-> (rd_advance == 3)` and `bp_rvclo_squash \|-> (rd_advance == 2)` |
| BPU-FV-013 | IBTB equivalence: RTL last-target cache equals independent model for arbitrary query/update sequences (bounded/unbounded) |
| BPU-FV-014 | Steer classes: arm/apply, per-class priority and commit/squash invariants equal model |

Full property text is maintained with the RTL testbench sources (`bp_assertions.sv`,
`bp_core_assertions.sv`) and the formal harness under `bpd_docs/formal/`; this table is updated
at each milestone.
