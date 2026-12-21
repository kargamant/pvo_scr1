# SCR1 Branch Prediction Unit — Verification Report (M7)

| | |
|---|---|
| **Document ID** | `SCR1-BPU-VR-001` |
| **Plan** | [`verification_plan.md`](verification_plan.md) Rev. 1.1 (change order CO-01) |
| **Design baseline** | `bpd@8b25359` (BTFN/BHT/BTB/IBTB/RAS + IFU/EXU integration) |
| **Verification commit** | **C31-integrated baseline (data commit `6382ef0`; docs `8dd7e73`/`1716dfd`/`de1ee28`/`0e5f86b`; полный пакет на C31-baseline отдельно проверен в `2f05e69` + `INTEGRATED_C31.md`, не применён; текущее обновление доков — этот коммит; RTL `scr1/src/**` не изменён — `git diff 8b25359 -- scr1/src` пуст):** **58 тестов** (46 рукописных + 12 random), **72 прогона** (54 обычных + 18 специальных, 63 уникальных hex): L2 **58/58**, ISA **56/56**, dmem **348/348**, imem **345/348** (D-01 `bpu_overlap_rvi` 3/6), X-sweep **64/64**, config matrix **52/52** (CFG-13 28/28, 208 с), CG-09 **13/13 → 31/34**, code coverage **114/114** (58 BPU + 56 ISA), core coverage **72/72 → 707/962 = 73.49%, score 85.8847, 138/117, adjusted 85.80% (+0 бинов)**, formal/M5 не затронуты (RTL identical). Исторические: cycle-6 data/verification commit `e08ca8d` на **55-тестовом/69-прогонном** pre-C31 baseline (52-config matrix 55/55, CFG-13 25/25, CG-09 31/34, code coverage 111/111, X-sweep 61/61, imem 327/330, coverage 707/962) и синхронизация доков `7e484a4`; 53-test re-run `0d7c20a` (52-config, CG-09 31/34, codecov 109/109, X-sweep 59/59, imem 315/318, 704/962); циклы 4–5 `2a91266` (67 прогонов) и `48b93a4`; HEAD на момент тех прогонов — `20dada3` |
| **Result commits** | L2/ISA `484eee4`; coverage round1 `84a2577`; M5 `17910f6`/`4d5a0a1`; config/codecov `84a2577`/`c32c8bf`; M6 fixes `45a8d88`; formal retriage `fd739c4`; M7 report `eddb118`; CG-09 `a5a8128`; formal EXU `e733db5`; coverage round2/A-035 `0e6c52c`; formal sync `b15de4d`; M6 48-test re-run `9232b25`; I-side TB fix/A-028 `1d5d84d`; C29/CFG-14 X-sweep `914889b`; reviewer-9 fixes `2e8b8ff`; цикл 4/5 coverage closure `2a91266`; M6/C29 re-run на 53-тестовом наборе `0d7c20a`; cycle-6 re-run `e08ca8d`; `afad928` — D-02 triage docs; `6382ef0` — C31 integration data/tests (ISS IRQ + 3 IRQ tests); `8dd7e73`/`1716dfd`/`de1ee28`/`0e5f86b` — C31 re-baseline docs; `2f05e69` — full integrated package on C31-baseline validation docs (`integrated_c31.patch`, `INTEGRATED_C31.md`; RTL identical во всех) |
| **Date / Status** | 2026-12-20 / **NOT READY FOR SIGN-OFF** (D-01/OI-11, D-02/OI-13 open; **C31/OI-03 Integrated/Closed (P2)**, baseline 58 тестов/72 прогона; **B10/TP-063/F-026 Integrated/Verified (P2)** в baseline, commit `8544964`; **TP-064 Implemented/Verified (RM-01 model-mutation controls)**; **RM-02 offline (`bpsim`) dropped by user — scope note, not claimed**; TP-071/F-026 profile counters open) |
| **Prepared by** | Verification lead, SCR1 BPU |

