# SCR1 Branch Prediction Unit — Verification Plan

| | |
|---|---|
| **Document ID** | `SCR1-BPU-VP-001` |
| **Revision** | 1.1 (change order CO-01) |
| **Date** | 2026-12-17 |
| **Status** | Approved for execution — change order CO-01; project-owner sign-off requested at the next checkpoint |
| **Owner** | SCR1 BPU verification lead |
| **Classification** | Internal — Verification |

---

## 0. Document Control

### 0.1 Revision history

| Rev. | Date | Author | Change |
|---|---|---|---|
| 1.0 | 2026-12-17 | Verification | Initial release. |
| 1.1 | 2026-12-17 | Verification | Change order CO-01: L1 leaf-block unit boundary and integrated core predictor harness; predictor coverage sampling point; L1 test mapping. |

### 0.2 Approval

| Role | Name | Date |
|---|---|---|
| Author / verification lead | Verification BPU SCR1 | 2026-12-17 |
| Project owner (approval, Rev. 1.0) | SCR1 BPU owner | 2026-12-17 |
| Project owner (CO-01 sign-off, Rev. 1.1) | SCR1 BPU owner | 2026-12-21 — approved (owner confirmation) |
| Project owner (RU copy approval) | SCR1 BPU owner | 2026-12-21 — approved; `verification_plan_ru.md` committed |

Approval freezes the feature list (§2.9), the configuration matrix (§9) and the exit criteria
(§12) for the release. Changes after approval require a documented change order.

**CO-01 status:** approved by the verification lead on 2026-12-17 and applied to the execution
baseline in Rev. 1.1; the 2026-12-17 project-owner approval above applies to the Rev. 1.0 scope
(features, matrix, exit criteria). Project-owner sign-off for CO-01 (Rev. 1.1) was given on
**2026-12-21** (owner confirmation); the Russian copy (`verification_plan_ru.md`, Rev. 1.0
wording) is committed as approved. Scope decisions taken 2026-12-21 that change the Rev. 1.1
baseline are logged in `owner_decisions.md`.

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

- Synthesis, static timing, area/power closure (separate implementation stage; the plan only
  requires the design to be parameterizable and buildable in all matrix configurations).
- Silicon/board measurements (Nexys A7 numbers in `all_measurements.md` are targets of record, not
  reproduced in simulation; simulation targets are defined in §8.5).
- Caches, AHB/SoC interconnect, debug, and other non-predictor blocks except where they affect
  the predictor-visible interfaces.
- Interrupt-driven redirection: **C31/OI-03 интегрирован в baseline** (SIM soft/ext IRQ + timer
  mtimecmp pending + IPIC line0 в ISS/TB; 3 теста `bpu_irq_soft/ext/timer`; OI-03 closed, P2);
  baseline 58 тестов / 72 прогона. Ограничения: IPIC line0/level, `mtime` не моделируется,
  vectored `mtvec`/NMI/debug/WFI/late-reset с pending IRQ не проверялись (§5.1 отчёта, `C31INT_REPORT.md`).
- Formal proof of the full RV32IMC ISA (covered by the ISS lock-step regression and formal
  ISA-level work in the wider program).
- **gshare** index mixing (`SCR1_BP_GSHARE` is present in the header but commented out in this
  baseline) — disabled in this baseline; not verified in this release.
