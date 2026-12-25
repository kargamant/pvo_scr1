# SCR1 BPU — Verification Sign-off Checklist (M7)

| | |
|---|---|
| **Plan** | [`verification_plan.md`](verification_plan.md) Rev. 1.1 (CO-01), §12.1–12.3 |
| **Report** | [`verification_report.md`](verification_report.md) (fixed-RTL baseline, 2026-12-25) |
| **Clean-regression record** | [`proposals/FIXINT.md`](proposals/FIXINT.md) (2026-12-25, `f9eeb05`; logs `/tmp/fixint_logs/*` ephemeral) |
| **Baseline / commit** | **Fixed-RTL baseline `b91cee9` + collateral `f9eeb05`** (owner approval 2026-12-22): design `bpd@8b25359` + fixes `7c15546` (`1 defect early`, D-01) + `7781aa6` (`2 flush table`, D-02); RTL == `bpd@7781aa6` (`git diff origin/bpd..HEAD -- scr1/src` empty). Clean regression 2026-12-25: **62 BPU tests** (50 hand-written + 12 random), **77 core runs** (55 plain + 22 special; 67 unique hex = 61 non-stress + 6 benchmark), 56 ISA: L1 **9/9**; L2 **62/62**; ISA **56/56**; dmem **372/372** (6×62); imem **372/372** (6×62); X **69/69** (+L1 130/0); config matrix **52/52** (CFG-01/02/09/12 **62/62**, CFG-13 **30/30**, 206 s); CG-09 **13/13 → 31/34**; codecov **118/118** (62 BPU + 56 ISA, Verilator provisional; BPU 95.45/95.24/92.86/**50.16**, IFU 94.57/93.79/90.35/74.73, EXU 91.21/88.00/82.11/76.83, scope 93.39/91.99/87.12/64.99); coverage **707/962 = 73.49%**, Score **85.8847**, **138 proposed/117 remaining**, adjusted **85.80%** (+0 bins); optional `-a` **78/78** → **710/962 = 73.80%**, 86.0599, CG-10 44/136, remaining 114, adjusted 86.17%; formal bounded/small-config PASSED (leaf 59 covers/4/4; EXU d4/5 32/32, 7/7; IFU d8 17/17, 2/2); M5 fixed-RTL (`lfsr` 51598, `mix` 26049, `stress` 352611; P01–P05 −20.67%, +stress −24.60%). Historical C31-baseline 58/72 (`6382ef0`): 707/962, 114/114, imem 345/348 (D-01 open), matrix 58/58, X 64/64; cycle-6 `e08ca8d` 55/69; `0d7c20a` 53-test; proposal packages `d01fix`/`d02fix`/`integrated_c31` — history only |
| **Дата** | 2026-12-25 |
| **Статус** | **NOT SIGNED OFF — DO NOT SIGN OFF** |
| **Статусы (2026-12-25)** | **D-01/OI-11 — Fixed/Closed (verified)** (`7c15546`); **D-02/OI-13 — Fixed/Closed (verified)** (`7781aa6`); **M5 MET (in-scope, fixed RTL)**; **C31/OI-03** интегрирован/закрыт P2, **owner требует доработку (open follow-up)**; **B10/TP-063/F-026 Integrated/Verified (P2)**; **TP-064 Implemented/Verified** (RM-01 mutation controls; `proposals/MUT.md`); **RM-02 `bpsim` dropped (final)**; **TP-071/F-026 profile counters — out-of-scope** (owner 2026-12-21); **P06/P07/P09 — out-of-scope** (P09 partial micro sweep); **RAS check 2026-12-25: архитектурной ошибки нет (stale RAS mispredict исправляется EXU; RTL не менялся; test proposal)**; **formal — stronger required (M4 OPEN)**; **backend — FPGA core-cluster measured 2026-12-25 (`proposals/BACKEND.md`); ASIC sign-off open (no PDK/OpenSTA/SAIF) (M7 OPEN)**; **waivers — separate revised/minimized list not approved** (138 proposed/117 remaining); **code coverage — xsim flow implemented/run 2026-12-25: 77/77, `-a` 78/78; SCOPE 94.36/91.86/93.33/6.35%, FSM/MC-DC deferred (not waived)**; **M2 OPEN, M3 PARTIAL, M4 OPEN, M6 PARTIAL, M7 OPEN** |

Обозначения: `[x]` — критерий выполнен (с указанным evidence); `[ ]` — не выполнен / выполнен
частично (см. gap). «MET/PARTIAL/OPEN» — итог по разделу. Разделы отчёта указаны как `§`.
Исторические статусы pre-fix (`bpd@8b25359`) сохранены в отчёте §5.1 и `FIXINT.md` §1.

---

## M2 — Block-level closure (OPEN)

- [x] L1 leaf env: `bp_smoke` (2 568 проверок), `bp_sva_directed` (2 967 проверок), 0 mismatches — §4.1; [`environment.md`](../tb/uvm/bp/docs/environment.md)
- [x] L1 directed B02–B04/B07/B09 и random B11 (SEED=1..4) PASS; B12 1M: 12 355 091 проверка, 0 mismatches — §4.1; [`bp_tests.md`](../tb/uvm/bp/docs/tb/bp_tests.md)
- [x] L1 regression/clean run: **9/9 PASS** (8 существующих + `bp_trace_replay`) — §4.1, `FIXINT.md` §2 (`/tmp/fixint_logs/l1_*.log`, `replay_callret.log`)
- [x] Core predictor harness: 0 mismatches на обязательных программах; RM-01 сверяет BHT/BTB/IBTB/RAS, head, steer, redirect; D-01 contract (`safe`/`rvc_low` gated by `~entered_high`) и D-02 `btb_flush` обновлены — §4.1; `proposals/FIXINT.md`
- [x] SVA **37 ID** (BPU-A-001..036 + **A-037**), 0 failures в clean-регрессе; A-016 `bpu_misfetch` hits=1; A-037 suppressed=1455/steer=30112, fails=0; A-028 hold-ветка exercised; A-035 directed gap закрыт — §4.2.2, `FIXINT.md` §2
- [ ] **Functional coverage 100% бинов или одобренные waivers**: **707/962 = 73.49%** (77 прогонов; adjusted **707/824 = 85.80%**); 138 proposed waivers **не одобрены** (130 цикла 1 — вкл. 1 валидный `x_rvc_pc1_class`; 3 structural CG-09 cross; 2 CG-06 q0 head-redirect; 3 CG-04 W1/W2); **117 remaining** (CG-04 1, 06 1, 08 1, 09 19, 10 95); 3 remaining-кандидата в waiver (не proposed) — §4.2.1; [`bp_coverage.md`](../tb/uvm/bp/docs/tb/bp_coverage.md). **Owner 2026-12-21: waivers — отдельным пересмотренным/минимизированным списком (138 не утверждены)**
- [ ] **M2-цель ≥95% (CG-01..07, 09, 11..13)**: CG-01/CG-13 = 100% при принятии 5+3 waivers; CG-05 100% (8), CG-07 100% (6), CG-11 100% (5, 20/25), **CG-12 13/13 = 100%**; **CG-02 100% (77/77, 15)**, **CG-03 100% (122/122, 59)**, **CG-04 98.5% (66/67, 7)**, **CG-06 99.0% (96/97, 25)**, CG-08 97.3% (вне M2), CG-10 30.1% (вне M2; default 77-прогон **41/136**, `-a` **44/136** → 710/962, 86.0599, 114 remaining, 86.17%), CG-09 38.7% default-run / **31/34 = 91.2% config-matrix merged** (31/31 = 100% при 3 structural waivers) — ниже 95% только CG-09 default-run — §4.2.1, §4.6.2
- [ ] **Определить метрику M2** (Score vs бины) — OI-10; по бинам adjusted ≥95% при waivers — CG-01/02/03/04/05/07/11/12/13; нужно решение lead/owner — §4.2.1, §5.5

**Итог M2: OPEN.** Закрыть **117 remaining** и/или approve 138 waivers **отдельным пересмотренным/минимизированным списком** (owner 2026-12-21), либо change order по цели. CG-09 config-matrix merged 31/34 (0 reachable remaining; 3 structural — proposed waivers), но waivers не одобрены; 3 remaining-бина (`rvc×p1×rviun_straddle`, `steer_misfetch×halfword`, `imem×yes`) — кандидаты в waiver/решение владельца (D-02 fixed: `rvc×p1` — SMC-прототип не интегрирован; `halfword` SMC не снимает; `imem` timing invariant), **не proposed waivers**.

## M3 — Core-level functional closure (PARTIAL)

- [x] L2 BPU: **62/62 PASS** full-trap (`FULL_TRAPS=1`), **62/62 memory images** (1 MiB) — §4.3; [`environment.md`](../tb/uvm/bp/docs/environment.md); `FIXINT.md` §2
- [x] Состав: **50 рукописных** (13 базовых + 3 extra + 13 coverage-directed цикла 1 + 7 directed цикла 2 + 4 directed цикла 4 + `bpu_overlap_rvi` цикла 5 + `bpu_straddle_pair`/`bpu_misfetch_q4` цикла 6 + `bpu_irq_soft/ext/timer` C31 + `bpu_smc_btb`/`_cond`/`_rvclo` D-02 + `bpu_steer_rvc_misfetch` recovery) + 12 random = **62**; special `bpu_overlap_rvi_imemwait0` — §4.3; [`test_conditions.md`](../tb/uvm/bp/docs/test_conditions.md)
- [x] ISA: **56/56 PASS**, full-trap + memory, 0 mismatches (14 592 инструкции, 68 trap-записей) — §4.3; [`isa_tests.md`](isa_tests.md)
- [x] Wait-state sweep: **dmem 372/372 PASS** (6×62), **imem 372/372** full 6×62 (all 62 tests pass all 6 patterns; `bpu_overlap_rvi` 6/6; `bpu_straddle_pair`/`bpu_misfetch_q4`/C31/SMC/recovery проходят все 6); affected tests — нет; clean regression 2026-12-25 — §4.6.4, `FIXINT.md` §2; historically 345/348 (D-01 open), 315/318, 288/288
- [x] A-016 `bpu_misfetch` hits=1; A-035 directed gap закрыт (`bpu_rvclo_odd`, `A035[unaligned]=1`); B12 1M PASS (12 355 091) — §4.2.2, §4.3
- [x] Core UVM coverage-прогон: **77/77 PASS** (55 plain + 22 special; 67 уникальных hex; 0 UVM errors, 0 SVA failures, 0 mismatches; **707/962**, score **85.8847**, 138/117, adjusted 85.80%; `+0 бинов` к C31-baseline; `-a` 78/78 → 710/962, 86.0599, CG-10 44/136, 114 remaining, 86.17%) — §4.3, `FIXINT.md` §2
- [x] **C29 / CFG-14 / TP-057** — X-injection sweep `run_x4.sh` на `f9eeb05`: L1 **130/0**, core all-on **69/69** (58 plain + 11 special; 61 non-stress tests), `xfail=0`, SVA0, injection active; `/tmp/x4_fixint/summary.txt` — [`x4_xcheck.md`](x4_xcheck.md)
- [x] **C31 (OI-03, P2) — Integrated/Closed (P2; current 62/77 set):** `proposals/c31.patch` применён; ISS IRQ model + `bpu_irq_soft/ext/timer`; L2 62/62, ISA 56/56, imem/dmem 372/372, core 77/77 → 707/962 (+0 бинов), X 69/69, CFG-13 30/30; A-03 update — SIM/IPIC IRQ generation в baseline; history 58/72 — §4.3, §5.1; `C31INT_REPORT.md`
- [ ] **C31/OI-03 follow-up (owner 2026-12-21 requires доработка; OPEN):** векторный `mtvec` DUT test, модель `mtime`, прочие входы IPIC, NMI/debug/WFI/late-reset с ожидающим IRQ, детерминированность timing; IPIC line0/timing caveat — §5.1, `owner_decisions.md`
- [x] **B10 / BPU-T-B10 / TP-063 / F-026** — trace replay (P2) — **Integrated / Verified (fixed-RTL baseline `f9eeb05`; clean regression 2026-12-25):** core `+BP_TRACE` capture leaf-портов + L1 `bp_trace_replay` (outputs vs core, DUT vs RM-01 scoreboard, tables vs core; negative controls FAIL rc=1): `bpu_callret_kinds` 622 цикла — outputs **5927/0**, scoreboard **8068/0**, tables **1348 entries/2604+2604/0**; capture PASS; `+BP_TRACE_MUTATE=output` FAIL rc=1 (`out_err=1`); L1 **9/9**, core **77/77** → 707/962/85.8847/138/117/85.80% (+0 бинов), X 69/69 (+L1 130/0); history: baseline commit `8544964` (58/72: L1 9/9, core 72/72, X 64/64), full package 62/77 — `proposals/B10INT.md` — §4.3, §5.1, `FIXINT.md` §2
- [x] **TP-064 / BPU-RISK-01 — RM-01 mutation controls (Implemented/Verified):** `+BP_MODEL_MUTATE=<kind>` (negative-control only, default off; `bp_ref_pkg.sv`/`bp_pkg.sv`; `proposals/MUT.md`): per-block `bht`/`btb`/`ibtb`/`ras`/`btfn` and table-compare `table_bht`/`table_btb`/`table_ibtb`/`table_ras` — 9/9 kinds caught; independence controls PASS; default L1 9/9 PASS, core rep 3/3 PASS, +0 bins; **RM-02 offline (`bpsim`) dropped by user — final; RM-01↔RM-02 cross-model not claimed**; **TP-071/F-026 profile counters — out-of-scope** (owner 2026-12-21)
- [x] **IMEM wait-state в core** — **372/372** (6×62), `+IMEM_STALL` PASS для всех 62 тестов, `req_no_ack>0`; D-01 fixed — §4.3, §4.6.4
- [x] **D-01/OI-11 — Fixed / Closed (verified) 2026-12-22/25** (`7c15546` `1 defect early`, merged `b91cee9`; RTL == `bpd@7781aa6`): safe/rvc_low steer gated by `~entered_high`; `entered_high` under `SCR1_BP_BTB`; redirect/handshake branch; contract change approved 2026-12-22 (`safe`/`rvc_low` only when `~entered_high`; RM-01/A-012/**A-037**/FV-007/FV-014 in `f9eeb05`). Evidence: imem **372/372** (`bpu_overlap_rvi` 6/6), L2 62/62, core 77/77, A-037 fails=0, X 69/69, formal IFU d8 covers 17/17 mut 2/2; recovery `bpu_steer_rvc_misfetch` + special `bpu_overlap_rvi_imemwait0`; `proposals/FIXINT.md` §1/§2. History: pre-fix `bpd@8b25359` imem 345/348 (`bpu_overlap_rvi` 3/6), proposal `d01fix.patch` (53-set, coverage −3 бина) — §5.1
- [x] **D-02/OI-13 — Fixed / Closed (verified) 2026-12-22/25** (`7781aa6` `2 flush table`, merged `b91cee9`; RTL == `bpd@7781aa6`): BTB flush/invalidate on `fence.i` (`btb_flush_i`, priority over same-cycle write; EXU→IFU `exu2ifu_fencei`; 4 files +31/−5); contract change approved 2026-12-22; mandatory UVM model `btb_flush`, formal updates, SMC regressions `bpu_smc_btb*` 3/3 PASS. Evidence: L2 62/62, imem 372/372, core 77/77, X 69/69, formal PASSED bounded; `proposals/FIXINT.md` §1/§2. **Open (M4):** FV-016 corrupt/non-SMC target limitation (EXU target compare variant B not implemented). History: pre-fix CFG-01/06/15-03/15-21/15-22 FAIL; proposal `d02fix.patch` — §5.1
- [x] **A-028 hold-ветка** — exercised (I-side wait; `req_no_ack>0`: `bpu_safe` 473, `bpu_ras` 136/124, burst 14604; fails=0; свойство допускает next-cycle redirect/stop) — §4.2.2
- [ ] **4-state X формально не доказан** (formal 2-state; FV-012) — §4.2.2, §4.4; **owner требует сильнее**
- [x] **RAS flush на `fence.i` — проверено 2026-12-25** (`proposals/RAS_CHECK.md`): архитектурной ошибки нет; stale RAS prediction после `fence.i` исправляется EXU (`ras_hit`, `ras_miss=2`; L2 87 instr/0 mismatches, core 88/0, poison не исполняется); `ras_flush=0` (A-05/OI-09) сохранён; RTL не менялся; directed test `bpu_ras_fencei` — proposal (`ras_fencei_test.patch`), в baseline пока не добавлен; optional blanket flush не принят
- [ ] **TP-071/F-026 profile counters** — out-of-scope (owner 2026-12-21; не open-item, scope note)

