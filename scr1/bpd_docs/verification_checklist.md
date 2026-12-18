# SCR1 BPU — Verification Sign-off Checklist (M7)

| | |
|---|---|
| **Plan** | [`verification_plan.md`](verification_plan.md) Rev. 1.1 (CO-01), §12.1–12.3 |
| **Report** | [`verification_report.md`](verification_report.md) |
| **Baseline / commit** | `bpd@8b25359` / data/verification commit `2a91266` (M6 re-run `9232b25`; I-side `1d5d84d`; X-sweep fix `5312897`; формальный EXU `e733db5`; RTL `scr1/src/**` не изменён); отчёт/checklist обновлены следующим коммитом |
| **Дата** | 2026-12-18 |
| **Статус** | **NOT SIGNED OFF — DO NOT SIGN OFF** |

Обозначения: `[x]` — критерий выполнен (с указанным evidence); `[ ]` — не выполнен / выполнен
частично (см. gap). «MET/PARTIAL/OPEN» — итог по разделу. Разделы отчёта указаны как `§`.

---

## M2 — Block-level closure (OPEN)

- [x] L1 leaf env: `bp_smoke` (2 568 проверок), `bp_sva_directed` (2 967 проверок), 0 mismatches — §4.1; [`environment.md`](../tb/uvm/bp/docs/environment.md)
- [x] L1 directed B02–B04/B07/B09 и random B11 (SEED=1..4) PASS; B12 1M: 12 355 091 проверка, 0 mismatches — §4.1; [`bp_tests.md`](../tb/uvm/bp/docs/tb/bp_tests.md)
- [x] Core predictor harness: 0 mismatches на обязательных программах; RM-01 сверяет BHT/BTB/IBTB/RAS, head, steer, redirect — §4.1; [`bp_pred_harness.md`](../tb/uvm/bp/docs/tb/bp_pred_harness.md)
- [x] SVA 36/36 ID реализованы, 0 failures в обязательных прогонах; A-016 `bpu_misfetch` hits=1 — §4.2.2; [`assertions.md`](../tb/uvm/bp/docs/assertions.md)
- [ ] **Functional coverage 100% бинов или одобренные waivers**: 704/962 = 73.18% (adjusted 704/824 = 85.4%); 138 proposed waivers **не одобрены** (130 цикла 1 — вкл. 1 валидный `x_rvc_pc1_class` после отзыва 5-бин обоснования; 3 structural CG-09 cross; 2 CG-06 q0 head-redirect; 3 CG-04 W1/W2); 120 remaining (default 67-прогон) — §4.2.1; [`bp_coverage.md`](../tb/uvm/bp/docs/tb/bp_coverage.md)
- [ ] **M2-цель ≥95% (CG-01..07, 09, 11..13)**: CG-01/CG-13 = 100% при принятии 5+3 waivers; CG-05 100% (8 waivers), CG-07 100% (6 waivers), CG-11 100% (5 waivers, 20/25), **CG-12 13/13 = 100%**; **CG-02 100% (77/77, 15 waivers)**, **CG-03 100% (122/122, 59 waivers)**, **CG-04 95.5% (64/67, 7 waivers)**, **CG-06 97.9% (95/97, 25 waivers)**, CG-08 97.3% (вне M2), CG-10 30.1% (вне M2; `-a` 44/136; off-union 59/136 = `-a` 68 on + 8 off, off-only 25/136, default 67 on + 8 off = 57/136), CG-09 38.7% default-run / **31/34 = 91.2% config-matrix merged** (31/31 = 100% при 3 structural waivers) — ниже 95% только CG-09 default-run — §4.2.1, §4.6.2
- [ ] **Определить метрику M2** (Score vs бины): по xcrg Score ≥95% только CG-13 (95.62; CG-07 94.64); по бинам adjusted ≥95% при принятии waivers — CG-01/02/03/04/05/07/11/12/13 (CG-12 без waivers); нужно решение lead/owner — §4.2.1, §5.5

**Итог M2: OPEN.** Закрыть 120 remaining и/или approve 138 waivers, либо change order по цели.
CG-09 config-matrix merged 31/34 (0 reachable remaining; 3 structural — proposed waivers), но
waivers не одобрены, остальные CG и общий remaining не закрыты.

## M3 — Core-level functional closure (PARTIAL)

