# SCR1 Branch Prediction Unit — Verification Report (M7)

| | |
|---|---|
| **Document ID** | `SCR1-BPU-VR-001` |
| **Plan** | [`verification_plan.md`](verification_plan.md) Rev. 1.1 (change order CO-01); status sync Rev. 1.1.4 (2026-12-25) |
| **Design baseline** | Fixed RTL `bpd@7c15546` (`1 defect early`) + `bpd@7781aa6` (`2 flush table`), merged by `b91cee9`; RTL == `bpd@7781aa6` (`git diff origin/bpd..0b76537 -- scr1/src` empty); owner approved the RTL fixes and contract changes 2026-12-22. **RTL/TB/tests unchanged in `71a681a` and in `0b76537`.** |
| **Verification baseline** | **`0b76537`** (branch `verif_bpd`, 2026-12-25): **COV2 (`6e5aba7`) + BINS2 (`0b76537`)** on top of `71a681a` (COVLINE + COVTOG integrated: 6+8 tests; ISS/TB error-injection + TDU/trigger model; `+SB_FULL_TRAPS` default off; TB-only fix `scr1_memory_tb_ahb.sv`; CFG-13 excludes 2 RVC-dependent tests). **COV2:** `run_codecov.sh` default **139 L2 (83 BPU + 56 ISA) + 4 additive wait-state L2 runs** (`COV_WAIT=1` default: `bpu_wfi_halt`, `bpu_imem_err` × `IMEM_PATTERN=FFFFFFF0`, `00000000`; `COV_WAIT=0` disables; configurable `COV_WAIT_PATTERNS`/`COV_WAIT_TESTS`) = **143/143 PASS**, ~2m40s; RTL/TB/tests unchanged (`cov2.patch`: only `run_codecov.sh`, +59/−3). **BINS2:** N-1 CG-04 `rvc×p1×rviun_straddle` and N-2 CG-06 `steer_misfetch×halfword` are structurally unreachable under the contract (SMC only with `fence.i`, D-02 fix A); SMC without `fence.i` (outside contract) removes the barrier — diagnostics only in `proposals/bins2_diag/` (`bpu_smc_rvc_p1_nofence` hit=2, `bpu_smc_misfetch_half` hit=1; with `fence.i` hit=0; L2/core PASS), **not baseline tests**; N-2 rationale corrected. **83 BPU tests** (71 hand-written + 12 random), **101 core runs** (71 plain + 30 special), **56 ISA** — unchanged. Clean regression carried from `71a681a` (2026-12-25, [`proposals/INT4.md`](proposals/INT4.md); logs `/tmp/int4_logs/*`): L2 **83/83**, imem/dmem **498/498** (6×83), ISA **56/56**, X L1 **130/0** + core **90/90** (74 plain + 16 special), CFG **52/52** (CFG-01/02/09/12 **83/83**, CFG-13 **44/44**, CFG-15 37×6/6, 273 s), CG-09 **13/13 → 31/34**; **code coverage Verilator 143/143** (139 default + 4 wait-state; provisional; RTL **69.51/62.80/71.31/62.55**; BPU 95.45/95.24/92.86/85.54; IFU **96.74/97.24/96.49/80.91**; EXU 98.90/98.00/91.23/83.04; scope **97.36/97.21/94.00/83.56**; **§5.3 targets proven unreachable in current scope** — owner decision on target/waiver/exclusions needed; COV2); core **101/101 → 709/962 = 73.70%** (**unchanged**; 0 closed/0 new bins), Score **86.1011**, **136 proposed/117 remaining**, adjusted **85.84%**; `-a`-equivalent (101 + `wl_stress`): **712/962 = 74.01%**, Score **86.2763**, CG-10 44/136, remaining 114, adjusted **86.20%**; **if N-1+N-2 approved: 138/115, covered 709/962 unchanged, adjusted 709/824 = 86.04%; with N-3: 139/114/86.15%** (not approved); xsim code coverage **101/101** (890 s; SCOPE 96.87/96.90/96.00/32.16%; not rerun for COV_WAIT); formal re-run unchanged (leaf 59 covers, 4/4 mut; EXU 32/32 + 7/7; IFU 17/17 + 2/2) + FORMAL4; M5 unchanged (RTL identical: `lfsr` 51598, `mix` 26049, `stress` 352611; CFG-01 cycles 696; P01–P05 −20.67%, +stress −24.60%). Historical: `71a681a` 139/139 codecov (scope 96.92/96.86/92.97/83.53; pre-COV2); `171a073` 69/87 (codecov 125/125; xsim 87/87, 701 s; X 76/76; CFG 52/52, 290 s); `f9eeb05` 62/77 (707/962, 85.8847, 138/117, 85.80%). |
| **Result commits** | **`0b76537`** — BINS2 analysis (N-1/N-2 reachability; diagnostics in `proposals/bins2_diag/`, not baseline; `proposals/BINS2.md`, `bins2.patch`); **`6e5aba7`** — COV2 wait-state coverage runs (`run_codecov.sh`, `proposals/COV2.md`, `cov2.patch`); **`71a681a`** — COVLINE + COVTOG integration (14 tests, ISS/TB error-injection/TDU model, TB-only fix `scr1_memory_tb_ahb.sv`) + `proposals/{INT4,COVLINE,COVTOG}.md`; **`171a073`** — C31F + WTESTS baseline integration + FORMAL4 evidence (`proposals/{INT3,FORMAL4}.md`); **`7c15546`** — D-01 RTL fix (`1 defect early`); **`7781aa6`** — D-02 RTL fix (`2 flush table`); `66c068d` — owner approval record (2026-12-22); `b91cee9` — merge fixed RTL into verification branch; `f9eeb05` — fixed-RTL collateral. Earlier M1–M7 commits — §9. |
| **Date / Status** | 2026-12-25 / **NOT READY FOR SIGN-OFF**. **D-01/OI-11, D-02/OI-13 — Fixed/Closed (verified)**; **C31/OI-03 — integrated/closed P2; follow-up Integrated/Verified with documented limitations** (NMI absent — non-feature; debug entry/exit with pending IRQ unreachable in TB; store→IRQ at MIE=1 timing-dependent); **COVLINE+COVTOG integrated** (14 tests; RTL unchanged; TB-only fix `scr1_memory_tb_ahb.sv`); **COV2 integrated** (codecov 143/143; scope 97.36/97.21/94.00/83.56; §5.3 targets proven unreachable in current scope); **BINS2 analysis** (N-1/N-2 structurally unreachable under contract — waiver candidates; diagnostics not baseline); **B10/TP-063/F-026 Integrated/Verified**; **TP-064 Implemented/Verified**; **RAS check done** (no architectural error; RTL unchanged); **T-1/T-3 integrated**; **T-4 structurally unreachable (N-3 candidate)**; **T-2 config-scoped plan**; **functional coverage unchanged 709/962**; **M2 OPEN** (136 proposed/117 remaining; waivers and CG-09 3 cross not approved; N-1/N-2 waiver candidates; conditional 138/115/86.04%; +N-3 139/114/86.15%); **M3 PARTIAL** (functional scope integrated; owner acceptance of documented C31 limitations + M4 formal remain); **M4 OPEN** (FORMAL4 unchanged: default-size bounded PASS, fix A formally proven, variant B proposal only; default-unbounded/FV-016/4-state open); **M5 MET**; **M6 PARTIAL** (Verilator 143/143, xsim 101/101; §5.3 targets proven unreachable in current scope — line/toggle in principle, branch/expr need debug/DM + TB warm reset; FSM/MC-DC deferred; waivers/§5.3 decision needed); **M7 OPEN / NOT READY** (ASIC backend sign-off open; FPGA core-cluster measured 2026-12-25; final clean-tree regression/review/sign-off pending) |
| **Prepared by** | Verification lead, SCR1 BPU |

> **Verdict: NOT READY FOR SIGN-OFF.** Baseline **`0b76537`** (2026-12-25; RTL/TB/tests unchanged == `71a681a`/`bpd@7781aa6`; COV2 + BINS2 on top of `71a681a`; [`proposals/COV2.md`](proposals/COV2.md), [`proposals/BINS2.md`](proposals/BINS2.md), [`proposals/INT4.md`](proposals/INT4.md), [`proposals/COVLINE.md`](proposals/COVLINE.md), [`proposals/COVTOG.md`](proposals/COVTOG.md)): all executed gates **PASS** — L1 leaf/replay 9/9 (carried), L2 **83/83**, ISA **56/56**, dmem **498/498** (6×83), imem **498/498** (6×83), X L1 **130/0** + core **90/90** (74 plain + 16 special), CFG **52/52** (CFG-01/02/09/12 **83/83**, CFG-13 **44/44**, 273 s), CG-09 **13/13 → 31/34**; **COV2 code coverage Verilator 143/143** (139 default + 4 additive wait-state runs; provisional; RTL **69.51/62.80/71.31/62.55**; BPU 95.45/95.24/92.86/85.54; IFU **96.74/97.24/96.49/80.91**; EXU 98.90/98.00/91.23/83.04; scope **97.36/97.21/94.00/83.56**; **§5.3 targets NOT met and proven unreachable in current scope**); core **101/101** (71 plain + 30 special) → **709/962 = 73.70%** (**unchanged**; 0 closed/0 new bins), Score **86.1011**, **136 proposed/117 remaining**, adjusted **85.84%**; `-a`-equivalent **712/962 = 74.01%**, Score **86.2763**, CG-10 44/136, remaining 114, adjusted 86.20%; xsim code coverage **101/101** (890 s; SCOPE 96.87/96.90/96.00/32.16%; not rerun for COV_WAIT); formal bounded PASSED (re-run unchanged) + FORMAL4; M5 unchanged (CFG-01 cycles 696; aggregates 227980/580591; RTL identical: `lfsr` 51598, `mix` 26049, `stress` 352611; P01–P05 −20.67%, +stress −24.60%); **TB-only fix** `scr1_memory_tb_ahb.sv` (RTL/ISS unchanged; 10/10 isolated + 498/498 sweeps).
>
> **COV2 — wait-state coverage closure (`6e5aba7`; [`proposals/COV2.md`](proposals/COV2.md), `cov2.patch`):** `run_codecov.sh` default now runs **139 L2 PASS (83 BPU + 56 ISA) + 4 additive wait-state L2 runs** (`COV_WAIT=1` default: `bpu_wfi_halt`, `bpu_imem_err` × `IMEM_PATTERN=FFFFFFF0`, `00000000`; `COV_WAIT=0` disables; `COV_WAIT_PATTERNS`/`COV_WAIT_TESTS` configurable) — **all 143 PASS**, ~2m40s; RTL/TB/tests unchanged. Closed IFU line 450, branch 450 `else`, 7 expr (393,450,656,657,748,769[0],776 `stop&&!free`), 4 toggle. **Proven upper bounds §5.3:** line 6 left (debug 3 + structural 3) → M-mode max 221/227 = 97.36%, with debug max 224/227 = 98.68% ⇒ **line ≥99 impossible**; branch 8 left (debug 4 + structural 4) → M-mode 97.21%, debug max 98.60% (98% requires all debug); expr 41 left (debug 19 + structural 20 + reset-only 1 + WFI-open 1) → M-mode max 643/683 = 94.14%, debug+warm reset 97.07% ⇒ **expr ≥95 unreachable in M-mode**; toggle 1680 left (structural ~1469 + debug 152 + open 59) → M-mode max 84.14%, debug 85.63% ⇒ **toggle ≥90 impossible**; FSM 100% not measured (no tool; deferred). Structural: `q_full`/`discard_cnt[1:2]` (router passes ≤1 pending txn; `pnd∈{0,1}`), expr 1243/1301 (mutually exclusive predicates), 1053 warm-reset-only. **Conclusion: §5.3 targets are unreachable in the current scope without exclusions/scope revision and debug/DM/TB; owner decision on §5.3 target/waiver is required.** Old 139-run numbers (96.92/96.86/92.97/83.53) are **historical (pre-COV2)**.
>
> **BINS2 — N-1/N-2 reachability (`0b76537`; [`proposals/BINS2.md`](proposals/BINS2.md), `bins2.patch`, `proposals/bins2_diag/`):** N-1 CG-04 `rvc×p1×rviun_straddle` and N-2 CG-06 `steer_misfetch×halfword` are **structurally unreachable under the current contract** (SMC only with `fence.i`, D-02 fix A): N-1 is a direct contradiction between the BTB entry (RVI-high ⇒ `w0[17:16]==11`) and `fetch_decode` RVC-high (requires `w0[17:16]!=11`); N-2 — halfword target only for RVC-low/RVI-high, BHT index matches, valid-BHT MSB 1→0 without mispredict impossible (BFS + 1-cycle consume→retire). **SMC without `fence.i` (outside contract)** removes the barrier: diagnostics `bpu_smc_rvc_p1_nofence` hit=2, `bpu_smc_misfetch_half` hit=1 (L2/core PASS; with `fence.i` hit=0); the earlier N-2 rationale "SMC does not remove the barrier" is **incomplete** — true in-contract, not out-of-contract. Diagnostics live only in `proposals/bins2_diag/` (**NOT baseline tests**; baseline remains 83/101, 709/962, 136/117, 85.84%). **Recommendation: reclassify N-1/N-2 remaining→waiver**; if approved: proposed **136→138**, remaining **117→115**, covered 709/962 unchanged, adjusted **709/824 = 86.04%**; with N-3: **139/114/86.15%**.
>
> **D-01/OI-11 — Fixed / Closed (verified).** RTL fix `7c15546` (`1 defect early`), merged by `b91cee9`; contract change (`safe`/`rvc_low` steer only when `~entered_high`; RM-01/A-012/A-037/FV-007/FV-014) approved 2026-12-22 and in `f9eeb05`; `imem` **498/498** (6×83; `bpu_overlap_rvi` 6/6); `bpu_steer_rvc_misfetch` and special `bpu_overlap_rvi_imemwait0` in 83/101 set.
> **D-02/OI-13 — Fixed / Closed (verified).** RTL fix `7781aa6` (`2 flush table`; BTB flush on `fence.i`, priority over training write), merged by `b91cee9`; mandatory UVM model `btb_flush` and formal harness updates in `f9eeb05`; `bpu_smc_btb`, `bpu_smc_btb_cond`, `bpu_smc_btb_rvclo` 3/3 PASS; L2 83/83, imem 498/498, core 101/101, X 90/90.
>
> **C31/OI-03 follow-up — Integrated / Verified with documented limitations** (C31F integrated in `171a073`, carried in `71a681a`; 5 tests `bpu_irq_{vectored,timer_mtime,ipic,wfi,reset_pending}` + `mtime`/IPIC16 model; specifications: NMI is absent in SCR1 — architectural non-feature; debug entry/exit with pending IRQ unreachable in TB (no JTAG/DM driver, `tck=0`); store→IRQ at `MIE=1` microarchitecturally timing-dependent — tests use `MIE=0` → `csrsi`). **T-1/T-3 integrated** (`bpu_smc_ibtb_other` closes `other×hit` and `hit×btb_wins` — CG-13 37/38; `bpu_ras_early_trained` integrated; its target bin `early×trained` remains unreachable — W-33 keep with corrected rationale). **T-4 structurally unreachable** (`imem×yes`; N-3 candidate waiver, not approved). **T-2** (CG-07 BHT16/BTB256) — config-scoped plan, not implemented.
>
> **COVLINE + COVTOG — integrated in `71a681a`:** 6 COVLINE tests + 8 COVTOG tests; ISS/TB error-injection (`IMEM_ERR_LO/HI`, `DMEM_ERR_LO/HI`; default off), TDU/trigger ISS model, `+SB_FULL_TRAPS` (default off), `run_l2.sh` auto env `9000..9004`; BPU-A-028 exception; CFG-13 excludes 2 RVC-dependent tests (`bpu_imem_err`, `bpu_mret_toggle`); **TB-only fix** `scr1_memory_tb_ahb.sv`. RTL unchanged. **Functional coverage unchanged** (0 closed / 0 new bins; 253 uncovered identical; 136/117).
>
> **Historical (superseded):** `71a681a` 83/101 (COVLINE/COVTOG; codecov 139/139 = 96.92/96.86/92.97/83.53 — **pre-COV2**); `171a073` 69/87 (C31F + WTESTS + FORMAL4; 709/962, 86.1011, 136/117, 85.84%; codecov 125/125; xsim 87/87, 701 s; X 76/76; CFG 52/52, 290 s); fixed-RTL `f9eeb05` clean regression 62/77 (707/962, 85.8847, 138/117, 85.80%; `-a` 710/962, 86.0599; [`proposals/FIXINT.md`](proposals/FIXINT.md)); C31-baseline 58/72 (`6382ef0`); proposal packages (`d01fix`, `d02fix`, `combined`, `integrated_c31`) — historical validation only.
>
> **Owner-required open items at this baseline:** **M2** — 136 proposed waivers/117 remaining **not approved** (functional unchanged; W-35/W-37 covered/removed; W-33 keep with corrected rationale; **N-1/N-2 waiver candidates (BINS2); conditional 138/115/86.04%; +N-3 139/114/86.15%**; T-2 plan; CG-09 3 structural cross); **M3 PARTIAL** — C31 follow-up integrated with limitations; owner acceptance of documented limitations remains; COVLINE/COVTOG integrated; TB fix closed; **M4 OPEN** — FORMAL4: default-size bounded (BHT1024/BTB256/IBTB64 depth 3; EXU depth 4; IFU depth 6; RAS4 unbounded), fix A formally proven, variant B shadow-monitor BMC 38/38 proposal (RTL unchanged); default-size unbounded (except RAS4), FV-016 corrupt/non-SMC limitation and 4-state formal (no 4-state tool) remain open; **backend** — FPGA core-cluster measured 2026-12-25, ASIC sign-off open (no PDK/OpenSTA/SAIF); **coverage** — Verilator **143/143** provisional (scope 97.36/97.21/94.00/83.56; BPU toggle 85.54; IFU 96.74/97.24/96.49/80.91; EXU 83.04), xsim 101/101 (SCOPE 96.87/96.90/96.00/32.16%; not rerun for COV_WAIT), **§5.3 targets proven unreachable in current scope** (owner decision on target/waiver/exclusions needed), FSM/MC-DC deferred; **M5 MET** (in-scope, fixed RTL, unchanged); TP-071/F-026, P06/P07/P09 out-of-scope; RM-02 `bpsim` dropped (final).
>
> **Итог:** **M2 OPEN, M3 PARTIAL, M4 OPEN, M5 MET, M6 PARTIAL, M7 OPEN**; final clean-tree release regression, review и sign-off не выполнялись. Отчёт **не является sign-off**.


---

## 1. Executive summary

