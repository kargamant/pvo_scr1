# SCR1 BPU — Verification Sign-off Checklist (M7)

| | |
|---|---|
| **Plan** | [`verification_plan.md`](verification_plan.md) Rev. 1.1 (CO-01), §12.1–12.3 |
| **Report** | [`verification_report.md`](verification_report.md) |
| **Baseline / commit** | `bpd@8b25359` / **C31-integrated baseline (2026-12-20; data commit `6382ef0`, RTL identical — `scr1/src/**` не изменён)**: **58 тестов / 72 прогона** (46 рукописных + 12 random; 55 cycle-6 + 3 C31 IRQ); matrix 52/52 конфигурации (208 с, `failures=0`), CFG-01/02/09/12 58/58, CFG-13 28/28, CG-09 13/13→31/34, codecov 114/114 (58 BPU + 56 ISA), X-sweep 64/64, imem 345/348 (D-01 `bpu_overlap_rvi` 3/6), dmem 348/348, coverage 707/962, score 85.8847, 138/117, adjusted 85.80%, 117 remaining; historical cycle-6 `e08ca8d` (55/69: 55/55, 111/111, 61/61, imem 327/330), `0d7c20a` 53-test re-run 52/52 / CG-09 31/34 / codecov 109/109 / X-sweep 59/59 / imem 315/318; `2a91266`/`48b93a4`; 48-test `9232b25`; I-side `1d5d84d`; X-sweep fix `5312897`; formal EXU `e733db5` |
| **Дата** | 2026-12-20 |
| **Статус** | **NOT SIGNED OFF — DO NOT SIGN OFF** |

Обозначения: `[x]` — критерий выполнен (с указанным evidence); `[ ]` — не выполнен / выполнен
частично (см. gap). «MET/PARTIAL/OPEN» — итог по разделу. Разделы отчёта указаны как `§`.

---

## M2 — Block-level closure (OPEN)

- [x] L1 leaf env: `bp_smoke` (2 568 проверок), `bp_sva_directed` (2 967 проверок), 0 mismatches — §4.1; [`environment.md`](../tb/uvm/bp/docs/environment.md)
- [x] L1 directed B02–B04/B07/B09 и random B11 (SEED=1..4) PASS; B12 1M: 12 355 091 проверка, 0 mismatches — §4.1; [`bp_tests.md`](../tb/uvm/bp/docs/tb/bp_tests.md)
- [x] Core predictor harness: 0 mismatches на обязательных программах; RM-01 сверяет BHT/BTB/IBTB/RAS, head, steer, redirect — §4.1; [`bp_pred_harness.md`](../tb/uvm/bp/docs/tb/bp_pred_harness.md)
- [x] SVA 36/36 ID реализованы, 0 failures в обязательных прогонах; A-016 `bpu_misfetch` hits=1 — §4.2.2; [`assertions.md`](../tb/uvm/bp/docs/assertions.md)
- [ ] **Functional coverage 100% бинов или одобренные waivers**: **707/962 = 73.49%** (adjusted **707/824 = 85.80%**); 138 proposed waivers **не одобрены** (130 цикла 1 — вкл. 1 валидный `x_rvc_pc1_class` после отзыва 5-бин обоснования; 3 structural CG-09 cross; 2 CG-06 q0 head-redirect; 3 CG-04 W1/W2); **117 remaining** (default 72-прогон: CG-04 1, 06 1, 08 1, 09 19, 10 95) — §4.2.1; [`bp_coverage.md`](../tb/uvm/bp/docs/tb/bp_coverage.md)
- [ ] **M2-цель ≥95% (CG-01..07, 09, 11..13)**: CG-01/CG-13 = 100% при принятии 5+3 waivers; CG-05 100% (8 waivers), CG-07 100% (6 waivers), CG-11 100% (5 waivers, 20/25), **CG-12 13/13 = 100%**; **CG-02 100% (77/77, 15 waivers)**, **CG-03 100% (122/122, 59 waivers)**, **CG-04 98.5% (66/67, 7 waivers)**, **CG-06 99.0% (96/97, 25 waivers)**, CG-08 97.3% (вне M2), CG-10 30.1% (вне M2; `-a` 44/136; off-union 59/136 = `-a` 73 on + 8 off, off-only 25/136, default 72 on + 8 off = 57/136), CG-09 38.7% default-run / **31/34 = 91.2% config-matrix merged** (31/31 = 100% при 3 structural waivers) — ниже 95% только CG-09 default-run — §4.2.1, §4.6.2
- [ ] **Определить метрику M2** (Score vs бины): по xcrg Score ≥95% только CG-13 (95.62; CG-07 94.64); по бинам adjusted ≥95% при принятии waivers — CG-01/02/03/04/05/07/11/12/13 (CG-12 без waivers); нужно решение lead/owner — §4.2.1, §5.5