- **Benchmark-based performance verification** (CoreMark, Embench) — not part of this release:
  CoreMark is unsuitable for this design, Embench is deferred. The performance gate uses the
  microbenchmark and synthetic workloads of §8.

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
| **Fetch query / steer** | IFU → BTB; BTB → IFU | fetch PC, hit, target, safe, class, rvclo, stored BHT index; BHT fetch-side valid/taken; steer request; steer class (safe / rvc_low / rvi_unaligned); per-class steer markers and target-alignment flags; delayed straddle arm/apply; next fetch PC | Steer only on hit & steerable class & class gate (safe: always — **D-01/OI-11: baseline RTL нарушает для `entered_high=1` под I-side wait; проверенный proposal фикса: safe/rvc_low только при `~entered_high`, owner approval/change order required, coverage −3 бина**; rvc_low: entered_high; straddle: delayed arm/apply) & direction gate & fetch handshake & no EXU redirect; queue must not be flushed by a steer |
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
   (safe always — **D-01/OI-11: baseline RTL нарушает для `entered_high=1` под I-side wait; проверенный proposal фикса: safe и rvc_low только при `~entered_high`, owner approval/change order required; coverage delta −3 бина; §5.1**; rvc_low: `entered_high`; straddle: delayed arm/apply); direction gate satisfied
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
   target or sequential.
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
| A-03 | IRQ generation in the test environment | **Update (C31 integrated, OI-03 closed):** baseline env generates SIM soft/ext IRQ (`0xF0000200`/`0xF0000100`) and timer `mtimecmp` pending; ISS models `mip`/IRQ entry (ext>soft>timer), minimal IPIC line0; 3 IRQ directed tests `bpu_irq_soft/ext/timer`; synchronous exceptions are in scope |
| A-04 | BTB/IBTB data fields (tag/target) are not reset; gated by valid bits; BHT/RAS valid bits are reset | X-check and reset testpoints cover this |
| A-05 | RAS has no flush input in integration (`ras_flush` tied 0); speculative push/pop is not rolled back. Accepted limitation for this release: verification proves architectural correctness under arbitrary wrong-path and characterizes the return-prediction quality impact; a flush/restore mechanism on EXU redirect is a candidate for a future release (`OI-09`). RAS policy: push on full stack shifts entries and drops the oldest bottom entry; pop on empty shifts zeros and invalidates top; simultaneous push+pop replaces the top; flush clears the whole stack | Known limitation; covered by `BPU-TP-036`, `BPU-RISK-05` |
| A-06 | Source of truth is the committed state of branch `bpd` at commit `8b25359`; verification runs on a clean checkout of that commit and records the commit hash | Baseline hash recorded for every regression run; `BPU-RISK-11` |
| A-07 | Simulator: **xsim 2023.2** is the target simulator. Verilator 5.x may be used as an auxiliary open-source regression flow; it is not the reference for SVA/SFC/code coverage | SVA/coverage constructs restricted to standard SystemVerilog where tool support differs; `BPU-RISK-08` |
| A-08 | Coverage model (§5) is tool-independent. Where SFC/`covergroup` is supported, groups are realized natively; otherwise the same bins are collected as procedural bin counters/cover properties over the same definitions | Mapping documented in the coverage report; `BPU-RISK-16`, `OI-08` |
| A-09 | gshare (`SCR1_BP_GSHARE` present but commented out; `SCR1_BP_GHR_W` = 2) is disabled in this baseline and not verified in this release | Not in the configuration matrix |
| A-10 | Benchmark-based performance verification (CoreMark, Embench) is out of scope for this release; CoreMark is unsuitable for this design, Embench is deferred. Performance gates use microbenchmarks and synthetic workloads (§8); claims in `bpd_docs/` are reference targets | `BPU-RISK-07`, `OI-01` |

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
| BPU-F-009 | BTB early fetch steer for the safe class under hit/safe/direction-gate/handshake/no-redirect; no flush; steered marker | P1 | README, BTB |
| BPU-F-010 | BTB training: allocate/update on retired taken direct transfers only (cond/jal/c.jal/c.j); correct fields incl. safe/is_cond/rvclo/bht_index; no entry for returns/indirect/not-taken | P1 | README, EXU |
| BPU-F-011 | Head-of-queue prediction and late redirect with flush: BTFN target, BHT direction, RAS return target, IBTB indirect target; source priority RAS > IBTB > BTFN/BHT | P1 | README, IFU |
| BPU-F-012 | Steer commit (no flush) and steer misfetch (flush to sequential) at head | P1 | README, IFU/BTB |
| BPU-F-013 | RAS: depth-4 LIFO; push on call (x1/x5, jal/jalr/c.jal/c.jalr), pop on return (jalr/c.jr x1/x5) | P1 | README, RAS |
| BPU-F-014 | RAS predicted return target at head; nested calls/recursion; overflow/underflow policy | P1 | README, RAS |
| BPU-F-015 | RAS behaviour under wrong-path/redirected fetch and the absence of a flush input | P1 | README, RAS/IFU |
| BPU-F-016 | EXU resolution: actual direction/target; mispredict detection (direction, target, return, indirect); correct-target mask rules for RAS/BTB/IBTB | P1 | README, EXU |
| BPU-F-017 | EXU redirect priority over predictor redirect/steer in the same cycle | P1 | README, EXU |
| BPU-F-018 | Recovery: correct resume PC for taken/not-taken/RVC size; no architectural side effects; no duplicate/missing instruction | P1 | README, EXU |
| BPU-F-019 | Traps and exceptions: predictor does not disturb trap flow; no training from trapping instructions; redirect priority vs exception | P1 | ISA, README |
| BPU-F-020 | RVC and alignment: compressed transfers, halfword-aligned instr/targets, straddle across fetch word, entered-high, `safe` and `rvclo` class rules | P1 | README, ISA |
| BPU-F-021 | IFU integration: shadow PC, queue metadata, flush, entry at upper halfword, fetch queue depth 2/4, stall/backpressure | P1 | README, IFU |
| BPU-F-022 | Reset and initialization: clean state, X-free outputs, warm/cold reset during operation | P1 | design |
| BPU-F-023 | Configuration/enable matrix and parameterization: any valid combination of the seven enable switches, BHT/BTB/IBTB/RAS sizes, queue depth (2/4); gshare excluded | P1 | README, config |
| BPU-F-024 | Non-interference: predictor never changes architectural state; architectural equivalence with baseline core | P1 | ISA |
| BPU-F-025 | Performance: cycles, IPC, MPKI; reduction vs no-BPU; claims reproduced | P2 | bpd_docs |
| BPU-F-026 | Observability: optional profile/trace counters consistent with the architectural stream | P3 | design/tools. **B10 trace/replay implemented/verified (Integrated in baseline):** core `+BP_TRACE` leaf-port trace + L1 `bp_trace_replay`, PASS на 6 трассах, negative controls FAIL rc=1, baseline core 72/72/707-962/+0 бинов, X 64/64 — BPU-T-B10/TP-063. **Остаётся open:** optional profile counters (TP-071, P3; не реализованы) |
| BPU-F-027 | IBTB: 64-entry directly-mapped tagged last-target cache for non-return indirect transfers (halfword-granular index/tag); head-side target prediction with RAS priority; trained at retire with resolved target; wrong-target recovery via EXU | P1 | IBTB spec |
| BPU-F-028 | RVIUN: predecode early steer for 32-bit transfers crossing a fetch-word boundary (straddle, `pc[1]=1`); delayed arm/apply redirect, target-alignment flag, commit skip of co-resident fall-through half (`+3`) | P1 | RVIUN spec |
| BPU-F-029 | RVCLO: predecode early steer for compressed transfers in the lower half of the fetch word (`pc[1]=0`), gated by the fetch-side entered-high alignment check; per-halfword steer marking, commit skip (`+2`), alignment | P1 | RVCLO spec |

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
| `bp_assertions`, `bp_core_assertions` | L1/core SVA BPU-A-001..036 + cover counters | Implemented (M2) |
| `prog_if`, `rip_if`, `retire_agent` | L2 program driver (preload or `prog_if` with reset hold), retire monitor, `a0` gate | Implemented (M2) |
| `dpi_iss` / ISS | L2 architecture reference | Implemented full-trap CSR/trap extension (M3); legacy mode preserved for UVM |
| `sim/bpu_l2` scripts + `l2_compare.py` + `mem_compare.py` | L2 strict lock-step, trap-tail, memory-image compare | Implemented (M2/M3) |
| `gen_bpu_random.py` | Random program generator | Available |
| `run_l2_sweep.sh` | Data wait-state sweep (6 patterns × programs) | Implemented (M3) |
| `run_xsim_full.sh` | xsim/full-regression wrapper | Pending (M6/M7) |
| `run_perf.sh`, `perf_metrics.py` | M5 microbenchmarks P01–P05 + BPU-off P08 | Implemented (M5 in-scope); CG-10 partial; P06/P07 out, P09 deferred |
| `run_cfg.sh`, `run_cfg_cg09.sh` | Config matrix 52 configs + CG-09 core UVM merge | Implemented (M6): 52/52 configs PASS on the current 58-test set (C31-baseline data commit `6382ef0`, RTL identical; CFG-01/02/09/12 58/58, CFG-13 28/28, 208 s, `failures=0`, `micro_bad=0`, `repeat_match=yes`); CG-09 13/13 PASS, config-matrix merged 31/34 (3 structural proposed waivers). Historical: cycle-6 `e08ca8d` (55/69), 53-test re-run `20dada3`/`0d7c20a` (52/52, 53/53, 25/25) |
| `run_codecov.sh`, `codecov_report.py` | Verilator code coverage (line/branch/expr/toggle) | Implemented (M6): 114/114 L2 (58 BPU + 56 ISA, C31-baseline data commit `6382ef0`; 2m12s); C31 IRQ tests closed +23 RTL line / +28 branch / +25 expr / +283 toggle; targets not met (BPU toggle 49.70%, IFU 74.71%, EXU expr 81.91% / toggle 76.81%, scope expr 87.00% / toggle 64.78%); FSM/MC-DC not measured; waiver candidates not approved. Historical: 111/111 (55 BPU) at `c1f4793`/`e08ca8d`; 109/109 (53 BPU) at `20dada3`/`0d7c20a` |
| `bpu_checker`, `bpu_cov` (white-box) | Diagnostic internal checker and coverage counters | Diagnostic only, not gates |
| `bpu_coverage` / black-box scenario coverage | Core-level coverage of control-flow scenarios | Auxiliary diagnostics |
| Formal miters (`bpd_docs/formal`) | L4 FPV (BHT/BTB/RAS/IBTB/arbiter/IFU/EXU) | Partial M4: leaf FV-001..006, FV-013 proven unbounded (small configs; RAS 2/4/8); FV-012 leaf + bounded IFU/EXU reset; target-config IFU FV-007/008/009(IFU)/011/014 bounded PASS depths 6..10 (covers 13/13 depth 10); **FV-010 bounded PASS** (EXU harness depth 4/5, covers 29/29, 5/5 mutations; not unbounded) + EXU-side FV-009/F-018/F-019; earlier depth-8 counterexample = incoherent-training artifact (A-env-7); F18 config counterexample excluded; default sizes/4-state/FV-016/F-014 safe-class open |
| SVA bind (`bp_bind`, `core_bind`) | L3 assertions | Implemented: `bp_assertions.sv`, `bp_core_assertions.sv` (M2) |
| `bp_cov_pkg` + `run_cov.sh` | Full 13-CG coverage model and xcrg merge | Implemented (model + merge); closure/waivers pending M2/M6 |
| `run_isa.sh`, `build_isa_tests.sh` | 56 ISA pretests (full-trap lock-step + memory) | Implemented (M3): 56/56 PASS (re-confirmed on C31-baseline: 31 s, 14 592 instr, 68 trap, 56/56 memory, build `89154fe`/data commit `6382ef0`) |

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
| BPU-TP-063 | P2 | F-026 | Trace-driven replay of real pipeline traces matches model logs | T-B10 | CG-01..08 | **Implemented / Verified (Integrated in baseline):** `bp_trace_replay` PASS на 6 core-трассах (`bpu_callret_kinds` 622 цикла: 5927 output checks/0 mism, scoreboard 8068/0, tables 2604+2604/0; `bpu_ras`/`bpu_ibtb`/`bpu_wrong_path_ras`/`bpu_trap`/`bpu_print`); negative controls FAIL rc=1; интеграционная регрессия: L1 9/9, core 72/72 → 707/962/85.8847/138/117/+0 бинов, X 64/64; `B10.md`, `proposals/B10INT.md` |
| BPU-TP-064 | P1 | — | Reference-model sensitivity: injected model mutations are caught by scoreboard | model validation | — | **Implemented / Verified (TP-064; RM-01 mutation controls):** L1 scoreboard `+BP_MODEL_MUTATE=<kind>` (negative-control only; default off, absent/`none` = PASS) injects one fault into RM-01 or its expected-table copy. Per-block kinds: `bht`→`bp_loop_directed` 20 mismatches (also pattern 68, random 23); `btb`→loop 2 / alias 8; `ibtb`→alias 4; `ras`→callret 21 (also random 287); `btfn`→loop 4 / pattern 2; all rc=1, `UVM_ERROR>0`, `model_fault_hits>0`. Table-compare kinds (`table_bht`/`table_btb`/`table_ibtb`/`table_ras`): per-cycle outputs unchanged; end-of-test compare catches 1 mismatch each (e.g. `table_bht`→loop `BHT state sat[64] dut=00 exp=01`; `table_ras`→random `RAS state ra[0] dut=00000fbc exp=00000fb8`). Independence: mutation of an unexercised block passes (`bht`/`btb`/`btfn` on callret; `ibtb`/`ras` on loop); `+BP_MODEL_MUTATE=none`/absent = 0 mismatches. Existing evidence: formal leaf 4/4, EXU 7/7, IFU 2/2 mutations, ISA comparator 12 negative controls, SVA 3 manual RTL mutations. **RM-02 offline (`bpsim`) dropped by user — out of scope; RM-01↔RM-02 cross-model not performed / not applicable.** L1 baseline 9/9 PASS, core representative 3/3 PASS (same cycles/checks/bins), +0 bins, RTL unchanged; `proposals/MUT.md` (durable); historical validation patch `/home/toast/pvo_mut/mut.patch`. |
| BPU-TP-065 | P2 | F-012/F-020 | Back-to-back branches/consecutive words; two transfers in same fetch word | T-B05, T-B06 | CG-07/08 |
| BPU-TP-066 | P2 | F-009/F-012 | Branch immediately after redirect; redirect to a branch | T-B08, T-B11 | CG-06/08 |
| BPU-TP-067 | P1 | F-017 | Simultaneous steer + predictor redirect + EXU redirect priority | T-B08, T-B11 | CG-06 |
| BPU-TP-068 | P2 | F-004/F-006 | Long loops / counter saturation over many iterations | T-B12, T-P01 | CG-03 |
| BPU-TP-069 | P1 | F-023 | Aliasing stress under long random (BHT index and BTB index/tag collisions) | T-B07, T-B12, T-C09 | CG-07 |
| BPU-TP-070 | P2 | F-019/F-021 | Negative/illegal encodings and malformed block-level handshakes | T-C26, T-B12 | CG-12 |
| BPU-TP-071 | P3 | F-026 | Performance counters monotonic and consistent with retired stream | T-P06/P07/P08 | CG-10 | **OPEN:** optional profile counters не реализованы (B10 trace/replay закрывает только trace-часть F-026; см. BPU-TP-063) |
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
| BPU-T-B10 | `bp_trace_replay` | pipeline trace captured from core simulation replayed into predictor model and DUT; logs and table contents compared | F-026, DVCon-style | RM-01 (RM-02 dropped) | CG-01..08 | P2 | **Implemented / Verified — Integrated in baseline** (baseline commit `8544964`; validation worktree `/home/toast/pvo_b10int` at `53720a1` historical; `b10.patch` historical artifact, `B10.md`, `proposals/B10INT.md`): core `+BP_TRACE` (opt-in, `TB_BP_CORE_SVA_FULL`/CFG-01) захватывает pre-edge update/rst + post-edge query/outputs leaf-портов `PIFU.i_bht/i_btb/i_ibtb/i_ras/i_bpred` + финальные таблицы BHT 1024/BTB 256/IBTB 64/RAS 4; L1 `bp_trace_replay` (новый `bp_trace_pkg.sv`, `+BP_TRACE`, `+BP_TRACE_MUTATE`/`b10_mutate_trace.py`) — PASS: outputs/scoreboard/tables 0 mismatches на 6 трассах; negative controls `output`/`table_bht|btb|ibtb|ras` FAIL rc=1; интеграционная валидация: L1 8/8 регрессия + replay (9/9), capture 3/3 (трассы побитно идентичны B10), core 72/72 без trace (707/962, 85.8847, 138/117, +0 бинов; trace-on=off), X-sweep 64/64 (+L1 130/0); full package `integrated_c31.patch` apply-check OK; full package 62/77 PASS (L2 62/62, core 77/77 → 707/962, 85.8847, 138/117, +0 бинов, X 69/69, replay 5/5 на combined RTL) — `proposals/B10INT.md`); ограничения: full all-on only, X санитизация/маскирование, mid/late reset с trace не проверялись, leaf blocks/tables (не IFU control/архитектурный поток), trace-файлы в патч не включены; L1 +1 тест, core 58/72 не меняется; TP-064 implemented/verified (RM-01 mutation controls); RM-02 offline (`bpsim`) dropped by user — scope note; TP-071 profile counters остаются open |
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
| BPU-T-C27 | wait-state sweep | 58 programs × 6 dmem patterns + 55 × 6 imem patterns (full; ранее 53×6 full, 48×6 + 4×6 subset) | F-021/024 | ISS lock-step | P1 | Implemented (cycle 6; C31-baseline re-run, build `89154fe`/data commit `6382ef0`): **dmem 348/348** (6×58) + **imem 345/348** full 6×58 (57/58 тестов × 6 = 342/342; `bpu_overlap_rvi` FAIL 3/6: `55555555`, `AAAAAAAA`, `00000000` — **подтверждённый дефект baseline RTL D-01/OI-11** (safe-class BTB steer не подавляется при `entered_high=1` под I-side wait; `scr1_pipe_ifu.sv:1059`; BPU-off CFG-02 PASS; RTL не исправлялся — design-owner fix/decision; не waiver); новые тесты `bpu_straddle_pair`/`bpu_misfetch_q4` проходят все 6 паттернов (включая 3 проблемных) — D-01 affected tests = `bpu_overlap_rvi` only; previously 315/318 (6×53, 52/53×6=312/312), 288/288 (6×48) + 24/24 (6×4) full-trap + memory; I-side TB `imem_hready` fix (`1d5d84d`); core `+IMEM_STALL` PASS, A-028 hold exercised; `x_stall_flush imem×yes` остаётся remaining — [`verification_report.md`](verification_report.md) §4.6.4 |
| BPU-T-C28 | UVM core env | directed/random programs through UVM env | all | ISS scoreboard | P1 | Implemented (cycle 6; C31 integrated — 3 IRQ tests, data commit `6382ef0`/build `89154fe`): **58 programs (46 directed + 12 random)** verified in core UVM/coverage (**72 прогона**: 54 обычных + 18 специальных, **63 уникальных hex** = 57 BPU non-stress + 6 benchmark) + L2 full-trap (**58/58**); cycles 2/4/5 added `bpu_alias_mix`, `bpu_jalr_static`, `bpu_wrong_path_ras`, `bpu_rvclo_odd`, `bpu_misfetch_rvi`, `bpu_redirect_prio`, `bpu_trap_p2`; cycle 3 I-side wait specials; cycle 4 added `bpu_redirect_occ` (exu_indirect×q4, flush×q1/q3), `bpu_trap_q0` (trap×q0), `bpu_trap_q4` (trap×q4), `bpu_misfetch_occ` (steer_misfetch×q2/q3); cycle 5: `bpu_overlap_rvi` (CG-03 update×{cond_rvi,jal,call}; CG-04 rvi×p1×btb_safe), model fix `f2_high` (CG-02 77/77), 6 on-бенчмарков; cycle 6: `bpu_straddle_pair` (CG-04 `rvi×p0×rviun_straddle` hit=2, `rvc×p0×rviun_straddle` hit=1), `bpu_misfetch_q4` (CG-06 `steer_misfetch×q4` hit=16); C31: `bpu_irq_soft/ext/timer` (F-019; +0 бинов); merged **707/962 = 73.49%**, xcrg Score **85.8847**, 138 proposed waivers, **117 remaining**, adjusted **707/824 = 85.80%**; CG-02/03 100%, **CG-04 66/74 (89.2%, score 94.35; adjusted 66/67 = 98.5%)**, **CG-06 96/122 (78.7%, score 89.32; adjusted 96/97 = 99.0%)**, CG-08 36/39, CG-09 12/34 default-run (config-matrix 31/34), CG-10 41/136 (`-a` 44/136; off-union 59/136 = `-a` 73 on + 8 off, off-only 25/136, default 72 on + 8 off = 57/136); remaining (CG-04 1, 06 1, 08 1, 09 19, 10 95); C29 sim closed; C31 integrated/closed |
| BPU-T-C29 | 4-state X run | programs in xsim (4-state), X monitor | F-022 | X monitor | P1 | Implemented (cycle 6; C31-baseline re-run, build `89154fe`/data commit `6382ef0`): `run_x4.sh`/`bp_x_leaf_tb.sv`/`x4_core_hook.svh`; L1 X-bench 130/0; core all-on **64/64** (57/58 tests, `bpu_stress` excluded; build `89154fe`/data commit `6382ef0`), **1 437 492 X-check**, 117 007 instr, 145 099 cycles, injection 145 251 cycles, xfail=0; CFG-14 executed; formal 4-state (FV-012) open — [`x4_xcheck.md`](x4_xcheck.md) |
| BPU-T-C30 | trap/exception directed | branch+trap/ecall sequences, epc/cause, no training | F-019 | ISS lock-step | P1 | Implemented (bpu_trap + 56 ISA traps + ebreak/illegal/misaligned directed) |
| BPU-T-C31 | interrupt tests | timer/external interrupt during prediction | F-019 | ISS lock-step | P2 | **Implemented / Integrated (OI-03 closed; `proposals/c31.patch` применён; baseline 58 тестов / 72 прогона):** ISS IRQ model (тихий вход, приоритет ext>soft>timer, IPIC line0) + `bpu_irq_soft/ext/timer`; full re-baseline: L2 **58/58**, ISA **56/56**, imem 345/348, dmem 348/348, core **72/72** → **707/962 (+0 бинов, score 85.8847)**, X **64/64**, CFG **52/52** (CFG-13 28/28), CG-09 31/34, codecov 114/114; L2 3/3 на combined fixed RTL (ранее); IPIC/timing caveat; A-03 update — SIM/IPIC IRQ generation в baseline |
| BPU-T-C32 | mid-run / late reset test | reset injected during active loop or after program completion | F-022 | ISS/PASS | P2 | Implemented hooks `+MID_RESET_AT_CYCLE/LEN` (`bpu_reset_early/trained/steered/midclean`) и **`+LATE_RESET_AT_END`** (`bpu_late_trained=bpu_fencei`, `bpu_late_steered=bpu_safe`); CG-11: `late`, `warm×late`, `late×trained`, `late×steered` закрыты; `late×clean` — proposed waiver (20/25 covered, 0 remaining) |
| BPU-T-P01 | `loops` benchmark | 3 nested loops | F-025 | cycles/MPKI | P2 | Implemented (M5, performance.md) |
| BPU-T-P02 | `pattern` benchmark | periodic outcomes | F-025 | cycles/MPKI | P2 | Implemented (M5, performance.md) |
| BPU-T-P03 | `callret`/`fib` benchmark | call/return-heavy | F-025 | cycles/MPKI | P2 | Implemented (M5, performance.md) |
| BPU-T-P04 | `sort` benchmark | data-dependent branches | F-025 | cycles/MPKI | P2 | Implemented (M5, performance.md) |
| BPU-T-P05 | `mix`/`lfsr` benchmark | mixed/noisy patterns | F-025 | cycles/MPKI | P2 | Implemented (M5, performance.md) |
| BPU-T-P06 | CoreMark | standard benchmark (CRC/iterations) | F-025 | cycles/MPKI | P2 | Out of scope (this release) |
| BPU-T-P07 | Embench-IoT (16) | standard benchmark suite | F-025 | cycles/MPKI | P2 | Deferred |
| BPU-T-P08 | BPU-off baseline | same benchmarks with `SCR1_BPRED_EN` undefined | F-023/025 | cycles/MPKI | P1 | Implemented (M5, build-local RTL copy) |
| BPU-T-P09 | config sweep | recommended/min/max sizes across benchmarks | F-023 | cycles | P3 | Partial: CFG-01/02/09/10/11/12 microbenchmark sweep in `config_matrix.md`; full P09 deferred |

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

### 12.3 Waiver process

A waiver records: ID, item (bin/line/assertion/property/testpoint), justification, evidence
(proof/unreachable argument/project decision), approver (verification lead + design owner for
functional/architectural waivers), expiry milestone. Waivers are reviewed at each milestone and
must not be used to bypass an S1/S2 defect.

---

## 13. Risk Register

| ID | Risk | Prob. | Impact | Mitigation / owner |
|---|---|---|---|---|
| BPU-RISK-01 | Reference predictor model wrong or shares RTL assumptions | M | H | Independent model from spec; validate with known-answer and mutation (model bugs must be caught; TP-064 `+BP_MODEL_MUTATE` controls); RM-01↔RM-02 cross-check **not applicable — RM-02 offline (`bpsim`) dropped by user scope decision**; owner: verification |
| BPU-RISK-02 | Commit-stream comparison misses memory/CSR side effects | L | H | Final memory image compare; ISS memory model; directed store/trap tests; formal non-interference properties |
| BPU-RISK-03 | Block stimulus unrepresentative of real pipeline timing | M | M | Pipeline-emulating driver, wrong-path window/latency; trace-driven replay from core simulation (DVCon-style) |
| BPU-RISK-04 | RVC/straddle/IBTB/steer-class corners hard to hit | M | H | Directed list (TP-047..TP-050, TP-073..TP-080), generator with alignment/encoding/steer-class constraints, dedicated bins (CG-04/13), formal on alignment/steer rules |
| BPU-RISK-05 | RAS desync on wrong-path fetch (no flush input) | H | M | Accepted limitation for this release: no RTL change. Verification proves architectural correctness under arbitrary wrong-path/redirect in directed/random and core lock-step tests and characterizes the return-prediction quality impact (TP-036); a flush/restore improvement is a candidate for a future release (`OI-09`); policy of record in A-05 |
| BPU-RISK-06 | Corner "mispredict + trap in the same cycle" | L | H | SVA/formal on redirect priority; directed trap tests; random programs with traps |
| BPU-RISK-07 | Benchmark-based performance evidence unavailable | H | L | Out of scope for this release: performance gate uses microbenchmarks and `bpu_stress` against the no-BPU baseline; published benchmark claims are reference only (`OI-01`, A-10) |
| BPU-RISK-08 | Simulator limitations (xsim 2023.2 target; SVA/coverage support may differ; Verilator is 2-state) | M | M | SVA/coverage in standard constructs; where a tool limitation blocks a construct, use a formal property + procedural equivalent and record it |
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

---

## 14. Assumptions, Dependencies and Open Issues

| ID | Item | Owner | Status |
|---|---|---|---|
| `OI-01` | Benchmark-based performance verification: CoreMark is unsuitable for this design; Embench-IoT is deferred. Performance gate uses microbenchmarks and `bpu_stress`; `bpd_docs` benchmark numbers are reference targets | Verification | Deferred to a future release |
| `OI-02` | `SCR1_NO_DEC_STAGE` + BPU incompatibility (F18): excluded configuration, platform limitation | Design owner | Recorded |
| `OI-03` | Interrupt-driven redirection (timer/external) not generated by the environment | Verification | **Closed (P2) — Integrated in baseline (`proposals/c31.patch` применён; baseline 58 тестов / 72 прогона):** ISS IRQ model (тихий вход, приоритет ext>soft>timer, IPIC line0) + 3 directed-теста `bpu_irq_soft/ext/timer`; full re-baseline: L2 58/58, ISA 56/56, imem 345/348, dmem 348/348, core 72/72, 707/962 (+0 бинов), X 64/64, CFG 52/52 (CFG-13 28/28), CG-09 31/34, codecov 114/114; combined fixed RTL L2 3/3 (ранее); IPIC line0 (SCR1_IPIC_EN) и store→IRQ timing caveat; A-03 update — SIM/IPIC IRQ generation в baseline; `C31INT_REPORT.md` |
| `OI-04` | Block-level UVM environment (`tb/uvm/bp`), RM-01 and tests B01–B16 to be implemented | Verification | Implemented (M1/M2) |
| `OI-05` | Formal properties/miters (BHT, BTB, IBTB, RAS, steer classes, arbiter, IFU/EXU) to be implemented | Verification | Partial (M4): leaf FV-001..006/013 proven (RAS 2/4/8); IFU FV-007/008/009(IFU)/011/014 bounded PASS depth 6..10, covers **17/17**, IFU mutations 2/2; EXU FV-010/FV-016/FV-009/F-018/F-019 bounded PASS depth 4/5, covers **32/32**, mutations **7/7**; FV-014 extended (safe/rvclo/straddle commit, EXU>commit); **FV-016 coherent direct-target learning PROVEN bounded + limitation witness (EXU не сравнивает corrupt target) — не закрыт, owner decision/waiver BPU-A-025/F-016; limitation эмпирически подтверждён SMC-репро D-02/OI-13 (SMC+`fence.i` stale BTB target)**; default sizes/4-state/FV-014 unbounded/GSHARE/FV-009 composition/A-env-1..7/A-exu-1..5 open |
| `OI-06` | SVA suite (BPU-A-001..036) to be implemented | Verification | Implemented (36 IDs, 0 failures) |
| `OI-07` | Final memory image compare and end-of-test memory compare to be implemented | Verification | Implemented (full-trap L2: **58/58 + 56/56** memory images identical; historical 53/53 + 56/56) |
| `OI-11` | **D-01 (S2): baseline RTL BPU/IFU early safe-class BTB steer не подавляется при входе в fetch-word с high half (`entered_high=1`) под I-side wait states** — `scr1_pipe_ifu.sv:1059`: `btb_steerable = btb_safe_fetch \| (btb_rvclo_fetch & ~entered_high_ff)` (у safe нет `~entered_high_ff`, а `entered_high_ff` компилируется только под RVCLO). При stall handshake слова `0x2000` сдвигается, `~pc_new_req_i2` не маскирует `btb_steer_req`, safe-steer уводит fetch на цель low-half ветви вместо слова `0x2004`; high-half RVI на `0x2002` собирается из чужого слова. Подтверждено: `bpu_overlap_rvi` FAIL 3/6 imem (`55555555`/`AAAAAAAA`/`00000000`), imem **345/348** full 6×58 (57/58 тестов ×6 = 342/342; новые тесты `bpu_straddle_pair`/`bpu_misfetch_q4` и C31 `bpu_irq_*` проходят все 6 паттернов; affected tests = `bpu_overlap_rvi` only); минимальный набор BTB+BHT (CFG-15-21 FAIL; CFG-05/06/07/08 PASS; BPU-off CFG-02 PASS); core xsim `+IMEM_STALL` FAIL; cycle-trace; не TB/ISS/тест; контракт §2.2/§2.4 «safe: always» нарушается; RTL baseline не исправлялся | Design owner (RTL fix: генерация `entered_high` при BTB + гейт safe `~entered_high_ff`, проверить RVC-at-high/RVI-low/straddle; safe-аналог `bpu_entered_high` + SVA A-037) + verification lead | **Open (S2)**: fix baseline RTL или явное решение/waiver владельца; до этого imem 330/330 и sign-off невозможны; evidence — [`verification_report.md`](verification_report.md) §5.1, `scr1/bpd_docs/proposals/D01_FIX.md`. **Проверенный proposal фикса** (`scr1/bpd_docs/proposals/d01fix.patch`, изолированный worktree, не применён): `scr1_pipe_ifu.sv` — `entered_high_ff` под `SCR1_BP_BTB`, redirect-ветка `pc_new_i2[1] & ~imem_handshake_done`, `btb_steerable = (safe\|rvclo) & ~entered_high_ff`; 53-набор: L2 53/53, imem 318/318, core 67/67, X 59/59, formal BMC d8 + covers17/17 + mut2/2; **contract change** (вместо «safe: always» — safe/rvclo только при `~entered_high`; RM/A-012/A-037/FV-007/FV-014; опциональный блок патча) и **coverage delta 704→701 (−3 бина на 53-наборе)**; требуется owner approval/change order + re-baseline 58-набора/waivers, либо решение/waiver |
| `OI-12` | Остаточные coverage-бины: прототип интегрирован (цикл 6) | Verification | **Integrated** (cycle 6, data commit `e08ca8d`): `bpu_straddle_pair` и `bpu_misfetch_q4` добавлены в `scr1/sim/tests/bpu/` (L2/core PASS); полный 69-прогон cycle-6 (и C31-baseline 72-прогон, `6382ef0`) закрыл **3 бина** (CG-04 `rvi×p0×rviun_straddle` hit=2, `rvc×p0×rviun_straddle` hit=1; CG-06 `steer_misfetch×q4` hit=16): **707/962 = 73.49%**, score 85.8847, **138 proposed waivers (без изменений)**, **117 remaining** (CG-04 1, 06 1, 08 1, 09 19, 10 95), adjusted **707/824 = 85.80%**. **Новых waivers нет.** 3 remaining-бина остаются кандидатами в waiver/решение владельца (SMC/timing caveat), **не proposed waivers**: CG-04 `rvc×p1×rviun_straddle` (hit=0), CG-06 `steer_misfetch×halfword` (hit=0), CG-08 `imem×yes` (hit=0). **SMC-прототип (D-02, не интегрирован):** `bpu_smc_rvc_p1` (`scr1/bpd_docs/proposals/smc_diag/bpu_smc_rvc_p1.S/.ld`, L2 56/56, core PASS, imem 6/6) закрывает CG-04 `rvc×p1×rviun` (hit=2) и CG-01 `cjr×taken` (hit=1) → selective 709/962, 137 waivers (CG-01 5→4), 116 remaining; зависит от stale BTB (D-02); **на проверенном proposal фикса A (flush-BTB) hit=0/+0 бинов — не интегрировать**; при EXU target compare путь остаётся; не интегрирован — см. OI-13. **Combined D-01+D-02 A + recovery** (`proposals/RECOVERY.md`, не применён): 55-set без recovery 704/962/138/120; добавлены легальный тест `bpu_steer_rvc_misfetch` (2 contract-бина: `cond_rvc|steer_misfetch`, `steer_misfetch×p2`; PASS на baseline и combined) и special `bpu_overlap_rvi_imemwait0` (`q0|h1` hit=5) → **56 тестов / 71 прогон, 707/962, 85.8847, 138/117, adjusted 85.80%**, без новых waivers; 58-set (+3 SMC) 58/58/348/348/72/72/X64, coverage 704/962; в минимальном 56/71 варианте X4 63/66, dmem 336/354, matrix/codecov 56 отдельно не перезапускались (исторические); full integrated на C31-baseline 62/77 — OI-13; pre-C31 59/74 historical; M5 fixed-RTL PASS (`lfsr` 51598, `mix` 26049, `stress` 352611; P01–P05 −20.67%, +stress −24.60%); `performance.md` §4a; при принятии заменить §4/claims — решение owner |
| `OI-13` | **D-02 (S2; S1 если SMC — продуктовое требование): stale BTB target after SMC + `fence.i`** — BTB не имеет flush/invalidate (`scr1_pipe_btb.sv:20-32,57-78`); `fence.i` только redirect/flush IFU (`scr1_pipe_exu.sv:803,814,830`); EXU mispredict direction-only, BTB target не сравнивается (`scr1_pipe_exu.sv:872/874`) — FV-016 limitation. Подтверждено: `bpu_smc_btb` (direct JAL OLD→NEW) CFG-01 FAIL (2 mismatch; rec77 stale instruction под shadow PC NEW, a0=-7 vs 0), CFG-02 PASS, CFG-06/15-03/15-21/15-22 FAIL; варианты stale taken cond branch (CFG-01/15-21/15-22 FAIL) и RVC-low `c.j` (CFG-01/15-22 FAIL); ISA `fence_i` не ловит (патчит addi+jalr, не BTB); SMC в scope (ISA `fence_i` self-modifying, явного exclusion нет) | Design owner (flush/invalidate BTB на `fence.i` — предпочтительно; **или** EXU target compare для direct jump/branch, закрывает FV-016 limitation; SMC scope/severity) + verification lead | **Open (S2/S1)**: диагностические `bpu_smc_btb*` (`scr1/bpd_docs/proposals/smc_diag`) — регрессия после фикса (сейчас не в default, падают by design); SMC-прототип `bpu_smc_rvc_p1` (`scr1/bpd_docs/proposals/smc_diag/bpu_smc_rvc_p1.S/.ld`; L2 56/56, core PASS, imem 6/6; selective 709/962, 137 waivers, 116 remaining — CG-04 `rvc×p1×rviun` hit=2, CG-01 `cjr×taken` hit=1) **не интегрирован** до решения owner; при flush-BTB путь исчезает (coverage пересмотреть), при EXU compare — остаётся; `steer_misfetch×halfword` остаётся недостижимым (stored/head BHT index совпадают), `imem×yes` — timing invariant; evidence — [`verification_report.md`](verification_report.md) §5.1, `scr1/bpd_docs/proposals/SMC_FINDINGS.md`. **Проверенный proposal фикса A** (`scr1/bpd_docs/proposals/d02fix_rtl_only.patch`/`scr1/bpd_docs/proposals/d02fix.patch`, `scr1/bpd_docs/proposals/D02_FIX.md`, изолированный worktree `/home/toast/pvo_d02fix`, не применён): `scr1_pipe_btb.sv` — вход `btb_flush_i` (`valid_q<='0` приоритетно, запись подавлена), `scr1_pipe_exu.sv` — выход `exu2ifu_fencei_o = exu_queue_vd & exu_queue.fencei_req`, IFU/top — провод; всё под `SCR1_BP_BTB`; тактировка — flush на том же фронте, что redirect на `inc_pc`, следующий fetch читает пустой `valid_q`. Результаты (pre-C31): L2 55/55, dmem 330/330, imem 327/330 (D-01 остаётся), core 69/69, coverage **707/962 (138/117 без изменений)**, X 61/61; SMC diagnostics `bpu_smc_btb*` **3/3 PASS** на CFG-01/02/06/15-03/15-21/15-22 (ранее FAIL); formal leaf/EXU/IFU PASSED (covers 17/17, mut 2/2/7/7); UVM-модель `btb_flush` (`bp_ref_pkg`/`bp_pred_pkg`) обязательна с SMC-тестами; на fix A `bpu_smc_rvc_p1` single-test hit=0/selective 707/962 (+0) — не интегрировать; 3 регрессии `bpu_smc_btb*` опционально (L2 58/core 72/X 64, coverage 707/962); вариант B/EXU target compare не реализован — FV-016 limitation corrupt/non-SMC остаётся; требуется owner decision (fix A + model/regressions или B, либо waiver/SMC scope). **Historical pre-C31 baseline note:** числа `55-set`/`58-set (+3 SMC)`/`56/71`/`59/74` ниже относятся к pre-C31 baseline 55 тестов и оставлены без изменений; на C31-baseline (58 тестов/72 прогона) полный пакет **проверен**: `integrated_c31.patch` → **62 теста / 77 прогонов** (`INTEGRATED_C31.md`); `integrated_full.patch` 59/74 — pre-C31 historical. **Combined D-01+D-02 fix A + recovery** (historical pre-C31; `scr1/bpd_docs/proposals/{COMBINED.md,RECOVERY.md}`, worktree `/home/toast/pvo_combined`, `/home/toast/pvo_rec`, не применён): 55-set без recovery L2 55/55, imem 330/330, dmem 330/330, core 69/69, coverage 704/962/85.7401/138/120, adjusted 85.44%, X 64/64; потеряно 3 бина; **с recovery** (`bpu_steer_rvc_misfetch` + special `bpu_overlap_rvi_imemwait0`): **56 тестов/71 прогон**, L2 56/56, imem 336/336, core 71/71, coverage **707/962**, score 85.8847, **138/117**, adjusted 85.80%, без новых waivers; тест легален и PASS на baseline/combined; 58-set (+3 SMC) 58/58, imem 348/348, core 72/72, X 64/64, coverage 704/962; в минимальном 56/71 варианте X4 63/66, dmem 336/354, matrix/codecov 56 отдельно не перезапускались (исторические); full integrated — ниже; formal combined covers 17/17, mut 2/2/7/7; **M5 fixed-RTL PASS: `lfsr` 52091→51598, `mix` 26560→26049, `stress` 356361→352611; P01–P05 −20.32→−20.67%, +stress −23.98→−24.60%, IPC 0.775/0.825, MPKI/accuracy неизменны; `performance.md` §4a, при принятии заменить §4/claims**; `bpu_smc_rvc_p1` не интегрировать. **Full integrated package на C31-baseline** (`proposals/integrated_c31.patch`, `INTEGRATED_C31.md`) проверен end-to-end: 62 теста/77 прогонов/67 hex, L2 62/62, imem 372/372, dmem 372/372, core 77/77, X 69/69 (+L1 130/0), matrix 52/52 (CFG-13 30/30), CG-09 13/13 (31/34), codecov 118/118, 707/962/85.8847/138/117/85.80%, formal PASSED; **pre-C31 historical** `integrated_full.patch`/`INTEGRATED.md`: 59 тестов/74 прогона/64 hex, L2 59/59, imem 354/354, dmem 354/354, ISA 56/56, core 74/74, X 66/66 (+L1 130/0), matrix 52/52 (CFG-13 27/27), CG-09 13/13 (31/34), codecov 115/115, formal PASSED, 707/962/85.8847/138/117/85.80%, M5 fixed-RTL PASS (`lfsr` 51598, `mix` 26049, `stress` 352611; P01–P05 −20.67%, +stress −24.60%). **Full integrated package на C31-baseline (`proposals/integrated_c31.patch`, `INTEGRATED_C31.md`) проверен end-to-end:** 62 теста/77 прогонов/67 hex, L2 62/62, imem 372/372, dmem 372/372, ISA 56/56, core 77/77, X 69/69 (+L1 130/0), matrix 52/52 (CFG-01/02/09/12 62/62, CFG-13 30/30), CG-09 13/13 (31/34), codecov 118/118 (BPU 95.45/95.24/92.86/50.16, IFU 94.57/93.79/90.35/74.73, EXU 91.21/88.00/82.11/76.83, scope 93.39/91.99/87.12/64.99), coverage 707/962/85.8847/138/117/85.80%, optional `-a` 78/78 → 710/962/86.0599/CG-10 44/136/114/86.17%, formal PASSED; pre-C31 full 59/74 — historical |
| `OI-10` | M2 exit metric ambiguity: plan §12.1 says ≥95% for CG-01..07/09/11..13 without specifying xcrg `Coverage Score` (CP/cross average) vs explicit bin coverage; under approved waivers. Needs lead/owner decision and plan clarification (change order if needed) | Verification lead / owner | Open (decision); current evidence reports both metrics (**707/962 bins = 73.49%**; adjusted **707/824 = 85.80%** with **138 proposed waivers / 117 remaining**; xcrg Score **85.8847**; CG-04 66/67 = 98.5% при 7 waivers, CG-06 96/97 = 99.0% при 25 waivers; CG-02/03 100%; CG-09 config-matrix merged 31/34 with 3 structural proposed waivers; CG-10 41/136 (`-a` 44/136; off-union 59/136 = `-a` 73 on + 8 off, off-only 25/136, default 72 on + 8 off = 57/136); A-035/A-028 закрыты, I-side wait TB fix; циклы 4–5/6 — 7 directed-тестов (69-прогон cycle-6); C31-baseline — 72-прогон (`6382ef0`)) |
| `OI-08` | Coverage implementation tooling: native SFC where available; procedural bin counters otherwise | Verification | Open |
| `OI-09` | RAS flush/restore improvement candidate for a future release (flush or snapshot/restore on EXU redirect) | Design owner | Candidate (future release) |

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
