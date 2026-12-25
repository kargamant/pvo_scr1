# SCR1 Branch Prediction Unit — Verification Report (M7)

| | |
|---|---|
| **Document ID** | `SCR1-BPU-VR-001` |
| **Plan** | [`verification_plan.md`](verification_plan.md) Rev. 1.1 (change order CO-01) |
| **Design baseline** | `bpd@8b25359` (BTFN/BHT/BTB/IBTB/RAS + IFU/EXU integration); **fixed RTL baseline: `bpd@7c15546` (`1 defect early`) + `bpd@7781aa6` (`2 flush table`)** — merged into the verification branch by `b91cee9`; RTL in `f9eeb05` == `bpd@7781aa6` (`git diff origin/bpd..HEAD -- scr1/src` empty); owner approved the RTL fixes and contract changes 2026-12-22 |
| **Verification commit** | **Fixed-RTL baseline `b91cee9` + collateral `f9eeb05` (clean regression 2026-12-25; [`proposals/FIXINT.md`](proposals/FIXINT.md)):** **62 BPU tests** (50 hand-written + 12 random), **77 core runs** (55 plain + 22 special; **67 unique hex** = 61 non-stress + 6 benchmark), 56 ISA: L1 **9/9** (8 + `bp_trace_replay`; capture/replay PASS, negative control FAIL rc=1), L2 **62/62**, ISA **56/56**, dmem **372/372** (6×62), imem **372/372** (6×62), X-sweep L1 **130/0** + core **69/69**, config matrix **52/52** (CFG-01/02/09/12 62/62, CFG-13 30/30, 206 s), CG-09 **13/13 → 31/34**, code coverage **118/118** (62 BPU + 56 ISA, Verilator 5.055 provisional: BPU 95.45/95.24/92.86/50.16, IFU 94.57/93.79/90.35/74.73, EXU 91.21/88.00/82.11/76.83, scope 93.39/91.99/87.12/64.99), core coverage **77/77 → 707/962 = 73.49%, score 85.8847, 138 proposed/117 remaining, adjusted 85.80% (+0 bins)**, optional `-a`: **78/78**, 68 hex, **710/962 = 73.80%**, Score **86.0599**, CG-10 44/136, remaining 114, adjusted **86.17%**; formal PASSED bounded/small-config (leaf 59 covers, mut 4/4; EXU d4/d5 covers 32/32, mut 7/7; IFU d8 covers 17/17 depth 10, mut 2/2); M5 fixed-RTL confirmed (lfsr 51598, mix 26049, stress 352611; P01–P05 −20.67%, +stress −24.60%). **Исторические:** C31-baseline 58/72 (`6382ef0` + docs `8dd7e73`/`1716dfd`/`de1ee28`/`0e5f86b`): 707/962, 114/114, imem 345/348 (D-01 open), matrix 52/52 (58/58), CG-09 31/34; cycle-6 `e08ca8d` 55/69; `0d7c20a` 53-test; `2a91266`/`48b93a4`; 48-test `9232b25`; proposal validation (`d01fix`, `d02fix`, `combined`, `integrated_c31` 62/77) — history only |
| **Result commits** | `7c15546` — D-01 RTL fix (`1 defect early`); `7781aa6` — D-02 RTL fix (`2 flush table`); `66c068d` — owner approval record (2026-12-22); `b91cee9` — merge fixed RTL into verification branch; `f9eeb05` — fixed-RTL collateral (reference model, A-037/A-012, formal harnesses, 4 tests, special `bpu_overlap_rvi_imemwait0`, scripts). Ранее: L2/ISA `484eee4`; coverage round1 `84a2577`; M5 `17910f6`/`4d5a0a1`; config/codecov `84a2577`/`c32c8bf`; M6 fixes `45a8d88`; formal retriage `fd739c4`; M7 report `eddb118`; CG-09 `a5a8128`; formal EXU `e733db5`; coverage round2/A-035 `0e6c52c`; formal sync `b15de4d`; M6 48-test re-run `9232b25`; I-side TB fix/A-028 `1d5d84d`; C29/CFG-14 X-sweep `914889b`; reviewer-9 fixes `2e8b8ff`; цикл 4/5 coverage closure `2a91266`; M6/C29 re-run на 53-тестовом наборе `0d7c20a`; cycle-6 re-run `e08ca8d`; `afad928` — D-02 triage docs; `6382ef0` — C31 integration data/tests; `8dd7e73`/`1716dfd`/`de1ee28`/`0e5f86b` — C31 re-baseline docs; `2f05e69` — proposal package docs (historical) |
| **Date / Status** | 2026-12-25 / **NOT READY FOR SIGN-OFF** (**D-01/OI-11 и D-02/OI-13 — Fixed/Closed (verified)**; **C31/OI-03** интегрирован/закрыт P2, **owner требует доработку** (open follow-up); **B10/TP-063/F-026 Integrated/Verified (P2)**; **TP-064 Implemented/Verified (RM-01 mutation controls)**; **RM-02 offline (`bpsim`) dropped — final**; **TP-071/F-026 profile counters — out-of-scope**; **P06/P07/P09 — out-of-scope** (P09 partial micro sweep); **RAS flush — checked 2026-12-25 (architectural correctness verified; stale RAS mispredict corrected by EXU; no RTL change; test proposal)**; **formal — stronger required** (M4 open); **backend — FPGA core-cluster measured 2026-12-25 (`proposals/BACKEND.md`); ASIC sign-off open (no PDK/OpenSTA/SAIF)**; **waivers — separate revised/minimized list prepared, not approved** (138 proposed/117 remaining; review 118 keep/11 reclassify/9 drop→test); **code coverage — interim xsim flow implemented/run (77/77, `-a` 78/78; SCOPE 94.36/91.86/93.33/6.35%); FSM/MC-DC deferred**; M5 MET fixed-RTL; M2/M4/M7 open; M6 PARTIAL; M3 PARTIAL (C31 follow-up)) |
| **Prepared by** | Verification lead, SCR1 BPU |

> **Verdict: NOT READY FOR SIGN-OFF.** Clean regression on the **fixed-RTL baseline**
> `b91cee9` + collateral `f9eeb05` (2026-12-25; [`proposals/FIXINT.md`](proposals/FIXINT.md),
> logs `/tmp/fixint_logs/*`): all executed gates **PASS** — L1 9/9, L2 **62/62**, ISA **56/56**,
> dmem **372/372**, imem **372/372**, X-sweep **69/69** (+L1 130/0), CFG **52/52**
> (CFG-01/02/09/12 62/62, CFG-13 30/30, 206 s), CG-09 **13/13 → 31/34**, codecov **118/118**,
> core **77/77 → 707/962 = 73.49%**, Score **85.8847**, **138 proposed/117 remaining**,
> adjusted **85.80%** (+0 bins), optional `-a` **78/78 → 710/962 = 73.80%**, Score **86.0599**,
> CG-10 44/136, remaining 114, adjusted 86.17%; formal **PASSED** bounded/small-config
> (leaf 59 covers, mut 4/4; EXU d4/d5 covers 32/32, mut 7/7; IFU d8 covers 17/17, mut 2/2);
> M5 fixed-RTL confirmed (`lfsr` 51598, `mix` 26049, `stress` 352611; P01–P05 −20.67%,
> +stress −24.60%).
>
> **D-01/OI-11 — Fixed / Closed (verified).** RTL fix `7c15546` (`1 defect early`), merged by
> `b91cee9`; contract change (`safe`/`rvc_low` steer only when `~entered_high`; RM-01/A-012/
> **A-037**/FV-007/FV-014) approved by owner 2026-12-22 and integrated in `f9eeb05`; `imem`
> **372/372** (`bpu_overlap_rvi` 6/6); A-037 hits suppressed=1455 (12 runs) / steer=30112
> (43 runs), fails=0 across 77 coverage runs.
> **D-02/OI-13 — Fixed / Closed (verified).** RTL fix `7781aa6` (`2 flush table`; BTB flush on
> `fence.i`, flush priority over training write), merged by `b91cee9`; mandatory UVM model
> `btb_flush` and formal harness updates in `f9eeb05`; `bpu_smc_btb`, `bpu_smc_btb_cond`,
> `bpu_smc_btb_rvclo` 3/3 PASS; L2 62/62, imem 372/372, core 77/77.
>
> **История (pre-fix baseline, до 2026-12-22):** `bpd@8b25359` содержал оба дефекта
> (D-01: imem 345/348, `bpu_overlap_rvi` 3/6; D-02: CFG-01/06/15-03/15-21/15-22 FAIL).
> Proposal-фиксы (`d01fix.patch`, `d02fix.patch`, `combined*.patch`) и прогоны на
> C31-baseline 58/72 / full proposal 62/77 (`proposals/D01_FIX.md`, `D02_FIX.md`,
> `COMBINED.md`, `RECOVERY.md`, `INTEGRATED_C31.md`) — historical validation; подробности
> сохранены в §5.1.
>
> **Owner-required open items (2026-12-21):** **C31/OI-03 доработка** (векторный `mtvec`,
> модель `mtime`, прочие входы IPIC, NMI/debug/WFI/late-reset с ожидающим IRQ,
> детерминированность timing); **RAS flush на `fence.i`** — **проверено 2026-12-25**: архитектурной ошибки нет (stale RAS prediction исправляется EXU по `ras_hit`; `ras_miss=2`; RTL не менялся; directed test `bpu_ras_fencei` — proposal; optional blanket flush не принят; [`proposals/RAS_CHECK.md`](proposals/RAS_CHECK.md)); **формальные —
> сильнее** (штатные размеры, снять FV-016 limitation, 4-state); **backend** (синтез/timing/
> area/power) — **FPGA core-cluster измерен 2026-12-25 (`proposals/BACKEND.md`); ASIC sign-off открыт (нет PDK/OpenSTA/SAIF)**; **waivers** — отдельный пересмотренный/минимизированный список
> **подготовлен** (`proposals/WAIVERS_REVIEW.md`, `WAIVERS_LIST.md`, `REMAINING_117.md`: 0 устаревших; 118 keep / 11 reclassify / 9 drop→test; рекомендация 129 (−9) или 131; **не утверждены**, текущие 138/117 остаются; T-1/T-3/T-4 реализованы/проанализированы в изоляции (`proposals/WTESTS.md`: T-1 closes 2 bins; T-3/T-4 non-reachable), T-2 — план; не интегрированы); **код-покрытие** — interim **xsim** (`--cc_type sbct`) **flow реализован и прогнан 2026-12-25** (default 77/77, `-a` 78/78; SCOPE 94.36/91.86/93.33/6.35% toggle bits; [`proposals/XSIM_COV.md`](proposals/XSIM_COV.md)); FSM/MC-DC не измеряются — инструмент позже (deferred, не waiver); тесты на закрытие пробелов ещё не добавлены;
> TP-071/F-026 profile counters, P06/P07/P09 — out-of-scope; `bpsim` dropped (final).
>
> **2026-12-25 round-25 proposals (not in baseline):** C31 follow-up tests+models validated in isolation (`proposals/C31F.md`; 67/67 L2, 56/56 ISA, core 17/17; baseline remains 62/77); waiver-closure T-1 closes 2 CG-13 bins on 64-test run (709/962, 86.1011; `proposals/WTESTS.md`; if T-1 integrated waivers 138→136, +N-3 →137; T-3 kept/removed → 64/80 or 63/78); T-3/T-4 non-reachable rationales (W-33/N-3); backend FPGA measurements fixed vs pre-fix (`proposals/BACKEND.md`: LUT 13824 vs 14060, FF 7738 vs 7756, WNS +2.578 vs +1.664 ns @30 MHz, power 0.126 vs 0.128 W vectorless; FPGA core-cluster only, not ASIC).
>
> **Итог:** функциональные фиксы D-01/D-02 verified, M5 MET (in-scope); **M3 PARTIAL**
> (C31 follow-up; RAS check completed; formal 4-state — M4), **M2 OPEN**, **M4 OPEN**, **M6 PARTIAL**,
> **M7 OPEN**; final clean-tree release regression, review и sign-off не выполнялись.
> Отчёт **не является sign-off**.


---

## 1. Executive summary

| Область | Фактический результат | Статус |
|---|---|---|
| L1 leaf env | `bp_smoke` 2 568 / `bp_sva_directed` 2 967 проверок, 0 mismatches; B02–B04, B07, B09, B11 PASS; B12 1M — **12 355 091** проверка, 0 mismatches, 184 с | MET |
| L2 BPU | **62/62 PASS** full-trap (`FULL_TRAPS=1`), **62/62** memory images (1 MiB); 50 hand-written + 12 random; includes D-02 `bpu_smc_btb`/`_cond`/`_rvclo`, recovery `bpu_steer_rvc_misfetch`, C31 `bpu_irq_soft/ext/timer`; special `bpu_overlap_rvi_imemwait0` | MET |
| ISA (T-C26) | **56/56 PASS**, full-trap + memory, 0 mismatches (14 592 инструкции, 68 trap-записей — как baseline); clean re-run 2026-12-25 (`/tmp/fixint_logs/isa.log`) | MET |
| Wait-state sweep (T-C27) | **dmem 372/372** (6×62) + **imem 372/372** full 6×62 (all 62 tests pass all 6 patterns; D-01 fixed in `7c15546`; `bpu_overlap_rvi` 6/6; `bpu_straddle_pair`/`bpu_misfetch_q4`/C31/SMC/recovery pass all 6), full-trap + memory; I-side TB `imem_hready` fix; A-028 hold-ветка exercised; clean re-run 2026-12-25. Historical: imem 345/348 with D-01 open (`bpu_overlap_rvi` 3/6), 315/318 (6×53), 288/288 (6×48) | MET |
| Functional coverage | **707/962 = 73.49%** бинов (**77 прогонов**: 55 обычных + 22 специальных, **67 уникальных hex** = 61 non-stress + 6 benchmark), xcrg Score **85.8847**; adjusted **707/824 = 85.80%**; **138 proposed waiver (не одобрены) + 117 remaining** (CG-04 1, 06 1, 08 1, 09 19, 10 95); **+0 бинов** vs C31-baseline. Optional `-a` (`wl_stress`): **78/78**, 68 hex, **710/962 = 73.80%**, Score **86.0599**, CG-10 **44/136**, remaining **114**, adjusted **86.17%**. 3 remaining-кандидата в waiver (не proposed; D-02/SMC: `rvc×p1×rviun_straddle`, `steer_misfetch×halfword`, `imem×yes`) | **OPEN** (owner: waivers отдельным пересмотренным/минимизированным списком) |
| SVA (L3) | **37 ID:** BPU-A-001..036 + новый **BPU-A-037** (safe/rvc_low steer ⇒ `~entered_high`), A-012 обновлён под контракт `(safe \| rvc_low) & ~entered_high`; **0 failures** в clean-регрессе (77/77 coverage, 62/62 L2, 69/69 X). **A-037:** suppressed=1455 (12 прогонов) / steer=30112 (43 прогона), fails=0 в 77 coverage-логах; A-016 hits=1; **A-028 hold-ветка exercised** (`req_no_ack>0`: `bpu_safe`=473, `bpu_ras`=136/124, `IMEM_STALL=1`=14604; fails=0; next-cycle redirect/stop легален); **A-035 directed gap закрыт** (`bpu_rvclo_odd`, `unaligned=1`); cover fallback (xsim 2023.2) | MET (cover fallback) |
| Formal (M4) | Re-run 2026-12-25: leaf **59 covers** (BHT 11 + BTB 10 + IBTB 8 + RAS2/4/8 10 each), mutations **4/4**; EXU BMC d4/d5 covers **32/32**, mutations **7/7**; IFU BMC d8, covers **17/17** depth 10, mutations **2/2**; **PASSED** bounded/small-config; FV-001..006/013 **unbounded только на малых конфигурациях**; FV-012 4-state, default sizes, FV-016 limitation (corrupt/non-SMC EXU target compare), FV-014 unbounded/GSHARE, assumptions A-env/A-exu — open. **Owner 2026-12-21 требует сильнее** | **OPEN** |
| Performance (M5) | **Fixed RTL baseline** (CFG-01 row confirmed): P01–P05 Δcycles **−20.67%**, +stress **−24.60%**; `lfsr` **51598** (−15.62%), `mix` **26049** (−15.54%), `stress` **352611** (−26.94%); IPC 0.615→0.775 / 0.622→0.825; MPKI 61.8/61.9; dir accuracy 77.3%/77.7% vs 29.6%/27.5% always-NT; 7/7 быстрее; M5 re-run не требовался (RTL identical), CFG-01 row подтвердил. Historical pre-fix baseline numbers (lfsr 52091, mix 26560, stress 356361, −20.32%/−23.98%) — [`performance.md`](performance.md) §4a | MET (in-scope) |
| Config matrix (M6) | **52/52** build+smoke PASS (`failures=0`, `micro_bad=0`, `repeat_match=yes`, **206 s**); CFG-01/02/09/12 **62/62**, CFG-13 **30/30** RVC-free, CFG-15 **37×6/6**, CFG-16 excluded (F18); clean re-run 2026-12-25 (`/tmp/fixint_logs/cfg.log`, `/tmp/fixint_cfg/`); historical 58/58 on C31-baseline | MET (оговорки) |
| C29 / CFG-14 (4-state X) | **L1 130/0 + core 69/69 PASS** (58 plain + 11 special; 61 non-stress tests; `xfail=0`, SVA failures=0; 4-state xsim, injection active; `run_x4.sh`, `/tmp/x4_fixint/summary.txt`); формальный 4-state (FV-012) открыт | **PASS (sim) / OPEN (formal)** |
| CG-09 / code coverage | CG-09 **31/34** config-matrix merged (13/13 PASS, `failures=0`; 3 structural cross — proposed waivers, не одобрены; default-run 12/34); codecov **118/118** L2 (62 BPU + 56 ISA, Verilator 5.055, **provisional**): BPU line 95.45 / branch 95.24 / expr 92.86 / toggle **50.16**; IFU 94.57/93.79/90.35/74.73; EXU 91.21/88.00/82.11/76.83; scope 93.39/91.99/87.12/64.99; vs C31-baseline +1 line/+1 branch/+6 expr/+28 toggle; `uncovered.txt` sha256 `abdb8455…` / `uncovered_toggle.txt` `7d5f6ef2…`; §5.3 targets **не met**; **FSM/MC-DC не измерялись**; owner interim — **xsim 2023.2 `--cc_type sbct`** (flow implemented/run 2026-12-25: 77/77, `-a` 78/78; SCOPE 94.36/91.86/93.33/6.35%), инструмент для FSM/MC-DC позже (deferred, не waiver) | **PARTIAL (M6)** |
| Дефекты RTL | **D-01/OI-11 — Fixed / Closed (verified)** (`7c15546`, merged `b91cee9`; RTL == `bpd@7781aa6`; imem 372/372, `bpu_overlap_rvi` 6/6, L2 62/62, core 77/77, A-037 fails=0); **D-02/OI-13 — Fixed / Closed (verified)** (`7781aa6`; BTB flush на `fence.i`; `bpu_smc_btb*` 3/3, imem 372/372, L2 62/62); contract changes approved 2026-12-22, collateral `f9eeb05`; исторически pre-fix `bpd@8b25359` — 2 открытых дефекта (§5.1) | **CLOSED (verified)** |