| Область | Фактический результат | Статус |
|---|---|---|
| L1 leaf env | `bp_smoke` 2 568 / `bp_sva_directed` 2 967 проверок, 0 mismatches; B02–B04, B07, B09, B11 PASS; B12 1M — **12 355 091** проверка, 0 mismatches, 184 с; **L1 9/9** (8 + `bp_trace_replay`; not re-run in `71a681a` — unchanged; `171a073` 9/9 historical) | MET |
| L2 BPU | **83/83 PASS** full-trap (`FULL_TRAPS=1`), **83/83** memory images (1 MiB); **71 hand-written + 12 random**; 69 baseline + 6 COVLINE (`bpu_tdu_trigger`, `bpu_tdu_dtrigger`, `bpu_illegal_csr`, `bpu_wfi_halt`, `bpu_imem_err`, `bpu_dmem_err`) + 8 COVTOG (`bpu_btb_toggle`, `bpu_ibtb_toggle`, `bpu_addr_toggle`, `bpu_ras_toggle`, `bpu_data_toggle`, `bpu_straddle_toggle`, `bpu_mret_toggle`, `bpu_trap_csr`); includes D-02 `bpu_smc_btb*`, recovery `bpu_steer_rvc_misfetch`, C31 `bpu_irq_{soft,ext,timer}`, C31F `bpu_irq_{vectored,timer_mtime,ipic,wfi,reset_pending}`, T-1 `bpu_smc_ibtb_other`, T-3 `bpu_ras_early_trained`; specials `bpu_overlap_rvi_imemwait0`, `bpu_irq_reset_pending_mid/_late`, 5 COVLINE special-only; clean regression 2026-12-25 (`/tmp/int4_logs/l2_full.log`) | MET |
| ISA (T-C26) | **56/56 PASS**, full-trap + memory (1 MiB), 0 mismatches; clean regression 2026-12-25 (`/tmp/int4_logs/isa.log`) | MET |
| Wait-state sweep (T-C27) | **dmem 498/498** (6×83) + **imem 498/498** full 6×83 (all 83 tests pass all 6 patterns; `bpu_overlap_rvi` 6/6; D-01 fixed; all new COVLINE/COVTOG tests pass all 6; TB-only fix `scr1_memory_tb_ahb.sv` for pipelined SIM_IRQ read under random ack — 10/10 isolated `bpu_data_toggle` `DMEM_PATTERN=00000000` + clean sweeps after fix); dmem/imem full-trap + memory; `/tmp/int4_logs/sweep_{dmem,imem}.log` | MET |
| Functional coverage | **709/962 = 73.70%** bins (**101 runs**: 71 plain + 30 special; 83 tests), xcrg Score **86.1011**; adjusted **709/826 = 85.84%**; **136 proposed waivers (not approved) + 117 remaining** (CG-04 1, 06 1, 08 1, 09 19, 10 95); **unchanged** vs 87-run `171a073` (**0 closed / 0 new bins**; 253 uncovered identical); W-35 `other×hit`/W-37 `hit×btb_wins` covered by T-1, removed; remaining CG-13 = W-36 `miss×ibtb_wins`. COVLINE+COVTOG/COV2 added no functional bins. **BINS2 (`0b76537`):** N-1 CG-04 `rvc×p1×rviun_straddle` and N-2 CG-06 `steer_misfetch×halfword` are **structurally unreachable under the contract** (SMC only with `fence.i`, D-02 fix A); SMC without `fence.i` (outside contract) removes the barrier — diagnostics only in `proposals/bins2_diag/` (`bpu_smc_rvc_p1_nofence` hit=2, `bpu_smc_misfetch_half` hit=1; with `fence.i` hit=0; L2/core PASS), **NOT baseline tests**; N-2 rationale corrected; recommendation: reclassify N-1/N-2 remaining→waiver (not approved). **If N-1+N-2 approved:** proposed **138**, remaining **115**, covered 709/962 unchanged, adjusted **709/824 = 86.04%**; with N-3: **139/114/86.15%**. Optional `-a`-equivalent (101 + `wl_stress`, 102-db merge): **712/962 = 74.01%**, Score **86.2763**, CG-10 **44/136**, remaining **114**, adjusted **86.20%** (not approved). 3 remaining-candidates in waiver (N-1, N-2, N-3 `imem×yes`) | **OPEN** (owner: waivers separately revised/minimized; not approved) |
| SVA (L3) | **37 ID:** BPU-A-001..036 + **BPU-A-037**; **0 failures** in 101 coverage logs, L2 83/83, X 90/90. **A-037** across 87 logs (carried, not re-tabulated for 101): suppressed=1455 (12 runs) / steer=32861 (50 runs), fails=0; **A-028** hold-branch `req_no_ack>0` in 3 runs (total 384), fails=0; A-016 hits=1 (`bpu_misfetch`); A-035 directed gap closed (`bpu_rvclo_odd`); COVLINE adds BPU-A-028 exception for IMEM-error fetch stop; cover fallback (xsim 2023.2) | MET (cover fallback) |
| Formal (M4) | **Re-run 2026-12-25** (and again in INT4 on `71a681a`, unchanged — RTL unchanged): leaf **59 covers**, mutations **4/4**; EXU BMC d4/d5 covers **32/32**, mutations **7/7**; IFU BMC d8 covers **17/17** depth 10, mutations **2/2**; PASSED bounded/small-config (2-state). **FORMAL4 (`proposals/FORMAL4.md`, `formal/formal4/`):** default-size **bounded** PASS — BHT1024 d3 (1.63 s), BTB256 d3 (22.4 s), IBTB64 d3 (2.59 s), EXU d4 (58.7 s), IFU d1–d6 (79.9 s); RAS4 unbounded PROVEN; default-size unbounded NOT proven except RAS4. **Fix A formally proven:** BTB-flush leaf `fv_btb_flush.sv` unbounded (P_SIZE=8, covers 15/15, 2/2 mutations); EXU-level BMC d4/d5/d6 PASS, covers 35/35 depth 5, negative control CAUGHT at d6; IFU flush wiring BMC d6 PASS, negative control CAUGHT. **Variant B** shadow-monitor contract BMC d4/d5 PASS (covers 38/38 depth 5) + proposal; RTL unchanged. **Corrupt/non-SMC limitation remains; 4-state formal tool blocker (only 2-state Yosys 0.71+z3 5.4.1).** | **OPEN** |
| Performance (M5) | **Unchanged** (RTL identical to measured fixed RTL): P01–P05 Δcycles **−20.67%**, +stress **−24.60%**; CFG-01 cycles **696**; `loops` 30374, `pattern` 23536, `callret` 36915, `sort` 59508, `lfsr` 51598, `mix` 26049, `stress` 352611; P01–P05 agg **227980**, +stress **580591**; IPC 0.615→0.775 / 0.622→0.825; MPKI 61.8/61.9; dir accuracy 77.3%/77.7% vs 29.6%/27.5% always-NT; CFG-01 row identical; MPKI/dir-accuracy not re-measured | MET (in-scope) |
| Config matrix (M6) | **52/52** build+smoke PASS (`failures=0`, `micro_bad=0`, `repeat_match=yes`, **273 s**); CFG-01/02/09/12 **83/83**, CFG-13 **44/44** RVC-free (2 new RVC-dependent tests excluded), CFG-15 **37×6/6**, CFG-16 excluded (F18); clean regression 2026-12-25 (`/tmp/int4_logs/cfg.log`, `/tmp/int4_cfg/`) | MET (caveats) |
| C29 / CFG-14 (4-state X) | L1 **130/0** + core **90/90 PASS** (74 plain + 16 special; 5 new trap/error specials with `SB_FULL_TRAPS`/env; `xfail=0`, SVA failures=0; injection active; 4-state xsim, `run_x4.sh`, `/tmp/int4_logs/x4.log`, `/tmp/x4_int4/summary.txt`); mid/late specials not in X4 default list (90, not 93); formal 4-state (FV-012) open | **PASS (sim) / OPEN (formal)** |
| CG-09 / code coverage | CG-09 **31/34** config-matrix merged (13/13 PASS, `failures=0`; 3 structural cross — proposed waivers, not approved; default-run 12/34); **COV2: Verilator codecov 143/143 L2** (139 default = 83 BPU + 56 ISA, plus 4 additive wait-state runs; Verilator 5.055, provisional): RTL **69.51/62.80/71.31/62.55**; BPU 95.45/95.24/92.86/**85.54**; IFU **96.74/97.24/96.49/80.91**; EXU 98.90/98.00/91.23/**83.04**; scope **97.36/97.21/94.00/83.56**; uncovered sha `41e33a26…`, toggle sha `19a06684…`; closed IFU line 450, branch 450 `else`, 7 expr, 4 toggle; **§5.3 targets NOT met AND proven unreachable in current scope** (line 221/227=97.36%, debug max 98.68% ⇒ ≥99 impossible; branch 279/287=97.21%, debug max 98.60%; expr 642/683=94.00%, M-mode max 94.14%, debug+warm reset 97.07% ⇒ ≥95 unreachable in M-mode; toggle 8542/10222=83.56%, M-mode max 84.14%, debug 85.63% ⇒ ≥90 impossible; FSM 100% not measured — no tool, deferred); **owner decision on §5.3 target/waiver/exclusions needed**; FSM/MC-DC deferred. **xsim 2023.2 `--cc_type sbct`: 101/101 PASS, rc=0, 890 s; SCOPE 96.87/96.90/96.00/32.16%** (not rerun for COV_WAIT); remaining debug/HDU, structural `q_full`/`discard_cnt`/1243/1301/1053, toggle structural/open; tests-partially-done | **PARTIAL (M6)** |
| C31/OI-03 follow-up + T-1/T-3 | **Integrated in `171a073`, carried in `71a681a`:** 5+2 tests + model extensions; C31 follow-up **Integrated/Verified with documented limitations** (NMI absent non-feature; debug entry/exit with pending IRQ unreachable in TB; `MIE=1` store→IRQ timing-dependent → tests use `MIE=0`→`csrsi`); **T-1** `bpu_smc_ibtb_other` covers CG-13 `other×hit`/`hit×btb_wins`, **T-3** `bpu_ras_early_trained` integrated (bin `early×trained` unreachable — W-33 keep corrected rationale); **T-4** structurally unreachable (N-3 candidate); **T-2** config-scoped plan | **Integrated/Verified (C31 with limitations); M3 PARTIAL** |
| Дефекты RTL | **D-01/OI-11 — Fixed / Closed (verified)** (`7c15546`, merged `b91cee9`; imem 498/498, A-037 fails=0); **D-02/OI-13 — Fixed / Closed (verified)** (`7781aa6`; BTB flush on `fence.i`; `bpu_smc_btb*` 3/3, imem 498/498); RTL unchanged in `71a681a` | **CLOSED (verified)** |

**Что не закрыто и почему (после clean-регрессии 2026-12-25 на `71a681a`).**
(1) **M2 OPEN:** **136 proposed waivers не одобрены**; **117 remaining** (CG-04 1, 06 1, 08 1, 09 19, 10 95; CG-01/02/03/05/07/11/12/13 — 0). **Functional coverage не изменилась** после COVLINE+COVTOG, COV2 и BINS2 (0 closed/0 new bins; 253 uncovered identical; BINS2 — анализ достижимости). W-35/W-37 covered/removed (T-1); **W-33** keep with corrected rationale (T-3 integrated; `early×trained` unreachable due to reset/model-edge timing, not crt0); **BINS2 (`0b76537`): N-1 CG-04 `rvc×p1×rviun_straddle` и N-2 CG-06 `steer_misfetch×halfword` структурно недостижимы при контракте** (SMC только с `fence.i`, D-02 fix A); SMC без `fence.i` (вне контракта) снимает барьер (диагностики `bpu_smc_rvc_p1_nofence` hit=2, `bpu_smc_misfetch_half` hit=1; с `fence.i` hit=0), **только в `proposals/bins2_diag/`, не baseline**; N-2 rationale исправлен (in-contract верно, out-of-contract неполно); **рекомендация: reclassify N-1/N-2 remaining→waiver** — при approval: proposed **138**, remaining **115**, adjusted **709/824 = 86.04%**; с N-3: **139/114/86.15%** (не одобрено); **N-3** `imem×yes` structurally unreachable candidate (T-4) — if only N-3 approved 137/116, adjusted 85.94%; **T-2** CG-07 BHT16/BTB256 config-scoped plan (not implemented); CG-09 3 structural cross proposed. Owner 2026-12-21: separate revised/minimized waiver list; metric bins vs Score (OI-10).
(2) **M3 PARTIAL:** D-01/D-02 fixed/verified; **C31/OI-03 follow-up integrated/verified** (carried from `171a073`) — closed as functional scope with **documented limitations** (NMI absent non-feature; debug entry/exit unreachable; MIE=1 store→IRQ timing); owner acceptance of limitations remains; RAS check done 2026-12-25 (no architectural error; RTL unchanged; test proposal `bpu_ras_fencei`); **COVLINE+COVTOG integrated** (14 new tests; ISS/TB error-injection/TDU/trigger model; `+SB_FULL_TRAPS` default off) and **TB-only fix** `scr1_memory_tb_ahb.sv` (pipelined SIM_IRQ read under random ack; RTL/ISS unchanged; 10/10 isolated + 498/498 sweeps); formal 4-state belongs to M4.
(3) **M4 OPEN:** re-run PASSED only bounded/small-config (2-state), unchanged in `INT4`. FORMAL4 progress: default-size bounded PASS; fix A (SMC+`fence.i` flush) formally proven at leaf (unbounded P_SIZE=8), EXU/IFU d6; variant B (EXU target compare) shadow-monitor contract bounded PASS + proposal, RTL not changed. Remaining: default-size unbounded (except RAS4), remove FV-016 corrupt/non-SMC limitation, 4-state FV-012 (no tool), FV-014 unbounded/GSHARE, assumptions A-env/A-exu approval.
(4) **M5 MET (in-scope, fixed RTL):** unchanged numbers (CFG-01 cycles 696; aggregates 227980/580591); claims `bpd_docs/` not reproduced/confirmed; P06/P07/P09 out-of-scope; CFG-12 queue-2 waiver pending; CG-10 41/136 default (`-a` 44/136).
(5) **M6 PARTIAL:** matrix 52/52 (CFG-01/02/09/12 83/83, CFG-13 44/44, 273 s), CG-09 31/34, **COV2: Verilator 143/143** (139 default + 4 wait-state; provisional; RTL 69.51/62.80/71.31/62.55; BPU toggle 85.54; IFU 96.74/97.24/96.49/80.91; EXU 98.90/98.00/91.23/83.04; scope 97.36/97.21/94.00/83.56), xsim **101/101** (890 s; SCOPE 96.87/96.90/96.00/32.16%; not rerun for COV_WAIT); **§5.3 targets not met and proven unreachable in current scope** (COV2 §4–§5: line 221/227=97.36% — debug max 98.68% ⇒ ≥99 impossible; branch 279/287=97.21% — debug max 98.60%; expr 642/683=94.00% — M-mode max 94.14%, debug+warm reset 97.07% ⇒ ≥95 unreachable in M-mode; toggle 8542/10222=83.56% — M-mode max 84.14%, debug 85.63% ⇒ ≥90 impossible; FSM 100% not measured); **owner decision on §5.3 target/waiver/exclusions needed**; coverage-closing tests **partially done** (COVLINE/COVTOG + COV2 closed IFU line 450/branch 450/7 expr/4 toggle; remaining debug/HDU, structural `q_full`/`discard_cnt`/1243/1301/1053, toggle structural/open); FSM/MC-DC deferred (tool later, not waiver); waiver/exclusion list not approved (review 118 keep/11 reclassify/9 drop→test prepared 2026-12-25; T-1 integrated so recount pending).
(6) **M7 OPEN:** **backend unchanged** (RTL identical): FPGA core-cluster measured 2026-12-25 (`proposals/BACKEND.md`: LUT 13824 vs 14060, FF 7738 vs 7756, WNS +2.578 vs +1.664 ns @30MHz, power 0.126 vs 0.128 W vectorless; durable logs; raw utilization/power reports not preserved, regenerate ~20min); **ASIC sign-off open** (no PDK/OpenSTA/SAIF). Final clean-tree regression on release commit, review and owner sign-off pending. **L1 leaf/replay and `run_perf.sh` not re-run in INT4** (RTL/TB L1 unchanged; M5 numbers confirmed by CFG-01 row).

*(Historical states: `71a681a` 83/101 → 709/962/86.1011/136/117/85.84%, codecov 139/139 (96.92/96.86/92.97/83.53 — pre-COV2); `171a073` 69/87 → 709/962/86.1011/136/117/85.84% (`proposals/INT3.md`); fixed-RTL `f9eeb05` 62/77 (707/962, 85.8847, 138/117, 85.80%; `proposals/FIXINT.md`); C31-baseline 58/72 (`proposals/INTEGRATED_C31.md`); pre-fix `bpd@8b25359` — D-01/D-02 open — `proposals/D01_FIX.md`, `D02_FIX.md`, `COMBINED.md`.)*

---

## 2. Scope, baseline, reference models

### 2.1 Scope

**In scope:** fixed RTL `bpd@7781aa6` (committed `bpd`; pre-fix `bpd@8b25359` — historical) — BTFN, BHT, BTB, IBTB, RAS, steer-классы
`safe`/`rvc_low`/`rvi_unaligned`, head-предсказание, redirect priority и интеграция в
`scr1_pipe_ifu`/`scr1_pipe_exu`; план Rev. 1.1. **CO-01** (§0.2.1): L1 — grey-box unit-окружение
пяти листовых блоков; интегрированная логика (очередь, steer, head, redirect) проверяется core
predictor harness на реальном IFU/EXU; функции, матрица и exit criteria не менялись.
**Уровни:** L1 (`tb/uvm/bp`), L2 lock-step (`sim/bpu_l2`) + core UVM (`tb/uvm/core`), L3 SVA,
L4 formal, L5 performance, L6 config.

**Out of scope:** кремний/плата; CoreMark и Embench (A-10/OI-01; P06/P07/P09 out-of-scope, P09 partial micro sweep); `SCR1_NO_DEC_STAGE`/F18 (A-02/OI-02, CFG-16); gshare (A-09); полная формальная проверка RV32IMC; TP-071/F-026 optional profile counters (owner 2026-12-21 — out of scope). **Synthesis/STA/area/power:** **owner 2026-12-21 — backend required; 2026-12-25 выполнены FPGA-измерения (Vivado 2023.2 post-route, `scr1_top_axi`, Nexys4DDR `xc7a100t`, 30 MHz, core-cluster OOC; fixed vs pre-fix; `proposals/BACKEND.md`); ASIC PDK/OpenSTA/SAIF отсутствуют — ASIC sign-off открыт (M7)**. **C31/OI-03** интегрирован в baseline (P2, closed; `bpu_irq_soft/ext/timer` + C31F 5 тестов + COVLINE/COVTOG 14 тестов в текущем **83/101-наборе** (69/87 в `171a073` historical); **follow-up Integrated/Verified with documented limitations** — NMI absent non-feature, debug entry/exit unreachable in TB, MIE=1 store→IRQ timing-dependent; owner acceptance of limitations remains; §5.1); **T-1/T-3 integrated** (W-35/W-37 covered/removed; W-33 keep corrected rationale; T-4 structurally unreachable — N-3 candidate; T-2 config-scoped plan); **B10 trace replay** — интегрирован/verified (P2; baseline `71a681a`: L1 9/9 (not re-run; carried), replay 622 цикла, core 101/101, X 90/90; `171a073` 87/87, X 76/76, +2 бина historical; history `8544964`/58-72); TP-063 implemented; **COVLINE + COVTOG** — интегрированы в `71a681a` (14 тестов; TB-only fix `scr1_memory_tb_ahb.sv`; RTL unchanged; [`proposals/INT4.md`](proposals/INT4.md)); **COV2** — wait-state coverage runs в `run_codecov.sh` (`6e5aba7`; 139 default + 4 wait = **143/143**; RTL/TB/tests unchanged; [`proposals/COV2.md`](proposals/COV2.md)); **BINS2** — анализ достижимости N-1/N-2 (`0b76537`; структурно недостижимы при контракте; SMC-без-`fence.i` диагностики только в `proposals/bins2_diag/`, не baseline; [`proposals/BINS2.md`](proposals/BINS2.md)); **TP-064 implemented/verified (RM-01 mutation controls)**; **RM-02 offline (`bpsim`) dropped by user — final, not claimed**.

### 2.2 Baseline and hygiene

- **Текущий RTL baseline:** `0b76537` (и `71a681a`) содержит fixed RTL `b91cee9` (merge `bpd`: `7c15546` + `7781aa6`); `git diff origin/bpd..0b76537 -- scr1/src` пуст (RTL == `bpd@7781aa6`; RTL/TB/tests не менялись в `71a681a`, `6e5aba7`, `0b76537`). Дизайн-baseline до фиксов — `bpd@8b25359`.
- **Текущий verification baseline `0b76537`:** на `71a681a` интегрированы COVLINE + COVTOG (14 новых тестов: 6 COVLINE `bpu_tdu_trigger`, `bpu_tdu_dtrigger`, `bpu_illegal_csr`, `bpu_wfi_halt`, `bpu_imem_err`, `bpu_dmem_err`; 8 COVTOG `bpu_btb_toggle`, `bpu_ibtb_toggle`, `bpu_addr_toggle`, `bpu_ras_toggle`, `bpu_data_toggle`, `bpu_straddle_toggle`, `bpu_mret_toggle`, `bpu_trap_csr`), ISS/TB error-injection (`IMEM_ERR_LO/HI`, `DMEM_ERR_LO/HI`; default off), TDU/trigger ISS model, `+SB_FULL_TRAPS` (default off), TB-only fix `scr1_memory_tb_ahb.sv` (pipelined SIM_IRQ read; 10/10 isolated, 498/498 sweeps), CFG-13 excludes `bpu_imem_err`/`bpu_mret_toggle`; **COV2 (`6e5aba7`)** — `run_codecov.sh` default 139 L2 + 4 additive wait-state L2 runs (`COV_WAIT=1`: `bpu_wfi_halt`, `bpu_imem_err` × `IMEM_PATTERN=FFFFFFF0`, `00000000`; `COV_WAIT=0` disables) = **143/143 PASS** (~2m40s); **BINS2 (`0b76537`)** — анализ достижимости N-1/N-2 (структурно недостижимы при контракте); диагностики только в `proposals/bins2_diag/` (не baseline); RTL/TB/tests unchanged. **83 BPU tests / 101 core runs (71 plain + 30 special) / 56 ISA.** Clean regression 2026-12-25 (`71a681a`) carried unchanged: all executed gates PASS (`proposals/INT4.md`; logs `/tmp/int4_logs/*` ephemeral); COV2 logs `/tmp/cov2_*`; BINS2 logs `/tmp/bins2_*` (ephemeral). Однокоммитный финальный re-run на release commit ещё не выполнялся (§7.4(f)).
- Build-local копии RTL — только BPU-off baseline (`src_off`, 7 enable-макросов, diff сохранён) и config matrix (патч только `scr1_arch_description.svh`); в M5/M6-прогонах репозиторный RTL не менялся; fixed RTL — коммиты `7c15546`/`7781aa6` в `bpd`, влиты `b91cee9`.
- Существующие тесты/скрипты не переписывались; новые артефакты — отдельные файлы (COVLINE — 6 tests + ISS/TB error-injection/TDU/trigger model + `+SB_FULL_TRAPS` + BPU-A-028 exception; COVTOG — 8 tests + 6 `.ld`; TB fix — `scr1_memory_tb_ahb.sv`; COV2 — `run_codecov.sh` only (+59/−3; `cov2.patch`); BINS2 — analysis + 5 diagnostic `.S/.ld` under `proposals/bins2_diag/` (not baseline); previous C31F — 5 tests + 4 ISS/TB files; WTESTS — 2 tests + `run_cov.sh`; `run_xsim_codecov.sh` sync; FORMAL4 harnesses; collateral model/formal/scripts — `f9eeb05`). Автор один, соавторов нет.
- **Historical:** `171a073` clean regression 69/87 (709/962, 86.1011, 136/117, 85.84%; codecov 125/125; xsim 87/87 701 s; X 76/76; CFG 52/52 290 s; [`proposals/INT3.md`](proposals/INT3.md)); fixed-RTL `f9eeb05` clean regression 62/77 (707/962, 85.8847, 138/117, 85.80%; [`proposals/FIXINT.md`](proposals/FIXINT.md)); до 2026-12-22 baseline `bpd@8b25359` нёс D-01/D-02; C31-baseline 58/72 (`6382ef0`); proposal-пакеты (`d01fix`/`d02fix`/`combined`/`integrated_c31`) сохранены в §5.1 и `proposals/`.
### 2.3 Reference models and checkers

| ID | Модель / checker | Назначение и независимость |
|---|---|---|
| RM-01 | SV predictor reference model (`bp_ref_pkg.sv`) | L1: per-cycle outputs/state + end-of-test table compare; core harness: BHT/BTB/IBTB/RAS, head, steer/redirect; написана по плану/спецификации, не по RTL; события обучения/RAS выводятся независимо |
| RM-02 | Offline trace model (`bpsim`-класс) | **DROPPED by user scope decision (binding correction): not implemented / out of scope in this release**; accuracy/MPKI and RM-01↔RM-02 cross-check **not performed / not applicable**; accuracy claims are not validated by an offline model (grounded instead in independent ISS/RVFI, BPU-off baseline and M5 measurements — `performance.md`, `isa_tests.md`) |
| RM-03 | Независимая ISA-модель (ISS, `rv32_iss.c`, DPI + standalone) | L2: retire stream (pc, pc_next, rd, wdata, trap) + memory; full-trap CSR/trap extension; negative controls компарaтора — 12/12 (§4.3); **COVLINE extensions (default off):** TDU/trigger model (`tselect/tdata*/tinfo`, 4 mcontrol + icount; exec/load/store; action=0 → breakpoint) + AHB error-injection ranges (`IMEM_ERR_LO/HI`, `DMEM_ERR_LO/HI`; cause 1/5/7, tval, запись подавлена, rd не изменён; отдельная семантика straddle-RVI) |
| RM-04 | BPU-off baseline (build-local, 7 макросов) | Δcycles/MPKI; RVFI on/off байт-идентичны и равны ISS, memory идентичен |
| RM-05 | Formal leaf models (`fv_bht/btb/ibtb/ras.sv`) | FPV-эквивалентность/инварианты; написаны заново; re-run 2026-12-25 (и повторно в `INT4` на `71a681a`, без изменений): **59 covers** (BHT 11 + BTB 10 + IBTB 8 + RAS2/4/8 10 each), **4/4** мутации; 2-state; bounded/small-config (FV-001..006/013 unbounded на малых конфигурациях) |
| — | SVA (`bp_assertions.sv`, `bp_core_assertions.sv`) | intent-проверки (протокол/приоритеты/инварианты), не дублируют RM; **37 ID** (A-001..036 + **A-037**; A-012 обновлён под D-01 contract; A-028 exception для IMEM-error fetch stop — COVLINE), 0 failures (101 coverage logs, L2 83/83, X 90/90) |

**Валидация моделей (BPU-RISK-01/TP-064):** **TP-064 Implemented/Verified** — RM-01/scoreboard (обновлён для D-01 `~entered_high` contract и D-02 `btb_flush`; clean regression fixed RTL: default L1 **9/9** PASS)
mutation sensitivity: L1 `+BP_MODEL_MUTATE=<kind>` (negative-control only; default off;
`none`/absent = PASS) injects one fault into RM-01 or its expected-table copy. 9/9 kinds caught
(rc=1, `UVM_ERROR>0`, `model_fault_hits>0`): per-block `bht`→`bp_loop_directed` 20 mismatches
(also pattern 68, random 23), `btb`→loop 2 / alias 8, `ibtb`→alias 4, `ras`→`bp_callret_directed`
21 (also random 287), `btfn`→loop 4 / pattern 2; table-compare `table_bht`/`table_btb`/
`table_ibtb`/`table_ras` (per-cycle outputs unchanged) each caught by end-of-test compare with
1 mismatch (e.g. `table_bht`→loop `BHT state sat[64] dut=00 exp=01`; `table_ras`→random
`RAS state ra[0] dut=00000fbc exp=00000fb8`). Independence: mutating an unexercised block passes
(`bht`/`btb`/`btfn` on callret; `ibtb`/`ras` on loop). Baseline L1 9/9 PASS (0 mismatches;
smoke 2 568, loop 2 688, pattern 2 939, callret 2 801, alias 2 744, reset 2 717, random 6 357,
stress 14 935, replay 8 068 checks), core representative 3/3 PASS with unchanged cycles/checks/
bins (`bpu_callret_kinds` 621/14 850/500 bins, `bpu_safe` 698/19 857/332, `bpu_irq_soft`
376/10 017/362), +0 bins, RTL unchanged; evidence — `proposals/MUT.md`, logs `/tmp/mut_*`, historical validation patch `/home/toast/pvo_mut/mut.patch`. Existing: formal leaf-модели — 4/4 мутации + covers; EXU 7/7, IFU 2/2; L2
компаратор — 12 negative controls ([`isa_tests.md`](isa_tests.md)); SVA — 3 ручные мутации RTL в
`/tmp` пойманы, но не заскриптованы. **RM-01↔RM-02 cross-model не заявляется: RM-02 offline
(`bpsim`) исключён решением пользователя (drop bpsim), scope change — не открытый пункт
TP-064.**

---

## 3. Verification environment

| Компонент | Где | Назначение | Ключевые команды / артефакты |
|---|---|---|---|
| L1 leaf env | `tb/uvm/bp/` | 5 листовых DUT-блоков, RM-01, per-cycle + table compare, leaf SVA A-001..011/019/031/032, directed B02–B04/B07/B09, random B11/B12 | `./scr1/tb/uvm/bp/run.sh build`; `run UVM_TESTNAME=bp_smoke`; [`environment.md`](../tb/uvm/bp/docs/environment.md), [`bp_tests.md`](../tb/uvm/bp/docs/tb/bp_tests.md) |
| Core predictor harness (CO-01) | `tb/uvm/core/` + `pred_if.sv` + `bp_pred_pkg.sv` | observation-only пробы; RM-01 от retire/head; проверка запросов/head/steer/redirect; сэмплер CG-01..07,09,11..13 | [`bp_pred_harness.md`](../tb/uvm/bp/docs/tb/bp_pred_harness.md), [`bp_coverage.md`](../tb/uvm/bp/docs/tb/bp_coverage.md) |
| Core UVM | `tb/uvm/core/` | полное ядро, DPI-ISS `sb_l2`, preload/`prog_if`; хуки `MID_RESET`, `DMEM_STALL`, `SB_ALLOW_DUT_TRAP` | `./scr1/tb/uvm/core/run.sh build`; `run <hex> PRELOAD`; [`scripts.md`](../tb/uvm/bp/docs/tb/scripts.md) |
| L2 lock-step | `sim/bpu_l2/` | Verilator TB + RVFI tap + standalone ISS; strict full-trap compare, 1 MiB memory, TB PASS, commit check; **83 BPU tests** (COVLINE/COVTOG in `71a681a`) | `./scr1/sim/bpu_l2/build_l2.sh`; `./scr1/sim/bpu_l2/run_l2.sh` (`bpu_imem_err`/`bpu_dmem_err` auto env `9000..9004`) |
| ISA + sweep | `sim/bpu_l2/run_isa.sh`, `run_l2_sweep.sh`, `sim/build_isa_tests.sh` | 56 ISA full-trap; 6 dmem × 83 = **498**; 6 imem × 83 = **498** | [`isa_tests.md`](isa_tests.md) |
| ISS/TB error-injection + TDU/trigger | `sim/rvfi_coverif/rv32_iss.[ch]`, `sim/bpu_l2/iss_main.c`, `tb/uvm/core/{dpi_iss.c,scr1_memory_tb_ahb.sv,bpu_uvm_pkg.sv}` | `IMEM_ERR_LO/HI`, `DMEM_ERR_LO/HI` env/plusargs (default off; plusargs to TB, env to DPI-ISS); TDU CSR/trigger model; `+SB_FULL_TRAPS` (default off; full trap flow compare); TB-only **fix** in `scr1_memory_tb_ahb.sv` (pipelined SIM_IRQ read stays in DATA, preload hrdata) | [`proposals/COVLINE.md`](proposals/COVLINE.md), [`proposals/INT4.md`](proposals/INT4.md) §1.6 |
| SVA (L3) | `bp_assertions.sv`, `bp_core_assertions.sv` | **37 ID**, cover/procedural счётчики, `BPU_SVA_SUMMARY` | [`assertions.md`](../tb/uvm/bp/docs/assertions.md) |
| Formal (L4) | `bpd_docs/formal/` | Yosys 0.71 + z3 5.4.1; miters BHT/BTB/IBTB/RAS/IFU; 2-state | [`formal/README.md`](formal/README.md), [`formal/REPORT.md`](formal/REPORT.md); `./run_formal.sh`, `./run_integration.sh` |
| Coverage model/merge | `bp_cov_pkg.sv`, `core/run_cov.sh`, xcrg | 13 CG / 84 CP / 39 cross / 962 бина; событийное сэмплирование; bin-таблица отдельно от Score | `./scr1/tb/uvm/core/run_cov.sh -o /tmp/uvm_cov -w /tmp/cov_work`; [`bp_coverage.md`](../tb/uvm/bp/docs/tb/bp_coverage.md) |
| Config matrix | `sim/run_cfg.sh`, `sim/run_cfg_cg09.sh` | 52 конфигурации: build-local патч, strict L2, micro sweep; CG-09 core UVM/xsim (13 конфигов: all-on + off CFG-02..08, merged 31/34) | [`config_matrix.md`](config_matrix.md); `bash scr1/sim/run_cfg.sh -p 4 -j 5` (prerequisite: один раз `run_perf.sh`); `bash scr1/sim/run_cfg_cg09.sh -p 3` |
| Performance | `sim/run_perf.sh`, `sim/tests/benchmarks/perf/` | P01–P05, lfsr, `bpu_stress`; BPU-on/off; self-check, ISS, memory, determinism | [`performance.md`](performance.md); `bash scr1/sim/run_perf.sh` |
| Code coverage | `sim/run_codecov.sh`, `codecov_report.py`, `scr1_ahb_wrapper_cov.c` | Verilator 5.055 line/branch/expr/toggle на **143** L2 = 139 default (83 BPU + 56 ISA) + **4 wait-state** (`COV_WAIT=1` default: `bpu_wfi_halt`, `bpu_imem_err` × `IMEM_PATTERN=FFFFFFF0`, `00000000`; `COV_WAIT=0` → ровно 139; `COV_WAIT_PATTERNS`/`COV_WAIT_TESTS`; COV2 `6e5aba7`; baseline `0b76537`); исторически 139 на `71a681a`, 125 на 69 BPU / `171a073`, 118 на 62 BPU / `f9eeb05`, 114 на 58 BPU / C31-baseline `6382ef0`, 111 на 55 BPU, 109 на 53 BPU | [`code_coverage.md`](code_coverage.md), [`proposals/COV2.md`](proposals/COV2.md); `bash scr1/sim/run_codecov.sh --with-isa` |

**Инструменты:** xsim 2023.2 (UVM/SVA/SFC/xcrg; `--relax` для baseline IFU, RTL не менялся);
Verilator 5.055 (L2/perf/config/codecov; 2-state, не эталон SVA/SFC); formal — Yosys 0.71
(WASI), z3 5.4.1, `yosys-smtbmc`, без `sby`; xpack `riscv-none-elf-gcc` 15.2.0. Ограничения
инструментов — §9.6.

---

## 4. Results by milestone and area

"> **Актуальный статус (baseline `0b76537`, 2026-12-25; RTL/TB/tests unchanged == `71a681a`/`bpd@7781aa6`;
> [`proposals/COV2.md`](proposals/COV2.md), [`proposals/BINS2.md`](proposals/BINS2.md), [`proposals/INT4.md`](proposals/INT4.md), [`proposals/COVLINE.md`](proposals/COVLINE.md),
> [`proposals/COVTOG.md`](proposals/COVTOG.md)):**
> L2 **83/83**, ISA **56/56**, dmem/imem **498/498** (6×83), X L1 **130/0** + core **90/90**
> (74 plain + 16 special), CFG **52/52** (CFG-01/02/09/12 83/83, CFG-13 44/44, 273 s), CG-09
> **31/34**, **COV2 codecov 143/143** (139 default + 4 wait-state; RTL 69.51/62.80/71.31/62.55;
> BPU 95.45/95.24/92.86/85.54; IFU 96.74/97.24/96.49/80.91; EXU 98.90/98.00/91.23/83.04; scope
> **97.36/97.21/94.00/83.56**; **§5.3 targets proven unreachable in current scope** — owner
> decision needed), core **101/101 → 709/962 = 73.70%** (functional unchanged;
> 0 closed/0 new bins), Score 86.1011, 136 proposed/117 remaining, adjusted 85.84%;
> `-a`-equivalent 712/962/86.2763/44/136/114/86.20%; **BINS2:** N-1/N-2 structurally
> unreachable under contract — waiver candidates; diagnostics only in `proposals/bins2_diag/`
> (not baseline); if N-1+N-2 approved: 138/115, adjusted 709/824=86.04%; +N-3: 139/114/86.15%;
> xsim 101/101 (890 s; SCOPE 96.87/96.90/96.00/32.16%; not rerun for COV_WAIT); formal bounded
> PASSED (re-run unchanged) + FORMAL4; M5 fixed-RTL unchanged (CFG-01 cycles 696; aggregates
> 227980/580591); TB-only fix `scr1_memory_tb_ahb.sv` (pipelined SIM_IRQ read; RTL/ISS
> unchanged; 10/10 isolated + 498/498 sweeps). D-01/OI-11 и D-02/OI-13 **Fixed/Closed
> (verified)**. L1 leaf/replay and `run_perf.sh` not re-run in INT4 (RTL/TB L1 unchanged; M5
> confirmed by CFG-01 row).
> Разделы §4.2–§4.6 ниже сохраняют подробные таблицы **`71a681a` 83/101**, **`171a073` 69/87**,
> **fixed-RTL `f9eeb05` 62/77** и **C31-baseline 58/72**; актуальные числа — в блоках
> «Актуально» в начале подразделов, в `COV2.md`/`BINS2.md` и `INT4.md`. Исторические числа
> (codecov 139/139 = 96.92/96.86/92.97/83.53, imem 414/414, X 76/76, codecov 125/125,
> xsim 87/87) не являются текущим статусом.

### 4.1 M1 — environment readiness and L1 leaf blocks (MET)

- L1 `bp_smoke` (B01): PASS, 2 568 проверок, 0 mismatches, SVA failures=0; `bp_sva_directed`:
  PASS, 2 967 проверок, 0 mismatches ([`assertions.md`](../tb/uvm/bp/docs/assertions.md)).
- L1 directed B02–B04, B07, B09 (`bp_loop_directed`, `bp_pattern_directed`,
  `bp_callret_directed`, `bp_alias_directed`, `bp_reset_directed`): PASS, SVA failures=0; B07
  расширен до 4-way BTB-алиасинга ([`test_conditions.md`](../tb/uvm/bp/docs/test_conditions.md)).
- L1 random B11 (`bp_random_test`): SEED=1..4 × 1000 циклов, PASS; B12 (`bp_stress_test`): 20k —
  249 507 проверок; **1M (SEED=7): PASS, 12 355 091 проверка, 0 mismatches, 184 с**.
- Core predictor harness: 0 mismatches, SVA failures=0; RM-01 сверяет BHT/BTB/IBTB/RAS, head,
  steer, redirect. L1-скелет `cg_bp_ops` не входит в M2-модель (по CO-01 13 CG сэмплируются
  core monitor).

### 4.2 M2 — functional coverage and SVA (OPEN)

#### 4.2.1 Merged functional coverage — актуально 101-прогон (`71a681a`); 87/72/77-прогоны — historical

**Актуально (fixed RTL, `71a681a`, clean regression 2026-12-25; [`proposals/INT4.md`](proposals/INT4.md) §3; `/tmp/int4_logs/cov.log`, `/tmp/int4_cov/report/`):**
**101/101 PASS** (71 plain + 30 special; 83 tests; 0 UVM_ERROR/FATAL, 0 SVA failures, 0 mismatches); **709/962 = 73.70%**, xcrg Score **86.1011**, **136 proposed waivers / 117 remaining**, adjusted **709/826 = 85.84%** — **без изменений** vs 87-run `171a073` (**0 closed / 0 new bins**; 253 uncovered identical; per-CG uncovered rows identical). COVLINE+COVTOG (+14 tests) добавили **0 functional bins**: `cg_err_neg` уже 13/13; TDU/access-fault/WFI классы не имеют отдельных бинов в текущей `bp_cov_pkg`; W-35/W-37 остаются covered/removed. Optional `-a`-equivalent (101 + `wl_stress`, 102-db merge): **712/962 = 74.01%**, Score **86.2763**, CG-10 **44/136**, remaining **114**, adjusted **86.20%** (not approved; `bpu_stress` excluded from core default; `-a` not run through full 102-run `run_cov.sh`) — также без изменений. Historical: `171a073` 87-run (62 plain + 25 special; **74 unique hex** = 68 non-stress + 6 benchmark) identical 709/962/86.1011/136/117/85.84%; C31-baseline 72-run (`6382ef0`) 707/962, 85.8847, 138/117; fixed-RTL `f9eeb05` 77-run identical; 55/69 cycle-6 707/962; 67-run 704/962.

| CG | Covered/Total (bin%) | Score% | Proposed waivers* | Reachable | Remaining | Adjusted | M2 target ≥95% |
|---|---|---:|---:|---:|---:|---|---|
| 01 `cg_pred_fetch` | 63/68 (92.6%) | 94.39 | 5 | 63 | 0 | **63/63 = 100%** | при 5 waivers |
| 02 `cg_head_predict` | 77/92 (83.7%) | 91.35 | 15 | 77 | 0 | **77/77 = 100%** | при 15 waivers |
| 03 `cg_resolve_train` | 122/181 (67.4%) | 86.42 | 59 | 122 | 0 | **122/122 = 100%** | при 59 waivers |
| 04 `cg_steer` | 66/74 (89.2%) | 94.35 | 7 | 67 | **1** | **66/67 = 98.5%** | при 7 waivers |
| 05 `cg_ras` | 92/100 (92.0%) | 90.45 | 8 | 92 | 0 | **92/92 = 100%** | при 8 waivers |
| 06 `cg_redirect` | 96/122 (78.7%) | 89.32 | 25 | 97 | **1** | **96/97 = 99.0%** | при 25 waivers |
| 07 `cg_alias` | 34/40 (85.0%) | 94.64 | 6 | 34 | 0 | **34/34 = 100%** | при 6 waivers |
| 08 `cg_ifu_if` | 36/39 (92.3%) | 94.17 | 2 | 37 | **1** | 36/37 = **97.3%** | вне M2 (M3) |
| 09 `cg_config` | 12/34 (35.3%) | 38.89 | 3 | 31 | **19** (default-run; matrix merged 31/34 → 0 reachable) | 12/31 = **38.7%** (matrix merged **31/34 = 91.2%**, 31/31 = 100% при 3 waivers) | нет (default-run); 100% при 3 waivers в matrix |
| 10 `cg_perf` | 41/136 (30.1%) | 58.00 | 0 | 136 | **95** | 41/136 = **30.1%** (`-a`-equiv 44/136; off-union 59/136 historical) | вне M2 (M5) |
| 11 `cg_reset_init` | 20/25 (80.0%) | 88.89 | 5 | 20 | 0 | **20/20 = 100%** | при 5 waivers |
| 12 `cg_err_neg` | 13/13 (100.0%) | 100.00 | 0 | 13 | 0 | **13/13 = 100%** | MET |
| 13 `cg_ibtb` | **37/38 (97.4%)** | **98.44** | **1** | 37 | **0** | **37/37 = 100%** | ≥95% при 1 waiver |
| **TOTAL** | **709/962 (73.70%)** | **86.1011** | **136** | **826** | **117** | **709/826 = 85.84%** | **нет** (waivers не одобрены) |

\* — proposed waivers, **не одобрены**; в xcrg остаются uncovered; approval — verification lead + design owner (§5.3/§7.4).

**CG-13 `cg_ibtb` (T-1):** **37/38** (was 35/38): `x_class_hit` **10/10** — including `other × hit` hit=1; `x_hit_prio` **7/8** — including `hit × btb_wins` hit=1; remaining **W-36 `x_hit_prio: miss × ibtb_wins`** hit=0 (proposed waiver). W-35/W-37 covered by `bpu_smc_ibtb_other` (SMC+fence.i; IBTB is not flushed; functionally safe — `ibtb_predict_vd=0`).

**Замечания.** (1) 117 remaining: CG-04 1, 06 1, 08 1, 09 19, 10 95 (CG-01/02/03/05/07/11/12/13 — 0). (2) CG-04 1 remaining = `rvc×p1×rviun_straddle` (N-1); CG-06 1 = `steer_misfetch×halfword` (N-2); CG-08 1 = `imem×yes` (N-3, structurally unreachable — T-4; if only N-3 approved 137/116, adjusted 85.94%). **BINS2 (`0b76537`; [`proposals/BINS2.md`](proposals/BINS2.md)): N-1 и N-2 структурно недостижимы при действующем контракте** (SMC только с `fence.i`, D-02 fix A): N-1 — противоречие BTB-записи (RVI-high ⇒ `w0[17:16]==11`) и `fetch_decode` RVC-high (требует `w0[17:16]!=11`); N-2 — halfword-цель только для RVC-low/RVI-high, BHT-индекс совпадает, valid-BHT MSB 1→0 без mispredict невозможен (BFS + 1-цикл consume→retire). **SMC без `fence.i` (вне контракта)** снимает барьер: диагностики `bpu_smc_rvc_p1_nofence` hit=2, `bpu_smc_misfetch_half` hit=1 (L2/core PASS; с `fence.i` hit=0) — только в `proposals/bins2_diag/`, **не baseline-тесты**; прежний rationale N-2 «SMC не снимает барьер» **неполон** (верен in-contract, не out-of-contract). **Рекомендация: reclassify N-1/N-2 remaining→waiver**; при approval N-1+N-2: proposed **136→138**, remaining **117→115**, covered 709/962 без изменений, adjusted **709/824 = 86.04%**; с N-3: **139/114/86.15%** (не одобрено). Baseline остаётся 83/101, 709/962, 136/117, 85.84%. (3) **W-33** `cg_reset_init: x_stage_before early×trained` — keep with corrected rationale: T-3 `bpu_ras_early_trained` integrated and passes, but target bin is unreachable due to model reset-hook ordering (N≤10 → `early×clean`, N≥11 → `mid×trained`; harness/model-edge timing, not crt0). (4) **T-2** CG-07 `x_bht_n_btb_n` (6 bins): config-scoped plan (BHT16/BTB256 CFG + directed alias test + merge), not implemented; remains proposed waiver. (5) CG-09 12/34 default-run; M6 config-matrix merged 31/34 (3 structural cross proposed, not approved). (6) CG-10 41/136 default; 95 remaining = 24 CoreMark/Embench out-of-scope + 2 structural + 51 per-workload cross + stress/off (historical off-union 59/136 not re-run). (7) M2 metric ambiguity (bins vs Score, OI-10) remains; at adjusted ≥95% with waivers CG-01/02/03/04/05/06/07/11/12/13 pass (CG-09 100% in matrix with 3 waivers). (8) Run composition: **101 = 71 plain + 30 special** = 87 baseline (62 plain + 25 special) + 9 new plain (8 COVTOG + `bpu_wfi_halt`) + `bpu_trap_csr` plain + 5 COVLINE special-only (`bpu_tdu_trigger`, `bpu_tdu_dtrigger`, `bpu_illegal_csr`, `bpu_imem_err`, `bpu_dmem_err`; `SB_FULL_TRAPS` + env `9000..9004` for error tests); plain excludes `bpu_stress`, special-only tests and isa-base runs. 83 tests = 69 baseline + 6 COVLINE + 8 COVTOG. **Functional bins: +0 closed / +0 new** (new tests add no dedicated bins); **BINS2** — 0 closed (analysis only; diagnostics not baseline). Historical 87-run: 62 plain + 25 special, 74 unique hex; 72-run: 54+18, 63 hex; 77-run: 55+22, 67 hex; 78-run (`-a`): 68 hex.

#### 4.2.2 SVA (BPU-A-001..037) — MET (cover fallback); историческая таблица 36 ID

**Актуально (`71a681a`):** **37 ID** — BPU-A-001..036 + **BPU-A-037**; **0 failures** in clean regression — 101 coverage logs, L2 83/83, X 90/90, CFG 52/52 / CFG-09. **A-037**, **A-028**, **A-016** hits=1 (`bpu_misfetch`), **A-035** directed gap closed (`bpu_rvclo_odd`, `unaligned=1`) carried from 87-run (counts not re-tabulated for 101; 87-log detail below is historical): A-037 across 87 logs suppressed=1455 (12 runs)/steer=32861 (50 runs), fails=0; A-028 hold-branch `req_no_ack>0` 3 runs (384), fails=0. COVLINE adds BPU-A-028 exception for IMEM-error fetch stop (`imem_err_stop`/`$past`); A-012 updated for D-01 contract `(safe | rvc_low) & ~entered_high`. Cover fallback (xsim 2023.2 `cover property` not executed → procedural hit counters). Historical 36-ID/C31-baseline detail below:

36/36 ID реализованы (L1: A-001..011, A-019, A-031, A-032; core: A-012..018, A-020..030,
A-032..036), **0 failures** в обязательных прогонах (`bp_smoke`, `bp_sva_directed`, core
`bpu_safe`/`bpu_rvclo`/`bpu_straddle`/`bpu_ibtb`, **72/72** coverage-прогон, **58/58** L2;
новые `bpu_straddle_pair`/`bpu_misfetch_q4` и C31 `bpu_irq_soft/ext/timer` — SVA failures=0);
L1 `bp_smoke` перезапущен — PASS 2568 проверок, 0 mismatches, L1 SVA 0). Таблица
hits/fails по ID — [`assertions.md`](../tb/uvm/bp/docs/assertions.md).

- **A-016** (steer misfetch): `bpu_misfetch` — **hits=1, fails=0** (82 инструкции, 117 циклов,
  0 mismatches); механизм — halfword/BHT-index bit1 mismatch, не BHT-алиас.
- **A-028** hold-ветка: в default-прогонах без wait-state `req_no_ack=0`; после I-side TB
  fix (`imem_hready`) в прогонах с `+IMEM_STALL=55555555/AAAAAAAA/7FFFFFFF/00000000/1/3`
  `req_no_ack>0` (`bpu_safe` 473, `bpu_ras` 136/124, `IMEM_STALL=1` 14604), `A-028 fails=0`; consequent свойства допускает next-cycle
  redirect/stop (старый запрос не принят); ветка **exercised, не вакуумна**; условие
  «ответ требует запроса» покрыто (`hits>0`).
- **A-035**: directed gap **закрыт** `bpu_rvclo_odd`: `A035[unaligned]=1` (hits=4, fails=0),
  цель `word+2` (target[1]=1), `entered_high=1`; ранее в `bpu_rvclo`/`bpu_safe`/`bpu_misfetch`
  было `unaligned=0`; random (`bpu_rand1/3/4/5/6`) также даёт `unaligned>0`. Остаётся
  A-028 hold-ветка exercised (I-side wait; fails=0); A-035 закрыт.
- **Cover fallback:** `cover property` в xsim 2023.2 не исполняется (`XSIM 43-4127`) →
  процедурные `hits`; `cover property` сохранены для formal/coverage (A-07/A-08).
- **Мутации SVA:** 3 ручные мутации RTL в `/tmp` (BHT saturation, rvclo squash, BTB training
  scope) пойманы; скрипты не архивированы.

### 4.3 M3 — core-level functional verification (PARTIAL: functional scope integrated; owner acceptance of C31 limitations + M4 formal remain)

**Актуально (baseline `71a681a`, 2026-12-25; [`proposals/INT4.md`](proposals/INT4.md), [`proposals/COVLINE.md`](proposals/COVLINE.md), [`proposals/COVTOG.md`](proposals/COVTOG.md)):**
D-01/OI-11 и D-02/OI-13 **Fixed/Closed (verified)** (`7c15546`/`7781aa6`; RTL == `bpd@7781aa6`; RTL unchanged in `71a681a`).
L2 **83/83 PASS** full-trap + memory (71 hand-written + 12 random; 69 baseline + 6 COVLINE + 8 COVTOG; includes D-02 `bpu_smc_btb*`, recovery `bpu_steer_rvc_misfetch`, C31 `bpu_irq_{soft,ext,timer}`, C31F 5, T-1 `bpu_smc_ibtb_other`, T-3 `bpu_ras_early_trained`); ISA **56/56**; dmem **498/498** (6×83); **imem 498/498** (6×83; `bpu_overlap_rvi` 6/6); X-sweep L1 **130/0** + core **90/90** (74 plain + 16 special); core UVM **101/101** (71 plain + 30 special) → 709/962 = 73.70%, Score 86.1011, 136/117, adjusted 85.84% (**functional unchanged**; 0 closed/0 new bins); optional `-a`-equivalent 712/962/86.2763/CG-10 44/136/114/86.20%.
**BINS2 (`0b76537`):** N-1/N-2 structurally unreachable under contract; SMC-without-`fence.i` diagnostics only in `proposals/bins2_diag/` (out-of-contract evidence, not baseline; baseline 83/101 unchanged); N-2 rationale corrected — [`proposals/BINS2.md`](proposals/BINS2.md). **COVLINE + COVTOG — integrated in `71a681a`:** 14 new tests; ISS/TB error-injection (`IMEM_ERR_LO/HI`, `DMEM_ERR_LO/HI`; default off), TDU/trigger model, `+SB_FULL_TRAPS` (default off), `run_l2.sh` auto env `9000..9004`, BPU-A-028 exception; CFG-13 excludes 2 RVC-dependent tests (`bpu_imem_err`, `bpu_mret_toggle`); **TB-only fix** `scr1_memory_tb_ahb.sv` — COVTOG выявил при random ack (`DMEM_PATTERN=00000000`) баг TB: pipelined SIM_IRQ read в DATA-ветке уходил в IDLE → мастер сэмплировал `HRESP=ERROR` → load access fault (`mcause=5`, `bpu_data_toggle`: dut=1075 ref=1043); fix preload `dmem_hrdata_l` и остаться в DATA; **RTL/ISS не менялись**; 10/10 isolated + 498/498 sweeps PASS.
**C31/OI-03 follow-up — Integrated/Verified with documented limitations** (C31F integrated in `171a073`, carried in `71a681a`; 5 new tests `bpu_irq_{vectored,timer_mtime,ipic,wfi,reset_pending}` + ISS/TB model `mtime`/IPIC16/vectored `mtvec`): NMI absent in SCR1 — architectural non-feature; debug entry/exit with pending IRQ unreachable in TB (no JTAG/DM driver, `tck=0`) — limitation; store→IRQ at `MIE=1` microarchitecturally timing-dependent (`exu2csr_take_irq = csr2exu_irq & ~exu_busy`), tests use `MIE=0` → `csrsi`. **C31/OI-03 follow-up is closed as integrated/verified within these documented limitations; owner acceptance of limitations remains.**
**RAS flush on `fence.i`** — checked 2026-12-25 (`proposals/RAS_CHECK.md`): no architectural error; stale RAS prediction corrected by EXU (`ras_hit`, `ras_miss=2`); RTL unchanged; directed test `bpu_ras_fencei` is a proposal, not in baseline; optional blanket flush not adopted. **T-1/T-3 integrated** (T-1 closes CG-13 `other×hit`/`hit×btb_wins`; T-3 integrated, target bin `early×trained` unreachable → W-33 keep corrected rationale); **T-4 structurally unreachable** (`imem×yes`; N-3 candidate); **T-2** config-scoped plan (not implemented).
**M3 remains PARTIAL:** functional scope integrated; open: owner acceptance of documented C31 limitations, M4 formal (including 4-state), formal FV-016 limitation. Historical C31-baseline 58/72 table below:

Historical C31-baseline 58/72 table below:

| Проверка (historical C31-baseline 58/72) | Результат | Evidence |
|---|---|---|
| L2 BPU (58 тестов) | **58/58 PASS** full-trap, **58/58 memory images** (1 MiB), 0 mismatches, TB `OK PASS`, включая `bpu_trap`, `bpu_trap_p2`, `bpu_trap_q0`, `bpu_trap_q4`, `bpu_overlap_rvi`, `bpu_redirect_prio`, `bpu_straddle_pair`, `bpu_misfetch_q4`, `bpu_irq_soft/ext/timer` и 3 misaligned | `/tmp/c31int_l2` (commit `89154fe` + `c31.patch`; RTL identical), `L2 summary: 58 passed, 0 failed`; cycle-6 `bpu_straddle_pair` 109 instr, `bpu_misfetch_q4` 217 instr; C31 `bpu_irq_soft` 279, `bpu_irq_ext` 370, `bpu_irq_timer` 245 instr; лог `/tmp/c31int_l2_full.log`; [`environment.md`](../tb/uvm/bp/docs/environment.md) |
| Состав | 13 базовых (C01–C13: safe, rvclo, straddle, midword, entered_high, ras, ibtb, bht_weak, btb_alias, rvc_loop, stress, indirect, print) + 3 extra (`bpu_alias_loop`, `bpu_misfetch`, `bpu_trap`) + 13 coverage-directed (цикл 1) + 7 directed (цикл 2: `bpu_alias_mix`, `bpu_jalr_static`, `bpu_wrong_path_ras`, `bpu_rvclo_odd`, `bpu_misfetch_rvi`, `bpu_redirect_prio`, `bpu_trap_p2`) + 4 directed (цикл 4: `bpu_redirect_occ`, `bpu_trap_q0`, `bpu_trap_q4`, `bpu_misfetch_occ`) + 1 directed (цикл 5: `bpu_overlap_rvi`) + 2 directed (цикл 6: `bpu_straddle_pair`, `bpu_misfetch_q4`) + 3 directed (C31: `bpu_irq_soft`, `bpu_irq_ext`, `bpu_irq_timer`) = **46 рукописных** + 12 random = **58** | [`test_conditions.md`](../tb/uvm/bp/docs/test_conditions.md) |
| C31 IRQ directed (3) | `bpu_irq_soft`, `bpu_irq_ext` (IPIC line0 + приоритет ext>soft), `bpu_irq_timer` — PASS в L2 full-trap (279/370/245 instr), core UVM UVM_ERROR=0/SVA=0/0 mismatches (280/371/246 instr; 375/522/319 cycles), X4 (xfail=0), CFG-01/02/09/12/13; self-check + ISS lock-step | [`test_conditions.md`](../tb/uvm/bp/docs/test_conditions.md), §5.1 |
| 13 coverage-directed | `bpu_callret_kinds`, `bpu_alias_deep`, `bpu_trap_ebreak`, `bpu_trap_illegal_{raw0,all1,funct3,opcode}`, `bpu_trap_misalign_{t2,other}`, `bpu_trap_store_misalign`, `bpu_fencei`, `bpu_reset_{trained,steered}` — PASS в core UVM и L2 | [`test_conditions.md`](../tb/uvm/bp/docs/test_conditions.md) |
| ISA (C26) | **56/56 PASS**, 14 592 инструкции, 68 trap-записей, 0 mismatches, 56/56 memory (262 144 слова); rv32ui 39, rv32mi 8, rv32um 8, rv32uc 1; переподтверждён 31 с (C31-baseline, build `89154fe`/data commit `6382ef0`) | [`isa_tests.md`](isa_tests.md) |
| Wait-state sweep (C27) | **dmem 348/348 PASS** (6 паттернов × 58) + **imem 345/348** full 6×58 (57/58 тестов проходят все 6 паттернов = 342/342; `bpu_overlap_rvi` 3/6: FAIL на `55555555`, `AAAAAAAA`, `00000000`; новые `bpu_straddle_pair`/`bpu_misfetch_q4` проходят все 6, включая три проблемных; affected tests = `bpu_overlap_rvi` only; ранее 315/318 (6×53), 288/288 (6×48) + 24/24 (6×4)); паттерны `FFFFFFFF`, `55555555`, `AAAAAAAA`, `7FFFFFFF`, `FFFFFEFE`, `00000000`; full-trap + memory; логи `/tmp/c31int_dmem_sweep.log`, `/tmp/c31int_imem_sweep.log` | `run_l2_sweep.sh`; [`scripts.md`](../tb/uvm/bp/docs/tb/scripts.md) |
| Core UVM coverage-прогон (C28) | **72/72 PASS**: `UVM_ERROR=0`, `UVM_FATAL=0`, `BPU_SVA_SUMMARY CORE failures=0`, `sb_l2 0 mismatches`; **707/962 бинов, score 85.8847**; 54 обычных + 18 специальных, 63 уникальных hex; `bpu_irq_*` PASS | `/tmp/c31int_cov_work/` (C31-baseline 72-прогон; лог `/tmp/c31int_cov.log`); исторически `/tmp/cov_final2_work/` (67-прогон циклов 4–5, 704/962, score 85.799); [`bp_coverage.md`](../tb/uvm/bp/docs/tb/bp_coverage.md) |
| Negative controls | 12 synthetic corruption в L2 (full-trap ISA, BPU envelope, memory) — все обнаружены | [`isa_tests.md`](isa_tests.md) |

**Хуки и режимы.** `FULL_TRAPS=1` (default) — полный CSR/trap-режим ISS, сравнение
handler-потока, всех trap-записей, точной длины и memory; `FULL_TRAPS=0` — legacy envelope
(trap-запись + tail `0x1C0`→`SIM_EXIT`, memory compare для trap-теста пропускается), только
для отладки/совместимости. UVM core scoreboard — legacy DPI-ISS; misaligned — opt-in
`+SB_ALLOW_DUT_TRAP` (сравниваются pc/pc_next, trap tail до `0x1C0`, `a0==0`;
`mcause/mtval` проверяет handler). `+MID_RESET_AT_CYCLE/LEN` — mid-run reset (`mid_rst_n`;
RM-01 сохраняет pre-reset состояние; `sb_l2` перезапускает ISS-окно). `+DMEM_STALL` — реальный
dmem wait-state; `+IMEM_STALL` — I-side wait-state после TB `imem_hready` fix (`1d5d84d`;
копия `tb/uvm/core/scr1_memory_tb_ahb.sv` используется core/L2/cfg/perf/codecov; RTL не
изменён; default `FFFFFFFF` бит-в-бит эквивалентен). `+LATE_RESET_AT_END` — reset после
`SIM_EXIT`; `+X_INJECT`/`X4_MONITOR` — только в `/tmp`-копии `tb_top` через `run_x4.sh`
(C29/CFG-14; repo `tb_top` не изменён).

**Открытые пункты M3:** C29/CFG-14/TP-057 закрыты на уровне 4-state симуляции (`run_x4.sh`
с per-run `xsim.dir` и plusarg-гейтом: L1 X-bench 130/0, core all-on **64/64** (57/58 тестов,
`bpu_stress` исключён; 54 plain + 10 special), 117 007 instr, 145 099 cycles, 1 437 492
X-check, X-монитор `xfail=0`, агрегаты §4.6.1; формальный 4-state остаётся открыт —
[`x4_xcheck.md`](x4_xcheck.md); исторически 59/59). **C31/OI-03 интегрирован/закрыт**
(baseline 58 тестов/72 прогона; §5.1). **B10/TP-063/F-026 интегрирован/verified** (baseline commit `8544964`; validation worktree `/home/toast/pvo_b10int` at `53720a1` historical; baseline: L1 9/9,
capture/replay PASS, core 72/72 → 707/962/85.8847/138/117/+0 бинов, X 64/64; full package
62/77 — `proposals/B10INT.md`); **TP-064 implemented/verified (RM-01 mutation controls); RM-02 offline (`bpsim`) dropped by user — scope note; TP-071/F-026 profile counters остаются open**,
формальный 4-state X (FV-012), RAS — A-05/OI-09 (`ras_flush=0`); **RAS check 2026-12-25:**
`fence.i` RAS не сбрасывает, stale-вершина используется как предсказание, EXU сравнивает
`ras_hit` и исправляет redirect; архитектурная корректность подтверждена (`proposals/RAS_CHECK.md`),
flush/restore — future release (optional blanket flush tested, not adopted).
**Подтверждённый дефект baseline D-01/OI-11 (триаж выполнен; см. §5.1):** полный
6×58 I-side sweep даёт **345/348** — `bpu_overlap_rvi` падает на 3 из 6 imem-паттернов
(`55555555`, `AAAAAAAA`, `00000000`), 57/58 тестов проходят все 6 (342/342); новые
`bpu_straddle_pair`/`bpu_misfetch_q4` и C31 `bpu_irq_soft/ext/timer` проходят все 6
паттернов, включая три проблемных; affected tests = `bpu_overlap_rvi` only; dmem 348/348,
default L2 58/58, core UVM 72/72, X-sweep 64/64 PASS. DUT-поток расходится с ISS архитектурно:
на `imem=55555555`/`AAAAAAAA` на PC `0x2002` (high-half `BEQ`, архитектурная цель `0x2042`)
DUT retire'ит `pc_next=0x1702` vs ISS `0x2042`; на `00000000` (random ack) на PC `0x2102`
(high-half `JAL`, цель `0x2142`) DUT retire'ит `pc_next=0xffff2808` vs ISS `0x2142`;
full-trap compare 91 ref vs 118/123 dut, memory mismatch следует за потоком; на повторном
прогоне всех 3 падающих паттернов результат детерминированно воспроизвёлся
(`/tmp/m6c/overlap_imem_*.log`: те же dut=118/118/123 vs ref=91). Тест не входит в число
24 imem-subset цикла 4 (он добавлен в цикле 5), поэтому ранее не покрывался I-side
sweep; в цикле 6 добавлены `bpu_straddle_pair`/`bpu_misfetch_q4` — оба проходят все 6
I-side паттернов, включая три проблемных (лог `/tmp/c31int_imem_sweep.log`). **Триаж выполнен (dev-imemtriage): подтверждённый дефект
baseline RTL D-01/OI-11, не TB/ISS/тест** — safe-class BTB steer не подавляется при входе в
слово с high half (`entered_high=1`), `scr1_pipe_ifu.sv:1059`; BPU-off CFG-02 PASS,
минимальный набор BTB+BHT; RTL baseline не исправлялся, design-owner fix/decision; не waiver
(см. §5.1). I-side wait-state/A-028 для остальных 57 тестов и A-035 directed gap
(`bpu_rvclo_odd`) — закрыты (`req_no_ack>0`, fails=0).

**Ограничения ISA-набора:** `ma_fetch` не берёт misaligned-fetch trap при RVC; `csr` — только
M-mode/часть; `illegal` — только `.word 0`; `scall` идёт в `_report` напрямую; `ma_addr` —
RV32 misaligned; `mcsr` не проверяет illegal CSR writes; IRQ/CSR timing/compressed reserved
encodings не покрыты; wait-state sweep для ISA не выполнялся. Подробно — [`isa_tests.md`](isa_tests.md) §7.

### 4.4 M4 — formal verification (OPEN)

**Актуально (re-run 2026-12-25 на fixed RTL и повторно в `INT4` на `71a681a` — без изменений; [`proposals/FORMAL4.md`](proposals/FORMAL4.md), `formal/formal4/`, `/tmp/int4_logs/formal_{leaf,exu,ifu}.log`):**
**Re-run:** **PASSED** bounded/small-config, 2-state (RTL unchanged; числа те же): leaf **59 covers** (BHT 11 + BTB 10 + IBTB 8 + RAS2/4/8 10 each), mutations **4/4**; EXU BMC d4/d5 covers **32/32**, mutations **7/7**; IFU BMC d8, covers **17/17** depth 10, mutations **2/2**; FV-001..006/013 unbounded only on small configurations.
**FORMAL4 (new):**
- **Default sizes:** **bounded PASS** — BHT1024 d3 (1.63 s), BTB256 d3 (22.4 s), IBTB64 d3 (2.59 s); EXU (BTB256/IBTB64) BMC d4 (58.7 s); IFU (BHT1024/BTB256/IBTB64/RAS4) BMC d1–d6 (79.9 s). **Unbounded at default sizes NOT proven except RAS4** (RAS4 BMC d12 + k-induction PROVEN); BHT1024/BTB256/IBTB64 depth 4 and k-induction TIMEOUT (90 s); IFU depth 8 TIMEOUT (300 s).
- **Fix A (SMC+`fence.i`) formally proven:** new leaf `fv_btb_flush.sv` — **PROVEN unbounded** (P_SIZE=8; BMC d4 7.3 s + k-induction 51.3 s; covers **15/15**; mutations **2/2 CAUGHT**); P_SIZE=256 BMC d3 PASS, d4 TIMEOUT. EXU-level `btb_flush_i = exu_fencei`: BMC d4/d5/d6 PASS, covers 35/35 depth 5; negative control (flush tied off) **CAUGHT** at d6 (not at d5 — insufficient depth); IFU flush wiring BMC d6 PASS, negative control CAUGHT 8 s.
- **Variant B (EXU target compare):** shadow-monitor contract BMC d4/d5 PASS, covers **38/38** depth 5; **proposal only, RTL unchanged/not implemented** (§4.4 FORMAL4).
- **Remaining open:** default-size unbounded (except RAS4), **FV-016 corrupt/non-SMC limitation** (EXU does not compare BTB target), **4-state formal (FV-012) — tool blocker** (only 2-state Yosys 0.71 + z3 5.4.1; no sby/Boolector/Bitwuzla/Yices/cvc5/Pono/VC Formal/JasperGold/Questa Formal; VCS only simulation), FV-014 unbounded/GSHARE, assumptions A-env-1..7/A-exu-1..5 not approved. **Owner 2026-12-21 requires stronger formal; FORMAL4 is progress, not closure — M4 remains OPEN.**

Historical formal table (baseline re-run, still valid as bounded/small-config evidence):

Детали, assumptions, история контрпримеров, мутации — [`formal/REPORT.md`](formal/REPORT.md),
[`formal/README.md`](formal/README.md), [`formal/RESULTS.log`](formal/RESULTS.log),
[`formal/RESULTS_extra.log`](formal/RESULTS_extra.log).

| ID | Свойство / блок | Результат | Covers | Ограничения |
|---|---|---|---|---|
| FV-001 | BHT outputs/state = модель, произвольные read/update | **PROVEN unbounded**, `P_SIZE=16` (BMC d12 + k-induction) | 11/11 | default 1024 — timeout z3; параметрический аргумент не доказан |
| FV-002 | BHT warm start / saturation / sticky valid | **PROVEN unbounded**, `P_SIZE=16` | 11/11 | default не доказан |
| FV-003 | BTB hit ⇔ valid & tag; поля = запись | **PROVEN unbounded**, `P_SIZE=8` (BMC d4 + ind) | 10/10 | default 256 не завершён; невалидные данные don't-care |
| FV-004 | BTB update пишет ровно обученную запись; иначе не пишет | **PROVEN unbounded** (в составе FV-003) | 10/10 | «no write otherwise» — для valid/полей валидных записей |
| FV-005 | BTB нет false hit при alias | **PROVEN unbounded** (в составе FV-003) | 10/10 | `P_SIZE=8` |
| FV-006 | RAS LIFO/overflow/underflow/push+pop/flush = модель | **PROVEN unbounded**, `P_DEPTH=2,4,8` (BMC d12 + ind) | 10/10 ×3 | `P_DEPTH=2` FAIL — артефакт Yosys 0.71, не RTL; в IFU `flush=0` (A-05) |
| FV-007 | Steer request ⇒ все условия; никогда при redirect | **BOUNDED PASS**, target config, depth 6..10 | 13/13 (d10) | не unbounded; BHT16/BTB8/IBTB8/RAS4; A-env-1..7 |
| FV-008 | EXU redirect выигрывает у predictor redirect/steer | **BOUNDED PASS**, depth 6..10 | 13/13 | не unbounded; проверено на реальном IFU RTL |
| FV-009 | Нет потерянного EXU redirect | **BOUNDED PASS**: IFU-сторона depth 6..10; EXU-сторона [`fv_exu.sv`](formal/fv_exu.sv) depth 4/5 | 13/13; EXU 29/29 | не unbounded; временная liveness EXU↔IFU не сшита формально |
| FV-010 | Training только на retired control transfer; индекс | **BOUNDED PASS** (EXU harness, BMC depth 4 и 5; covers **32/32**; **7/7** мутаций) | 32/32 | не unbounded (k-induction failed); BHT-таблица 1024 не инстанцирована (только выходы EXU); BTB/IBTB P_SIZE=8; A-exu-1..5; FV-016 limitation/owner decision открыт |
| FV-011 | Head PC shadow consistency и границы очереди | **BOUNDED PASS** depth 6..10 (A-env-1..7) | 13/13 | ранее depth-8 FAIL — artifact (см. ниже) |
| FV-012 | Reset очищает valid; 4-state X-free | **PARTIAL**: листовые reset — **PROVEN** (2-state); IFU reset — **BOUNDED PASS** d10; EXU reset — **BOUNDED PASS** d4/5 | 11/10/8/10; IFU 13/13; EXU 29/29 | 4-state X формально не проверялся |
| FV-013 | IBTB hit/tag/target/update = модель; нет false hit | **PROVEN unbounded**, `P_SIZE=8` (BMC d4 + ind) | 8/8 | default 64 не завершён; невалидные данные don't-care |
| FV-014 | Steer-классы: gating, arm/apply, commit/squash | **BOUNDED PASS** depth 6..10; расширено: SAFE/RVCLO/STRADDLE commit, EXU>commit | **17/17** (d10) | не unbounded; GSHARE; дефолтные размеры; независимая модель классов; IFU mutations 2/2 CAUGHT |
| FV-016 | Direct-BTB target coherence / target-mismatch | **BOUNDED coherent learning + LIMITATION (НЕ закрыт)**, depth 5: `btb_upd_target == jb_new_pc == (PC+imm)&~1`; direct taken jump `bp_mispredict==0`; witness target-mismatch | EXU **32/32** | EXU не сравнивает corrupt direct-BTB target (design limitation/owner decision BPU-A-025/F-016); не unbounded; default sizes/4-state открыты |

**Сводка.** Листовые covers **39/39**; мутации **4/4 CAUGHT**; IFU covers **17/17** на depth 10
(497.9 с), IFU mutations **2/2 CAUGHT** (`rvclo_nosteer`, `safe_ends_position`); EXU covers
**32/32** на depth 5, мутации **7/7 CAUGHT** (5 базовых + `btb_target_direct`, `direct_mispredict`);
integration depth 8 BMC PASS (52.5 с), depth 10 BMC-only PASS (327.4 с); вердикт FV-016 —
bounded coherent learning + design limitation (не закрыт). Детали — [`formal/REPORT.md`](formal/REPORT.md). Target config:
`-DSCR1_CFG_RV32IMC_MAX` (`SCR1_NO_DEC_STAGE` не определён), BHT16/BTB8/IBTB8/RAS4; BMC depth 6
(15.2 с), 7 (41.9 с), 8 (43.8 с), 9 (95.7 с), 10 (215.8 с) — PASSED bounded. Assumptions:
листовые — только начальный reset; IFU — A-env-1..7 (reset; IMEM отвечает только на pending;
легальные классы BTB; `pbuf` off; PC bit0=0; контракт `stop_fetch`/`idu2ifu_rdy`;
когерентность обучения EXU↔поток). Cover-свойства достигнуты под теми же assumptions;
**утверждение assumptions ревью не выполнялось**.

**Контрпримеры:** depth-8 `q_ocpd_h=15` — out-of-contract несогласованное обучение BTB/IBTB
(PC `0x74`→target `0x40004` при фактической цели `0x68E`; обучение для невыбранного PC
`0x40004`); снят A-env-7, после чего depth 8 PASS; **дефект target baseline не подтверждён**.
F18/`SCR1_NO_DEC_STAGE` — отдельный counterexample (`ifu_head_pc=0xb02b6`, `q_rptr=3 > q_wptr=2`),
исключённая конфигурация A-02/OI-02. Нечётный PC `0x3` — A-env-5; `stop_fetch` вне контракта —
A-env-6. **Не сделано / остаётся:** unbounded/k-induction (IFU и EXU: k-induction не индуктивен);
bounds >10; default sizes BHT1024/BTB256/IBTB64; 4-state X; FV-014 unbounded/GSHARE/независимая
модель классов; **FV-016 не закрыт** — design limitation/owner decision BPU-A-025/F-016 (EXU не
сравнивает corrupt direct-BTB target); FV-009 временная сшивка EXU↔IFU; F-019 IRQ/retire-нюанс;
F18 formal; утверждение assumptions A-env-1..7/A-exu-1..5; мутации на straddle/приоритеты.
EXU mutations 7/7 и IFU mutations 2/2 выполнены.

### 4.5 M5 — performance, in-scope (MET — fixed RTL baseline)

**Baseline `71a681a`/`0b76537` note (COV2 + BINS2):** RTL did not change (`git diff origin/bpd..0b76537 -- scr1/src` empty), so the M5 numbers are **identical** to the fixed-RTL baseline; COV2 (`6e5aba7`, only `run_codecov.sh`) and BINS2 (`0b76537`, analysis/diagnostics not baseline) **do not change M5**; CFG-01 row in the 83/101 clean regression reproduced the same cycles/aggregates (83/83 tests; 273 s matrix; CFG-01 cycles 696; aggregates 227980/580591). Baseline is now 83 tests / 101 core runs (`-a`-equivalent 712/962/86.2763/CG-10 44/136/114/86.20%; functional coverage unchanged 709/962/86.1011/136/117/85.84%); `performance.md` §4/§5 updated with the same note (numbers unchanged). Historical `171a073` 69/87 (`INT3.md`).

Подробно — [`performance.md`](performance.md) §4 (fixed RTL) и §4a (historical pre-fix);
clean regression: `/tmp/fixint_logs/cfg.log` (CFG-01 row), `/tmp/fixint_cfg/`;
[`proposals/FIXINT.md`](proposals/FIXINT.md) §4. M5 не перезапускался: RTL `f9eeb05` побайтно
совпадает с уже измеренным fixed RTL; строка CFG-01 подтвердила те же числа. Артефакты:
`scr1/build/perf/perf_runs.csv`, `perf_summary.md`, `build_info.txt`, `src_off.patch`.

| Workload | Instret | Cycles off | Cycles on (fixed) | Δcycles | IPC off→on | MPKI on | Dir acc on | always-NT |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| P01 loops | 28 227 | 44 250 | 30 374 | **−31.36%** | 0.638→0.929 | 37.0 | 88.5% | 11.5% |
| P02 pattern | 18 895 | 32 480 | 23 536 | **−27.54%** | 0.582→0.803 | 115.4 | 73.4% | 17.3% |
| P03 callret | 25 210 | 44 764 | 36 915 | **−17.53%** | 0.563→0.683 | 48.5 | 55.1% | 45.1% |
| P04 sort | 41 904 | 73 889 | 59 508 | **−19.46%** | 0.567→0.704 | 40.0 | 82.7% | 28.0% |
| P05 lfsr | 42 876 | 61 152 | 51 598 | **−15.62%** | 0.701→0.831 | 68.3 | 71.4% | 52.5% |
| P05 mix | 19 541 | 30 842 | 26 049 | **−15.54%** | 0.634→0.750 | 95.2 | 72.8% | 33.4% |
| stress | 302 577 | 482 604 | 352 611 | **−26.94%** | 0.627→0.858 | 62.0 | 77.9% | 26.5% |
| **P01–P05 агрегат** | 176 653 | 287 377 | 227 980 | **−20.67%** | 0.615→0.775 | 61.8 | 77.3% | 29.6% |
| **P01–P05 + stress** | 479 230 | 769 981 | 580 591 | **−24.60%** | 0.622→0.825 | 61.9 | 77.7% | 27.5% |

- **P08 (BPU-off):** build-local копия (`src_off.patch`, 7 макросов); RVFI on/off
  байт-идентичны и равны ISS, 1 MiB memory идентичен, self-check PASS; repo RTL не тронут.
- **Gate §8.5:** все 7 workload'ов быстрее (−15.54…−31.36%), регрессий > +0.5% нет, агрегат
  положительный (−20.67% / −24.60%), два прогона идентичны, self-check/ISS/memory PASS.
  D-01 fix улучшил `lfsr`/`mix`/`stress` (−0.95/−1.92/−1.05%); MPKI 61.8/61.9 и dir accuracy
  77.3%/77.7% не изменились; `loops`/`pattern`/`callret`/`sort` без изменений.
- **CG-10:** default **101-прогон** — **41/136** (unchanged; `cp_workload` 7/10 — isa+6
  бенчмарков без stress, `cp_mpki` 6/6, `cp_delta` 3/5, `cp_ipc` 4/5, `x_delta` 9/50,
  `x_mpki` 12/60); `-a`-эквивалент (101 + `wl_stress`, 102 db) — **44/136** (8/10, 10/50,
  13/60), merged **712/962 = 74.01%**, Score **86.2763**, remaining **114**, adjusted
  **86.20%**; default merged 709/962/86.1011/136/117/85.84% (functional unchanged, 0 closed/0 new
  bins). Historical `171a073` 87-run: 41/136; 77/78-run (`f9eeb05`):
  41/136, `-a` 44/136 → 710/962/86.0599/86.17%. Off-baseline union 59/136 (исторический, не
  перезапускался); 24 бина CoreMark/Embench out-of-scope, 2 structural, 51 per-workload cross —
  другой CFG/P09.
- **P06/P07/P09:** P06/P07 out-of-scope (owner 2026-12-21); P09 — partial micro sweep
  (CFG-01/02/09/10/11/12; CFG-09 == CFG-01 на 7 microbenchmark; полный P09 out-of-scope/
  deferred). CFG-12 queue-2 (+13.81% на p05_lfsr vs CFG-02; против CFG-Q2OFF быстрее,
  `all agg` −10.50%) — queue-depth effect, waiver candidate не одобрен.
- **Claims `bpd_docs/` — не подтверждены:** Embench predictor-only −5.38% (q2) / −6.32% (q4) —
  **не воспроизводилось** (Embench вне скоупа; наши −15.54…−31.36% на другом наборе);
  MPKI/branch density Embench — **не проверялось**; direction accuracy 87.9% на 5.03M веток —
  **не воспроизводилось** (offline `bpsim` dropped by user — no offline model in this
  release; accuracy claims are not validated via bpsim; our independent ISS/RVFI/BPU-off/M5
  measurements give DUT-proxy 77.3% vs 29.6% always-NT — different workload/metric);
  BHT 128/BTB 64/RAS 4/gshare off — CFG-09 == CFG-01 на microbenchmark (частично);
  BHT4096 −2.9% — **не воспроизводилось**; CoreMark/кремний, gshare — **не проверялись /
  вне скоупа**.
- **Исторически (pre-fix baseline RTL `bpd@8b25359`, до 2026-12-22):** `lfsr` 52091
  (−14.82%), `mix` 26560 (−13.88%), `stress` 356361 (−26.16%), P01–P05 −20.32%, +stress
  −23.98% — см. [`performance.md`](performance.md) §4a; не текущий baseline.


### 4.6 M6 — configuration matrix, CG-09 and code coverage (PARTIAL)

**Актуально (baseline `0b76537`, 2026-12-25; RTL/TB/tests unchanged == `71a681a`; clean regression carried from `71a681a`; `/tmp/int4_logs/{cfg,cg09,xsim_cc}.log`, `/tmp/cov2_codecov_final.log`; [`proposals/COV2.md`](proposals/COV2.md), [`proposals/INT4.md`](proposals/INT4.md)):** config matrix **52/52** (`failures=0`, `micro_bad=0`, `repeat_match=yes`, **273 s**; CFG-01/02/09/12 **83/83**, CFG-13 **44/44**, CFG-15 37×6/6); CG-09 **13/13 PASS**, merged **31/34** (3 structural cross — proposed waivers, not approved; default-run 12/34); **COV2: code coverage 143/143 L2** = **139 default (83 BPU + 56 ISA) + 4 additive wait-state runs** (`COV_WAIT=1` default: `bpu_wfi_halt`, `bpu_imem_err` × `IMEM_PATTERN=FFFFFFF0`, `00000000`; `COV_WAIT=0` disables; `COV_WAIT_PATTERNS`/`COV_WAIT_TESTS`), Verilator 5.055 **provisional**: RTL **69.51/62.80/71.31/62.55**; BPU 95.45/95.24/92.86/**85.54**, IFU **96.74/97.24/96.49/80.91**, EXU 98.90/98.00/91.23/**83.04**, scope **97.36/97.21/94.00/83.56**; `uncovered.txt` sha256 `41e33a26…`, `uncovered_toggle.txt` `19a06684…`; closed IFU line 450, branch 450 `else`, 7 expr (393,450,656,657,748,769[0],776), 4 toggle; remaining 6 line (debug 3 + structural 3), 8 branch (debug 4 + structural 4), 41 expr (debug 19 + structural 20 + reset-only 1 + WFI-open 1), 1680 toggle (structural ~1469 + debug 152 + open 59); **§5.3 targets not met AND proven unreachable in current scope** (line 221/227=97.36%, debug max 98.68% ⇒ ≥99 impossible; branch 279/287=97.21%, debug max 98.60%; expr 642/683=94.00%, M-mode max 94.14%, debug+warm reset 97.07% ⇒ ≥95 unreachable in M-mode; toggle 8542/10222=83.56%, M-mode max 84.14%, debug 85.63% ⇒ ≥90 impossible; FSM 100% not measured) — **owner decision on target/waiver/exclusions needed**; structural `q_full`/`discard_cnt[1:2]` (`pnd∈{0,1}`), expr 1243/1301, 1053 warm-reset-only; **FSM/MC-DC not measured** (deferred). **xsim 2023.2 `--cc_type sbct`: 101/101 PASS, rc=0, 890 s**; SCOPE **96.87/96.90/96.00/32.16%** (not rerun for COV_WAIT); coverage-closing tests partially done (COVLINE/COVTOG + COV2). **BINS2:** N-1/N-2 structurally unreachable under contract — waiver candidates (not baseline tests; baseline 83/101/709/962/136/117 unchanged; conditional N-1+N-2: 138/115/86.04%; +N-3: 139/114/86.15%). Historical `71a681a` codecov **139/139** (scope 96.92/96.86/92.97/83.53 — **pre-COV2**); historical `171a073` 69/87 detail below: config 52/52 (290 s), CG-09 31/34, codecov 125/125, xsim 87/87 (701 s).

Ниже — исторические детали C31-baseline 58/72:


#### 4.6.1 Configuration matrix — актуально 52/52 на 83-наборе; 69/62/58-наборы historical

**Актуально (2026-12-25, `71a681a`, `/tmp/int4_logs/cfg.log`, `/tmp/int4_cfg/`):** **52/52** build+smoke PASS, `failures=0`, `micro_bad=0` (52/52), `repeat_match=yes` (52/52), **273 s**; CFG-01/02/09/12 **83/83** (CFG-01 cycles 696), CFG-13 **44/44** (RVC-free: 37 baseline + 7 новых; исключены 2 RVC-зависимых новых теста `bpu_imem_err`, `bpu_mret_toggle`), CFG-15 **37×6/6** = 222/222, others 10/10; CFG-16 excluded. **M5 fixed-RTL numbers unchanged:** CFG-01 microbenchmark cycles `loops` 30374, `pattern` 23536, `callret` 36915, `sort` 59508, `lfsr` 51598, `mix` 26049, `stress` 352611; P01–P05 agg **227980**, +stress **580591**; CFG-02 off 44250/32480/44764/73889/30842/61152/482604/287377/769981. C29/CFG-14: **90/90** core (74 plain + 16 special; see below/`x4.log`). Historical: `171a073` 69-test set: 52/52, 290 s, CFG-01/02/09/12 69/69, CFG-13 37/37, X 76/76; 62-test (`f9eeb05`): 52/52, 206 s, CFG-13 30/30; C31-baseline 58/72: 52/52, 208 s, CFG-13 28/28. Historical C31-baseline detail below:

Источник: [`config_matrix.md`](config_matrix.md); `/tmp/c31int_cfg/cfg_results.csv`,
`metrics.csv`, `micro_summary.csv`, `summary.md`, `configs.tsv`, `cfg_manifest.txt`. Проверено
по CSV: 52 конфигурации, `build_ok=1`/`smoke=PASS` у всех, `tests_pass == tests_run`,
`repeat_match=yes` у всех, retire-stream идентичен CFG-01 для всех RVC-on.

**C31-baseline re-run на 58-тестовом наборе (data commit `6382ef0`, HEAD
`89154fe` + `c31.patch`, RTL identical; 2026-12-20):** матрица 52 конфигураций, CG-09
(13 конфигов), code coverage и X-sweep перезапущены на текущем **58-тестовом наборе**
(46 рукописных + 12 random; 55 cycle-6 + 3 C31 IRQ теста). `run_cfg.sh -p 4 -j 5`:
**52/52 конфигурации build+smoke PASS**, `failures=0`, `micro_bad=0`, `repeat_match=yes`
для всех 52, **208 s** (лог `/tmp/c31int_cfg.log`); CFG-01/02/09/12 **58/58**, CFG-13
**28/28** RVC-free, directed suite 10/10, CFG-15 **6/6 × 37**. CFG-13: исключены **30 из
58** — 25 `c.*`-источников + 3 `.word 0xE009`-only (`bpu_misfetch`, `bpu_misfetch_rvi`,
`bpu_misfetch_q4`) + `bpu_overlap_rvi` (`.option norvc`, но JAL переходит на
halfword-aligned `base+2`; rv32im-сборка падает L2: dut=117 vs ref=92, 16 mismatches,
`/tmp/m6c/overlap_rv32im_l2.log`) + `bpu_straddle_pair` (RVC-половины `c.bnez`/`c.nop`
зашиты `.word`; rv32im-сборка падает L2: dut=106 vs ref=109, 41 mismatches + 5 memory
words, `/tmp/m6d_rv32im/bpu_straddle_pair.l2.log`); `bpu_misfetch_q4` rv32im: dut=105 vs
ref=217, 41 mismatches + 10 memory words (`/tmp/m6d_rv32im/bpu_misfetch_q4.l2.log`).
RVC-free набор — **28** тестов (`bpu_trap_q0` и др. + 3 C31 IRQ test). RTL/старые тесты
не менялись; `run_cfg.sh` не менялся (docstring 55/25 — historical cycle-6).

| Группа | Конфигурации | Тесты | Результат |
|---|---|---|---|
| Ключевые | CFG-01, 02, 09, 12 | 58 BPU + 7 micro | **58/58** каждый; PASS |
| No-RVC | CFG-13 | 28 RVC-free (`-march=rv32im_zicsr_zifencei`; 25 + 3 C31 IRQ) | **28/28 PASS**; `bpu_safe` 694 цикла; **30 исключены** (25 `c.*` + 3 `.word 0xE009`-only + `bpu_overlap_rvi` + `bpu_straddle_pair`) |
| Прочие / RAS / triage | CFG-03..08, 10, 11, RAS8, Q2OFF | 10 directed | 10/10 каждый; PASS |
| Enable-комбинации | CFG-15-00..36 (37 валидных) | 6 directed | 6/6 × 37 PASS |
| C29 / CFG-14 (4-state xsim) | all-on **64 прогона** (54 plain + 10 special; 57/58 тестов) | `bpu_stress` исключён | **PASS** — `run_x4.sh` (`/tmp/x4_c31int`): L1 X-bench 130/0; **64/64 PASS**, **117 007** инструкций (774 trap-tail), **145 099** такта, **1 437 492** X-проверок, 0 X/SVA/UVM/ISS-ошибок, `xfail=0`; инъекция **145 251** тактов (BHT 124 656 / BTB 120 588 / IBTB 137 064 / RAS 137 150), gated X BTB 109 023 / IBTB 136 025; все 64 `# xsim` command lines совпали с планом; новые строки — §4.6.1 и [`x4_xcheck.md`](x4_xcheck.md) §3.2; формальный 4-state открыт |
| CFG-16 (no-decode) | — | — | **исключён** (F18, A-02/OI-02); не собирался |