**Итог M2: OPEN.** Закрыть **117 remaining** и/или approve 138 waivers, либо change order по
цели. CG-09 config-matrix merged 31/34 (0 reachable remaining; 3 structural — proposed
waivers), но waivers не одобрены, остальные CG и общий remaining не закрыты; 3 remaining-бина
(`rvc×p1×rviun_straddle`, `steer_misfetch×halfword`, `imem×yes`) — кандидаты в
waiver/решение владельца (D-02/SMC: `rvc×p1` — SMC-прототип не интегрирован; `halfword` SMC не
снимает; `imem` timing invariant), **не proposed waivers**.

## M3 — Core-level functional closure (PARTIAL)

- [x] L2 BPU: **58/58 PASS** full-trap (`FULL_TRAPS=1`), **58/58 memory images** (1 MiB) — §4.3; [`environment.md`](../tb/uvm/bp/docs/environment.md)
- [x] Состав: **46 рукописных** (13 базовых + 3 extra + 13 coverage-directed цикла 1 + 7 directed цикла 2 + 4 directed цикла 4 + `bpu_overlap_rvi` цикла 5 + `bpu_straddle_pair`/`bpu_misfetch_q4` цикла 6 + `bpu_irq_soft/ext/timer` C31) + 12 random = **58** — §4.3; [`test_conditions.md`](../tb/uvm/bp/docs/test_conditions.md)
- [x] ISA: **56/56 PASS**, 14 592 инструкции, 68 trap-записей, 0 mismatches, 56/56 memory (переподтверждён 31 с) — §4.3; [`isa_tests.md`](isa_tests.md)
- [ ] Wait-state sweep: **dmem 348/348 PASS** (6×58), **imem 345/348** full 6×58 (57/58 тестов × 6 = 342/342; `bpu_overlap_rvi` FAIL 3/6: `55555555`, `AAAAAAAA`, `00000000` — **подтверждённый дефект baseline RTL D-01/OI-11**: safe-class BTB steer не подавляется при `entered_high=1` под I-side wait; не TB/ISS/тест, не waiver; RTL не исправлялся; новые `bpu_straddle_pair`/`bpu_misfetch_q4` и C31 `bpu_irq_soft/ext/timer` проходят все 6 паттернов, включая три проблемных; affected tests = `bpu_overlap_rvi` only; исторически 315/318 (6×53), 288/288 (6×48) + 24/24 (6×4)), full-trap + memory; I-side TB `imem_hready` fix (`1d5d84d`) — §4.3, §4.6.4, §5.1
- [x] A-016 `bpu_misfetch` hits=1; A-035 directed gap закрыт (`bpu_rvclo_odd`, `A035[unaligned]=1`); B12 1M PASS (12 355 091) — §4.2.2, §4.3
- [x] Core UVM coverage-прогон: **72/72 PASS** (0 UVM errors, 0 SVA failures, 0 mismatches; **707/962**, score **85.8847**, 138/117, adjusted 85.80%; 63 уникальных hex; `bpu_irq_*` PASS) — §4.3
- [x] **C29 / CFG-14 / TP-057** — X-injection sweep `run_x4.sh` (per-run `xsim.dir`, plusarg-гейт; data commit `6382ef0`; RTL identical): L1 130/0, core all-on **64/64** (57/58 тестов, `bpu_stress` исключён), 117 007 instr, 145 099 cycles, **1 437 492 X-check**, X-монитор `xfail=0`; все 64 `# xsim` command lines = плану — [`x4_xcheck.md`](x4_xcheck.md)
- [x] **C31 (OI-03, P2) — Integrated/Closed (baseline 58 тестов / 72 прогона):** `proposals/c31.patch` применён (ISS IRQ model + `bpu_irq_soft/ext/timer`); L2 58/58, ISA 56/56, imem 345/348, dmem 348/348, core 72/72 → 707/962 (+0 бинов, 85.8847/138/117/85.80%), X 64/64, CFG 52/52 (CFG-13 28/28), CG-09 31/34, codecov 114/114; IPIC/timing caveat; A-03 update — SIM/IPIC IRQ generation в baseline; combined fixed RTL L2 3/3 (ранее) — §4.3, §5.1; `C31INT_REPORT.md`
- [ ] **B10** — trace replay (P2) — **validated proposal (`proposals/b10.patch`, `B10.md`, не интегрирован):** core `+BP_TRACE` capture leaf-портов + L1 `bp_trace_replay` (outputs vs core, DUT vs RM-01 scoreboard, tables vs core; negative controls FAIL rc=1); full all-on CFG-01; ожидается +0 бинов (не интегрировано/не измерено), core 58/72 не меняется, L1 +1 тест; интеграция/scope decision owner — §4.3, §6.2, §5.1, §5.4
- [x] **IMEM wait-state в core** — работает после TB `imem_hready` fix; `+IMEM_STALL` PASS (57/58 тестов; исключение — `bpu_overlap_rvi` D-01), `req_no_ack>0`; L2 imem **345/348** full 6×58 (57/58 тестов ×6 = 342/342; `bpu_overlap_rvi` 3/6 FAIL — D-01/OI-11; новые тесты и C31 IRQ проходят все 6) — §4.3, §4.6.4
- [ ] **D-01/OI-11 (S2, OPEN) — подтверждённый дефект baseline RTL:** safe-class BTB steer не подавляется при `entered_high=1` под I-side wait (`scr1_pipe_ifu.sv:1059`; минимальный набор BTB+BHT CFG-15-21; BPU-off CFG-02 PASS; `bpu_overlap_rvi` 3/6 imem FAIL, imem 345/348; affected tests = `bpu_overlap_rvi` only; RTL не исправлялся). **Проверенный proposal фикса доступен** (`scr1/bpd_docs/proposals/d01fix.patch`, изолированный worktree `/home/toast/pvo_d01fix`, не применён): 53-набор — L2 53/53, imem 318/318, core 67/67, X 59/59, formal BMC d8 + covers17/17 + mut2/2; **contract correction** (safe & `~entered_high`; RM/A-012/A-037/FV-007/FV-014; старый «safe: always» неверен) и **coverage delta −3 бина (701/962 на 53-наборе)** требуют approval owner/change order + re-baseline 58-набора/waivers; §5.1, §4.6.4
- [ ] **D-02/OI-13 (S2; S1 если SMC — продуктовое требование, OPEN) — подтверждённый дефект baseline RTL:** SMC + `fence.i` stale BTB target (direct JAL / taken cond branch / RVC-low `c.j` уходят на старую цель; EXU не сравнивает BTB target — FV-016 limitation; CFG-02 PASS, CFG-01/06/15-03/15-21/15-22 FAIL; минимальный репро `scr1/bpd_docs/proposals/smc_diag/bpu_smc_btb`; RTL не исправлялся). Owner decision: flush/invalidate BTB на `fence.i` (предпочтительно) **или** EXU target compare (закрывает FV-016 limitation); диагностические `bpu_smc_btb*` — регрессия после фикса (сейчас не в default); SMC-прототип `bpu_smc_rvc_p1` (`scr1/bpd_docs/proposals/smc_diag/bpu_smc_rvc_p1.S/.ld`, L2 56/56, core PASS, imem 6/6, selective 709/962/137/116) **не интегрирован**; **проверенный proposal фикса A доступен** (`scr1/bpd_docs/proposals/d02fix_rtl_only.patch`/`scr1/bpd_docs/proposals/d02fix.patch`, `scr1/bpd_docs/proposals/D02_FIX.md`, не применён): flush/invalidate BTB на `fence.i`; L2 55/55, dmem 330/330, imem 327/330 (D-01 остаётся), core 69/69, coverage 707/962 (138/117 без изменений), X 61/61, formal leaf/EXU/IFU PASSED (pre-C31) (covers 17/17, mut 2/2/7/7); SMC diagnostics `bpu_smc_btb*` 3/3 PASS на CFG-01/02/06/15-03/15-21/15-22; UVM-модель `btb_flush` обязательна с SMC-тестами; на fix A `bpu_smc_rvc_p1` hit=0/+0 бинов — не интегрировать; 3 регрессии `bpu_smc_btb*` опционально (L2 58/core 72/X 64); FV-016 corrupt/non-SMC limitation остаётся — §5.1, R11/R12
- [x] **A-028 hold-ветка** — exercised (I-side wait; `req_no_ack>0`: `bpu_safe` 473, `bpu_ras` 136/124, burst 14604; fails=0; свойство допускает next-cycle redirect/stop) — §4.2.2
- [ ] **4-state X формально не доказан** (formal 2-state; FV-012) — §4.2.2, §4.4 (A-035/A-028 закрыты)
- [ ] **RAS flush** — принятое ограничение A-05/OI-09 (не дефект; зафиксировать в release notes) — §4.3, §5.3