**Итог M3: PARTIAL.** D-01/OI-11 и D-02/OI-13 **Fixed/Closed (verified)**; функциональное ядро
(62/62 L2, 56/56 ISA, dmem/imem 372/372, X 69/69, 77/77 core), C29/CFG-14, A-028/A-035/A-037,
C31 интегрирован/закрыт P2, B10/TP-063/F-026 интегрирован/verified, TP-064 verified, RM-02
dropped (scope). **RAS check выполнен 2026-12-25 (архитектурных ошибок нет; M3-пункт закрыт).** **Остаются:** C31/OI-03 follow-up (owner-required; **тесты/модели реализованы и провалидированы в изоляции 2026-12-25: `proposals/C31F.md` — 5 тестов, 67/67 L2, 56/56 ISA, core 17/17; в baseline не интегрированы**), формальный 4-state (M4). M3 closure не полон из-за C31 follow-up (и M4 formal).

## M4 — Formal closure (OPEN)

- [x] FV-001..006, FV-013 **PROVEN unbounded** на малых конфигурациях (BHT16/BTB8/IBTB8; RAS P_DEPTH=2/4/8; P_DEPTH=2 — артефакт Yosys) — §4.4; [`formal/REPORT.md`](formal/REPORT.md)
- [x] Re-run 2026-12-25 (`f9eeb05`): leaf **59 covers** (BHT 11 + BTB 10 + IBTB 8 + RAS2/4/8 10 each), mutations **4/4 CAUGHT**; IFU BMC d8 covers **17/17** depth 10, mutations **2/2 CAUGHT** (`rvclo_nosteer`, `safe_ends_position`); EXU BMC d4/d5 covers **32/32**, mutations **7/7 CAUGHT**; PASSED bounded/small-config — `/tmp/fixint_logs/formal_{leaf,exu,ifu}.log`, `FIXINT.md` §2
- [x] Target IFU FV-007/008/009(IFU)/011/014 **BOUNDED PASS depth 6..10** (A-env-1..7; covers 17/17); FV-014 extended (SAFE/RVCLO/STRADDLE commit, EXU>commit) — §4.4
- [x] Depth-8 контрпример закрыт как artifact (A-env-7); F18 counterexample — excluded config (A-02/OI-02) — §4.4, §5.2
- [x] FV-012 partial: leaf reset PROVEN (2-state) + IFU reset bounded + EXU reset bounded — §4.4
- [x] **FV-010** (EXU/training) — **BOUNDED PASS** (EXU harness BMC depth 4/5; covers **32/32**; **7/7** mutations; не unbounded) — §4.4
- [x] **EXU-сторона FV-009 / F-018 / F-019** — BOUNDED PASS depth 4/5 — §4.4
- [ ] **default sizes** BHT 1024 / BTB 256 / IBTB 64 (малые конфигурации, таймауты z3); параметрический аргумент — **owner 2026-12-21 требует сильнее** — §4.4
- [ ] **FV-016 target-mismatch direct-BTB** — bounded coherent learning PROVEN + limitation witness (EXU не сравнивает corrupt/non-SMC direct target); **не закрыт** — design limitation/owner decision BPU-A-025/F-016; SMC+`fence.i` путь закрыт D-02 fix, но limitation остаётся; **owner требует снять** — §4.4
- [ ] **FV-014 unbounded/GSHARE/независимая модель классов**; 4-state X formal (FV-012); unbounded/k-induction для IFU/EXU или обоснование bound — §4.4
- [ ] **Approval assumptions** A-env-1..7 / A-exu-1..5 на ревью — §4.4