- **52 = 14 именованных + 37 комбинаций + 1 triage baseline**; CFG-01 входит в 37.
- **CFG-12 anomaly (p05_lfsr):** 70 089 vs CFG-02 61 152 = **+14.61%**; функционально чисто
  (**58/58** на 58-наборе, stream идентичен, детерминизм, mispred 2929 как у CFG-01, растёт
  только `fe_bubble` 24 985 vs 6314). Против fair-baseline **CFG-Q2OFF** (queue 2, all off)
  CFG-12 быстрее на всех 7 workload'ах: `p0 agg` −14.00%, `all agg` **−16.38%**; queue-2 сам
  по себе медленнее queue-4 (p05_lfsr +26.79%, `all agg` +7.77%). **Queue-depth эффект, не
  BPU-регрессия**; записано как performance-configuration limitation / waiver candidate (не
  одобрен).
- **CFG-09 == CFG-01** на 7 microbenchmark (0 циклов) → sweet spot воспроизведён (TP-060).
  CFG-10 (16/16/16/2) регрессирует на p03/p05_lfsr/stress относительно CFG-01 из-за
  aliasing/capacity, но быстрее CFG-02 везде — ожидаемое поведение.
- CFG-15: по плану §9.1 — build+smoke+directed (6 directed на комбинацию); полный 58/ISA на
  каждую комбинацию не запускался (остаточный риск).