**Итог M3: PARTIAL.** Функциональное ядро, C29/CFG-14 (4-state симуляция), I-side wait-state для 57/58 тестов, A-028/A-035, **C31/OI-03 (IRQ, интегрирован/закрыт)** закрыты; остаются **D-01/OI-11 и D-02/OI-13 (подтверждённые дефекты baseline RTL, design-owner fix/decision)**, B10 (validated proposal `proposals/b10.patch`, не интегрирован), формальный 4-state (FV-012), RAS flush. **M3 не может быть закрыт до fix/decision по D-01 и D-02.**

## M4 — Formal closure (OPEN)

- [x] FV-001..006, FV-013 **PROVEN unbounded** на малых конфигурациях (BHT16/BTB8/IBTB8; RAS P_DEPTH=2/4/8; P_DEPTH=2 — артефакт Yosys) — §4.4; [`formal/REPORT.md`](formal/REPORT.md)
- [x] LEAF covers 39/39; мутации 4/4 CAUGHT; IFU covers **17/17** на depth 10 (497.9 с), IFU mutations **2/2 CAUGHT** (`rvclo_nosteer`, `safe_ends_position`) — §4.4
- [x] Target IFU FV-007/008/009(IFU)/011/014 **BOUNDED PASS depth 6..10** (A-env-1..7; covers 17/17) — §4.4
- [x] Depth-8 контрпример закрыт как artifact (A-env-7); дефект target baseline не подтверждён; F18 counterexample — excluded config (A-02/OI-02) — §4.4, §5.2
- [x] FV-012 partial: leaf reset PROVEN (2-state) + IFU reset bounded + EXU reset bounded — §4.4
- [x] **FV-010** (EXU/training) — **BOUNDED PASS** (EXU harness BMC depth 4/5; covers **32/32**; **7/7** mutations; не unbounded) — §4.4; [`formal/REPORT.md`](formal/REPORT.md)
- [x] **EXU-сторона FV-009 / F-018 / F-019** — BOUNDED PASS depth 4/5 (redirect/mispredict/priority, recovery, trap training suppression; IRQ/retire nuance recorded) — §4.4
- [ ] **default sizes** BHT 1024 / BTB 256 / IBTB 64 (малые конфигурации, таймауты z3); параметрический аргумент — §4.4
- [x] **FV-014 расширено** — SAFE/RVCLO/STRADDLE commit/priority, EXU>commit; bounded PASS depth 6..10; covers 17/17; IFU mutations 2/2 — §4.4
- [ ] **FV-016 target-mismatch direct-BTB** — bounded coherent learning PROVEN + **limitation witness** (EXU не сравнивает corrupt direct target; 7/7 EXU mutations); **не закрыт** — design limitation/owner decision BPU-A-025/F-016 — §4.4
- [ ] **FV-014 unbounded/GSHARE/независимая модель классов**; 4-state X formal; unbounded/k-induction для IFU/EXU или обоснование bound — §4.4
- [ ] **Approval assumptions** A-env-1..7 / A-exu-1..5 на ревью — §4.4