**Итог M4: OPEN.** Re-run 2026-12-25 PASSED bounded/small-config (leaf 59 covers, mut 4/4;
EXU d4/d5 32/32, 7/7; IFU d8 17/17, 2/2); FV-016 coherent learning + limitation (не закрыт);
**owner 2026-12-21 требует сильнее:** штатные размеры, снять FV-016 limitation (EXU target
compare), 4-state; unbounded/FV-014/GSHARE и assumptions остаются — M4 sign-off не готов.

## M5 — Performance closure (MET in-scope)

- [x] **Fixed-RTL baseline** (CFG-01 row confirmed in clean regression 2026-12-25; `/tmp/fixint_logs/cfg.log`; `FIXINT.md` §4; [`performance.md`](performance.md) §4): P01–P05 + `bpu_stress`: Δcycles **−20.67%** (P01–P05), **−24.60%** (+stress); `lfsr` **51598** (−15.62%), `mix` **26049** (−15.54%), `stress` **352611** (−26.94%); `loops` 30374 (−31.36%), `pattern` 23536 (−27.54%), `callret` 36915 (−17.53%), `sort` 59508 (−19.46%); IPC 0.615→0.775 / 0.622→0.825; MPKI 61.8/61.9; direction accuracy 77.3%/77.7% vs 29.6%/27.5% always-NT; 7/7 workload'ов быстрее; M5 re-run не требовался (RTL identical measured fixed RTL)
- [x] P08 BPU-off: build-local 7 макросов, repo RTL не тронут; RVFI/memory/ISS идентичны; детерминизм — §4.5
- [x] CFG-09 (128/64/64/4) == CFG-01 на 7 microbenchmark (sweet spot); CFG-11 (4096) == CFG-01 — §4.6.1
- [x] Claims `bpd_docs/` честно помечены как не воспроизведённые/не подтверждённые (Embench −5.38/−6.32%, 87.9%, BHT4096 −2.9%, CoreMark/кремний) — §4.5, `performance.md` §7
- [ ] **CFG-12 queue-2** (+13.81% на p05_lfsr vs CFG-02; против CFG-Q2OFF all agg −10.50%) — waiver/decision не одобрены — §4.6.1, §5.3
- [ ] **P06/P07/P09 out-of-scope** (owner 2026-12-21; P09 partial micro sweep CFG-01/02/09/10/11/12); **CG-10** 41/136 в default 77-прогоне (`-a` 44/136 → 710/962, 86.0599, 114 remaining, 86.17%; off-union 59/136 historical, не перезапускался) — §4.5