- [x] L2 BPU: **53/53 PASS** full-trap (`FULL_TRAPS=1`), **53/53 memory images** (1 MiB) — §4.3; [`environment.md`](../tb/uvm/bp/docs/environment.md)
- [x] Состав: 41 рукописных (13 базовых + 3 extra + 13 coverage-directed цикла 1 + 7 directed цикла 2 + 4 directed цикла 4 + `bpu_overlap_rvi` цикла 5) + 12 random — §4.3; [`test_conditions.md`](../tb/uvm/bp/docs/test_conditions.md)
- [x] ISA: **56/56 PASS**, 14 592 инструкции, 68 trap-записей, 0 mismatches, 56/56 memory — §4.3; [`isa_tests.md`](isa_tests.md)
- [x] Wait-state sweep: **dmem 318/318 PASS** (6×53), **imem 288/288** (6×48 на 48-наборе) + **imem 24/24** (6×4 новых теста цикла 4), full-trap + memory; I-side TB `imem_hready` fix (`1d5d84d`) — §4.3
- [x] A-016 `bpu_misfetch` hits=1; A-035 directed gap закрыт (`bpu_rvclo_odd`, `A035[unaligned]=1`); B12 1M PASS (12 355 091) — §4.2.2, §4.3
- [x] Core UVM coverage-прогон: **67/67 PASS** (0 UVM errors, 0 SVA failures, 0 mismatches; 704/962, score 85.799) — §4.3
- [x] **C29 / CFG-14 / TP-057** — X-injection sweep `run_x4.sh` (per-run `xsim.dir`, plusarg-гейт): L1 130/0, core all-on 54/54 (47/48 тестов на 48-наборе, `bpu_stress` исключён; сейчас 53 теста, X-sweep не перезапускался), X-монитор `xfail=0` — [`x4_xcheck.md`](x4_xcheck.md)
- [ ] **C31 / B10** — interrupts (OI-03, P2); trace replay (P2, не реализован) — §4.3, §6.2
- [x] **IMEM wait-state в core** — работает после TB `imem_hready` fix; `+IMEM_STALL` PASS, `req_no_ack>0`; L2 imem 288/288 (+24/24 на новых тестах) — §4.3
- [x] **A-028 hold-ветка** — exercised (I-side wait; `req_no_ack>0`: `bpu_safe` 473, `bpu_ras` 136/124, burst 14604; fails=0; свойство допускает next-cycle redirect/stop) — §4.2.2
- [ ] **4-state X формально не доказан** (formal 2-state; FV-012) — §4.2.2, §4.4 (A-035/A-028 закрыты)
- [ ] **RAS flush** — принятое ограничение A-05/OI-09 (не дефект; зафиксировать в release notes) — §4.3, §5.3

**Итог M3: PARTIAL.** Функциональное ядро, C29/CFG-14 (4-state симуляция), I-side wait-state, A-028/A-035 закрыты; остаются C31/B10, формальный 4-state (FV-012), RAS flush.

## M4 — Formal closure (OPEN)

- [x] FV-001..006, FV-013 **PROVEN unbounded** на малых конфигурациях (BHT16/BTB8/IBTB8; RAS P_DEPTH=2/4/8; P_DEPTH=2 — артефакт Yosys) — §4.4; [`formal/REPORT.md`](formal/REPORT.md)
- [x] LEAF covers 39/39; мутации 4/4 CAUGHT; IFU covers 13/13 на depth 10 (~301 с) — §4.4
- [x] Target IFU FV-007/008/009(IFU)/011/014 **BOUNDED PASS depth 6..10** (A-env-1..7) — §4.4
- [x] Depth-8 контрпример закрыт как artifact (A-env-7); дефект target baseline не подтверждён; F18 counterexample — excluded config (A-02/OI-02) — §4.4, §5.2
- [x] FV-012 partial: leaf reset PROVEN (2-state) + IFU reset bounded + EXU reset bounded — §4.4
- [x] **FV-010** (EXU/training) — **BOUNDED PASS** (EXU harness BMC depth 4/5; covers 29/29; 5/5 mutations; не unbounded) — §4.4; [`formal/REPORT.md`](formal/REPORT.md)
- [x] **EXU-сторона FV-009 / F-018 / F-019** — BOUNDED PASS depth 4/5 (redirect/mispredict/priority, recovery, trap training suppression; IRQ/retire nuance recorded) — §4.4
- [ ] **default sizes** BHT 1024 / BTB 256 / IBTB 64 (малые конфигурации, таймауты z3); параметрический аргумент — §4.4
- [ ] **FV-014 safe-class**; **FV-016 target-mismatch** direct-BTB; 4-state X formal; unbounded/k-induction для IFU/EXU или обоснование bound — §4.4
- [ ] **Approval assumptions** A-env-1..7 / A-exu-1..5 на ревью — §4.4

**Итог M4: OPEN.** FV-010/EXU-side закрыты bounded; default sizes, unbounded, 4-state, FV-016/F-014 и утверждение assumptions остаются — M4 sign-off не готов.

## M5 — Performance closure (MET in-scope)