**Итог M4: OPEN.** FV-010/FV-016(EXU)/EXU-side закрыты bounded (covers 32/32, mut 7/7); FV-014 расширено (covers 17/17, mut 2/2); FV-016 coherent learning + limitation (не закрыт, owner decision); default sizes, unbounded, 4-state, FV-014 unbounded/GSHARE и утверждение assumptions остаются — M4 sign-off не готов.

## M5 — Performance closure (MET in-scope)

- [x] P01–P05 + P08 + `bpu_stress`: Δcycles **−20.32%** (P01–P05), **−23.98%** (+stress); IPC 0.615→0.771; MPKI 61.8; direction accuracy 77.3% vs 29.6% always-NT; 7/7 workload'ов быстрее — §4.5; [`performance.md`](performance.md)
- [x] P08 BPU-off: build-local 7 макросов, repo RTL не тронут; RVFI/memory/ISS идентичны; детерминизм — §4.5
- [x] CFG-09 (128/64/64/4) == CFG-01 на 7 microbenchmark (sweet spot) — §4.6.1
- [x] Claims `bpd_docs/` честно помечены как не воспроизведённые/не подтверждённые (Embench −5.38/−6.32%, 87.9%, BHT4096 −2.9%) — §4.5
- [ ] **CFG-12 queue-2** (+14.61% vs CFG-02 на p05_lfsr; против CFG-Q2OFF all agg −16.38%) — waiver/decision не одобрены — §4.6.1, §5.3
- [ ] **P06/P07** out/deferred; **P09 full** deferred (M6 micro sweep — partial); **CG-10** 41/136 в default 72-прогоне (`-a` stress 44/136; off-union 59/136 = `-a` 73 on + 8 off, off-only 25/136, default 72 on + 8 off = 57/136; 24 бина CoreMark/Embench out-of-scope, 51 per-workload cross — другой CFG/P09) — §4.5

**Итог M5: MET (in-scope).** CFG-12 decision и P09-оговорка — открыты.

## M6 — Coverage closure (PARTIAL)

