# SCR1 BPU — Verification Sign-off Checklist (M7)

| | |
|---|---|
| **Plan** | [`verification_plan.md`](verification_plan.md) Rev. 1.1 (CO-01) + status sync Rev. 1.1.2 (2026-12-25), §12.1–12.3 |
| **Report** | [`verification_report.md`](verification_report.md) (baseline `171a073`, 2026-12-25) |
| **Clean-regression record** | [`proposals/INT3.md`](proposals/INT3.md) (2026-12-25, `171a073`; logs `/tmp/int3_logs/*` ephemeral); historical [`proposals/FIXINT.md`](proposals/FIXINT.md) (`f9eeb05`) |
| **Baseline / commit** | **RTL baseline unchanged:** fixed RTL `bpd@7c15546` (`1 defect early`, D-01) + `bpd@7781aa6` (`2 flush table`, D-02), merged by `b91cee9`; RTL == `bpd@7781aa6` (`git diff origin/bpd..171a073 -- scr1/src` empty). **Verification baseline `171a073`** (branch `verif_bpd`, 2026-12-25): C31F (4 ISS/TB + 5 tests + mtime/IPIC16) + WTESTS (T-1 `bpu_smc_ibtb_other`, T-3 `bpu_ras_early_trained` + special `_mid`; `run_cov.sh`) + specials `bpu_irq_reset_pending_mid` (700) / `_late` + `PLAIN_ALSO`; `run_xsim_codecov.sh` list synced; FORMAL4 (`formal/formal4/`, [`proposals/FORMAL4.md`](proposals/FORMAL4.md)). **69 BPU tests** (57 hand-written + 12 random), **87 core runs** (62 plain + 25 special; 74 unique hex = 68 non-stress + 6 benchmark), 56 ISA. Clean regression 2026-12-25: L1 **9/9**; L2 **69/69**; ISA **56/56**; dmem **414/414** (6×69); imem **414/414** (6×69; clean rerun after race artifact); X **76/76** (+L1 130/0); config matrix **52/52** (CFG-01/02/09/12 **69/69**, CFG-13 **37/37**, CFG-15 37×6/6, 290 s); CG-09 **13/13 → 31/34**; codecov **125/125** (69 BPU + 56 ISA, Verilator provisional: BPU 95.45/95.24/92.86/**51.98**, IFU 94.57/93.79/90.35/74.96, EXU 91.21/88.00/82.11/77.25, scope 93.39/91.99/87.12/65.96, RTL 65.65/59.04/68.14/55.21); coverage **709/962 = 73.70%**, Score **86.1011**, **136 proposed/117 remaining**, adjusted **85.84%** (+2 bins vs `f9eeb05`); `-a`-equivalent (87 + `wl_stress`): **712/962 = 74.01%**, Score **86.2763**, CG-10 44/136, remaining 114, adjusted **86.20%**; xsim code coverage **87/87 PASS**, 701 s; formal re-run bounded PASSED (leaf 59 covers/4/4; EXU d4/5 32/32, 7/7; IFU d8 17/17, 2/2) + FORMAL4 (default-size bounded, fix A formal, variant B proposal); M5 unchanged (`lfsr` 51598, `mix` 26049, `stress` 352611; P01–P05 −20.67%, +stress −24.60%). Historical: `f9eeb05` 62/77 (707/962, 85.8847, 138/117, 85.80%), C31-baseline 58/72, cycle-6 55/69, 53-test, 48-test, proposal packages — history only |
| **Дата** | 2026-12-25 |
| **Статус** | **NOT SIGNED OFF — DO NOT SIGN OFF** |
| **Статусы (`171a073`, 2026-12-25)** | **D-01/OI-11 — Fixed/Closed (verified)** (`7c15546`); **D-02/OI-13 — Fixed/Closed (verified)** (`7781aa6`); **M5 MET (in-scope, fixed RTL, unchanged)**; **C31/OI-03** integrated/closed P2; **follow-up Integrated/Verified with documented limitations** (NMI absent — non-feature; debug entry/exit with pending IRQ unreachable in TB; `MIE=1` store→IRQ timing-dependent → tests use `MIE=0`→`csrsi`); **T-1/T-3 integrated**; **T-4 structurally unreachable (N-3 candidate)**; **T-2 config-scoped plan**; **B10/TP-063/F-026 Integrated/Verified**; **TP-064 Implemented/Verified**; **RM-02 `bpsim` dropped (final)**; **TP-071/F-026, P06/P07/P09 out-of-scope**; **RAS check 2026-12-25: no architectural error; stale RAS corrected by EXU; RTL unchanged; test proposal**; **formal — stronger required (M4 OPEN; FORMAL4 progress)**; **backend — unchanged; FPGA core-cluster measured 2026-12-25 (`proposals/BACKEND.md`); ASIC sign-off open (no PDK/OpenSTA/SAIF)**; **waivers — 136 proposed/117 remaining, not approved** (review 118/11/9 prepared; T-1 integrated → recount; W-35/W-37 covered/removed; W-33 keep corrected rationale); **code coverage — Verilator 125/125 provisional, xsim 87/87 (SCOPE 94.36/91.86/94.67/6.99%); FSM/MC-DC deferred (not waived); targets §5.3 not met**; **M2 OPEN, M3 PARTIAL, M4 OPEN, M6 PARTIAL, M7 OPEN** |

Обозначения: `[x]` — критерий выполнен (с указанным evidence); `[ ]` — не выполнен / выполнен
частично (см. gap). «MET/PARTIAL/OPEN» — итог по разделу. Разделы отчёта указаны как `§`.
Исторические статусы pre-fix (`bpd@8b25359`) и fixed-RTL `f9eeb05` сохранены в §5.1 отчёта и `FIXINT.md` §1.

---

## M2 — Block-level closure (OPEN)

- [x] L1 leaf env: `bp_smoke` (2 568 проверок), `bp_sva_directed` (2 967 проверок), 0 mismatches — §4.1; [`environment.md`](../tb/uvm/bp/docs/environment.md)
- [x] L1 directed B02–B04/B07/B09 и random B11 (SEED=1..4) PASS; B12 1M: 12 355 091 проверка, 0 mismatches; L1 **9/9 PASS** (8 + `bp_trace_replay`) — §4.1; [`bp_tests.md`](../tb/uvm/bp/docs/tb/bp_tests.md)
- [x] Core predictor harness: 0 mismatches; RM-01 сверяет BHT/BTB/IBTB/RAS, head, steer, redirect; D-01 contract (`safe`/`rvc_low` gated by `~entered_high`) и D-02 `btb_flush` обновлены — §4.1; `proposals/INT3.md`
- [x] SVA **37 ID** (BPU-A-001..036 + **A-037**), **0 failures** в 87 coverage-логах, L2 69/69, X 76/76; A-037 suppressed=1455 (12 runs)/steer=32861 (50 runs), fails=0; A-028 `req_no_ack>0` 3 runs (384), fails=0; A-016 hits=1; A-035 directed gap закрыт — §4.2.2
- [ ] **Functional coverage 100% бинов или одобренные waivers**: **709/962 = 73.70%** (87 runs; adjusted **709/826 = 85.84%**); **136 proposed waivers не одобрены** (138 − W-35/W-37, covered by T-1); **117 remaining** (CG-04 1, 06 1, 08 1, 09 19, 10 95); W-33 keep corrected rationale; N-1/N-2/N-3 candidates (N-3 = T-4 structurally unreachable); T-2 plan — §4.2.1; [`bp_coverage.md`](../tb/uvm/bp/docs/tb/bp_coverage.md). **Owner: separate revised/minimized list (136 not approved)**
- [ ] **M2-цель ≥95% (CG-01..07, 09, 11..13)**: CG-01/02/03/05/07/11/12/13 = 100% и CG-04 98.5%/CG-06 99.0% при принятии proposed waivers; CG-08 97.3% (вне M2); CG-09 default-run 38.7% / **31/34 = 91.2% config-matrix merged** (31/31 = 100% при 3 structural waivers); CG-10 30.1% default (вне M2; 41/136; `-a`-equiv 44/136 → 712/962, 86.2763, 114 remaining, 86.20%) — §4.2.1, §4.6.2
- [ ] **Определить метрику M2** (Score vs бины) — OI-10; по бинам adjusted ≥95% при waivers — CG-01/02/03/04/05/07/11/12/13; нужно решение lead/owner — §4.2.1, §5.5

**Итог M2: OPEN.** Закрыть **117 remaining** и/или approve **136** waivers **отдельным пересмотренным/минимизированным списком** (owner 2026-12-21), либо change order; W-35/W-37 покрыты и удалены (CG-13 37/38); W-33 keep corrected; N-3 candidate (137/116/85.94% if approved); T-2 plan; CG-09 matrix 31/34 (3 structural proposed).

## M3 — Core-level functional closure (PARTIAL)

- [x] L2 BPU: **69/69 PASS** full-trap (`FULL_TRAPS=1`), **69/69 memory images** (1 MiB) — §4.3; [`environment.md`](../tb/uvm/bp/docs/environment.md); `INT3.md` §2
- [x] Состав: **57 рукописных** (13 базовых + 3 extra + 13 coverage-directed цикла 1 + 7 directed цикла 2 + 4 directed цикла 4 + `bpu_overlap_rvi` цикла 5 + `bpu_straddle_pair`/`bpu_misfetch_q4` цикла 6 + C31 `bpu_irq_soft/ext/timer` + D-02 `bpu_smc_btb`/`_cond`/`_rvclo` + recovery `bpu_steer_rvc_misfetch` + C31F `bpu_irq_{vectored,timer_mtime,ipic,wfi,reset_pending}` + T-1 `bpu_smc_ibtb_other` + T-3 `bpu_ras_early_trained`) + 12 random = **69**; special `bpu_overlap_rvi_imemwait0` — §4.3; [`test_conditions.md`](../tb/uvm/bp/docs/test_conditions.md)
- [x] ISA: **56/56 PASS**, full-trap + memory, 0 mismatches — §4.3; [`isa_tests.md`](isa_tests.md)
- [x] Wait-state sweep: **dmem 414/414 PASS** (6×69), **imem 414/414** full 6×69 (all 69 tests pass all 6 patterns; `bpu_overlap_rvi` 6/6; all C31F/WTESTS/SMC/recovery tests pass all 6); clean sequential imem rerun (`sweep_imem_clean.log`, `IMEM_RC=0`; first invalid 6×6/race log not used) — §4.6.4, `INT3.md` §2; historical 345/348 (D-01 open), 372/372 (62-test), 348/348 (58-test)
- [x] A-016 `bpu_misfetch` hits=1; A-035 directed gap closed (`bpu_rvclo_odd`); B12 1M PASS — §4.2.2, §4.3
- [x] Core UVM coverage-run: **87/87 PASS** (62 plain + 25 special; 74 unique hex; 0 UVM errors, 0 SVA failures, 0 mismatches; **709/962 = 73.70%**, Score **86.1011**, 136/117, adjusted 85.84%; +2 bins vs `f9eeb05`; `-a`-equivalent 712/962, 86.2763, CG-10 44/136, 114 remaining, 86.20%) — §4.3, `INT3.md` §3
- [x] **C29 / CFG-14 / TP-057** — X-injection sweep `run_x4.sh` on `171a073`: L1 **130/0**, core all-on **76/76** (65 plain + 11 special; mid/late specials not in X4 default list), `xfail=0`, SVA0, injection active; `/tmp/x4_int3/summary.txt` — [`x4_xcheck.md`](x4_xcheck.md)
- [x] **C31 (OI-03, P2) — Integrated/Closed P2; follow-up Integrated/Verified with documented limitations:** `c31.patch` + `c31f.patch` applied; ISS IRQ + mtime/IPIC16 model; 3 C31 + 5 C31F tests in 69/87 set; L2 69/69, ISA 56/56, imem/dmem 414/414, core 87/87, X 76/76, CFG-13 37/37; limitations: NMI absent in SCR1 (non-feature); debug entry/exit with pending IRQ unreachable in TB (no JTAG/DM, `tck=0`); `MIE=1` store→IRQ timing-dependent (tests use `MIE=0`→`csrsi`) — §5.1, [`proposals/C31F.md`](proposals/C31F.md)
- [ ] **C31/OI-03 follow-up — owner acceptance of documented limitations remains** (functional scope integrated/verified; limitations documented) — §5.1, §7.4(e)
- [x] **B10 / BPU-T-B10 / TP-063 / F-026** — trace replay (P2) — **Integrated / Verified:** core `+BP_TRACE` capture + L1 `bp_trace_replay` (outputs vs core, DUT vs RM-01 scoreboard, tables vs core; negative controls FAIL rc=1): `bpu_callret_kinds` 622 cycles — outputs **5927/0**, scoreboard **8068/0**, tables **1348 entries/2604+2604/0**; capture PASS; `+BP_TRACE_MUTATE=output` FAIL rc=1 (`out_err=1`); L1 **9/9**, core **87/87** → 709/962/86.1011/136/117/85.84%, X 76/76 (+L1 130/0) — §4.3, §5.1
- [x] **TP-064 / BPU-RISK-01 — RM-01 mutation controls (Implemented/Verified):** 9/9 kinds caught; independence controls PASS; default off; +0 bins; **RM-02 offline (`bpsim`) dropped by user — final; cross-model not claimed**; TP-071/F-026 profile counters out-of-scope — [`proposals/MUT.md`](proposals/MUT.md)
- [x] **D-01/OI-11 — Fixed / Closed (verified)** (`7c15546`, merged `b91cee9`): safe/rvc_low steer gated by `~entered_high`; `entered_high` under `SCR1_BP_BTB`; contract change approved 2026-12-22 (RM-01/A-012/A-037/FV-007/FV-014 in `f9eeb05`); evidence: imem **414/414** (`bpu_overlap_rvi` 6/6), L2 69/69, core 87/87, A-037 fails=0, X 76/76, formal IFU d8; history pre-fix 345/348 — §5.1
- [x] **D-02/OI-13 — Fixed / Closed (verified)** (`7781aa6`, merged `b91cee9`): BTB flush/invalidate on `fence.i` (`btb_flush_i`, priority over write; 4 files +31/−5); mandatory UVM model `btb_flush`; SMC regressions `bpu_smc_btb*` 3/3 PASS; imem 414/414, L2 69/69, core 87/87, X 76/76, FORMAL4 fix A formally proven. **Open (M4):** FV-016 corrupt/non-SMC limitation (variant B proposal only) — §5.1, §4.4
- [x] **A-028 hold-branch** — exercised (I-side wait; `req_no_ack>0` 3 runs / 384; fails=0) — §4.2.2
- [ ] **4-state X formally not proven** (formal 2-state; FV-012; no 4-state tool) — §4.4; **owner requires stronger**
- [x] **RAS flush on `fence.i` — checked 2026-12-25** (`proposals/RAS_CHECK.md`): no architectural error; stale RAS prediction corrected by EXU (`ras_hit`, `ras_miss=2`); `ras_flush=0` (A-05/OI-09) preserved; RTL unchanged; directed test `bpu_ras_fencei` proposal (`ras_fencei_test.patch`), not in baseline; optional blanket flush not adopted
- [x] **T-1/T-3 integrated** (`bpu_smc_ibtb_other` closes CG-13 2 bins; `bpu_ras_early_trained` passes but target `early×trained` unreachable — W-33 keep corrected rationale); **T-4 structurally unreachable** (`imem×yes`; N-3 candidate); **T-2** plan (CG-07 BHT16/BTB256) — `proposals/WTESTS.md`, `INT3.md` §4.2
- [ ] **TP-071/F-026 profile counters** — out-of-scope (owner 2026-12-21; scope note)

**Итог M3: PARTIAL.** D-01/OI-11, D-02/OI-13 **Fixed/Closed (verified)**; functional scope integrated: **69/69 L2**, 56/56 ISA, dmem/imem **414/414**, X **76/76**, core **87/87**, C29/CFG-14, A-028/A-035/A-037, C31 + follow-up, T-1/T-3, B10/TP-063/F-026, TP-064, RM-02 dropped, RAS check done. **Open:** owner acceptance of documented C31 limitations (NMI absent non-feature; debug entry/exit unreachable in TB; MIE=1 store→IRQ timing) and M4 formal (4-state, FV-016 limitation).

## M4 — Formal closure (OPEN)

- [x] FV-001..006, FV-013 **PROVEN unbounded** on small configurations (BHT16/BTB8/IBTB8; RAS P_DEPTH=2/4/8; P_DEPTH=2 — Yosys artifact) — §4.4; [`formal/REPORT.md`](formal/REPORT.md)
- [x] Re-run 2026-12-25: leaf **59 covers** (BHT 11 + BTB 10 + IBTB 8 + RAS2/4/8 10 each), mutations **4/4 CAUGHT**; IFU BMC d8 covers **17/17** depth 10, mutations **2/2 CAUGHT**; EXU BMC d4/d5 covers **32/32**, mutations **7/7 CAUGHT**; PASSED bounded/small-config — `/tmp/int3_logs/formal_{leaf,exu,ifu}.log`
- [x] Target IFU FV-007/008/009(IFU)/011/014 **BOUNDED PASS depth 6..10** (covers 17/17); FV-014 extended (SAFE/RVCLO/STRADDLE commit, EXU>commit) — §4.4
- [x] Depth-8 counterexample closed as artifact (A-env-7); F18 counterexample — excluded config — §4.4, §5.2
- [x] FV-012 partial: leaf reset PROVEN (2-state) + IFU reset bounded + EXU reset bounded — §4.4
- [x] **FV-010** — BOUNDED PASS (EXU BMC d4/5; covers 32/32; 7/7 mutations; not unbounded) — §4.4
- [x] **EXU-side FV-009 / F-018 / F-019** — BOUNDED PASS d4/5 — §4.4
- [x] **FORMAL4 — default sizes bounded PASS:** BHT1024 d3 (1.63 s), BTB256 d3 (22.4 s), IBTB64 d3 (2.59 s); EXU d4 (58.7 s); IFU d1–d6 (79.9 s); RAS4 unbounded PROVEN (repeated) — [`proposals/FORMAL4.md`](proposals/FORMAL4.md)
- [x] **FORMAL4 — fix A (SMC+`fence.i`) formally proven:** BTB-flush leaf `fv_btb_flush.sv` **PROVEN unbounded** (P_SIZE=8; covers 15/15; 2/2 mutations); EXU `btb_flush_i = exu_fencei` BMC d4/d5/d6 PASS (covers 35/35 depth 5; negative control CAUGHT at d6); IFU flush wiring BMC d6 PASS, negative control CAUGHT — `formal/formal4/`
- [x] **FORMAL4 — variant B (EXU target compare) shadow-monitor contract** BMC d4/d5 PASS, covers **38/38** depth 5; **proposal only, RTL unchanged** — `proposals/FORMAL4.md` §4.4
- [ ] **default-size unbounded** (BHT1024/BTB256/IBTB64 depth 4 and k-induction TIMEOUT 90 s; IFU depth 8 TIMEOUT 300 s; EXU bounded d4) — except RAS4; owner requires stronger — §4.4
- [ ] **FV-016 target-mismatch direct-BTB / corrupt/non-SMC limitation remains** — EXU does not compare corrupt/non-SMC target; variant B proposal (RTL not implemented); owner requires removing limitation or narrowing scope — §4.4
- [ ] **FV-014 unbounded/GSHARE/independent class model**; **4-state X formal (FV-012) — tool blocker** (no 4-state formal tool; only 2-state Yosys 0.71+z3 5.4.1); **FV-009 composition**; **approval assumptions A-env-1..7/A-exu-1..5** — §4.4

**Итог M4: OPEN.** Re-run bounded PASSED; **FORMAL4 progress:** default-size bounded PASS, fix A formally proven, variant B shadow-monitor BMC 38/38 proposal; **open:** default-size unbounded (except RAS4), FV-016 corrupt/non-SMC limitation, 4-state tool blocker, FV-014 unbounded/GSHARE, assumptions; owner requires stronger.

## M5 — Performance closure (MET in-scope)

- [x] **Fixed-RTL baseline unchanged** (CFG-01 row confirmed in clean regression 2026-12-25 on `171a073`, 69/69, `/tmp/int3_logs/cfg.log`; `INT3.md` §6.1; [`performance.md`](performance.md) §4): P01–P05 + `bpu_stress`: Δcycles **−20.67%** (P01–P05), **−24.60%** (+stress); `loops` 30374, `pattern` 23536, `callret` 36915, `sort` 59508, `lfsr` 51598, `mix` 26049, `stress` 352611; P01–P05 agg 227980, +stress 580591; IPC 0.615→0.775 / 0.622→0.825; MPKI 61.8/61.9; dir accuracy 77.3%/77.7% vs 29.6%/27.5% always-NT; 7/7 faster; RTL unchanged, not re-measured independently
- [x] P08 BPU-off: build-local 7 macros, repo RTL unchanged; RVFI/memory/ISS identical; deterministic — §4.5
- [x] CFG-09 (128/64/64/4) == CFG-01 on 7 microbenchmarks; CFG-11 (4096) == CFG-01 — §4.6.1
- [x] Claims `bpd_docs/` marked not reproduced/confirmed (Embench −5.38/−6.32%, 87.9%, BHT4096 −2.9%, CoreMark/silicon) — §4.5, `performance.md` §7
- [ ] **CFG-12 queue-2** (+13.81% on p05_lfsr vs CFG-02; vs CFG-Q2OFF all agg −10.50%) — waiver/decision not approved — §4.6.1, §5.3
- [ ] **P06/P07/P09 out-of-scope** (owner 2026-12-21; P09 partial micro sweep CFG-01/02/09/10/11/12); **CG-10** 41/136 default 87-run (`-a`-equivalent 44/136 → 712/962, 86.2763, 114 remaining, 86.20%; off-union 59/136 historical) — §4.5

**Итог M5: MET (in-scope, fixed RTL, unchanged).** CFG-12 decision and P09 caveat open; backend FPGA core-cluster measured 2026-12-25 (`proposals/BACKEND.md`), ASIC sign-off open (M7).

## M6 — Coverage closure (PARTIAL)

- [x] Config matrix **52/52 configurations build+smoke PASS** (fixed RTL, clean regression 2026-12-25 on `171a073`, 290 s, `failures=0`, `micro_bad=0`, `repeat_match=yes`): CFG-01/02/09/12 **69/69**, CFG-13 **37/37** RVC-free, others 10/10, CFG-15 **37×6/6**; CFG-16 excluded (F18) — `/tmp/int3_logs/cfg.log`, `/tmp/int3_cfg/`; [`config_matrix.md`](config_matrix.md)
- [x] CFG-12 queue2 anomaly triaged (queue-depth effect, not BPU regression) — §4.6.1
- [x] Code coverage flow: **125/125 L2 PASS** (**69 BPU + 56 ISA**, fixed RTL, Verilator 5.055 provisional): BPU 95.45/95.24/92.86/**51.98**; IFU 94.57/93.79/90.35/74.96; EXU 91.21/88.00/82.11/77.25; scope 93.39/91.99/87.12/65.96; RTL 65.65/59.04/68.14/55.21; `uncovered.txt` sha256 `abdb8455…`, `uncovered_toggle.txt` `d4588937…`; toggle grew +79 (BPU)/+99 (scope) vs `f9eeb05` (RTL unchanged); `INT3.md` §6.3; [`code_coverage.md`](code_coverage.md)
- [ ] **CG-09 31/34** config-matrix merged (13/13 PASS, `failures=0`; 3 structural cross — proposed waivers, not approved; default-run 12/34) — §4.6.2; `/tmp/int3_logs/cg09.log`
- [ ] **Code-coverage targets §5.3**: BPU toggle **51.98%** < 90%; IFU 74.96% toggle; EXU 77.25% toggle; scope 65.96% toggle — **not met** — §4.6.3
- [x] **xsim 2023.2 (`--cc_type sbct`) code-coverage flow — 87/87 PASS, rc=0, 701 s** (`scr1/sim/run_xsim_codecov.sh`, [`proposals/XSIM_COV.md`](proposals/XSIM_COV.md)): SCOPE statement **94.36%**, branch **91.86%**, condition **94.67%**, toggle bits **6.99%** (301/319, 237/258, 71/75, 3741/53488; fileavg 35.29); BPU 92.86/94.74/100/3.31; IFU 95.80/93.44/97.96/47.44; EXU 93.33/88.78/78.57/55.26; RTL 68.77/58.99/46.62/15.39; ALL 78.92/63.49/62.11/14.04; definitions differ from Verilator; §5.3 targets not met; 77/77 earlier run SCOPE 94.36/91.86/93.33/6.35%
- [ ] **FSM/MC-DC not measured** (tool later, deferred, not waiver); **coverage-closing tests not yet added** (owner 2026-12-21/25)
- [ ] **Waiver/exclusion file not approved**; separate revised/minimized list prepared 2026-12-25 (118 keep/11 reclassify/9 drop→test; recommended 129/131; **not approved**; T-1 integrated → recount; T-1 `bpu_smc_ibtb_other` and T-3 `bpu_ras_early_trained` integrated; T-4 structurally unreachable — N-3 candidate; T-2 plan; current **136/117** not approved)
- [x] **CFG-14** (4-state xsim) executed: `run_x4.sh` all-on **76/76**, X monitor, 65 plain + 11 special, `xfail=0`, SVA0; formal 4-state open — §4.6.1, [`x4_xcheck.md`](x4_xcheck.md); **CFG-15** — 6 directed ×37
- [ ] **P09 full** — out-of-scope (owner 2026-12-21; micro sweep in matrix) — §4.5

**Итог M6: PARTIAL** (Verilator 125/125 provisional; xsim 87/87 done; matrix 52/52; CG-09 31/34; targets §5.3 not met; FSM/MC-DC deferred; coverage-closing tests not added; waivers/exclusions not approved; T-1/T-3 integrated, T-4 unreachable/N-3 candidate, T-2 plan).

## M7 — Release sign-off (OPEN)

- [x] Report [`verification_report.md`](verification_report.md), checklist and [`proposals/INT3.md`](proposals/INT3.md), [`proposals/FORMAL4.md`](proposals/FORMAL4.md) prepared/updated (2026-12-25) — §4.7
- [x] A-02/F18 recorded; **CO-01 owner sign-off approved 2026-12-21** (plan Rev. 1.1 + CO-01 + RU copy); RTL fixes + contract changes **approved 2026-12-22**; owner decisions logged in [`owner_decisions.md`](owner_decisions.md) — §5.1, §7.4
- [x] **Clean regression on `171a073`** (2026-12-25; `proposals/INT3.md`): all executed gates PASS (L1 9/9, L2 69/69, ISA 56/56, dmem/imem 414/414, X 76/76, CFG 52/52, CG-09 13/13 → 31/34, codecov 125/125, coverage 87/87 → 709/962/86.1011/136/117/85.84%, `-a`-equiv 712/962/86.2763/44/136/114/86.20%, xsim 87/87, formal bounded PASSED + FORMAL4, M5 fixed-RTL unchanged)
- [x] **D-01/OI-11 и D-02/OI-13 — Fixed/Closed (verified)** (`7c15546`/`7781aa6`, merged `b91cee9`, collateral `f9eeb05`; contract changes approved 2026-12-22; RTL unchanged in `171a073`)
- [x] **C31/OI-03 follow-up — Integrated/Verified with documented limitations** (C31F integrated in `171a073`; NMI absent non-feature; debug entry/exit unreachable in TB; MIE=1 store→IRQ timing-dependent); **B10/TP-063/F-026 Integrated/Verified**; **TP-064 Implemented/Verified**; **RM-02 dropped (final)**; **TP-071, P06/P07/P09 out-of-scope**; **T-1/T-3 integrated**
- [ ] **M2 closure** — approve/close **136** proposed waivers **отдельным пересмотренным/минимизированным списком** + close **117 remaining**, или change order; OI-10 metric; W-33/N-3/N-1/N-2/T-2 — §7.4(b)
- [ ] **C31/OI-03 — owner acceptance of documented limitations** (NMI absent; debug entry/exit unreachable; MIE=1 store→IRQ timing) — §5.1, §7.4(e)
- [x] **RAS check on `fence.i`** — done 2026-12-25 (`proposals/RAS_CHECK.md`): no architectural error; stale RAS corrected by EXU; RTL unchanged; test `bpu_ras_fencei` proposal; A-05/OI-09 `ras_flush=0` preserved — §5.1/§5.4
- [ ] **M4 disposition (owner requires stronger):** default-size unbounded (except RAS4), 4-state (FV-012, tool blocker), FV-014 unbounded/GSHARE, **remove FV-016 limitation** (variant B RTL or narrow scope), approve assumptions — §7.4(c); FORMAL4 progress recorded
- [ ] **M6 disposition:** §5.3 targets / FSM-MC-DC (deferred) / xsim 87/87 done / coverage-closing tests / separate revised/minimized exclusions; CG-09 3 structural waivers — §7.4(d)
- [x] **Backend FPGA core-cluster (Vivado 2023.2 post-route, `scr1_top_axi`, Nexys4DDR 30 MHz, fixed vs pre-fix)** — unchanged, measured 2026-12-25 (`proposals/BACKEND.md`: LUT 13824 vs 14060, FF 7738 vs 7756, WNS +2.578 vs +1.664 ns, power 0.126 vs 0.128 W vectorless; durable logs)
- [ ] **Backend ASIC sign-off (synthesis/STA/power with target PDK/SAIF)** — required; **open** (no PDK/OpenROAD/OpenSTA/power tools/SAIF; FPGA ≠ ASIC; raw utilization/power reports not preserved — regenerate ~20 min) — §5.4, `proposals/BACKEND.md` §7
- [ ] **Final clean-tree regression** at release commit (after remaining work; current clean regression on `171a073` PASS) — §7.4(f)
- [ ] **Report review** + baseline documents at release hash — §7.4(g)

**Итог M7: OPEN. Sign-off recommendation: DO NOT SIGN OFF.** D-01/D-02 fixed/verified and clean regression on `171a073` PASS; open: M2 (136/117 waivers), M3 owner acceptance of C31 limitations, M4 (default-unbounded/FV-016/4-state), M6 (targets/tests/waivers; FSM-MC-DC deferred), M7 (backend ASIC sign-off, final release regression/review/sign-off).

---

## Open waivers / remaining / approvals

| Пункт | Кол-во / статус | Кто утверждает | Evidence |
|---|---|---|---|
| Proposed functional waivers | **136** (138 − W-35/W-37 covered by T-1), **не одобрены**; owner 2026-12-21: separate revised/minimized list; review 118 keep/11 reclassify/9 drop→test prepared, not approved, recount for T-1 needed | verification lead + design owner (§5.3/§12.3) | [`bp_coverage.md`](../tb/uvm/bp/docs/tb/bp_coverage.md), [`proposals/WAIVERS_REVIEW.md`](proposals/WAIVERS_REVIEW.md) |
| Remaining functional bins | **117** default 87-run (CG-04 1, 06 1, 08 1, 09 19, 10 95; CG-01/02/03/05/07/11/12/13 — 0); CG-09 matrix merged: 0 reachable remaining (3 structural → proposed). **3 candidates (not proposed):** N-1 `rvc×p1×rviun_straddle`, N-2 `steer_misfetch×halfword`, N-3 `imem×yes` (T-4 structurally unreachable); if N-3 approved: 137/116/85.94%; `-a`-equiv 114 remaining | lead / test engineers / design owner | [`bp_coverage.md`](../tb/uvm/bp/docs/tb/bp_coverage.md), `INT3.md` §4 |
| W-33 `early×trained` | **keep** with corrected rationale (T-3 `bpu_ras_early_trained` integrated; bin unreachable due to model reset-hook timing: N≤10 `early×clean`, N≥11 `mid×trained`; harness/model edge, not crt0) | lead/design owner | [`verification_report.md`](verification_report.md) §4.2.1, `INT3.md` §4.2 |
| T-2 CG-07 `x_bht_n_btb_n` | config-scoped plan (BHT16/BTB256 build + directed alias + merge), **not implemented**; remains proposed waiver | lead/design owner | `INT3.md` §4.2 |
| T-4 / N-3 `imem×yes` | **structurally unreachable** (T-4); N-3 waiver candidate, **not approved** | lead/design owner | `INT3.md` §4.2 |
| Code-coverage exclusions/waivers | not formalized/approved; owner 2026-12-21: separate revised/minimized list; xsim 87/87 run 2026-12-25; FSM/MC-DC deferred (not waiver) | lead + design owner | [`code_coverage.md`](code_coverage.md) |
| **D-02/OI-13** | **Fixed / Closed (verified)** — `7781aa6`, merged `b91cee9`, collateral `f9eeb05`; BTB flush on `fence.i`, UVM `btb_flush`, SMC 3/3 PASS, L2 69/69, imem 414/414, core 87/87, X 76/76, FORMAL4 fix A formally proven. Open M4: FV-016 corrupt/non-SMC limitation | closed (lead); FV-016 — formal/design owner | [`verification_report.md`](verification_report.md) §5.1; `proposals/FORMAL4.md` |
| **D-01/OI-11** | **Fixed / Closed (verified)** — `7c15546`, merged `b91cee9`, collateral `f9eeb05`; safe/rvc_low gated by `~entered_high`, A-037, contract approved 2026-12-22; imem 414/414 (`bpu_overlap_rvi` 6/6), L2 69/69, core 87/87, X 76/76, formal IFU d8 | closed (lead) | [`verification_report.md`](verification_report.md) §5.1 |
| **C31/OI-03 follow-up** | **Integrated/Verified with documented limitations** (C31F in `171a073`; NMI absent non-feature; debug entry/exit unreachable in TB; MIE=1 store→IRQ timing; tests use MIE=0→csrsi); **owner acceptance of limitations remains** | design owner + verification | [`verification_report.md`](verification_report.md) §5.1; `proposals/C31F.md` |
| **RAS flush on `fence.i`** | **Checked 2026-12-25 — no architectural error** (stale RAS corrected by EXU; RTL unchanged; test proposal `bpu_ras_fencei`); A-05/OI-09 `ras_flush=0` preserved | verification done; owner decision on test/flush | [`verification_report.md`](verification_report.md) §5.1/§5.4 |
| **Backend** | **Unchanged; FPGA core-cluster measured 2026-12-25 (`proposals/BACKEND.md`); ASIC sign-off OPEN** — ASIC synth/STA/power with target PDK not performed (no PDK/OpenSTA/SAIF); owner 2026-12-21: required | design owner + verification | `proposals/BACKEND.md` |
| **Formal (M4)** | **OPEN** — bounded/small-config PASSED (leaf 59/4-4; EXU 32/32, 7/7; IFU 17/17, 2/2); **FORMAL4** default-size bounded PASS, fix A formally proven, variant B proposal; open: default-unbounded (except RAS4), FV-016 limitation, 4-state (tool blocker), FV-014, assumptions | formal engineer + lead + design owner | [`proposals/FORMAL4.md`](proposals/FORMAL4.md); [`formal/REPORT.md`](formal/REPORT.md); `INT3.md` §7 |
| **Code coverage closure (M6)** | **OPEN/PARTIAL** — Verilator 125/125, targets §5.3 not met (toggle BPU 51.98; IFU/EXU/scope); FSM/MC-DC deferred (tool later, not waiver); xsim 87/87 (701 s; SCOPE 94.36/91.86/94.67/6.99%); coverage-closing tests not added | lead + L1/L2 + design owner | [`code_coverage.md`](code_coverage.md); `INT3.md` §6.3/§8.1 |
| CFG-12 queue-2 performance limitation | waiver candidate, not approved | lead + design owner | [`config_matrix.md`](config_matrix.md) §3.5 |
| CO-01 owner approval | approved 2026-12-21 (Rev. 1.1 + CO-01 + RU copy); RTL fixes/contracts approved 2026-12-22; later decisions in `owner_decisions.md` | project owner | [`verification_plan.md`](verification_plan.md) §0.2.1 |
| A-05/OI-09 RAS check | checked 2026-12-25 (no architectural error; test proposal; optional blanket flush not adopted) | verification done; owner decision | [`verification_plan.md`](verification_plan.md) §2.8 |
| F18/A-02/OI-02 | excluded/recorded | design owner | [`verification_plan.md`](verification_plan.md) §2.8 |
| B10 / TP-063 trace replay | **Integrated / Verified (P2):** L1 9/9, replay 622 cycles (5927/0, 8068/0, 2604+2604/0), negative control FAIL rc=1, core 87/87 → 709/962, X 76/76 | verification | `proposals/B10INT.md`; `INT3.md` §2/§3 |
| **TP-064 / BPU-RISK-01 RM-01 mutation controls** | **Implemented / Verified (P1):** 9/9 kinds caught; independence controls PASS; default off; +0 bins; **RM-02 dropped (final); cross-model not claimed** | verification | [`verification_report.md`](verification_report.md) §2.3; `proposals/MUT.md` |
| **TP-071 / F-026 profile counters** | **Out of scope** (owner 2026-12-21); P06/P07/P09 out of scope | owner | `owner_decisions.md` |

---

## Что нужно для перевода пунктов в `[x]`

1. **M2:** approve/reject **136** waivers **отдельным пересмотренным/минимизированным списком** + close **117 remaining** (or change order); OI-10 metric; resolve W-33 (keep corrected), N-1/N-2/N-3 (N-3 = T-4 unreachable), T-2 plan.
2. **M3:** **owner acceptance of documented C31 follow-up limitations** (NMI absent non-feature; debug entry/exit with pending IRQ unreachable in TB; MIE=1 store→IRQ timing-dependent); formal 4-state belongs to M4. D-01/D-02 closed; T-1/T-3 integrated; T-4 unreachable/N-3 candidate; RAS check done; B10/TP-063, TP-064 closed; RM-02 dropped; TP-071 out-of-scope.
3. **M4:** fulfill owner 2026-12-21 requirements — default-size unbounded/parametric argument, remove FV-016 limitation (variant B RTL or scope narrowing), 4-state FV-012 (tool blocker), FV-014 unbounded/GSHARE, bound/unbounded justification, approve assumptions A-env-1..7/A-exu-1..5. FORMAL4 progress: default-size bounded PASS; fix A formally proven; variant B proposal.
4. **M5:** approve CFG-12 waiver/decision; record P06/P07/P09 out-of-scope (P09 partial); M5 numbers unchanged (RTL identical).
5. **M6:** xsim 87/87 done (701 s; SCOPE 94.36/91.86/94.67/6.99%); add coverage-closing tests (toggle/IFU/EXU/scope); review/minimize exclusions; FSM/MC-DC tool later (deferred, not waiver); close CG-09 (3 structural waivers); Verilator 125/125 provisional.
6. **M7:** backend FPGA measurements done 2026-12-25 (`proposals/BACKEND.md`: `scr1_top_axi`, Nexys4DDR, 30 MHz; fixed vs pre-fix LUT 13824 vs 14060, FF 7738 vs 7756, WNS +2.578 vs +1.664 ns, power 0.126 vs 0.128 W vectorless; FPGA core-cluster only, not ASIC; ASIC PDK/OpenSTA/SAIF absent); after closing owner-required work — final clean-tree regression at release commit, review, document baseline at release hash and owner sign-off.

**Итог: NOT SIGNED OFF.** Report and checklist record actual state on baseline `171a073` (2026-12-25); sign-off recommended to be deferred until §7.4 conditions (b)–(g) are met ((a) done 2026-12-21).