**Итог M5: MET (in-scope, fixed RTL).** CFG-12 decision и P09-оговорка — открыты; backend
FPGA core-cluster измерен 2026-12-25 (`proposals/BACKEND.md`), ASIC sign-off открыт (M7).

## M6 — Coverage closure (PARTIAL)

- [x] Config matrix **52/52 конфигурации build+smoke PASS** (fixed RTL `f9eeb05`, clean regression 2026-12-25, 206 s, `failures=0`, `micro_bad=0`, `repeat_match=yes`): CFG-01/02/09/12 **62/62**, CFG-13 **30/30** RVC-free, прочие 10/10, CFG-15 **37×6/6**; CFG-16 excluded (F18) — `/tmp/fixint_logs/cfg.log`, `/tmp/fixint_cfg/`; [`config_matrix.md`](config_matrix.md)
- [x] CFG-12 queue2 anomaly триажирована (queue-depth effect, не BPU-регрессия) — §4.6.1
- [x] Code coverage flow: **118/118 L2 PASS** (**62 BPU + 56 ISA**, fixed RTL, Verilator 5.055 provisional): BPU line 95.45 / branch 95.24 / expr 92.86 / toggle **50.16**; IFU 94.57/93.79/90.35/74.73; EXU 91.21/88.00/82.11/76.83; scope 93.39/91.99/87.12/64.99; vs C31-baseline **+1 line/+1 branch/+6 expr/+28 toggle**; `uncovered.txt` sha256 `abdb8455…`, `uncovered_toggle.txt` `7d5f6ef2…` — §4.6.3; [`code_coverage.md`](code_coverage.md); `/tmp/fixint_logs/codecov.log`
- [ ] **CG-09 31/34** config-matrix merged (13/13 PASS, `failures=0`; 3 structural cross bin — proposed waivers, **не одобрены**; default-run 12/34) — §4.6.2, §5.3; `/tmp/fixint_logs/cg09.log`
- [ ] **Code-coverage targets §5.3**: BPU toggle **50.16%** < 90%; IFU 74.73% toggle; EXU expr 82.11/toggle 76.83; scope expr 87.12/toggle 64.99 — **не met** — §4.6.3
- [x] **Interim xsim 2023.2 (`--cc_type sbct`) code-coverage flow реализован и прогнан 2026-12-25** (`scr1/sim/run_xsim_codecov.sh`, `proposals/XSIM_COV.md`): default 77/77, `-a` 78/78; SCOPE statement 94.36 / branch 91.86 / condition 93.33 / toggle bits 6.35% (BPU 92.86/94.74/100/2.77; IFU 95.80/93.44/97.96/47.44; EXU 93.33/88.78/71.43/51.29); определения xsim отличаются от Verilator; §5.3 targets не met.
- [ ] **FSM/MC-DC не измерены** (инструмент позже, deferred, не waiver); тесты на закрытие пробелов (toggle/condition/FSM/MC-DC) ещё не добавлены.
- [ ] **Waiver/exclusion-файл не утверждён**; **отдельный пересмотренный список подготовлен 2026-12-25** (`proposals/WAIVERS_REVIEW.md`, `WAIVERS_LIST.md`, `REMAINING_117.md`: 0 устаревших; 118 keep / 11 reclassify / 9 drop→test; рекомендация 129 (−9) или 131; T-1/T-3/T-4 реализованы/провалидированы в изоляции (`WTESTS.md`; T-1 closes 2 bins; T-3/T-4 non-reachable), T-2 — план; не интегрированы; текущие 138/117 остаются не утверждены) — §5.3, §4.6.3
- [x] **CFG-14** (4-state xsim) выполнен: `run_x4.sh` all-on **69/69**, X-монитор, 58 plain + 11 special (61 non-stress tests), `xfail=0`, SVA0; формальный 4-state open — §4.6.1, [`x4_xcheck.md`](x4_xcheck.md); **CFG-15** — 6 directed ×37
- [ ] **P09 full** — out-of-scope (owner 2026-12-21; micro sweep в matrix) — §4.5