- [x] Config matrix **52/52 конфигурации build+smoke PASS** (C31-baseline 58-тестовый набор, data commit `6382ef0`/HEAD `89154fe`+`c31.patch`, 208 с, `failures=0`, `micro_bad=0`, `repeat_match=yes`): CFG-01/02/09/12 — **58/58**, CFG-13 — **28/28** RVC-free (30 исключены), прочие — 10/10, 37 комбинаций — 6/6; CFG-RAS8/Q2OFF — 10/10; stream идентичен; CFG-16 excluded (F18) — §4.6.1; [`config_matrix.md`](config_matrix.md)
- [x] CFG-12 queue2 anomaly триажирована (queue-depth effect, не BPU-регрессия) — §4.6.1
- [x] Code coverage flow: **114/114 L2 PASS** (**58 BPU + 56 ISA**, data commit `6382ef0`/HEAD `89154fe`+`c31.patch`, 2m12s): C31 IRQ tests closed **+23 RTL line (IPIC +14, CSR +9), +28 branch (IPIC +17, CSR +11), +25 expr (IPIC +4, CSR +14, EXU +7), +283 toggle** (`uncovered.txt` sha256 `22d4aa32…`); исторически 5 тестов цикла 4/5 — 1 line + 1 branch в `scr1_pipe_idu.sv`; 2 теста цикла 6 — +17 toggle overall / +11 в scope — §4.6.3; [`code_coverage.md`](code_coverage.md)
- [x] BPU line 95.35 / branch 95.12 / expr 92.45 handled (waiver candidates для unreachable); **toggle BPU 49.70%**, IFU 74.71%, **EXU expr 81.91% / toggle 76.81%**, **scope expr 87.00% / toggle 64.78%** — §4.6.3
- [ ] **CG-09 31/34** config-matrix merged (13 конфигов: all-on + off CFG-02..08; закрыты 5 off-CP + 6 достижимых cross; 3 structural cross — proposed waivers, **не одобрены**; default-run 12/34) — §4.6.2, §3.6
- [ ] **Code-coverage targets §5.3**: BPU toggle **49.70%** < 90%; IFU 94.57/93.79/90.35/74.71; EXU 91.21/88.00/81.91/76.81; scope 93.36/91.96/87.00/64.78 — не met; 114/114 (58 BPU + 56 ISA) — §4.6.3
- [ ] **FSM coverage не измерен** (Verilator 5.055 internal error); **MC/DC не измерен** — §4.6.3
- [ ] **Waiver/exclusion-файл не утверждён** (кандидаты перечислены, approval нет) — §4.6.3, §5.3
- [x] **CFG-14** (4-state xsim) выполнен: `run_x4.sh` all-on **64/64**, X-монитор, 57/58 тестов (`bpu_stress` исключён), 117 007 instr, 145 099 cycles, 1 437 492 X-check, xfail=0 — §4.6.1, [`x4_xcheck.md`](x4_xcheck.md); **CFG-15** — 6 directed на комбинацию (не полный 55/ISA; по плану §9.1 — build+smoke+directed)
- [ ] **P09 full** deferred — §4.5

**Итог M6: PARTIAL.** C31-baseline re-run на 58-тестовом наборе выполнен (matrix 52/52 конфигурации, CFG-01/02/09/12 58/58, CFG-13 28/28; CG-09 13/13 PASS, merged 31/34; codecov 114/114; X-sweep 64/64; dmem 348/348, imem 345/348). Code-coverage targets не закрыты (BPU toggle 49.70%; EXU expr/toggle и scope expr/toggle улучшены C31, но цели не met); CG-09 config-matrix merged 31/34 (3 structural proposed waivers не одобрены; default-run 12/34); waivers/exclusions не утверждены.

## M7 — Release sign-off (OPEN)