- [x] P01–P05 + P08 + `bpu_stress`: Δcycles **−20.32%** (P01–P05), **−23.98%** (+stress); IPC 0.615→0.771; MPKI 61.8; direction accuracy 77.3% vs 29.6% always-NT; 7/7 workload'ов быстрее — §4.5; [`performance.md`](performance.md)
- [x] P08 BPU-off: build-local 7 макросов, repo RTL не тронут; RVFI/memory/ISS идентичны; детерминизм — §4.5
- [x] CFG-09 (128/64/64/4) == CFG-01 на 7 microbenchmark (sweet spot) — §4.6.1
- [x] Claims `bpd_docs/` честно помечены как не воспроизведённые/не подтверждённые (Embench −5.38/−6.32%, 87.9%, BHT4096 −2.9%) — §4.5
- [ ] **CFG-12 queue-2** (+14.61% vs CFG-02 на p05_lfsr; против CFG-Q2OFF all agg −16.38%) — waiver/decision не одобрены — §4.6.1, §5.3
- [ ] **P06/P07** out/deferred; **P09 full** deferred (M6 micro sweep — partial); **CG-10** 41/136 в default 67-прогоне (`-a` stress 44/136; off-union 59/136 = `-a` 68 on + 8 off, off-only 25/136, default 67 on + 8 off = 57/136; 24 бина CoreMark/Embench out-of-scope, 51 per-workload cross — другой CFG/P09) — §4.5

**Итог M5: MET (in-scope).** CFG-12 decision и P09-оговорка — открыты.

## M6 — Coverage closure (PARTIAL)

- [x] Config matrix **52/52 build+smoke PASS** (48-test re-run `9232b25`): CFG-01/02/09/12 — 48/48, CFG-13 — 24/24 RVC-free, прочие — 10/10, 37 комбинаций — 6/6; CFG-RAS8/Q2OFF — 10/10; stream идентичен; micro_bad=0; CFG-16 excluded (F18) — §4.6.1; [`config_matrix.md`](config_matrix.md)
- [x] CFG-12 queue2 anomaly триажирована (queue-depth effect, не BPU-регрессия) — §4.6.1
- [x] Code coverage flow: **104/104 L2 PASS** (48 BPU на момент re-run `9232b25` + 56 ISA; циклы 4–5 — +5 тестов, сейчас 53 BPU-теста, codecov не перезапускался) — §4.6.3; [`code_coverage.md`](code_coverage.md)
- [x] BPU line 95.35 / branch 95.12 / expr 92.45 handled (waiver candidates для unreachable); IFU/EXU/BPU+IFU+EXU числа зафиксированы — §4.6.3
- [ ] **CG-09 31/34** config-matrix merged (13 конфигов: all-on + off CFG-02..08; закрыты 5 off-CP + 6 достижимых cross; 3 structural cross — proposed waivers, **не одобрены**; default-run 12/34) — §4.6.2, §3.6
- [ ] **Code-coverage targets §5.3**: BPU toggle **49.10%** < 90%; IFU 94.57/93.79/90.35/74.51; EXU 91.21/88.00/79.43/76.39 — не met; 104/104 (48 BPU на момент re-run `9232b25` + 56 ISA; циклы 4–5: сейчас 53 BPU-теста, codecov не перезапускался) — §4.6.3
- [ ] **FSM coverage не измерен** (Verilator 5.055 internal error); **MC/DC не измерен** — §4.6.3
- [ ] **Waiver/exclusion-файл не утверждён** (кандидаты перечислены, approval нет) — §4.6.3, §5.3
- [x] **CFG-14** (4-state xsim) выполнен: `run_x4.sh` all-on 54/54, X-монитор, 47/48 тестов на 48-тестовом наборе (`bpu_stress` исключён; циклы 4–5 не перезапускали X-sweep; сейчас 53 теста) — §4.6.1, [`x4_xcheck.md`](x4_xcheck.md); **CFG-15** — 6 directed на комбинацию (не полный 48/ISA; по плану §9.1 — build+smoke+directed)
- [ ] **P09 full** deferred — §4.5

**Итог M6: PARTIAL.** Code-coverage targets не закрыты; CG-09 config-matrix merged 31/34
(3 structural proposed waivers не одобрены; default-run 12/34); waivers/exclusions не утверждены.

## M7 — Release sign-off (OPEN)