**Итог M6: PARTIAL** (2026-12-25: xsim flow implemented/run; FSM/MC-DC tool позже — deferred; waiver review подготовлен, не утверждён; T-1 waiver-closure test closes 2 bins in isolation (`proposals/WTESTS.md`: 709/962 on 64-test run; not integrated); T-3/T-4 non-reachable rationales; coverage-closing tests pending). Fixed RTL: matrix 52/52 (62/62; CFG-13 30/30),
CG-09 13/13 → 31/34, codecov 118/118 (provisional), X-sweep 69/69. Code-coverage targets не
закрыты; waivers/exclusions не утверждены; xsim flow прогнан (77/77, `-a` 78/78), тесты на закрытие пробелов ещё не добавлялись.

## M7 — Release sign-off (OPEN)

- [x] Отчёт [`verification_report.md`](verification_report.md), checklist и [`proposals/FIXINT.md`](proposals/FIXINT.md) подготовлены/обновлены (2026-12-25) — §4.7
- [x] A-02/F18 recorded; **CO-01 owner sign-off approved 2026-12-21** (plan Rev. 1.1 + CO-01 + RU copy); RTL fixes + contract changes **approved 2026-12-22**; owner decisions 2026-12-21/22 logged in [`owner_decisions.md`](owner_decisions.md) — §5.1, §7.4
- [x] **Clean regression on fixed-RTL baseline** (`b91cee9`+`f9eeb05`, 2026-12-25; `proposals/FIXINT.md`): all executed gates PASS (L1 9/9, L2 62/62, ISA 56/56, dmem/imem 372/372, X 69/69, CFG 52/52, CG-09 13/13 → 31/34, codecov 118/118, coverage 77/77 → 707/962/85.8847/138/117/85.80%, `-a` 78/78 → 710/962/86.0599/44/136/114/86.17%, formal PASSED bounded, M5 fixed-RTL)
- [x] **D-01/OI-11 и D-02/OI-13 — Fixed/Closed (verified)** (RTL `7c15546`/`7781aa6`, merge `b91cee9`, collateral `f9eeb05`; deviations contract changes approved 2026-12-22; §5.1, `FIXINT.md`)
- [x] **C31/OI-03** интегрирован/закрыт P2; **B10/TP-063/F-026** Integrated/Verified (P2); **TP-064** Implemented/Verified (RM-01 mutation controls; `proposals/MUT.md`); **RM-02 `bpsim` dropped (final)**; **TP-071 profile counters, P06/P07/P09 — out-of-scope** (owner 2026-12-21)
- [ ] **M2 closure** — approve/close 138 proposed waivers **отдельным пересмотренным/минимизированным списком** + close 117 remaining, или change order по M2-цели; решить OI-10 metric и 3 remaining-кандидата — §7.4(b)
- [ ] **C31/OI-03 follow-up** (owner 2026-12-21): **тесты/модели реализованы и провалидированы в изоляции 2026-12-25 (`proposals/C31F.md`: 5 тестов, 67/67 L2, 56/56 ISA, core 17/17, X 5/5; NMI отсутствует; debug entry/exit недостижим в TB; store→IRQ MIE=1 limitation); в baseline не интегрированы** — §5.1, §7.4(e)
- [x] **RAS check на `fence.i`** — выполнено 2026-12-25 (`proposals/RAS_CHECK.md`): архитектурной ошибки нет; stale RAS prediction исправляется EXU (`ras_hit`, `ras_miss=2`); RTL не менялся; test `bpu_ras_fencei` — proposal (не в baseline); A-05/OI-09 `ras_flush=0` сохранён — §5.1/§5.4
- [ ] **M4 disposition (owner требует сильнее):** default sizes/parametric argument, 4-state (FV-012), unbounded/bound justification, **снять FV-016 limitation (EXU target compare)**, FV-014 unbounded/GSHARE, approve assumptions — §7.4(c)
- [ ] **M6 disposition:** §5.3 targets / FSM-MC-DC / interim xsim flow (`--cc_type sbct`) + tests + separate revised/minimized exclusions; CG-09 3 structural waivers — §7.4(d)
- [x] **Backend FPGA core-cluster (Vivado 2023.2 post-route, `scr1_top_axi`, Nexys4DDR 30 MHz, fixed vs pre-fix)** — выполнен 2026-12-25 (`proposals/BACKEND.md`: LUT 13824 vs 14060, FF 7738 vs 7756, WNS +2.578 vs +1.664 ns, power 0.126 vs 0.128 W vectorless; durable Vivado/Yosys логи)
- [ ] **Backend ASIC sign-off (synthesis/STA/power с целевой PDK/SAIF)** — owner 2026-12-21: required; **открыт** (нет PDK/OpenROAD/OpenSTA/power-инструментов/SAIF; FPGA ≠ ASIC) — §5.4, `proposals/BACKEND.md` §7
- [ ] **Final clean-tree regression** на release commit (после оставшихся работ; текущая clean-регрессия на `f9eeb05` PASS) — §7.4(f)
- [ ] **Report review** + baseline документов на release-хеше — §7.4(g)