- [x] Отчёт [`verification_report.md`](verification_report.md) и checklist подготовлены — §4.7
- [x] A-02/F18 recorded; **C31/OI-03 Integrated/Closed (P2; baseline 58 тестов/72 прогона; A-03 update — SIM/IPIC IRQ generation в baseline)**; OI-09 future — §5.4
- [ ] **CO-01 owner sign-off** — **pending** (Rev. 1.0 approval не покрывает CO-01; план §0.2/§0.2.1)
- [ ] **Approve/close 138 proposed waivers + close 117 remaining** или change order по M2-цели — §4.2.1, §7.4(b)
- [ ] **M4 disposition** (default sizes/4-state/unbounded/FV-016/FV-014/assumptions; FV-010/EXU-side bounded) или approved waiver — §7.4(c)
- [ ] **M6 disposition** (code-coverage targets/exclusions, FSM/MC/DC, CG-09, CFG-14) или approved waiver — §7.4(d)
- [ ] **Combined D-01+D-02 fix A + recovery (`bpu_steer_rvc_misfetch` + special `bpu_overlap_rvi_imemwait0`) — пакет для owner, не применён:** `scr1/bpd_docs/proposals/{COMBINED.md,RECOVERY.md,combined*.patch,rec_special.patch,rec_new/}`, worktrees `/home/toast/pvo_combined`, `/home/toast/pvo_rec`; **55-набор без recovery** — L2 55/55, **imem 330/330**, dmem 330/330, core 69/69, coverage **704/962**, score **85.7401**, 138/120, adjusted 85.44%; потеряно 3 бина; **с recovery** — **56 тестов / 71 прогон**, L2 **56/56**, imem **336/336**, core **71/71** (0 errors/SVA/mismatch), coverage **707/962 (73.49%)**, score **85.8847**, **138 waivers / 117 remaining**, adjusted **85.80%**; `bpu_steer_rvc_misfetch` легален и PASS на baseline и combined (2 contract-бина: `cond_rvc|steer_misfetch`, `steer_misfetch×p2`), `q0|h1` — special (hit=5); новых waivers не нужно; 58-набор (+3 SMC) — L2 58/58, imem 348/348, core 72/72, X 64/64, coverage 704/962; в минимальном 56/71 варианте X4 63/66, dmem 336/354, matrix/codecov 56 отдельно не перезапускались (исторические); full integrated на C31-baseline 62/77 — см. ниже (pre-C31 59/74 historical); formal combined covers 17/17, mut 2/2/7/7; **M5 fixed-RTL PASS: `lfsr` 52091→51598, `mix` 26560→26049, `stress` 356361→352611; P01–P05 agg −20.32→−20.67%, +stress −23.98→−24.60%, IPC 0.775/0.825, MPKI/accuracy неизменны; `performance.md` §4a, при принятии заменить §4/claims**; `bpu_smc_rvc_p1` не интегрировать; **full integrated package на C31-baseline (`integrated_c31.patch`, `INTEGRATED_C31.md`) проверен end-to-end:** **62 теста / 77 прогонов / 67 hex**, L2 **62/62**, imem **372/372**, dmem **372/372**, ISA 56/56, core **77/77**, X **69/69** (+L1 130/0), matrix **52/52** (CFG-01/02/09/12 62/62, CFG-13 **30/30**), CG-09 13/13 (31/34), codecov **118/118** (BPU 95.45/95.24/92.86/50.16, IFU 94.57/93.79/90.35/74.73, EXU 91.21/88.00/82.11/76.83, scope 93.39/91.99/87.12/64.99), 707/962/85.8847/138/117/85.80%; optional `-a` **78/78 → 710/962/86.0599/CG-10 44/136/114 remaining/86.17%**; formal PASSED; **pre-C31 `integrated_full.patch` 59/74 — historical** — §5.1, `proposals/INTEGRATED_C31.md`, R11/R12
- [ ] **M3 closure** (**D-01/OI-11 baseline RTL fix/decision** — проверенный proposal фикса `scr1/bpd_docs/proposals/d01fix.patch` не применён: owner принимает RTL fix + contract change (safe & `~entered_high`; RM/A-012/A-037/FV-007/FV-014) + coverage re-baseline (−3 бина на 53-наборе; 58-набор/waivers пересчитать) + re-run, либо решение/waiver; **C31/OI-03 (P2) — интегрирован/закрыт** (baseline 58/72, 707/962 (+0 бинов)); **D-02/OI-13** — проверенный proposal фикса A (flush/invalidate BTB на `fence.i`) доступен (не применён): owner принимает RTL fix A + обязательное обновление UVM-модели `btb_flush` + формальные harness + опциональные регрессии `bpu_smc_btb*` (combined с D-01: L2 58/core 72/X 64, imem 348/348, coverage 704/962; `bpu_smc_rvc_p1` не интегрировать) или EXU target compare (закрывает и FV-016 limitation), либо scope decision/waiver/SMC scope-решение; **combined D-01+D-02 A + recovery (`bpu_steer_rvc_misfetch` + special `q0|h1`): 707/962/138/117, 56 тестов/71 прогон, 85.8847/85.80%, imem 336/336, core 71/71; 55-set без recovery — 704/962/138/120; 58-set (+3 SMC) — 58/58/348/348/72/72/X64, coverage 704/962; в минимальном 56/71 варианте X4 63/66, dmem 336/354, matrix/codecov 56 отдельно не перезапускались; full integrated на C31-baseline 62/77: 707/962/85.8847/138/117/85.80%, L2 62/62, imem 372/372, dmem 372/372, X 69/69 (+L1 130/0), matrix 52/52 (CFG-01/02/09/12 62/62, CFG-13 30/30); pre-C31 59/74 historical, CG-09 13/13 (31/34), codecov 115/115, formal PASSED, M5 fixed-RTL PASS (`lfsr` 51598, `mix` 26049, `stress` 352611; P01–P05 −20.67%, +stress −24.60%; `performance.md` §4a; при принятии заменить §4/claims)**; B10 (validated proposal `proposals/b10.patch`, не интегрирован)/формальный 4-state/RAS flush; C29/CFG-14/I-side/A-028/A-035/C31 закрыты) или scope decision — §7.4(e)
- [ ] **Final clean-tree regression** на release commit (после fix/decision **D-01/OI-11** и **D-02/OI-13**; на C31-baseline full integrated **проверен** (`integrated_c31.patch`): **62 теста / 77 прогонов / 67 hex**; `bpu_smc_btb*` PASS, new test `bpu_steer_rvc_misfetch`): L2 **62/62** (минимальный 56/56 без SMC-регрессий; прототип `bpu_smc_rvc_p1` не интегрировать), 56/56 ISA, dmem **372/372** (56-set 336/336), imem **372/372**, 52/52 config (62/62; CFG-13 30/30; 56-set 56/56), codecov **118/118** (62 BPU+56 ISA; 56-set 112), X-sweep **69/69** (+L1 130/0; 56-set 63/66), **77-run** coverage **707/962** (138/117, adjusted 85.80%; optional `-a` 78 → **710/962/86.0599/CG-10 44/136/114/86.17%**; минимальный 71-run и 55-set без recovery — 704/962/138/120), formal + contract block, M5 fixed-RTL PASS (`lfsr` 51598, `mix` 26049, `stress` 352611; P01–P05 −20.67%, +stress −24.60%; `performance.md` §4a; при принятии заменить §4/claims); исторический pre-C31 full integrated **59/74** — L2 59/59, imem 354/354, X 66/66, codecov 115/115, CFG-13 27/27 (`INTEGRATED.md`) — §7.4(f)
- [ ] **Report review** + baseline документов на release-хеше (OI-05/OI-10 обновлены; D-01/OI-11 fix/decision) — §7.4(g), §5.5