- [x] Отчёт [`verification_report.md`](verification_report.md) и checklist подготовлены — §4.7
- [x] A-02/F18 recorded; OI-03 open; OI-09 future — §5.4
- [ ] **CO-01 owner sign-off** — **pending** (Rev. 1.0 approval не покрывает CO-01; план §0.2/§0.2.1)
- [ ] **Approve/close 138 proposed waivers + close 120 remaining** или change order по M2-цели — §4.2.1, §7.4(b)
- [ ] **M4 disposition** (default sizes/4-state/unbounded/FV-016/FV-014/assumptions; FV-010/EXU-side bounded) или approved waiver — §7.4(c)
- [ ] **M6 disposition** (code-coverage targets/exclusions, FSM/MC/DC, CG-09, CFG-14) или approved waiver — §7.4(d)
- [ ] **M3 closure** (C31/B10/формальный 4-state/RAS flush; C29/CFG-14/I-side/A-028/A-035 закрыты) или scope decision — §7.4(e)
- [ ] **Final clean-tree regression** на release commit (53/53 L2, 56/56 ISA, dmem 318 + imem 288 + 24, 52/52 config на 48-наборе, 104/104 на 48-наборе, 67-run coverage 704/962, formal, codecov) — §7.4(f)
- [ ] **Report review** + baseline документов на release-хеше (OI-05/OI-10 обновлены) — §7.4(g), §5.5

**Итог M7: OPEN. Sign-off recommendation: DO NOT SIGN OFF.**

---

## Open waivers / remaining / approvals

| Пункт | Кол-во / статус | Кто утверждает | Evidence |
|---|---|---|---|
| Proposed functional waivers | **138** (130 цикла 1 — вкл. 1 валидный `x_rvc_pc1_class`; 3 structural CG-09 cross; 2 CG-06 q0 head-redirect; 3 CG-04 W1/W2), не одобрены | verification lead + design owner (§5.5/§12.3) | [`bp_coverage.md`](../tb/uvm/bp/docs/tb/bp_coverage.md) |
| Remaining functional bins | **120** default 67-прогон (CG-02 0, 03 0, 04 3, 06 2, 08 1, 09 19, 10 95, 12 0; CG-01/05/07/11/12 — 0); CG-09 config-matrix merged: 0 reachable remaining (3 structural → proposed waivers) | lead / тестировщики | [`bp_coverage.md`](../tb/uvm/bp/docs/tb/bp_coverage.md) |
| Code-coverage exclusions/waivers | не оформлены/не утверждены | lead + design owner | [`code_coverage.md`](code_coverage.md) |
| CFG-12 queue-2 performance limitation | waiver candidate, не одобрен | lead + design owner | [`config_matrix.md`](config_matrix.md) §3.5 |
| CO-01 owner approval | **pending** | project owner | [`verification_plan.md`](verification_plan.md) §0.2.1 |
| A-05/OI-09 RAS flush | accepted limitation (записано) | design owner | [`verification_plan.md`](verification_plan.md) §2.8 |
| F18/A-02/OI-02 | excluded/recorded | design owner | [`verification_plan.md`](verification_plan.md) §2.8 |
| OI-03 interrupts | open (P2) | verification | [`verification_plan.md`](verification_plan.md) §14 |
| B10 trace replay | not implemented (P2) | verification | [`environment.md`](../tb/uvm/bp/docs/environment.md) |

---

## Что нужно для перевода пунктов в `[x]`

1. **M2:** approve/отклонить 138 waivers (с обоснованиями и expiry) + закрыть 120 remaining
   **или** выпустить change order с пересмотренной целью; подтвердить метрику (бины vs Score).
2. **M3:** C29/CFG-14 (4-state sim), I-side wait и A-028/A-035 закрыты; по C31/B10 — scope
   decision или закрытие; формальный 4-state (FV-012) и RAS flush остаются.
3. **M4:** FV-010 и EXU-side FV-009/F-018/F-019 — bounded PASS (depth 4/5); доказать default
   sizes или дать параметрический аргумент; закрыть FV-014 safe-class, FV-016 target-mismatch,
   4-state X; обосновать bound/unbounded; утвердить A-env-1..7/A-exu-1..5.
4. **M5:** одобрить CFG-12 waiver/decision; зафиксировать P06/P07 out и P09 partial.
5. **M6:** закрыть toggle/IFU/EXU gaps или утвердить exclusions; измерить FSM (xsim `-cc`) и
   MC/DC; закрыть CG-09 (guarded taps) или waiver; CFG-14 выполнен (4-state sim).
6. **M7:** owner sign-off CO-01; финальный clean-tree regression на release commit; review
   отчёта/checklist; OI-05/OI-10 обновлены, отчёт/checklist закоммичены (`eddb118`/`b15de4d`);
   заbaseline-ить документы на release-хеше.

**Итог: NOT SIGNED OFF.** Отчёт и checklist фиксируют фактическое состояние; sign-off
рекомендуется отложить до выполнения условий (a)–(g) отчёта §7.4.