**Итог M7: OPEN. Sign-off recommendation: DO NOT SIGN OFF.** D-01/D-02 fixed/verified и
clean-регрессия на `f9eeb05` пройдена; открыты M2, M4, M6, M7 (backend ASIC sign-off
(FPGA core-cluster measured 2026-12-25), C31 follow-up, waivers list, tests/FSM-MC-DC,
final release regression).

---

## Open waivers / remaining / approvals

| Пункт | Кол-во / статус | Кто утверждает | Evidence |
|---|---|---|---|
| Proposed functional waivers | **138** (130 цикла 1 — вкл. 1 валидный `x_rvc_pc1_class`; 3 structural CG-09 cross; 2 CG-06 q0 head-redirect; 3 CG-04 W1/W2), **не одобрены**; owner 2026-12-21: отдельный пересмотренный/минимизированный список | verification lead + design owner (§5.5/§12.3) | [`bp_coverage.md`](../tb/uvm/bp/docs/tb/bp_coverage.md) |
| Remaining functional bins | **117** default 77-прогон (CG-04 1, 06 1, 08 1, 09 19, 10 95; CG-01/02/03/05/07/11/12/13 — 0); CG-09 config-matrix merged: 0 reachable remaining (3 structural → proposed waivers). **3 remaining-кандидата в waiver (не proposed; D-02 fixed):** CG-04 `rvc×p1×rviun_straddle` (SMC-прототип не интегрирован), CG-06 `steer_misfetch×halfword` (SMC не снимает), CG-08 `imem×yes` (timing invariant); `-a` 114 remaining | lead / тестировщики / design owner | [`bp_coverage.md`](../tb/uvm/bp/docs/tb/bp_coverage.md), `FIXINT.md` §2 |
| OI-12 / cycle-6 directed-тесты | **Integrated** (cycle 6 `e08ca8d`; `bpu_straddle_pair`, `bpu_misfetch_q4`; 707/962, 117 remaining, 138 waivers; recovery restored 3 bins; `-a` 710/962, 114 remaining, 86.17%) | closed | [`bp_coverage.md`](../tb/uvm/bp/docs/tb/bp_coverage.md), `FIXINT.md` |
| Code-coverage exclusions/waivers | не оформлены/не утверждены; owner 2026-12-21: отдельный пересмотренный/минимизированный список; **review подготовлен 2026-12-25: 118 keep/11 reclassify/9 drop→test, рекомендовано 129/131, не утверждено**; interim xsim flow implemented/run 2026-12-25 (77/77, `-a` 78/78) | lead + design owner | [`code_coverage.md`](code_coverage.md) |
| **D-02/OI-13** | **Fixed / Closed (verified)** — `7781aa6`, merged `b91cee9`, collateral `f9eeb05`; BTB flush on `fence.i`, UVM model `btb_flush`, SMC 3/3 PASS, L2 62/62, imem 372/372, core 77/77, X 69/69, formal PASSED bounded. Open M4 item: FV-016 corrupt/non-SMC limitation | closed (lead); FV-016 — formal/design owner | [`verification_report.md`](verification_report.md) §5.1; `FIXINT.md` §1 |
| **D-01/OI-11** | **Fixed / Closed (verified)** — `7c15546`, merged `b91cee9`, collateral `f9eeb05`; safe/rvc_low gated by `~entered_high`, A-037, contract approved 2026-12-22; imem 372/372 (`bpu_overlap_rvi` 6/6), L2 62/62, core 77/77, X 69/69, formal IFU d8 covers 17/17 | closed (lead) | [`verification_report.md`](verification_report.md) §5.1; `FIXINT.md` §1 |
| **C31/OI-03 follow-up** | **OPEN** (owner 2026-12-21 requires доработка): vectored `mtvec` DUT тест, `mtime` model, other IPIC inputs, NMI/debug/WFI/late-reset с pending IRQ, deterministic timing | design owner + verification | [`verification_report.md`](verification_report.md) §5.1; `owner_decisions.md` |
| **RAS flush на `fence.i`** | **Checked 2026-12-25 — архитектурной ошибки нет** (stale RAS prediction исправляется EXU; RTL не менялся; test proposal `bpu_ras_fencei`); A-05/OI-09 `ras_flush=0` сохранён | verification done; owner decision: add test/flush? | [`verification_report.md`](verification_report.md) §5.1/§5.4 |
| **Backend** | **FPGA core-cluster measured 2026-12-25 (`proposals/BACKEND.md`); ASIC sign-off OPEN** — ASIC synth/STA/power с целевой PDK не выполнялись (нет PDK/OpenSTA/SAIF); owner 2026-12-21: обязательны для sign-off | design owner + verification | `proposals/BACKEND.md` |
| **Formal (M4)** | **OPEN** — bounded/small-config PASSED (leaf 59 covers/4/4; EXU 32/32, 7/7; IFU 17/17, 2/2); owner требует сильнее: default sizes, снять FV-016 limitation, 4-state, FV-014 unbounded/GSHARE, assumptions | formal engineer + lead + design owner | [`formal/REPORT.md`](formal/REPORT.md); `FIXINT.md` §5 |
| **Code coverage closure (M6)** | **OPEN/PARTIAL** — 118/118, targets §5.3 не met (toggle BPU 50.16; IFU/EXU/scope); FSM/MC-DC deferred (tool позже, не waiver); interim xsim `--cc_type sbct` прогнан 2026-12-25 (77/77, `-a` 78/78; SCOPE 94.36/91.86/93.33/6.35%); тесты на закрытие пробелов ещё не добавлены | lead + L1/L2 + design owner | [`code_coverage.md`](code_coverage.md); `FIXINT.md` §3 |
| CFG-12 queue-2 performance limitation | waiver candidate, не одобрен | lead + design owner | [`config_matrix.md`](config_matrix.md) §3.5 |
| CO-01 owner approval | **approved 2026-12-21** (Rev. 1.1 + CO-01 + RU copy); RTL fixes/contracts **approved 2026-12-22**; later decisions in `owner_decisions.md` | project owner | [`verification_plan.md`](verification_plan.md) §0.2.1 |
| A-05/OI-09 RAS check | **checked 2026-12-25 (no architectural error; stale RAS mispredict corrected by EXU; RTL unchanged); test proposal; optional blanket flush not adopted** | verification done; owner decision on test/flush | [`verification_plan.md`](verification_plan.md) §2.8 |
| F18/A-02/OI-02 | excluded/recorded | design owner | [`verification_plan.md`](verification_plan.md) §2.8 |
| B10 / TP-063 trace replay | **Integrated / Verified (P2; fixed-RTL baseline `f9eeb05`):** L1 9/9, replay 622 цикла (5927/0, 8068/0, 2604+2604/0), negative control FAIL rc=1, core 77/77 → 707/962/+0 бинов, X 69/69; history `8544964` (`B10INT.md`) | verification | `proposals/B10INT.md`; `FIXINT.md` §2 |
| **TP-064 / BPU-RISK-01 RM-01 mutation controls** | **Implemented / Verified (P1):** 9/9 kinds caught; independence controls PASS; default off; +0 bins; **RM-02 `bpsim` dropped (final); cross-model not claimed** | verification | [`verification_report.md`](verification_report.md) §2.3; `proposals/MUT.md` |
| **TP-071 / F-026 profile counters** | **Out of scope** (owner 2026-12-21); P06/P07/P09 out of scope | owner | `owner_decisions.md` |