- **Исторически:** 53-тестовый re-run (`20dada3`/`0d7c20a`, 223 с): 52/52, CFG 53/53,
  CFG-13 28/28 (28 исключены), CG-09 31/34, codecov 109/109, X-sweep 59/59; 48-тестовый
  (`9232b25`): 48/48, CFG-13 24/24, codecov 104/104, X-sweep 54/47.

**C29 / CFG-14 (4-state X-sweep, актуально `71a681a`; `run_x4.sh all --build --jobs 4 --out-base /tmp/x4_int4`, `/tmp/int4_logs/x4.log`, `/tmp/x4_int4/summary.txt`):** L1 X-bench **130/0** (`BPU_X_LEAF_SUMMARY checks=130 fail=0`), SVA L1 failures=0; **core 90/90 PASS** (74 plain + 16 special; 5 новых trap/error specials `bpu_tdu_trigger`, `bpu_tdu_dtrigger`, `bpu_illegal_csr`, `bpu_imem_err`, `bpu_dmem_err` запускаются special-only с `SB_FULL_TRAPS` + env/plusargs `9000..9004`); на всех `xfail=0`, `inject=1`, `BPU_SVA_SUMMARY CORE failures=0`, 0 mismatches; mid/late reset specials (`bpu_ras_early_trained_mid`, `bpu_irq_reset_pending_mid/late`) в default X4 не входят (90, не 93); 8 COVTOG + `bpu_wfi_halt` + `bpu_trap_csr` — plain. Historical `171a073`: 76/76 (65 plain + 11 special); C31-baseline: 64/64.

**C29 / CFG-14 (4-state X-sweep, `run_x4.sh all --build --jobs 4 --out-base /tmp/x4_c31int`,
~3 мин):** 64 core-прогон all-on = **54 обычных + 10 специальных**; **57 уникальных тестов
из 58 hex** (`bpu_stress` исключён — таймаут core UVM 500 us; в L2 проходит). **64/64 PASS**;
на всех: `X4_MONITOR xfail=0`, `inject=1`, `BPU_SVA_SUMMARY CORE failures=0`, `UVM_ERROR=0`,
`UVM_FATAL=0`, `[TEST] PASS`, 0 mismatches; L2/ISS 0 mismatches; все 64 фактических `# xsim`
command lines совпали с планом (plusarg-гейт, проверено программно). Агрегаты: **117 007**
инструкций (774 trap-tail), **145 099** такта, **1 437 492** X-проверок, **0** ошибок
X/SVA/UVM/ISS; инъекция активна **145 251** тактов: BHT 124 656, BTB 120 588, IBTB 137 064,
RAS 137 150; gated-benign X: BTB 109 023, IBTB 136 025, BTFN 0. Относительно 61-прогонного
sweep на 55-тестовом baseline (`c1f4793`/`e08ca8d`: 116 110 / 143 883 / 1 425 835) прирост
ровно от 3 новых C31-тестов: **+897 instr / +1 216 cycles / +11 657 X-check**. C31-строки:
`bpu_irq_soft` 280/375/3 614 (inj 377), `bpu_irq_ext` 371/522/4 973 (inj 524),
`bpu_irq_timer` 246/319/3 070 (inj 321) — все PASS, xfail=0. Новые строки цикла 6:
`bpu_misfetch_q4` **218 instr / 2 248 cyc / 15 276 X-check** (inj 2 250; 2 214/2 226/2 249/2 249;
gated 1 704/2 231); `bpu_straddle_pair` **110 / 160 / 1 330** (inj 162; 150/148/157/161;
gated 153/155) — оба PASS, `xfail=0`, `inject=1`. L1 X-bench: 130 проверок / 0 fail / SVA 0
(детали — [`x4_xcheck.md`](x4_xcheck.md) §3.2).

#### 4.6.2 CG-09 (`cg_config`) — актуально: 13/13 PASS, merged 31/34 (историческая детализация ниже)

**Актуально (2026-12-25, `71a681a`; `/tmp/int4_logs/cg09.log`, `/tmp/int4_cg09/report/`):** **13/13 PASS**, `failures=0`; merged **31/34** bins: coverpoints **22/22** (`cp_bpred/dynamic/ras/btb/ibtb` 2/2, `cp_bht_size` 4/4, `cp_btb_size` 3/3, `cp_ras_depth` 3/3, `cp_queue_depth` 2/2); crosses **9/12** (`x_bpred_dynamic`, `x_bpred_btb`, `x_bpred_ras` = 3/4 each; 3 invalid-config cross `bpred=0 × on` remain proposed waivers W-30, not approved). Default-run CG-09 remains 12/34 (all-on build limitation); M2 uses merged 31/34 (3 structural excluded). Functional bins unchanged by COVLINE+COVTOG. Historical `171a073` (13/13 → 31/34), 62-test and C31-baseline runs: same; 53-test run same. Historical detail below:

C31-baseline прогон `run_cfg_cg09.sh -p 3` (13 core-UVM сборок: all-on CFG-01/09/10/11/12/RAS8 +
off/partial CFG-02..08; xsim, build-local RTL; xcrg merge; `CFG_SRC_ROOT=/tmp/c31int_cfg`,
`BPU_TESTS_DIR=/tmp/c31int_bpu`) at data commit `6382ef0` (HEAD `89154fe` + `c31.patch`)
(**3m24s**, лог `/tmp/c31int_cg09.log`): **13/13 PASS**, `failures=0`,
merged **31/34 bins** (UVM_ERROR 0, RM-01 0 mismatches; all-on `sva_state=full` ×6,
off/partial `disabled` ×7). Закрыты 9/9 coverpoints: `cp_bpred/dynamic/ras/btb/ibtb` =
2/2 (off+on), `cp_bht_size` 4/4, `cp_btb_size` 3/3, `cp_ras_depth` 3/3, `cp_queue_depth` 2/2;
crosses `x_bpred_{dynamic,btb,ras}` = 3/4 каждый (закрыты `(0,0)` CFG-02, `(1,0)` CFG-03,
`(1,1)` all-on/CFG-06/CFG-05). Остались **3 структурно недостижимых cross-бина** `bpred=0 ×
{dynamic,btb,ras}=1` (недопустимые enable-комбинации; достижимый максимум 31/34) —
proposed waivers, **не одобрены** (`bp_coverage.md`). Исторически 53-тестовый прогон
(`20dada3`/`0d7c20a`, 4m09s): те же 13/13 PASS, merged 31/34.