**Что не закрыто и почему (после clean-регрессии 2026-12-25; D-01/D-02 fixed/verified).**
(1) **M2:** 138 proposed waiver **не одобрены**; **117 remaining** (CG-04 1, 06 1, 08 1, 09 19,
10 95; CG-01/02/03/05/07/11/13 — 0); 3 remaining-кандидата в waiver (`rvc×p1×rviun_straddle`,
`steer_misfetch×halfword`, `imem×yes`) — **не proposed**; owner 2026-12-21: waivers —
отдельный пересмотренный/минимизированный список (138 не утверждены); метрика M2 (бины vs
Score) — OI-10. `-a` 78-run: 710/962, CG-10 44/136, remaining 114.
(2) **M3 PARTIAL:** D-01/D-02 fixed/verified; **C31/OI-03 follow-up** (owner-required:
векторный `mtvec`, модель `mtime`, прочие входы IPIC, NMI/debug/WFI/late-reset с pending IRQ,
детерминированность timing); **RAS flush на `fence.i`** (проверено 2026-12-25: архитектурной ошибки нет; stale RAS mispredict исправляется EXU; RTL не менялся; test proposal); формальный
4-state (FV-012) — M4; A-028/A-035/C29 sim/B10/TP-064 closed; TP-071 profile counters
out-of-scope; RM-02 dropped.
(3) **M4 OPEN:** formal PASSED только bounded/small-config (2-state); owner требует сильнее:
default sizes (BHT 1024/BTB 256/IBTB 64), снять FV-016 limitation (EXU target compare),
4-state FV-012, FV-014 unbounded/GSHARE, unbounded/bound justification, утверждение
assumptions A-env-1..7/A-exu-1..5.
(4) **M5 MET (in-scope, fixed RTL):** P01–P05 −20.67%, +stress −24.60%; `lfsr` 51598,
`mix` 26049, `stress` 352611; claims `bpd_docs/` (Embench −5.38/−6.32%, 87.9%, BHT4096 −2.9%,
CoreMark/кремний) **не воспроизводились/не подтверждены**; P06/P07/P09 out-of-scope (P09
partial micro sweep); CFG-12 queue-2 waiver pending; CG-10 41/136 в default 77-прогоне
(`-a` 44/136).
(5) **M6 PARTIAL:** matrix 52/52, CG-09 31/34, codecov 118/118 — targets §5.3 **не met**
(toggle BPU 50.16, IFU 74.73, EXU 76.83, scope 64.99); Verilator numbers **provisional** до
xsim interim flow (`--cc_type sbct`); FSM/MC-DC deferred (инструмент позже, не waiver);
нужны тесты на закрытие покрытия и отдельный пересмотренный список исключений.
(6) **M7 OPEN:** **backend** — **FPGA core-cluster измерен 2026-12-25 (`proposals/BACKEND.md`: LUT 13824 vs 14060, WNS +2.578 vs +1.664 ns @30MHz, power 0.126 vs 0.128 W vectorless; durable Vivado/Yosys логи)**; **ASIC sign-off открыт** (нет PDK/OpenSTA/SAIF/power-инструментов) (owner-required);
финальная clean-tree регрессия на release commit, review и sign-off владельцем — pending;
документы — заbaseline-ить на release-хеше.

*(Историческое состояние до 2026-12-22 — C31-baseline 58/72: D-01/D-02 open, imem 345/348,
114/114 codecov, proposal-пакеты `d01fix`/`d02fix`/`combined`/`integrated_c31` — см. §5.1 и
[`proposals/FIXINT.md`](proposals/FIXINT.md) §1.)*


---

## 2. Scope, baseline, reference models

### 2.1 Scope

**In scope:** закоммиченный `bpd@8b25359` — BTFN, BHT, BTB, IBTB, RAS, steer-классы
`safe`/`rvc_low`/`rvi_unaligned`, head-предсказание, redirect priority и интеграция в
`scr1_pipe_ifu`/`scr1_pipe_exu`; план Rev. 1.1. **CO-01** (§0.2.1): L1 — grey-box unit-окружение
пяти листовых блоков; интегрированная логика (очередь, steer, head, redirect) проверяется core
predictor harness на реальном IFU/EXU; функции, матрица и exit criteria не менялись.
**Уровни:** L1 (`tb/uvm/bp`), L2 lock-step (`sim/bpu_l2`) + core UVM (`tb/uvm/core`), L3 SVA,
L4 formal, L5 performance, L6 config.

**Out of scope:** кремний/плата; CoreMark и Embench (A-10/OI-01; P06/P07/P09 out-of-scope, P09 partial micro sweep); `SCR1_NO_DEC_STAGE`/F18 (A-02/OI-02, CFG-16); gshare (A-09); полная формальная проверка RV32IMC; TP-071/F-026 optional profile counters (owner 2026-12-21 — out of scope). **Synthesis/STA/area/power:** **owner 2026-12-21 — backend required; 2026-12-25 выполнены FPGA-измерения (Vivado 2023.2 post-route, `scr1_top_axi`, Nexys4DDR `xc7a100t`, 30 MHz, core-cluster OOC; fixed vs pre-fix; `proposals/BACKEND.md`); ASIC PDK/OpenSTA/SAIF отсутствуют — ASIC sign-off открыт (M7)**. **C31/OI-03** интегрирован в baseline (P2, closed; `bpu_irq_soft/ext/timer` в текущем 62/77-наборе; **owner 2026-12-21 requires follow-up — open**; IPIC/timing caveat — §5.1); **B10 trace replay** — интегрирован/verified (P2; fixed-RTL clean: L1 9/9, replay 622 цикла, core 77/77, X 69/69, +0 бинов; history `8544964`/58-72); TP-063 implemented; **TP-064 implemented/verified (RM-01 mutation controls)**; **RM-02 offline (`bpsim`) dropped by user — final, not claimed**.

### 2.2 Baseline and hygiene

- **Текущий RTL baseline:** `f9eeb05` содержит fixed RTL `b91cee9` (merge `bpd`: `7c15546` + `7781aa6`); `git diff origin/bpd..HEAD -- scr1/src` пуст (RTL == `bpd@7781aa6`). Дизайн-baseline до фиксов — `bpd@8b25359`.
- Clean regression 2026-12-25 на `f9eeb05`: 62 BPU tests / 77 core runs / 56 ISA; все выполненные гейты PASS (`proposals/FIXINT.md`; `/tmp/fixint_logs/*` ephemeral). Однокоммитный финальный re-run на release commit ещё не выполнялся (§7.4(f)).
- Build-local копии RTL — только BPU-off baseline (`src_off`, 7 enable-макросов, diff сохранён) и config matrix (патч только `scr1_arch_description.svh`); в M5/M6-прогонах репозиторный RTL не менялся; fixed RTL — коммиты `7c15546`/`7781aa6` в `bpd`, влиты `b91cee9`.
- Существующие тесты/скрипты не переписывались; новые артефакты — отдельные файлы (цикл 6 — 4 файла; D-02/recovery — `bpu_smc_btb*`, `bpu_steer_rvc_misfetch`; collateral model/formal/scripts — `f9eeb05`). Автор один, соавторов нет.
- **Historical:** до 2026-12-22 baseline `bpd@8b25359` нёс D-01/D-02; RTL в верификационной ветке не изменялся; прогоны C31-baseline 58/72 и proposal-пакеты (`d01fix`/`d02fix`/`combined`/`integrated_c31`) сохранены в §5.1 и `proposals/`.
### 2.3 Reference models and checkers

| ID | Модель / checker | Назначение и независимость |
|---|---|---|
| RM-01 | SV predictor reference model (`bp_ref_pkg.sv`) | L1: per-cycle outputs/state + end-of-test table compare; core harness: BHT/BTB/IBTB/RAS, head, steer/redirect; написана по плану/спецификации, не по RTL; события обучения/RAS выводятся независимо |
| RM-02 | Offline trace model (`bpsim`-класс) | **DROPPED by user scope decision (binding correction): not implemented / out of scope in this release**; accuracy/MPKI and RM-01↔RM-02 cross-check **not performed / not applicable**; accuracy claims are not validated by an offline model (grounded instead in independent ISS/RVFI, BPU-off baseline and M5 measurements — `performance.md`, `isa_tests.md`) |
| RM-03 | Независимая ISA-модель (ISS, `rv32_iss.c`, DPI + standalone) | L2: retire stream (pc, pc_next, rd, wdata, trap) + memory; full-trap CSR/trap extension; negative controls компарaтора — 12/12 (§4.3) |
| RM-04 | BPU-off baseline (build-local, 7 макросов) | Δcycles/MPKI; RVFI on/off байт-идентичны и равны ISS, memory идентичен |
| RM-05 | Formal leaf models (`fv_bht/btb/ibtb/ras.sv`) | FPV-эквивалентность/инварианты; написаны заново; re-run 2026-12-25: **59 covers** (BHT 11 + BTB 10 + IBTB 8 + RAS2/4/8 10 each), **4/4** мутации; 2-state; bounded/small-config (FV-001..006/013 unbounded на малых конфигурациях) |
| — | SVA (`bp_assertions.sv`, `bp_core_assertions.sv`) | intent-проверки (протокол/приоритеты/инварианты), не дублируют RM; **37 ID** (A-001..036 + **A-037**; A-012 обновлён под D-01 contract), 0 failures |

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
| L2 lock-step | `sim/bpu_l2/` | Verilator TB + RVFI tap + standalone ISS; strict full-trap compare, 1 MiB memory, TB PASS, commit check; 58 BPU tests | `./scr1/sim/bpu_l2/build_l2.sh`; `./scr1/sim/bpu_l2/run_l2.sh` |
| ISA + sweep | `sim/bpu_l2/run_isa.sh`, `run_l2_sweep.sh`, `sim/build_isa_tests.sh` | 56 ISA full-trap; 6 dmem × 58 = 330; 6 imem × 58 = 330 | [`isa_tests.md`](isa_tests.md) |
| SVA (L3) | `bp_assertions.sv`, `bp_core_assertions.sv` | 36 ID, cover/procedural счётчики, `BPU_SVA_SUMMARY` | [`assertions.md`](../tb/uvm/bp/docs/assertions.md) |
| Formal (L4) | `bpd_docs/formal/` | Yosys 0.71 + z3 5.4.1; miters BHT/BTB/IBTB/RAS/IFU; 2-state | [`formal/README.md`](formal/README.md), [`formal/REPORT.md`](formal/REPORT.md); `./run_formal.sh`, `./run_integration.sh` |
| Coverage model/merge | `bp_cov_pkg.sv`, `core/run_cov.sh`, xcrg | 13 CG / 84 CP / 39 cross / 962 бина; событийное сэмплирование; bin-таблица отдельно от Score | `./scr1/tb/uvm/core/run_cov.sh -o /tmp/uvm_cov -w /tmp/cov_work`; [`bp_coverage.md`](../tb/uvm/bp/docs/tb/bp_coverage.md) |
| Config matrix | `sim/run_cfg.sh`, `sim/run_cfg_cg09.sh` | 52 конфигурации: build-local патч, strict L2, micro sweep; CG-09 core UVM/xsim (13 конфигов: all-on + off CFG-02..08, merged 31/34) | [`config_matrix.md`](config_matrix.md); `bash scr1/sim/run_cfg.sh -p 4 -j 5` (prerequisite: один раз `run_perf.sh`); `bash scr1/sim/run_cfg_cg09.sh -p 3` |
| Performance | `sim/run_perf.sh`, `sim/tests/benchmarks/perf/` | P01–P05, lfsr, `bpu_stress`; BPU-on/off; self-check, ISS, memory, determinism | [`performance.md`](performance.md); `bash scr1/sim/run_perf.sh` |
| Code coverage | `sim/run_codecov.sh`, `codecov_report.py`, `scr1_ahb_wrapper_cov.c` | Verilator 5.055 line/branch/expr/toggle на 114 L2 (58 BPU + 56 ISA; C31-baseline data commit `6382ef0`; исторически 111 на 55 BPU, 109 на 53 BPU) | [`code_coverage.md`](code_coverage.md); `bash scr1/sim/run_codecov.sh --with-isa` |

**Инструменты:** xsim 2023.2 (UVM/SVA/SFC/xcrg; `--relax` для baseline IFU, RTL не менялся);
Verilator 5.055 (L2/perf/config/codecov; 2-state, не эталон SVA/SFC); formal — Yosys 0.71
(WASI), z3 5.4.1, `yosys-smtbmc`, без `sby`; xpack `riscv-none-elf-gcc` 15.2.0. Ограничения
инструментов — §9.6.

---

## 4. Results by milestone and area