---

## Что нужно для перевода пунктов в `[x]`

1. **M2:** approve/отклонить 138 waivers **отдельным пересмотренным/минимизированным списком**
   (owner 2026-12-21: проверить необходимость всех 138 и сократить) + закрыть **117 remaining**
   (или change order); подтвердить метрику (бины vs Score, OI-10); решить 3 remaining-кандидата
   (`rvc×p1×rviun_straddle`, `steer_misfetch×halfword`, `imem×yes`).
2. **M3:** закрыть **C31/OI-03 follow-up** (векторный `mtvec` DUT test, модель `mtime`, прочие
   входы IPIC, NMI/debug/WFI/late-reset с pending IRQ, детерминированность timing);
   RAS check на `fence.i` выполнен 2026-12-25 (архитектурной ошибки нет); формальный 4-state — M4. D-01/OI-11 и
   D-02/OI-13 уже Fixed/Closed (verified); B10/TP-063, TP-064 закрыты; RM-02 dropped; TP-071
   out-of-scope.
3. **M4:** выполнить требования owner 2026-12-21 — default sizes/параметрический аргумент,
   снять FV-016 limitation (EXU target compare), 4-state (FV-012), FV-014 unbounded/GSHARE,
   обоснование bound/unbounded, утвердить assumptions A-env-1..7/A-exu-1..5.