Как off-конфиги стали элаборироваться/проходить: `tb/uvm/core/tb_top.sv` — structure-specific
пробы под тем же `` `ifdef ``, что и RTL (отсутствующие сигналы tied to `0`, не X); RM-01
монитор (`bp_pred_pkg.sv`) конфигурационно-осведомлён через `bp_cfg.en_*` (из `SCR1_BP*` в
`tb_top`) и пропускает проверки выключенной структуры (default all-on набор проверок не
изменён). Полный core SVA (`bp_core_assertions`) инстанцируется только на all-on
(`TB_BP_CORE_SVA_FULL`): 6 all-on конфигов дают `BPU_SVA_SUMMARY CORE failures=0`; CFG-02..08
идут без SVA (`sva_state=disabled`). Для CFG-06/07/08 (BTB без BHT) два RTL-сигнала
(`btb_bht_valid_fetch/btb_bht_taken_fetch`) не драйвятся и в 4-state xsim дают X; `tb_top.sv`
tied to `0` TB-only `force` (repo RTL не изменён). CG-09 sweep проверяет coverage/PASS/RM-01;
полный SVA — default all-on и all-on конфиги. В merged functional run (**72-прогон**,
default-config) CG-09 = 12/34; цифры не смешиваются (M2-цель по CG-09 — config-matrix merged
31/34). Детали/команды — [`config_matrix.md`](config_matrix.md) §3.6 и
[`bp_coverage.md`](../tb/uvm/bp/docs/tb/bp_coverage.md) §CG-09 config-matrix.

#### 4.6.3 Code coverage — актуально 143/143 L2 (139 default + 4 wait-state, COV2) на 83-наборе; historical 139/125/118/114/111/109 below

**Актуально (2026-12-25, `0b76537`; COV2 `6e5aba7`; fixed RTL; [`proposals/COV2.md`](proposals/COV2.md), `/tmp/cov2_codecov_final.log`, `/tmp/cov2_codecov/work/`):**
**143/143 L2 PASS** = **139 default (83 BPU + 56 ISA) + 4 additive wait-state runs** (`COV_WAIT=1` default: `bpu_wfi_halt`, `bpu_imem_err` × `IMEM_PATTERN=FFFFFFF0`, `00000000`; `COV_WAIT=0` → ровно 139; `COV_WAIT_PATTERNS`/`COV_WAIT_TESTS`; ~2m40s); Verilator 5.055, **provisional**; RTL/TB/tests unchanged:

| Scope | Line | Branch | Expr | Toggle |
|---|---|---|---|---|
| BPU predictor | 95.45% (42/44) | 95.24% (40/42) | 92.86% (52/56) | **85.54%** (3709/4336) |
| IFU | **96.74%** (89/92) | **97.24%** (141/145) | **96.49%** (330/342) | **80.91%** (2081/2572) |
| EXU | 98.90% (90/91) | 98.00% (98/100) | 91.23% (260/285) | 83.04% (2752/3314) |
| **BPU+IFU+EXU (scope §5.3)** | **97.36%** (221/227) | **97.21%** (279/287) | **94.00%** (642/683) | **83.56%** (8542/10222) |
| RTL only (`scr1/src/**`) | **69.51%** (1190/1712) | **62.80%** (1236/1968) | **71.31%** (1822/2555) | **62.55%** (21045/33646) |

Versus pre-COV2 `71a681a` 139-test set (historical): closed exactly **1 line, 1 branch, 7 expr, 4 toggle** in IFU — **line 450** (`imem_resp_discard_req=1` branch, second point), **branch 450 `else`**, **expr 393/450/656/657/748/769[0]/776** (`stop_fetch && !q_has_free_slots`); toggle `imem_resp_discard_cnt[0]` (0→1, 1→0) and `imem_resp_discard_req` (0→1, 1→0); outside scope, line/branch/toggle grew in `scr1_pipe_idu.sv`, `scr1_imem_ahb.sv`, `scr1_imem_router.sv`, `scr1_top_ahb.sv` (see COV2 §3.2). `uncovered.txt` sha256 `41e33a26ad918d456354c207d8cb7a5613419083a37135c9e69bab8612bc2314`; `uncovered_toggle.txt` sha256 `19a06684b6450ccdbf09bf0588998f57cdefecaa60cc5c1464cf541e373a807a` (baseline 139: `41c543c7…`/`b3340fca…`).

**Upper bounds §5.3 (COV2 §4–§5):** `q_full` (`imem_pnd_txns_cnt==7`) and `discard_cnt[1:2]` are structurally unreachable in this configuration (router serializes: `pnd∈{0,1}`; see COV2 §2.4); expr 1243/1301 are mutually exclusive predicates; 1053 is warm-reset-only. Remaining classification:

| Metric | Remaining | Classes | M-mode max | With debug/DM (+warm reset for expr) | §5.3 target | Conclusion |
|---|---:|---|---:|---:|---:|---|
| Line | 6/227 | debug 3 (IFU 913/927, EXU 803) + structural 3 (IFU 471, RAS 54/61) | **221/227 = 97.36%** (attained) | 224/227 = 98.68% | ≥99% (needs 225/227) | **unreachable** (3 structural remain even with debug) |
| Branch | 8/287 | debug 4 (IFU 913/927, EXU 597/803) + structural 4 (IFU 471/555, RAS 54/61) | **279/287 = 97.21%** (attained) | 283/287 = 98.60% | ≥98% (needs 282/287) | achievable only if all 4 debug points closed; 4 structural remain |
| Expr | 41/683 | debug 19 + structural 20 (IFU 10 incl. 732/769[1]/769[2]/5×776 `q_full`, 1243, 1301; BPU 4; EXU 6) + reset-only 1 (IFU 1053) + WFI-open 1 (EXU 683) | **643/683 = 94.14%** (with WFI-open; actual 94.00%) | 663/683 = 97.07% | ≥95% (needs 649/683) | **unreachable in M-mode** (needs debug + warm reset + WFI corner; 20 structural remain) |
| Toggle | 1680/10222 | structural ~1469 + debug 152 + open 59 | **8601/10222 = 84.14%** | 8753/10222 = 85.63% | ≥90% (needs 9200/10222) | **unreachable** (~1469 structural; BPU toggle capped at 85.54%) |
| FSM state/trans | — | — | — | — | 100% | **not measured** (no tool; deferred, not waived) |

**§5.3 targets are NOT met and are proven unreachable in the current scope** — **owner decision on target/waiver/exclusions is required**: line ≥99 and toggle ≥90 cannot be reached by any in-scope test; branch ≥98 and expr ≥95 additionally require debug/DM mode (and TB warm reset for 1053) plus exclusions of structural points; FSM/MC-DC remain deferred (tool later, not waiver). **xsim 2023.2 `--cc_type sbct` (2026-12-25, `71a681a`; `work101`): 101/101 PASS, rc=0, 890 s; not rerun for COV_WAIT** — SCOPE **96.87 / 96.90 / 96.00 / 32.16%** statement/branch/condition/toggle-bits (309/319, 250/258, 72/75, 17202/53488; fileavg 50.42), BPU 92.86/94.74/100/30.17, IFU 96.50/96.72/100/49.68, EXU 99.17/97.96/78.57/63.05, RTL 75.04/63.64/56.23/34.61, ALL 81.44/66.41/66.88/27.94; definitions differ from Verilator; targets not met. Historical: `71a681a` **139/139** (pre-COV2; scope 96.92/96.86/92.97/83.53); `171a073` 125/125 (BPU toggle 51.98; scope 65.96; xsim 87/87, 701 s, SCOPE 94.36/91.86/94.67/6.99%); `f9eeb05` 118/118 (62 BPU; xsim 77/77); C31-baseline 114/114; 111/111; 109/109. Historical C31-baseline Verilator detail below:

Источник: [`code_coverage.md`](code_coverage.md); `/tmp/c31int_codecov/work/` (`merged.dat`,
`coverage.info`, `annotate/`, `coverage_summary.md`, `file_coverage.csv`, `uncovered*.txt`).
**58 BPU + 56 ISA = 114/114 L2 PASS** через `run_l2.sh` (`run_codecov.sh --with-isa`,
data commit `6382ef0` HEAD `89154fe` + `c31.patch`, **2m12s** with `--no-build`, exit 0;
per-test DB, 114 files; лог `/tmp/c31int_codecov.log`). **C31 delta (58 BPU vs 55 BPU):**
RTL **+23 line** (IPIC +14, CSR +9), **+28 branch** (IPIC +17, CSR +11), **+25 expr**
(IPIC +4, CSR +14, EXU +7), **+283 toggle** (+50 IPIC, +63 CSR, +8 EXU, +128 timer,
+24 top, +4 core_top, +2 BTB, +4 top_ahb); TB +2 line/+2 branch/+12 toggle. `uncovered.txt`
sha256 `22d4aa32…` (EXU expr −7), `uncovered_toggle.txt` sha256 `bb082249…`. Исторически
(cycle 6, 55 BPU vs 53): 2 теста закрыли +11 toggle в scope (BTB +10, IFU +1), новых
line/branch/expr нет; 5 тестов цикла 4/5 закрыли 1 line + 1 branch в `scr1_pipe_idu.sv`.

| Scope | Line | Branch | Expr | Toggle |
|---|---|---|---|---|
| BPU predictor | 95.35% (41/43) | 95.12% (39/41) | 92.45% (49/53) | **49.70%** (2153/4332) |
| IFU | 94.57% (87/92) | 93.79% (136/145) | 90.35% (309/342) | 74.71% (1920/2570) |
| EXU | 91.21% (83/91) | 88.00% (88/100) | 81.91% (231/282) | 76.81% (2544/3312) |
| **BPU+IFU+EXU (scope §5.3)** | **93.36%** (211/226) | **91.96%** (263/286) | **87.00%** (589/677) | **64.78%** (6617/10214) |
| RTL only (`scr1/src/**`) | 63.24% (1082/1711) | 56.53% (1112/1967) | 67.36% (1717/2549) | 53.41% (17964/33636) |
| All instrumented (RTL+TB) | 64.86% (1301/2006) | 58.07% (1284/2211) | 68.06% (1841/2705) | 53.67% (19888/37056) |

**Targets §5.3 (line ≥99, branch ≥98, condition ≥95, toggle ≥90, FSM 100):** BPU line/branch/expr
closable через unreachable waivers (RAS pop+push 2/2/1; bpred constant-param expr 3), **toggle
49.70% не met** (wide storage/address bits BTB/IBTB/RAS, high PC bits, tied `ras_flush_i`,
`rst_n` 1/2, gshare-out 0/20); **IFU не met** (dead 469/553; IMEM error paths — TB всегда OKAY;
**Owner decision 2026-12-21 (coverage tool/tests):** interim — **xsim 2023.2** (`--cc_type sbct`: statement/branch/condition/toggle, `xcrg`); инструмент для **FSM и MC/DC будет позже** — эти метрики отложены (deferred), не сняты и не waiver; текущие числа Verilator — provisional до xsim-прогона; покрытие добивается тестами; исключения пересматриваются/минимизируются отдельным списком. discard path требует wait-state; WFI; debug pbuf); **EXU не met** (TDU, debug, WFI, illegal CSR, IMEM error; IRQ entry теперь покрыт C31); **FSM не измерен** (`--coverage-fsm` → Internal Error `toUQuad with 4-state
1'bx`, `scr1_memory_tb_ahb.sv:55`; xsim `-cc` не запускался); **MC/DC не измерен**; **waiver/
exclusion-файл не утверждён**. Кандидаты и uncovered-триаж — [`code_coverage.md`](code_coverage.md) §5–6.
M6 остаётся **PARTIAL**: targets §5.3 не met, FSM/MC-DC не измерены, waivers не одобрены,
CG-09 31/34 (3 structural waivers proposed). M2/M4/M7 не закрываются этим re-run.
Исторически 109/109 (53 BPU), toggle BPU 49.42%, IFU 74.67%, scope 64.58% (`0d7c20a`).

#### 4.6.4 Дополнительно: wait-state sweep — актуально 498/498; historical 414/414 (69-test), 345/348 (C31-baseline)

**Актуально (2026-12-25, `71a681a`; `/tmp/int4_logs/{imem,dmem}.log`, [`proposals/INT4.md`](proposals/INT4.md) §2):** full sweeps **498/498** each — imem 6×83 = **498/498 PASS** (all 83 tests pass all 6 patterns; `bpu_overlap_rvi` 6/6 — D-01 fixed; all COVLINE/COVTOG/C31F/WTESTS/SMC/recovery tests pass all 6) + dmem 6×83 = **498/498 PASS**; affected tests — none. **TB-only fix:** first dmem sweep with `DMEM_PATTERN=00000000` failed `bpu_data_toggle` (dut=1075 ref=1043, DUT trap `mcause=5` — load access fault на `lw t1,0(t0)` с `t0=0xF0000100`, SIM IRQ read; 11 MEM mismatch); root cause — TB bug in `scr1_memory_tb_ahb.sv`: pipelined SIM_IRQ read в DATA-ветке уходил в IDLE → мастер сэмплировал `HRESP=ERROR`; fixed TB-only (preload `dmem_hrdata_l`, остаться в DATA); **RTL/ISS не менялись**; 10/10 isolated (`/tmp/int4_l2fix`) + clean 498/498 sweeps (`/tmp/int4_l2b`). (Отдельный workdir race в `/tmp/int4_l2` отброшен — не RTL; канон `/tmp/int4_l2b`.) Historical `171a073`: 414/414 each (69-test set; clean imem rerun after race artifact); C31-baseline 345/348 (D-01 open), 372/372 (62-test), 348/348 (58-test), 315/318, 288/288. Mechanism/history below:

Полный I-side sweep на текущем 58-тестовом наборе (команда:
`ALLOW_COMMIT_MISMATCH=1 SWEEP_IMEM=1 SWEEP_PATTERNS="FFFFFFFF" SWEEP_IMEM_PATTERNS="FFFFFFFF 55555555 AAAAAAAA 7FFFFFFF FFFFFEFE 00000000" bash scr1/sim/bpu_l2/run_l2_sweep.sh -b scr1/build/l2 -t scr1/build/bpu_tests`;
лог `/tmp/c31int_imem_sweep.log`): **345/348 PASS** — 57/58 тестов проходят все 6 I-side
паттернов (**342/342**); **`bpu_overlap_rvi` PASS 3/6** (проходит `FFFFFFFF`, `7FFFFFFF`,
`FFFFFEFE`), **FAIL 3/6**:
`55555555` (dut=118 vs ref=91, 15 mismatches; PC `0x2002` `pc_next` dut=`0x1702` vs ref=`0x2042`),
`AAAAAAAA` (то же), `00000000`/random ack (dut=123 vs ref=91; PC `0x2102` `pc_next`
dut=`0xffff2808` vs ref=`0x2142`); memory mismatch следует за потоком. **Новые тесты цикла 6
`bpu_straddle_pair` (109 instr) и `bpu_misfetch_q4` (217 instr) проходят все 6 I-side
паттернов, включая три проблемных** (проверено по логу; по 109/217 инструкций совпадают с
default); affected tests = `bpu_overlap_rvi` only. Это архитектурное расхождение DUT/ISS на
перекрывающейся RVI-паре при I-side wait states; **триаж выполнен: подтверждённый дефект
baseline RTL D-01/OI-11** (safe-class BTB steer не подавляется при `entered_high=1`;
`scr1_pipe_ifu.sv:1059`; BPU-off CFG-02 PASS; не TB/ISS/тест; не waiver; RTL не исправлялся —
design-owner fix/decision; §5.1). dmem sweep 6×58 = **348/348** (включая `bpu_overlap_rvi`,
лог `/tmp/c31int_dmem_sweep.log`), default L2 **58/58**, X-sweep **64/64** — т.е. аномалия
специфична для I-side wait states. Исторические: 315/318 (6×53, 52/53×6=312/312), 288/288
(6×48) + 24/24 (6×4); в те subset `bpu_overlap_rvi` не входил. Поэтому `imem 348/348 (6×58)`
**не заявляется**; ISA **56/56** на текущем дереве переподтверждён (31 с, 14 592 инструкции,
68 trap, 0 mismatches, 56/56 memory; build `2e8b8ff`, RTL identical,
`ALLOW_COMMIT_MISMATCH=1`; лог `/tmp/c31int_isa_run.log`).

### 4.7 M7 — release sign-off (OPEN)

Отчёт и [`verification_checklist.md`](verification_checklist.md) обновлены на baseline **`0b76537`** (2026-12-25; [`proposals/COV2.md`](proposals/COV2.md), [`proposals/BINS2.md`](proposals/BINS2.md), [`proposals/INT4.md`](proposals/INT4.md), [`proposals/COVLINE.md`](proposals/COVLINE.md), [`proposals/COVTOG.md`](proposals/COVTOG.md), [`proposals/FORMAL4.md`](proposals/FORMAL4.md)). CO-01 owner sign-off **approved 2026-12-21**; RTL fixes + contract changes approved **2026-12-22**; D-01/OI-11 и D-02/OI-13 **Fixed/Closed (verified)**; C31/OI-03 follow-up **Integrated/Verified with documented limitations** (NMI non-feature; debug entry/exit unreachable; MIE=1 store→IRQ timing) — owner acceptance of limitations remains; **COVLINE + COVTOG integrated** (14 tests; ISS/TB error-injection/TDU model; TB-only fix `scr1_memory_tb_ahb.sv`; RTL unchanged); **COV2 integrated** (`6e5aba7`; codecov **143/143**, scope 97.36/97.21/94.00/83.56; **§5.3 targets proven unreachable in current scope** — owner decision on target/waiver/exclusions needed); **BINS2 analysis** (`0b76537`; N-1/N-2 structurally unreachable under contract — waiver candidates; SMC-without-`fence.i` diagnostics only in `proposals/bins2_diag/`, not baseline); RAS check done 2026-12-25 (no architectural error; RTL unchanged); T-1/T-3 integrated; T-4 structurally unreachable (N-3 candidate); T-2 config-scoped plan; **functional coverage unchanged 709/962**; M2 OPEN, M3 PARTIAL, M4 OPEN, M5 MET, M6 PARTIAL; **backend unchanged — FPGA core-cluster measured 2026-12-25 (`proposals/BACKEND.md`), ASIC sign-off open**; exit criteria §7.2 not met; **sign-off not recommended** until §7.4 (conditions (b)–(g); (a) done 2026-12-21).

---

## 5. Defects, findings, waivers, limitations

### 5.1 Подтверждённые дефекты RTL

**Статус на 2026-12-25: D-01/OI-11 и D-02/OI-13 — Fixed / Closed (verified).** RTL-фиксы
`7c15546` (`1 defect early`) и `7781aa6` (`2 flush table`) закоммичены в `bpd` (owner approval
2026-12-22), влиты в верификационную ветку `b91cee9` (RTL == `bpd@7781aa6`; `git diff
origin/bpd..HEAD -- scr1/src` пуст), контрактные изменения и collateral — `f9eeb05`; clean
regression 2026-12-25 — [`proposals/FIXINT.md`](proposals/FIXINT.md). Исторические
proposal-разделы ниже (`d01fix`, `d02fix`, `combined`, 53/55/56/58-наборы, C31-baseline 58/72)
сохранены как pre-fix валидация; формулировки «не применён»/«RTL не исправлялся» относятся
к моменту до 2026-12-22. Остальные исследованные аномалии закрыты как артефакты окружения/
инструментов, out-of-contract входы или исключённые конфигурации.

#### D-01/OI-11 — Fixed/Closed (verified); история: BPU/IFU early safe-class BTB steer at high-half word entry under I-side wait states (pre-fix baseline)

**Резолюция (2026-12-25): Fixed / Closed (verified).** RTL-фикс `7c15546` (`1 defect early`):
`entered_high_ff`/`entered_high_next` под `SCR1_BP_BTB`; redirect-ветка
`pc_new_i2[1] & ~imem_handshake_done`; `btb_steerable` для safe (и rvc_low) гейтится
`~entered_high_ff` (без RVCLO — только safe; 1 файл `scr1_pipe_ifu.sv`, +29/−22). Влито в
верификационную ветку `b91cee9`; RTL == `bpd@7781aa6`. **Contract change** (safe/rvc_low steer
только при `~entered_high`, а не «safe: always») утверждён owner 2026-12-22 и применён в
`f9eeb05`: RM-01 `bp_pred_pkg.sv`, обновлённый A-012, новая **BPU-A-037**
(`bp_core_assertions.sv`), FV-007/FV-014 (`formal/fv_ifu.sv`), probe `entered_high` в
`tb_top.sv`. **Evidence clean regression 2026-12-25 on `171a073`** (`proposals/INT3.md`;
`/tmp/int3_logs/*`): imem **414/414** (6×69; `bpu_overlap_rvi` 6/6; все новые тесты проходят
все 6 паттернов), L2 **69/69**, core **87/87** → 709/962/86.1011/136/117/85.84% (+2 бина),
A-037 suppressed=1455 (12 прогонов) / steer=32861 (50 прогонов), fails=0, X **76/76**, formal
IFU BMC d8 PASS, covers 17/17 depth 10, mut 2/2; `bpu_steer_rvc_misfetch` и special
`bpu_overlap_rvi_imemwait0` интегрированы. Historical `f9eeb05` evidence: imem 372/372, L2
62/62, core 77/77 → 707/962/85.8847/138/117/85.80% (+0 бинов), A-037 fails=0, X 69/69
(`proposals/FIXINT.md`). **Carried in `71a681a` (`proposals/INT4.md`):** imem **498/498** (6×83), L2 **83/83**, core **101/101**, X **90/90**, A-037 fails=0; TB-only fix `scr1_memory_tb_ahb.sv` (RTL/ISS unchanged). Recovery-тесты закрыли 3 потерянных бина (CG-02
`cond_rvc|steer_misfetch`, CG-06 `steer_misfetch×p2`, CG-08 `q0|h1` special). Ниже — история
обнаружения и proposal-валидации (pre-fix baseline `bpd@8b25359`):


- **Симптом:** `bpu_overlap_rvi` (легальный overlap RVI на halfword-aligned PC `0x2002`/`0x2102`)
  проходит default L2/core/X-sweep, но под `IMEM_PATTERN ∈ {55555555, AAAAAAAA, 00000000}`
  архитектурно расходится с ISS: на PC `0x2002` DUT `pc_next=0x1702` vs ISS `0x2042` (собрана
  `0xf06f0063` вместо `0x04030063`), на PC `0x2102` — `0xffff2808` vs `0x2142`; imem full
  6×58 = **345/348** (57/58 тестов проходят все 6 паттернов; affected tests = `bpu_overlap_rvi`
  only — новые `bpu_straddle_pair`/`bpu_misfetch_q4` проходят все 6, включая три проблемных).
- **Root cause (RTL):** `scr1/src/core/pipeline/scr1_pipe_ifu.sv:1059`
  `assign btb_steerable = btb_safe_fetch | (btb_rvclo_fetch & ~entered_high_ff);` — у
  `rvc_low` гейт `~entered_high_ff` есть, у `safe` нет. При I-side wait handshake слова
  `0x2000` сдвигается на следующий такт, `~pc_new_req_i2` перестаёт маскировать
  `btb_steer_req`, и safe-steer (BTB-запись обучена low-half RVI-ветвью того же слова)
  уводит следующий fetch на её цель (`0x2008`) вместо обязательного слова `0x2004`;
  high-half RVI на `0x2002` собирается из high-half `0x2000` и low-half чужого `0x2008`.
  `entered_high_ff` при этом компилируется только под `SCR1_BP_RVCLO` (`:672-693`), но
  дефект воспроизводится и без RVCLO (CFG-15-21).
- **Provenance 91/92:** исторические логи `bpu_overlap_rvi` (`/tmp/m6c`, `/tmp/triage_*`) сняты на
  hex с 91 инструкцией (system gcc 13.2; mismatch на `0x2002`: `pc_next=0x1702` vs `0x2042`,
  `dut=118/ref=91`); свежая сборка xpack 15.2.0 даёт 92 инструкции (`dut=119/119/92` на тех же
  паттернах), механизм тот же; counts документированы как toolchain-dependent (`test_conditions`).
- **Доказательства:** BPU-off CFG-02 PASS на всех 4 паттернах; минимальный падающий набор —
  BTB+BHT (CFG-15-21 FAIL; CFG-05/06/07/08 PASS; CFG-01/12/15-23/24/29/35 FAIL);
  cycle-trace `55555555`: redirect `pcn=0x2002` при `imack=0` (stall), затем handshake
  `addrff=0x800 eh=1 btbH=1 safe=1 dir=1 steer=1` → `addrff=0x802` (слово `0x2004` не
  запрошено), приходят `0x00630463`/`0xffbff06f`, собрана `0xf06f0063`; control `FFFFFFFF`
  (handshake совпадает с redirect, steer подавлен `~pc_new_req_i2`) PASS; core xsim
  `+IMEM_STALL=55555555` FAIL с тем же `pc=0x2002 next=0x1702`; существующие SVA
  (36/36) дефект не ловят; отчёт `scr1/bpd_docs/proposals/D01_FIX.md`.
- **Классификация:** подтверждённый дефект интеграции baseline BPU/IFU (не TB/ISS/тест, не
  waiver; контракт плана §2.2/§2.4 «safe: always» нарушается для high-half entry; для
  `rvc_low` аналогичный гейт реализован и `bpu_entered_high` проходит).
- **Требуется:** design-owner fix baseline RTL (генерировать `entered_high` при включённом BTB
  и гейтить safe-steer по `~entered_high_ff`, проверить RVC-at-high/RVI-low/straddle; добавить
  safe-аналог `bpu_entered_high` + SVA A-037) или явное решение/waiver владельца; до этого
  imem 348/348 (без дефектов) не заявляются; CG-03 closure по `bpu_overlap_rvi` относится
  к default `FFFFFFFF` и на I-side wait не распространяется; новые тесты цикла 6 D-01 не
  затрагивают (проходят все 6 паттернов; imem 345/348, affected tests = `bpu_overlap_rvi`
  only). Верификационная ветка RTL не меняет (`git diff 8b25359 -- scr1/src` пуст).


#### D-01/OI-11 — historical: proposal RTL-фикса (pre-fix validation; применён как `7c15546`, см. резолюцию выше)

> **Historical (status at proposal time, before 2026-12-22):** этот подраздел описывает
> proposal-валидацию; фикс принят owner 2026-12-22 и применён (`7c15546`), актуальный статус —
> **Fixed/Closed (verified)** (см. резолюцию выше и `proposals/FIXINT.md`).


**Статус proposal:** реализован и проверен в изолированном worktree `/home/toast/pvo_d01fix`
(HEAD `c1f4793`, detached; pre-C31 53-тестовый набор; **не закоммичен и не применён** к baseline `verif_bpd`; main RTL
`scr1/src/**` не изменён). Патчи: `scr1/bpd_docs/proposals/d01fix.patch` (раздел 1 — обязательный RTL-фикс
`scr1/src/core/pipeline/scr1_pipe_ifu.sv`; раздел 2 — отдельный, помеченный опциональный
verification/formal contract block), `scr1/bpd_docs/proposals/d01fix_rtl_only.patch` (5.2 КБ),
`scr1/bpd_docs/proposals/d01fix_optional.patch`; отчёт `scr1/bpd_docs/proposals/D01_FIX.md`.

- **Суть фикса:** `entered_high_ff`/`entered_high_next` вынесены из `` `ifdef SCR1_BP_RVCLO ``
  под `` `ifdef SCR1_BP_BTB `` (при BTB off не компилируются; CFG-15-21 получает признак);
  redirect-ветка `pc_new_i2[1] & ~imem_handshake_done` (при redirect+handshake в том же такте
  адресный мультиплексор идёт на `W+1` — вход с low half, признак не «залипает»);
  `btb_steerable`: с RVCLO `(btb_safe_fetch | btb_rvclo_fetch) & ~entered_high_ff`, без RVCLO
  `btb_safe_fetch & ~entered_high_ff`; `straddle` не гейтится `entered_high`, `bp_rvclo_pos/
  squash`, steer-FIFO и classify в EXU не менялись; при BTB off поведение/циклы не изменились.
  **Trade-off:** законный early-steer для RVC-high при `entered_high=1` тоже подавляется
  (ветвь доходит до head, BTFN/BHT делает redirect; теряется только ранний prefetch); в отчёте
  описан вариант через half-бит BTB как опция design owner.
- **Функциональная валидация (53-тестовый набор, до цикла 6):** L2 default **53/53**;
  imem sweep 6×53 **318/318** (`bpu_overlap_rvi` 6/6 PASS); core UVM **67/67** (0 UVM_ERROR/
  FATAL, SVA failures=0); core xsim `bpu_overlap_rvi +IMEM_STALL=55555555` **PASS** (92 instr,
  0 mismatches; A-037 `hits=3 fails=0`), control no-wait PASS; X-sweep **59/59**; чувствительные
  core под I-side wait **16/16**; CFG-02/05/06/07/08/15-21 **PASS** (CFG-02/05/06/07/08 cycles
  без изменений; CFG-15-21 6/6, cycles=697); `bpu_overlap_rvi` на CFG-02/15-21 PASS на
  `FFFFFFFF/55555555/AAAAAAAA/00000000`; formal IFU **BMC d8 PASS**, **covers 17/17 depth10**
  (457 с), **mutations 2/2 CAUGHT** (с обновлённым контрактом; старый `fv_ifu.sv` BMC d8 тоже
  PASS), leaf PASS.
- **Найденная контрактная ошибка (важно для owner):** старые RM-01/A-012/FV-007 кодировали
  контракт «safe: always». На исправленном RTL событие `safe+entered_high` реально встречается
  в 11 из 67 default-прогонов (**1453 hits, 0 fails**; `bpu_misfetch`, `bpu_overlap_rvi`,
  `bpu_rand3/4/5/6/8/9/10/11/12`) и в `bpu_overlap_rvi` под wait (`hits=3`); оно корректно
  (safe RVI-low не применим при входе с high half; RVC-high early-steer подавлен, redirect на
  head). Без обновления RM/A-012 fixed RTL даёт ложные `BPU-A-012`/`BPU_PRED` ошибки
  (completeness-ветка). Опциональный блок патча обновляет `bp_pred_pkg.sv` (RM-01:
  `(safe || (rvclo && is_rvc_low)) && !entered_high`), `bp_core_assertions.sv` (A-012 + новая
  **BPU-A-037**: safe steer ⇒ `!entered_high`, suppression-ветка, захват `target[1]`; вывод
  `A037[suppressed=.. steer=..]`), `tb_top.sv` (probe `entered_high` под BTB), `formal/fv_ifu.sv`
  (FV-007: `((safe || rvclo) && !entered_high)`; FV-014: assert `!(steer && safe) || !entered_high`).
  Это **изменение контракта/плана §2.2/§2.4**, а не waiver/подгонка под DUT; требует approval
  design owner + change order плана (текущий контракт «safe: always» нарушается baseline и
  заменяется на «safe и rvc_low: только при `~entered_high`» после принятия фикса).
- **Влияние на coverage (если фикс будет принят):** на 53-тестовом наборе default 67 прогонов
  даёт **701/962 = 72.87%**, Score **85.6539** против baseline 704/962 (85.799) — дельта
  **−3 бина**: `cg_head_predict` 77→76, `cg_redirect` 95→94, `cg_ifu_if` 36→35 (все 67 PASS;
  меняются fetch/head/redirect-последовательности, в т.ч. законный RVC-high early-steer).
  **58-тестовый набор/remcov и waivers не пересматривались**; при принятии фикса потребуется
  re-baseline coverage/waivers/remaining или новые directed-тесты. Текущие доказательства в
  отчёте остаются на baseline 707/962 (58 тестов, 72 прогона, 138/117, RTL не изменён).
- **Не проверено для proposal:** остальные 31 CFG-15-XX и CFG-03/04/09/10/11/12/13, синтез/
  area/timing, unbounded IFU/дефолтные размеры/GSHARE, 58-тестовый набор; **альтернативная
  конфигурация `SCR1_NEW_PC_REG`** (не целевая; redirect-ветка `pc_new_i2[1] &
  ~imem_handshake_done` требует отдельной проверки/ifdef — в `SCR1_NEW_PC_REG` адрес при
  redirect идёт без `+handshake_done`, возможна потеря гейта; в main не заявлено); новый directed-тест
  «safe-аналог `bpu_entered_high`» не добавлен (A-037 уже даёт hits/fails в существующих).
- **Решение owner:** (a) принять RTL-фикс + contract change (RM/A-012/A-037/FV-007/FV-014,
  plan §2.2/§2.4) + re-baseline coverage/waivers + полный sign-off re-run (включая 58-набор,
  formal, CFG-матрицу, синтез/STA); **или** (b) явное решение/waiver владельца по D-01 с
  фиксацией ограничения. На момент proposal (до 2026-12-22) D-01 оставался **S2 OPEN**,
  imem 345/348 (baseline) и sign-off был невозможен; сейчас — Fixed/Closed (verified).

#### D-02/OI-13 — Fixed/Closed (verified); история: stale BTB target after SMC + `fence.i` (pre-fix baseline)

**Резолюция (2026-12-25): Fixed / Closed (verified).** RTL-фикс `7781aa6` (`2 flush table`):
`scr1_pipe_btb.sv` — новый вход `btb_flush_i`, при flush `valid_q <= '0` с приоритетом над
записью (`btb_wr_en = btb_upd_vd_i & ~btb_flush_i`); `scr1_pipe_exu.sv` — выход
`exu2ifu_fencei_o = exu_queue_vd & exu_queue.fencei_req`; `scr1_pipe_ifu.sv` —
`exu2ifu_fencei_i` → `i_btb.btb_flush_i`; `scr1_pipe_top.sv` — провод/соединения EXU→IFU
(4 файла, +31/−5). Влито в `b91cee9`; RTL == `bpd@7781aa6`. **Contract change** (flush/
invalidate BTB на `fence.i`, flush приоритетнее обучения) утверждён owner 2026-12-22 и
применён в `f9eeb05`: обязательная UVM-модель `btb_flush` (`bp_ref_pkg`/`bp_pred_pkg`),
формальные harness (`fv_btb`/`fv_exu`/`fv_ifu`), 3 SMC-регрессии `bpu_smc_btb`,
`bpu_smc_btb_cond`, `bpu_smc_btb_rvclo` и recovery `bpu_steer_rvc_misfetch`. **Evidence clean
regression 2026-12-25 on `171a073`** (`proposals/INT3.md`; `/tmp/int3_logs/*`): L2 **69/69**,
imem **414/414**, core **87/87** → 709/962 (+2 бина), SMC 3/3 PASS, X **76/76**, formal leaf
(59 covers, mut 4/4), EXU (d4/d5, covers 32/32, mut 7/7), IFU (d8, covers 17/17, mut 2/2)
PASSED bounded; **FORMAL4 fix A formally proven** (leaf flush unbounded P_SIZE=8; EXU/IFU BMC
d6 + negative controls CAUGHT); **carried in `71a681a` (`proposals/INT4.md`):** L2 **83/83**,
imem **498/498** (6×83), core **101/101**, X **90/90**, SMC 3/3; historical `171a073`: L2 69/69,
imem 414/414, core 87/87, X 76/76; historical `f9eeb05`: L2 62/62, imem 372/372, core 77/77,
X 69/69 (`FIXINT.md`). **FV-016 corrupt/non-SMC limitation** (EXU не сравнивает corrupt
target; вариант B shadow-monitor BMC 38/38 — proposal, RTL не менялся) остаётся открытым
пунктом формальной верификации (§4.4, M4). Ниже — история обнаружения и proposal-валидации
(pre-fix baseline `bpd@8b25359`):


- **Вердикт: подтверждённый дефект baseline RTL (S2; S1 если SMC — продуктовое требование).**
  Легальная самодифицирующая последовательность (`sw` новой инструкции + `fence.i`) оставляет
  старую BTB-цель; fetch уводится на stale target, новая direct-инструкция вычисляет новую цель
  в EXU, но EXU **не сравнивает** BTB target с разрешённой целью (`bp_mispredict` direction-only
  для direct jump/branch) и не редиректит; исполняется инструкция по stale target. Это
  эмпирическое подтверждение FV-016 limitation (BPU-A-025/F-016) на легальной программе.
- **Root cause (RTL):** BTB не имеет flush/invalidate входа (`scr1_pipe_btb.sv:20-32,57-78`;
  только reset/update); `fence.i` только redirect на `inc_pc` и flush IFU-очереди
  (`scr1_pipe_exu.sv:803,814,830`); direct jumps статически taken (`scr1_pipe_bpred.sv:110`),
  EXU mispredict = `(jb_taken ^ bp_dir_pred) & ~ras_hit & ~ibtb_hit` (`scr1_pipe_exu.sv:872/874`)
  без сравнения `jb_new_pc` с BTB target (RAS/IBTB target сравниваются, direct-BTB — нет).
- **Минимальный репро (`scr1/bpd_docs/proposals/smc_diag/bpu_smc_btb.S/.ld`, W=0x2000):** старый `jal x0,OLD(0x2240)`
  исполняется один раз (BTB[W]={OLD,safe=1,is_cond=0}); store нового слова `jal x0,NEW(0x2340)`
  + `fence.i`; последовательный заход на W через NOP. Ожидается NEW (`a0=0`); DUT: rec77
  `pc=0x2340` (shadow PC нового target), но `rd_addr=0` вместо 10 — исполнена инструкция,
  вытянутая по stale BTB из OLD; rec78 `a0=-7` vs ISS 0; CFG-01 L2 FAIL (2 mismatch, TB FAIL).
- **Варианты/конфиги (evidence `scr1/bpd_docs/proposals/SMC_FINDINGS.md`, `scr1/bpd_docs/proposals/SMC_FINDINGS.md`):**
  - stale direct JAL: **CFG-02 PASS**; CFG-06/CFG-15-03 (BTB only) FAIL (150 vs 81 records, TB
    может показать PASS — авторитетен L2); CFG-15-21/15-22 FAIL.
  - stale taken cond branch (`bpu_smc_btb_cond`): FAIL CFG-01/15-21/15-22 (BTB+BHT); PASS CFG-02/06/15-03.
  - stale RVC-low `c.j` (`bpu_smc_btb_rvclo`): FAIL CFG-01/15-22 (RVCLO); PASS CFG-02/06/15-03/15-21.
  - RVC-high stale target — по RTL-анализу тот же safe-commit путь (без EXU target compare); исполнением не проверялся.
- **Почему ISA `fence_i` не ловит:** riscv-tests `fence_i` патчит не-control `addi` + `jalr`
  (indirect → I-BTB, не BTB), stale BTB-сайт не тренируется; `bpu_fencei` — голый `fence.i`.
- **Рекомендация (owner decision D-02/OI-13):** (a) flush/invalidate BTB на `fence.i` (предпочтительно;
  `fence.i` уже флашит IFU-очередь), **или** (b) EXU сравнивает BTB target для direct jump/branch
  и даёт target-mismatch mispredict/redirect (закрывает FV-016 limitation); диагностические тесты
  `scr1/bpd_docs/proposals/smc_diag/bpu_smc_btb*.S` — регрессия **после** фикса (сейчас падают by design, в default
  PASS-набор не интегрированы); при (a) stale-BTB путь исчезает, при (b) — остаётся на fetch.
- **Влияние на coverage/waivers:** `bpu_smc_rvc_p1` (прототип, `scr1/bpd_docs/proposals/smc_diag/bpu_smc_rvc_p1.S/.ld`, **не
  интегрирован**) использует stale BTB при архитектурно совпадающей цели (`c.jr a2` → та же
  T_old): L2 full 56/56 PASS, core PASS, imem 6/6; selective merge 69+1 = **709/962**, покрыты
  CG-04 `rvc×p1×rviun_straddle` (hit=2) и CG-01 `x_instr_dir: cjr×taken` (hit=1; один proposed
  waiver становится не нужен) → ожидаемо **56 тестов/70 прогонов, 137 proposed waivers, 116
  remaining, adjusted 709/825=85.94%**. **Не интегрирован**: на проверенном proposal фикса A
  (flush-BTB на `fence.i`, см. ниже) single-test hit=0, selective 707/962 (+0 бинов) — при
  принятии fix A не интегрировать; при EXU target compare stale-fetch путь остаётся. `steer_misfetch×halfword` остаётся недостижимым и при SMC (попытка
  `bpu_smc_misfetch_half` PASS, но `bp_steer_hit=0`; proof усилен: stored/head BHT index
  совпадают для RVC-low/RVI-high); `imem×yes` — timing invariant без изменений.
- **Provenance:** L2 56/56 и core-логи прототипа сняты на HEAD `26e3aeb` (core xsim snapshot build
  `63d875c`); RTL идентичен (`git diff 8b25359..afad928 -- scr1/src` пуст); selective merge =
  69 baseline covdbs + новый covdb; диагностические прогоны D-02 — на baseline L2.
- **Не проверено:** RVC-high stale target исполнением; все 37 CFG-15; полный 70-прогон core UVM
  (только selective merge); фикс RTL не реализовывался/не валидировался.

#### D-02/OI-13 — historical: proposal фикса A (pre-fix validation; применён как `7781aa6`, см. резолюцию выше)

> **Historical (status at proposal time, before 2026-12-22):** proposal-валидация; фикс A
> принят owner 2026-12-22 и применён (`7781aa6`), актуальный статус — **Fixed/Closed
> (verified)** (см. резолюцию выше и `proposals/FIXINT.md`).


**Статус proposal:** реализован и проверен в изолированном worktree `/home/toast/pvo_d02fix`
(HEAD `6698925`, detached; **не закоммичен/не применён** к baseline `verif_bpd`; main RTL
`scr1/src/**` не изменён). Патчи: `scr1/bpd_docs/proposals/d02fix_rtl_only.patch` (4 RTL-файла: BTB/EXU/IFU/
pipe_top), `scr1/bpd_docs/proposals/d02fix.patch` (RTL + формальные harness'ы + tie-off BP-стендов + UVM-
модель `bp_ref_pkg`/`bp_pred_pkg` + опциональные регрессионные тесты `bpu_smc_btb*`); отчёт
`scr1/bpd_docs/proposals/D02_FIX.md`; логи `/tmp/d02fix_*`, `/tmp/x4_d02fix*`.

- **Суть фикса A:** `scr1_pipe_btb.sv` — новый вход `btb_flush_i`; при flush `valid_q <= '0`
  с приоритетом над записью, запись данных подавляется (`btb_wr_en = btb_upd_vd_i &
  ~btb_flush_i`); при `btb_flush_i=0` поведение бит-в-бит прежнее. `scr1_pipe_exu.sv` — новый
  выход `exu2ifu_fencei_o = exu_queue_vd & exu_queue.fencei_req` (то же условие, что у
  существующего FENCE.I redirect `exu2ifu_pc_new_req_o`/`pc_curr_transfer`, `pc_new_o=inc_pc`);
  `bp_mispredict`/EXU-логика не менялись. `scr1_pipe_ifu.sv` — вход `exu2ifu_fencei_i` →
  `i_btb.btb_flush_i`; `scr1_pipe_top.sv` — провод/соединения EXU→IFU. Всё под
  `SCR1_BP_BTB`; при BPU-off новых портов/логики нет.
- **Тактировка/приоритет:** flush происходит на том же фронте, что redirect IFU на `inc_pc`;
  IFU комбинационно сбрасывает очередь/`entered_high`/steer, `imem_addr_next=inc_pc`; следующий
  цикл fetch читает уже пустой `valid_q` → stale target не срабатывает. Flush имеет приоритет
  над записью BTB. IFU-очередь/steer FIFO не перепроектировались; I-BTB/RAS на `fence.i` не
  сбрасываются (I-BTB target проверяется в EXU, RAS не входит в D-02). **RAS check 2026-12-25:**
  stale RAS prediction после `fence.i` исправляется EXU (`ras_hit`, `ras_miss=2`; L2/core 0 mismatches);
  I-BTB не флашится, но `ibtb_predict_vd` гейтится `ibtb_is_ind`; CG-13 2 бина достижимы SMC+fence.i
  (см. `proposals/WAIVERS_REVIEW.md`). SMC без `fence.i` —
  вне контракта. **Вариант B (EXU target compare) не реализовывался:** FV-016/BPU-A-025
  limitation для corrupt/non-SMC BTB target остаётся открытой; фикс A закрывает только
  архитектурно легальный путь SMC+`fence.i`.
- **Функциональная валидация (fixed RTL, 58-тестовый baseline-набор):** L2 default **58/58
  PASS** (full-trap, 0 mismatches, MEM identical); dmem **348/348**; imem **345/348** (57/58;
  остаётся только baseline D-01 `bpu_overlap_rvi` 3/6 — фикс D-02 его не лечит); core UVM
  default **72/72 PASS** (0 mismatches/SVA0), merged coverage **707/962 (73.49%)**, score
  **85.8847**, **138 waivers + 117 remaining — без изменений**; X-sweep **L1 PASS + 64/64**
  (SMC 4/4 отдельным билдом); config smoke CFG-01/02 58/58, CFG-06 10/10,
  CFG-15-03/21/22 6/6.
- **D-02 устранён:** диагностические `bpu_smc_btb`, `bpu_smc_btb_cond`, `bpu_smc_btb_rvclo`
  дают L2 full-trap **PASS 3/3 на каждом** из CFG-01/02/06/15-03/15-21/15-22 (18 запусков,
  0 mismatches; ранее CFG-01/06/15-03/15-21/15-22 FAIL на direct/cond/RVC-low).
- **Formal:** leaf `run_formal.sh` **PASSED** (6 BMC + 6 IND PROVEN, 59 covers, 4/4 mut; BTB
  flush tied 0); EXU `DEPTH=4` и `DEPTH=5` **PASSED** (BMC d4/d5, covers 32/32, mut 7/7; добавлен
  assert `exu_fencei == (queue_vd && fencei_req)`); IFU `run_integration.sh` **PASSED** (BMC d8,
  covers **17/17** depth10, mut 2/2; flush tied 0; старые FV-007/014 не затронуты).
- **Важно для интеграции:** эталонная модель core UVM (`bp_ref_pkg.btb_flush()` + сброс BTB в
  `bp_pred_pkg` на `exu_queue_vd & exu_fencei`) **обязательна** при добавлении SMC+fence.i
  тестов: со старой моделью `bpu_smc_rvc_p1` давал 4 `UVM_ERROR` (BP_PRED) на fixed RTL, с
  обновлённой — 0; на default-тестах эффекта нет: `bpu_fencei`/`bpu_safe` те же cycles/coverage;
  `fence.i` исполняют также `bpu_redirect_occ` и `bpu_redirect_prio` — оба независимо
  перепроверены с обновлённой моделью (PASS, UVM/SVA 0, cycles/covered_bins идентичны:
  137/269 и 256/344); полный 72-прогон с обновлённой моделью не перезапускался.
- **Coverage/прототип:** `bpu_smc_rvc_p1` на fixed RTL архитектурно PASS (L2 99 instr, 0
  mismatches на всех 6 конфигах; core PASS с обновлённой моделью), но stale-BTB путь исчез:
  single-test coverage `rvc×p1×rviun_straddle` **hit=0**, CG-01 `cjr×taken` **hit=0**; selective
  merge 69+прототип = **707/962** (прирост 0). **Не интегрировать**; текущие 138/117 и
  обоснования `rvi×p0×rvclo_low`/`rvc×p1`/`steer_misfetch×halfword`/`imem×yes` остаются как
  есть (SMC-прототип не входит). 3 регрессионных `bpu_smc_btb*` (опциональный блок полного
  патча) также не меняют покрытие (707/962), но при интеграции дадут **L2 58, core 72, X 64**;
  их core-прогон требует обновлённой модели.
- **Не проверено для proposal:** синтез/area/timing; полная CFG-15/CFG-09..12 матрица; формальное
  доказательство самого flush-пути; 72-прогон с обновлённой моделью (на default-тестах эффект
  не ожидается — сверены `bpu_fencei`/`bpu_safe`/`bpu_redirect_occ`/`bpu_redirect_prio`); вариант
  B/FV-016 limitation; SMC без `fence.i`.
- **Решение owner:** (a) принять фикс A (RTL + обязательное обновление UVM-модели + формальные
  harness + опциональные регрессии `bpu_smc_btb*`; при интеграции регрессий — re-baseline
  L2 58/core 72/X 64, coverage 707/962 не меняется; прототип `bpu_smc_rvc_p1` не интегрировать),
  **или** (b) выбрать вариант EXU target compare (закрывает и FV-016 limitation), **или**
  решение/waiver владельца по SMC scope; на момент proposal (до 2026-12-22) D-02 оставался
  **S2 OPEN**, baseline RTL не изменён; сейчас — Fixed/Closed (verified).

#### Combined validation D-01 + D-02 fix A (historical pre-fix валидация; фиксы применены `7c15546`+`7781aa6`, collateral `f9eeb05`)

> **Historical (proposal-time).** Пакет проверялся до применения фиксов; актуальная
> clean-регрессия на `f9eeb05` — `proposals/FIXINT.md` (62 теста / 77 прогонов, 707/962,
> imem/dmem 372/372, X 69/69, codecov 118/118, matrix 52/52, M5 fixed-RTL). Текст ниже
> сохранён как история proposal-валидации.


Оба proposal-фикса объединены без конфликтов в изолированном worktree `/home/toast/pvo_combined`
(HEAD `4002a83`, detached; **не закоммичено/не применено**; main RTL не изменён); пересечения
(`scr1_pipe_ifu.sv`, `fv_ifu.sv`, `bp_pred_pkg.sv`) объединены с сохранением обоих изменений.
Патчи: `scr1/bpd_docs/proposals/combined_rtl_only.patch` (4 RTL-файла, 60+/27−), `scr1/bpd_docs/proposals/combined.patch`
(19 файлов: RTL + verification/formal/model + опциональные 3 SMC-теста); отчёт
`scr1/bpd_docs/proposals/COMBINED.md`, логи `/tmp/combined_*`, `/tmp/x4_combined*`.

- **58-набор (без SMC-регрессий):** L2 **58/58**; **imem 6×58 = 348/330** (D-01 fix устраняет
  `bpu_overlap_rvi` 3/6); dmem **348/348**; ISA **56/56**; core UVM **72/72** (0 mismatches/
  SVA0; A-037 1453 suppressed в 11 прогонах / 30003 steer в 38 прогонах, 0 fails); X-sweep **64/64**; SMC
  diagnostics **3/3 PASS** на CFG-01/02/06/15-21/15-22 (15/15, 0 mismatches); CFG smoke 5
  конфигов PASS.
- **Coverage combined (55 baseline, 72 прогона):** **704/962 = 73.18%**, Score **85.7401**;
  **138 waivers (без изменений), remaining 117→120, reachable 824, adjusted 704/824 = 85.44%**.
  Per-CG: CG-02 **76/92**, CG-06 **95/122** (score 88.75), CG-08 **35/39** (score 93.17),
  CG-04 66/74, остальные без изменений; score 85.8847→85.7401.
  - **Потеряно ровно 3 бина** (следствие D-01 contract fix): (1) CG-02 `x_head_class_action:
    cond_rvc|steer_misfetch` (1→0, единственное событие — `bpu_misfetch`); (2) CG-06
    `x_reason_pcoff: steer_misfetch×p2` (то же событие `bpu_misfetch`, `head_pc=0x2002`);
    (3) CG-08 `x_occ_high: q0|h1` (17259→0; следствие исправленной redirect-ветки
    `pc_new_i2[1] & ~imem_handshake_done`). CG-01 63/68 и CG-04 66/74 без изменений; score CG-06
    89.32→88.75, CG-08 94.17→93.17.
  - **Восстановление (подтверждено, `proposals/RECOVERY.md`):** `q0|h1` — special-прогон
    `bpu_overlap_rvi IMEM_STALL=00000000` (hit=5; также `bpu_misfetch` 55555555→1,
    `bpu_misfetch_rvi` 00000000→2), `rec_special.patch`; **два contract-бина** — легальный
    directed-тест `bpu_steer_rvc_misfetch` (`proposals/rec_new/`): слово 0x2000 =
    `0xE00900E3` (T=RVI `beq` low, A=RVC `c.bnez` high); вход в A без high-half entry через
    32-битный `LUI` на 0x1FFE поверх границы слов (`0x1FFC` word=`0x00370001`, `0x1FFE`
    instr=`0x00E30037`); последовательный fetch 0x2000 (`entered_high=0`, `pc_new_req_i2=0`)
    даёт BTB hit safe=1, fetch-side BHT[0]=taken; head 0x1FFC c.nop → 0x1FFE LUI (+4) →
    0x2002 A (`q_steered_head=1`, RVC-high, `ends_on_word`, head BHT idx 1 untrained NT,
    `s0=0` NT) → `bp_steer_misfetch` redirect на seq 0x2004 (корректный путь, EXU mispredict
    нет); событие `head_pc=0x2002`, class `cond_rvc`, action `steer_misfetch`, reason
    `steer_misfetch only_bpu`, `pcoff=p2`. Тест **легален и PASS на baseline RTL и на combined**
    (L2 71 instr/0 mismatches, core 72 instr/0 errors/SVA; imem 6/6; baseline xcrg тоже
    `cond_rvc,steer_misfetch` hit=1), от D-01/D-02 не зависит (нет high-half safe-steer, нет
    SMC/`fence.i`); CFG-13 авто-исключает по `.word 0xE009`; X single-test PASS (`xchecks=846`,
    `xfail=0`). 2 proposed waiver (140/118) больше не нужны.
- **58-набор (+3 SMC-регрессии `bpu_smc_btb*`):** L2 **58/58**; imem **348/348**; dmem
  **348/348**; ISA 56/56; core UVM **72/72** (0 ошибок/SVA/mismatch; SMC PASS); coverage
  **704/962** (per-CG идентично 72-прогону, SMC +0 бинов, score 85.7401); X-sweep **64/64**.
- **`bpu_smc_rvc_p1`:** L2/core PASS, но stale-BTB путь исчез (`cjr×taken` hit=0,
  `x_rvc_pc1_class` 5/16) → **не интегрировать**.
- **Formal combined:** leaf PASSED (59 covers, 4/4 mut), EXU D4/D5 PASSED (BMC d4/5, covers
  32/32, mut 7/7, assert `exu_fencei`), IFU PASSED (BMC d8, covers **17/17** depth10, mut 2/2;
  обновлённые D-01 FV-007/014 + D-02 `exu2ifu_fencei_i(1'b0)`); FV-016 corrupt/non-SMC limitation
  остаётся (вариант B не реализован).
- **Влияние на M5 (перемерено на fixed RTL, `run_perf.sh` PASS):** D-01 fix улучшает циклы:
  `lfsr` 52091→**51598** (−0.946%, IPC 0.823→0.831), `mix` 26560→**26049** (−1.924%, IPC
  0.736→0.750), **`stress` 356361→352611** (−1.052%, IPC 0.849→0.858); `loops`/`pattern`/
  `callret`/`sort` без изменений; P01–P05 agg 228984→**227980** (−20.32%→**−20.67%**, IPC
  0.771→0.775), +stress 585345→**580591** (−23.98%→**−24.60%**, IPC 0.819→0.825); MPKI 61.8/61.9
  и dir accuracy 77.3%/77.7% неизменны. При принятии D-01 fix **заменить §4 baseline-таблицы/claims в `performance.md` на
  fixed-RTL числа (§4a; детали — `proposals/INTEGRATED.md` §7; baseline-таблицы относятся к
  baseline RTL)**. CFG smoke cycles 696/1093/894/697/697 как baseline.
- **Итог recovery (полный 71-прогон, combined RTL + `bpu_steer_rvc_misfetch` + special):**
  **56 тестов** (44 рукописных + 12 random), **71 прогон**, 61 уникальный hex; **71/71 PASS**;
  **707/962 = 73.49%**, **Score 85.8847**, **138 proposed waivers (без изменений)**,
  **117 remaining**, reachable 824, adjusted **707/824 = 85.80%** — совпадает с baseline;
  per-CG: CG-02 **77/92** (15 waivers, 0 remaining), CG-06 **96/122** (25 waivers, 1 remaining:
  `steer_misfetch×halfword`), CG-08 **36/39** (2 waivers, 1 remaining: `imem×yes`), CG-04 66/74,
  CG-01 63/68, CG-12 13/13, остальные без изменений. L2 **56/56**; imem **336/336**; core
  **71/71** (0 errors/SVA/mismatch); baseline RTL: new test L2/core PASS; X4 single new PASS;
  в минимальном 56/71 варианте полный X4 63/66, config matrix/codecov на 56 тестах, dmem 6×56
  отдельно не перезапускались (исторические); полный пакет на C31-baseline 62/77 проверен ниже
  (`integrated_c31.patch`); pre-C31 59/74 — historical.
- **Full integrated package on C31-baseline (end-to-end, `proposals/INTEGRATED_C31.md`):**
  `integrated_c31.patch` (23 файла: combined RTL/formal/model + 3 SMC-регрессии + recovery test +
  special/scripts; sha256 `1e4b808a…`; `git apply --check` OK на `0e5f86b`; `run_x4.sh` счётчики
  69-run) проверен на едином дереве: **62 теста / 77 прогонов / 67 уникальных hex** (55 plain +
  22 special; 61 BPU non-stress + 6 benchmark; 295 105 instr), **77/77 PASS** (0 UVM_ERROR/FATAL/
  SVA/mismatches); **707/962 = 73.49%**, score **85.8847**, **138/117**, adjusted **85.80%**,
  per-CG как baseline; L2 **62/62**; imem **372/372** (D-01 fix устраняет overlap); dmem
  **372/372**; ISA **56/56**; X-sweep L1 **130/0** + core **69/69** (58 plain + 11 special; 61
  non-stress тест; 1 390 854 X-checks, 138 905 cycles, 117 416 инструкций, 139 067 inj-cycles;
  xfail=0, SVA0);
  config matrix **52/52** (`failures=0`, `micro_bad=0`, 216 с; CFG-01/02/09/12 **62/62**; CFG-15
  37×6/6; CFG-13 **30/30** — 25+3 IRQ+`bpu_smc_btb`/`_cond` RVI, `_rvclo`/recovery excluded);
  CG-09 **13/13** merged **31/34**; codecov **118/118** (62 BPU + 56 ISA) с totals BPU
  line/branch/expr/toggle **95.45/95.24/92.86/50.16**, IFU **94.57/93.79/90.35/74.73**, EXU
  **91.21/88.00/82.11/76.83**, scope **93.39/91.99/87.12/64.99** (§5.3 targets не met; RTL
  +23/+28/+25/+283 vs pre-C31 111-baseline (C31 IRQ tests); пакет vs C31-baseline: +1 line/+1 branch/+6 expr/+28 toggle, новые точки D-02/EXU покрыты); optional `-a`: 78/78 → 710/962, Score 86.0599, CG-10 44/136, remaining 114, adjusted 86.17% (68 hex); formal leaf PASSED (59
  covers, 4/4), EXU BMC d4 (32/32, 7/7), IFU BMC d8 (17/17, 2/2); M5 fixed-RTL без изменений
  (RTL identical combined; `lfsr` 51598, `mix` 26049, `stress` 352611).
- **Full integrated package on pre-C31 baseline (historical, `proposals/INTEGRATED.md`):**
  `integrated_full.patch`
  (23 файла: combined RTL/formal/model + 3 SMC-регрессии `bpu_smc_btb*` + recovery test + special
  + scripts; sha256 `3b385e24…`; `git apply --check` OK на `c715c9a`/`3872bad`) проверен на
  едином дереве: **59 тестов / 74 прогона / 64 уникальных hex**, **74/74 PASS** (52 plain +
  22 special; 293 434 instr; 0 UVM_ERROR/FATAL/SVA/mismatches); **707/962 = 73.49%**, score
  **85.8847**, **138/117**, adjusted **85.80%**, per-CG как baseline; L2 **59/59**, imem
  **354/354**, dmem **354/354**, ISA **56/56**, X-sweep L1 130/0 + core **66/66** (1 379 197
  X-checks, xfail=0), config matrix **52/52** (`failures=0`, `micro_bad=0`; CFG-01/02/09/12
  **59/59**, CFG-15 37×6/6; **CFG-13 27/27** — `bpu_smc_btb`/`_cond` легальный RVI, не
  исключаются, 32/59 excluded; recovery/`_rvclo` исключены), CG-09 **13/13** merged **31/34**,
  codecov **115/115** (59 BPU + 56 ISA) с totals BPU line/branch/expr/toggle 95.45/95.24/92.86/
  50.12, IFU 94.57/93.79/90.35/74.73, EXU 91.21/88.00/79.65/76.58, scope 93.39/91.99/86.09/64.89
  (§5.3 targets не met), formal leaf PASSED (59 covers, 4/4), EXU BMC d4 (32/32, 7/7), IFU BMC d8
  (17/17, 2/2); M5 fixed-RTL PASS (см. выше). Минимальный 56-тест вариант (без SMC-регрессий) даёт
  то же покрытие 707/962 и уже проверен; full 59-тест предпочтителен, т.к. даёт default
  SMC-регрессию для D-02 fix A.
- **Рекомендация:** принимать **full integrated package на C31-baseline** (`integrated_c31.patch`)
  → **62 теста / 77 прогонов / 707/962 / 85.8847 / 138/117 / 85.80%**, без новых waivers;
  pre-C31 `integrated_full.patch` 59/74 — historical; **M5 fixed-RTL PASS**
  (`lfsr` 52091→51598, `mix` 26560→26049, `stress` 356361→352611; P01–P05 agg −20.32→−20.67%,
  +stress −23.98→−24.60%; IPC 0.775/0.825; MPKI/accuracy неизменны), `performance.md` §4a
  добавлен, при принятии D-01 заменить §4 baseline-таблицы/claims fixed-RTL числами; полный
  sign-off re-run (L2/imem/dmem/ISA/core/X/formal/codecov/config/coverage) обязателен;
  минимальный вариант 56/71 — если SMC явно вне продукта.
  Не проверено: синтез/area/timing; формальная динамика flush-пути (tied 0); FV-016
  corrupt/non-SMC; полная CFG-15/09..12/RAS8/Q2OFF; D-01 `SCR1_NEW_PC_REG` caveat; I-BTB/RAS
  не сбрасываются; SMC без `fence.i` вне контракта; `-a`/off-union CG-10. В минимальном
  56/71 варианте полный X4 63/66, matrix/codecov на 56, dmem 6×56 отдельно не перезапускались
  (для full на C31-baseline 62/77 — проверено: X 69/69, matrix 52/52, codecov 118/118, dmem 372/372, imem 372/372).
  RTL baseline не изменён; proposal/test/special в main не интегрированы.
#### C31/OI-03 (P2) — interrupts: INTEGRATED/CLOSED P2; follow-up Integrated/Verified with documented limitations

**Актуальный статус (2026-12-25, baseline `71a681a`; [`proposals/C31F.md`](proposals/C31F.md), [`proposals/INT4.md`](proposals/INT4.md); historical `171a073`/`INT3.md`):** C31 integrated and closed P2; **owner-required follow-up (2026-12-21) integrated/verified** via C31F in `171a073`, carried in `71a681a` — `c31f.patch` applied (4 tracked ISS/TB files: `sim/bpu_l2/iss_main.c`, `sim/rvfi_coverif/rv32_iss.{c,h}`, `tb/uvm/core/dpi_iss.c` + 5 tests `bpu_irq_vectored`, `bpu_irq_timer_mtime`, `bpu_irq_ipic`, `bpu_irq_wfi`, `bpu_irq_reset_pending`; `run_cov.sh` specials `bpu_irq_reset_pending_mid` (700) / `_late` (`LATE_RESET_AT_END`) + `PLAIN_ALSO`; `run_xsim_codecov.sh` list synced). Full 83/101 set: L2 83/83, ISA 56/56, imem/dmem 498/498 (6×83), core 101/101 → 709/962, X 90/90. Historical `171a073`: 69/87 → 69/69, 414/414, core 87/87, X 76/76. **Documented limitations:** NMI is absent in SCR1 — architectural non-feature, not claimed; debug entry/exit with pending IRQ is unreachable in the TB (no JTAG/DM driver, `tck=0`) — limitation; store→IRQ at `MIE=1` is microarchitecturally timing-dependent (`exu2csr_take_irq = csr2exu_irq & ~exu_busy`), new tests use deterministic `MIE=0` → `csrsi`. **C31/OI-03 follow-up: Integrated/Verified with documented limitations; owner acceptance of the limitations remains (M3 PARTIAL).** Historical validation of the original C31 integration on C31-baseline 58/72 (2026-12-20) below:

**Historical (C31-baseline, 2026-12-20): Status Integrated / Closed (P2).** `proposals/c31.patch` (7 файлов: ISS IRQ `rv32_iss.[ch]`,
`iss_main.c`, `dpi_iss.c` + `bpu_irq_soft/ext/timer.S`; sha256 `3117082f…`) применён в дереве
`6382ef0` (from `89154fe`; RTL `scr1/src/**` не изменён). `proposals/C31.md`
и `proposals/c31.patch` оставлены как historical proposal artifact; фактическая валидация —
`C31INT_REPORT.md` и `/tmp/c31int_*`. OI-03 закрыт; BPU-T-C31 Implemented; A-03 update — SIM/IPIC
IRQ generation в baseline.

- **ISS IRQ:** `irq_pending` + `rv32_set_irq()`, `mip` read, **тихий** вход в IRQ в `rv32_step`
  (без RVFI trap-записи; следующая запись — первая инструкция обработчика), приоритет
  ext(11)>soft(3)>timer(7), `mepc=pc&~1`, `mcause=0x80000000|code`, `mtval=0`, `MPIE=MIE`,
  `MIE=0`, direct/vectored `mtvec`; `mret` проверен. `iss_main.c`/`dpi_iss.c` отслеживают SIM
  soft/ext (`0xF0000200`/`0xF0000100`) и timer `mtimecmp` (`0x00490010/14`, `MTIP =
  mtimecmp==0`), не пишут SIM/timer в RAM (в `dpi_iss.c` исправлена порча `mem[0x200]`), в core
  UVM включён `full_traps`; начальный pending = timer.
- **Находки/оговорки:** (1) baseline `SCR1_CFG_RV32IMC_MAX` определяет `SCR1_IPIC_EN`, поэтому
  `sw 1,0xF0000100` не поднимает MEIP без разрешения линии 0 через IPIC CSR (`0xBF6/0xBF7`);
  ISS получил минимальную IPIC-модель (line0/level), ext-тест программирует линию 0. (2) Тайминг
  store→IRQ при `MIE=1` микрoархитектурно зависим (обычно следующая инструкция успевает retire,
  но при `imem=7FFFFFFF, dmem=00000000` DUT берёт IRQ до неё); тесты поднимают pending при
  `MIE=0` и включают MIE через `csrsi` перед taken-branch циклом → граница IRQ детерминирована
  (`mepc`=голова цикла) во всех wait-паттернах. (3) ext-тест включает фазу приоритета ext>soft.
  (4) `mtime` не моделируется (только `MTIP` по `mtimecmp==0`); vectored `mtvec` поддержан в ISS,
  тестами не проверен; NMI/debug/WFI/late-reset с pending IRQ не проверялись.
- **Тесты:** RVI-only, handler на `mtvec` (direct, 64B), проверки `mcause/mepc/mip/mstatus`,
  счётчики, очистка линий, `mret`, self-check `a0==0`; предиктор активен до/во время/после IRQ
  (BTB/BHT, RAS call/ret, indirect jump); L2: soft 279 / ext 370 / timer 245 instr; core:
  soft 280 instr/375 cyc/6 mispred, ext 371/522/7, timer 246/319/4; X4: cycles 375/522/319,
  xchecks 3614/4973/3070, xfail=0.
- **Full re-baseline на интегрированной baseline (58 тестов / 72 прогона):** L2 **58/58**
  (full-trap + memory, 0 mismatches), ISA **56/56**, **dmem 348/348** (6×58), **imem 345/348**
  (6×58; `bpu_irq_*` проходят все 6 паттернов; D-01 `bpu_overlap_rvi` FAIL 3/6 остаётся),
  core UVM **72/72 PASS** (`tests.list` = 72 = 54 обычных [51 plain + 3 isa-base] + 18
  специальных; **63 уникальных hex** = 57 BPU non-stress + 6 benchmark; 0 mismatches/UVM_ERROR/
  SVA; `bpu_irq_*` PASS) → **707/962 = 73.49%**, xcrg Score **85.8847**, per-CG как baseline
  (CG-01 63/68, CG-02 77/92, CG-04 66/74, CG-06 96/122, CG-08 36/39, CG-09 12/34 default-run,
  CG-10 41/136, CG-12 13/13), **138 proposed waivers / 117 remaining**, adjusted
  **707/824 = 85.80%**, **+0 бинов**; X-sweep **64/64** (+L1 130/0, xfail=0, SVA 0; 117 007
  instr, 145 099 cycles, 1 437 492 X-checks, 145 251 inj cycles); config matrix **52/52**
  (`failures=0`, `micro_bad=0`, `repeat_match=yes`, 208 s; CFG-01/02/09/12 **58/58**,
  CFG-13 **28/28** = 25+3 IRQ, 30 excluded, CFG-15 6/6×37); CG-09 **13/13**, merged **31/34**;
  code coverage **114/114** L2 (58 BPU + 56 ISA): BPU 95.35/95.12/92.45/**49.70**; IFU
  94.57/93.79/90.35/74.71; EXU 91.21/88.00/**81.91**/**76.81**; scope
  93.36/91.96/**87.00**/**64.78**; RTL totals line 63.24% (1082/1711), branch 56.53%
  (1112/1967), expr 67.36% (1717/2549), toggle 53.41% (17964/33636); IRQ tests added +23 RTL
  line / +28 branch / +25 expr / +283 toggle. Formal/M5 не перезапускались — **не затронуто
  (RTL identical)**; M5 fixed-RTL числа (`INTEGRATED.md`/`performance.md` §4a) не меняются.
  На combined fixed RTL (D-01+D-02) L2 3/3 PASS был проверен ранее (lead, `/tmp/int_l2`,
  `c715c9a`); core/X на combined с C31 не перезапускались.