> **Актуальный статус (fixed RTL `b91cee9` + collateral `f9eeb05`, clean regression 2026-12-25;
> [`proposals/FIXINT.md`](proposals/FIXINT.md)):** L1 9/9, L2 **62/62**, ISA **56/56**,
> dmem **372/372**, imem **372/372**, X **69/69** (+L1 130/0), CFG **52/52**, CG-09 **31/34**,
> codecov **118/118**, core **77/77 → 707/962**, formal bounded PASSED, M5 fixed-RTL.
> D-01/OI-11 и D-02/OI-13 **Fixed/Closed (verified)**. Разделы §4.2–§4.6 ниже сохраняют
> подробные исторические таблицы **C31-baseline 58/72 (pre-fix, 2026-12-20)**; актуальные
> числа — в блоках «Актуально» в начале подразделов и в `FIXINT.md`. Исторические числа
> (imem 345/348, D-01 open) не являются текущим статусом.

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

#### 4.2.1 Merged functional coverage (актуальный 77-прогон — 707/962; 72-прогон C31-baseline — historical)

**Актуально (fixed RTL, `f9eeb05`, clean regression 2026-12-25; `/tmp/fixint_logs/cov77.log`):**
**77/77 PASS** (55 plain + 22 special; **67 уникальных hex** = 61 non-stress + 6 benchmark);
**707/962 = 73.49%**, xcrg Score **85.8847**, **138 proposed waivers / 117 remaining**,
adjusted **707/824 = 85.80%**, **+0 бинов** к C31-baseline; per-CG — как в таблице ниже
(CG-10 default 41/136; `-a` 44/136). Optional `-a`: **78/78**, 68 hex, **710/962 = 73.80%**,
Score **86.0599**, CG-10 **44/136**, remaining **114**, adjusted **86.17%**
(`/tmp/fixint_logs/cov78.log`). Ниже — historical C31-baseline 72-прогон (`6382ef0`):


Источник: `/tmp/c31int_cov_work/` (C31-baseline full 72-прогон: `report/cov_summary.txt`,
`report/xcrg_func_cov_report.txt`, `tests.list`, `logs/`); выполнен 2026-12-20 на дереве
`6382ef0` (from `89154fe` + `c31.patch`: ISS IRQ + 3 теста; RTL identical
`bpd@8b25359`); лог `/tmp/c31int_cov.log`; `72/72 PASS`, `UVM_ERROR=0`, `UVM_FATAL=0`,
`BPU_SVA_SUMMARY CORE failures=0`, `sb_l2 0 mismatches`; 63 уникальных hex; `bpu_irq_*`
PASS; **+0 бинов** относительно 55-baseline. Исторические:
`/tmp/cov_final2_work/` — 67-прогон циклов 4–5 на 53 тестах (`2a91266`; 704/962, score
85.799, 120 remaining); 60-прогон цикла 4 — `/tmp/cg06_cov_work/` (673/962).

`Coverage Score` xcrg — среднее по CP/cross, **не доля бинов**; гейт — по бинам
(Expected/Covered) и waivers. Raw = **707/962 = 73.49%**; Score **85.8847** (65.28→85.8847);
adjusted = covered/(total−waived) = **707/824 = 85.80%** (**138 proposed waivers**:
130 цикла 1 — включая 1 валидный `x_rvc_pc1_class` после пересмотра, прежнее 5-бин
обоснование отозвано; 3 цикла 2; 2 цикла 4 CG-06 `(pred_head_taken,steer_misfetch)×q0`;
3 цикла 5: CG-04 W1 `imem_wait×yes` + W2 `{rviun_straddle,rvclo_low}×misfetch` (2)).
**Новых waivers в цикле 6 нет.** remaining 186→159→120→**117**.

**C31/OI-03 интеграция (3 directed-теста, 55→58 тестов, 69→72 прогона):** `bpu_irq_soft/ext/timer`
проверяют F-019 (IRQ во время предсказания) через ISS lock-step/self-check; **+0 бинов**
(707/962, score 85.8847, 138/117 без изменений; per-CG не изменился), 63 уникальных hex,
новых waivers нет.

**Цикл 6 (2 directed-теста, 53→55 тестов, 67→69 прогонов):** `bpu_straddle_pair` закрыл
CG-04 `x_rvc_pc1_class`: `rvi×p0×rviun_straddle` (**hit=2**) и `rvc×p0×rviun_straddle`
(**hit=1**); `bpu_misfetch_q4` закрыл CG-06 `x_reason_occ`: `steer_misfetch×q4` (**hit=16**,
`q_ocpd_h=8`). 704→**707** бинов; CG-04 64→**66/74 (89.2%)**, score 93.45→**94.35**,
adjusted 64/67→**66/67 = 98.5%**, remaining 3→**1**; CG-06 95→**96/122 (78.7%)**, score
89.09→**89.32**, adjusted 95/97→**96/97 = 99.0%**, remaining 2→**1**. 3 remaining-бина
(`rvc×p1×rviun_straddle` hit=0, `steer_misfetch×halfword` hit=0, `imem×yes` hit=0) —
кандидаты в waiver/решение владельца (D-02/SMC: `rvc×p1` достижим SMC-прототипом
`bpu_smc_rvc_p1` только при stale BTB — не интегрирован; `steer_misfetch×halfword` SMC не
снимает — stored/head BHT index совпадают; `imem×yes` — timing invariant), **не proposed
waivers** (см. `bp_coverage.md`).
История циклов 2–5: цикл 2 +7 directed-тестов и late-reset хук (`+LATE_RESET_AT_END`),
+18 бинов; цикл 3 I-side wait (+2 спецпрогона, +6 бинов); цикл 4 4 directed-теста,
+7 бинов CG-06 `x_reason_occ` (+2 proposed waivers), 56→60 прогонов, 48→52 теста;
цикл 5 `bpu_overlap_rvi`, model fix `f2_high = head_pc[1]`, 6 on-бенчмарков + 3 isa-base,
53 теста, 60→67 прогонов, 666→704 бинов, +1 waiver (`rvi×p0×rvclo_low`), −5 старое
обоснование `x_rvc_pc1_class`, 137→138 waivers, remaining 159→120.

| CG | Covered/Total (bin%) | Score base→итог | Waivers* | Reach. | Rem. | Adjusted | M2-цель ≥95% |
|---|---|---:|---:|---:|---:|---:|---|
| 01 `cg_pred_fetch` | 63/68 (92.6%) | 91.87→94.39 | 5 | 63 | 0 | **63/63 = 100%** | при 5 waivers |
| 02 `cg_head_predict` | 77/92 (83.7%) | 82.60→91.35 | 15 | 77 | 0 | **77/77 = 100%** | ≥95% при 15 waivers |
| 03 `cg_resolve_train` | 122/181 (67.4%) | 82.96→86.42 | 59 | 122 | 0 | **122/122 = 100%** | ≥95% при 59 waivers |
| 04 `cg_steer` | **66/74 (89.2%)** | 90.03→**94.35** | 7 | 67 | **1** | **66/67 = 98.5%** | ≥95% при 7 waivers |
| 05 `cg_ras` | 92/100 (92.0%) | 71.52→90.45 | 8 | 92 | 0 | **92/92 = 100%** | ≥95% при 8 waivers |
| 06 `cg_redirect` | **96/122 (78.7%)** | 80.08→**89.32** | 25 | 97 | **1** | **96/97 = 99.0%** | ≥95% при 25 waivers |
| 07 `cg_alias` | 34/40 (85.0%) | 63.39→94.64 | 6 | 34 | 0 | **34/34 = 100%** | ≥95% при 6 waivers |
| 08 `cg_ifu_if` | 36/39 (92.3%) | 82.50→94.17 | 2 | 37 | 1 | 36/37 = **97.3%** | вне M2 (M3) |
| 09 `cg_config` | 12/34 (35.3%) | 38.89→38.89 | 3 | 31 | 19 | 12/31 = **38.7%** (default-run; M6 config-matrix merged **31/34** = 91.2%, adjusted 31/31 = 100% при 3 waivers) | нет (default-run); 100% при 3 waivers в matrix |
| 10 `cg_perf` | 41/136 (30.1%) | 26.94→58.00 | 0 | 136 | 95 | 41/136 = **30.1%** (`-a` 44/136; off-union 59/136 = `-a` 73 on + 8 off; off-only 25/136; default 72 on + 8 off = 57/136) | вне M2 (M5) |
| 11 `cg_reset_init` | 20/25 (80.0%) | 40.74→88.89 | 5 | 20 | 0 | **20/20 = 100%** | ≥95% при 5 waivers |
| 12 `cg_err_neg` | 13/13 (100.0%) | 14.58→100.00 | 0 | 13 | 0 | **13/13 = 100%** | MET |
| 13 `cg_ibtb` | 35/38 (92.1%) | 82.50→95.62 | 3 | 35 | 0 | **35/35 = 100%** | при 3 waivers |
| **TOTAL** | **707/962 (73.49%)** | **65.28→85.885** | **138** | **824** | **117** | **707/824 = 85.80%** | **нет** (waivers не одобрены) |

\* — proposed waivers, **не одобрены**; в xcrg остаются uncovered. Approval — verification lead
+ design owner (§5.5/§12.3).

**Замечания.** (1) 117 remaining: CG-04 1, 06 1, 08 1, 09 19, 10 95 (CG-01/02/03/05/07/11/12/13
— 0 remaining; CG-09 default-run remaining 19, config-matrix merged remaining 0 reachable);
конкретные бины и что нужно — [`bp_coverage.md`](../tb/uvm/bp/docs/tb/bp_coverage.md).
(2) CG-04 Score 90.03→94.35 (dmem/imem-бины закрыты `bpu_overlap_rvi`; 7 waivers включают
W1/W2 и валидный `rvi×p0×rvclo_low`; `bpu_straddle_pair` закрыл 2 remaining-бина).
(3) CG-06 Score 80.08→89.32 (`bpu_misfetch_q4` закрыл `steer_misfetch×q4`; `x_reason_align:
steer_misfetch×halfword` hit=0 — remaining-кандидат). (4) CG-09 здесь 12/34 (default-run,
одна сборка); отдельный M6 config-matrix merged (13 сборок) даёт 31/34 (3 structural
proposed waivers; §4.6.2). (5) CG-10 41/136 в default 72-прогоне (6 on-бенчмарков
`wl_loops..wl_mix` + 3 isa-base прогона; новые 2 теста — plain с workload `isa`, CG-10 бинов
не добавляют; `-a` добавляет `wl_stress` → 44/136; off-baseline: off-only 25/136; union с
default 72 on + 8 off = 57/136; union с `-a` 73 on + 8 off = 59/136 (S3 integrated, 71 covdbs,
базовая линия циклов 4–5; в цикле 6 не перезапускался); 24 бина CoreMark/Embench
out-of-scope, 2 structural, 51 per-workload cross — другой CFG/P09). (6) Модель содержит
962 бина против ≈957 в Appendix B (CG-02 +3, CG-03 +2); задокументировано, план не
обновлялся. (7) **Неоднозначность M2-метрики:** §12.1 требует «≥95%» без указания Score/
бинов; по Score ≥95% только CG-13 (95.62; CG-07 94.64, CG-01 94.39 при 100% достижимых
бинов), по бинам adjusted ≥95% при принятии waivers — CG-01/02/03/04/05/06/07/11/12/13
(CG-12 — 13/13 без waivers; CG-04 — 66/67; CG-06 — 96/97; CG-09 — 100% в config-matrix
при 3 waivers). Отчёт трактует M2 по бинам/waivers; **нужно подтверждение lead/owner**.
(8) Прогон: **72 записи = 54 обычных + 18 специальных** (в `tests.list`: 51 строка без
плюсаргов + 3 isa-base с `+BPU_BASE_CYCLES` + 18 специальных). 54 обычных = 51 прогон без
плюсаргов + 3 plain-прогона с `+BPU_BASE_CYCLES` (`bpu_rvc_loop`, `bpu_alias_loop`,
`bpu_misfetch`; plain-прогон заменяется тем же с base, без роста числа записей). 18
специальных = 9 дополнительных к plain (`bpu_ras_dmemwait`, `bpu_ras_imemwait`,
`bpu_ras_imem_dmemwait`, `bpu_reset_trained_mid`, `bpu_reset_steered_mid`,
`bpu_reset_early`, `bpu_reset_midclean`, `bpu_late_trained`, `bpu_late_steered`) + 3
special-only (`bpu_trap_misalign_t2/other`, `bpu_trap_store_misalign`) + 6 on-бенчмарков
(`wl_loops..wl_mix`). **63 уникальных hex** = 57 BPU non-stress (58 минус `bpu_stress`) + 6
benchmark-образов; `-a` добавляет `wl_stress` → 73 записи (54 обычных + 19 специальных) /
64 hex (не перезапускался; ожидаемо CG-10 44/136). `bpu_stress` исключён по умолчанию (таймаут core UVM
500 µs); чистый POR `bpu_safe` и `bpu_ras` входят в обычный набор, special-прогоны
добавлены поверх; stress проверен в L2/M5. Для 67-прогона историческая формулировка
«49 обычных + 18 специальных» (46 без плюсаргов + 3 isa-base), 58 уникальных hex. (9) Проверено по xcrg-отчёту:
`x_rvc_pc1_class` uncovered `rvi×p0×rvclo_low` (0), `rvc×p1×rviun_straddle` (0); covered
`rvi×p0×rviun_straddle` **2**, `rvc×p0×rviun_straddle` **1**, `rvi×p1×rviun_straddle` 39 294,
`rvc×p1×rvclo_low` 5 304; `x_reason_occ` `steer_misfetch×q4` **16**, `q3` 7, `q2` 1, `q1` 2,
uncovered `(pred_head_taken,steer_misfetch)×q0` 0 и `exu_target×*` 0; `x_reason_align`
`(steer_misfetch,trap)×halfword` 0, `steer_misfetch×word` 26; `x_stall_flush`
`(imem,dmem)×yes` 0, `imem×no` 260, `dmem×no` 29.

#### 4.2.2 SVA (BPU-A-001..037) — MET (cover fallback); историческая таблица 36 ID

**Актуально (fixed RTL):** **37 ID** — BPU-A-001..036 + **BPU-A-037** (D-01: safe/rvc_low steer
⇒ `~entered_high`, suppression-ветка, target-alignment flag), A-012 обновлён под контракт
`(safe \| rvc_low) & ~entered_high`; **0 failures** в clean-регрессе (77/77 coverage,
62/62 L2, 69/69 X). **A-037:** suppressed=1455 (12 прогонов) / steer=30112 (43 прогона),
fails=0 в 77 coverage-логах. A-016 hits=1; A-028 hold-ветка exercised; A-035 directed gap
закрыт. Cover fallback (xsim 2023.2 `cover property` не исполняется). Исторические детали
ниже — C31-baseline (36 ID на момент pre-fix):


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

### 4.3 M3 — core-level functional verification (PARTIAL: D-01/D-02 fixed/verified; C31 follow-up; RAS check completed)

**Актуально (fixed RTL `b91cee9`+`f9eeb05`, 2026-12-25; [`proposals/FIXINT.md`](proposals/FIXINT.md)):**
D-01/OI-11 и D-02/OI-13 **Fixed/Closed (verified)** (`7c15546`/`7781aa6`; RTL == `bpd@7781aa6`).
L2 **62/62 PASS** (50 рукописных + 12 random, full-trap + memory); ISA **56/56**; dmem
**372/372** (6×62); **imem 372/372** (6×62; `bpu_overlap_rvi` 6/6; `bpu_straddle_pair`/
`bpu_misfetch_q4`/SMC/recovery проходят все 6); X-sweep **69/69** (58 plain + 11 special) +
L1 130/0; core UVM **77/77** → 707/962/85.8847/138/117/85.80% (+0 бинов); optional `-a`
78/78 → 710/962/86.0599/CG-10 44/136/114/86.17%. C31/OI-03 интегрирован/закрыт P2, **owner
требует доработку** (векторный `mtvec`, модель `mtime`, прочие входы IPIC, NMI/debug/WFI/
late-reset с pending IRQ, детерминированность timing) — **open follow-up**; **RAS flush на
`fence.i`** — **проверено 2026-12-25** (`proposals/RAS_CHECK.md`): архитектурной ошибки нет,
stale RAS prediction исправляется EXU (`ras_hit`, `ras_miss=2`), RTL не менялся; directed test
`bpu_ras_fencei` (proposal); optional blanket flush не принят. Ниже — историческая секция C31-baseline 58/72
(pre-fix, D-01/D-02 open):