4. **M5:** одобрить CFG-12 waiver/decision; зафиксировать P06/P07/P09 out-of-scope (P09 partial).
5. **M6:** interim **xsim 2023.2 `--cc_type sbct`** flow реализован/прогнан 2026-12-25 (77/77, `-a` 78/78); добавить тесты на закрытие покрытия (toggle/IFU/EXU/scope), пересмотреть/минимизировать исключения (review подготовлен 2026-12-25);
   FSM/MC-DC — инструмент позже (deferred, не waiver); закрыть CG-09 (3 structural waivers).
6. **M7:** backend FPGA-измерения выполнены 2026-12-25 (`proposals/BACKEND.md`: `scr1_top_axi`, Nexys4DDR, 30 MHz; fixed vs pre-fix LUT 13824 vs 14060, FF 7738 vs 7756, WNS +2.578 vs +1.664 ns, power 0.126 vs 0.128 W vectorless; FPGA core-cluster only, не ASIC; ASIC PDK/OpenSTA/SAIF отсутствуют); после закрытия owner-required работ —
   финальная clean-tree регрессия на release commit, review отчёта/checklist, baseline
   документов на release-хеше и owner sign-off.

**Итог: NOT SIGNED OFF.** Отчёт и checklist фиксируют фактическое состояние на 2026-12-25;
sign-off рекомендуется отложить до выполнения условий (b)–(g) отчёта §7.4 ((a) выполнено
2026-12-21).