**Итог M7: OPEN. Sign-off recommendation: DO NOT SIGN OFF.**

---

## Open waivers / remaining / approvals

| Пункт | Кол-во / статус | Кто утверждает | Evidence |
|---|---|---|---|
| Proposed functional waivers | **138** (130 цикла 1 — вкл. 1 валидный `x_rvc_pc1_class`; 3 structural CG-09 cross; 2 CG-06 q0 head-redirect; 3 CG-04 W1/W2), не одобрены | verification lead + design owner (§5.5/§12.3) | [`bp_coverage.md`](../tb/uvm/bp/docs/tb/bp_coverage.md) |
| Remaining functional bins | **117** default 72-прогон (CG-04 1, 06 1, 08 1, 09 19, 10 95; CG-01/02/03/05/07/11/12/13 — 0); CG-09 config-matrix merged: 0 reachable remaining (3 structural → proposed waivers). **3 remaining-кандидата в waiver (не proposed; D-02/SMC):** CG-04 `rvc×p1×rviun_straddle` (SMC-прототип не интегрирован; зависит от stale BTB), CG-06 `steer_misfetch×halfword` (SMC не снимает — stored/head BHT index совпадают), CG-08 `imem×yes` (timing invariant) | lead / тестировщики / design owner | [`bp_coverage.md`](../tb/uvm/bp/docs/tb/bp_coverage.md) |
| OI-12 / cycle-6 directed-тесты | **Integrated (historical pre-C31):** `bpu_straddle_pair`, `bpu_misfetch_q4` (3 бина закрыты; 117 remaining; 138 waivers без изменений; текущая baseline 58 тестов/72 прогона = 55 cycle-6 + 3 C31 IRQ) | closed | [`bp_coverage.md`](../tb/uvm/bp/docs/tb/bp_coverage.md) |
| Code-coverage exclusions/waivers | не оформлены/не утверждены | lead + design owner | [`code_coverage.md`](code_coverage.md) |
| **D-02/OI-13 (S2; S1 если SMC продукт, OPEN)** | **подтверждённый дефект baseline RTL:** SMC + `fence.i` stale BTB target (direct JAL/cond/RVC-low; EXU не сравнивает BTB target — FV-016 limitation); CFG-02 PASS, CFG-01/06/15-03/15-21/15-22 FAIL; минимальный репро `scr1/bpd_docs/proposals/smc_diag/bpu_smc_btb` (L2 mismatch); RTL не исправлялся; диагностические `bpu_smc_btb*` не в default; SMC-прототип `bpu_smc_rvc_p1` не интегрирован; **проверенный proposal фикса A** (flush BTB на `fence.i`): L2 58/58, imem 345/348 (D-01), core 72/72, coverage 707/962, X 64/64, formal covers17/17, SMC diag 3/3 PASS на 6 CFG; `bpu_smc_rvc_p1` hit=0/+0 — не интегрировать; 3 регрессии `bpu_smc_btb*` опционально (L2 58/core 72/X 64); UVM-модель `btb_flush` обязательна | design owner (принять fix A + model/regressions или EXU target compare; SMC scope/severity) + lead | [`verification_report.md`](verification_report.md) §5.1; `scr1/bpd_docs/proposals/SMC_FINDINGS.md` |
| **D-01/OI-11 (S2, OPEN)** | **подтверждённый дефект baseline RTL:** safe-class BTB steer не подавляется при `entered_high=1` под I-side wait (`scr1_pipe_ifu.sv:1059`); `bpu_overlap_rvi` 3/6 imem FAIL, imem **345/348** (affected tests = `bpu_overlap_rvi` only; новые `bpu_straddle_pair`/`bpu_misfetch_q4` проходят все 6); BPU-off CFG-02 PASS; RTL не исправлялся. **Проверенный proposal фикса** (`scr1/bpd_docs/proposals/d01fix.patch`; не применён): 53-набор L2 53/53/imem 318/318/core 67/67/X 59/59/formal covers17/17+mut2/2; contract change (RM/A-012/A-037/FV-007/FV-014; safe & `~entered_high`) + coverage −3 бина (701/962) требуют owner/change order + re-baseline | design owner (fix baseline RTL) + lead | [`verification_report.md`](verification_report.md) §5.1; `scr1/bpd_docs/proposals/D01_FIX.md`; `scr1/bpd_docs/proposals/D01_FIX.md` |
| CFG-12 queue-2 performance limitation | waiver candidate, не одобрен | lead + design owner | [`config_matrix.md`](config_matrix.md) §3.5 |
| CO-01 owner approval | **pending** | project owner | [`verification_plan.md`](verification_plan.md) §0.2.1 |
| A-05/OI-09 RAS flush | accepted limitation (записано) | design owner | [`verification_plan.md`](verification_plan.md) §2.8 |
| F18/A-02/OI-02 | excluded/recorded | design owner | [`verification_plan.md`](verification_plan.md) §2.8 |
| OI-03 interrupts | **Integrated / Closed (P2)** — `proposals/c31.patch` применён (ISS IRQ + 3 теста `bpu_irq_soft/ext/timer`); baseline 58 тестов/72 прогона: L2 58/58, ISA 56/56, core 72/72, 707/962 (+0), X 64/64, CFG-13 28/28, codecov 114/114; IPIC/timing caveat; A-03 update — SIM/IPIC IRQ generation в baseline | closed (lead/verification) | [`verification_plan.md`](verification_plan.md) §14, [`verification_report.md`](verification_report.md) §5.1, `C31INT_REPORT.md` |
| B10 trace replay | validated proposal `proposals/b10.patch`/`B10.md` (P2; не интегрирован): core `+BP_TRACE` + L1 `bp_trace_replay`, replay PASS, negative controls FAIL, full all-on, +0 bins | verification | [`environment.md`](../tb/uvm/bp/docs/environment.md); [`verification_report.md`](verification_report.md) §5.1 |