- **Не проверено / опционально:** full package на C31-baseline **проверен**: default `integrated_c31.patch` → **62 теста / 77 прогонов, L2 62/62, imem 372/372, dmem 372/372, X 69/69, CFG-13 30/30, codecov 118/118, coverage 707/962**; опционально `-a` (`wl_stress`) → **78/78 PASS, 68 hex, 710/962 = 73.80%, Score 86.0599, CG-10 44/136, remaining 114, adjusted 86.17%** (`/tmp/int2_cov_a.log`, `INTEGRATED_C31.md` addendum); **off-union CG-10 не перезапускался** (исторические 59/136). C31-baseline без пакета: 72 прогона (default 41/136); `-a` на baseline не перезапускался (ожидаемо 73 → 44/136); off-union 59/136 = `-a` 73 on + 8 off, off-only 25/136, default 72 on + 8 off = 57/136 — исторические. Минимальный 56/71 (combined+recovery без SMC) и pre-C31 full 59/74 — historical; combined 55/58-set числа — historical относительно 55 baseline.

#### B10/TP-063/F-026 — trace capture + L1 replay (Integrated/Verified; clean regression 2026-12-25)

**Актуальный статус (2026-12-25, `71a681a`; historical `f9eeb05`/`171a073`):** **Integrated / Verified (P2)**; L1 **9/9**
(8 существующих + `bp_trace_replay`); replay `bpu_callret_kinds`: 622 цикла, outputs
**5927/0**, scoreboard **8068/0**, tables **1348 entries / 2604+2604 / 0**; capture PASS;
negative control `+BP_TRACE_MUTATE=output` **FAIL rc=1 (`out_err=1`)**; carried in `71a681a`: core **101/101** →
709/962/86.1011/136/117/85.84% (**unchanged**, 0 closed/0 new bins), X **90/90** (+L1 130/0);
historical `f9eeb05`: core **77/77** → 707/962/85.8847/138/117/85.80% (+0 бинов), X **69/69**;
`171a073`: core **87/87** → 709/962, X **76/76**. Cold pipeline/X-санитизация
ограничения — как описано ниже. **TP-071/F-026 profile counters — out-of-scope** (owner
2026-12-21); **RM-02 (`bpsim`) dropped — final**; **TP-064 Implemented/Verified** (RM-01
mutation controls). Логи: `/tmp/int4_logs/x4.log` (X 90/90), `/tmp/int4_logs/cov.log` (core 101/101),
`/tmp/int4_logs/l2_full.log`; historical `/tmp/int3_logs/*`, `/tmp/fixint_logs/{replay_callret,capture_callret,replay_neg_output,
cov77,x4}.log`. Ниже — история интеграции на C31-baseline 58/72 (2026-12-20):


`proposals/b10.patch` (5 файлов: core `tb_top.sv` capture, new `bp_trace_pkg.sv`, `tb_bp_top`
import, `run.sh`, `b10_mutate_trace.py`; +968/−1; sha256 `77c06363…`; `git apply --check` OK на
`137e89a`), `proposals/B10.md`; **применён в baseline commit `8544964` (`proposals/B10INT.md`; validation worktree
`/home/toast/pvo_b10int` at `53720a1` historical)**; `b10.patch` — historical proposal
artifact. **RTL `scr1/src/**` не изменён** (`git diff -- scr1/src` пуст); main baseline/тесты не
изменены. **Capture:**
opt-in `+BP_TRACE=<file>` под `TB_BP_CORE_SVA_FULL` (full all-on CFG-01) пишет pre-edge
update-входы/`rst_n` и post-edge query-входы/выходы leaf-портов `PIFU.i_bht/i_btb/i_ibtb/i_ras/
i_bpred` на каждом posedge + финальный дамп таблиц (BHT 1024, BTB 256, IBTB 64, RAS 4); trace v1
token-oriented (32-бит бинарные токены, 4-state X/Z бит-точно; 3 `#`-строки заголовка, `C`/`T`/`E`;
~1,7 КБ/цикл); без `+BP_TRACE` поведение/покрытие/такты идентичны baseline. **L1
`bp_trace_replay`** (`+BP_TRACE=<file>`): парсит trace, подаёт входы через существующий L1
env (`bp_cycle` → leaf DUT + RM-01 scoreboard) и сравнивает (a) 17 выходных полей/цикл с core DUT
(4-state `!==`), (b) DUT vs RM-01 (штатный scoreboard, каждый цикл + финальные таблицы), (c)
финальные таблицы L1 DUT и RM-01 с core dump; `PASS` только при `aligned=1` и нулевых ошибках
всех каналов; **negative control** `+BP_TRACE_MUTATE=output|table_bht|table_btb|table_ibtb|
table_ras` (или внешний `b10_mutate_trace.py`) даёт FAIL rc=1 с mismatch. **Результаты:**
core capture PASS на 6 программах (`bpu_callret_kinds` 622 цикла/1 033 408 B, valid BHT/BTB/
IBTB/RAS 7/27/35/0, BHT upd 9, BTB upd 28, IBTB upd 63, RAS push 35/pop 29, BTFN taken 34;
`bpu_ras` 195, `bpu_ibtb` 188, `bpu_wrong_path_ras` 92, `bpu_trap`, `bpu_print`); replay PASS:
callret outputs **5927 checks/0 mism**, inputs 16172 matched fields, scoreboard **8068/0**, tables
**1348 entries/2604+2604 checks/0**; ras 1837/0, 4192/0, 2446+2446/0; ibtb 1782/0, 4153/0,
2420+2420/0; wrong_path_ras 828/0, 3209/0, 2409+2409/0; negative controls все rc=1/FAIL
(`output` out_err=1; `table_*` tab_err=1 и rm_tab_err=1; внешняя мутация output/table_btb — rc=1).
**Регрессия:** L1 8/8 PASS (`bp_smoke`, directed loop/pattern/callret/alias/reset, random SEED=1
CYCLES=400, stress SEED=7 CYCLES=1000, 0 SVA); core 6/6 без trace (`bpu_callret_kinds`,
`bpu_safe`, `bpu_trap`, `bpu_fencei`, `bpu_overlap_rvi`, `bpu_irq_soft`, covered_bins/cycles/
instret идентичны baseline-логам); trace-on vs trace-off (`bpu_callret_kinds`, `bpu_trap`) —
идентичные покрытие/такты/инструкции. **Ограничения:** full all-on CFG-01 only; X-входы
канонизируются в 0 (только `vd=0`/невалидный индекс/reset), core-X-выходы маскируются (не
X-robustness; покрыто C29/x4); mid/late-reset с `+BP_TRACE` не комбинировались; проверяются
leaf-блоки/таблицы (не IFU control path/архитектурный поток); trace v1 plain text, длинные
stress-программы дают большие файлы; trace-файлы в патч не включены (fixture/скрипт —
рекомендация для интеграции); L1 +1 тест, core 58/72 не меняется, ожидается **+0 бинов**.
**Интеграция и валидация (Integrated / Verified):** `b10.patch` применён в baseline (commit `8544964`; validation worktree
`/home/toast/pvo_b10int` at `53720a1` historical; `proposals/B10INT.md`); RTL `scr1/src/**` не изменён. **Baseline 58/72:** L1 8/8 + replay =
**9/9 PASS** (`bp_trace_replay` PASS на 3 новых трассах, побитно идентичных B10: callret
622 цикла / 5927 outputs / 8068 scoreboard / 2604+2604 tables; `bpu_trap` 160/1440/3822/2410+2410;
`bpu_print` 95/855/3205/2394+2394; negative controls `+BP_TRACE_MUTATE`/`b10_mutate_trace.py`
FAIL rc=1); core coverage **72/72 PASS → 707/962 = 73.49%, 85.8847, 138/117, adjusted 85.80%,
+0 бинов** (`cov_summary` идентичен baseline; trace-off логи совпадают с baseline; 0
UVM/SVA/mismatches); X-sweep **64/64** (+L1 130/0; 1 437 492 X-check, 145 099 cycles, 117 007
instr, xfail=0; capture-блок компилируется с X4-хуком); representative L2 `bpu_callret_kinds`
PASS; L2/ISA/dmem/imem/CFG/CG-09/codecov не перезапускались (RTL/L2 identical). **Full
integrated package (`integrated_c31.patch`) на B10-baseline:** `git apply --check` **OK**
(конфликтов нет); в отдельной копии `/tmp/b10int_pkg` (`53720a1` + `b10.patch` +
`integrated_c31.patch`) собраны 62 теста; **L2 62/62 PASS**; core **77/77 PASS → 707/962,
85.8847, 138/117, 85.80%, +0 бинов** (fixed-RTL `lfsr` 51599, `mix` 26050); X-sweep **69/69**
(+L1 130/0; 1 390 839 X-check, xfail=0); L1 capture/replay на combined RTL **5/5 PASS**
(callret/trap/print/safe/wrong_path_ras; tie-off `btb_flush_i=0` не мешает; `fence.i` flush в
trace v1 не наблюдается). **TP-064 implemented/verified (RM-01 mutation controls); RM-02 offline
(`bpsim`) dropped by user — scope note; TP-071/F-026 profile counters — out-of-scope (owner 2026-12-21); D-01/OI-11 и D-02/OI-13 — fixed/closed (verified) (фиксы применены; этот historical-абзац описывает pre-fix proposal state); C31/OI-03 закрыт P2, owner follow-up open. `B10.md`, `proposals/B10INT.md`.

### 5.2 Исследованные и отклонённые находки (triage)

| Находка | Классификация / доказательство |
|---|---|
| IFU formal depth-8 `q_ocpd_h=15` (до A-env-7) | **Artifact/out-of-contract:** несогласованное обучение EXU↔IMEM (PC `0x74`→target `0x40004` при фактической цели `0x68E`; обучение для невыбранного PC `0x40004`). После A-env-7 depth 8/9/10 PASS; в ядре `btb_upd_target = jb_new_pc` той же инструкции; дефект target baseline не подтверждён ([`formal/REPORT.md`](formal/REPORT.md) §5) |
| IFU depth-7 в custom config `ifu_head_pc=0xb02b6` | **Excluded F18/OI-02** (`SCR1_NO_DEC_STAGE`, bypass `SCR1_BYPASS_RVI_RDATA_QUEUE` + straddle squash +3 → `q_rptr=3 > q_wptr=2`); не target baseline; formal-проверка F18 не завершена |
| RAS formal `P_DEPTH=2` FAIL | **Артефакт Yosys 0.71:** unit-scope `SCR1_RAS_DEPTH=4` затеняет параметр модуля; DUT элаборировался на 4 записи. Исправлено только в копии include (`ras_inc`); после `P_DEPTH=2/4/8` PROVEN unbounded, covers 10/10; независимая iverilog-проверка неизменённого RTL при depth 2 подтверждает LIFO/overflow/underflow ([`formal/REPORT.md`](formal/REPORT.md) §6) |
| CFG-12 queue 2, `p05_lfsr` +14.61% vs CFG-02 | **Queue-depth эффект, не BPU-регрессия:** против CFG-Q2OFF все 7 workload'ов быстрее (all agg −16.38%); mispred тот же, растёт `fe_bubble`; [`config_matrix.md`](config_matrix.md) §3.5; waiver/decision pending |
| A-016 steer misfetch не покрывался | **Закрыто directed:** `bpu_misfetch`, `BPU-A-016 hits=1`; механизм — halfword/BHT-index bit1 mismatch, не BHT-алиас; [`assertions.md`](../tb/uvm/bp/docs/assertions.md) |
| Нечётный PC `0x3` / `stop_fetch` без барьера | **Out-of-contract входы:** A-env-5 (PC bit0=0), A-env-6 (контракт stop_fetch/IDU); [`formal/REPORT.md`](formal/REPORT.md) §5 |
| COVTOG random-ack `bpu_data_toggle` FAIL (`DMEM_PATTERN=00000000`) | **TB bug, не RTL/ISS/тест:** pipelined SIM_IRQ read в DATA-ветке `scr1_memory_tb_ahb.sv` уходил в IDLE → мастер сэмплировал `HRESP=ERROR` → load access fault `mcause=5` (`lw t1,0(t0)`, `t0=0xF0000100`; dut=1075 ref=1043, 11 MEM mismatch); **fixed TB-only** (preload `dmem_hrdata_l`, остаться в DATA); RTL/ISS не менялись; 10/10 isolated (`/tmp/int4_l2fix`) + clean 498/498 sweeps (`/tmp/int4_l2b`) — [`proposals/INT4.md`](proposals/INT4.md) §1.6/§9.1 |
| `/tmp/int4_l2` workdir race (17/20 FAIL, 6×6) | **Artifact/workdir race, не RTL/ISS:** ручные прогоны параллельно с перезапуском в общем workdir; отброшены; канон — чистый последовательный `/tmp/int4_l2b`: L2 83/83, sweeps 498/498, ISA 56/56 — [`proposals/INT4.md`](proposals/INT4.md) §9.1 |
| CFG-13: 2 новых RVC-зависимых теста (`bpu_imem_err`, `bpu_mret_toggle`) | **Configuration scope:** исключены из RVC-free CFG-13 (44/44); в CFG-01/02/09/12 проходят 83/83 — [`proposals/INT4.md`](proposals/INT4.md) §1.5 |
| IFU `q_full` (`imem_pnd_txns_cnt==7`) / `discard_cnt[2:1]` | **Structural:** router serializes IFU→AHB (`sel_req_ack` only in ADDR or DATA+RDY_OK) ⇒ pending count `pnd∈{0,1}`; `q_full` (`==7`) always 0; `discard_cnt∈{0,1}` (bits 1–2 never set). Toggle confirms bits 1–2 never toggle (COV2 §2.4) |
| IFU expr 1243 / 1301 | **Structural (mutually exclusive predicates):** 1243 `ibtb_rd_link` = `(rd==1)|(rd==5)` vs `rd!=1 && rd!=5` ≡ false; 1301 `ras_rd_link` and `rvc_jr_link` are the same predicate on the same field ≡ false (COV2 §5.1–5.2) |
| IFU expr 1053 (`btb_is_cond_fetch && !btb_bht_valid_fetch`) | **Warm-reset-only in current flow:** reachable only after mid-run reset (stale `is_cond_q=1`, BHT valid cleared); L2 coverage TB has no mid-run reset (`+MID_RESET_AT_CYCLE` only in UVM `tb_top.sv`); functionally masked (`btb_hit_fetch` gated by valid_q) — not closed; TP_TB warm reset would be needed (COV2 §5.3) |
| BINS2 N-1 CG-04 `rvc×p1×rviun_straddle`, N-2 CG-06 `steer_misfetch×halfword` | **Structurally unreachable under the contract** (SMC only with `fence.i`, D-02 fix A): N-1 — direct contradiction between BTB entry (RVI-high ⇒ `w0[17:16]==11`) and `fetch_decode` RVC-high (needs `w0[17:16]!=11`); N-2 — halfword target only for RVC-low/RVI-high, BHT index matches, valid-BHT MSB 1→0 without mispredict impossible (BFS + 1-cycle consume→retire). SMC **without** `fence.i` (outside contract) removes the barrier — diagnostics `bpu_smc_rvc_p1_nofence` hit=2, `bpu_smc_misfetch_half` hit=1 (with `fence.i` hit=0), L2/core PASS; only in `proposals/bins2_diag/` (NOT baseline); N-2 rationale corrected (in-contract true, out-of-contract incomplete); recommend reclassify remaining→waiver — [`proposals/BINS2.md`](proposals/BINS2.md) |

### 5.3 Waivers и remaining