| Проверка | Результат | Evidence |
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

**Актуально (re-run 2026-12-25 на `f9eeb05`; `/tmp/fixint_logs/formal_{leaf,exu,ifu}.log`):**
**PASSED** (bounded / small-config, 2-state): leaf **59 covers** (BHT 11 + BTB 10 + IBTB 8 +
RAS2/4/8 10 each), mutations **4/4**; EXU BMC d4/d5 covers **32/32**, mutations **7/7**;
IFU BMC d8, covers **17/17** depth 10, mutations **2/2**; FV-001..006/013 unbounded **только на
малых конфигурациях**. **M4 остаётся OPEN:** owner 2026-12-21 требует сильнее — штатные
размеры (BHT 1024/BTB 256/IBTB 64), снять FV-016 limitation (EXU target compare), 4-state
FV-012, FV-014 unbounded/GSHARE, unbounded/bound justification, утверждение assumptions
A-env-1..7/A-exu-1..5. Таблица ниже — историческая детализация (вердикт тот же):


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
- **CG-10:** default **77-прогон** — **41/136** (`cp_workload` 7/10 — isa+6 бенчмарков без
  stress, `cp_mpki` 6/6, `cp_delta` 3/5, `cp_ipc` 4/5, `x_delta` 9/50, `x_mpki` 12/60);
  `-a` **78-прогон** — **44/136** (8/10, 10/50, 13/60), merged **710/962 = 73.80%**, Score
  86.0599, remaining **114**, adjusted 86.17%. Off-baseline union 59/136 (исторический, не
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

**Актуально (fixed RTL, clean re-run 2026-12-25):** config matrix **52/52** (`failures=0`,
`micro_bad=0`, `repeat_match=yes`, **206 s**; CFG-01/02/09/12 **62/62**, CFG-13 **30/30**,
CFG-15 37×6/6); CG-09 **13/13 PASS**, merged **31/34** (3 structural cross — proposed waivers,
не одобрены); code coverage **118/118** L2 (62 BPU + 56 ISA, Verilator 5.055 **provisional**):
BPU 95.45/95.24/92.86/**50.16**, IFU 94.57/93.79/90.35/74.73, EXU 91.21/88.00/82.11/76.83,
scope 93.39/91.99/87.12/64.99; vs C31-baseline **+1 line/+1 branch/+6 expr/+28 toggle**;
`uncovered.txt` sha256 `abdb8455…`, `uncovered_toggle.txt` `7d5f6ef2…`; **§5.3 targets не met**;
**FSM/MC-DC не измерялись** (Verilator не умеет; owner interim — **xsim 2023.2 `--cc_type sbct`**
**xsim flow реализован и прогнан 2026-12-25: 77/77, `-a` 78/78; SCOPE 94.36/91.86/93.33/6.35%**; инструмент для FSM/MC-DC позже — deferred, не waiver; тесты на закрытие ещё не добавлены). logs:
`/tmp/fixint_logs/{cfg,cg09,codecov}.log`. Ниже — исторические детали C31-baseline 58/72:


#### 4.6.1 Configuration matrix (актуально 52/52 на 62-наборе; ниже — historical C31-baseline 58/72)

**Актуально (2026-12-25, `f9eeb05`, `/tmp/fixint_logs/cfg.log`, `/tmp/fixint_cfg/`):** 52/52
build+smoke PASS, `failures=0`, `micro_bad=0`, `repeat_match=yes`, **206 s**; CFG-01/02/09/12
**62/62** (CFG-01 62/62 cycles 696), CFG-13 **30/30** (RVC-free: 25 `c.*`-исключённых +
3 `.word 0xE009`-only + `bpu_smc_btb`/`bpu_steer_rvc_misfetch`; rv32im-исключения как ранее),
CFG-03..08/10/11/RAS8/Q2OFF 10/10, CFG-15 37×6/6; CFG-16 excluded. Microbenchmark CFG-01 fixed
RTL: loops 30374 (−31.36%), pattern 23536 (−27.54%), callret 36915 (−17.53%), sort 59508
(−19.46%), lfsr 51598 (−15.62%), mix 26049 (−15.54%), stress 352611 (−26.94%), P01–P05 227980
(−20.67%), +stress 580591 (−24.60%); CFG-02 off 44250/32480/44764/73889/30842/61152/482604/
287377/769981. C29/CFG-14: **69/69** core (см. §4.6.1 ниже/`x4.log`). Далее — historical
C31-baseline 58/72:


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

#### 4.6.2 CG-09 (`cg_config`) — актуально: 13/13 PASS, merged 31/34 (ниже — C31-baseline detail)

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

#### 4.6.3 Code coverage (актуально 118/118 L2 на 62-наборе; ниже — historical C31-baseline 114/114)

**Актуально (2026-12-25, `f9eeb05`; `/tmp/fixint_logs/codecov.log`, `/tmp/fixint_codecov/work/`):**
**118/118 L2 PASS** (62 BPU + 56 ISA; Verilator 5.055, provisional):

| Scope | Line | Branch | Expr | Toggle |
|---|---|---|---|---|
| BPU predictor | 95.45% (42/44) | 95.24% (40/42) | 92.86% (52/56) | **50.16%** (2175/4336) |
| IFU | 94.57% (87/92) | 93.79% (136/145) | 90.35% (309/342) | 74.73% (1922/2572) |
| EXU | 91.21% (83/91) | 88.00% (88/100) | 82.11% (234/285) | 76.83% (2546/3314) |
| **BPU+IFU+EXU (scope §5.3)** | **93.39%** (212/227) | **91.99%** (264/287) | **87.12%** (595/683) | **64.99%** (6643/10222) |

Versus C31-baseline: **+1 line, +1 branch, +6 expr, +28 toggle** (D-02/EXU flush path and
collateral). §5.3 targets **не met**; FSM/MC-DC не измерялись; Verilator numbers provisional
до xsim interim flow (`--cc_type sbct`). Ниже — historical C31-baseline 114/114 detail:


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

#### 4.6.4 Дополнительно: imem wait-state sweep (актуально 372/372 на 62-наборе; ниже — historical C31-baseline 345/348)

**Актуально (2026-12-25, `f9eeb05`; `/tmp/fixint_logs/{imem,dmem}.log`):** полный I-side sweep
6×62 = **372/372 PASS** (все 62 теста проходят все 6 паттернов; `bpu_overlap_rvi` 6/6 —
D-01 fixed; SMC/recovery/cycle-6 тесты проходят все 6); dmem 6×62 = **372/372**; affected
tests — нет. Ниже — historical C31-baseline 345/348 (D-01 open) + описание механизма:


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

Отчёт и [`verification_checklist.md`](verification_checklist.md) подготовлены; clean regression
на fixed-RTL baseline (`b91cee9`+`f9eeb05`) выполнен 2026-12-25
([`proposals/FIXINT.md`](proposals/FIXINT.md)). CO-01 owner sign-off **approved 2026-12-21**
(plan Rev. 1.1 + CO-01 + RU copy); RTL fixes + contract changes approved **2026-12-22**;
D-01/OI-11 и D-02/OI-13 **Fixed/Closed (verified)**; A-02/F18 recorded; OI-03 (C31) интегрирован/
закрыт P2, **owner требует доработку**; OI-09 (RAS flush) — **проверено 2026-12-25:** архитектурной ошибки нет (stale RAS mispredict исправляется EXU; RTL не менялся; test proposal);
exit criteria §7.2 не выполнены (M2/M4/M6 открыты; M3 follow-up; backend FPGA measured 2026-12-25 (`proposals/BACKEND.md`), ASIC sign-off открыт);
**sign-off не рекомендуется** до §7.4.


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
`tb_top.sv`. **Evidence clean regression 2026-12-25** (`proposals/FIXINT.md`; логи
`/tmp/fixint_logs/{imem,l2,cov77,x4,formal_ifu}.log`): imem **372/372** (6×62;
`bpu_overlap_rvi` 6/6; все новые тесты проходят все 6 паттернов), L2 **62/62**, core
**77/77** → 707/962/85.8847/138/117/85.80% (+0 бинов), A-037 suppressed=1455 (12 прогонов) /
steer=30112 (43 прогона), fails=0, X **69/69**, formal IFU BMC d8 PASS, covers 17/17 depth 10,
mut 2/2; `bpu_steer_rvc_misfetch` и special `bpu_overlap_rvi_imemwait0` интегрированы.
Recovery-тесты закрыли 3 потерянных бина (CG-02 `cond_rvc|steer_misfetch`, CG-06
`steer_misfetch×p2`, CG-08 `q0|h1` special), поэтому 707/962 сохранены. Ниже — история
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
regression 2026-12-25** (`proposals/FIXINT.md`; `/tmp/fixint_logs/{l2,imem,cov77,x4,formal_*}.log`):
L2 **62/62**, imem **372/372**, core **77/77** → 707/962 (+0 бинов), SMC 3/3 PASS, X **69/69**,
formal leaf (59 covers, mut 4/4), EXU (d4/d5, covers 32/32, mut 7/7), IFU (d8, covers 17/17,
mut 2/2) PASSED bounded. **FV-016 corrupt/non-SMC limitation** (EXU не сравнивает corrupt
target; вариант B — EXU target compare — не реализован) остаётся открытым пунктом
формальной верификации (§4.4, M4). Ниже — история обнаружения и proposal-валидации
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
#### C31/OI-03 (P2) — interrupts: INTEGRATED (closed P2); owner требует доработку (open follow-up)

**Актуальный статус (2026-12-25):** интегрирован/закрыт P2 в baseline (`proposals/c31.patch`
применён; 3 теста `bpu_irq_soft/ext/timer` входят в текущий **62-тестовый / 77-прогонный**
набор: L2 62/62, core 77/77, X 69/69, CFG-13 30/30). **Owner 2026-12-21 требует доработку
(open follow-up):** векторный `mtvec` DUT-тест, модель `mtime`, прочие входы IPIC,
NMI/debug/WFI/late-reset с ожидающим IRQ, детерминированность timing. Плановый `OI-03`
закрыт как интегрированный P2; follow-up остаётся открытым пунктом M3. Ниже — историческая
валидация интеграции на C31-baseline 58/72 (2026-12-20):


**Статус: Integrated / Closed (P2).** `proposals/c31.patch` (7 файлов: ISS IRQ `rv32_iss.[ch]`,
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

**Актуальный статус (2026-12-25, `f9eeb05`):** **Integrated / Verified (P2)**; L1 **9/9**
(8 существующих + `bp_trace_replay`); replay `bpu_callret_kinds`: 622 цикла, outputs
**5927/0**, scoreboard **8068/0**, tables **1348 entries / 2604+2604 / 0**; capture PASS;
negative control `+BP_TRACE_MUTATE=output` **FAIL rc=1 (`out_err=1`)**; core **77/77** →
707/962/85.8847/138/117/85.80% (+0 бинов); X **69/69** (+L1 130/0); cold pipeline/X-санитизация
ограничения — как описано ниже. **TP-071/F-026 profile counters — out-of-scope** (owner
2026-12-21); **RM-02 (`bpsim`) dropped — final**; **TP-064 Implemented/Verified** (RM-01
mutation controls). Логи: `/tmp/fixint_logs/{replay_callret,capture_callret,replay_neg_output,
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

### 5.3 Waivers и remaining

- **138 proposed waiver** (130 цикла 1 — включая 1 валидный `x_rvc_pc1_class`, прежнее 5-бин
  обоснование отозвано; 3 structural CG-09 cross `bpred=0 × dynamic/btb/ras=1`; 2 CG-06 q0
  head-redirect; 3 CG-04 model-audit W1/W2) — **не одобрены**; полный список с обоснованиями —
  [`bp_coverage.md`](../tb/uvm/bp/docs/tb/bp_coverage.md); approval — lead + design owner; в
  xcrg бины остаются uncovered. **Owner 2026-12-21: подготовить отдельный пересмотренный/
  минимизированный список исключений (проверить необходимость всех 138 и сократить); список
  не утверждён.**
- **117 remaining** (default **77-прогон**, fixed RTL `f9eeb05`; C31-baseline 72-прогон —
  historical) — не закрыты; распределение по CG — §4.2.1 (CG-04 1, 06 1, 08 1, 09 19, 10 95);
  для CG-09 config-matrix merged закрывает все 11 достижимых off/cross бинов (31/34;
  0 reachable remaining; 3 structural — proposed waivers); optional `-a` (78 прогонов,
  `wl_stress`): **710/962**, CG-10 **44/136**, remaining **114**, adjusted 86.17%, Score
  86.0599 (68 hex). Цикл 6 закрыл 3 бина; recovery `bpu_steer_rvc_misfetch` + special
  `bpu_overlap_rvi_imemwait0` вернули 3 бина, потерянных из-за D-01 contract fix (CG-02
  `cond_rvc|steer_misfetch`, CG-06 `steer_misfetch×p2`, CG-08 `q0|h1` hit=5), поэтому итог
  совпадает с baseline: **707/962, 138/117, 85.80%**. **3 remaining-бина — кандидаты в
  waiver/решение владельца, НЕ proposed waivers:** CG-04 `rvc×p1×rviun_straddle` (hit=0;
  SMC-прототип `bpu_smc_rvc_p1` не интегрирован; после D-02 fix stale-BTB путь исчез),
  CG-06 `steer_misfetch×halfword` (hit=0; SMC не снимает — stored/head BHT index совпадают),
  CG-08 `imem×yes` (hit=0; timing invariant).
- **Code coverage:** versioned waiver/exclusion-файла нет; код-покрытие **118/118** L2 (62 BPU +
  56 ISA, Verilator 5.055, provisional; fixed RTL); кандидаты/исключения (RAS pop+push в IFU,
  IFU dead 469/553, bpred constant-param expr, toggle storage/tied/config nets) перечислены в
  [`code_coverage.md`](code_coverage.md) §5–6, но **не утверждены** (owner 2026-12-21: отдельный
  пересмотренный/минимизированный список). Owner 2026-12-21: interim — **xsim 2023.2
  `--cc_type sbct`** (**flow реализован и прогнан 2026-12-25: 77/77, `-a` 78/78; SCOPE 94.36/91.86/93.33/6.35%**); инструмент для FSM/MC-DC позже —
  deferred, не waiver; покрытие добивается тестами (ещё не добавлены).
- **CFG-12** performance limitation — waiver candidate, не одобрен.
- **A-05/OI-09** (RAS flush) — принятое ограничение (`ras_flush=0`), **проверено 2026-12-25** (`proposals/RAS_CHECK.md`): архитектурной ошибки нет, stale RAS prediction исправляется EXU; RTL не меняется; directed test `bpu_ras_fencei` — proposal; optional blanket flush не принят.
- **F18/A-02/OI-02** — записано, конфигурация исключена.

#### Interim xsim code coverage (2026-12-25)

`scr1/sim/run_xsim_codecov.sh` + `xsim_codecov_report.py`; durable [`proposals/XSIM_COV.md`](proposals/XSIM_COV.md).
Vivado xsim 2023.2 `--cc_type sbct`: default **77/77 PASS**, `-a` **78/78 PASS**; xsim SCOPE
(statement/branch/condition/toggle bits) = **94.36 / 91.86 / 93.33 / 6.35%** (BPU
92.86/94.74/100/2.77; IFU 95.80/93.44/97.96/47.44; EXU 93.33/88.78/71.43/51.29; RTL 32 файла
66.52/55.86/45.20/14.07). Определения xsim отличаются от Verilator (toggle включает биты
массивов; condition — не MC/DC; `scr1_pipe_ras.sv` xsim-условия не инструментирует), поэтому
числа хранятся раздельно; **§5.3 targets не met**; **FSM/MC-DC не измеряются** (инструмент
позже, deferred, не waiver); тесты на закрытие пробелов ещё не добавлялись; Verilator 118/118 —
отдельные provisional числа. Waiver review — [`proposals/WAIVERS_REVIEW.md`](proposals/WAIVERS_REVIEW.md)
(138: 118 keep/11 reclassify/9 drop→test; recommended 129/131; **не утверждено**; 138/117
остаются; T-1/T-3/T-4 implemented/validated in isolation (`WTESTS.md`; T-1 closes 2 bins; T-3/T-4 non-reachable), T-2 plan; not integrated).

### 5.4 Known limitations и открытые пункты

| Область | Ограничение / открытый пункт | Влияние |
|---|---|---|
| RAS | Нет flush/restore на EXU redirect (`ras_flush=0`), wrong-path push/pop не откатываются (A-05/OI-09); **проверено 2026-12-25 (`proposals/RAS_CHECK.md`): архитектурной ошибки нет; stale RAS prediction исправляется EXU (`ras_hit`, `ras_miss=2`); RTL не менялся; directed test `bpu_ras_fencei` — proposal** | Архитектурная корректность подтверждена; flush/restore — future release; check closed (no RTL change) |
| 4-state X | C29/CFG-14 закрыты на уровне 4-state симуляции (`run_x4.sh` на `f9eeb05`: L1 **130/0** + core **69/69**, 58 plain + 11 special, 61 non-stress тест, `xfail=0`, SVA0, injection active); формальный 4-state (FV-012) открыт | X-устойчивость не доказана формально; M4 open |
| Formal | Re-run 2026-12-25: leaf **59 covers**, mut **4/4**; EXU d4/d5 covers **32/32**, mut **7/7**; IFU d8 covers **17/17** depth 10, mut **2/2**; PASSED bounded/small-config (2-state); FV-001..006/013 unbounded только на малых конфигурациях; default sizes не доказаны; FV-016 coherent learning + limitation (corrupt/non-SMC EXU target compare; не закрыт); FV-014 unbounded/GSHARE; FV-009 composition; assumptions A-env-1..7/A-exu-1..5 не утверждены | **Owner 2026-12-21 требует сильнее** (штатные размеры, снять FV-016 limitation, 4-state); M4 OPEN |
| Functional / code coverage | **707/962 (73.49%)**, 77 прогонов (55 plain + 22 special; 67 hex), Score 85.8847, 138 proposed/117 remaining, adjusted 85.80%; `-a` 78/78 → 710/962 (73.80%), 86.0599, CG-10 44/136, remaining 114, adjusted 86.17%; CG-09 config-matrix merged 31/34 (3 structural proposed; default-run 12/34); CG-10 41/136 default 77; codecov **118/118** (62 BPU + 56 ISA; Verilator 5.055 provisional), BPU toggle **50.16%**, IFU 74.73%, EXU 76.83%, scope 64.99%; FSM/MC-DC не измерены (deferred); interim xsim прогнан 2026-12-25 (77/77, `-a` 78/78; SCOPE 94.36/91.86/93.33/6.35%); тесты на закрытие ещё не добавлены; exclusions/waivers не утверждены (review подготовлен: 118/11/9) | Полнота сценариев и структурная полнота не подтверждены; M2/M6 не закрыты |
| I-side wait-state / A-028 / A-035 / A-037 | D-01 fixed: L2 dmem **372/372** (6×62) + **imem 372/372** (6×62; `bpu_overlap_rvi` 6/6; affected tests — нет); TB `imem_hready` fix (`1d5d84d`); A-028 `req_no_ack>0` (`bpu_safe` 473, `bpu_ras` 136/124, burst 14604), fails=0; **A-035 directed gap закрыт**; **A-037** suppressed=1455 (12 прогонов)/steer=30112 (43 прогона), fails=0 в 77 coverage-логах | Закрыто (D-01/D-02 fixed/verified); formal 4-state open |
| Trace replay / models / interrupts | **B10/TP-063/F-026 — Integrated/Verified (P2)** (L1 9/9, replay 622 цикла: outputs 5927/0, scoreboard 8068/0, tables 1348/2604+2604/0; negative control FAIL rc=1; core 77/77/707-962/+0, X 69/69); **TP-064 Implemented/Verified** (RM-01 mutation controls 9/9 kinds caught; `proposals/MUT.md`); **RM-02 offline (`bpsim`) dropped — final**; **TP-071/F-026 profile counters — out-of-scope**; **C31/OI-03 интегрирован/закрыт P2**, **owner требует доработку** (векторный `mtvec` тест, модель `mtime`, прочие входы IPIC, NMI/debug/WFI/late-reset с pending IRQ, детерминированность timing); baseline-окружение генерирует IRQ через SIM/timer MMIO; IPIC line0 и store→IRQ timing caveat (§5.1) | trace/replay/TP-064 закрыты; C31 follow-up — **open**; TP-071 out-of-scope |
| Backend | **FPGA core-cluster измерен 2026-12-25** (`proposals/BACKEND.md`: LUT 13824 vs 14060, FF 7738 vs 7756, WNS +2.578 vs +1.664 ns @30 MHz, power 0.126 vs 0.128 W vectorless; durable Vivado/Yosys логи); **ASIC-синтез/STA/area/power с целевой PDK не выполнялся** (нет PDK/OpenROAD/OpenSTA/power-инструментов/SAIF) | M7 open: ASIC sign-off + final clean-tree regression/sign-off |
| Performance | Fixed-RTL: P01–P05 **−20.67%**, +stress **−24.60%** (`lfsr` 51598, `mix` 26049, `stress` 352611); claims `bpd_docs/` не воспроизводились; P06/P07/P09 out-of-scope (P09 partial micro sweep); CFG-12 queue2 waiver pending; `bpu_stress` не влезает в core UVM 500 µs (нужен `TEST_TIMEOUT_NS`) | M5 MET (in-scope); backend FPGA core-cluster measured 2026-12-25 (`proposals/BACKEND.md`); ASIC sign-off open |
| Config / L2 / scope | CFG-14 выполнен (4-state, **69/69**, X-монитор; 58 plain + 11 special); CFG-15 6 directed; CG-09 config-matrix merged 31/34 (3 structural proposed; default-run 12/34); F18 excluded; L2 `FULL_TRAPS=0` — legacy envelope; UVM core scoreboard — legacy DPI-ISS; gshare (A-09), CoreMark/Embench (A-10), silicon/FPGA — вне объёма | Формальный 4-state; нет полного ISA на всех комбинациях/размерах |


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
   Owner-required items: C31 follow-up open; RAS check done 2026-12-25; xsim flow done 2026-12-25; formal stronger / backend ASIC sign-off (FPGA measured 2026-12-25) / waivers approval/tests/FSM-MC-DC/final sign-off open; out-of-scope TP-071/P06/P07/P09; bpsim dropped; TP-064 closed — отражены в статусах.


---

## 6. Traceability matrix

### 6.1 Features BPU-F-001..029

Статусы: `V` — проверено; `V*` — проверено с открытым coverage/formal-пробелом; `P` — partial;
`O` — open/not implemented. Детали тестов — [`verification_plan.md`](verification_plan.md) §4.2–4.3,
[`test_conditions.md`](../tb/uvm/bp/docs/test_conditions.md), [`isa_tests.md`](isa_tests.md).

| Feature | Тесты / проверки | CG | SVA / FV | Статус |
|---|---|---|---|---|
| F-001/002 BTFN decode/target/static dir | B02/B03; C01–C12; harness; 56 ISA | 01/02/03 | A-015; FV-010 | V (FV-010 bounded) |
| F-003/004/005/006 BHT structure/warm/sat/valid/ports/training | B03, B05, B11, B12; C08; rand | 03/07 | A-005/006/007/008/012/023; FV-001/002/010 | V* (CG-03/04 rem; FV-010 bounded) |
| F-007/008/009/010 BTB structure/hit/steer/training | B05, B07; C09; `bpu_btb_alias`; harness; A-034..036; **A-037** | 01/04/07 | A-009/010/011/012/013/014/024/037; FV-003/004/005/007/014 | V* (CG-04 rem; FV bounded; D-01 fixed/verified) |
| F-011/012 head prediction / steer commit-misfetch | B02/B05/B08/B13; C01; `bpu_misfetch` (A-016 hits=1); `bpu_rvc_loop`; `bpu_steer_rvc_misfetch` | 02/04/13 | A-015/016/033; FV-007/010 | V* (CG-02/04 rem; FV-010 bounded) |
| F-013/014/015 RAS structure/nesting/wrong-path | B04, B08, B11; C06/C10/C12; `bpu_callret_kinds`; rand | 05/06 | A-019/020; FV-006 | V* (A-05/OI-09 + RAS check 2026-12-25 verified; CG-05 rem) |
| F-016/017/018 EXU resolve/mispredict/priority/recovery | B08/B11/B13; C07/C11/C12/C14–25; harness; `bpu_smc_btb*` | 03/03/03 | A-017/018/025/027/032; FV-008/010/016 | V* (D-02 fixed/verified; FV-016 corrupt/non-SMC limitation/owner decision; CG-06 rem 1) |
| F-019 traps/exceptions | C26 56/56; C30; `bpu_trap*`, `bpu_fencei`; C31 `bpu_irq_soft/ext/timer` (OI-03 closed P2; owner follow-up open) | 12 | A-026 | V* (CG-12 rem; C31 follow-up open) |
| F-020/028/029 RVC/alignment; RVIUN; RVCLO | B06/B14/B15; C02–C05/C10; `bpu_straddle`/`rvclo`/`entered_high`/`rvclo_odd`; `bpu_straddle_pair` | 01/02/04/08 | A-034/035/036; FV-003/014 | V* (A-035 закрыт; CG-04/08 rem; FV bounded) |
| F-021 IFU integration | B06/B08; C05; C27 dmem **372/372** + imem **372/372** (6×62; `bpu_overlap_rvi` 6/6); `run_x4.sh` 69/69 | 08 | A-013/014/021/022; FV-011 | V* (CG-08 rem 1; FV bounded; **D-01 fixed/verified**) |
| F-022 reset/init | B01/B09; C32; `bpu_reset_*`; `+LATE_RESET_AT_END`; `run_x4.sh` (69/69); CG-11 | 11 | A-001..004; FV-012 | V (C29/CFG-14 sim closed; CG-11 0 rem при 5 waivers; FV 4-state partial) |
| F-023 config/params | 52/52 configs (62-test set); 37 combos; CFG-13 30/30; RAS8; CG-09 13 configs; CFG-14 4-state 69/69 | 09 | — (matrix) | P (CG-09 31/34 matrix, 3 structural proposed; CFG-14 sim executed; F18 excl.) |
| F-024/026 non-interference / observability | L2 62/62 + 56/56 + memory; M5 on/off identical; **B10 trace/replay Integrated/Verified** (`f9eeb05`): L1 9/9, replay 622 цикла (outputs 5927/0, scoreboard 8068/0, tables 1348/2604+2604/0), negative controls FAIL rc=1; core 77/77/707-962/+0 бинов, X 69/69; **TP-071 profile counters — out-of-scope** | — / 10 | A-026/030 | V / P (TP-063 verified; TP-064 verified; TP-071 out-of-scope) |
| F-025 performance | P01–P05/P08/stress fixed-RTL (−20.67% / −24.60%); CFG-09/10/11/12 sweep | 10 | A-030 | V* in-scope (P06/P07/P09 out-of-scope; claims unconfirmed) |
| F-027 IBTB | B13 (leaf + `bpu_ibtb`/`bpu_indirect`); C07/C12 | 02/05/13 | A-031/032/033; FV-013 | V |

### 6.2 L1/L2 tests B01–B16

| ID | Уровень / реализация | Результат |
|---|---|---|
| B01–B04, B07, B09 | L1 (`bp_smoke`, `bp_loop/pattern/callret/alias/reset_directed`) | PASS, 0 mismatches, SVA 0; B01 2 568, B02–B04/B07/B09 — [`bp_tests.md`](../tb/uvm/bp/docs/tb/bp_tests.md) |
| B05, B06, B08, B13–B16 | core harness (CO-01) over `bpu_safe`, `bpu_btb_alias`, `bpu_entered_high`, `bpu_straddle`, `bpu_rvclo`, `bpu_midword`, `bpu_rvc_loop`, `bpu_alias_loop`, `bpu_misfetch`, `bpu_ibtb`, `bpu_indirect`, `bpu_rand*`, `bpu_rvclo_odd`, `bpu_misfetch_rvi`, `bpu_alias_mix`, `bpu_straddle_pair`, `bpu_misfetch_q4`, `bpu_smc_btb*`, `bpu_steer_rvc_misfetch`; B13 также leaf IBTB | PASS (L2 **62/62**; core UVM **77/77**, 0 mismatches); [`verification_plan.md`](verification_plan.md) §4.3 |
| B10 `bp_trace_replay` | L1 replay (P2) | **Integrated/Verified (fixed-RTL baseline `f9eeb05`; clean regression 2026-12-25):** core `+BP_TRACE` capture + L1 `bp_trace_replay`; replay PASS 622 цикла (outputs 5927/0, scoreboard 8068/0, tables 1348/2604+2604/0), capture PASS, negative control `+BP_TRACE_MUTATE=output` FAIL rc=1 (`out_err=1`); L1 **9/9**, core **77/77** → 707/962/85.8847/138/117/85.80% (+0 бинов), X 69/69 (+L1 130/0); TP-064 verified (RM-01 mutation controls; `proposals/MUT.md`); RM-02 offline (`bpsim`) dropped (final); TP-071 profile counters out-of-scope; исторически baseline 58/72 (`B10INT.md`) |
| B11 `bp_random_test` | L1 | PASS: SEED=1..4 × 1000 циклов |
| B12 `bp_stress_test` | L1 | PASS: 20k — 249 507 проверок; **1M — 12 355 091 проверка, 184 с** |

### 6.3 C01–C32, P01–P09, CFG-01..16

| ID / группа | Статус | Результат / evidence |
|---|---|---|
| C01–C13 (10 базовых, stress, indirect, print) | Verified | **62/62** L2 full-trap + memory; stress — L2 PASS, core UVM таймаут (нужен `TEST_TIMEOUT_NS`); [`test_conditions.md`](../tb/uvm/bp/docs/test_conditions.md) |
| C14–C25 `bpu_rand1..12` | Verified | 12/12 в 62/62 L2 + core UVM; ISS lock-step |
| extra `bpu_alias_loop`, `bpu_misfetch`, `bpu_trap` + 13 coverage-directed + 4 D-02/recovery (`bpu_smc_btb*`, `bpu_steer_rvc_misfetch`) | Verified | L2 **62/62** full-trap + core **77/77**; A-016 hits=1; SMC 3/3 PASS; recovery `bpu_steer_rvc_misfetch` PASS; [`test_conditions.md`](../tb/uvm/bp/docs/test_conditions.md) |
| C26 ISA (56) | **PASS** | 56/56; 14 592 инструкции; 68 trap; 56/56 memory; [`isa_tests.md`](isa_tests.md) |
| C27 wait-state sweep | **PASS** | dmem **372/372** (6×62) + **imem 372/372** full 6×62 (62/62 тестов × 6; `bpu_overlap_rvi` 6/6 — D-01 fixed/verified; `bpu_straddle_pair`/`bpu_misfetch_q4`/C31/SMC/recovery проходят все 6); I-side TB fix; A-028 exercised; historical 345/348 (D-01 open), 315/318 (6×53), 288/288 (6×48) |
| C28 core UVM | PASS | **77/77** coverage-прогон (67 уникальных hex; 55 обычных + 22 специальных), 0 mismatches; 707/962, score 85.8847; `-a` 78/78 → 710/962/86.0599; [`bp_coverage.md`](../tb/uvm/bp/docs/tb/bp_coverage.md) |
| C29 4-state X run | **PASS (sim)** | `run_x4.sh` на `f9eeb05` (`/tmp/fixint_logs/x4.log`, `/tmp/x4_fixint/`): L1 X-bench 130/0; core all-on **69/69** (58 plain + 11 special; 61 non-stress), `xfail=0`, SVA0; injection active; формальный 4-state — OPEN |
| C30 trap/exception directed | PASS | `bpu_trap`, `bpu_trap_*`, `bpu_fencei`, 56 ISA; 0 mismatches |
| C31 interrupts | **Integrated / Closed P2; owner follow-up OPEN** | `proposals/c31.patch` применён; 3 теста `bpu_irq_soft/ext/timer` в 62/77-наборе: L2 62/62, core 77/77, X 69/69, CFG-13 30/30; **owner 2026-12-21 requires follow-up**: vectored `mtvec` DUT test, `mtime` model, IPIC inputs, NMI/debug/WFI/late-reset with pending IRQ, deterministic timing; IPIC line0/timing caveat; §5.1 |
| C32 mid-run reset | PASS | hooks `MID_RESET` + `LATE_RESET_AT_END`; `bpu_reset_trained/steered/early/midclean`, `bpu_late_trained/steered`; CG-11 `late` 4/5 закрыты, `late×clean` — proposed waiver |
| P01–P05 / P06 / P07 | **PASS / OUT-OF-SCOPE / OUT-OF-SCOPE** | Fixed RTL: **−15.54…−31.36%**, агрегат **−20.67%** (`+stress` **−24.60%**); P06/P07 out-of-scope (owner 2026-12-21); [`performance.md`](performance.md) |
| P08 / P09 | **PASS / PARTIAL (out-of-scope full)** | P08 build-local 7 макросов, RVFI/memory/ISS идентичны; P09 — M6 micro sweep (CFG-01/02/09/10/11/12), полный P09 out-of-scope/deferred |
| CFG-01, 02, 09, 12 | **PASS** | **62/62** + 7 micro каждый (62-набор, fixed RTL, 206 s total matrix); [`config_matrix.md`](config_matrix.md) |
| CFG-03..08, 10, 11, RAS8, Q2OFF | **PASS** | 10/10 каждый; CFG-10/11 — micro sweep; RAS 2/4/8; triage baseline |
| CFG-13 / CFG-15 / CFG-14 / CFG-16 | **PASS / PASS / PASS(4-state sim) / EXCLUDED** | CFG-13 **30/30** RVC-free (rv32im exclusions: 25 `c.*` + 3 `.word 0xE009`-only + 2 extra; `bpu_smc_btb`/`bpu_steer_rvc_misfetch` included); CFG-15 **37×6/6** directed; CFG-14 4-state all-on **69/69** + X-монитор (`run_x4.sh`; 58 plain + 11 special; формальный 4-state open); CFG-16 F18 не собирался |

### 6.4 CG, SVA, FV → evidence

- **CG-01..13:** покрытие/adjusted/remaining — таблица §4.2.1. Статусы: CG-01/05/07/11/13 — 100% только при waivers (5/8/6/5/3); **CG-12 — 13/13 = 100% без waivers**; **CG-02 100% (77/77, 15 waivers)**, **CG-03 100% (122/122, 59)**, **CG-04 98.5% (66/67, 7)**, **CG-06 99.0% (96/97, 25)**, CG-08 97.3% (2, вне M2) — ≥95% при waivers; CG-10 30.1% default 77-прогон (`-a` 44/136; merged 710/962); CG-09 default-run 38.7%, M6 config-matrix merged 31/34 (91.2%, 31/31 при 3 structural proposed waivers); default-run 12/34. Первичные тесты и обоснования — [`bp_coverage.md`](../tb/uvm/bp/docs/tb/bp_coverage.md).
- **SVA BPU-A-001..037:** **37 ID**, 0 failures; L1 A-001..011/019/031/032 (`bp_assertions.sv`), core A-012..018/020..030/032..037 (`bp_core_assertions.sv`, A-012 обновлён, **A-037** новый); A-016 hits=1; A-028 hold-ветка exercised (`req_no_ack>0`, fails=0); A-035 directed gap закрыт (`bpu_rvclo_odd`, `unaligned=1`); **A-037** suppressed=1455 (12 прогонов)/steer=30112 (43 прогона), fails=0 в 77 coverage-логах; cover fallback; мутации — [`assertions.md`](../tb/uvm/bp/docs/assertions.md).
- **FV-001..016:** FV-001/002 BHT, FV-003/004/005 BTB, FV-006 RAS, FV-013 IBTB — PROVEN unbounded (малые конфигурации); FV-007/008/009(IFU)/011/014 IFU — BOUNDED PASS d6..10 (IFU covers 17/17, mutations 2/2); FV-010/FV-016/EXU-side FV-009/F-018/F-019 — BOUNDED PASS d4/5 (EXU covers 32/32, mutations 7/7); re-run 2026-12-25 подтвердил: leaf 59 covers, mut 4/4; FV-016 — coherent learning + limitation (corrupt/non-SMC EXU target compare не закрыт, owner decision); FV-012 partial (leaf + IFU/EXU reset; 4-state нет); default sizes/4-state/FV-014 unbounded/assumptions open — §4.4 и [`formal/REPORT.md`](formal/REPORT.md).

---

## 7. Exit criteria and sign-off

Полный checklist — [`verification_checklist.md`](verification_checklist.md).

### 7.1 Milestones

| Milestone | Статус | Комментарий |
|---|---|---|
| M1 Plan & environment | **MET** | L1/L2/core UVM, RM-01/ISS, SVA, coverage model, formal harness |
| M2 Block-level closure | **OPEN** | coverage **707/962 (73.49%)** (77 прогонов), adjusted **85.80%** (707/824); 138 proposed waivers не одобрены; **117 remaining** (CG-04 1, 06 1, 08 1, 09 19, 10 95); CG-01..07/11..13 ≥95% при waivers (CG-02/03 100%, **CG-04 98.5%**, **CG-06 99.0%**); CG-09 config-matrix 31/34 (31/31 при 3 waivers); CG-10 41/136 default 77 (`-a` 44/136 → 710/962, 86.0599, 114 remaining, 86.17%); 3 remaining-кандидата (не proposed); owner: waivers — отдельный пересмотренный/минимизированный список |
| M3 Core-level functional closure | **PARTIAL** | **62/62** + 56/56 + dmem **372/372** + imem **372/372** (6×62) + 50+12 + A-016/A-035/A-028/**A-037** + B12 1M + C29/CFG-14 (**69/69**, 4-state sim) + **D-01/D-02 Fixed/Closed (verified)** + **B10/TP-063/F-026 Integrated/Verified** (L1 9/9, core 77/77 → 707/962, X 69/69) + **TP-064 Implemented/Verified** (RM-01 mutation controls; RM-02 `bpsim` dropped — final). **Открыто:** **C31/OI-03 follow-up** (owner-required), **RAS check на `fence.i` выполнен 2026-12-25 (архитектурной ошибки нет; RTL не менялся; test proposal)**, формальный 4-state (M4); TP-071 profile counters out-of-scope |
| M4 Formal closure | **OPEN** | Re-run 2026-12-25 PASSED bounded/small-config: leaf 59 covers, mut 4/4; IFU d8 covers 17/17 depth 10, mut 2/2; EXU d4/d5 covers 32/32, mut 7/7; FV-001..006/013 unbounded только малые конфигурации; FV-016 limitation (не закрыт), default sizes/4-state/FV-014 unbounded/assumptions open; **owner 2026-12-21 требует сильнее** (default sizes, снять FV-016 limitation, 4-state) |
| M5 Performance closure | **MET (in-scope)** | Fixed RTL: P01–P05 **−20.67%**, +stress **−24.60%** (`lfsr` 51598, `mix` 26049, `stress` 352611); IPC 0.775/0.825; CG-10 41/136 default 77 (`-a` 44/136); CFG-12 waiver pending; claims unconfirmed; P06/P07/P09 out-of-scope (P09 partial) |
| M6 Coverage closure — **owner 2026-12-21: interim xsim (`--cc_type sbct`); инструмент для FSM/MC-DC позже (deferred, не waiver); закрытие покрытия тестами; исключения пересмотреть/минимизировать** | **PARTIAL** | Fixed RTL: matrix **52/52** (CFG-01/02/09/12 **62/62**, CFG-13 **30/30**, 206 s, `failures=0`); CG-09 **31/34** (13/13 PASS; 3 structural proposed; default-run 12/34); codecov **118/118** (62 BPU + 56 ISA; BPU 95.45/95.24/92.86/**50.16**, IFU 94.57/93.79/90.35/74.73, EXU 91.21/88.00/82.11/76.83, scope 93.39/91.99/87.12/64.99; +1/+1/+6/+28 vs C31-baseline); targets §5.3 not met; FSM/MC-DC не измерены (deferred); interim xsim flow implemented/run 2026-12-25 (77/77, `-a` 78/78; SCOPE 94.36/91.86/93.33/6.35%); waivers/exclusions not approved (review 118/11/9 prepared; T-1/T-3/T-4 implemented/analyzed in `proposals/WTESTS.md`: T-1 closes 2 bins -> 709/962 on 64-test run, T-3/T-4 not reachable -> W-33/N-3 rationale; not integrated); CFG-14 4-state **69/69** executed |
| M7 Release sign-off | **OPEN (D-01/D-02 fixed; owner-required follow-ups + backend ASIC sign-off (FPGA measured 2026-12-25) + final regression pending)** | CO-01/plan approved 2026-12-21; RTL fixes + contracts approved 2026-12-22; clean regression 2026-12-25 PASS ([`proposals/FIXINT.md`](proposals/FIXINT.md)); owner-required: C31 follow-up (tests/models validated in isolation: `proposals/C31F.md`; integration pending), stronger formal, waivers approval/minimized list + tests (T-1 closes 2 bins; `proposals/WTESTS.md`), coverage-closing tests; RAS check and interim xsim flow done 2026-12-25; backend FPGA measurements done (`proposals/BACKEND.md`; FPGA core-cluster only, ASIC target/PDK still absent); final clean-tree regression + review + sign-off pending |

### 7.2 Exit checklist (§12.2)

| # | Критерий | Статус | Evidence | Gap / action / owner |
|---|---|---|---|---|
| 1 | Feature list frozen; все P1 features verified | **PARTIAL** | §6.1 | CO-01/Rev. 1.1 approved 2026-12-21; D-01/D-02 fixed/verified; owner 2026-12-21: C31 follow-up, stronger formal, backend (FPGA measured 2026-12-25; ASIC sign-off open), waiver approval/minimize exceptions (review 118/11/9 done 2026-12-25; T-1/T-3/T-4 implemented/validated in isolation (`WTESTS.md`), T-2 plan; not integrated); RAS check and xsim flow done 2026-12-25; F-023 CG-09, CG-06/CG-10 остатки; owner/lead |
| 2 | Coverage 100% bins or approved waivers (waiver log) | **OPEN** | **707/962 (73.49%); adjusted 85.80%** (77 прогонов); 138 proposed + **117 remaining** (`-a`: 710/962, CG-10 44/136, 114 remaining, 86.17%); CG-09 matrix 31/34, 3 structural proposed; 3 remaining-кандидата — не proposed | Approve/close 138 with separate revised/minimized list + close 117 or change order; lead + design owner |
| 3 | Code coverage targets met; exclusions reviewed/signed | **OPEN** | BPU 95.45/95.24/92.86/**50.16**; IFU 94.57/93.79/90.35/74.73; EXU 91.21/88.00/82.11/76.83; scope 93.39/91.99/87.12/64.99 (**118/118** tests; Verilator provisional); FSM/MC-DC not measured | Close toggle/IFU/EXU gaps with tests; interim xsim flow done 2026-12-25 (77/77, `-a` 78/78; SCOPE 94.36/91.86/93.33/6.35%); FSM/MC-DC tool later (deferred, not waiver); exclusions minimized/reviewed; lead + design owner |
| 4 | All SVA fail-free; cover properties hit | **MET (cover fallback)** | **37 ID**, 0 failures; A-016 hits=1; A-035 directed gap закрыт; A-028 hold-ветка exercised (`req_no_ack>0`, fails=0); **A-037** suppressed=1455/steer=30112, fails=0; cover fallback | Принять cover-fallback (процедурные счётчики); lead |
| 5 | Formal: P1 proven/bounded, no open CEX, assumptions reviewed | **OPEN** | Re-run 2026-12-25: leaf 59 covers, mut 4/4; IFU d8 covers 17/17, mut 2/2; EXU d4/d5 covers 32/32, mut 7/7; FV-001..006/013 PROVEN unbounded (small configs); defaults not proven; FV-016 limitation (не закрыт); FV-014 unbounded; 4-state open | Owner requires stronger: default sizes/parametric argument, remove FV-016 limitation (EXU target compare), 4-state, unbounded/bound justification, approve assumptions; formal engineer + lead |
| 6 | Regression 100% on release tree hash clean checkout, full matrix, no flakes | **PARTIAL — clean regression on fixed baseline PASS; release commit pending** | Clean 2026-12-25 (`f9eeb05`): L1 9/9, **62/62**, 56/56, dmem **372/372** + imem **372/372**, 52/52 configs (62/62), **118/118** codecov, **69/69** X-sweep, **77/77** coverage 707/962; `-a` 78/78 → 710/962; repeat_match=yes; formal PASSED | Final clean-tree regression at release commit (after remaining owner-required work); flake check; lead |
| 7 | Reference models validated (mutation; cross-model RM-01↔RM-02 not applicable — `bpsim` dropped); ISA validated | **PARTIAL (TP-064 verified; D-01/D-02 contract updated)** | **TP-064 Implemented/Verified:** RM-01 mutation controls 9/9 kinds caught (`+BP_MODEL_MUTATE`; default off; independence controls PASS); formal leaf 4/4, EXU 7/7, IFU 2/2; RM-01 updated for D-01 contract and D-02 `btb_flush`; replay `bp_trace_replay` PASS (622 цикла, negative control FAIL rc=1); RM-01↔RM-02 cross-model not claimed (RM-02 dropped) | Script SVA mutations (optional); lead/L1 |
| 8 | Performance validated; §8.5 met or waived; benchmark out of scope | **PARTIAL** | Fixed RTL: P01–P05 **−20.67%**, +stress **−24.60%**; 7/7 faster; deterministic; claims unconfirmed; CFG-12 +13.81% vs CFG-02 (queue-depth effect; waiver candidate) | CFG-12 decision; record P09 partial/P06-P07 out-of-scope; backend separate; lead/performance |
| 9 | Config matrix builds & passes; disabled config equals baseline | **MET (scope §9.1)** | 52/52 configs (62-test set, 206 s, `failures=0`); CFG-01/02/09/12 **62/62**; CFG-13 **30/30**; combos 6/6×37; CFG-02 stream identical | CFG-15 6 directed (plan scope, residual risk) |
| 10 | Zero open S1/S2; S3 waived/expiry; all triaged | **PARTIAL (D-01/D-02 closed; owner follow-ups open)** | **D-01/OI-11 Fixed/Closed (verified)** (`7c15546`; imem 372/372, A-037 fails=0); **D-02/OI-13 Fixed/Closed (verified)** (`7781aa6`; SMC 3/3, imem 372/372); **C31 follow-up open** (owner 2026-12-21); **RAS check done 2026-12-25 (no arch error)**; CFG-12 — S3 limitation without waiver; A-05 accepted | Close C31 follow-up; RAS check done 2026-12-25; approve CFG-12 waiver/decision; maintain defect/waiver log; lead + design owner |
| 11 | Reset/X pass in 4-state (xsim), no X to architectural outputs | **PARTIAL (sim PASS; formal open)** | xsim 4-state; `run_x4.sh` X-injection (`f9eeb05`): L1 **130/0**, core **69/69**, `xfail=0`, SVA0, injection active; CFG-14; reset hooks; A-004; CG-11 x_free; формальный 4-state (FV-012) open | Owner requires stronger formal incl. 4-state; lead/L2 |
| 12 | Verification report issued | **MET (issued; review pending)** | этот отчёт + checklist + [`proposals/FIXINT.md`](proposals/FIXINT.md) | Review/baseline (п.13); sign-off block §10 |
| 13 | Plan/test/coverage docs reviewed & baselined; tree hash recorded | **OPEN** | Plan Rev. 1.1 + CO-01 + RU copy approved 2026-12-21; waiver list not approved (separate list requested); owner decisions 2026-12-21/22 logged; report/plan/checklist/performance updated 2026-12-25; release-hash baseline pending | Owner approve final waiver list; commit & baseline at release hash; lead/owner |

### 7.3 Sign-off recommendation

> **Sign-off recommendation: DO NOT SIGN OFF yet.** D-01/D-02 fixed/verified and the clean
> regression on `f9eeb05` passes, but §12.2 is not satisfied: **M2, M4, M6, M7 открыты**,
> **M3 PARTIAL** (C31 follow-up; RAS check completed 2026-12-25), **backend FPGA core-cluster измерен 2026-12-25 (`proposals/BACKEND.md`); ASIC sign-off открыт**. Требуется §7.4.

### 7.4 Условия для закрытия

- **(a) CO-01 owner approval** — **выполнено 2026-12-21** (plan Rev. 1.1 + CO-01 + RU copy
  approved by owner). RTL fixes/contract changes approved 2026-12-22.
- **(b) M2 closure** — approve 138 proposed waivers (lead + design owner, §5.5/§12.3) **отдельным
  пересмотренным/минимизированным списком** (owner 2026-12-21: проверить необходимость всех
  138 и сократить) и закрыть **117 remaining** **или** change order по M2-цели; подтвердить
  метрику (бины vs Score, OI-10); решить 3 remaining-кандидата в waiver
  (`rvc×p1×rviun_straddle`, `steer_misfetch×halfword`, `imem×yes`; D-02 fixed: `rvc×p1` —
  SMC-прототип не интегрирован; `halfword` SMC не снимает; `imem` timing invariant).
- **(c) M4 disposition (owner требует сильнее)** — default sizes/параметрический аргумент,
  4-state X (FV-012), unbounded IFU/EXU или обоснование bound, снятие FV-016 limitation
  (EXU target compare для corrupt/non-SMC target) / решение owner, FV-014 unbounded/GSHARE,
  approval assumptions A-env-1..7/A-exu-1..5 (re-run 2026-12-25: leaf 59 covers, EXU d4/5
  covers 32/32, IFU d8 covers 17/17 — bounded only). Formal engineer + lead + design owner.
- **(d) M6 disposition** — §5.3 targets (toggle/IFU/EXU) или versioned exclusions; interim
  **xsim 2023.2 `--cc_type sbct`** flow + baseline run; FSM/MC/DC tool позже (deferred, не
  waiver); тесты на закрытие покрытия; CG-09 31/34 config-matrix (approve 3 structural
  waivers); CFG-14 (69/69 sim). Lead + L1/L2 + design owner.
- **(e) M3 closure** — **D-01/OI-11** и **D-02/OI-13** — **Fixed/Closed (verified)**
  (`7c15546`, `7781aa6`; merged `b91cee9`; collateral `f9eeb05`; contract changes approved
  2026-12-22; clean regression 2026-12-25: 62 теста/77 прогонов, 707/962/85.8847/138/117/85.80%,
  imem/dmem 372/372, A-037 fails=0, SMC 3/3, X 69/69, matrix 52/52 (CFG-13 30/30), codecov
  118/118; optional `-a` 78/78 → 710/962/86.0599/CG-10 44/136/114/86.17%; M5 fixed-RTL:
  `lfsr` 51598, `mix` 26049, `stress` 352611, P01–P05 −20.67%, +stress −24.60%). **Остаётся
  открытым:** **C31/OI-03 follow-up** (векторный `mtvec` тест, модель `mtime`, прочие входы
  IPIC, NMI/debug/WFI/late-reset с ожидающим IRQ, детерминированность timing); **RAS check на
  `fence.i` выполнен 2026-12-25 (архитектурной ошибки нет; RTL не менялся; test proposal)**; формальный 4-state (M4); TP-071/F-026 profile
  counters, P06/P07/P09 — out-of-scope (owner); RM-02 `bpsim` dropped (final); TP-064
  verified. L2 engineer + lead.
- **(f) Final clean-tree regression at release commit** — выполняется **после** закрытия
  owner-required работ (C31 follow-up, stronger formal, backend ASIC sign-off (FPGA measured 2026-12-25), coverage-closing tests,
  waivers approval/minimized list; RAS check и interim xsim flow выполнены 2026-12-25). Текущая clean-регрессия на fixed-RTL baseline `b91cee9`+`f9eeb05`
  (`proposals/FIXINT.md`, 2026-12-25): **62 теста / 77 прогонов / 67 hex** — L1 9/9, L2
  **62/62**, ISA **56/56**, dmem **372/372**, imem **372/372**, config **52/52** (CFG-01/02/09/12
  **62/62**, CFG-13 **30/30**, 206 s), CG-09 13/13 → **31/34**, coverage **77/77 → 707/962**,
  138/117, adjusted 85.80%; optional `-a` **78/78** → **710/962 = 73.80%**, Score 86.0599,
  CG-10 44/136, remaining 114, adjusted 86.17%; codecov **118/118** (62 BPU + 56 ISA,
  provisional), X-sweep **69/69** (+L1 130/0), formal bounded PASSED (leaf 59 covers/4/4;
  EXU d4/d5 32/32, 7/7; IFU d8 17/17, 2/2), M5 fixed-RTL (`lfsr` 51598, `mix` 26049,
  `stress` 352611; P01–P05 −20.67%, +stress −24.60%; `performance.md` §4); записать tree hash.
  Historical: pre-fix proposal packages (55/56/58/59-set) — §5.1.
- **(g) Report review** — review отчёта/checklist/плана, устранить §5.5, обновить OI-05/OI-10,
  закоммитить и заbaseline-ить документы на release-хеше; **TP-064 закрыт RM-01 mutation
  controls; RM-02 offline (`bpsim`) dropped/вне scope (cross-model не заявляется); TP-071
  profile counters out-of-scope (owner 2026-12-21)**. Lead + reviewers.

---

## 8. Risks and residual risk

| # | Риск | Вероятность / влияние | Остаточный риск / рекомендация |
|---|---|---|---|
| R1 | Functional coverage не закрыт; 138 waivers не одобрены (M2) | В / В | Sign-off необоснован; приоритет 1 — approve/close 138 **отдельным пересмотренным/минимизированным списком** (owner 2026-12-21) + **117 remaining** (`-a`: 114) или change order; не выдавать 85.80% adjusted за 100%; 3 remaining-кандидата в waiver (не proposed; D-02 fixed: `rvc×p1` — прототип не интегрирован, `halfword` SMC не снимает, `imem` timing invariant) |
| R2 | Formal-пробелы: default sizes, bounded IFU/EXU, 4-state, FV-016 limitation, FV-014 unbounded, assumptions | С / В | Re-run 2026-12-25: leaf 59 covers/4/4, EXU 32/32/7/7, IFU 17/17/2/2 — bounded/small-config; **owner требует сильнее** (default sizes, снять FV-016 limitation/EXU target compare, 4-state FV-012, FV-014 unbounded, утверждение assumptions); FV-016 corrupt/non-SMC limitation остаётся (вариант B не реализован), хотя SMC+`fence.i` путь закрыт D-02 fix; приоритет 2 |
| R3 | Code coverage: toggle 50.16%, IFU/EXU ниже целей, FSM/MC-DC нет | В / С | Структурная полнота не подтверждена; Verilator provisional; приоритет 3 — interim xsim (`--cc_type sbct`) flow + тесты на закрытие + пересмотренный список исключений; FSM/MC-DC — инструмент позже (deferred, не waiver) |
| R4 | M3-остатки: формальный 4-state (C29 sim закрыт 69/69), **C31/OI-03 follow-up** (owner 2026-12-21: vectored `mtvec`, `mtime` model, IPIC inputs, NMI/debug/WFI/late-reset, deterministic timing), **RAS check на `fence.i` выполнен 2026-12-25 (архитектурной ошибки нет; RTL не менялся; test proposal)**, TP-071/F-026 profile counters (out-of-scope); D-01/D-02 fixed/verified; B10/TP-063 Integrated/Verified; TP-064 verified | С–В / В | X-устойчивость проверена в 4-state симуляции (69/69, xfail=0); формальный 4-state не проверен; C31 follow-up — открытая работа по требованию owner; RAS check выполнен 2026-12-25; TP-071 out-of-scope; RM-02 dropped (scope); приоритет 4 |
| R5 | Claims не воспроизведены; CFG-12 queue2; P09 partial | В / С | Не ссылаться на Embench/CoreMark/87.9%/BHT4096 как на подтверждённые; fixed-RTL M5: P01–P05 −20.67%, +stress −24.60%; приоритет 5 — CFG-12 waiver/decision; отделить reference targets; P06/P07/P09 out-of-scope |
| R6 | Config scope: CFG-14 выполнен (69/69, 58 plain + 11 special), CFG-15 6 directed, CG-09 31/34 config-matrix (3 structural proposed) | С / С | Остаточный риск для не-дефолтных конфигураций; approve CG-09 waivers; CFG-15 6 directed residual; полный ISA на всех 52 CFG не запускался |
| R7 | Baseline/release hygiene: результаты на разных коммитах; clean-регрессия выполнена на `f9eeb05`, не на release commit | С / С | Приоритет 6 — release commit + clean-tree regression (f) после оставшихся работ; документы обновлены 2026-12-25 ([`proposals/FIXINT.md`](proposals/FIXINT.md)), заbaseline-ить на release-хеше |
| R8 | Reference-model validation: **TP-064 закрыт** (RM-01 mutation controls 9/9 caught; `+BP_MODEL_MUTATE`; `proposals/MUT.md`); RM-01↔RM-02 cross-model not applicable (RM-02 `bpsim` dropped); SVA-мутации не заскриптованы | Н / С | Остаточный риск: мутационная чувствительность проверена только в L1 negative-control режиме; cross-model не заявляется; SVA-мутации по-прежнему ручные |
| R9 | RAS wrong-path (A-05/OI-09); **RAS check 2026-12-25: архитектурной ошибки нет; stale RAS prediction исправляется EXU; RTL не менялся; test proposal** | С–Н / Н | Принятое ограничение (release notes); RAS check completed 2026-12-25; optional blanket flush/restore future release; OI-05/OI-10/статусы обновлены 2026-12-25 |
| R10 | **D-01/OI-11 — Fixed/Closed (verified)** (`7c15546`, merged `b91cee9`; contract change approved 2026-12-22; collateral `f9eeb05`) | Н / Н (закрыт) | Clean-регрессия 2026-12-25: imem **372/372** (`bpu_overlap_rvi` 6/6), L2 62/62, core 77/77, A-037 suppressed=1455/steer=30112 fails=0, X 69/69, formal IFU d8 covers 17/17; `bpu_steer_rvc_misfetch` + special `bpu_overlap_rvi_imemwait0`; historical pre-fix: imem 345/348, proposal `d01fix`, coverage −3 бина (recovered) |
| R11 | Остаточные coverage-бины: 3 remaining-кандидата в waiver (не proposed); SMC-прототип не интегрирован; coverage 707/962/138/117 | Н / Н | Recovery-тесты восстановили 3 бина (CG-02 `cond_rvc\|steer_misfetch`, CG-06 `steer_misfetch×p2`, CG-08 `q0\|h1` special) — 707/962, score 85.8847, 138/117, 85.80% — совпадает с C31-baseline; `-a` → 710/962, 86.0599, 44/136, 114 remaining, 86.17%. 3 remaining-бина: CG-04 `rvc×p1×rviun_straddle` (hit=0; SMC-прототип `bpu_smc_rvc_p1` не интегрирован; после D-02 fix stale-BTB путь исчез), CG-06 `steer_misfetch×halfword` (hit=0; SMC не снимает), CG-08 `imem×yes` (hit=0; timing invariant). Full fixed-RTL package clean: 62/77, L2 62/62, imem/dmem 372/372, X 69/69, matrix 52/52, codecov 118/118 |
| R12 | **D-02/OI-13 — Fixed/Closed (verified)** (`7781aa6`, merged `b91cee9`; contract change approved 2026-12-22; collateral `f9eeb05`); FV-016 corrupt/non-SMC limitation остаётся в M4 | Н / Н (дефект закрыт) | SMC+`fence.i` stale-BTB путь устранён flush/invalidate BTB на `fence.i` (flush приоритетнее записи); UVM-модель `btb_flush` обязательна; SMC-регрессии `bpu_smc_btb*` 3/3 PASS на CFG-01/02/06/15-* (в 62/77-наборе); L2 62/62, imem 372/372, core 77/77, X 69/69, formal leaf/EXU/IFU PASSED bounded. Открыто (M4): EXU не сравнивает corrupt/non-SMC target — FV-016 limitation/owner decision (вариант B не реализован); `bpu_smc_rvc_p1` не интегрировать |
| R13 | **Backend: FPGA core-cluster измерен 2026-12-25 (`proposals/BACKEND.md`; fixed vs pre-fix); ASIC sign-off открыт — нет PDK/OpenSTA/SAIF** | С / В | Owner 2026-12-21: backend обязателен для sign-off; FPGA-часть выполнена (durable Vivado/Yosys логи; raw utilization/power reports не сохранены — regenerate ~20мин); для ASIC sign-off нужны целевая PDK и STA/power с реальной активностью; до этого M7 не закрывается |

**Residual risk после (a)–(g):** остаются принятые ограничения (RAS check выполнен 2026-12-25 — архитектурной ошибки нет, flush/restore future release; P06/P07/P09 и TP-071 out-of-scope, F18/gshare, 4-state только симуляция,
formal small-config/bounded если не усилен, microbenchmark-only performance); они должны быть
явно перечислены в sign-off как accepted limitations или закрыты. Без (b)–(g) (с учётом
выполненного (a)) sign-off не рекомендуется.

## 9. Evidence index

**Документы (tracked).** План и отчёты: [`verification_plan.md`](verification_plan.md), [`isa_tests.md`](isa_tests.md), [`performance.md`](performance.md), [`config_matrix.md`](config_matrix.md), [`code_coverage.md`](code_coverage.md), [`owner_decisions.md`](owner_decisions.md), [`proposals/FIXINT.md`](proposals/FIXINT.md), formal — [`formal/REPORT.md`](formal/REPORT.md), [`formal/README.md`](formal/README.md), [`formal/RESULTS.log`](formal/RESULTS.log), [`formal/RESULTS_extra.log`](formal/RESULTS_extra.log). Окружение/методика: [`environment.md`](../tb/uvm/bp/docs/environment.md), [`assertions.md`](../tb/uvm/bp/docs/assertions.md), [`test_conditions.md`](../tb/uvm/bp/docs/test_conditions.md), [`verification_questions.md`](../tb/uvm/bp/docs/verification_questions.md), [`bp_coverage.md`](../tb/uvm/bp/docs/tb/bp_coverage.md), [`scripts.md`](../tb/uvm/bp/docs/tb/scripts.md), [`bp_tests.md`](../tb/uvm/bp/docs/tb/bp_tests.md), [`bp_pred_harness.md`](../tb/uvm/bp/docs/tb/bp_pred_harness.md), [`bp_ref_model.md`](../tb/uvm/bp/docs/tb/bp_ref_model.md), [`bp_scoreboard.md`](../tb/uvm/bp/docs/tb/bp_scoreboard.md). Claims (reference only): [`all_measurements.md`](all_measurements.md), [`embench_suite.md`](embench_suite.md), [`trace_accuracy.md`](trace_accuracy.md), [`recommended_config.md`](recommended_config.md). History: [`proposals/D01_FIX.md`](proposals/D01_FIX.md), [`D02_FIX.md`](proposals/D02_FIX.md), [`COMBINED.md`](proposals/COMBINED.md), [`RECOVERY.md`](proposals/RECOVERY.md), [`INTEGRATED_C31.md`](proposals/INTEGRATED_C31.md), [`SMC_FINDINGS.md`](proposals/SMC_FINDINGS.md), [`B10INT.md`](proposals/B10INT.md), [`MUT.md`](proposals/MUT.md).

**Скрипты (tracked):** [`tb/uvm/bp/run.sh`](../tb/uvm/bp/run.sh), [`core/run.sh`](../tb/uvm/core/run.sh), [`core/run_cov.sh`](../tb/uvm/core/run_cov.sh); [`sim/bpu_l2/build_l2.sh`](../sim/bpu_l2/build_l2.sh), [`run_l2.sh`](../sim/bpu_l2/run_l2.sh), [`run_l2_sweep.sh`](../sim/bpu_l2/run_l2_sweep.sh), [`run_isa.sh`](../sim/bpu_l2/run_isa.sh), [`sim/build_isa_tests.sh`](../sim/build_isa_tests.sh), [`sim/build_bpu_tests.sh`](../sim/build_bpu_tests.sh); [`sim/run_perf.sh`](../sim/run_perf.sh), [`sim/run_cfg.sh`](../sim/run_cfg.sh), [`sim/run_cfg_cg09.sh`](../sim/run_cfg_cg09.sh), [`sim/run_codecov.sh`](../sim/run_codecov.sh); [`formal/run_formal.sh`](formal/run_formal.sh), [`formal/run_integration.sh`](formal/run_integration.sh); ISS/компараторы — [`sim/rvfi_coverif/rv32_iss.c`](../sim/rvfi_coverif/rv32_iss.c), [`sim/bpu_l2/iss_main.c`](../sim/bpu_l2/iss_main.c), [`l2_compare.py`](../sim/bpu_l2/l2_compare.py), [`mem_compare.py`](../sim/bpu_l2/mem_compare.py). Назначение — [`scripts.md`](../tb/uvm/bp/docs/tb/scripts.md).

**Артефакты clean-регрессии fixed RTL (`f9eeb05`, 2026-12-25; `/tmp` — ephemeral; durable
сводка — [`proposals/FIXINT.md`](proposals/FIXINT.md)):**
- `/tmp/fixint_logs/` — `l1_*.log`, `replay_callret.log` (622 цикла; outputs 5927/0, scoreboard 8068/0, tables 1348/2604+2604/0), `capture_callret.log`, `replay_neg_output.log` (FAIL rc=1, `out_err=1`), `l2.log` (62/62), `isa.log` (56/56), `dmem.log` (372/372), `imem.log` (372/372), `cov77.log` (77/77; 707/962; 85.8847), `cov78.log` (78/78; 710/962; 86.0599), `x4.log` (L1 130/0; core 69/69), `cfg.log` (52/52; 206 s; CFG-01/02/09/12 62/62; CFG-13 30/30), `cg09.log` (13/13; merged 31/34), `codecov.log` (118/118), `formal_leaf.log` (59 covers; 4/4 mut), `formal_exu.log` (d4/5; 32/32; 7/7), `formal_ifu.log` (d8; 17/17; 2/2), `rc*.txt`.
- Work dirs: `/tmp/fixint_bpu` (62 hex), `/tmp/fixint_isa` (56 hex), `/tmp/fixint_l2`, `/tmp/fixint_bp`, `/tmp/fixint_core`, `/tmp/fixint_cov_work` (77-run coverage, 67 hex), `/tmp/fixint_cov_work_a` (78-run, 68 hex), `/tmp/x4_fixint` (`summary.txt`; 69 runs), `/tmp/fixint_cfg` (52 configs), `/tmp/fixint_cg09`, `/tmp/fixint_codecov/work/` (`coverage_summary.md`, `uncovered.txt` sha256 `abdb8455…`, `uncovered_toggle.txt` `7d5f6ef2…`), `/tmp/fixint_a.sh`/`_b.sh`/`_c.sh`.
- **Исторические артефакты (C31-baseline 58/72 и pre-fix proposal-валидация; `/tmp` ephemeral):** `/tmp/c31int_*` (58/72: 707/962, 114/114, imem 345/348, matrix 52/52, X 64/64), `/tmp/c31int_cov_work/report/{xcrg_func_cov_report.txt,cov_summary.txt,tests.list}`, `/tmp/c31int_cfg/`, `/tmp/c31int_codecov/work/`, `/tmp/x4_c31int/`, `/tmp/m6c/`, `/tmp/m6d_rv32im/`, `/tmp/int2_cov_work*` (proposal 77/78), `/tmp/combined_*`, `/tmp/d02fix_*`. Durable proposal-копии — [`proposals/README.md`](proposals/README.md) (`d01fix*.patch`, `d02fix*.patch`, `combined*.patch`, `rec_special.patch`, `smc_diag/`, `C31INT_REPORT.md`, `INTEGRATED_C31.md`, `RECOVERY.md`, `B10INT.md`, `MUT.md`).

**Коммиты (актуальные):** `7c15546` — D-01 RTL fix (`1 defect early`, +29/−22); `7781aa6` — D-02 RTL fix (`2 flush table`, +31/−5); `66c068d` — owner approval record 2026-12-22; `b91cee9` — merge `bpd` into verification baseline (fixed RTL); `f9eeb05` — fixed-RTL collateral (model `btb_flush`, A-037/A-012, formal, scripts, 4 tests + special). **Ранее:** `8582d33` — interim code-coverage tool decision (xsim 2023.2 `--cc_type sbct`; FSM/MC-DC later); `0d48c39` — owner decisions 2026-12-21; `6aa8826` — plan Rev.1.1/CO-01 approval; `8544964` — B10 integration; `6382ef0` — C31 integration; `8b25359` — pre-fix design baseline; `e08ca8d` — cycle-6 data/verification commit; `7e484a4` — cycle-6 docs; `ee03f65`/`2a9dd7e`/`5921c5e`/`ae40691`/`c6a7cea` — M1/M2 env, RM-01, harness, SVA; `63d875c`/`02f6327`/`0b609a5` — coverage model, ISS CSR/trap, B12 1M; `5aef547`/`484eee4` — A-016, coverage closure, 13 directed, full-trap L2; `17910f6`/`4d5a0a1` — M5; `bd76e6b`/`c32c8bf`/`45a8d88` — M6, formal RAS/IFU; `84a2577`/`dc97c65` — clean coverage/41-test/246 sweep docs; `81947cd`/`a062fde`/`42b7820` — reviewer-5/links; `fd739c4` — formal retriage; `eddb118` — M7 report/checklist; `a5a8128` — CG-09 config-aware; `e733db5` — formal EXU FV-010; `0e6c52c` — coverage round2/A-035; `b15de4d` — formal sync; `9232b25` — M6 48-test re-run; `1d5d84d` — I-side TB fix/A-028; `914889b` — C29/CFG-14 X-sweep; `2e8b8ff` — reviewer-9 fixes; `2a91266` — цикл 4/5 coverage closure; `0d7c20a` — M6/C29 re-run 53-test; `fdcadb5` — D-01/OI-11 triage, M6/C29 53-test docs, formal FV-016/FV-014; `c1f4793` — reviewer-12 minor/nit; `26e3aeb` — reviewer-13 minor/nit; `afad928` — D-02/OI-13 triage, SMC-прототип (не интегрирован), FV-016 limitation reachable; `2f05e69` — proposal package validation docs (historical).

**Команды воспроизведения** (из корня; детали — [`scripts.md`](../tb/uvm/bp/docs/tb/scripts.md); fixed-RTL clean-регрессия — [`proposals/FIXINT.md`](proposals/FIXINT.md) §7):

```bash
# L1 / core UVM
./scr1/tb/uvm/bp/run.sh build && ./scr1/tb/uvm/bp/run.sh run UVM_TESTNAME=bp_smoke
./scr1/tb/uvm/bp/run.sh run UVM_TESTNAME=bp_sva_directed
./scr1/tb/uvm/bp/run.sh run UVM_TESTNAME=bp_stress_test SEED=7 CYCLES=1000000
./scr1/tb/uvm/core/run.sh build && ./scr1/tb/uvm/core/run.sh run <abs>/bpu_safe.hex PRELOAD
# L2 / ISA / sweep (fixed RTL: 62 BPU / 56 ISA / 372 dmem / 372 imem)
./scr1/sim/bpu_l2/build_l2.sh
./scr1/sim/bpu_l2/run_l2.sh -b scr1/build/l2 -t scr1/build/bpu_tests
bash scr1/sim/bpu_l2/run_isa.sh -b scr1/build/l2 -t scr1/build/isa_tests
bash scr1/sim/bpu_l2/run_l2_sweep.sh                    # dmem 6×62 = 372
ALLOW_COMMIT_MISMATCH=1 SWEEP_IMEM=1 SWEEP_PATTERNS="FFFFFFFF" \
  SWEEP_IMEM_PATTERNS="FFFFFFFF 55555555 AAAAAAAA 7FFFFFFF FFFFFEFE 00000000" \
  bash scr1/sim/bpu_l2/run_l2_sweep.sh -b scr1/build/l2 -t scr1/build/bpu_tests   # imem 6×62 = 372
# coverage / performance / config / codecov (fixed RTL: 77 прогонов, 707/962; -a 78 → 710/962)
PERF_TESTS_DIR=/tmp/cg10_perf ./scr1/tb/uvm/core/run_cov.sh -o /tmp/fixint_cov -w /tmp/fixint_cov_work
PERF_TESTS_DIR=/tmp/cg10_perf BENCH_RUNS=7 BENCH_STRESS=1 ./scr1/tb/uvm/core/run_cov.sh -o /tmp/fixint_cov_a -w /tmp/fixint_cov_work_a
bash scr1/sim/run_perf.sh            # строит perf-образы; M5 fixed-RTL подтверждён CFG-01 row
bash scr1/sim/run_cfg.sh -p 4 -j 5 && BPU_TESTS_DIR=... CFG_SRC_ROOT=... bash scr1/sim/run_cfg_cg09.sh -p 3
bash scr1/sim/run_codecov.sh --with-isa
./scr1/sim/run_x4.sh all --build --jobs 4 --out-base /tmp/x4_fixint
# formal (bounded/small-config)
cd scr1/bpd_docs/formal && ./run_formal.sh
./run_integration.sh && DEPTH=10 ./run_integration.sh
# M5 microbenchmark cycle row (fixed RTL): CFG-01 row in run_cfg output; full run_perf.sh for §4
```

**Ограничения инструментов.** xsim 2023.2: `cover property` не исполняется (XSIM 43-4127) → процедурные счётчики; `--relax` для baseline IFU; `IMEM_STALL` работает после TB `imem_hready` fix (`tb/uvm/core/scr1_memory_tb_ahb.sv`); UVM core scoreboard — legacy ISS; **owner interim для code coverage — xsim 2023.2 `--cc_type sbct` (flow implemented/run 2026-12-25: 77/77, `-a` 78/78; SCOPE 94.36/91.86/93.33/6.35%)**. Verilator 5.055: 2-state; `--coverage-fsm` — Internal Error (`toUQuad with 4-state 1'bx`, `scr1_memory_tb_ahb.sv:55`); AHB TB всегда `HRESP=OKAY`; codecoverage Verilator — provisional, не xsim `-cc`/MC/DC. Yosys 0.71/z3 5.4.1: 2-state; unit-scope `SCR1_RAS_DEPTH`; нет `sby`/других SMT; `->` в immediate assert не поддержан (`!A || B`); default sizes — timeout. Прочее: `bpu_stress` в core UVM требует `TEST_TIMEOUT_NS=4000000` (проходит с `-a`; default без stress); offline `bpsim` dropped by user (out of scope), Embench/CoreMark не запускались; gshare выключен; backend FPGA core-cluster измерен 2026-12-25 (`proposals/BACKEND.md`); ASIC sign-off открыт (нет PDK/OpenSTA/SAIF).

---

## 10. Sign-off block

| Роль | Подпись | Дата | Статус |
|---|---|---|---|
| Prepared by — verification lead, SCR1 BPU | Verification BPU SCR1 | 2026-12-25 | Отчёт обновлён (fixed-RTL baseline, clean regression 2026-12-25; **не sign-off**); D-01/D-02 fixed/verified |
| Reviewed by — verification reviewer | — | — | **Pending** (условие (g)) |
| Design owner / project owner | — | — | **Pending** (final waiver list/tests, C31 follow-up, formal stronger, backend ASIC sign-off (FPGA measured 2026-12-25), coverage-closing tests, release sign-off; RAS check и xsim flow выполнены 2026-12-25) |
| Formal engineer | — | — | **Pending** (M4 disposition: default sizes, FV-016 limitation, 4-state) |

**Заявление.** Отчёт обновлён verification lead и фиксирует фактические результаты на
**fixed-RTL baseline `b91cee9`** (`bpd@7c15546` + `bpd@7781aa6`; RTL == `bpd@7781aa6`) + collateral
**`f9eeb05`** (detached; clean regression 2026-12-25; [`proposals/FIXINT.md`](proposals/FIXINT.md)):
**62 теста / 77 прогонов / 67 hex** — L1 **9/9**, L2 **62/62**, ISA **56/56**, dmem **372/372**,
imem **372/372**, config **52/52** (CFG-01/02/09/12 62/62, CFG-13 30/30, 206 s, `failures=0`),
CG-09 **13/13 → 31/34**, coverage **707/962 = 73.49%**, Score **85.8847**, 138 proposed/117
remaining, adjusted **85.80%**; optional `-a` **78/78** → **710/962 = 73.80%**, Score **86.0599**,
CG-10 44/136, remaining 114, adjusted **86.17%**; codecov **118/118** (62 BPU + 56 ISA,
Verilator 5.055 provisional; BPU 95.45/95.24/92.86/50.16, IFU 94.57/93.79/90.35/74.73, EXU
91.21/88.00/82.11/76.83, scope 93.39/91.99/87.12/64.99), X-sweep **69/69** (+L1 130/0), formal
bounded PASSED (leaf 59 covers/4/4; EXU d4/5 32/32, 7/7; IFU d8 17/17, 2/2), M5 fixed-RTL
(`lfsr` 51598, `mix` 26049, `stress` 352611; P01–P05 −20.67%, +stress −24.60%); D-01/OI-11 и
D-02/OI-13 **Fixed/Closed (verified)**; C31/OI-03 интегрирован/закрыт P2; B10/TP-063/F-026
Integrated/Verified; TP-064 Implemented/Verified; RM-02 `bpsim` dropped (final); TP-071/P06/P07/P09
out-of-scope. Он **не является sign-off** и не может использоваться как подтверждение
готовности релиза: **M2 OPEN** (138 proposed / 117 remaining; waivers не одобрены; отдельный
пересмотренный/минимизированный список требуется); **M3 PARTIAL** (C31 follow-up — векторный
`mtvec`, `mtime`, IPIC inputs, NMI/debug/WFI/late-reset, deterministic timing; RAS check выполнен 2026-12-25 — архитектурной ошибки нет); **M4 OPEN** (owner требует сильнее: default sizes, снять FV-016
limitation/EXU target compare, 4-state FV-012, FV-014 unbounded, assumptions); **M6 PARTIAL**
(codecov targets §5.3 не met; FSM/MC-DC не измерены; interim xsim flow прогнан 2026-12-25: 77/77, `-a` 78/78; тесты на закрытие ещё не добавлены; исключения не утверждены, review 138→118/11/9 подготовлен); **M7 OPEN** (backend — FPGA core-cluster измерен 2026-12-25 (`proposals/BACKEND.md`); ASIC-синтез/STA/power с целевой PDK не выполнялся; финальная clean-tree
регрессия на release commit, review и sign-off владельцем не выполнялись). Sign-off
рекомендуется **отложить** до выполнения §7.4 (b)–(g) ((a) выполнено 2026-12-21).