> **Verdict: NOT READY FOR SIGN-OFF.** **C31/OI-03 (P2) интегрирован в baseline**
> (`proposals/c31.patch` применён, ISS IRQ + 3 теста `bpu_irq_soft/ext/timer`; baseline
> 55→58 тестов, 69→72 прогона; OI-03 closed; BPU-T-C31 Implemented; A-03 update — SIM/IPIC
> IRQ generation в baseline; full re-baseline выполнен: L2 58/58, ISA 56/56, dmem 348/348,
> imem 345/348, X 64/64, CFG 52/52, CG-09 31/34, codecov 114/114 (58 BPU+56 ISA), coverage
> 707/962/85.8847/138/117/85.80% (+0 бинов), core 72/72). **B10/TP-063/F-026 (P2) интегрирован/verified**
> (baseline, commit `8544964`; `proposals/B10INT.md`; baseline 58/72: L1 9/9, capture/replay PASS, core 72/72 → 707/962/85.8847/138/117/
> +0 бинов, X 64/64; `integrated_c31.patch` apply-check OK; full package 62/77 PASS: L2 62/62,
> core 77/77 → 707/962/85.8847/138/117/+0 бинов, X 69/69, replay 5/5 на combined RTL —
> `proposals/B10INT.md`);
> **TP-064 Implemented/Verified (RM-01 mutation controls; `+BP_MODEL_MUTATE`, `proposals/MUT.md`); RM-02 offline (`bpsim`) dropped by user — final (owner 2026-12-21: «bpsim не нужна»), cross-model RM-01↔RM-02 not claimed**; **TP-071/F-026 profile counters остаются open**. Обнаружены **2 подтверждённых
> дефекта RTL baseline**:
> **D-01/OI-11** (BPU/IFU early safe-class BTB steer не подавляется при входе в слово с high
> half под I-side wait states; минимальный набор BTB+BHT; `bpu_overlap_rvi` FAIL 3/6
> imem-паттернов, imem **345/348**; BPU-off CFG-02 PASS; RTL baseline не исправлялся —
> design-owner fix/decision; **проверенный proposal фикса доступен** (`scr1/bpd_docs/proposals/d01fix.patch`,
> L2 53/53, imem 318/318, core 67/67, X 59/59, formal covers 17/17; не применён; coverage
> delta −3 бина; §5.1) и **D-02/OI-13** (SMC + `fence.i` stale BTB target: direct JAL/ветвь/RVC-low
> уходят на старую цель; EXU не сравнивает BTB target — FV-016 limitation; CFG-02 PASS, CFG-01/06/15-03/15-21/15-22
> FAIL; §5.1; RTL не исправлялся — design-owner fix/decision: BTB flush на `fence.i` или target compare в EXU;
> S2, S1 если SMC — продуктовое требование; **проверенный proposal фикса A — flush/invalidate
> BTB на `fence.i` — доступен**: `scr1/bpd_docs/proposals/d02fix_rtl_only.patch`/`scr1/bpd_docs/proposals/d02fix.patch`,
> `scr1/bpd_docs/proposals/D02_FIX.md`, не применён; L2 55/55, dmem 330/330, imem 327/330 (D-01 остаётся),
> core 69/69, coverage 707/962 (138/117 без изменений), X 61/61, formal covers 17/17 (pre-C31); SMC
> diagnostics 3/3 PASS на CFG-01/02/06/15-03/15-21/15-22; UVM-модель `btb_flush` обязательна с
> SMC-тестами; `bpu_smc_rvc_p1` не интегрировать (на fix A hit=0/+0 бинов); 3 регрессии
> `bpu_smc_btb*` опционально (L2 58/core 72/X 64); FV-016 limitation corrupt/non-SMC остаётся;
> §5.1). **Combined D-01+D-02 fix A + recovery test `bpu_steer_rvc_misfetch` + special
> `bpu_overlap_rvi_imemwait0` (пакет для owner, не применён):** **56 тестов / 71 прогон**
> (61 уникальный hex), L2 **56/56**, imem **336/336**, core **71/71**, coverage **707/962
> (73.49%)**, score **85.8847**, **138 waivers / 117 remaining**, adjusted **85.80%**;
> потерянные 3 бина восстановлены (2 — легальным directed-тестом `bpu_steer_rvc_misfetch`,
> 1 — special-прогоном), новых waivers не нужно; 55-набор без recovery — 704/962/85.7401/138/120;
> 58-набор (+3 SMC) — L2 58/58, imem 348/348, core 72/72, X 64/64, coverage 704/962; §5.1,
> `scr1/bpd_docs/proposals/RECOVERY.md`. **Full integrated package on C31-baseline** (`proposals/integrated_c31.patch`, 23 файла: combined RTL/formal/model + 3 SMC-регрессии + recovery test + special/scripts; проверен end-to-end на `0e5f86b`, не применён): **62 теста / 77 прогонов / 67 уникальных hex**, 77/77 PASS, L2 **62/62**, imem **372/372**, dmem **372/372**, ISA 56/56, X **69/69** (+L1 130/0), matrix **52/52** (CFG-01/02/09/12 62/62, CFG-13 **30/30**), CG-09 13/13 (31/34), codecov **118/118** (fixed-RTL+C31 totals: BPU 95.45/95.24/92.86/50.16, IFU 94.57/93.79/90.35/74.73, EXU 91.21/88.00/82.11/76.83, scope 93.39/91.99/87.12/64.99), formal leaf/EXU/IFU PASSED, coverage **707/962/85.8847/138/117/85.80%**; опционально `-a`: **78/78**, **710/962 = 73.80%**, Score **86.0599**, CG-10 **44/136**, remaining **114**, adjusted **86.17%** (68 hex); M5 fixed-RTL без изменений (`INTEGRATED_C31.md`); pre-C31 `integrated_full.patch` 59/74 — historical (`INTEGRATED.md`). Новые тесты цикла 6 (`bpu_straddle_pair`,
> `bpu_misfetch_q4`) проходят все 6 imem-паттернов (включая три проблемных), поэтому
> affected tests = `bpu_overlap_rvi` only. Ядро функционально проверено (58/58 L2 full-trap,
> 56/56 ISA, dmem 348/348 (6×58), imem 345/348 (57/58 тестов проходят все 6; `bpu_overlap_rvi`
> 3/6 — D-01), X-sweep 64/64, 36/36 SVA без отказов; coverage 707/962 = 73.49%, 117
> remaining), но M2 (coverage/waivers), M4 (formal), M6 (code coverage/CG-09/targets) и
> M7 (CO-01) открыты; M3/M5 закрыты не полностью. Отчёт **не является sign-off**.

---

## 1. Executive summary

| Область | Фактический результат | Статус |
|---|---|---|
| L1 leaf env | `bp_smoke` 2 568 / `bp_sva_directed` 2 967 проверок, 0 mismatches; B02–B04, B07, B09, B11 PASS; B12 1M — **12 355 091** проверка, 0 mismatches, 184 с | MET |
| L2 BPU | **58/58 PASS** full-trap (`FULL_TRAPS=1`), **58/58** memory images (1 MiB); 46 рукописных + 12 random; cycle-6 `bpu_straddle_pair` (109 instr), `bpu_misfetch_q4` (217 instr); C31 `bpu_irq_soft` (279), `bpu_irq_ext` (370), `bpu_irq_timer` (245) — OI-03 integrated | MET |
| ISA (T-C26) | **56/56 PASS**, 14 592 инструкции, 68 trap-записей, 0 mismatches, 56/56 memory (31 с) | MET |
| Wait-state sweep (T-C27) | **dmem 348/348** (6×58) + **imem 345/348** full 6×58 (57/58 тестов проходят все 6 паттернов = 342/342; `bpu_overlap_rvi` 3/6 — FAIL на `55555555`, `AAAAAAAA`, `00000000`; cycle-6 `bpu_straddle_pair`/`bpu_misfetch_q4` и C31 `bpu_irq_*` проходят все 6, включая три проблемных; affected tests = `bpu_overlap_rvi` only; ранее 315/318 (6×53), 288/288 (6×48) + 24/24 (6×4)), full-trap + memory; I-side TB `imem_hready` fix; A-028 hold-ветка exercised | MET (dmem/legacy imem) · **OPEN (подтверждённый дефект baseline D-01/OI-11)** |
| Functional coverage | **707/962 = 73.49%** бинов (72 прогона: 54 обычных + 18 специальных, 63 уникальных hex), xcrg Score **85.8847**; adjusted **707/824 = 85.80%**; **138 proposed waiver (не одобрены) + 117 remaining** (CG-04 1, 06 1, 08 1, 09 19, 10 95; 3 remaining-кандидата в waiver — не proposed; D-02/SMC: `rvc×p1` — SMC-прототип не интегрирован/зависит от stale BTB, `halfword` SMC не снимает, `imem` timing invariant) | **OPEN** |
| SVA (L3) | 36/36 ID, **0 failures** в обязательных прогонах (72/72 coverage, 58/58 L2, новые тесты SVA 0); A-016 hits=1; **A-028 hold-ветка exercised** (I-side wait; `req_no_ack>0`: `bpu_safe`=473, `bpu_ras`=136/124, `IMEM_STALL=1`=14604; fails=0; свойство исправлено: next-cycle redirect/stop легален); **A-035 directed gap закрыт** (`bpu_rvclo_odd`, `unaligned=1`) | MET (cover fallback) |
| Formal (M4) | FV-001..006/013 **PROVEN unbounded** (малые конфигурации); FV-012 partial; IFU FV-007/008/009(IFU)/011/014 **bounded PASS depth 6..10**, covers **17/17** depth10, IFU mutations 2/2; **FV-010/FV-016/F-009/F-018/F-019 EXU bounded PASS** depth 4/5, covers **32/32**, mutations **7/7**; **FV-016** — bounded coherent direct-target learning + limitation witness (EXU не сравнивает corrupt target; НЕ закрыт, owner decision); FV-014 safe/rvclo/straddle classes extended (bounded); **FV-016 limitation подтверждён SMC-репро D-02 (owner decision; proposal фикса A закрывает SMC-путь, но corrupt/non-SMC target limitation остаётся)**; default sizes/4-state/unbounded/FV-016/FV-014 assumptions open | **OPEN** |
| Performance (M5) | P01–P05 Δcycles **−20.32%**, +stress **−23.98%**; IPC 0.615→0.771; MPKI 61.8; dir accuracy 77.3% vs 29.6% always-NT; 7/7 быстрее; P08 идентичен | MET (in-scope) |
| Config matrix (M6) | **52/52 конфигурации build+smoke PASS** (C31-baseline 58-тестовый набор, data commit `6382ef0`/HEAD `89154fe`+`c31.patch`, **208 с**, `failures=0`, `repeat_match=yes`); CFG-01/02/09/12 **58/58**, CFG-13 **28/28** RVC-free (30 исключены), прочие 10/10, 37 комбинаций 6/6, `micro_bad=0`; CFG-09 == CFG-01 | MET (оговорки) |
| C29 / CFG-14 (4-state X) | **64/64** core all-on 4-state X-injection run PASS (57/58 тестов, `bpu_stress` исключён; 54 plain + 10 special), 117 007 instr, 145 099 cycles, 1 437 492 X-check, L1 X-bench 130/0, X-монитор `xfail=0`; агрегаты — §4.6.1 / [`x4_xcheck.md`](x4_xcheck.md); формальный 4-state (FV-012) открыт | **PASS (sim) / OPEN (formal)** |
| CG-09 / code coverage | CG-09 **31/34** config-matrix merged (13 core-UVM конфигов, 13/13 PASS, 3m24s; 3 structural cross — proposed waivers, не одобрены; default 72-run 12/34); **114/114** L2 (58 BPU + 56 ISA, 2m12s): BPU line 95.35 / branch 95.12 / expr 92.45 / toggle **49.70**; IFU 94.57/93.79/90.35/74.71; EXU 91.21/88.00/**81.91**/**76.81**; BPU+IFU+EXU 93.36/91.96/**87.00**/**64.78**; C31 IRQ tests added RTL +23 line (IPIC +14, CSR +9), +28 branch (IPIC +17, CSR +11), +25 expr (IPIC +4, CSR +14, EXU +7), +283 toggle; 5 тестов цикла 4/5 закрыли 1 line + 1 branch point в IDU (`bpu_trap_q0`); 2 теста цикла 6 — +17 toggle overall / +11 в scope; `uncovered.txt` sha256 `22d4aa32…`; targets §5.3 не met; FSM и MC/DC не измерены | **OPEN** |
| Дефекты RTL | **2 подтверждённых дефекта baseline:** **D-01/OI-11** — BPU/IFU early safe-class BTB steer не подавляется при входе в слово с high half под I-side wait states (`bpu_overlap_rvi` FAIL 3/6 imem; imem **345/348**; BPU-off CFG-02 PASS; проверенный proposal фикса не применён; §5.1); **D-02/OI-13** — SMC + `fence.i` stale BTB target (direct JAL/cond/RVC-low; EXU не сравнивает BTB target; CFG-02 PASS, CFG-01/06/15-03/15-21/15-22 FAIL; §5.1); RTL baseline не исправлялся — design-owner fix/decision (BTB flush на `fence.i` или EXU target compare) | **OPEN (S2; D-02 — S1 если SMC product requirement)** |

**Что не закрыто и почему.** (1) **M2:** 138 proposed waiver не одобрены (нужен approval lead +
design owner, §5.5/§12.3), **117** достижимых бинов не закрыты (default 72-прогон; в
цикле 6 закрыто 3 бина: CG-04 `rvi×p0×rviun_straddle` hit=2 и `rvc×p0×rviun_straddle`
hit=1 — `bpu_straddle_pair`; CG-06 `steer_misfetch×q4` hit=16 — `bpu_misfetch_q4`;
3 structural CG-09 cross + 2 CG-06 q0 head-redirect + 3 CG-04 model-audit W1/W2 + 1 valid
`rvi×p0×rvclo_low` остаются в proposed waivers; 3 remaining-бина — `rvc×p1×rviun_straddle`,
`steer_misfetch×halfword` (SMC не снимает барьер: stored/head BHT index совпадают;
`bpu_smc_misfetch_half` PASS, но `bp_steer_hit=0`), `imem×yes` (timing invariant) — кандидаты
в waiver/решение владельца, **не proposed waivers**; `rvc×p1×rviun_straddle` — SMC-прототип
`bpu_smc_rvc_p1` (не интегрирован; зависит от stale BTB D-02) даёт на baseline hit=2, selective 709/962/137/116; на проверенном fix A — hit=0/+0 бинов;
config-matrix
CG-09 merged 31/34); M2-цель ≥95% по CG-01..07/09/11..13 не достигнута только по CG-09
default-run (CG-01/05/07/11/13 — 100% при waivers; CG-12 — 13/13=100% без waivers;
CG-02 100% (77/77), CG-03 100% (122/122), **CG-04 98.5% (66/67, score 94.35)**, **CG-06
99.0% (96/97, score 89.32)**; CG-08 97.3% вне M2; CG-09 38.7% default-run / 91.2%
config-matrix merged (31/34; 31/31 = 100% при 3 structural proposed waivers, не одобрены)).
(2) **M4:** FV-010/FV-016/EXU-side FV-009/F-018/F-019 — **bounded PASS** (depth 4/5, covers
32/32, mutations 7/7; k-induction не индуктивен — не unbounded); IFU FV-007/008/009(IFU)/011/014
— bounded depth 6..10, covers **17/17**, IFU mutations 2/2; **FV-014** расширено (SAFE/RVCLO/
STRADDLE commit, EXU-priority) — bounded PASS. **FV-016 не закрыт:** доказано когерентное
обучение direct-target (`btb_upd_target == jb_new_pc == (PC+imm)&~1`), но EXU не сравнивает
BTB target при corrupt/mismatch — design limitation/owner decision BPU-A-025/F-016. Остаются:
default BHT 1024/BTB 256/IBTB 64 не доказаны (таймауты z3); IFU/EXU только bounded; FV-014
unbounded/GSHARE; 4-state X; FV-009 composition EXU↔IFU; утверждение assumptions
A-env-1..7/A-exu-1..5 и unbounded/обоснование bound. (3) **M6:** выполнены и синхронизированы
C31-baseline прогоны на текущем **58-тестовом** наборе (data commit `6382ef0`; docs `8dd7e73`/`1716dfd`):
config matrix 52/52 конфигурации (CFG-01/02/09/12 58/58, CFG-13 28/28, 30 исключены,
10/10, 6/6, `micro_bad=0`, `failures=0`, 208 с), CG-09 13/13 PASS, merged 31/34
(3 structural proposed waivers, не одобрены; default-run 12/34), codecov 114/114 (58 BPU +
56 ISA; 1 line + 1 branch point в IDU; цикл 6 — только toggle +17/+11) — но code-coverage
targets §5.3 **не met** (toggle BPU 49.70%, IFU 74.71%, EXU 76.81%, scope 64.78%;
FSM не измерен — Verilator internal error; MC/DC не измерен), waiver/exclusion-файл не
утверждён; CFG-14/C29 выполнен в 4-state xsim (`run_x4.sh`, **64/64**, 57/58 тестов,
`bpu_stress` исключён, 1 437 492 X-check, xfail=0) — формальный 4-state остаётся открыт;
CFG-15 — 6 directed на комбинацию; P09 full deferred; CFG-12 queue 2 — waiver не одобрен.
**M6 остаётся PARTIAL** (targets/FSM/MC-DC/waivers).
(4) **M3:** C29/CFG-14/TP-057 закрыты на уровне 4-state симуляции (`run_x4.sh`; 1 437 492
X-проверок, xfail=0), I-side wait-state и A-028 закрыты для 57/58 тестов (TB `imem_hready`
fix; L2 dmem **348/348** + **imem 345/348 full 6×58**; новые тесты проходят все 6;
`req_no_ack>0`), A-035 directed gap снят; **подтверждённый дефект baseline D-01/OI-11:**
`bpu_overlap_rvi` падает на 3 из 6 imem-паттернов (`55555555`, `AAAAAAAA`, `00000000`) —
safe-class BTB steer не подавляется при входе в слово с high half (`entered_high=1`),
следующий fetch уходит на цель low-half ветви вместо слова `0x2004`, high-half RVI
собирается из чужого слова (§4.3, §4.6.4, §5.1); новые `bpu_straddle_pair`/`bpu_misfetch_q4`
проходят все 6, affected tests = `bpu_overlap_rvi` only; не waiver, RTL baseline не
исправлялся — design-owner fix/decision; **C31/OI-03 интегрирован в baseline (P2; 58 тестов/72 прогона; OI-03 closed)**; **B10/TP-063/F-026 trace/replay интегрирован/verified** (commit `8544964`; baseline: L1 9/9, core 72/72 → 707/962/85.8847/138/117/+0 бинов, X 64/64; full package 62/77 PASS (L2 62/62, core 77/77 → 707/962/85.8847/138/117/+0 бинов, X 69/69, replay 5/5 на combined RTL) — `proposals/B10INT.md`), **TP-064 Implemented/Verified (RM-01 mutation controls; `+BP_MODEL_MUTATE`, `proposals/MUT.md`), RM-02 offline (`bpsim`) dropped by user — scope note, cross-model not claimed, TP-071/F-026 profile counters остаются open**; формальный 4-state (FV-012) и RAS flush — A-05/OI-09.
(5) **M5:** claims `bpd_docs/` (Embench −5.38/−6.32%, 87.9%, BHT4096 −2.9%, CoreMark/кремний)
**не воспроизводились и не подтверждены**; P06/P07 out/deferred; P09 full deferred; CG-10
41/136 в default 72-прогоне (`-a` stress → 44/136; off-union 59/136 = `-a` 73 on + 8 off,
off-only 25/136, default 72 on + 8 off = 57/136; 24 бина CoreMark/Embench out-of-scope,
51 per-workload cross — другой CFG/P09).
(6) **M7:** CO-01/plan Rev. 1.1/RU copy approved by owner 2026-12-21; отчёт/checklist подготовлены и закоммичены
(`eddb118`, синхронизация `b15de4d`); независимый reviewer-7 подтвердил технические
результаты, его замечания по stale-докам/гейту обработаны; финальный clean-tree
regression на release commit и ревью/sign-off владельцем не выполнялись.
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

**Out of scope:** синтез/STA/area/power; кремний/плата; CoreMark и Embench (A-10/OI-01);
прерывания **C31/OI-03 интегрирован в baseline (P2, closed)** — SIM soft/ext IRQ + timer mtimecmp pending + IPIC line0 в ISS/TB и 3 теста `bpu_irq_soft/ext/timer` (baseline 58 тестов/72 прогона; IPIC/timing caveat — §5.1); `SCR1_NO_DEC_STAGE`/F18 (A-02/OI-02, CFG-16); gshare (A-09);
полная формальная проверка RV32IMC; P06/P07; полный P09. **B10 trace replay — интегрирован/verified**
(P2; baseline commit `8544964`, baseline 58/72: L1 9/9, core 72/72, X 64/64, +0 бинов;
TP-063 implemented; **TP-064 implemented/verified (RM-01 mutation controls)**, **RM-02 offline
(`bpsim`) dropped by user — out of scope / not claimed**, **TP-071/F-026 optional profile
counters остаются open**).

### 2.2 Baseline and hygiene

- `git diff 8b25359 -- scr1/src` пуст на всех прогонах и в текущем рабочем дереве (HEAD
  `6382ef0` (55 baseline + 3 IRQ-теста; docs `8dd7e73`/`1716dfd`)); RTL не изменялся.
  Build-local копии RTL — только BPU-off baseline (`src_off`, 7 enable-макросов, diff сохранён)
  и config matrix (патч только `scr1_arch_description.svh`); репозиторный RTL не тронут.
  В цикле 6 новые тесты — 4 отдельных файла (`bpu_straddle_pair.S/.ld`,
  `bpu_misfetch_q4.S/.ld`); старые тесты/модель/RTL не переписывались.
- Существующие тесты/скрипты/доки не переписывались; новые артефакты — отдельные файлы. Автор
  один, соавторов нет.
- На момент финальной синхронизации рабочее дерево чистое; отчёт/checklist закоммичены
  (`eddb118`, `b15de4d`, `d7f4411`; финальная правка — следующим коммитом). RTL/тесты/
  скрипты не затронуты; release commit и clean-tree прогон — условие (f) §7.4.
- Результаты собраны на разных коммитах при неизменном RTL; привязка — `verification_commit.txt`,
  `cfg_manifest.txt`, логи. Однокоммитный регресс на release tree ещё не выполнялся.

### 2.3 Reference models and checkers

| ID | Модель / checker | Назначение и независимость |
|---|---|---|
| RM-01 | SV predictor reference model (`bp_ref_pkg.sv`) | L1: per-cycle outputs/state + end-of-test table compare; core harness: BHT/BTB/IBTB/RAS, head, steer/redirect; написана по плану/спецификации, не по RTL; события обучения/RAS выводятся независимо |
| RM-02 | Offline trace model (`bpsim`-класс) | **DROPPED by user scope decision (binding correction): not implemented / out of scope in this release**; accuracy/MPKI and RM-01↔RM-02 cross-check **not performed / not applicable**; accuracy claims are not validated by an offline model (grounded instead in independent ISS/RVFI, BPU-off baseline and M5 measurements — `performance.md`, `isa_tests.md`) |
| RM-03 | Независимая ISA-модель (ISS, `rv32_iss.c`, DPI + standalone) | L2: retire stream (pc, pc_next, rd, wdata, trap) + memory; full-trap CSR/trap extension; negative controls компарaтора — 12/12 (§4.3) |
| RM-04 | BPU-off baseline (build-local, 7 макросов) | Δcycles/MPKI; RVFI on/off байт-идентичны и равны ISS, memory идентичен |
| RM-05 | Formal leaf models (`fv_bht/btb/ibtb/ras.sv`) | FPV-эквивалентность/инварианты; написаны заново; 39/39 covers, 4/4 мутации; 2-state |
| — | SVA (`bp_assertions.sv`, `bp_core_assertions.sv`) | intent-проверки (протокол/приоритеты/инварианты), не дублируют RM; 36 ID |

**Валидация моделей (BPU-RISK-01/TP-064):** **TP-064 Implemented/Verified** — RM-01/scoreboard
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

#### 4.2.1 Merged functional coverage (72 прогона)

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

#### 4.2.2 SVA (BPU-A-001..036) — PARTIAL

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

### 4.3 M3 — core-level functional verification (PARTIAL)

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
формальный 4-state X (FV-012), RAS flush — принятое
ограничение A-05/OI-09 (`ras_flush=0`, wrong-path push/pop не откатываются; архитектурная
корректность подтверждена, качество возвратов характеризуется; flush/restore — future
release).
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

### 4.5 M5 — performance, in-scope (MET)

Подробно — [`performance.md`](performance.md); артефакты — `scr1/build/perf/perf_runs.csv`,
`perf_summary.md`, `build_info.txt`, `src_off.patch`.

| Workload | Instret | Cycles off | Cycles on | Δcycles | IPC off→on | MPKI on | Dir acc on | always-NT |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| P01 loops | 28 227 | 44 250 | 30 374 | **−31.36%** | 0.638→0.929 | 37.0 | 88.5% | 11.5% |
| P02 pattern | 18 895 | 32 480 | 23 536 | **−27.54%** | 0.582→0.803 | 115.4 | 73.4% | 17.3% |
| P03 callret | 25 210 | 44 764 | 36 915 | **−17.53%** | 0.563→0.683 | 48.5 | 55.1% | 45.1% |
| P04 sort | 41 904 | 73 889 | 59 508 | **−19.46%** | 0.567→0.704 | 40.0 | 82.7% | 28.0% |
| P05 lfsr | 42 876 | 61 152 | 52 091 | **−14.82%** | 0.701→0.824 | 68.3 | 71.4% | 52.5% |
| P05 mix | 19 541 | 30 842 | 26 560 | **−13.88%** | 0.634→0.736 | 95.2 | 72.8% | 33.4% |
| stress | 302 577 | 482 604 | 356 361 | **−26.16%** | 0.627→0.849 | 62.0 | 77.9% | 26.5% |
| **P01–P05 агрегат** | 176 653 | 287 377 | 228 984 | **−20.32%** | 0.615→0.771 | 61.8 | 77.3% | 29.6% |
| **P01–P05 + stress** | 479 230 | 769 981 | 585 345 | **−23.98%** | 0.622→0.819 | 61.9 | 77.7% | 27.5% |

- **P08 (BPU-off):** build-local копия (`src_off.patch`, 7 макросов); RVFI on/off байт-идентичны
  и равны ISS, 1 MiB memory идентичен, self-check PASS; repo RTL не тронут.
- **Gate §8.5:** все 7 workload'ов быстрее (−13.88…−31.36%), регрессий > +0.5% нет, агрегат
  положительный, два прогона идентичны, self-check/ISS/memory PASS.
- **CG-10:** 7/136 на прогон; merged **41/136** в default 72-прогоне (`cp_workload` 7/10 — isa+6 бенчмарков без stress, `cp_mpki` 6/6, `cp_delta` 3/5, `cp_ipc` 4/5, `x_delta` 9/50, `x_mpki` 12/60), `-a` → 44/136 (8/10, 10/50, 13/60); новые 2 теста цикла 6 — plain-прогоны с `workload=isa`, CG-10 бинов не добавляют (41/136 без изменений); off-baseline: off-only 25/136, union с default 72 on + 8 off = 57/136, union с `-a` 73 on + 8 off = **59/136** (S3 integrated, 71 covdbs, базовая линия циклов 4–5; на C31-baseline не перезапускался); 24 бина CoreMark/Embench out-of-scope, 2 structural, 51 per-workload cross — другой CFG/P09.
- **P06** out of scope; **P07** deferred; **P09** частично (M6 micro sweep CFG-01/02/09/10/11/12;
  CFG-09 == CFG-01; полный P09 deferred). M5-прогон `17910f6`/`4d5a0a1`; чистый повтор
  `run_perf.sh -n loops` на `c32c8bf` и сборка с нуля в `/tmp/perf_scratch` совпали.
- **Claims `bpd_docs/` — не подтверждены:** Embench predictor-only −5.38% (q2) / −6.32% (q4) —
  **не воспроизводилось** (Embench вне скоупа; наши −13.88…−31.36% на другом наборе);
  MPKI/branch density Embench — **не проверялось**; direction accuracy 87.9% на 5.03M веток —
  **не воспроизводилось** (offline `bpsim` dropped by user scope decision — no offline model in
  this release; accuracy claims are not validated via bpsim; our independent ISS/RVFI/BPU-off/M5
  measurements give DUT-proxy 77.3% vs 29.6% always-NT — different workload/metric); BHT 128/BTB 64/RAS 4/gshare off — CFG-09 == CFG-01
  на microbenchmark (частично); BHT4096 −2.9% — **не воспроизводилось**; CoreMark/кремний, gshare —
  **не проверялись / вне скоупа**.

### 4.6 M6 — configuration matrix, CG-09 and code coverage (PARTIAL)

#### 4.6.1 Configuration matrix (52/52) и C29/CFG-14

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

#### 4.6.2 CG-09 (`cg_config`)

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

#### 4.6.3 Code coverage (Verilator 5.055, 114/114 L2)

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

#### 4.6.4 Дополнительно: imem wait-state sweep 6×58 (новый результат)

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

Отчёт и [`verification_checklist.md`](verification_checklist.md) подготовлены. CO-01 owner
sign-off **approved by owner 2026-12-21** (plan Rev. 1.1 + CO-01 + RU copy); A-02/F18 recorded; OI-03 closed/integrated (C31; owner 2026-12-21 requires C31 follow-up work);
OI-09 future; exit criteria §7.2 не выполнены; **sign-off не рекомендуется** до §7.4.

---

## 5. Defects, findings, waivers, limitations

### 5.1 Подтверждённые дефекты RTL

**Подтверждены 2 дефекта RTL baseline `bpd@8b25359`: D-01/OI-11 и D-02/OI-13 (S2, OPEN;
RTL не исправлялся в верификационной ветке).** Остальные исследованные аномалии закрыты как
артефакты окружения/инструментов, out-of-contract входы или исключённые конфигурации.

#### D-01/OI-11 — BPU/IFU early safe-class BTB steer at high-half word entry under I-side wait states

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


#### D-01/OI-11 — проверенный proposal RTL-фикса (не применён; design-owner decision)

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
  фиксацией ограничения. До решения D-01 остаётся **S2 OPEN**, imem 345/348 (baseline) и
  sign-off невозможен.

#### D-02/OI-13 — stale BTB target after SMC + `fence.i` (SMC-модификация кода)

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

#### D-02/OI-13 — проверенный proposal фикса A (flush/invalidate BTB на `fence.i`; не применён)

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
  сбрасываются (I-BTB target проверяется в EXU, RAS не входит в D-02). SMC без `fence.i` —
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
  решение/waiver владельца по SMC scope; до решения D-02 остаётся **S2 OPEN**, baseline RTL
  не изменён.

#### Combined validation D-01 + D-02 fix A (не применено; пакет для design owner)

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
#### C31/OI-03 (P2) — interrupts: INTEGRATED в baseline (58 тестов / 72 прогона)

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

#### B10/TP-063/F-026 — trace capture + L1 replay (Integrated/Verified)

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
(`bpsim`) dropped by user — scope note; TP-071/F-026 profile counters остаются open**; D-01/OI-11 и D-02/OI-13 OPEN (full package не применён — owner decision); C31/OI-03
закрыт. `B10.md`, `proposals/B10INT.md`.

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

- **138 proposed waiver** (130 цикла 1 — включая 1 валидный `x_rvc_pc1_class`, прежнее 5-бин обоснование отозвано; 3 structural CG-09 cross `bpred=0 × dynamic/btb/ras=1`; 2 CG-06 q0 head-redirect; 3 CG-04 model-audit W1/W2) —
  **не одобрены**; полный список с обоснованиями —
  [`bp_coverage.md`](../tb/uvm/bp/docs/tb/bp_coverage.md); approval — lead + design owner; в
  xcrg бины остаются uncovered.
- **117 remaining** (default 72-прогон) — не закрыты; распределение по CG — §4.2.1 (CG-04 1,
  06 1, 08 1, 09 19, 10 95); для CG-09 config-matrix merged закрывает все 11 достижимых
  off/cross бинов (31/34; 0 reachable remaining; 3 structural — proposed waivers); что нужно —
  там же и в покрытии. Цикл 6 закрыл 3 бина (CG-04 `rvi×p0×rviun_straddle` hit=2,
  `rvc×p0×rviun_straddle` hit=1; CG-06 `steer_misfetch×q4` hit=16); **3 remaining-бина —
  кандидаты в waiver/решение владельца, НЕ proposed waivers**:
  CG-04 `rvc×p1×rviun_straddle` (hit=0; SMC-прототип `bpu_smc_rvc_p1` даёт hit=2, не
  интегрирован — зависит от stale BTB D-02), CG-06 `steer_misfetch×halfword` (hit=0; SMC не
  снимает — stored/head BHT index совпадают), CG-08 `imem×yes` (hit=0; timing invariant).
- **Code coverage:** versioned waiver/exclusion-файла нет; кандидаты (RAS pop+push в IFU, IFU
  469/553, bpred constant-param expr, toggle storage/tied/config nets) перечислены в
  [`code_coverage.md`](code_coverage.md) §5–6, но **не утверждены**.
- **CFG-12** performance limitation — waiver candidate, не одобрен.
- **A-05/OI-09** (RAS flush) — принятое ограничение, зафиксировано планом; RTL не меняется.
- **F18/A-02/OI-02** — записано, конфигурация исключена.

### 5.4 Known limitations и открытые пункты

| Область | Ограничение / открытый пункт | Влияние |
|---|---|---|
| RAS | Нет flush/restore на EXU redirect (`ras_flush=0`), wrong-path push/pop не откатываются (A-05/OI-09) | Архитектурная корректность подтверждена; качество возвратов не восстанавливается; future release |
| 4-state X | C29/CFG-14 закрыты на уровне 4-state симуляции (`run_x4.sh`: X-injection + X-монитор, **64/64**, 57/58 тестов, 117 007 instr, 145 099 cycles, 1 437 492 X-check, xfail=0; L1 130/0); формальный 4-state (FV-012) открыт | X-устойчивость не доказана формально; X на гейтированных внутренних полях benign продемонстрирован и посчитан |
| Formal | FV-010/FV-016/F-009/F-018/F-019 EXU bounded PASS (covers 32/32, mut 7/7; не unbounded); IFU FV-007/008/009/011/014 bounded d6..10 (covers 17/17, mut 2/2; FV-014 расширено); default sizes не доказаны; FV-016 coherent learning + limitation (не закрыт, owner decision); FV-014 unbounded/GSHARE; FV-009 composition; 4-state; A-env-1..7/A-exu-1..5 не утверждены | Уверенность в training/EXU/steer-классах повышена (bounded), но параметрическая/неограниченная корректность, 4-state и FV-016 limitation остаются ограничены |
| Functional / code coverage | 707/962 (73.49%), adjusted 85.80%; 138 proposed, 117 remaining; CG-09 config-matrix merged 31/34 (3 structural proposed waivers, default-run 12/34); CG-10 41/136 (`-a` 44/136; off-union 59/136 = `-a` 73 on + 8 off, off-only 25/136, default 72 on + 8 off = 57/136); codecov 114/114 (58 BPU + 56 ISA), toggle BPU 49.70%, IFU 74.71%, EXU 76.81%, scope 64.78%; FSM/MC-DC не измерены; exclusions не утверждены | Полнота сценариев и структурная полнота не подтверждены; M2/M6 не закрыты |
| I-side wait-state / A-028 / A-035 | TB `imem_hready` fix (`1d5d84d`); L2 dmem **348/348** (6×58) + **imem 345/348 full 6×58** (57/58 тестов × 6 = 342/342; `bpu_overlap_rvi` FAIL 3/6: `55555555`, `AAAAAAAA`, `00000000` — **D-01/OI-11**, baseline RTL, §5.1; новые тесты проходят все 6, affected only `bpu_overlap_rvi`); core `+IMEM_STALL` PASS, A-028 `req_no_ack>0` (`bpu_safe` 473, `bpu_ras` 136/124, burst 14604), fails=0; **A-028 hold-ветка exercised**; **A-035 directed gap закрыт** (`bpu_rvclo_odd`, `A035[unaligned]=1`) | **Открыто:** D-01/OI-11 (S2, подтверждённый дефект baseline RTL; design-owner fix/decision; не waiver); остальное закрыто (TB-фикс, default FFFFFFFF бит-эквивалентен); formal 4-state open |
| Trace replay / models / interrupts | **B10/TP-063/F-026 — Integrated/Verified (P2)** в commit `8544964`: core `+BP_TRACE` + L1 `bp_trace_replay`, replay PASS на 6 трассах, negative controls FAIL rc=1; интеграционная валидация на baseline 58/72: L1 9/9, core 72/72 → 707/962/85.8847/138/117/+0 бинов, X 64/64; full package `integrated_c31.patch` apply-check OK + 62/77 — `proposals/B10INT.md`; **TP-064 Implemented/Verified — RM-01 mutation controls 9/9 kinds caught** (`+BP_MODEL_MUTATE`; `proposals/MUT.md`); **RM-02 offline (`bpsim`) dropped by user — scope note, not claimed**; **TP-071/F-026 profile counters open**; **C31/OI-03 интегрирован (P2 closed)** — SIM soft/ext IRQ + timer mtimecmp pending + IPIC line0 в ISS/TB и 3 теста; baseline-окружение генерирует прерывания через SIM/timer MMIO; IPIC line0 и store→IRQ timing caveat (§5.1) | trace/replay подтверждает RM-01/leaf-блоки (TP-063); TP-064 закрыт мутационной чувствительностью RM-01/scoreboard; RM-02 dropped (scope), profile counters остаются; IRQ-редирект проверен для soft/ext/timer (P2 closed) |
| Performance | Claims `bpd_docs/` не воспроизводились; P06/P07 out/deferred; P09 full deferred; CFG-12 queue2 (waiver pending); `bpu_stress` не влезает в core UVM 500 µs | Числа M5 — только in-scope micro/synthetic |
| Config / L2 / scope | CFG-14 выполнен (4-state all-on, **64/64**, X-монитор; 57/58 тестов, `bpu_stress` исключён); CFG-15 6 directed; CG-09 config-matrix merged 31/34 (3 structural proposed waivers; default-run 12/34); F18 excluded; L2 `FULL_TRAPS=0` — legacy envelope; UVM core scoreboard — legacy DPI-ISS; gshare (A-09), CoreMark/Embench (A-10), silicon/FPGA — вне объёма | Формальный 4-state; нет полного 55/ISA на всех комбинациях/размерах; L2 full-trap — эталон |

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
| F-007/008/009/010 BTB structure/hit/steer/training | B05, B07; C09; `bpu_btb_alias`; harness; A-034..036 | 01/04/07 | A-009/010/011/012/013/014/024; FV-003/004/005/007/014 | V* (CG-04 rem; FV bounded) |
| F-011/012 head prediction / steer commit-misfetch | B02/B05/B08/B13; C01; `bpu_misfetch` (A-016 hits=1); `bpu_rvc_loop` | 02/04/13 | A-015/016/033; FV-007/010 | V* (CG-02/04 rem; FV-010 bounded) |
| F-013/014/015 RAS structure/nesting/wrong-path | B04, B08, B11; C06/C10/C12; `bpu_callret_kinds`; rand | 05/06 | A-019/020; FV-006 | V* (A-05/OI-09; CG-05 rem) |
| F-016/017/018 EXU resolve/mispredict/priority/recovery | B08/B11/B13; C07/C11/C12/C14–25; harness | 03/06/13 | A-017/018/025/027/032; FV-008/010/016 | V* (FV-016 bounded coherent + limitation/owner decision; CG-06 rem) |
| F-019 traps/exceptions | C26 56/56; C30; `bpu_trap*`, `bpu_fencei`; C31 integrated `bpu_irq_soft/ext/timer` (OI-03 closed) | 12 | A-026 | V* (CG-12 rem; C31 IRQ integrated/closed P2) |
| F-020/028/029 RVC/alignment; RVIUN; RVCLO | B06/B14/B15; C02–C05/C10; `bpu_straddle`/`rvclo`/`entered_high`/`rvclo_odd`; C02–C05/C10 | 01/02/04/08 | A-034/035/036; FV-003/014 | V* (A-035 закрыт; CG-04/08 rem; FV bounded) |
| F-021 IFU integration | B06/B08; C05; C27 dmem 348/348 + imem 345/348 (`bpu_overlap_rvi` 3/6; новые тесты проходят все 6); `run_x4.sh` | 08 | A-013/014/021/022; FV-011 | V* (CG-08 rem 1; FV bounded; **D-01/OI-11** baseline RTL OPEN — imem 345/348; §5.1) |
| F-022 reset/init | B01/B09; C32; `bpu_reset_*`; `+LATE_RESET_AT_END`; `run_x4.sh`; CG-11 | 11 | A-001..004; FV-012 | V (C29/CFG-14 sim closed; CG-11 0 rem при 5 waivers; FV 4-state partial) |
| F-023 config/params | 52/52 configs (58-test set); 37 combos; CFG-13 28/28; RAS8; CG-09 13 configs; CFG-14 4-state 64/64 | 09 | — (matrix) | P (CG-09 31/34 matrix, 3 structural proposed; CFG-14 sim executed; F18 excl.) |
| F-024/026 non-interference / observability | L2 58/58 + 56/56 + memory; M5 on/off identical; **B10 trace/replay Integrated/Verified** (baseline commit `8544964`; baseline 58/72): trace capture + L1 replay PASS на 6 трассах, negative controls FAIL; core 72/72/707-962/+0 бинов, X 64/64; A-030 TB counters; **TP-071 profile counters (P3) open** | — / 10 | A-026/030 | V / P (TP-063 implemented; TP-071 profile counters open) |
| F-025 performance | P01–P05/P08/stress; CFG-09/10/11/12 sweep | 10 | A-030 | V* in-scope (P06/P07 out; P09 partial; claims unconfirmed) |
| F-027 IBTB | B13 (leaf + `bpu_ibtb`/`bpu_indirect`); C07/C12 | 02/05/13 | A-031/032/033; FV-013 | V |

### 6.2 L1/L2 tests B01–B16

| ID | Уровень / реализация | Результат |
|---|---|---|
| B01–B04, B07, B09 | L1 (`bp_smoke`, `bp_loop/pattern/callret/alias/reset_directed`) | PASS, 0 mismatches, SVA 0; B01 2 568, B02–B04/B07/B09 — [`bp_tests.md`](../tb/uvm/bp/docs/tb/bp_tests.md) |
| B05, B06, B08, B13–B16 | core harness (CO-01) over `bpu_safe`, `bpu_btb_alias`, `bpu_entered_high`, `bpu_straddle`, `bpu_rvclo`, `bpu_midword`, `bpu_rvc_loop`, `bpu_alias_loop`, `bpu_misfetch`, `bpu_ibtb`, `bpu_indirect`, `bpu_rand*`, `bpu_rvclo_odd`, `bpu_misfetch_rvi`, `bpu_alias_mix`, `bpu_straddle_pair`, `bpu_misfetch_q4`; B13 также leaf IBTB | PASS (L2 58/58; core UVM 72/72, 0 mismatches); [`verification_plan.md`](verification_plan.md) §4.3 |
| B10 `bp_trace_replay` | L1 replay (P2) | **Integrated/Verified (baseline commit `8544964`; validation worktree `/home/toast/pvo_b10int` at `53720a1` historical; `B10.md`, `proposals/B10INT.md`):** core `+BP_TRACE` capture leaf-портов + L1 `bp_trace_replay` (outputs vs core, DUT vs RM-01 scoreboard, tables vs core; negative controls FAIL rc=1); full all-on CFG-01; L1 9/9, core 72/72 → 707/962/85.8847/138/117/+0 бинов, X 64/64; full package 62/77; TP-064 implemented/verified (RM-01 mutation controls; `proposals/MUT.md`); RM-02 offline (`bpsim`) dropped by user — scope note; TP-071 profile counters — open |
| B11 `bp_random_test` | L1 | PASS: SEED=1..4 × 1000 циклов |
| B12 `bp_stress_test` | L1 | PASS: 20k — 249 507 проверок; **1M — 12 355 091 проверка, 184 с** |

### 6.3 C01–C32, P01–P09, CFG-01..16

| ID / группа | Статус | Результат / evidence |
|---|---|---|
| C01–C13 (10 базовых, stress, indirect, print) | Verified | 58/58 L2 full-trap + memory; stress — L2 PASS, core UVM таймаут (нужен `TEST_TIMEOUT_NS`); [`test_conditions.md`](../tb/uvm/bp/docs/test_conditions.md) |
| C14–C25 `bpu_rand1..12` | Verified | 12/12 в 58/58 L2 + core UVM; ISS lock-step |
| extra `bpu_alias_loop`, `bpu_misfetch`, `bpu_trap` + 13 coverage-directed | Verified | 16/16 L2 full-trap + core UVM; A-016 hits=1; [`test_conditions.md`](../tb/uvm/bp/docs/test_conditions.md) |
| C26 ISA (56) | **PASS** | 56/56; 14 592 инструкции; 68 trap; 56/56 memory; [`isa_tests.md`](isa_tests.md) |
| C27 wait-state sweep | **PASS (dmem) / OPEN (D-01/OI-11)** | dmem **348/348** (6×58) + **imem 345/348** full 6×58 (57/58 тестов × 6 = 342/342; `bpu_overlap_rvi` 3/6 FAIL: `55555555`, `AAAAAAAA`, `00000000` — **D-01/OI-11**, baseline RTL, §5.1; новые `bpu_straddle_pair`/`bpu_misfetch_q4` проходят все 6; affected tests = `bpu_overlap_rvi` only); ранее 315/318 (6×53), 288/288 (6×48) + 24/24 (6×4); I-side TB fix; A-028 exercised |
| C28 core UVM | PASS | 72/72 coverage-прогон (63 уникальных hex; 54 обычных + 18 специальных), 0 mismatches; 707/962, score 85.8847; [`bp_coverage.md`](../tb/uvm/bp/docs/tb/bp_coverage.md) |
| C29 4-state X run | **PASS (sim)** | `run_x4.sh` (build `89154fe`/data commit `6382ef0`): L1 X-bench 130/0; core all-on **64/64** (57/58 тестов; 54 plain + 10 special), 117 007 instr, 145 099 cycles, **1 437 492 X-check**, xfail=0; формальный 4-state — OPEN; исторически 59/59 (`20dada3`) |
| C30 trap/exception directed | PASS | `bpu_trap`, `bpu_trap_*`, `bpu_fencei`, 56 ISA; 0 mismatches |
| C31 interrupts | **Integrated / Closed (OI-03, P2; `proposals/c31.patch` применён; baseline 58 тестов/72 прогона)** | ISS IRQ model + 3 теста `bpu_irq_soft/ext/timer`: L2 58/58, ISA 56/56, imem 345/348, dmem 348/348, core 72/72, 707/962 (+0 бинов), X 64/64, CFG-13 28/28, codecov 114/114; IPIC line0/timing caveat; §5.1 |
| C32 mid-run reset | PASS | hooks `MID_RESET` + `LATE_RESET_AT_END`; `bpu_reset_trained/steered/early/midclean`, `bpu_late_trained/steered`; CG-11 `late` 4/5 закрыты, `late×clean` — proposed waiver |
| P01–P05 / P06 / P07 | **PASS / OUT / DEFERRED** | −13.88…−31.36%; агрегат −20.32%; P06 out (A-10/OI-01), P07 не запускался; [`performance.md`](performance.md) |
| P08 / P09 | **PASS / PARTIAL** | P08 build-local 7 макросов, RVFI/memory/ISS идентичны; P09 — M6 micro sweep, полный deferred |
| CFG-01, 02, 09, 12 | **PASS** | **58/58** + 7 micro каждый (58-набор, C31-baseline data commit `6382ef0`); [`config_matrix.md`](config_matrix.md) |
| CFG-03..08, 10, 11, RAS8, Q2OFF | **PASS** | 10/10 каждый; CFG-10/11 — micro sweep; RAS 2/4/8; triage baseline |
| CFG-13 / CFG-15 / CFG-14 / CFG-16 | **PASS / PASS / PASS(4-state sim) / EXCLUDED** | CFG-13 **28/28** RVC-free (694 цикла, stream = CFG-01 на rv32im; 30 исключены: 25 `c.*` + 3 `.word 0xE009`-only + `bpu_overlap_rvi` + `bpu_straddle_pair`); CFG-15 37×6/6 directed; CFG-14 4-state all-on **64/64** + X-монитор (`run_x4.sh`; 57/58 тестов, `bpu_stress` исключён; formal 4-state open); CFG-16 F18 не собирался |

### 6.4 CG, SVA, FV → evidence

- **CG-01..13:** покрытие/adjusted/remaining — таблица §4.2.1. Статусы: CG-01/05/07/11/13 — 100% только при waivers (5/8/6/5/3); **CG-12 — 13/13 = 100% без waivers**; **CG-02 100% (77/77, 15 waivers)**, **CG-03 100% (122/122, 59)**, **CG-04 98.5% (66/67, 7)**, **CG-06 99.0% (96/97, 25)**, CG-08 97.3% (2, вне M2) — ≥95% при waivers; CG-10 30.1% (`-a` 44/136; off-union 59/136 = `-a` 73 on + 8 off, off-only 25/136, default 72 on + 8 off = 57/136) — M5 partial; CG-09 default-run 38.7%, M6 config-matrix merged 31/34 (91.2%, 31/31 при 3 structural proposed waivers); default-run 12/34. Первичные тесты и обоснования — [`bp_coverage.md`](../tb/uvm/bp/docs/tb/bp_coverage.md).
- **SVA BPU-A-001..036:** 36/36 ID, 0 failures; L1 A-001..011/019/031/032 (`bp_assertions.sv`), core A-012..018/020..030/032..036 (`bp_core_assertions.sv`); A-016 hits=1; A-028 hold-ветка exercised (`req_no_ack>0`, fails=0; свойство исправлено: next-cycle redirect/stop легален); A-035 directed gap закрыт (`bpu_rvclo_odd`, `unaligned=1`); L1 `bp_smoke` PASS; cover fallback; мутации — [`assertions.md`](../tb/uvm/bp/docs/assertions.md).
- **FV-001..016:** FV-001/002 BHT, FV-003/004/005 BTB, FV-006 RAS, FV-013 IBTB — PROVEN unbounded; FV-007/008/009(IFU)/011/014 IFU — BOUNDED PASS d6..10 (IFU covers 17/17, mutations 2/2); FV-010/FV-016/EXU-side FV-009/F-018/F-019 — BOUNDED PASS d4/5 (EXU covers 32/32, mutations 7/7); FV-016 — coherent learning + limitation (не закрыт, owner decision); FV-012 partial (leaf + IFU/EXU reset); covers 39/39 + 17/17 + 32/32, mutations 4/4 + 2/2 + 7/7; default sizes/4-state/FV-014 unbounded/assumptions open — §4.4 и [`formal/REPORT.md`](formal/REPORT.md).

---

## 7. Exit criteria and sign-off

Полный checklist — [`verification_checklist.md`](verification_checklist.md).

### 7.1 Milestones

| Milestone | Статус | Комментарий |
|---|---|---|
| M1 Plan & environment | **MET** | L1/L2/core UVM, RM-01/ISS, SVA, coverage model, formal harness |
| M2 Block-level closure | **OPEN** | coverage **707/962 (73.49%)**, adjusted **85.80%**; 138 proposed waivers не одобрены; **117 remaining**; CG-01..07/11..13 ≥95% при waivers (CG-02/03 100%, **CG-04 98.5%**, **CG-06 99.0%**); <95%: CG-09 default-run 38.7% (config-matrix 31/34, 31/31 при 3 waivers); CG-10 30.1% (вне M2/M5; `-a` 44/136; off-union 59/136 = `-a` 73 on + 8 off, off-only 25/136, default 72 on + 8 off = 57/136); цикл 6 закрыл 3 бина; 3 remaining-кандидата в waiver (не proposed) |
| M3 Core-level functional closure | **PARTIAL** | **58/58** + 56/56 + dmem **348/348** + **imem 345/348** full 6×58 (`bpu_overlap_rvi` 3/6 FAIL — **D-01/OI-11**, baseline RTL; проверенный proposal фикса не применён, §5.1; новые тесты проходят все 6, affected only overlap) + 46+12 + A-016 + A-035 + A-028 + B12 1M + C29/CFG-14 (**64/64**, 4-state sim) + **B10/TP-063/F-026 trace/replay Integrated/Verified** (baseline commit `8544964`, baseline 58/72: L1 9/9, core 72/72 → 707/962/85.8847/138/117/+0 бинов, X 64/64; full package 62/77 — `proposals/B10INT.md`) + **TP-064 Implemented/Verified** (RM-01 mutation controls 9/9 kinds caught, `proposals/MUT.md`; **RM-02 offline `bpsim` dropped by user — scope note, cross-model not claimed**); остаются **D-01/OI-11**, **D-02/OI-13 (SMC stale BTB)**, TP-071/F-026 profile counters, формальный 4-state, RAS (C31/OI-03 интегрирован/закрыт) |
| M4 Formal closure | **OPEN** | leaf FV proven; IFU bounded d6..10, covers 17/17, mut 2/2; FV-010/FV-016/FV-009/F-018/F-019 EXU bounded d4/5, covers 32/32, mut 7/7; FV-016 coherent learning + limitation (не закрыт, owner decision); default sizes/4-state/FV-014 unbounded/assumptions open |
| M5 Performance closure | **MET (in-scope)** | P01–P05/P08/stress; CG-10 41/136 (`-a` 44/136; off-union 59/136 = `-a` 73 on + 8 off, off-only 25/136, default 72 on + 8 off = 57/136); CFG-12 waiver pending; claims unconfirmed; P06/P07 out, P09 partial |
| M6 Coverage closure — **owner 2026-12-21: interim xsim (`--cc_type sbct`); инструмент для FSM/MC-DC будет позже (deferred, не waiver); закрытие покрытия тестами; исключения пересмотреть/минимизировать** | **PARTIAL** | C31-baseline re-run на 58-тестовом наборе (data commit `6382ef0`): config matrix **52/52 конфигурации**, CFG-01/02/09/12 **58/58**, CFG-13 **28/28**, CFG-15 6/6×37; CG-09 **31/34** config-matrix (13/13 PASS; 3 structural proposed waivers, not approved; default-run 12/34); codecov **114/114** (58 BPU + 56 ISA), targets not met (toggle BPU 49.70, IFU 74.71, EXU 76.81, scope 64.78); full package на C31-baseline: matrix 52/52 (CFG 62/62, CFG-13 30/30), CG-09 31/34, codecov 118/118 (BPU 95.45/95.24/92.86/50.16, IFU 94.57/93.79/90.35/74.73, EXU 91.21/88.00/82.11/76.83, scope 93.39/91.99/87.12/64.99), coverage 77/77 → 707/962; FSM/MC-DC не измерены; waivers not approved; CFG-14 4-state **64/64** executed |
| M7 Release sign-off | **OPEN (D-01/OI-11, D-02/OI-13; owner 2026-12-21 required further work)** | CO-01/plan approved 2026-12-21; owner decisions 2026-12-21 require C31 follow-up, RAS flush check, stronger formal, backend, separate waiver list; exit criteria not met |

### 7.2 Exit checklist (§12.2)

| # | Критерий | Статус | Evidence | Gap / action / owner |
|---|---|---|---|---|
| 1 | Feature list frozen; все P1 features verified | **PARTIAL** | §6.1 | CO-01 approved 2026-12-21; owner 2026-12-21: C31 follow-up required, RAS flush check required, stronger formal required, separate waiver list/minimize exceptions, backend required; F-023 CG-09 waiver, CG-06/09/10 остатки; owner/lead |
| 2 | Coverage 100% bins or approved waivers (waiver log) | **OPEN** | **707/962; adjusted 85.80%**; 138 proposed + **117 remaining** (CG-09 matrix 31/34, 3 structural proposed; 3 remaining-кандидата в waiver — не proposed) | Approve/close 138 + close 117 or change order; lead + design owner |
| 3 | Code coverage targets met; exclusions reviewed/signed | **OPEN** | BPU 95.35/95.12/92.45/**49.70**; IFU 94.57/93.79/90.35/74.71; EXU 91.21/88.00/81.91/76.81; scope 93.36/91.96/87.00/64.78 (**114/114** tests); FSM/MC-DC not measured | Close toggle/IFU/EXU gaps or approve exclusions; FSM (xsim -cc), MC/DC; lead + design owner |
| 4 | All SVA fail-free; cover properties hit | **MET (cover fallback)** | 36/36 ID, 0 failures; A-016 hits=1; A-035 directed gap закрыт; A-028 hold-ветка exercised (`req_no_ack>0`, fails=0); cover fallback | Принять cover-fallback (процедурные счётчики); lead |
| 5 | Formal: P1 proven/bounded, no open CEX, assumptions reviewed | **OPEN** | FV-001..006/013 PROVEN; IFU bounded d6..10 (covers17/17, mut2/2); FV-010/FV-016/FV-009/F-018/F-019 EXU bounded d4/5 (covers32/32, mut7/7); defaults not proven; FV-016 limitation (не закрыт), FV-014 unbounded, 4-state open | default sizes/parametric argument, 4-state, unbounded/bound justification, FV-016 owner decision/FV-014 unbounded, approve A-env-1..7/A-exu-1..5; formal engineer + lead |
| 6 | Regression 100% on release tree hash clean checkout, full matrix, no flakes | **PARTIAL** | **58/58**, 56/56, dmem **348/348** + imem **345/348** (full 6×58; D-01 open; new tests pass all 6), 52/52 configs, **114/114** codecov, **64/64** X-sweep, **72/72** coverage **707/962**; RTL identical; repeat_match=yes | Final clean-tree regression at release commit; D-01 RTL fix/decision; CFG-15 scope; flake check; lead |
| 7 | Reference models validated (mutation; cross-model RM-01↔RM-02 not applicable — `bpsim` dropped); ISA validated | **PARTIAL (TP-064 verified)** | **TP-064 Implemented/Verified:** RM-01 mutation controls 9/9 kinds caught (`+BP_MODEL_MUTATE`; 5 per-block + 4 table-compare; independence controls PASS; default off); formal leaf 4/4, EXU 7/7, IFU 2/2; L2 12 negative controls; 3 manual SVA mutations; RM-01↔RM-02 cross-model not claimed (RM-02 `bpsim` dropped by user) | Script SVA mutations (optional); remaining item is not model-mutation; lead/L1 |
| 8 | Performance validated; §8.5 met or waived; benchmark out of scope | **PARTIAL** | P01–P05/P08/stress −20.32/−23.98%; 7/7 faster; deterministic; claims unconfirmed; CFG-12 +14.61% vs CFG-02 | CFG-12 decision; record P09 partial/P06-P07 out; lead/performance |
| 9 | Config matrix builds & passes; disabled config equals baseline | **MET (scope §9.1)** | 52/52 configs (58-test set); CFG-01/02/09/12 **58/58**; CFG-13 28/28; combos 6/6; CFG-02 stream identical | CFG-15 6 directed (plan scope, residual risk) |
| 10 | Zero open S1/S2; S3 waived/expiry; all triaged | **OPEN** | **D-01/OI-11 — подтверждённый S2-дефект baseline RTL (BPU/IFU safe-steer at high-half entry; imem 345/348; affected test = `bpu_overlap_rvi`; RTL не исправлялся)**; **D-02/OI-13 — подтверждённый S2/S1-дефект (SMC + `fence.i` stale BTB target; direct JAL/cond/RVC-low; EXU не сравнивает BTB target — FV-016 limitation; CFG-02 PASS; RTL не исправлялся)**; CFG-12 — S3-класс limitation без waiver; A-05 принято | Design-owner fix/decision D-01 (RTL baseline, проверенный proposal) и D-02 (BTB flush на `fence.i` или EXU target compare; S1 если SMC продукт); approve CFG-12 waiver/decision; maintain defect/waiver log; lead + design owner |
| 11 | Reset/X pass in 4-state (xsim), no X to architectural outputs | **PARTIAL (sim PASS; formal open)** | xsim 4-state; `run_x4.sh` X-injection: L1 130/0, core **64/64**, 117 007 instr, 145 099 cycles, 1 437 492 X-check, xfail=0; CFG-14; reset hooks; A-004; CG-11 x_free; формальный 4-state (FV-012) open | Решить scope формального 4-state; lead/L2 |
| 12 | Verification report issued | **MET (issued; review pending)** | этот отчёт + checklist | Review/baseline (п.13); sign-off block §10 |
| 13 | Plan/test/coverage docs reviewed & baselined; tree hash recorded | **OPEN** | Plan Rev. 1.1 + CO-01 + RU copy approved 2026-12-21; waivers not approved (separate list requested); owner decisions 2026-12-21 logged; OI-05/OI-10 updated in M7; report/checklist in M7 commit; release-hash baseline pending | Owner approve CO-01; commit & baseline at release hash; lead/owner |

### 7.3 Sign-off recommendation

> **Sign-off recommendation: DO NOT SIGN OFF yet.** Верификация не удовлетворяет §12.2: M2, M4,
> M6, M7 открыты; M3/M5 закрыты не полностью/с оговорками. Требуется §7.4.

### 7.4 Условия для закрытия

- **(a) CO-01 owner approval** — project owner подписывает CO-01 (Rev. 1.1); Rev. 1.0 не покрывает.
- **(b) M2 closure** — approve 138 proposed waivers (lead + design owner, §5.5/§12.3) и закрыть
  **117 remaining** **или** change order по M2-цели; подтвердить метрику (бины vs Score); решить
 3 remaining-кандидата в waiver (`rvc×p1×rviun_straddle`, `steer_misfetch×halfword`, `imem×yes`;
 D-02/SMC: `rvc×p1` — прототип не интегрирован; `halfword` SMC не снимает; `imem` timing invariant).
- **(c) M4 disposition** — default sizes/параметрический аргумент, 4-state X, unbounded IFU/EXU или
  обоснование bound, FV-016 target-mismatch/IRQ-нюанс, FV-014 safe-class, approval
  A-env-1..7/A-exu-1..5 (FV-010 и EXU-side FV-009 уже bounded PASS) — **или** formal waiver.
  Formal engineer + lead + design owner.
- **(d) M6 disposition** — §5.3 targets (toggle/IFU/EXU) или versioned exclusions; FSM (xsim `-cc`)
  и MC/DC; CG-09 31/34 config-matrix (approve 3 structural waivers — guarded taps/off-конфиги
  уже закрыты); CFG-14. Lead + L1/L2 + design owner.
- **(e) M3 closure** — **D-01/OI-11** (baseline RTL safe-steer at high-half entry): проверенный proposal фикса (`scr1/bpd_docs/proposals/d01fix.patch`, §5.1; не применён) — owner принимает RTL fix + **contract change** (safe & `~entered_high`; RM/A-012/A-037/FV-007/FV-014) + **coverage re-baseline** (combined с D-02 A + recovery: **707/962**, 138/117, adjusted 85.80%; full integrated на C31-baseline: **62 теста/77 прогонов**, 85.8847, imem 372/372, dmem 372/372, core 77/77, X 69/69, matrix 52/52 (CFG-13 30/30), codecov 118/118; optional `-a` 78/78 → 710/962/86.0599/CG-10 44/136/114/86.17%; pre-C31 full 59/74 и минимальный 56/71 — historical; `bpu_steer_rvc_misfetch` + special `q0|h1`; 55-set без recovery — 704/962/138/120; M5 fixed-RTL: `lfsr` 51598, `mix` 26049, `stress` 352611, P01–P05 −20.67%, +stress −24.60%; `performance.md` §4a; при принятии заменить §4/claims) + полный re-run, **или** решение/waiver владельца; **D-02/OI-13** (SMC + `fence.i` stale BTB target): проверенный proposal фикса A (`scr1/bpd_docs/proposals/D02_FIX.md`, §5.1; не применён) — owner принимает **flush/invalidate BTB на `fence.i`** (RTL + обязательное обновление UVM-модели `btb_flush` + формальные harness + опциональные регрессии `bpu_smc_btb*`; combined с D-01 + recovery: 56 тестов/71 прогон, 707/962/85.8847/138/117/85.80%, imem 336/336, core 71/71; 58-set (+3 SMC) 58/58, imem 348/348, core 72/72, X 64/64, coverage 704/962; прототип `bpu_smc_rvc_p1` не интегрировать) **или** **EXU target compare** (закрывает и FV-016 limitation), **или** решение/waiver по SMC scope/severity (S1 если SMC продукт); C31/OI-03 **интегрирован/закрыт** (baseline 58 тестов/72 прогона), **B10/TP-063/F-026 интегрирован/verified** (baseline commit `8544964`, baseline 58/72: L1 9/9, core 72/72 → 707/962/+0 бинов, X 64/64; full package 62/77 — `proposals/B10INT.md`; **TP-064 implemented/verified — RM-01 mutation controls; RM-02 offline (`bpsim`) dropped by user — scope note**; TP-071/F-026 profile counters остаются open), формальный 4-state (FV-012), RAS flush — закрыть; C29/CFG-14/I-side/A-028/A-035 закрыты (симуляция) **или** scope decision/waiver; A-05/OI-09 — documented limitation. L2 engineer + lead.
- **(f) Final clean-tree regression at release commit** — после fix/decision по **D-01/OI-11** и **D-02/OI-13** (full integrated package на C31-baseline: imem **372/372**, `bpu_smc_btb*` PASS, `bpu_steer_rvc_misfetch`; **на B10-интегрированном baseline:** B10 `b10.patch` — TB/tests only, RTL identity; L1 8/8 + replay = 9/9; core/coverage/X/L2 без изменений; `integrated_c31.patch` apply-check OK; full package 62/77 PASS на B10 baseline (L2 62/62, core 77/77, X 69/69, replay 5/5) — см. `proposals/B10INT.md`): **62/62** (pre-C31 full 59/59 и минимальный 56/56 — historical; прототип `bpu_smc_rvc_p1` не интегрировать), 56/56, dmem **372/372**, imem **372/372**, 52/52 config (**62/62**; CFG-13 **30/30**), coverage merge (**77 прогонов** default, **707/962**, 138/117, adjusted 85.80%; optional `-a` **78** → **710/962 = 73.80%**, Score **86.0599**, CG-10 44/136, remaining 114, adjusted 86.17%; 55-set без recovery — 704/962/138/120), formal + contract block, codecov **118/118** (62 BPU + 56 ISA), X-sweep **69/69** (+L1 130/0), M5 fixed-RTL (`lfsr` 51598, `mix` 26049, `stress` 352611; P01–P05 −20.67%, +stress −24.60%; `performance.md` §4a; при принятии заменить §4/claims); записать tree hash. Lead.
- **(g) Report review** — review отчёта/checklist, устранить §5.5, обновить OI-05, закоммитить и
  заbaseline-ить документы; **TP-064 закрыт RM-01 mutation controls, RM-02 offline (`bpsim`) dropped/вне scope (cross-model не заявляется)**. Lead + reviewers.

---

## 8. Risks and residual risk

| # | Риск | Вероятность / влияние | Остаточный риск / рекомендация |
|---|---|---|---|
| R1 | Functional coverage не закрыт; 138 waivers не одобрены (M2) | В / В | Sign-off необоснован; приоритет 1 — approve/close 138 + **117 remaining** или change order; не выдавать 85.80% adjusted за 100%; 3 remaining-кандидата в waiver (не proposed; D-02/SMC: `rvc×p1` — прототип не интегрирован, зависит от stale BTB; `halfword` SMC не снимает; `imem` timing invariant) |
| R2 | Formal-пробелы: default sizes, bounded IFU/EXU, 4-state, FV-016 limitation, FV-014 unbounded, assumptions | С / В | FV-014 расширено (covers 17/17, mut 2/2); FV-010/FV-016/EXU-side bounded (covers 32/32, mut 7/7); FV-016 coherent learning доказано, limitation/owner decision остаётся и **эмпирически подтверждён D-02 (SMC)**; параметрическая/неограниченная корректность и 4-state не доказаны; приоритет 2 — параметрический аргумент + 4-state + owner decision FV-016/D-02 + утверждение assumptions |
| R3 | Code coverage: toggle 49.70%, IFU/EXU ниже целей, FSM/MC-DC нет | В / С | Структурная полнота не подтверждена; приоритет 3 — exclusions + xsim FSM/MC-DC или waiver |
| R4 | M3-остатки: формальный 4-state (C29 sim закрыт), **B10/TP-063 trace replay — Integrated/Verified** (baseline commit `8544964`, baseline 58/72: L1 9/9, core 72/72 → 707/962/+0 бинов, X 64/64; full package 62/77 — `proposals/B10INT.md`; **TP-064 implemented/verified — RM-01 mutation controls; RM-02 offline (`bpsim`) dropped by user — scope note; TP-071/F-026 profile counters остаются open**), RAS flush; **D-01/OI-11 (`bpu_overlap_rvi` 3/6 imem FAIL)**; **D-02/OI-13 (SMC + fence.i stale BTB target)**; C31/OI-03 интегрирован/закрыт | С–В / В | X-устойчивость проверена в 4-state симуляции (X-injection, 64/64, xfail=0); формальный 4-state не проверен; IRQ закрыт симуляцией (C31: L2/core/X/CFG/codecov); B10 trace/replay закрыт (L1/core/X/coverage проверены; TP-063 implemented); TP-064 закрыт мутационной чувствительностью RM-01/scoreboard; RM-02 dropped (scope), cross-model не заявляется; D-01 — подтверждённый baseline RTL дефект, проверенный proposal фикса (не применён); D-02 — подтверждённый baseline RTL дефект (design-owner fix/decision, R12); новые тесты D-01 не затрагивают (проходят все 6); TP-071 profile counters — open |
| R5 | Claims не воспроизведены; CFG-12 queue2; P09 partial | В / С | Не ссылаться на Embench/CoreMark/87.9%/BHT4096 как на подтверждённые; приоритет 5 — CFG-12 decision; отделить reference targets |
| R6 | Config scope: CFG-14 выполнен (64/64, 57/58 тестов), CFG-15 6 directed, CG-09 31/34 config-matrix (3 structural waivers proposed) | С / С | Остаточный риск для не-дефолтных конфигураций; approve CG-09 waivers; CFG-15 6 directed residual |
| R7 | Baseline/release hygiene: результаты на разных коммитах; отчёт/checklist добавлены после data-коммита | С / С | Приоритет 6 — release commit + clean-tree regression (f); OI-05/OI-10 обновлены; отчёт/checklist в M7-коммите |
| R8 | Reference-model validation: **TP-064 закрыт** (RM-01 mutation controls 9/9 caught; `+BP_MODEL_MUTATE`; `proposals/MUT.md`); RM-01↔RM-02 cross-model not applicable (RM-02 `bpsim` dropped by user); SVA-мутации не заскриптованы | Н / С | Остаточный риск: мутационная чувствительность проверена только в L1 negative-control режиме (default off, +0 bins), не в core harness; cross-model не заявляется; SVA-мутации по-прежнему ручные |
| R9 | RAS wrong-path (A-05/OI-09); doc-расхождения (OI-05, RESULTS_extra, 957 vs 962) | С–Н / Н | Принятое ограничение (release notes); OI-05/RESULTS_extra исправлены в M7, 957 vs 962 задокументировано; на результаты не влияет |
| R10 | **D-01/OI-11 (подтверждённый S2-дефект baseline RTL): safe-class BTB steer не подавляется при `entered_high=1` под I-side wait; `bpu_overlap_rvi` FAIL 3/6** (`55555555`, `AAAAAAAA`, `00000000`); минимальный набор BTB+BHT (CFG-15-21); BPU-off CFG-02 PASS; RTL не исправлялся; новые тесты D-01 не затрагивают (проходят все 6) | С / В | Триаж завершён (dev-imemtriage): не TB/ISS/тест; **проверенный proposal фикса доступен** (`scr1/bpd_docs/proposals/d01fix.patch`, §5.1): L2 53/53, imem 318/318, core 67/67, X 59/59, formal covers17/17/mut2/2; **не применён**; contract change (safe & `~entered_high`; RM/A-012/A-037/FV-007/FV-014) и **coverage delta −3 бина (701/962)** требуют решения owner; imem 345/348 (baseline), 348/348 не заявляется; affected tests = `bpu_overlap_rvi` only; до fix/решения sign-off невозможен |
| R11 | Остаточные coverage-бины: 3 remaining-кандидата в waiver (не proposed); SMC-прототип не интегрирован; combined+recovery baseline 707/962/138/117 | Н / Н | Прототип цикла 6 интегрирован (`bpu_straddle_pair`, `bpu_misfetch_q4`; 58 тестов/72 прогона; 707/962, 117 remaining, 138 waivers). Остаются 3 бина (не proposed waivers): CG-04 `rvc×p1×rviun_straddle` (hit=0; **SMC-прототип `bpu_smc_rvc_p1` в `scr1/bpd_docs/proposals/smc_diag/bpu_smc_rvc_p1.S/.ld` даёт hit=2, L2/core PASS, selective 709/962 — не интегрирован до решения по D-02; зависит от stale BTB; на проверенном proposal фикса A (flush-BTB) hit=0/+0 бинов, не интегрировать**), CG-06 `steer_misfetch×halfword` (hit=0; SMC не снимает барьер — stored/head BHT index совпадают), CG-08 `imem×yes` (hit=0; timing invariant). **Combined D-01+D-02 fix A + recovery (не применён):** 56 тестов/71 прогон, **707/962**, score 85.8847, **138/117**, adjusted 85.80% — совпадает с baseline; потерянные 3 бина восстановлены (`bpu_steer_rvc_misfetch` — CG-02 `cond_rvc|steer_misfetch` и CG-06 `steer_misfetch×p2`; special `bpu_overlap_rvi IMEM_STALL=00000000` — CG-08 `q0|h1` hit=5), 2 waivers не нужны; 55-set без recovery — 704/962/138/120; см. `proposals/RECOVERY.md`. **Full integrated package на C31-baseline (`integrated_c31.patch`) проверен end-to-end:** 62 теста/77 прогонов, 707/962/85.8847/138/117/85.80%, L2 62/62, imem 372/372, dmem 372/372, ISA 56/56, core 77/77, X 69/69 (+L1 130/0), matrix 52/52 (CFG-01/02/09/12 62/62, CFG-13 30/30), CG-09 13/13 (31/34), codecov 118/118 (BPU 95.45/95.24/92.86/50.16, IFU 94.57/93.79/90.35/74.73, EXU 91.21/88.00/82.11/76.83, scope 93.39/91.99/87.12/64.99), optional `-a` 78/78 → 710/962/86.0599/CG-10 44/136/114 remaining/86.17%, formal PASSED, M5 fixed-RTL PASS (`lfsr` 51598, `mix` 26049, `stress` 352611); см. `proposals/INTEGRATED_C31.md`. Pre-C31 59/74 (`integrated_full.patch`) — historical |
| R12 | **D-02/OI-13 (S2; S1 если SMC — продуктовое требование): SMC + `fence.i` stale BTB target** — direct JAL/cond/RVC-low уходят на старую цель; EXU не сравнивает BTB target (FV-016 limitation); CFG-02 PASS, CFG-01/06/15-03/15-21/15-22 FAIL; RTL не исправлялся | С–В / В (S2) | **Проверенный proposal фикса A доступен** (`scr1/bpd_docs/proposals/D02_FIX.md`, §5.1; не применён): flush/invalidate BTB на `fence.i`; L2 55/55, dmem 330/330, imem 327/330 (D-01 остаётся), core 69/69, coverage 707/962 (138/117 без изменений), X 61/61 (pre-C31); SMC diagnostics 3/3 PASS на CFG-01/02/06/15-03/15-21/15-22; formal leaf/EXU/IFU PASSED (covers 17/17, mut 2/2/7/7); UVM-модель `btb_flush` обязательна с SMC-тестами; `bpu_smc_rvc_p1` не интегрировать (hit=0, +0 бинов); 3 регрессии `bpu_smc_btb*` опционально (L2 58/core 72/X 64); owner decision: принять A (+model/regressions) или B (EXU target compare, закрывает и FV-016 limitation) или waiver; при принятии — re-baseline прогонов; RTL baseline не изменён. **Combined D-01+D-02 fix A + recovery проверен** (`scr1/bpd_docs/proposals/{COMBINED.md,RECOVERY.md}`, §5.1): 55-set без recovery 704/962/85.7401/138/120, imem 330/330; с `bpu_steer_rvc_misfetch` + special `q0|h1` — **56 тестов/71 прогон, 707/962, 85.8847, 138/117, 85.80%, imem 336/336, core 71/71**; new test PASS на baseline/combined; 58-set (+3 SMC) 58/58, imem 348/348, core 72/72, X 64/64, coverage 704/962; в минимальном 56/71 варианте X4 63/66, dmem 336/354, matrix/codecov 56 не перезапускались; full integrated 59/74: L2 59/59, imem 354/354, dmem 354/354, ISA 56/56, core 74/74, X 66/66 (+L1 130/0), matrix 52/52 (CFG-13 27/27), CG-09 13/13 (31/34), codecov 115/115, formal PASSED, M5 fixed-RTL PASS (`lfsr` 52091→51598, `mix` 26560→26049, `stress` 356361→352611; P01–P05 −20.67%, +stress −24.60%, IPC 0.775/0.825, MPKI/accuracy неизменны); `performance.md` §4a, при принятии заменить §4/claims; 3 бина восстановлены, новых waivers не нужно |

**Residual risk после (a)–(g):** остаются принятые ограничения (RAS flush, P2/P3 out-of-scope,
F18/gshare, 4-state только симуляция, formal small-config/bounded, microbenchmark-only
performance); они должны быть явно перечислены в sign-off как accepted limitations. Без (a)–(g)
sign-off не рекомендуется.

---

## 9. Evidence index

**Документы (tracked).** План и отчёты: [`verification_plan.md`](verification_plan.md), [`isa_tests.md`](isa_tests.md), [`performance.md`](performance.md), [`config_matrix.md`](config_matrix.md), [`code_coverage.md`](code_coverage.md), formal — [`formal/REPORT.md`](formal/REPORT.md), [`formal/README.md`](formal/README.md), [`formal/RESULTS.log`](formal/RESULTS.log), [`formal/RESULTS_extra.log`](formal/RESULTS_extra.log). Окружение/методика: [`environment.md`](../tb/uvm/bp/docs/environment.md), [`assertions.md`](../tb/uvm/bp/docs/assertions.md), [`test_conditions.md`](../tb/uvm/bp/docs/test_conditions.md), [`verification_questions.md`](../tb/uvm/bp/docs/verification_questions.md), [`bp_coverage.md`](../tb/uvm/bp/docs/tb/bp_coverage.md), [`scripts.md`](../tb/uvm/bp/docs/tb/scripts.md), [`bp_tests.md`](../tb/uvm/bp/docs/tb/bp_tests.md), [`bp_pred_harness.md`](../tb/uvm/bp/docs/tb/bp_pred_harness.md), [`bp_ref_model.md`](../tb/uvm/bp/docs/tb/bp_ref_model.md), [`bp_scoreboard.md`](../tb/uvm/bp/docs/tb/bp_scoreboard.md). Claims (reference only): [`all_measurements.md`](all_measurements.md), [`embench_suite.md`](embench_suite.md), [`trace_accuracy.md`](trace_accuracy.md), [`recommended_config.md`](recommended_config.md).

**Скрипты (tracked):** [`tb/uvm/bp/run.sh`](../tb/uvm/bp/run.sh), [`core/run.sh`](../tb/uvm/core/run.sh), [`core/run_cov.sh`](../tb/uvm/core/run_cov.sh); [`sim/bpu_l2/build_l2.sh`](../sim/bpu_l2/build_l2.sh), [`run_l2.sh`](../sim/bpu_l2/run_l2.sh), [`run_l2_sweep.sh`](../sim/bpu_l2/run_l2_sweep.sh), [`run_isa.sh`](../sim/bpu_l2/run_isa.sh), [`sim/build_isa_tests.sh`](../sim/build_isa_tests.sh), [`sim/build_bpu_tests.sh`](../sim/build_bpu_tests.sh); [`sim/run_perf.sh`](../sim/run_perf.sh), [`sim/run_cfg.sh`](../sim/run_cfg.sh), [`sim/run_cfg_cg09.sh`](../sim/run_cfg_cg09.sh), [`sim/run_codecov.sh`](../sim/run_codecov.sh); [`formal/run_formal.sh`](formal/run_formal.sh), [`formal/run_integration.sh`](formal/run_integration.sh); ISS/компараторы — [`sim/rvfi_coverif/rv32_iss.c`](../sim/rvfi_coverif/rv32_iss.c), [`sim/bpu_l2/iss_main.c`](../sim/bpu_l2/iss_main.c), [`l2_compare.py`](../sim/bpu_l2/l2_compare.py), [`mem_compare.py`](../sim/bpu_l2/mem_compare.py). Назначение — [`scripts.md`](../tb/uvm/bp/docs/tb/scripts.md).

**Артефакты (gitignored, `scr1/build/...`; воспроизводятся скриптами):**
- `/tmp/c31int_cov_work/{report/xcrg_func_cov_report.txt,report/cov_summary.txt,tests.list,logs/}` — C31-baseline merged coverage: **707/962 = 73.49%**, score **85.8847**, **72 прогона** (54 обычных + 18 специальных; 63 уникальных hex), 138 proposed waivers, **117 remaining**, adjusted 85.80% (по составу бинов = baseline); лог `/tmp/c31int_cov.log`; сборка `/tmp/c31int_cov`, `PERF_TESTS_DIR=/tmp/cg10_perf`. Исторические: `/tmp/cov_final2_work/` — 67-прогон циклов 4–5 (704/962, score 85.799); `/tmp/cov_final2`; `/tmp/cg06_cov_work/` — 60-прогон цикла 4 (673/962); `scr1/build/uvm_cov/cov_work/` — 56-прогон (666/962); benchmark-логи `/tmp/cg10_patch_work/`.
- `/tmp/c31int_cfg/{cfg_results.csv,metrics.csv,micro_summary.csv,summary.md,configs.tsv}` + `<ID>/{cfg_manifest.txt,config.patch,logs/}`; `/tmp/c31int_cg09/` (CG-09) — C31-baseline re-run: 52 конфигурации (CFG-01/02/09/12 **58/58**, CFG-13 **28/28**), `failures=0`, `micro_bad=0`, `repeat_match=yes`, 208 s; 13/13 CG-09 PASS, merged 31/34, `failures=0`, **3m24s** (логи `/tmp/c31int_cfg.log`, `/tmp/c31int_cg09.log`).
- `/tmp/c31int_codecov/work/{merged.dat,coverage.info,coverage_summary.md,file_coverage.csv,uncovered*.txt,annotate/,logs/,cov/}` — **114** per-test DBs (58 BPU + 56 ISA), `build_info.txt` HEAD `89154fe` (+`c31.patch`), **2m12s**; лог `/tmp/c31int_codecov.log`.
- `/tmp/x4_c31int/{l1,uvm,logs,summary.txt,tests.list,verification_commit.txt}` — X-sweep **64/64** (57/58 тестов; 54 plain + 10 special), build `89154fe` (+`c31.patch`); лог `/tmp/c31int_x4.log`. Исторические: `/tmp/x4_m6c/*` — X-sweep 59/59 (52/53 теста, `20dada3`/`0d7c20a`); `/tmp/m6c/{run_cfg.log,run_cfg_cg09.log,run_codecov.log,run_x4.log,run_imem_sweep.log,run_isa.log,cv48/,out48/,overlap_rv32im_l2.log}` — логи/сводки 53-тестового re-run; `/tmp/m6c/out48` — 104-DB baseline merge для delta codecov; `/tmp/m6c/overlap_rv32im_l2.log` — rv32im-сборка `bpu_overlap_rvi` FAIL L2 (dut=117/ref=92).
- C31-baseline логи/артефакты: `/tmp/c31int_l2_full.log` (L2 58/58), `/tmp/c31int_dmem_sweep.log` (348/348), `/tmp/c31int_imem_sweep.log` (345/348), `/tmp/c31int_isa_run.log` (56/56), `/tmp/c31int_cfg.log` (52/52, 208 s), `/tmp/c31int_cg09.log` (13/13, 31/34, 3m24s), `/tmp/c31int_codecov.log` (114/114, 2m12s), `/tmp/c31int_x4.log` (64/64), `/tmp/c31int_cov.log` (72/72, 707/962), `/tmp/m6d_rv32im/{bpu_straddle_pair.l2.log,bpu_misfetch_q4.l2.log}` + `*.elf/*.hex` (исторические rv32im-сборки cycle-6 тестов, CFG-13 FAIL L2), `/tmp/c31int_bpu/` (58 hex), `/tmp/c31int_l2/`, `/tmp/c31int_isa/` (56 ISA), `/tmp/cg10_perf/` (6 benchmark-образов).
- `perf/{perf_runs.csv,perf_summary.md,build_info.txt,src_off.patch}` + `uvm_cg10/`; `l2/`, `bpu_tests/` (58 hex), `isa_tests/`, `uvm_bp/`, `uvm_core/`.
- Временные `/tmp`-каталоги/логи (`/tmp/cg06_cov*`, `/tmp/cg10_patch_work`, `/tmp/cov_final2*`, `/tmp/m6d_*`, `/tmp/m6c_*`, `/tmp/x4_*`, `/tmp/combined_*`, `/tmp/rec_*` и др.) — не tracked и могут очищаться системой; **durable-копии proposal-патчей, отчётов и диагностических тестов** — [`proposals/README.md`](proposals/README.md) (`d01fix*.patch`, `d02fix*.patch`, `combined*.patch`, `rec_special.patch`, `smc_diag/`, `D01_FIX.md`, `D02_FIX.md`, `SMC_FINDINGS.md`, `COMBINED.md`, `RECOVERY.md`); ключевые числа зафиксированы в отчётах и коммитах.

**Коммиты:** `e08ca8d` — cycle-6 data/verification commit (4 новых теста `bpu_straddle_pair.S/.ld`, `bpu_misfetch_q4.S/.ld`, `sim/run_cfg.sh` CFG-13 exclusion, `run_codecov/run_x4` комментарии; RTL identical); `7e484a4` — cycle-6 docs (55/69/707/962, M6/C29 55-test, D-01 fix proposal validation); `8b25359` baseline; `ee03f65`/`2a9dd7e`/`5921c5e`/`ae40691`/`c6a7cea` — M1/M2 env, RM-01, harness, SVA; `63d875c`/`02f6327`/`0b609a5` — coverage model, ISS CSR/trap, B12 1M; `5aef547`/`484eee4` — A-016, coverage closure, 13 directed, full-trap L2; `17910f6`/`4d5a0a1` — M5; `bd76e6b`/`c32c8bf`/`45a8d88` — M6, formal RAS/IFU; `84a2577`/`dc97c65` — clean coverage/41-test/246 sweep docs; `81947cd`/`a062fde`/`42b7820` — reviewer-5/links; `fd739c4` — formal retriage; `eddb118` — M7 report/checklist; `a5a8128` — CG-09 config-aware; `e733db5` — formal EXU FV-010; `0e6c52c` — coverage round2/A-035; `b15de4d` — formal sync; `9232b25` — M6 48-test re-run; `1d5d84d` — I-side TB fix/A-028; `914889b` — C29/CFG-14 X-sweep; `2e8b8ff` — reviewer-9 fixes; `2a91266` — цикл 4/5 coverage closure (4+1 directed-тест, CG-10 benchmarks, model fix, 67-прогон; RTL identical); `0d7c20a` — M6/C29 re-run на 53-тестовом наборе (52-config matrix, CG-09, codecov 109/109, X-sweep 59/59, imem 315/318); `fdcadb5` — D-01/OI-11 triage, M6/C29 53-test docs, formal FV-016/FV-014; `c1f4793` — reviewer-12 minor/nit; `7e484a4` — cycle-6 docs; `26e3aeb` — reviewer-13 minor/nit; `afad928` — D-02/OI-13 triage, SMC-прототип (не интегрирован), FV-016 limitation reachable.

**Команды воспроизведения** (из корня; детали — [`scripts.md`](../tb/uvm/bp/docs/tb/scripts.md)):

```bash
# L1 / core UVM
./scr1/tb/uvm/bp/run.sh build && ./scr1/tb/uvm/bp/run.sh run UVM_TESTNAME=bp_smoke
./scr1/tb/uvm/bp/run.sh run UVM_TESTNAME=bp_sva_directed
./scr1/tb/uvm/bp/run.sh run UVM_TESTNAME=bp_stress_test SEED=7 CYCLES=1000000
./scr1/tb/uvm/core/run.sh build && ./scr1/tb/uvm/core/run.sh run <abs>/bpu_safe.hex PRELOAD
# L2 / ISA / sweep
./scr1/sim/bpu_l2/build_l2.sh
./scr1/sim/bpu_l2/run_l2.sh -b scr1/build/l2 -t scr1/build/bpu_tests
bash scr1/sim/bpu_l2/run_isa.sh -b scr1/build/l2 -t scr1/build/isa_tests
bash scr1/sim/bpu_l2/run_l2_sweep.sh
# coverage / performance / config / codecov (C31 baseline: 72 прогона, 707/962)
# prerequisite: bash scr1/sim/run_perf.sh (строит perf-образы P01–P05/lfsr)
PERF_TESTS_DIR=/tmp/cg10_perf ./scr1/tb/uvm/core/run_cov.sh -o /tmp/c31int_cov -w /tmp/c31int_cov_work
bash scr1/sim/bpu_l2/run_l2_sweep.sh                    # 6 dmem × 58 = 348 (current, PASS)
# full I-side sweep 6×58 = 348 (current: 345/348, bpu_overlap_rvi fails 3/6):
ALLOW_COMMIT_MISMATCH=1 SWEEP_IMEM=1 SWEEP_PATTERNS="FFFFFFFF" \
  SWEEP_IMEM_PATTERNS="FFFFFFFF 55555555 AAAAAAAA 7FFFFFFF FFFFFEFE 00000000" \
  bash scr1/sim/bpu_l2/run_l2_sweep.sh -b scr1/build/l2 -t scr1/build/bpu_tests
# historical 24-run subset (cycle-4 tests) is superseded by the full sweep above
ALLOW_COMMIT_MISMATCH=1 bash scr1/sim/bpu_l2/run_isa.sh -b scr1/build/l2 -t scr1/build/isa_tests  # 56/56
bash scr1/sim/run_perf.sh            # строит perf-образы; нужен для run_cfg.sh
bash scr1/sim/run_cfg.sh -p 4 -j 5 && BPU_TESTS_DIR=... CFG_SRC_ROOT=... bash scr1/sim/run_cfg_cg09.sh -p 3
bash scr1/sim/run_codecov.sh --with-isa
./scr1/sim/run_x4.sh all --build --jobs 4 --out-base /tmp/x4_c31int
# formal
cd scr1/bpd_docs/formal && ./run_formal.sh
./run_integration.sh && DEPTH=10 ./run_integration.sh
```

**Ограничения инструментов.** xsim 2023.2: `cover property` не исполняется (XSIM 43-4127) → процедурные счётчики; `--relax` для baseline IFU; `IMEM_STALL` работает после TB `imem_hready` fix (`tb/uvm/core/scr1_memory_tb_ahb.sv`); UVM core scoreboard — legacy ISS. Verilator 5.055: 2-state; `--coverage-fsm` — Internal Error (`toUQuad with 4-state 1'bx`, `scr1_memory_tb_ahb.sv:55`); AHB TB всегда `HRESP=OKAY`; codecoverage ≠ xsim `-cc`/MC/DC. Yosys 0.71/z3 5.4.1: 2-state; unit-scope `SCR1_RAS_DEPTH`; нет `sby`/других SMT; `->` в immediate assert не поддержан (`!A || B`); default sizes — timeout. Прочее: `bpu_stress` в core UVM требует `TEST_TIMEOUT_NS=4000000` (проходит с `-a`; default без stress); offline `bpsim` dropped by user (out of scope), Embench/CoreMark не запускались; gshare выключен.

---

## 10. Sign-off block

| Роль | Подпись | Дата | Статус |
|---|---|---|---|
| Prepared by — verification lead, SCR1 BPU | Verification BPU SCR1 | 2026-12-20 | Отчёт подготовлен (draft; не sign-off); C31/OI-03 integrated |
| Reviewed by — verification reviewer | — | — | **Pending** (условие (g)) |
| Design owner / project owner | — | — | **Pending** (CO-01, waiver co-approval, F18/A-05) |
| Formal engineer | — | — | **Pending** (M4 disposition) |

**Заявление.** Отчёт подготовлен verification lead и фиксирует фактические результаты на
baseline `bpd@8b25359` / verification data commit `6382ef0` (HEAD `89154fe`,
detached, + применённый `c31.patch`: ISS IRQ model + 3 теста; RTL `scr1/src/**` не изменён)
на C31-интегрированном baseline **58 тестов / 72 прогона** (2026-12-20): 52-config matrix
**58/58/28/28** (30 исключены, 208 с, `failures=0`), CG-09 13/13 -> **31/34**, codecov
**114/114** (58 BPU + 56 ISA), X-sweep **64/64**, L2 **58/58**, dmem **348/348**, imem
**345/348**, core **72/72**; coverage **707/962 = 73.49%**, score **85.8847**, 138 waivers,
117 remaining, adjusted **85.80%**; исторические data-коммиты: cycle-6 `e08ca8d` (pre-C31
55/69: 55/55, 111/111, 61/61, imem 327/330), 53-тестовый re-run `0d7c20a` (52-config,
CG-09 31/34, codecov 109/109, X-sweep 59/59, imem 315/318, 704/962), циклы 4–5
`2a91266`/`48b93a4`, HEAD `20dada3`; M6 48-test re-run `9232b25`; I-side `1d5d84d`;
X-sweep fix `5312897`; formal EXU `e733db5`; C31/OI-03 closure — 2026-12-20). Он **не является sign-off** и не может использоваться как подтверждение
готовности релиза: M2, M4, M6, M7 открыты; M3 и M5 закрыты не полностью/с оговорками;
CO-01 owner sign-off отсутствует; 138 proposed waiver не одобрены; **117** бинов coverage не
закрыты (default 72-прогон; CG-04 66/67 = 98.5% при 7 waivers; CG-06 96/97 = 99.0% при 25
waivers; CG-09 config-matrix merged 31/34, 0 reachable remaining; 3 remaining-кандидата в
waiver — не proposed); code-coverage targets §5.3 не достигнуты (toggle BPU 49.70%, IFU
74.71%, EXU 76.81%, scope 64.78%, FSM/MC-DC не измерены); FV-010 bounded d4/5 (не unbounded),
default sizes/4-state/FV-016 limitation/FV-014 unbounded открыты; **подтверждённые дефекты
baseline RTL: D-01/OI-11 (BPU/IFU safe-steer at high-half entry; imem 345/348,
`bpu_overlap_rvi` 3/6 FAIL; новые тесты проходят все 6; RTL не исправлялся; **проверенный
proposal фикса `scr1/bpd_docs/proposals/d01fix.patch` доступен, не применён; contract change
RM/A-012/A-037/FV-007/FV-014 и coverage delta −3 бина (701/962 на 53-наборе) требуют
owner/change order + re-baseline**) — требуется design-owner fix/decision**; **D-02/OI-13
(SMC + `fence.i` stale BTB target; CFG-02 PASS; RTL не исправлялся; **проверенный proposal
фикса A — flush/invalidate BTB на `fence.i` — доступен, не применён**: L2 55/55 (pre-C31),
dmem 330/330, core 69/69, coverage 707/962, X 61/61, formal covers 17/17; `bpu_smc_rvc_p1` не интегрировать;
3 регрессии `bpu_smc_btb*` опционально; owner decision: A + model/regressions или B EXU target
compare; S1 если SMC продукт)**; FV-016 coherent learning доказано bounded, limitation
эмпирически подтверждён D-02, owner decision остаётся; финальный clean-tree regression на release commit не выполнялся.
Sign-off рекомендуется **отложить** до выполнения §7.4 (a)–(g).