- **136 proposed waivers** — **не одобрены**; полный список/обоснования — [`bp_coverage.md`](../tb/uvm/bp/docs/tb/bp_coverage.md), [`proposals/WAIVERS_REVIEW.md`](proposals/WAIVERS_REVIEW.md)/[`WAIVERS_LIST.md`](proposals/WAIVERS_LIST.md)/[`REMAINING_117.md`](proposals/REMAINING_117.md); approval — verification lead + design owner. **Изменение vs `f9eeb05` (138):** W-35 (`cg_ibtb: other×hit`) и W-37 (`hit×btb_wins`) **покрыты** тестом T-1 `bpu_smc_ibtb_other` (hit=1) и удалены как покрытые — **138 → 136 proposed**; все остальные 136 имеют hit=0 и не затронуты (проверено сравнением uncovered-таблиц, [`INT3.md`](proposals/INT3.md) §4.1). **COVLINE+COVTOG (14 тестов), COV2 и BINS2 не изменили functional coverage: 0 closed / 0 new bins; 136/117, uncovered 253 и per-CG uncovered rows идентичны 87-прогону `171a073`** ([`INT4.md`](proposals/INT4.md) §3.1–3.2; [`BINS2.md`](proposals/BINS2.md) §3). **Owner 2026-12-21: отдельный пересмотренный/минимизированный список**; review 2026-12-25 (118 keep / 11 reclassify / 9 drop→test; рекомендовано 129/131) **не утверждён**; T-1 интегрирован → пересчёт review требуется. **BINS2 (`0b76537`): N-1 и N-2 структурно недостижимы при контракте — рекомендация reclassify remaining→waiver (не утверждено; при approval N-1+N-2: proposed 138, remaining 115, adjusted 709/824 = 86.04%; с N-3: 139/114/86.15%); диагностики SMC-без-`fence.i` — только в `proposals/bins2_diag/`, не baseline-тесты.**
- **117 remaining** (`0b76537`; CG-04 1, 06 1, 08 1, 09 19, 10 95; CG-01/02/03/05/07/11/12/13 — 0). **3 remaining-кандидата в waiver (не proposed):** N-1 CG-04 `rvc×p1×rviun_straddle` (hit=0), N-2 CG-06 `steer_misfetch×halfword` (hit=0), N-3 CG-08 `imem×yes` (hit=0; structurally unreachable — **T-4**). **BINS2 (`0b76537`; [`BINS2.md`](proposals/BINS2.md)): N-1 и N-2 структурно недостижимы при действующем контракте** (SMC только с `fence.i`, D-02 fix A): N-1 — прямое противоречие BTB-записи (RVI-high ⇒ `w0[17:16]==11`) и `fetch_decode` RVC-high (требует `w0[17:16]!=11`); N-2 — halfword-цель только для RVC-low/RVI-high, BHT-индекс совпадает, valid-BHT MSB 1→0 без mispredict невозможен (BFS + 1-цикл consume→retire). **SMC без `fence.i` (вне контракта)** снимает барьер: диагностики `bpu_smc_rvc_p1_nofence` hit=2, `bpu_smc_misfetch_half` hit=1 (L2/core PASS; с `fence.i` hit=0) — только в `proposals/bins2_diag/`, **НЕ baseline**; прежний rationale N-2 «SMC не снимает барьер» **неполон** (верен in-contract, не out-of-contract). **Рекомендация: reclassify N-1/N-2 remaining→waiver.** **If N-1+N-2 approved:** proposed **136→138**, remaining **117→115**, covered **709/962 без изменений**, adjusted **709/824 = 86.04%**; **with N-3:** **139/114/86.15%** (not approved). **If only N-3 approved:** 137 proposed / 116 remaining / adjusted 709/825 = 85.94% (not approved). **W-33** (`cg_reset_init: early×trained`) — **keep** with corrected rationale: T-3 `bpu_ras_early_trained` integrated but bin unreachable due to model reset-hook ordering (N≤10 → `early×clean`, N≥11 → `mid×trained`; harness/model-edge timing, not crt0). **T-2** CG-07 `x_bht_n_btb_n` (6 bins): config-scoped plan (BHT16/BTB256 build + directed alias test + merge), not implemented; remains proposed waiver. **CG-09** config-matrix merged 31/34 (3 structural cross W-30 proposed, not approved; default-run 12/34). **CG-10** 41/136 default 101-run (95 remaining = 24 CoreMark/Embench out-of-scope + 2 structural + 51 per-workload cross + stress/off; off-union 59/136 historical); `-a`-equivalent 44/136 → 712/962, remaining 114, adjusted 86.20%, Score 86.2763.
- **Code coverage:** versioned waiver/exclusion file absent/not approved; **COV2 (`6e5aba7`): Verilator 143/143 L2** = 139 default (83 BPU + 56 ISA) + 4 wait-state runs (`COV_WAIT=1`; 5.055, provisional; fixed RTL; RTL/TB/tests unchanged): RTL **69.51/62.80/71.31/62.55**; BPU 95.45/95.24/92.86/**85.54**, IFU **96.74/97.24/96.49/80.91**, EXU 98.90/98.00/91.23/**83.04**, scope **97.36/97.21/94.00/83.56** (221/227, 279/287, 642/683, 8542/10222); `uncovered` sha `41e33a26…`, toggle sha `19a06684…`; closed IFU line 450, branch 450 `else`, 7 expr (393,450,656,657,748,769[0],776), 4 toggle (plus earlier COVLINE/COVTOG IFU/EXU error/trap/TDU/WFI line/branch/expr and BPU/IFU/EXU toggle); **§5.3 targets NOT met AND proven unreachable in current scope** — line ≥99 impossible (M-mode max 221/227=97.36%, debug max 98.68%; 3 structural), branch ≥98 only with all 4 debug points (M-mode 97.21%, debug max 98.60%; 4 structural), expr ≥95 unreachable in M-mode (M-mode max 643/683=94.14%, debug+warm reset 97.07%; 20 structural), toggle ≥90 impossible (M-mode max 84.14%, debug 85.63%; ~1469 structural), FSM 100% not measured (no tool; deferred); structural `q_full`/`discard_cnt[1:2]` (`pnd∈{0,1}`), expr 1243/1301, 1053 warm-reset-only; **owner decision on §5.3 target/waiver/exclusions needed**; candidates/exclusions in [`code_coverage.md`](code_coverage.md) §5–6 not approved. **xsim 2023.2 `--cc_type sbct`: 101/101 PASS, rc=0, 890 s; SCOPE 96.87/96.90/96.00/32.16%** (309/319, 250/258, 72/75, 17202/53488; fileavg 50.42; BPU 92.86/94.74/100/30.17; IFU 96.50/96.72/100/49.68; EXU 99.17/97.96/78.57/63.05; RTL 75.04/63.64/56.23/34.61; ALL 81.44/66.41/66.88/27.94); **not rerun for COV_WAIT**; FSM/MC-DC not measured (tool later, deferred, not waiver); **coverage-closing tests частично выполнены** (COVLINE/COVTOG + COV2; remaining debug/HDU, structural `q_full`/`discard_cnt`/1243/1301/1053, toggle structural/open). Historical: `71a681a` 139/139 (scope 96.92/96.86/92.97/83.53 — **pre-COV2**).
- **TB-only fix (COVTOG):** `scr1_memory_tb_ahb.sv` — pipelined SIM_IRQ read в DATA-ветке под random ack; fixed TB-only; RTL/ISS unchanged; 10/10 isolated + 498/498 sweeps; [`INT4.md`](proposals/INT4.md) §1.6. Не RTL-дефект и не functional bin.
- **CFG-12** queue-2 performance limitation — waiver candidate, not approved.
- **A-05/OI-09** (RAS flush) — accepted limitation (`ras_flush=0`); check 2026-12-25: no architectural error, stale RAS corrected by EXU; directed test `bpu_ras_fencei` proposal; optional blanket flush not adopted.
- **F18/A-02/OI-02** — recorded, configuration excluded; **TP-071/F-026 profile counters, P06/P07/P09** — out-of-scope; **RM-02 `bpsim`** dropped (final).

#### Interim xsim code coverage (2026-12-25, baseline `71a681a`; unchanged at `0b76537`; historical `171a073`)

`scr1/sim/run_xsim_codecov.sh` + `xsim_codecov_report.py`; durable [`proposals/XSIM_COV.md`](proposals/XSIM_COV.md), [`proposals/INT4.md`](proposals/INT4.md) §5. Vivado xsim 2023.2 `--cc_type sbct`: **101/101 PASS, rc=0, 890 s** (`/tmp/int4_xsim_cc/work101`; default 83/101 set; `-a` not re-run for xsim; **not rerun for COV_WAIT** — only `run_codecov.sh` changed; numbers unchanged); xsim SCOPE (statement/branch/condition/toggle bits) = **96.87 / 96.90 / 96.00 / 32.16%** (309/319, 250/258, 72/75, 17202/53488; fileavg 50.42; BPU 92.86/94.74/100/30.17; IFU 96.50/96.72/100/49.68; EXU 99.17/97.96/78.57/63.05; RTL 75.04/63.64/56.23/34.61; ALL 81.44/66.41/66.88/27.94). Historical `171a073`: 87/87 (701 s; SCOPE 94.36/91.86/94.67/6.99%; 77/77 earlier SCOPE 94.36/91.86/93.33/6.35%). Definitions differ from Verilator (toggle includes array bits; condition is outcome coverage, not MC/DC; `scr1_pipe_ras.sv` conditions not instrumented by xsim) — numbers kept separate. **§5.3 targets not met**; **FSM/MC-DC not measured**; remaining debug/HDU, structural `q_full`/`discard_cnt`/1243/1301/1053, toggle structural/open; coverage-closing tests partially done (COVLINE/COVTOG + COV2); Verilator **143/143** remains separate provisional. Waiver review — [`proposals/WAIVERS_REVIEW.md`](proposals/WAIVERS_REVIEW.md) (not approved; T-1/T-3 integrated, T-4 structurally unreachable — N-3 candidate; T-2 plan; functional unchanged by COVLINE+COVTOG/COV2/BINS2).

### 5.4 Known limitations и открытые пункты

| Область | Ограничение / открытый пункт | Влияние |
|---|---|---|
| RAS | No flush/restore on EXU redirect (`ras_flush=0`), wrong-path push/pop not rolled back (A-05/OI-09); **check 2026-12-25 (`proposals/RAS_CHECK.md`): no architectural error; stale RAS prediction corrected by EXU (`ras_hit`, `ras_miss=2`); RTL unchanged; directed test `bpu_ras_fencei` proposal** | Architectural correctness confirmed; flush/restore — future release; check closed (no RTL change) |
| 4-state X | C29/CFG-14 closed at 4-state simulation level (`run_x4.sh` on `71a681a`: L1 **130/0** + core **90/90**, 74 plain + 16 special, 5 new trap/error specials with `SB_FULL_TRAPS`/env, `xfail=0`, SVA0, injection active; historical `171a073` 76/76); formal 4-state (FV-012) open — **tool blocker** (only 2-state Yosys+z3) | X-robustness not formally proven; M4 open |
| Formal | Re-run 2026-12-25 (и повторно в `INT4` на `71a681a`, без изменений): leaf **59 covers**, mut **4/4**; EXU d4/d5 covers **32/32**, mut **7/7**; IFU d8 covers **17/17** depth 10, mut **2/2**; PASSED bounded/small-config (2-state). **FORMAL4:** default-size bounded PASS (BHT1024/BTB256/IBTB64 d3; EXU d4; IFU d1–d6; RAS4 unbounded); fix A formally proven (leaf flush unbounded 15/15 covers, 2/2 mut; EXU/IFU d6 + negative controls CAUGHT); variant B shadow-monitor BMC d4/d5 covers 38/38 — proposal only, RTL unchanged. Open: default-size unbounded (except RAS4), FV-016 corrupt/non-SMC limitation, FV-014 unbounded/GSHARE, FV-009 composition, 4-state, assumptions A-env/A-exu approval | **Owner requires stronger; M4 OPEN** |
| Functional / code coverage | **709/962 (73.70%)** unchanged, 101 runs (71 plain + 30 special; 83 tests), Score 86.1011, **136 proposed/117 remaining**, adjusted 85.84% (0 closed/0 new bins); `-a`-equivalent 712/962 (74.01%), 86.2763, CG-10 44/136, remaining 114, adjusted 86.20%; CG-09 matrix merged 31/34 (3 structural proposed; default-run 12/34); CG-10 41/136 default (101-run); **W-35/W-37 covered/removed (CG-13 37/38); W-33 keep corrected; N-1/N-2 waiver candidates (BINS2; not approved; if N-1+N-2 approved: 138/115, adjusted 709/824=86.04%; +N-3: 139/114/86.15%); N-3 candidate; T-2 plan**; **COV2: Verilator codecov 143/143** (139 default + 4 wait-state; 83 BPU + 56 ISA; provisional): RTL **69.51/62.80/71.31/62.55**; BPU toggle **85.54%**, IFU **96.74/97.24/96.49/80.91**, EXU 83.04%, scope **97.36/97.21/94.00/83.56**; closed IFU line 450/branch 450/7 expr/4 toggle (+ earlier COVLINE/COVTOG); remaining 6 line / 8 branch / 41 expr / 1680 toggle: debug/HDU-only (152 toggle), structural `q_full`/`discard_cnt`/1243/1301 (`pnd∈{0,1}`), 1053 warm-reset-only, WFI-open 683, toggle structural/open; **§5.3 targets not met AND proven unreachable in current scope** (line ≥99 / toggle ≥90 impossible in principle; branch ≥98 / expr ≥95 need debug/DM + TB warm reset; FSM 100% not measured; **owner decision on target/waiver/exclusions needed**); xsim **101/101**: SCOPE 96.87/96.90/96.00/32.16% (not rerun for COV_WAIT); FSM/MC-DC deferred; coverage-closing tests частично выполнены; exclusions/waivers not approved | Scenario/structural completeness not confirmed; M2/M6 not closed; §5.3 target decision required |
| I-side wait-state / A-028 / A-035 / A-037 | D-01 fixed: L2 dmem **498/498** (6×83) + **imem 498/498** (6×83; `bpu_overlap_rvi` 6/6); **TB-only fix** `scr1_memory_tb_ahb.sv` (pipelined SIM_IRQ read; 10/10 isolated + 498/498 sweeps); A-028 `req_no_ack>0` 3 runs (384), fails=0 (87-log count historical); A-035 directed gap closed; **A-037** suppressed=1455/steer=32861, fails=0 in 87 logs (historical; 0 failures in 101 logs); 0 failures in 101 logs, L2 83/83, X 90/90 | Closed (D-01/D-02 fixed/verified); formal 4-state open |
| Trace replay / models / interrupts | **B10/TP-063/F-026 Integrated/Verified** (L1 9/9, replay 622 cycles: outputs 5927/0, scoreboard 8068/0, tables 1348/2604+2604/0; negative control FAIL rc=1; core 101/101/709-962, X 90/90); **TP-064 Implemented/Verified** (RM-01 mutation controls 9/9 caught; `proposals/MUT.md`); **RM-02 offline `bpsim` dropped — final**; **C31/OI-03 follow-up Integrated/Verified with documented limitations** (NMI absent non-feature; debug entry/exit with pending IRQ unreachable in TB; `MIE=1` store→IRQ timing-dependent → `MIE=0`→`csrsi`); **COVLINE/COVTOG integrated** (ISS/TB error-injection + TDU/trigger model; `+SB_FULL_TRAPS` default off); TP-071/F-026 out-of-scope | trace/replay/TP-064 closed; C31 functional closed with limitations — owner acceptance open; COVLINE/COVTOG closed with TB fix |
| Backend | **Unchanged** (RTL identical): **FPGA core-cluster measured 2026-12-25** (`proposals/BACKEND.md`: LUT 13824 vs 14060, FF 7738 vs 7756, WNS +2.578 vs +1.664 ns @30 MHz, power 0.126 vs 0.128 W vectorless; durable logs; raw utilization/power reports not preserved, regenerate ~20min); **ASIC synthesis/STA/area/power with target PDK not performed** (no PDK/OpenROAD/OpenSTA/power tools/SAIF) | M7 open: ASIC sign-off + final clean-tree regression/sign-off |
| Performance | Fixed-RTL unchanged: P01–P05 **−20.67%**, +stress **−24.60%** (`lfsr` 51598, `mix` 26049, `stress` 352611; CFG-01 cycles 696; aggregates 227980/580591); CFG-01 row identical; claims `bpd_docs/` not reproduced; P06/P07/P09 out-of-scope; CFG-12 queue2 waiver pending; `bpu_stress` needs `TEST_TIMEOUT_NS` in core UVM | M5 MET (in-scope); backend FPGA measured; ASIC open |
| Config / L2 / scope | CFG-14 executed (4-state, **90/90**, X monitor; 74 plain + 16 special; mid/late specials not in X4 default list); CFG-13 **44/44** (2 RVC-dependent new tests excluded); CFG-15 6 directed ×37; CG-09 matrix merged 31/34 (3 structural proposed; default-run 12/34); F18 excluded; L2 `FULL_TRAPS=0` legacy envelope; UVM core scoreboard legacy DPI-ISS; gshare (A-09), CoreMark/Embench (A-10), silicon — out of scope | Formal 4-state; no full ISA on every combination/size |

### 5.5 Найденные расхождения в документации (исправлены при интеграции M7)

1. **`verification_plan.md` §14, `OI-05`:** ранее «target IFU bounded depth 7; depth-8/FV-010/default
   sizes open» — устарело относительно [`formal/REPORT.md`](formal/REPORT.md). **Исправлено:**
   OI-05 обновлён (IFU depth 6..10 PASS, FV-010/EXU-side bounded d4/5, depth-8 — artifact;
   default sizes/4-state/FV-016/F-014 — open).
2. **`formal/RESULTS_extra.log`:** в блоке «Как повторить» оставалась старая
   строка `DEPTH=8 ... FAIL/counterexample (open triage)`; **исправлено:** секция Reproduce
   обновлена (DEPTH=8/9/10 PASS; исторический след оставлен в HISTORY выше).
3. **M2-метрика:** §12.1 «≥95%» без указания Score/бинов; по бинам adjusted ≥95% —
   CG-01/03/05/13, по Score — только CG-13; нужно решение lead/owner. **Зафиксировано как
   `OI-10`** в плане; факт M2 OPEN не зависит от выбора метрики.
4. **Appendix B:** ≈957 бинов против 962 в реализации (CG-02 +3, CG-03 +2); задокументировано
   в `bp_coverage.md`; в плане добавлена оговорка о 962 фактических бинах.
5. **`config_matrix.md`:** doc-only дополнение о prerequisite `run_perf.sh` для `run_cfg.sh`
   закоммичено вместе с M7; на числа не влияет.
6. **Статусы D-01/D-02 после фиксов (2026-12-22/25):** актуальные статусы отчёта/плана/
   чек-листа — **Fixed/Closed (verified)**; старые proposal-разделы помечены historical
   («не применён» — только pre-fix история); `performance.md` §4 переведён на fixed RTL,
   старые числа — §4a historical; добавлен [`proposals/FIXINT.md`](proposals/FIXINT.md).
   Owner-required items at the `f9eeb05` snapshot: C31 follow-up open (now **Integrated/Verified with documented limitations** in `171a073` — see item 7), RAS check done 2026-12-25, xsim flow done 2026-12-25, formal stronger (FORMAL4 progress, M4 still OPEN) / backend ASIC sign-off (FPGA measured 2026-12-25) / waivers approval/tests/FSM-MC-DC/final sign-off open; out-of-scope TP-071/P06/P07/P09; bpsim dropped; TP-064 closed — отражены в статусах.
7. **Baseline `171a073` (2026-12-25):** C31F + WTESTS integrated; docs updated to 69/87, 709/962/86.1011/136/117/85.84%, `-a` 712/962/86.2763/44/136/114/86.20%, xsim 87/87 (SCOPE 94.36/91.86/94.67/6.99%), CFG 52/52 (290 s), X 76/76, codecov 125/125; FORMAL4 (default-size bounded, fix A formal, variant B proposal; 4-state tool blocker); backend unchanged/ASIC open; `proposals/INT3.md`, `proposals/FORMAL4.md` added. Historical numbers (62/77, 707/962, 138/117, 85.80%, 77/77, 372/372, 69/69 X, 118/118) are retained only in explicitly historical sections.
8. **Baseline `0b76537` (2026-12-25; COV2 + BINS2 on top of `71a681a`):** docs updated to `0b76537`; RTL/TB/tests unchanged (== `71a681a`/`bpd@7781aa6`); **COV2** (`6e5aba7`): `run_codecov.sh` default 139 L2 + 4 wait-state runs = **143/143 PASS**; codecov RTL **69.51/62.80/71.31/62.55**; BPU 95.45/95.24/92.86/85.54; IFU **96.74/97.24/96.49/80.91**; EXU 98.90/98.00/91.23/83.04; scope **97.36/97.21/94.00/83.56**; sha `41e33a26…`/`19a06684…`; old `71a681a` **139/139** numbers (96.92/96.86/92.97/83.53) labeled **historical (pre-COV2)**; **§5.3 targets proven unreachable in current scope** (COV2 §4–§5 upper bounds: line 97.36%/debug max 98.68%; branch 97.21%/debug max 98.60%; expr 94.00%/M-mode max 94.14%/debug+warm reset 97.07%; toggle 83.56%/M-mode max 84.14%/debug 85.63%; FSM not measured) — **owner decision on target/waiver/exclusions needed**; xsim 101/101 (890 s) not rerun for COV_WAIT; **BINS2** (`0b76537`): N-1/N-2 structurally unreachable under contract; SMC-without-`fence.i` diagnostics only in `proposals/bins2_diag/` (not baseline); N-2 rationale corrected; **recommend reclassify N-1/N-2 remaining→waiver; if approved 138/115, adjusted 86.04%; +N-3 139/114/86.15%**; baseline 83/101, 709/962/86.1011/136/117/85.84% unchanged; `proposals/{COV2,BINS2}.md`, `cov2.patch`, `bins2.patch`, `bins2_diag/` added; M2 OPEN/M3 PARTIAL/M4 OPEN/M5 MET/M6 PARTIAL/M7 OPEN.
9. **Baseline `71a681a` (2026-12-25; historical):** COVLINE + COVTOG integrated (6+8 tests; 83 tests / 101 runs (71 plain + 30 special); ISS/TB error-injection + TDU/trigger model; `+SB_FULL_TRAPS` default off; CFG-13 excludes 2 RVC-dependent new tests); **TB-only fix** `scr1_memory_tb_ahb.sv` (pipelined SIM_IRQ read in DATA branch; 10/10 isolated, 498/498 sweeps; RTL/ISS unchanged); docs updated to 83/101, **709/962/86.1011/136/117/85.84% unchanged (0 closed/0 new bins)**, `-a` 712/962/86.2763/44/136/114/86.20%, L2 83/83, sweeps 498/498, X L1 130/0 + core 90/90, CFG 52/52 (83/83; CFG-13 44/44; 273 s), CG-09 31/34, codecov 139/139 (RTL 69.16/62.50/71.04/62.53; BPU 95.45/95.24/92.86/85.54; IFU 95.65/96.55/94.44/80.75; EXU 98.90/98.00/91.23/83.04; scope 96.92/96.86/92.97/83.53; §5.3 not met; sha `41c543c7…`/`b3340fca…`), xsim 101/101 (890 s; SCOPE 96.87/96.90/96.00/32.16%), formal re-run unchanged + FORMAL4, M5 unchanged (cycles 696; aggregates 227980/580591); backend unchanged/ASIC open; `proposals/{INT4,COVLINE,COVTOG}.md` added; historical `171a073` 69/87, `f9eeb05` 62/77 retained only in explicitly historical sections.


---

## 6. Traceability matrix

### 6.1 Features BPU-F-001..029

Статусы: `V` — проверено; `V*` — проверено с открытым coverage/formal-пробелом; `P` — partial;
`O` — open/not implemented. Детали тестов — [`verification_plan.md`](verification_plan.md) §4.2–4.3,
[`test_conditions.md`](../tb/uvm/bp/docs/test_conditions.md), [`isa_tests.md`](isa_tests.md).
Актуальные числа — baseline `0b76537` (RTL/TB/tests unchanged == `71a681a`; 83 BPU tests / 101 core runs; 709/962 unchanged; codecov 143/143; BINS2: N-1/N-2 structurally unreachable under contract — waiver candidates; X 90/90).

| Feature | Тесты / проверки | CG | SVA / FV | Статус |
|---|---|---|---|---|
| F-001/002 BTFN decode/target/static dir | B02/B03; C01–C12; harness; 56 ISA | 01/02/03 | A-015; FV-010 | V (FV-010 bounded) |
| F-003/004/005/006 BHT structure/warm/sat/valid/ports/training | B03, B05, B11, B12; C08; rand | 03/07 | A-005/006/007/008/012/023; FV-001/002/010 | V* (CG-03/04 rem — CG-04 1 = N-1 structurally unreachable under contract, waiver candidate; FV-010 bounded) |
| F-007/008/009/010 BTB structure/hit/steer/training | B05, B07; C09; `bpu_btb_alias`; harness; A-034..036; **A-037** | 01/04/07 | A-009/010/011/012/013/014/024/037; FV-003/004/005/007/014 | V* (CG-04 rem; FV bounded; D-01 fixed/verified) |
| F-011/012 head prediction / steer commit-misfetch | B02/B05/B08/B13; C01; `bpu_misfetch` (A-016 hits=1); `bpu_rvc_loop`; `bpu_steer_rvc_misfetch` | 02/04/13 | A-015/016/033; FV-007/010 | V* (CG-02/04 rem; FV-010 bounded) |
| F-013/014/015 RAS structure/nesting/wrong-path | B04, B08, B11; C06/C10/C12; `bpu_callret_kinds`; rand | 05/06 | A-019/020; FV-006 | V* (A-05/OI-09 + RAS check 2026-12-25 verified; CG-05 rem) |
| F-016/017/018 EXU resolve/mispredict/priority/recovery | B08/B11/B13; C07/C11/C12/C14–25; harness; `bpu_smc_btb*` | 03/03/03 | A-017/018/025/027/032; FV-008/010/016 | V* (D-02 fixed/verified; FV-016 corrupt/non-SMC limitation/owner decision; CG-06 rem 1 = N-2 structurally unreachable under contract, waiver candidate) |
| F-019 traps/exceptions | C26 56/56; C30; `bpu_trap*`, `bpu_fencei`; C31 `bpu_irq_soft/ext/timer`; C31F `bpu_irq_{vectored,timer_mtime,ipic,wfi,reset_pending}`; COVLINE `bpu_tdu_trigger`, `bpu_tdu_dtrigger`, `bpu_illegal_csr`, `bpu_wfi_halt`, `bpu_imem_err`, `bpu_dmem_err` | 12 | A-026; A-028 exception | V* (CG-12 closed 13/13; C31 follow-up integrated with limitations; TDU/error/WFI directed PASS L2 83/83; owner acceptance remains) |
| F-020/028/029 RVC/alignment; RVIUN; RVCLO | B06/B14/B15; C02–C05/C10; `bpu_straddle`/`rvclo`/`entered_high`/`rvclo_odd`; `bpu_straddle_pair`; COVTOG toggle tests | 01/02/04/08 | A-034/035/036; FV-003/014 | V* (A-035 закрыт; CG-04 1 = N-1 structurally unreachable under contract; CG-08 1 = N-3 (T-4); FV bounded) |
| F-021 IFU integration | B06/B08; C05; C27 dmem **498/498** + imem **498/498** (6×83; `bpu_overlap_rvi` 6/6); `run_x4.sh` L1 130/0 + core 90/90 | 08 | A-013/014/021/022; FV-011 | V* (CG-08 rem 1 = N-3 (T-4 structurally unreachable); FV bounded; **D-01 fixed/verified**; TB-only fix `scr1_memory_tb_ahb.sv`) |
| F-022 reset/init | B01/B09; C32; `bpu_reset_*`, `bpu_irq_reset_pending` (`_mid`/`_late`); `+LATE_RESET_AT_END`; `run_x4.sh` (90/90); CG-11 | 11 | A-001..004; FV-012 | V (C29/CFG-14 sim closed; CG-11 20/25; W-33 keep corrected rationale; FV 4-state open) |
| F-023 config/params | 52/52 configs (83-test set); 37 combos; CFG-13 44/44; RAS8; CG-09 13 configs; CFG-14 4-state 90/90 | 09 | — (matrix) | P (CG-09 31/34 matrix, 3 structural proposed; CFG-14 sim executed; F18 excl.) |
| F-024/026 non-interference / observability | L2 **83/83** + ISA 56/56 + memory; M5 on/off identical; **B10 trace/replay Integrated/Verified**: L1 9/9, replay 622 cycles (outputs 5927/0, scoreboard 8068/0, tables 1348/2604+2604/0), negative controls FAIL rc=1; core 101/101/709-962 (unchanged), X 90/90; **TP-071 profile counters — out-of-scope** | — / 10 | A-026/030 | V / P (TP-063 verified; TP-064 verified; TP-071 out-of-scope) |
| F-025 performance | P01–P05/P08/stress fixed-RTL (−20.67% / −24.60%); CFG-09/10/11/12 sweep | 10 | A-030 | V* in-scope (P06/P07/P09 out-of-scope; claims unconfirmed) |
| F-027 IBTB | B13 (leaf + `bpu_ibtb`/`bpu_indirect`); C07/C12; COVTOG `bpu_ibtb_toggle` | 02/05/13 | A-031/032/033; FV-013 | V |

### 6.2 L1/L2 tests B01–B16

| ID | Уровень / реализация | Результат |
|---|---|---|
| B01–B04, B07, B09 | L1 (`bp_smoke`, `bp_loop/pattern/callret/alias/reset_directed`) | PASS, 0 mismatches, SVA 0; B01 2 568, B02–B04/B07/B09 — [`bp_tests.md`](../tb/uvm/bp/docs/tb/bp_tests.md) (not re-run in `71a681a`; unchanged) |
| B05, B06, B08, B13–B16 | core harness (CO-01) over `bpu_safe`, `bpu_btb_alias`, `bpu_entered_high`, `bpu_straddle`, `bpu_rvclo`, `bpu_midword`, `bpu_rvc_loop`, `bpu_alias_loop`, `bpu_misfetch`, `bpu_ibtb`, `bpu_indirect`, `bpu_rand*`, `bpu_rvclo_odd`, `bpu_misfetch_rvi`, `bpu_alias_mix`, `bpu_straddle_pair`, `bpu_misfetch_q4`, `bpu_smc_btb*`, `bpu_steer_rvc_misfetch`, `bpu_smc_ibtb_other`, `bpu_ras_early_trained`, C31F tests, COVLINE/COVTOG tests; B13 также leaf IBTB | PASS (L2 **83/83**; core UVM **101/101**, 0 mismatches); [`verification_plan.md`](verification_plan.md) §4.3 |
| B10 `bp_trace_replay` | L1 replay (P2) | **Integrated/Verified (baseline `71a681a`; carried from `171a073`; clean regression 2026-12-25):** core `+BP_TRACE` capture + L1 `bp_trace_replay`; replay PASS 622 cycles (outputs 5927/0, scoreboard 8068/0, tables 1348/2604+2604/0), capture PASS, negative control `+BP_TRACE_MUTATE=output` FAIL rc=1 (`out_err=1`); L1 **9/9**, core **101/101** → 709/962/86.1011/136/117/85.84% (functional unchanged), X **90/90** (+L1 130/0); TP-064 verified (RM-01 mutation controls; `proposals/MUT.md`); RM-02 offline (`bpsim`) dropped (final); TP-071 profile counters out-of-scope; historical baseline 58/72 (`B10INT.md`) |
| B11 `bp_random_test` | L1 | PASS: SEED=1..4 × 1000 циклов (historical; unchanged) |
| B12 `bp_stress_test` | L1 | PASS: 20k — 249 507 проверок; **1M — 12 355 091 проверка, 184 с** (historical; unchanged) |

### 6.3 C01–C32, P01–P09, CFG-01..16

| ID / группа | Статус | Результат / evidence |
|---|---|---|
| C01–C13 (10 базовых, stress, indirect, print) | Verified | **83/83** L2 full-trap + memory; stress — L2 PASS, core UVM excluded by default (`TEST_TIMEOUT_NS` needed; `-a` adds it); [`test_conditions.md`](../tb/uvm/bp/docs/test_conditions.md) |
| C14–C25 `bpu_rand1..12` | Verified | 12/12 in 83/83 L2 + core UVM 101/101; ISS lock-step |
| extra `bpu_alias_loop`, `bpu_misfetch`, `bpu_trap` + 13 coverage-directed + 4 D-02/recovery (`bpu_smc_btb*`, `bpu_steer_rvc_misfetch`) + 5 C31F + T-1/T-3 + **6 COVLINE + 8 COVTOG** | Verified | L2 **83/83** full-trap + core **101/101**; C31F model/tests PASS; SMC 3/3; recovery PASS; T-1 `bpu_smc_ibtb_other` covers CG-13 2 bins; T-3 `bpu_ras_early_trained` PASS; new COVLINE/COVTOG PASS (L2 + core + sweeps); TDU/illegal/error/WFI PASS; [`test_conditions.md`](../tb/uvm/bp/docs/test_conditions.md) |
| C26 ISA (56) | **PASS** | 56/56; 56/56 memory; [`isa_tests.md`](isa_tests.md) |
| C27 wait-state sweep | **PASS** | dmem **498/498** (6×83) + **imem 498/498** full 6×83 (all 83 tests × 6; `bpu_overlap_rvi` 6/6 — D-01 fixed; all new tests pass all 6; TB-only fix + clean sweeps `/tmp/int4_l2b`); historical 414/414 (69-test), 345/348 (D-01 open), 372/372 (62-test), 348/348 (58-test), 315/318, 288/288 |
| C28 core UVM | PASS | **101/101** coverage-run (71 plain + 30 special; 83 tests), 0 mismatches; **709/962 = 73.70%, Score 86.1011, 136/117, adjusted 85.84%** (**unchanged**; 0 closed/0 new bins; BINS2: N-1/N-2 structurally unreachable under contract — waiver candidates, non-baseline SMC-without-`fence.i` diagnostics only); `-a`-equivalent 712/962/86.2763/CG-10 44/136/114/86.20%; [`bp_coverage.md`](../tb/uvm/bp/docs/tb/bp_coverage.md), [`proposals/BINS2.md`](proposals/BINS2.md) |
| C29 4-state X run | **PASS (sim)** | `run_x4.sh` on `71a681a` (`/tmp/int4_logs/x4.log`, `/tmp/x4_int4/summary.txt`): L1 X-bench 130/0; core all-on **90/90** (74 plain + 16 special; 5 new trap/error specials with `SB_FULL_TRAPS`/env; mid/late specials not in X4 default list), `xfail=0`, SVA0; injection active; formal 4-state open; historical `171a073` 76/76 |
| C30 trap/exception directed | PASS | `bpu_trap`, `bpu_trap_*`, `bpu_fencei`, 56 ISA + COVLINE `bpu_illegal_csr`/`bpu_tdu_*`/`bpu_imem_err`/`bpu_dmem_err`/`bpu_wfi_halt`; 0 mismatches |
| C31 interrupts | **Integrated/P2 + follow-up Integrated/Verified with limitations** | `c31.patch` + `c31f.patch` applied; 3 C31 + 5 C31F tests (`bpu_irq_soft/ext/timer/vectored/timer_mtime/ipic/wfi/reset_pending`) in 83/101 set: L2 83/83, ISA 56/56, core 101/101, X 90/90, CFG-13 44/44; NMI absent (non-feature); debug entry/exit with pending IRQ unreachable in TB; `MIE=1` store→IRQ timing-dependent (tests use `MIE=0`→`csrsi`); owner acceptance remains; §5.1 |
| C32 mid-run reset | PASS | hooks `MID_RESET` + `LATE_RESET_AT_END`; `bpu_reset_trained/steered/early/midclean`, `bpu_late_trained/steered`, `bpu_ras_early_trained` (+`_mid`), `bpu_irq_reset_pending` (+`_mid`/`_late`); CG-11 20/25; W-33 keep corrected rationale; `early×trained` unreachable |
| P01–P05 / P06 / P07 | **PASS / OUT-OF-SCOPE / OUT-OF-SCOPE** | Fixed RTL unchanged: **−15.54…−31.36%**, aggregate **−20.67%** (`+stress` **−24.60%**); CFG-01 cycles 696; P06/P07 out-of-scope (owner 2026-12-21); [`performance.md`](performance.md) |
| P08 / P09 | **PASS / PARTIAL (out-of-scope full)** | P08 build-local 7 macros, RVFI/memory/ISS identical; P09 — M6 micro sweep (CFG-01/02/09/10/11/12), full P09 out-of-scope/deferred |
| CFG-01, 02, 09, 12 | **PASS** | **83/83** + 7 micro each (83-test set, fixed RTL, 273 s total matrix); [`config_matrix.md`](config_matrix.md) |
| CFG-03..08, 10, 11, RAS8, Q2OFF | **PASS** | 10/10 each; CFG-10/11 — micro sweep; RAS 2/4/8; triage baseline |
| CFG-13 / CFG-15 / CFG-14 / CFG-16 | **PASS / PASS / PASS(4-state sim) / EXCLUDED** | CFG-13 **44/44** RVC-free (37 baseline + 7 new; 2 RVC-dependent excluded: `bpu_imem_err`, `bpu_mret_toggle`); CFG-15 **37×6/6** directed; CFG-14 4-state all-on **90/90** + X monitor (`run_x4.sh`; 74 plain + 16 special; formal 4-state open); CFG-16 F18 not built |

### 6.4 CG, SVA, FV → evidence

- **CG-01..13 (actual 101-run):** coverage/adjusted/remaining — table §4.2.1. Covered bins 709/962 (73.70%) — unchanged; **0 closed/0 new bins** by COVLINE+COVTOG/COV2/BINS2. CG-04 1 remaining (N-1) and CG-06 1 remaining (N-2) are structurally unreachable under the contract (BINS2); recommendation: reclassify remaining→waiver (not approved; if approved 138/115, adjusted 709/824=86.04%; +N-3 139/114/86.15%). At adjusted ≥95% (with proposed waivers, not approved): CG-01/02/03/05/07/11/12/13 = 100%, CG-04 98.5%, CG-06 99.0%, CG-08 97.3% (outside M2); CG-09 default-run 38.7%, M6 config-matrix merged 31/34 = 91.2% (31/31 = 100% with 3 structural proposed waivers); CG-10 30.1% default (`-a`-equivalent 44/136); CG-13 **37/38** (W-35/W-37 covered; W-36 remains). Primary tests/justifications — [`bp_coverage.md`](../tb/uvm/bp/docs/tb/bp_coverage.md).
- **SVA BPU-A-001..037:** **37 ID**, **0 failures** in 101 coverage logs + L2 83/83 + X 90/90; L1 A-001..011/019/031/032; core A-012..018/020..030/032..037 (A-012 updated, A-037 new, A-028 exception for IMEM-error fetch stop); A-016 hits=1; A-028 hold-branch exercised (`req_no_ack>0` 3 runs / 384, fails=0 — 87-log counts); A-035 directed gap closed (`bpu_rvclo_odd`, `unaligned=1`); **A-037** suppressed=1455 (12 runs)/steer=32861 (50 runs), fails=0 in 87 logs (historical); cover fallback; mutations — [`assertions.md`](../tb/uvm/bp/docs/assertions.md).
- **FV-001..016:** FV-001/002 BHT, FV-003/004/005 BTB, FV-006 RAS, FV-013 IBTB — PROVEN unbounded on small configs; FV-007/008/009(IFU)/011/014 IFU — BOUNDED PASS d6..10 (covers 17/17, mut 2/2); FV-010/FV-016/EXU-side FV-009/F-018/F-019 — BOUNDED PASS d4/5 (covers 32/32, mut 7/7); re-run 2026-12-25 confirmed (leaf 59/4-4, EXU 32/32+7/7, IFU 17/17+2/2; repeated in INT4 on `71a681a` unchanged). **FORMAL4:** default-size bounded PASS; fix A formally proven (flush leaf unbounded 15/15 covers, 2/2 mut; EXU/IFU d6, negative control CAUGHT); variant B shadow-monitor BMC d4/d5 covers 38/38 — proposal only; corrupt/non-SMC FV-016 limitation, default-size unbounded (except RAS4), 4-state (no tool), FV-014 unbounded/GSHARE, assumptions open — §4.4 and [`formal/REPORT.md`](formal/REPORT.md), [`proposals/FORMAL4.md`](proposals/FORMAL4.md).

---

## 7. Exit criteria and sign-off

Полный checklist — [`verification_checklist.md`](verification_checklist.md).

### 7.1 Milestones

| Milestone | Статус | Комментарий |
|---|---|---|
| M1 Plan & environment | **MET** | L1/L2/core UVM, RM-01/ISS, SVA, coverage model, formal harness |
| M2 Block-level closure | **OPEN** | coverage **709/962 (73.70%)** (101 runs: 71 plain + 30 special), adjusted **85.84%** (709/826); **functional unchanged** by COVLINE+COVTOG/COV2/BINS2 (0 closed/0 new bins; 253 uncovered identical); **136 proposed waivers not approved**; **117 remaining** (CG-04 1, 06 1, 08 1, 09 19, 10 95); CG-01/02/03/05/07/11/12/13 100% and CG-04 98.5%/CG-06 99.0% at proposed waivers; CG-09 config-matrix 31/34 (31/31 at 3 waivers); CG-10 41/136 default (`-a`-equivalent 44/136 → 712/962, 86.2763, 114 remaining, 86.20%); W-35/W-37 covered/removed; W-33 keep corrected; **BINS2 (`0b76537`): N-1/N-2 structurally unreachable under contract — waiver candidates (SMC-without-`fence.i` diagnostics only in `proposals/bins2_diag/`, NOT baseline; N-2 rationale corrected); if N-1+N-2 approved: 138/115, covered 709/962 unchanged, adjusted 709/824=86.04%; +N-3: 139/114/86.15%**; N-3 candidate; T-2 plan; owner: separate revised/minimized waiver list |
| M3 Core-level functional closure | **PARTIAL** | **83/83** L2 + 56/56 ISA + dmem **498/498** + imem **498/498** (6×83) + 71 hand-written + 12 random + **6 COVLINE + 8 COVTOG** + **TB-only fix `scr1_memory_tb_ahb.sv`** + A-016/A-035/A-028/**A-037** + B12 1M + C29/CFG-14 (**90/90**, 4-state sim, 5 new trap/error specials) + **D-01/D-02 Fixed/Closed (verified)** + **B10/TP-063/F-026 Integrated/Verified** + **TP-064 Implemented/Verified** + **C31/OI-03 follow-up Integrated/Verified with documented limitations** (NMI absent non-feature; debug entry/exit unreachable; MIE=1 store→IRQ timing) + **T-1/T-3 integrated** + **RAS check done** (no architectural error; RTL unchanged; test proposal). **Open:** owner acceptance of documented C31 limitations; formal 4-state (M4); FV-016 limitation (M4). TP-071 profile counters out-of-scope |
| M4 Formal closure | **OPEN** | Re-run 2026-12-25 PASSED bounded/small-config (re-run in INT4 on `71a681a` unchanged): leaf 59 covers, mut 4/4; IFU d8 covers 17/17 depth 10, mut 2/2; EXU d4/d5 covers 32/32, mut 7/7. **FORMAL4:** default sizes **bounded PASS** (BHT1024/BTB256/IBTB64 d3; EXU d4; IFU d1–d6; RAS4 unbounded); **fix A formally proven** (leaf flush unbounded, P_SIZE=8, covers 15/15, 2/2 mut; EXU d4/d5/d6 + IFU d6, negative controls CAUGHT); **variant B** shadow-monitor BMC d4/d5 covers 38/38 — proposal only, RTL unchanged. **Open:** default-size unbounded (except RAS4), FV-016 corrupt/non-SMC limitation, 4-state FV-012 (tool blocker: only 2-state Yosys+z3), FV-014 unbounded/GSHARE, FV-009 composition, assumptions A-env/A-exu approval. **Owner requires stronger** |
| M5 Performance closure | **MET (in-scope)** | Fixed RTL unchanged: P01–P05 **−20.67%**, +stress **−24.60%** (`lfsr` 51598, `mix` 26049, `stress` 352611); CFG-01 cycles 696; aggregates 227980/580591; IPC 0.775/0.825; CG-10 41/136 default (101-run; `-a`-equivalent 44/136); CFG-12 waiver pending; claims unconfirmed; P06/P07/P09 out-of-scope (P09 partial) |
| M6 Coverage closure — owner: interim xsim (`--cc_type sbct`); FSM/MC-DC tool later (deferred, not waiver); close coverage with tests; review/minimize exclusions | **PARTIAL** | Fixed RTL: matrix **52/52** (CFG-01/02/09/12 **83/83**, CFG-13 **44/44**, 273 s, `failures=0`); CG-09 **31/34** (13/13 PASS; 3 structural proposed; default-run 12/34); **COV2: codecov 143/143** (139 default + 4 wait-state; 83 BPU + 56 ISA; RTL **69.51/62.80/71.31/62.55**; BPU 95.45/95.24/92.86/**85.54**, IFU **96.74/97.24/96.49/80.91**, EXU 98.90/98.00/91.23/83.04, scope **97.36/97.21/94.00/83.56**); closed IFU line 450, branch 450 `else`, 7 expr, 4 toggle (+ earlier COVLINE/COVTOG); remaining 6 line / 8 branch / 41 expr / 1680 toggle: debug/HDU, structural `q_full`/`discard_cnt`/1243/1301, 1053 warm-reset-only, WFI-open 683, toggle structural/open; **targets §5.3 not met AND proven unreachable in current scope** (line 221/227=97.36%, debug max 98.68%; branch 279/287=97.21%, debug max 98.60%; expr 642/683=94.00%, M-mode max 94.14%, debug+warm reset 97.07%; toggle 8542/10222=83.56%, M-mode max 84.14%, debug 85.63%; FSM 100% not measured) — **owner decision on target/waiver/exclusions needed**; FSM/MC-DC not measured (deferred); **xsim 101/101 PASS, 890 s** (SCOPE 96.87/96.90/96.00/32.16%; not rerun for COV_WAIT); waivers/exclusions not approved (review 118/11/9 prepared; T-1 integrated → recount; T-3/T-4 rationale; T-2 plan; not approved); functional unchanged |
| M7 Release sign-off | **OPEN (NOT READY)** | CO-01/plan approved 2026-12-21; RTL fixes/contracts approved 2026-12-22; clean regression on `71a681a` PASS (carried unchanged to `0b76537`; `proposals/INT4.md`: 83/101, 709/962/86.1011/136/117/85.84% unchanged; `-a`-equivalent 712/962/86.2763/44/136/114/86.20%; L2 83/83; sweeps 498/498; X L1 130/0 + core 90/90; CFG 52/52; xsim 101/101; formal + FORMAL4; M5 unchanged; TB-only fix); **COV2 on `6e5aba7`: codecov 143/143 (scope 97.36/97.21/94.00/83.56; §5.3 targets proven unreachable in current scope — owner decision needed)**; **BINS2 on `0b76537`: N-1/N-2 structurally unreachable under contract — waiver candidates (diagnostics only in `proposals/bins2_diag/`; not baseline; conditional 138/115/86.04%; +N-3 139/114/86.15%)**; backend unchanged — FPGA core-cluster measured 2026-12-25 (`proposals/BACKEND.md`), **ASIC sign-off open**; M2/M4/M6 open; owner acceptance of C31 limitations; final clean-tree regression on release commit + review + sign-off pending |

### 7.2 Exit checklist (§12.2)

| # | Критерий | Статус | Evidence | Gap / action / owner |
|---|---|---|---|---|
| 1 | Feature list frozen; все P1 features verified | **PARTIAL** | §6.1 | CO-01/Rev. 1.1 approved; D-01/D-02 fixed/verified; C31 follow-up integrated/verified with limitations; T-1/T-3 integrated; T-4 unreachable/N-3 candidate; T-2 plan; COVLINE/COVTOG integrated; RAS check done; F-023 CG-09, CG-06/10 remain; owner/lead |
| 2 | Coverage 100% bins or approved waivers | **OPEN** | **709/962 (73.70%); adjusted 85.84%** (101 runs); **functional unchanged** (0 closed/0 new bins); **136 proposed + 117 remaining** (`-a`-equivalent 712/962, CG-10 44/136, 114 remaining, 86.20%); CG-09 matrix 31/34, 3 structural proposed; W-35/W-37 covered/removed; W-33 keep; **BINS2: N-1/N-2 structurally unreachable under contract — waiver candidates (recommend reclassify remaining→waiver; not approved; if N-1+N-2: 138/115, adjusted 86.04%; +N-3: 139/114/86.15%; diagnostics only in `proposals/bins2_diag/`, not baseline)**; N-3 candidate | Approve/close 136 with separate revised/minimized list + close 117 or change order; decide N-1/N-2/N-3; OI-10 metric; lead + design owner |
| 3 | Code coverage targets met; exclusions reviewed/signed | **OPEN** | RTL **69.51/62.80/71.31/62.55**; BPU 95.45/95.24/92.86/**85.54**; IFU **96.74/97.24/96.49/80.91**; EXU 98.90/98.00/91.23/83.04; scope **97.36/97.21/94.00/83.56** (**143/143** = 139 default + 4 wait-state; COV2; Verilator provisional); FSM/MC-DC not measured; **xsim 101/101, 890 s: SCOPE 96.87/96.90/96.00/32.16%** (not rerun for COV_WAIT); **targets §5.3 not met AND proven unreachable in current scope** (line 221/227=97.36%, debug max 98.68% ⇒ ≥99 impossible; branch 279/287=97.21%, debug max 98.60%; expr 642/683=94.00%, M-mode max 94.14%, debug+warm reset 97.07% ⇒ ≥95 unreachable in M-mode; toggle 8542/10222=83.56%, M-mode max 84.14%, debug 85.63% ⇒ ≥90 impossible; FSM not measured) — **owner decision on target/waiver/exclusions needed** | Owner decide §5.3 target/waiver/exclusions; for branch/expr need debug/DM + TB warm reset; FSM/MC-DC tool later (deferred, not waiver); exclusions minimized/reviewed; lead + design owner |
| 4 | All SVA fail-free; cover properties hit | **MET (cover fallback)** | **37 ID**, 0 failures in 101 coverage logs, L2 83/83, X 90/90; A-016 hits=1; A-035 directed gap closed; A-028 hold-branch exercised (3 runs/384, fails=0); **A-037** suppressed=1455/steer=32861 (87-log counts, historical), fails=0; COVLINE A-028 exception; cover fallback | Accept cover-fallback (procedural counters); lead |
| 5 | Formal: P1 proven/bounded, no open CEX, assumptions reviewed | **OPEN** | Re-run 2026-12-25 (and INT4 on `71a681a`, unchanged): leaf 59 covers/mut 4/4; IFU d8 covers 17/17, mut 2/2; EXU d4/d5 covers 32/32, mut 7/7. **FORMAL4:** default sizes bounded PASS; fix A formally proven (leaf unbounded 15/15, 2/2; EXU/IFU d6 + neg control CAUGHT); variant B proposal (BMC d4/d5, 38/38); default-unbounded (except RAS4), FV-016 corrupt/non-SMC, 4-state (no tool), FV-014 unbounded, assumptions open | Owner requires stronger: default sizes/parametric argument, remove FV-016 limitation (variant B RTL or scope narrowing), 4-state, unbounded/bound justification, approve assumptions; formal engineer + lead |
| 6 | Regression 100% on release tree hash clean checkout, full matrix, no flakes | **PARTIAL — clean regression on `71a681a` PASS (carried to `0b76537`); release commit pending** | Clean 2026-12-25 (`71a681a`; `proposals/INT4.md`): L2 **83/83**, **498/498** dmem + **498/498** imem (6×83), ISA 56/56, 52/52 configs (83/83; CFG-13 44/44; 273 s), **COV2 143/143 codecov** (139 default + 4 wait-state; `0b76537`), X L1 130/0 + core **90/90**, **101/101** coverage 709/962 (**unchanged**; 0 closed/0 new); `-a`-equiv 712/962; repeat_match=yes; formal PASSED + FORMAL4; TB-only fix; BINS2 analysis (diagnostics not baseline) | Final clean-tree regression at release commit; flake check; lead |
| 7 | Reference models validated; ISA validated | **PARTIAL (TP-064 verified; D-01/D-02 contract updated; COVLINE ISS extensions)** | **TP-064 Implemented/Verified:** RM-01 mutation controls 9/9 kinds caught; independence controls PASS; formal leaf 4/4, EXU 7/7, IFU 2/2; RM-01 updated for D-01/D-02; replay `bp_trace_replay` PASS (622 cycles, negative control FAIL rc=1); RM-01↔RM-02 cross-model not claimed (RM-02 dropped); **COVLINE ISS extensions:** TDU/trigger + error-injection model (default off; **143/143 L2** (COV2; 139 default + 4 wait-state) + 56/56 ISA PASS); TB-only fix in `scr1_memory_tb_ahb.sv` | Script SVA mutations (optional); lead/L1 |
| 8 | Performance validated; §8.5 met or waived; benchmark out of scope | **PARTIAL** | Fixed RTL unchanged: P01–P05 **−20.67%**, +stress **−24.60%**; CFG-01 cycles 696; aggregates 227980/580591; 7/7 faster; deterministic; claims unconfirmed; CFG-12 +13.81% vs CFG-02 (queue-depth; waiver candidate) | CFG-12 decision; record P09 partial/P06-P07 out-of-scope; backend separate; lead/performance |
| 9 | Config matrix builds & passes; disabled config equals baseline | **MET (scope §9.1)** | 52/52 configs (83-test set, 273 s, `failures=0`, `micro_bad=0`, `repeat_match=yes`); CFG-01/02/09/12 **83/83**; CFG-13 **44/44**; combos 6/6×37; CFG-02 stream identical | CFG-15 6 directed (plan scope, residual risk); CFG-13 excludes 2 RVC-dependent tests |
| 10 | Zero open S1/S2; S3 waived/expiry; all triaged | **PARTIAL (D-01/D-02 closed; C31 functional closed with documented limitations; COVTOG TB bug fixed TB-only)** | **D-01/OI-11 Fixed/Closed (verified)**; **D-02/OI-13 Fixed/Closed (verified)**; **C31/OI-03 follow-up Integrated/Verified with limitations** (NMI absent; debug unreachable; MIE=1 timing); **RAS check done** (no architectural error); **TB bug (COVTOG, random ack)** — TB-only fix, RTL/ISS unchanged, 10/10 + 498/498; CFG-12 — S3 limitation without waiver; A-05 accepted | Owner acceptance of C31 limitations; approve CFG-12 decision; maintain defect/waiver log; lead + design owner |
| 11 | Reset/X pass in 4-state (xsim), no X to architectural outputs | **PARTIAL (sim PASS; formal open)** | xsim 4-state; `run_x4.sh` (`71a681a`): L1 **130/0**, core **90/90** (74 plain + 16 special; 5 new trap/error specials), `xfail=0`, SVA0, injection active; CFG-14; reset hooks; A-004; CG-11; formal 4-state (FV-012) open — tool blocker | Owner requires stronger formal incl. 4-state; lead/L2 |
| 12 | Verification report issued | **MET (issued; review pending)** | этот отчёт + checklist + [`proposals/INT4.md`](proposals/INT4.md), [`proposals/COVLINE.md`](proposals/COVLINE.md), [`proposals/COVTOG.md`](proposals/COVTOG.md), [`proposals/FORMAL4.md`](proposals/FORMAL4.md) | Review/baseline (п.13); sign-off block §10 |
| 13 | Plan/test/coverage docs reviewed & baselined; tree hash recorded | **OPEN** | Plan Rev. 1.1 + CO-01 + RU copy approved 2026-12-21; status sync Rev. 1.1.3; waiver list not approved; owner decisions logged; report/plan/checklist/performance/README updated 2026-12-25 | Owner approve final waiver list; commit & baseline at release hash; lead/owner |

### 7.3 Sign-off recommendation

> **Sign-off recommendation: DO NOT SIGN OFF yet.** D-01/D-02 fixed/verified; clean regression on `71a681a` passes (carried unchanged to `0b76537`), but §12.2 is not satisfied: **M2, M4, M7 open**, **M3 PARTIAL** (C31 functional closed with documented limitations; owner acceptance + M4 formal), **M6 PARTIAL** (COV2 codecov 143/143, scope 97.36/97.21/94.00/83.56, but **§5.3 targets proven unreachable in current scope**; FSM/MC-DC deferred; tests/waivers pending). **COVLINE/COVTOG + COV2 integrated; functional coverage unchanged (709/962; BINS2: N-1/N-2 structurally unreachable — waiver candidates, not approved); code coverage improved but §5.3 targets unreachable without exclusions/scope revision and debug/DM+TB.** **Backend FPGA core-cluster measured 2026-12-25; ASIC sign-off open.** Требуется §7.4.

### 7.4 Условия для закрытия

- **(a) CO-01 owner approval** — **выполнено 2026-12-21**; RTL fixes/contract changes approved 2026-12-22.
- **(b) M2 closure** — approve 136 proposed waivers (lead + design owner) **отдельным пересмотренным/минимизированным списком** и закрыть **117 remaining** или change order по M2-цели; подтвердить метрику (бины vs Score, OI-10); решить W-33 (keep corrected rationale), T-2 plan, **N-1/N-2 (BINS2: structurally unreachable under contract — recommend reclassify remaining→waiver; not approved; if N-1+N-2 approved: 138/115, adjusted 709/824=86.04%; +N-3: 139/114/86.15%)**, N-3 (structurally unreachable — T-4; if only N-3 approved 137/116/85.94%). **COVLINE+COVTOG/COV2/BINS2 functional bins не изменили (0 closed/0 new); BINS2 diagnostics (`bins2_diag/`) — не baseline-тесты.**
- **(c) M4 disposition (owner requires stronger)** — FORMAL4 delivered default-size bounded, fix A formally proven, variant B proposal; remaining: default-size unbounded (except RAS4) or parametric/bound argument, **remove FV-016 corrupt/non-SMC limitation** (RTL variant B or narrowed waiver), **4-state FV-012** (needs 4-state formal tool / blocker resolved), FV-014 unbounded/GSHARE, FV-009 composition, approve assumptions A-env/A-exu. Re-run on `71a681a` unchanged.
- **(d) M6 disposition** — **§5.3 targets (line 97.36, branch 97.21, expr 94.00, toggle 83.56) are proven unreachable in the current scope (COV2): line ≥99 / toggle ≥90 in principle; branch ≥98 / expr ≥95 require debug/DM + TB warm reset (1053) + exclusions; FSM 100% not measured** — **owner decision on targets/waivers/exclusions required**; xsim baseline run done (101/101, 890 s, SCOPE 96.87/96.90/96.00/32.16%; not rerun for COV_WAIT); with owner scope/target decision: add debug/DM tests and warm-reset TB hook, or approve exclusions; FSM/MC-DC tool later (deferred, not waiver); CG-09 31/34 config-matrix (approve 3 structural waivers); CFG-14 90/90 sim.
- **(e) M3 closure** — D-01/D-02 fixed/verified; **C31/OI-03 follow-up Integrated/Verified with documented limitations** (NMI absent non-feature; debug entry/exit unreachable in TB; MIE=1 store→IRQ timing-dependent); **owner acceptance of the documented limitations** remains; **COVLINE+COVTOG + COV2 integrated** (COV2: wait-state coverage runs; RTL/TB/tests unchanged); **BINS2 analysis** (N-1/N-2 structurally unreachable under contract; diagnostics only in `proposals/bins2_diag/`, not baseline); **TB-only fix** `scr1_memory_tb_ahb.sv` (RTL/ISS unchanged; 10/10 + 498/498) closed as TB bug; RAS check done 2026-12-25; T-1/T-3 integrated; T-4 structurally unreachable; T-2 plan; formal 4-state in M4; TP-071/F-026, P06/P07/P09 out-of-scope; RM-02 dropped; TP-064 verified.
- **(f) Final clean-tree regression at release commit** — after closing owner-required work. Current clean regression carried from `71a681a` (`proposals/INT4.md`, 2026-12-25) to `0b76537` (RTL/TB/tests unchanged): **83 tests / 101 runs (71 plain + 30 special)** — L2 83/83, ISA 56/56, dmem 498/498, imem 498/498, matrix 52/52 (CFG-01/02/09/12 83/83, CFG-13 44/44, 273 s), CG-09 13/13 → 31/34, coverage 101/101 → 709/962 (73.70%), Score 86.1011, 136/117, adjusted 85.84% (**unchanged**; 0 closed/0 new bins); `-a`-equivalent 712/962, 86.2763, CG-10 44/136, 114 remaining, 86.20%; **COV2 codecov 143/143** (139 default + 4 wait-state; 83 BPU + 56 ISA, provisional; scope 97.36/97.21/94.00/83.56), X-sweep L1 130/0 + core 90/90, xsim 101/101 (890 s; not rerun for COV_WAIT), formal bounded PASSED + FORMAL4, M5 fixed-RTL unchanged; TB-only fix; BINS2 analysis (N-1/N-2 waiver candidates; diagnostics not baseline). Record tree hash.
- **(g) Report review** — review отчёта/checklist/плана, устранить §5.5, обновить OI-05/OI-10/OI-14/OI-18/OI-03, закоммитить и заbaseline-ить документы на release-хеше; **TP-064 closed; RM-02 dropped; TP-071 out-of-scope**.

---

## 8. Risks and residual risk

| # | Риск | Вероятность / влияние | Остаточный риск / рекомендация |
|---|---|---|---|
| R1 | Functional coverage не закрыт; 136 waivers не одобрены (M2) | В / В | Sign-off необоснован; approve/close 136 отдельным пересмотренным/минимизированным списком + **117 remaining** (`-a`-equiv 114) или change order; не выдавать 85.84% adjusted за 100%; functional coverage **unchanged** by COVLINE+COVTOG/COV2/BINS2 (0 closed/0 new bins); W-33 keep corrected; T-2 plan; **BINS2: N-1/N-2 structurally unreachable under contract — waiver candidates (recommend reclassify remaining→waiver; not approved; if approved 138/115, adjusted 86.04%; +N-3 139/114/86.15%; SMC-without-`fence.i` diagnostics only in `proposals/bins2_diag/`, not baseline)**; N-3 unreachable T-4 |
| R2 | Formal-пробелы: default-size unbounded (except RAS4), bounded EXU/IFU, 4-state tool blocker, FV-016 corrupt/non-SMC limitation, FV-014 unbounded, assumptions | С / В | **FORMAL4 progress:** default bounded PASS; fix A formally proven (leaf unbounded, EXU/IFU d6); variant B proposal (BMC 38/38) — RTL unchanged; re-run in INT4 unchanged; remaining: default-unbounded/parametric, FV-016 limitation, 4-state (no tool), FV-014, assumptions; owner requires stronger; приоритет 2 |
| R3 | Code coverage: line 97.36<99, branch 97.21<98, expr 94.00<95, toggle 83.56<90 (BPU 85.54, IFU 80.91, EXU 83.04), FSM/MC-DC absent; **§5.3 targets proven unreachable in current scope** | В / В | xsim 101/101 done (SCOPE 96.87/96.90/96.00/32.16%, 890 s; not rerun for COV_WAIT); **COV2: Verilator 143/143 provisional; upper bounds — line ≥99 impossible (max 98.68% with debug; 3 structural), toggle ≥90 impossible (max 85.63%; ~1469 structural), branch ≥98 needs all 4 debug (max 98.60%; 4 structural), expr ≥95 unreachable in M-mode (max 94.14%; debug+warm reset 97.07%; 20 structural); FSM not measured**; **owner decision on §5.3 targets/waivers/exclusions required**; for branch/expr need debug/DM + TB warm reset; remaining debug/HDU, structural `q_full`/`discard_cnt`/1243/1301/1053, toggle structural/open; FSM/MC-DC deferred (tool later, not waiver); приоритет 3 |
| R4 | M3 residuals: formal 4-state (C29 sim **90/90**), C31 follow-up integrated/verified with documented limitations (NMI absent non-feature; debug entry/exit unreachable in TB; MIE=1 store→IRQ timing), owner acceptance of limitations; RAS check done (no arch error; test proposal); TP-071 out-of-scope; TB bug in `scr1_memory_tb_ahb.sv` (random ack) — fixed TB-only, RTL/ISS unchanged, 10/10 + 498/498 | С–В / В | 4-state X checked in simulation (90/90, xfail=0); formal 4-state not proven; C31 functional closure done with limitations — owner must accept; RAS check done; TB bug closed; приоритет 4 |
| R5 | Claims not reproduced; CFG-12 queue2; P09 partial | В / С | Do not cite Embench/CoreMark/87.9%/BHT4096 as confirmed; fixed-RTL M5 unchanged: P01–P05 −20.67%, +stress −24.60%, CFG-01 cycles 696, aggregates 227980/580591; CFG-12 waiver/decision; P06/P07/P09 out-of-scope |
| R6 | Config scope: CFG-14 executed (90/90, 74 plain + 16 special; 5 new specials), CFG-15 6 directed, CG-09 31/34 config-matrix (3 structural proposed); CFG-13 44/44 (2 RVC-dependent new tests excluded) | С / С | Residual risk for non-default configs; approve CG-09 waivers; full ISA on all 52 configs not run |
| R7 | Baseline/release hygiene: clean regression carried from `71a681a`; current HEAD `0b76537` (COV2+BINS2; RTL/TB/tests unchanged); docs synced 2026-12-25 | С / С | Release commit + clean-tree regression (f) after remaining work; baseline docs at release hash; COV2 codecov 143/143 and BINS2 analysis are on `0b76537` |
| R8 | Reference-model validation: **TP-064 closed** (RM-01 mutations 9/9 caught; `proposals/MUT.md`); RM-01↔RM-02 cross-model not applicable (RM-02 dropped); SVA mutations not scripted; COVLINE ISS error-injection/TDU model default-off (143/143 L2 (COV2) + 56/56 ISA PASS) | Н / С | Residual risk: mutation sensitivity checked only in L1 negative-control mode; cross-model not claimed; SVA mutations manual |
| R9 | RAS wrong-path (A-05/OI-09); check 2026-12-25 no architectural error; stale RAS corrected by EXU; RTL unchanged; test proposal | С–Н / Н | Accepted limitation (release notes); check completed 2026-12-25; optional blanket flush/restore future release |
| R10 | **D-01/OI-11 — Fixed/Closed (verified)** (`7c15546`, merged `b91cee9`; contract change approved 2026-12-22; collateral `f9eeb05`) | Н / Н (closed) | Clean regression 2026-12-25: imem **498/498** (`bpu_overlap_rvi` 6/6), L2 83/83, core 101/101, A-037 fails=0, X 90/90, formal IFU d8; T-1/T-3 new tests pass all 6; historical pre-fix 345/348 |
| R11 | Residual coverage bins: N-1/N-2/N-3 candidates (not proposed); SMC prototype not integrated; coverage 709/962/136/117 (unchanged); **BINS2: N-1/N-2 structurally unreachable under contract — waiver candidates (not approved); SMC-without-`fence.i` diagnostics outside contract (not baseline)** | Н / Н | **CG-13 37/38** (W-35/W-37 covered by T-1); W-33 keep corrected rationale (T-3); T-4 N-3 structurally unreachable; **BINS2: N-1/N-2 structurally unreachable under contract — recommend reclassify remaining→waiver; if approved 138/115, adjusted 86.04%; +N-3 139/114/86.15%**; full 83/101 package: L2 83/83, imem/dmem 498/498, X 90/90, matrix 52/52, **codecov 143/143 (COV2)**, xsim 101/101 |
| R12 | **D-02/OI-13 — Fixed/Closed (verified)** (`7781aa6`, merged `b91cee9`; contract change approved 2026-12-22; collateral `f9eeb05`); FV-016 corrupt/non-SMC limitation remains in M4 | Н / Н (defect closed) | SMC+`fence.i` stale-BTB path removed by flush/invalidate on `fence.i`; mandatory UVM `btb_flush` model; SMC 3/3; L2 83/83, imem 498/498, core 101/101, X 90/90, formal + FORMAL4 fix A proven. Open (M4): EXU does not compare corrupt/non-SMC target — FV-016 limitation/owner decision (variant B proposal only) |
| R13 | **Backend: FPGA core-cluster measured 2026-12-25 (`proposals/BACKEND.md`; unchanged); ASIC sign-off open — no PDK/OpenSTA/SAIF** | С / В | Owner requires backend for sign-off; FPGA done with durable logs (raw utilization/power reports not preserved — regenerate ~20min); ASIC needs target PDK + STA/power with real activity; M7 not closed |

**Residual risk after (a)–(g):** accepted limitations remain (RAS check done 2026-12-25 — no arch error, flush/restore future release; P06/P07/P09 and TP-071 out-of-scope; F18/gshare; 4-state simulation only; C31 documented limitations subject to owner acceptance; formal bounded/small-config or FORMAL4 progress; microbenchmark-only performance; TB-only fix in `scr1_memory_tb_ahb.sv` accepted as TB defect, RTL/ISS unchanged; functional coverage unchanged; **code coverage targets §5.3 not met and proven unreachable in current scope — line/toggle in principle, branch/expr need debug/DM + TB warm reset + exclusions; owner target/waiver decision pending**; **BINS2: N-1/N-2 structurally unreachable under contract — waiver candidates, not approved; SMC-without-`fence.i` diagnostics outside contract, not baseline**). They must be explicitly listed in sign-off as accepted limitations or closed. Without (b)–(g) (with (a) done) sign-off is not recommended.

## 9. Evidence index

**Документы (tracked).** План и отчёты: [`verification_plan.md`](verification_plan.md) (Rev. 1.1 + status sync 1.1.4), [`verification_checklist.md`](verification_checklist.md), [`isa_tests.md`](isa_tests.md), [`performance.md`](performance.md), [`config_matrix.md`](config_matrix.md), [`code_coverage.md`](code_coverage.md), [`owner_decisions.md`](owner_decisions.md), [`x4_xcheck.md`](x4_xcheck.md), [`proposals/COV2.md`](proposals/COV2.md), [`proposals/BINS2.md`](proposals/BINS2.md), [`proposals/INT4.md`](proposals/INT4.md), [`proposals/COVLINE.md`](proposals/COVLINE.md), [`proposals/COVTOG.md`](proposals/COVTOG.md), [`proposals/INT3.md`](proposals/INT3.md), [`proposals/FORMAL4.md`](proposals/FORMAL4.md), [`proposals/FIXINT.md`](proposals/FIXINT.md), [`proposals/C31F.md`](proposals/C31F.md), [`proposals/WTESTS.md`](proposals/WTESTS.md), [`proposals/BACKEND.md`](proposals/BACKEND.md); formal — [`formal/REPORT.md`](formal/REPORT.md), [`formal/README.md`](formal/README.md), [`formal/formal4/`](formal/formal4/); [`proposals/README.md`](proposals/README.md). Окружение/методика: [`environment.md`](../tb/uvm/bp/docs/environment.md), [`assertions.md`](../tb/uvm/bp/docs/assertions.md), [`test_conditions.md`](../tb/uvm/bp/docs/test_conditions.md), [`verification_questions.md`](../tb/uvm/bp/docs/verification_questions.md), [`bp_coverage.md`](../tb/uvm/bp/docs/tb/bp_coverage.md), [`scripts.md`](../tb/uvm/bp/docs/tb/scripts.md), [`bp_tests.md`](../tb/uvm/bp/docs/tb/bp_tests.md), [`bp_pred_harness.md`](../tb/uvm/bp/docs/tb/bp_pred_harness.md), [`bp_ref_model.md`](../tb/uvm/bp/docs/tb/bp_ref_model.md), [`bp_scoreboard.md`](../tb/uvm/bp/docs/tb/bp_scoreboard.md). Claims (reference only): [`all_measurements.md`](all_measurements.md), [`embench_suite.md`](embench_suite.md), [`trace_accuracy.md`](trace_accuracy.md), [`recommended_config.md`](recommended_config.md). History: [`proposals/D01_FIX.md`](proposals/D01_FIX.md), [`D02_FIX.md`](proposals/D02_FIX.md), [`COMBINED.md`](proposals/COMBINED.md), [`RECOVERY.md`](proposals/RECOVERY.md), [`INTEGRATED_C31.md`](proposals/INTEGRATED_C31.md), [`SMC_FINDINGS.md`](proposals/SMC_FINDINGS.md), [`B10INT.md`](proposals/B10INT.md), [`MUT.md`](proposals/MUT.md), [`XSIM_COV.md`](proposals/XSIM_COV.md), [`RAS_CHECK.md`](proposals/RAS_CHECK.md), [`WAIVERS_REVIEW.md`](proposals/WAIVERS_REVIEW.md), [`WAIVERS_LIST.md`](proposals/WAIVERS_LIST.md), [`REMAINING_117.md`](proposals/REMAINING_117.md), [`INT4.md`](proposals/INT4.md) §10.

**Скрипты (tracked):** [`tb/uvm/bp/run.sh`](../tb/uvm/bp/run.sh), [`core/run.sh`](../tb/uvm/core/run.sh), [`core/run_cov.sh`](../tb/uvm/core/run_cov.sh); [`sim/bpu_l2/build_l2.sh`](../sim/bpu_l2/build_l2.sh), [`run_l2.sh`](../sim/bpu_l2/run_l2.sh), [`run_l2_sweep.sh`](../sim/bpu_l2/run_l2_sweep.sh), [`run_isa.sh`](../sim/bpu_l2/run_isa.sh), [`sim/build_isa_tests.sh`](../sim/build_isa_tests.sh), [`sim/build_bpu_tests.sh`](../sim/build_bpu_tests.sh); [`sim/run_perf.sh`](../sim/run_perf.sh), [`sim/run_cfg.sh`](../sim/run_cfg.sh), [`sim/run_cfg_cg09.sh`](../sim/run_cfg_cg09.sh), [`sim/run_codecov.sh`](../sim/run_codecov.sh), [`sim/run_xsim_codecov.sh`](../sim/run_xsim_codecov.sh), [`sim/run_x4.sh`](../sim/run_x4.sh); [`formal/run_formal.sh`](formal/run_formal.sh), [`formal/run_integration.sh`](formal/run_integration.sh); ISS/компараторы — [`sim/rvfi_coverif/rv32_iss.c`](../sim/rvfi_coverif/rv32_iss.c), [`sim/bpu_l2/iss_main.c`](../sim/bpu_l2/iss_main.c), [`l2_compare.py`](../sim/bpu_l2/l2_compare.py), [`mem_compare.py`](../sim/bpu_l2/mem_compare.py). Назначение — [`scripts.md`](../tb/uvm/bp/docs/tb/scripts.md).

**Артефакты COV2 / BINS2 (`0b76537`, 2026-12-25; `/tmp` — ephemeral; durable сводки — [`proposals/COV2.md`](proposals/COV2.md), [`proposals/BINS2.md`](proposals/BINS2.md)):**
- COV2: `/tmp/cov2_codecov_final.log` (143/143 L2; 139 default + 4 wait; 2m38.7s), `/tmp/cov2_codecov/work/` (`coverage_summary.md`, `uncovered.txt` sha `41e33a26…`, `uncovered_toggle.txt` sha `19a06684…`, `file_coverage.csv`, `annotate/`, `logs/`), `/tmp/cov2_base139.log` (baseline 139), `/tmp/cov2_full83_fff0.log`, `/tmp/cov2_full83_rand0.log` (83×wait experiments, 83/83 PASS each), `/tmp/cov2_uvm_*.log` (2 representative core UVM xsim PASS), `cov2.patch` apply-check OK on clean `22a7325`.
- BINS2: `/tmp/bins2_*` (L2/core for `bpu_smc_rvc_p1` fence/no-fence, `bpu_smc_misfetch_half` fence/no-fence; `bins2.patch` apply-check OK on clean `22a7325`); diagnostic sources under [`proposals/bins2_diag/`](proposals/bins2_diag/) (`bpu_smc_rvc_p1_nofence.S/.ld`, `bpu_smc_misfetch_half.S/.ld`, `bpu_smc_misfetch_half_fence.S`); **not baseline tests**.

**Артефакты clean-регрессии `71a681a` (2026-12-25; carried unchanged to `0b76537`; `/tmp` — ephemeral; durable сводка — [`proposals/INT4.md`](proposals/INT4.md)):**
- `/tmp/int4_logs/` — `l2_full.log` (83/83), `isa.log` (56/56), `dmem.log`/`sweep_dmem.log` (498/498), `imem.log`/`sweep_imem.log` (498/498), `cov.log` (101/101; 709/962; 86.1011; unchanged), `x4.log` (L1 130/0; core 90/90), `cfg.log` (52/52; 273 s; CFG-01/02/09/12 83/83; CFG-13 44/44), `cg09.log` (13/13; merged 31/34), `codecov.log` (139/139 — pre-COV2 historical), `xsim_cc.log` (101/101; 890 s), `formal_{leaf,exu,ifu}.log` (59/4-4; 32/32+7/7; 17/17+2/2), `iso_data_toggle.log` (10/10), `wl_stress.log`, `rc*.txt`.
- Work dirs: `/tmp/int4_bpu` (83 hex), `/tmp/int4_isa` (56 hex), `/tmp/int4_l2b` (canon L2), `/tmp/int4_l2fix` (isolated TB-fix), `/tmp/int4_core`, `/tmp/int4_cov` (101-run coverage; `report/cov_summary.txt`, `report/xcrg_func_cov_report.txt`, HTML), `/tmp/int4_cov_a` (merged 101+`wl_stress`, 102 db), `/tmp/int4_cfg` (52 configs), `/tmp/int4_cg09`, `/tmp/int4_codecov/work/` (`coverage_summary.md`, `uncovered.txt` sha256 `41c543c7…`, `uncovered_toggle.txt` `b3340fca…`), `/tmp/x4_int4` (`summary.txt`; 90 runs), `/tmp/int4_xsim_cc/work101/report/` (`codecov_summary.md`, `codecov_summary.txt`, HTML). FORMAL4 logs — `/tmp/formal4_*` ([`proposals/FORMAL4.md`](proposals/FORMAL4.md) §6.2). Logs `/tmp/int4_logs/pre_tbfix/` — rejected pre-TB-fix/race logs (not canonical).
- **Historical artifacts (fixed-RTL `f9eeb05` 62/77, `171a073` 69/87, C31-baseline 58/72; `/tmp` ephemeral):** `/tmp/int3_logs/*`, `/tmp/int3_*`, `/tmp/x4_int3`, `/tmp/int3_xsim_cc/work87`; `/tmp/fixint_logs/*`, `/tmp/fixint_*`; `/tmp/c31int_*`; `/tmp/m6c/`, `/tmp/m6d_rv32im/`; proposal `/tmp` dirs. Durable proposal copies — [`proposals/README.md`](proposals/README.md).

**Коммиты (актуальные):** `0b76537` — BINS2 analysis (N-1/N-2; `proposals/BINS2.md`, `bins2.patch`, `bins2_diag/`); `6e5aba7` — COV2 wait-state coverage runs (`run_codecov.sh`, `proposals/COV2.md`, `cov2.patch`); `71a681a` — COVLINE + COVTOG integration (14 tests; ISS/TB error-injection/TDU model; TB-only fix `scr1_memory_tb_ahb.sv`; `proposals/{INT4,COVLINE,COVTOG}.md`); prior: `171a073` — C31F + WTESTS baseline integration + FORMAL4 evidence; `7c15546` — D-01 RTL fix (`1 defect early`); `7781aa6` — D-02 RTL fix (`2 flush table`); `66c068d` — owner approval record 2026-12-22; `b91cee9` — merge `bpd` (fixed RTL); `f9eeb05` — fixed-RTL collateral; `8582d33` — interim xsim decision; `0d48c39` — owner decisions 2026-12-21; `6aa8826` — plan Rev.1.1/CO-01 approval; `8544964` — B10 integration; `6382ef0` — C31 integration; `8b25359` — pre-fix design baseline; earlier M1–M7 commits as previously recorded (history: `e08ca8d`, `0d7c20a`, `2a91266`, `1d5d84d`, `914889b`, etc.).

**Команды воспроизведения** (из корня; детали — [`proposals/INT4.md`](proposals/INT4.md) §10, [`scripts.md`](../tb/uvm/bp/docs/tb/scripts.md)):

```bash
# L2 / ISA / sweep (71a681a: 83 BPU / 56 ISA / 498 dmem / 498 imem)
./scr1/sim/build_bpu_tests.sh -o /tmp/int4_bpu
./scr1/sim/build_isa_tests.sh -o /tmp/int4_isa
./scr1/sim/bpu_l2/build_l2.sh -o /tmp/int4_l2b
./scr1/sim/bpu_l2/run_l2.sh -b /tmp/int4_l2b -t /tmp/int4_bpu
SWEEP_PATTERNS="FFFFFFFF 55555555 AAAAAAAA 7FFFFFFF FFFFFEFE 00000000" \
  ./scr1/sim/bpu_l2/run_l2_sweep.sh -b /tmp/int4_l2b -t /tmp/int4_bpu
SWEEP_IMEM=1 SWEEP_PATTERNS=FFFFFFFF \
  SWEEP_IMEM_PATTERNS="FFFFFFFF 55555555 AAAAAAAA 7FFFFFFF FFFFFEFE 00000000" \
  ./scr1/sim/bpu_l2/run_l2_sweep.sh -b /tmp/int4_l2b -t /tmp/int4_bpu
./scr1/sim/bpu_l2/run_isa.sh -b /tmp/int4_l2b -t /tmp/int4_isa
# core coverage (101), X4, CFG, CG-09, codecov, xsim codecov
TESTS_DIR=/tmp/int4_bpu PERF_TESTS_DIR=.../scr1/build/perf/tests \
  bash ./scr1/tb/uvm/core/run_cov.sh --no-build -o /tmp/int4_core -w /tmp/int4_cov
TESTS_DIR=/tmp/int4_bpu ./scr1/sim/run_x4.sh all --build --jobs 4 --out-base /tmp/x4_int4
TESTS_DIR=/tmp/int4_bpu PERF_TESTS_DIR=.../scr1/build/perf/tests ./scr1/sim/run_cfg.sh -o /tmp/int4_cfg -p 4 -j 4
BPU_TESTS_DIR=/tmp/int4_bpu CFG_SRC_ROOT=/tmp/int4_cfg ./scr1/sim/run_cfg_cg09.sh -o /tmp/int4_cg09 -p 2
TESTS_DIR=/tmp/int4_bpu ISA_DIR=/tmp/int4_isa ./scr1/sim/run_codecov.sh -o /tmp/int4_codecov --with-isa
# COV2 (0b76537): default 139 + 4 wait-state runs (=143); COV_WAIT=0 -> exactly 139
# COV_WAIT=0 ... ; COV_WAIT_TESTS=all COV_WAIT_PATTERNS="FFFFFFF0 00000000" ...
TESTS_DIR=/tmp/int4_bpu PERF_TESTS_DIR=.../scr1/build/perf/tests \
  ./scr1/sim/run_xsim_codecov.sh -o /tmp/int4_xsim_cc -w /tmp/int4_xsim_cc/work101
# formal (bounded/small-config) + FORMAL4
cd scr1/bpd_docs/formal && ./run_formal.sh && ./run_exu_formal.sh && ./run_integration.sh
# FORMAL4: scripts in scr1/bpd_docs/formal/formal4/ (see proposals/FORMAL4.md §6)
```

**Ограничения инструментов.** **COV2/BINS2:** `COV_WAIT=1` default adds 4 wait-state runs (bpu_wfi_halt/bpu_imem_err × FFFFFFF0/00000000) to the 139 default; `COV_WAIT=0` → 139; `COV_WAIT_PATTERNS`/`COV_WAIT_TESTS` configurable; debug/DM/JTAG not modeled (IFU 913/927, EXU 597/803, 18 debug expr, 152 debug toggle); no mid-run/warm reset in L2 coverage TB (1053 unreachable; `+MID_RESET_AT_CYCLE` only in UVM `tb_top.sv`); `q_full`/`discard_cnt[1:2]` structurally unreachable (router serializes; `pnd∈{0,1}`); expr 1243/1301 structurally false; toggle upper bound classification partly expert (still <90 even if all open reachable); BINS2 diagnostics use SMC without `fence.i` (outside contract; evidence only, NOT baseline). xsim 2023.2: `cover property` не исполняется (XSIM 43-4127) → процедурные счётчики; `--relax` для baseline IFU; `IMEM_STALL` работает после TB `imem_hready` fix; `+SB_FULL_TRAPS` (default off) — полное сравнение trap-потока в core UVM; error-injection `IMEM_ERR_LO/HI`, `DMEM_ERR_LO/HI` default off (env в DPI-ISS + plusargs в TB; `run_l2.sh` auto env `9000..9004` для `bpu_imem_err`/`bpu_dmem_err`); **TB-only fix** `scr1_memory_tb_ahb.sv` (pipelined SIM_IRQ read stays in DATA, preload hrdata; RTL/ISS unchanged; 10/10 + 498/498). **owner interim code coverage — xsim 2023.2 `--cc_type sbct` (run 2026-12-25: 101/101, 890 s; SCOPE 96.87/96.90/96.00/32.16%; **not rerun for COV_WAIT**; remaining debug/HDU, structural `q_full`/`discard_cnt`/1243/1301/1053, toggle structural/open; §5.3 targets proven unreachable in current scope per COV2)**. Verilator 5.055: 2-state; `--coverage-fsm` — Internal Error (`toUQuad with 4-state 1'bx`, `scr1_memory_tb_ahb.sv:55`); Verilator codecov provisional, not xsim `-cc`/MC/DC; **143/143 = 139 default (83 BPU + 56 ISA) + 4 wait-state (COV2)**. Yosys 0.71/z3 5.4.1: 2-state; unit-scope `SCR1_RAS_DEPTH`; no `sby`/other SMT; `->` in immediate assert unsupported (`!A || B`); default sizes timeout (except bounded depths in FORMAL4); **no 4-state formal tool** (4-state FV-012 blocker). Other: `bpu_stress` needs `TEST_TIMEOUT_NS=4000000` in core UVM (excluded from default; `-a` only); L1 leaf/replay and `run_perf.sh` not re-run in INT4 (RTL/TB L1 unchanged; M5 confirmed by CFG-01 row); offline `bpsim` dropped by user (out of scope); Embench/CoreMark not run; gshare off; backend FPGA core-cluster measured 2026-12-25 (`proposals/BACKEND.md`), raw utilization/power reports not preserved (regenerate ~20 min); ASIC sign-off open (no PDK/OpenSTA/SAIF).

---

## 10. Sign-off block

| Роль | Подпись | Дата | Статус |
|---|---|---|---|
| Prepared by — verification lead, SCR1 BPU | Verification BPU SCR1 | 2026-12-25 | Отчёт обновлён (baseline `0b76537`; COV2 + BINS2 on top of `71a681a`; clean regression carried from `71a681a`; **не sign-off**); D-01/D-02 fixed/verified; C31 follow-up integrated/verified with limitations; COVLINE+COVTOG integrated; COV2 integrated; BINS2 analysis; TB-only fix |
| Reviewed by — verification reviewer | — | — | **Pending** (условие (g)) |
| Design owner / project owner | — | — | **Pending** (final waiver list/tests incl. N-1/N-2 decision, C31 limitation acceptance, §5.3 target/waiver/exclusions decision, formal stronger (M4: default-unbounded/FV-016/4-state), backend ASIC sign-off (FPGA measured 2026-12-25), coverage-closing tests, release sign-off) |
| Formal engineer | — | — | **Pending** (M4 disposition: default sizes, FV-016 limitation/variant B, 4-state) |

**Заявление.** Отчёт обновлён verification lead и фиксирует фактические результаты на
**baseline `0b76537`** (branch `verif_bpd`; RTL/TB/tests unchanged == `71a681a`; RTL ==
`bpd@7c15546`+`bpd@7781aa6` == `bpd@7781aa6`; clean regression 2026-12-25 carried from
`71a681a`; [`proposals/COV2.md`](proposals/COV2.md), [`proposals/BINS2.md`](proposals/BINS2.md),
[`proposals/INT4.md`](proposals/INT4.md), [`proposals/COVLINE.md`](proposals/COVLINE.md),
[`proposals/COVTOG.md`](proposals/COVTOG.md), [`proposals/FORMAL4.md`](proposals/FORMAL4.md)):
**83 tests / 101 runs (71 plain + 30 special) / 56 ISA** — L2 **83/83**, ISA **56/56**, dmem
**498/498**, imem **498/498**, config **52/52** (CFG-01/02/09/12 83/83, CFG-13 44/44, 273 s,
`failures=0`), CG-09 **13/13 → 31/34**, coverage **101/101 → 709/962 = 73.70%** (**unchanged**;
0 closed/0 new bins), Score **86.1011**, 136 proposed/117 remaining, adjusted **85.84%**;
optional `-a`-equivalent **712/962 = 74.01%**, Score **86.2763**, CG-10 44/136, remaining 114,
adjusted **86.20%**; **COV2: codecov 143/143** (139 default = 83 BPU + 56 ISA, plus 4 additive
wait-state L2 runs; Verilator 5.055 provisional; RTL **69.51/62.80/71.31/62.55**; BPU
95.45/95.24/92.86/85.54; IFU **96.74/97.24/96.49/80.91**; EXU 98.90/98.00/91.23/83.04; scope
**97.36/97.21/94.00/83.56**; sha `41e33a26…`/`19a06684…`), xsim code coverage **101/101** (890 s;
SCOPE 96.87/96.90/96.00/32.16%; not rerun for COV_WAIT), X-sweep L1 **130/0** + core **90/90**
(74 plain + 16 special), formal bounded PASSED (leaf 59 covers/4/4; EXU d4/5 32/32, 7/7; IFU d8
17/17, 2/2; re-run unchanged) + FORMAL4 (default-size bounded PASS; fix A formally proven;
variant B proposal BMC 38/38; 4-state blocker), M5 fixed-RTL unchanged (`lfsr` 51598, `mix`
26049, `stress` 352611; CFG-01 cycles 696; aggregates 227980/580591; P01–P05 −20.67%, +stress
−24.60%); **TB-only fix** `scr1_memory_tb_ahb.sv` (pipelined SIM_IRQ read in DATA branch;
RTL/ISS unchanged; 10/10 isolated + 498/498 sweeps); **COVLINE + COVTOG integrated** (14 tests;
ISS/TB error-injection + TDU/trigger model; `+SB_FULL_TRAPS` default off); D-01/OI-11 и
D-02/OI-13 **Fixed/Closed (verified)**; C31/OI-03 follow-up **Integrated/Verified with
documented limitations** (NMI absent non-feature; debug entry/exit unreachable; MIE=1
store→IRQ timing); T-1/T-3 **integrated**; T-4 structurally unreachable (N-3 candidate); T-2
config-scoped plan; RAS check done (no architectural error; RTL unchanged); B10/TP-063/F-026
Integrated/Verified; TP-064 Implemented/Verified; RM-02 `bpsim` dropped (final);
TP-071/P06/P07/P09 out-of-scope. **BINS2:** N-1 CG-04 `rvc×p1×rviun_straddle` and N-2 CG-06
`steer_misfetch×halfword` are structurally unreachable under the contract (SMC only with
`fence.i`, D-02 fix A); SMC without `fence.i` (outside contract) removes the barrier —
diagnostics `bpu_smc_rvc_p1_nofence` hit=2, `bpu_smc_misfetch_half` hit=1 (with `fence.i`
hit=0) only in `proposals/bins2_diag/`, **NOT baseline**; N-2 rationale corrected;
recommendation: reclassify N-1/N-2 remaining→waiver — if approved: proposed 138, remaining 115,
covered 709/962 unchanged, adjusted **709/824 = 86.04%**; with N-3: **139/114/86.15%** (not
approved). **COV2 upper bounds:** §5.3 targets are **not met and proven unreachable in the
current scope** — line ≥99 impossible (M-mode max 97.36%, debug max 98.68%), toggle ≥90
impossible (M-mode max 84.14%, debug 85.63%), branch ≥98 needs all 4 debug points (M-mode
97.21%, debug max 98.60%), expr ≥95 unreachable in M-mode (max 94.14%; debug+warm reset
97.07%), FSM 100% not measured; **owner decision on target/waiver/exclusions required**.
Он **не является sign-off** и не может использоваться как подтверждение готовности релиза:
**M2 OPEN** (136 proposed / 117 remaining; waivers and CG-09 3 cross not approved; separate
revised/minimized list required; functional unchanged; W-35/W-37 covered/removed; W-33 keep
corrected rationale; **N-1/N-2 waiver candidates; N-3 candidate**); **M3 PARTIAL** (functional
scope closed with documented C31 limitations; owner acceptance of limitations + M4 formal
remain; COVLINE/COVTOG, COV2 and TB fix closed); **M4 OPEN** (default-size bounded; fix A
formally proven; variant B proposal only; default-unbounded except RAS4, FV-016
corrupt/non-SMC limitation, 4-state FV-012 and assumptions open); **M5 MET**; **M6 PARTIAL**
(codecov 143/143; **§5.3 targets proven unreachable in current scope** — line 97.36, branch
97.21, expr 94.00, toggle 83.56; FSM/MC-DC deferred; xsim 101/101 run; coverage-closing tests
partially done; remaining debug/HDU, structural `q_full`/`discard_cnt`/1243/1301/1053,
toggle structural/open; exclusions not approved; **owner §5.3 target/waiver decision
needed**); **M7 OPEN** (backend unchanged — FPGA core-cluster measured 2026-12-25
(`proposals/BACKEND.md`); ASIC synthesis/STA/power with target PDK not performed; final
clean-tree regression at release commit, review and owner sign-off not performed). Sign-off
рекомендуется **отложить** до выполнения §7.4 (b)–(g) ((a) выполнено 2026-12-21).