---

## Что нужно для перевода пунктов в `[x]`

1. **M2:** approve/отклонить 138 waivers (с обоснованиями и expiry) + закрыть **117 remaining**
   **или** выпустить change order с пересмотренной целью; подтвердить метрику (бины vs Score);
   3 remaining-кандидата в waiver/решение владельца (`rvc×p1×rviun_straddle`,
   `steer_misfetch×halfword`, `imem×yes`; D-02/SMC: `rvc×p1` — прототип не интегрирован;
   `halfword` SMC не снимает; `imem` timing invariant).
2. **M3:** C29/CFG-14 (4-state sim), I-side wait для 57/58, A-028/A-035 и **C31/OI-03 (IRQ) интегрированы/закрыты**; **D-01/OI-11 — проверенный proposal фикса доступен (не применён): owner должен принять RTL fix + contract change (safe & `~entered_high`; RM/A-012/A-037/FV-007/FV-014) + re-baseline coverage (−3 бина на 53-наборе) / 58-набор и полный re-run, либо дать решение/waiver**; **D-02/OI-13 — проверенный proposal фикса A доступен (не применён): owner должен принять flush/invalidate BTB на `fence.i` + обязательное обновление UVM-модели `btb_flush` + формальные harness + опциональные регрессии `bpu_smc_btb*` (на C31-baseline full integrated проверен: 62/77, `integrated_c31.patch`; `bpu_smc_rvc_p1` не интегрировать) или EXU target compare (закрывает и FV-016 limitation), либо scope decision/waiver/SMC scope (S1 если SMC продукт)**; B10 — validated proposal (`proposals/b10.patch`) — интеграция/scope decision; формальный 4-state (FV-012) и RAS flush остаются. Cycle 6 интегрировал `bpu_straddle_pair`/`bpu_misfetch_q4` (3 бина закрыты; 117 remaining; 138 waivers без изменений); C31 интегрировал `bpu_irq_soft/ext/timer` (+0 бинов).
3. **M4:** FV-010/FV-016(EXU)/EXU-side FV-009/F-018/F-019 — bounded PASS (depth 4/5, covers 32/32, mut 7/7); FV-014 расширено (covers 17/17, mut 2/2); доказать default sizes или дать параметрический аргумент; **FV-016 — owner decision/waiver (limitation); FV-014 unbounded/GSHARE**; 4-state X; обосновать bound/unbounded; утвердить A-env-1..7/A-exu-1..5.
4. **M5:** одобрить CFG-12 waiver/decision; зафиксировать P06/P07 out и P09 partial.
5. **M6:** закрыть toggle/IFU/EXU gaps или утвердить exclusions; измерить FSM (xsim `-cc`) и
   MC/DC; закрыть CG-09 (guarded taps) или waiver; CFG-14 выполнен (4-state sim).
6. **M7:** owner sign-off CO-01; финальный clean-tree regression на release commit; review
   отчёта/checklist; OI-05/OI-10 обновлены, отчёт/checklist закоммичены (`eddb118`/`b15de4d`);
   заbaseline-ить документы на release-хеше.

**Итог: NOT SIGNED OFF.** Отчёт и checklist фиксируют фактическое состояние; sign-off
рекомендуется отложить до выполнения условий (a)–(g) отчёта §7.4.
