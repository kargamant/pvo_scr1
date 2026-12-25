# Owner decisions and open questions (log)

Дата: 2026-12-21. Источник: ответы владельца на вопросы по итогам раунда 21 (верификация
приостановлена; дефекты 1–3 разбираются отдельно).

## Принятые решения

| № | Вопрос | Решение владельца | Последствие для плана/статусов |
|---|---|---|---|
| 1–3 | Дефект 1 (преждевременный переход на ветку во второй половине слова), дефект 2 (самомодифицирующийся код + сброс потока инструкций), приёмка полного пакета | **Разбираем дефекты отдельно; верификация приостанавливается**; пакет пока не применяется | baseline остаётся 58 тестов / 72 прогона; `integrated_c31.patch` остаётся проверенным proposal; решения по каждому дефекту и пакету — отдельно |
| 4 | Необязательные профильные счётчики производительности (TP-071/F-026) | **Вынести** (вне области) | TP-071/F-026 profile counters — out of scope (owner 2026-12-21) |
| 5 | RM-02 / `bpsim` | **`bpsim` не нужна** (final, 2026-12-21) | RM-02 offline dropped/out of scope окончательно; cross-model RM-01↔RM-02 не заявляется; accuracy claims — ISS/RVFI, BPU-off baseline, M5 |
| 6 | Сброс RAS при сбросе потока инструкций (`fence.i`) | **Требуем проверить** | RAS flush on `fence.i` — требуется проверка/доработка (open, не ограничение) |
| 7 | Ограничения тестов прерываний (C31) | **Доработка** | C31/OI-03 — требуется доработка: векторный `mtvec`, модель `mtime`, прочие входы IPIC, NMI/debug/WFI/late-reset с ожидающим IRQ, детерминированность timing (open follow-up) |
| 8 | Внешние бенчмарки (CoreMark/Embench) и полный перебор (P06/P07/P09) | **Пока вне области** | P06/P07/P09 — out of scope (owner 2026-12-21) |
| 9 | Критерий M2 и исключения покрытия | **Нужен отдельный список; исключения стараться избегать; проверить, все ли текущие 138 нужны, и уменьшить** | Подготовить отдельный пересмотренный список исключений/waivers с обоснованием; 138 proposed не утверждены; 3 remaining-кандидата — пересмотреть |
| 10 | Покрытие кода (§5.3) | **Инструмент с FSM/MC/DC будет позже; пока используем xsim** (2026-12-21); добить покрытие тестами | **Временно (interim): xsim 2023.2 code coverage** (`xelab --cc_type sbct`: statement/branch/condition/toggle; `xcrg` отчёт; это целевой симулятор по A-07). FSM и MC/DC **не снимаются как требование** — отложены до появления инструмента позже (помечаются как deferred, не waiver). Исключения — отдельным пересмотренным/минимизированным списком; направленные тесты добавить. Текущие числа Verilator 5.055 — provisional/исторические до xsim-прогона. |
| 11 | Формальные проверки (M4) | **Требуем** (не принимаем «как есть» с bounded/малыми конфигурациями) | Требуются: доказательства штатных размеров/снятие ограничений, снятие ограничения FV-016 (EXU target compare), проверка 4-состояний (FV-012) — open work |
| 12 | Куда применять исправления RTL | **В ветку `bpd`, но только после утверждения владельцем** | RTL-фиксы не применять до явного утверждения; после утверждения — ветка `bpd` |
| 13 | Утверждение плана и язык документов | **План утверждён владельцем; закоммитить** | Plan Rev. 1.1 + CO-01 + RU copy approved 2026-12-21; `verification_plan_ru.md` committed; CO-01 owner sign-off закрыт |
| 14 | Backend (синтез/тайминг/площадь/энергопотребление) | **Нужны** | Backend-измерения обязательны для sign-off (open work) |
| 15 | Трассы для replay, `/home/toast/pvo_scr1`, отдельный файл рисков | Ответов нет | Оставить как есть: трассы не коммитить в репо; `/home/toast/pvo_scr1` не трогать; список рисков — в отчёте/чек-листе |

## Открытые вопросы после ответов

1. **Дефекты 1–3:** отдельные решения по каждому дефекту и по приёмке полного пакета
   (верификация приостановлена до разбора).
2. **Q10 — FSM/MC-DC:** инструмент с поддержкой FSM и MC/DC будет позже (решение владельца
   2026-12-21); до этого используем xsim 2023.2 (`--cc_type sbct`: statement/branch/condition/
   toggle; FSM/MC-DC не измеряются и не снимаются — deferred). При возобновлении: поднять
   xsim flow, прогнать baseline, добавить тесты, пересмотреть/сократить список исключений.
3. **Q15:** трассы для replay в репозиторий, необходимость отдельного файла исключений/рисков.

## Статус на 2026-12-21 (исторический; актуальный — запись 2026-12-25 ниже)

- Верификация приостановлена (goal paused); активные работы — разбор дефектов 1–3.
- Baseline (не изменён): C31+B10, 58 core-тестов / 72 прогона, 707/962, 85.8847, 138 proposed
  waivers / 117 remaining, L1 9/9, codecov 114/114; full package `integrated_c31.patch` —
  проверенный proposal (62/77, 707/962, 85.8847, codecov 118/118, X 69/69, matrix 52/52),
  не применён; RTL `scr1/src/**` не изменён; работа на detached HEAD поверх `origin/verif_bpd`.
- Закрыто/интегрировано: C31/OI-03 (интегрирован; требуется доработка по решению 7),
  B10/TP-063/F-026 (интегрирован/verified), TP-064/BPU-RISK-01 (RM-01 mutations; RM-02 dropped).
- Требуется (owner 2026-12-21): RAS flush check/доработка; C31 доработка; пересмотр/сокращение
  списка исключений; более сильные формальные доказательства; backend; закрытие покрытия кода
  тестами (interim xsim; инструмент для FSM/MC-DC будет позже — deferred, не waiver); финальный
  sign-off.
- **NOT READY FOR SIGN-OFF.**


## 2026-12-22 — разрешение на коммит правок в ветку `bpd`; уборка временных worktree

- Владелец разрешил закоммитить правки в ветку **`bpd`** с именами коммитов
  **`1 defect early`** и **`2 flush table`** (owner confirmation 2026-12-22).
- Сделано: `7c15546` = **`1 defect early`** (D-01/OI-11: подавление early BTB steer для
  safe/rvc_low при входе в слово со второй половины; `entered_high` для любого BTB;
  поправка на handshake в `entered_high_next`; 1 файл, +29/−22);
  `7781aa6` = **`2 flush table`** (D-02/OI-13: flush/invalidate BTB на `fence.i`; 4 файла,
  +31/−5). RTL-файлы в `bpd`/`f9eeb05` совпадают с RTL проверенного пакета (combined; diff `8b25359..bpd` +60/−27, tree `f9eeb05`==`bpd`); сам патч на старую базу не переприменялся
  (`scr1_pipe_{ifu,btb,exu,top}.sv`), автор/коммиттер `mihasik258 <miha.kuritsin@gmail.com>`,
  без co-author; `origin/bpd` обновлён (`8b25359..7781aa6`). Контрактные изменения
  (high-half entry / steerability; flush on `fence.i`) утверждены 2026-12-22.
- **Ветка верификации (`verif_bpd`/`8582d33`) пока не менялась**: тесты/модель/формальные
  стенды/скрипты/документы пакета (`integrated_c31.patch`, 62/77) в неё не переносились,
  базовый набор остаётся 58/72; перенос и финальный прогон — следующим шагом по согласованию.
- Временные worktree (`/home/toast/pvo_*`, `/tmp/*`) удалены; durable-отчёты и патчи
  сохранены в `scr1/bpd_docs/proposals/` (добавлены `C31INT_REPORT.md`, `c31int.patch`,
  `INTEGRATED_REPORT.md`, `RECOVERY_REPORT.md`, `C31_REPORT.md`, `b10int.patch`, `mut.patch`).
  Остались только `/home/toast/pvo_verif_bpd` (рабочая ветка верификации) и
  `/home/toast/pvo_scr1` (рабочий репозиторий владельца, не трогается; остаётся на старом
  `verif_bpd@ee03f65`); плюс предсуществующий `/home/toast/pvo_scr1/repo/asic_scr1_wt`
  (не BPU). Временные review-worktree (например, `pvo_review33`) создаются и удаляются по ходу ревью.

## 2026-12-25 — применение фиксов в `bpd`, интеграция collateral и чистая регрессия (снимок; дополнения — запись «2026-12-25 (2)» ниже)

- **Применено/интегрировано:** RTL-фиксы закоммичены в `bpd` (`7c15546` **`1 defect early`**,
  D-01/OI-11; `7781aa6` **`2 flush table`**, D-02/OI-13) — как разрешено owner 2026-12-22;
  контрактные изменения утверждены owner 2026-12-22 (safe/rvc_low steer только при
  `~entered_high`, A-037; BTB flush на `fence.i`). Верификационная ветка обновлена:
  `b91cee9` — merge `bpd` (RTL == `bpd@7781aa6`; `git diff origin/bpd..HEAD -- scr1/src` пуст),
  `f9eeb05` — collateral (модель `btb_flush`, A-037/A-012, формальные harness'ы,
  `bpu_smc_btb`, `bpu_smc_btb_cond`, `bpu_smc_btb_rvclo`, `bpu_steer_rvc_misfetch`,
  special `bpu_overlap_rvi_imemwait0`, скрипты). Документы обновлены: `verification_report.md`,
  `verification_plan.md`, `verification_checklist.md`, `performance.md`, этот журнал; добавлен
  durable-отчёт [`proposals/FIXINT.md`](proposals/FIXINT.md). Независимые документы пакета
  (`code_coverage.md`, `config_matrix.md`, `x4_xcheck.md`, `isa_tests.md`, `formal/REPORT.md`,
  `proposals/{README,INTEGRATED_C31,D01_FIX,D02_FIX}.md`) правятся отдельным агентом и не
  затрагивались.
- **Чистая регрессия на `f9eeb05` (2026-12-25; логи `/tmp/fixint_logs/*` — ephemeral, durable
  сводка в `proposals/FIXINT.md`):** все выполненные гейты **PASS**:
  L1 **9/9** (8 существующих + `bp_trace_replay`: 622 цикла, outputs 5927/0, scoreboard 8068/0,
  tables 1348 entries/2604+2604/0; capture PASS; negative control FAIL rc=1 `out_err=1`);
  L2 **62/62** (50 рукописных + 12 random); ISA **56/56**; dmem **372/372** (6×62);
  imem **372/372** (6×62; D-01 устранён, `bpu_overlap_rvi` 6/6); X-sweep L1 **130/0** + core
  **69/69** (58 plain + 11 special; 61 non-stress; `xfail=0`, SVA0); config matrix **52/52**
  (`failures=0`, `micro_bad=0`, `repeat_match=yes`, 206 s; CFG-01/02/09/12 62/62, CFG-13 30/30,
  CFG-15 37×6/6); CG-09 **13/13 PASS**, merged **31/34** (3 structural proposed, не одобрены);
  core coverage **77/77 PASS**, **707/962 = 73.49%**, Score **85.8847**, **138 proposed/117
  remaining**, adjusted **85.80%**, +0 бинов vs C31-baseline; optional `-a` **78/78**, 68 hex,
  **710/962 = 73.80%**, Score **86.0599**, CG-10 **44/136**, remaining 114, adjusted 86.17%;
  code coverage (Verilator 5.055, provisional) **118/118** (62 BPU + 56 ISA; BPU 95.45/95.24/
  92.86/50.16, IFU 94.57/93.79/90.35/74.73, EXU 91.21/88.00/82.11/76.83, scope 93.39/91.99/
  87.12/64.99; +1 line/+1 branch/+6 expr/+28 toggle vs C31-baseline; uncovered sha `abdb8455…`/
  `7d5f6ef2…`); formal **PASSED** bounded/small-config (leaf 59 covers, mut 4/4; EXU BMC d4/d5
  covers 32/32, mut 7/7; IFU BMC d8 covers 17/17 depth 10, mut 2/2); M5 fixed-RTL подтверждён
  CFG-01 row (`lfsr` 51598, `mix` 26049, `stress` 352611; P01–P05 −20.67%, +stress −24.60%;
  A-037 suppressed=1455/steer=30112, fails=0 в 77 coverage-логах).
- **Текущие статусы после регрессии:**
  - **D-01/OI-11 — Fixed/Closed (verified)**; **D-02/OI-13 — Fixed/Closed (verified)**.
  - **C31/OI-03** — интегрирован/закрыт P2, но **owner требует доработку** (open follow-up:
    векторный `mtvec` DUT test, модель `mtime`, прочие входы IPIC, NMI/debug/WFI/late-reset с
    pending IRQ, детерминированность timing).
  - **RAS flush на `fence.i`** — **требует проверки** (open; A-05/OI-09 сохранён).
  - **B10/TP-063/F-026** — Integrated/Verified P2; **TP-064** — Implemented/Verified (RM-01
    mutation controls); **RM-02/bpsim dropped (final)**; **TP-071/F-026 profile counters,
    P06/P07/P09 — out-of-scope** (owner 2026-12-21).
  - **M2 OPEN** (138 proposed/117 remaining; waivers не утверждены; owner требует отдельный
    пересмотренный/минимизированный список).
  - **M3 PARTIAL** (функциональные фиксы verified; closure не полон из-за C31 follow-up и
    RAS flush; formal 4-state — M4).
  - **M4 OPEN** (owner требует сильнее: штатные размеры, снять FV-016 limitation, 4-state).
  - **M5 MET** (in-scope, fixed RTL baseline).
  - **M6 PARTIAL** (Verilator provisional; interim xsim `--cc_type sbct` flow не прогнан; FSM/MC-DC
    отложены до инструмента — deferred, не waiver; waivers/exclusions не утверждены; тесты
    добить).
  - **M7 OPEN / NOT READY FOR SIGN-OFF** (backend synthesis/STA/area/power не выполнялся;
    финальная clean-tree регрессия на release commit, review и sign-off после оставшихся работ).
- **Q5/Q10** уже записаны (2026-12-21): bpsim не нужна; код-покрытие — interim xsim
  (`--cc_type sbct`), инструмент для FSM/MC-DC позже (deferred, не waiver).
- **Не делалось в этом обновлении:** backend (синтез/STA/площадь/энергопотребление) не запускался;
  xsim code-coverage flow не реализовывался; новые тесты на закрытие покрытия не добавлялись;
  C31 follow-up и RAS flush check не выполнялись; финальный sign-off не выполнялся.
  (RTL-фиксы и collateral уже закоммичены: `bpd` `7c15546`/`7781aa6`, merge `b91cee9`, collateral `f9eeb05`; это doc-обновление.)


## 2026-12-25 (2) — RAS check, xsim coverage flow, waiver review

- **Q6 RAS flush на `fence.i` — проверено (closed as verified architectural-correctness check):**
  `proposals/RAS_CHECK.md`. `fence.i` RAS не сбрасывает (`ras_flush_i=0`), stale-вершина
  используется как предсказание, но EXU сравнивает `ras_hit` и делает redirect на фактическую
  цель; профиль: `ras_miss=2`, архитектурных ошибок 0 (L2 87 instr/0 mismatches, memory identical;
  core 88 instr/0 mismatches, SVA0; poison-адреса не исполняются). RTL-фикс для корректности
  **не требуется**; optional blanket `ras_flush` проверен в копии RTL (L2 63/63, total mispredict
  не меняется, ras_miss→0/indirect+2) — **не принят**. Directed test `bpu_ras_fencei` —
  proposal (`proposals/ras_fencei_test.patch`): 63/63 L2 incl new test; в baseline пока не
  добавлен (baseline 62 теста).
- **Q9 waiver/exclusion review — отдельный пересмотренный список подготовлен (не утверждён):**
  `proposals/WAIVERS_REVIEW.md`, `WAIVERS_LIST.md` (138 бинов, 37 групп), `REMAINING_117.md`.
  0 устаревших/уже покрытых из 138; **118 keep / 11 reclassify / 9 drop→test**; рекомендация —
  **129 исключений (−9)** или **131** с 2 structural-кандидатами; tests T-1..T-4 не запускались.
  Находки: IBTB не флашится на `fence.i` → CG-13 `other×hit`/`hit×btb_wins` достижимы легальным
  SMC+fence.i (функционально безопасно; нужен тест `bpu_smc_ibtb_other` или flush IBTB);
  CG-07 `x_bht_n_btb_n` config-scoped (BHT16/BTB256); CG-11 `early×trained` rationale неверен;
  CG-04 4 бина — модельные артефакты; CG-09 3 бина — invalid-config (reclassify); CG-10 95 —
  вне M2 (24 P06/P07 + 65 P09/CFG + 3 stress + 2 delta + 1 IPC structural). Текущие
  **138 proposed / 117 remaining остаются не утверждены**; тесты T-1..T-4 — open.
- **Q10 interim xsim code coverage — flow реализован и прогнан:** `scr1/sim/run_xsim_codecov.sh`
  + `xsim_codecov_report.py`; `proposals/XSIM_COV.md` (xsimcov.patch historical). Default
  **77/77 PASS**, `-a` **78/78 PASS**; xsim SCOPE statement **94.36%**, branch **91.86%**,
  condition **93.33%**, toggle bits **6.35%** (xcrg per-file avg 34.29%) — определения xsim
  отличаются от Verilator (toggle включает биты массивов; condition ≠ MC/DC; в `scr1_pipe_ras.sv`
  xsim не инструментирует условия); BPU 92.86/94.74/100/2.77, IFU 95.80/93.44/97.96/47.44,
  EXU 93.33/88.78/71.43/51.29; RTL 66.52/55.86/45.20/14.07. **FSM/MC-DC не измеряются**
  (инструмент позже, deferred, не waiver); §5.3 targets не met; тесты на закрытие пробелов ещё
  не добавлены; Verilator 118/118 остаются отдельными provisional числами.
- **Статусы после этих работ:** D-01/D-02 Fixed/Closed (verified); RAS check completed (no RTL
  change); xsim flow done; waiver review done (pending owner approval); **M2 OPEN**; **M3 PARTIAL**
  (C31 follow-up still open; RAS check closed), **M4 OPEN** (stronger formal required),
  **M5 MET**, **M6 PARTIAL** (xsim done; FSM/MC-DC deferred; tests/waivers open), **M7 OPEN /
  NOT READY** (backend + final regression/sign-off). Открыто: C31 follow-up, formal stronger,
  waivers approval/minimized list + T-1..T-4, tests to close coverage, backend, final sign-off.


## 2026-12-25 (3) — C31 follow-up, waiver-closure tests, backend measurements

- **C31/OI-03 follow-up (owner Q7 «доработка») — scope реализован и провалидирован в изоляции
  (proposal, не в baseline):** [`proposals/C31F.md`](proposals/C31F.md), `proposals/c31f.patch`
  (9 файлов: 4 ISS/TB + 5 тестов; apply-check OK на `04e6324`). Сделано:
  `bpu_irq_vectored` (векторный `mtvec`: soft=3/timer=7/ext=11, base+4*code; sync trap→base),
  модель `mtime/mtimecmp/control/divider/time/timeh` + `bpu_irq_timer_mtime` (64-битные
  границы, `>=`, RTL-sticky; цикловой инкремент в timing-free ISS не моделируется — таймер
  останавливается для детерминизма), IPIC-модель до 16 линий + `bpu_irq_ipic` (IER/IMR/
  IINVR/IPR RW1C, level/edge, приоритет/SOI/EOI, реальный IRQ line1), `bpu_irq_wfi` (WFI
  при ожидающем локально разрешённом IRQ), `bpu_irq_reset_pending` (mid-reset 700 /
  late-reset с pending IRQ, `mip==0` после reset). **NMI в SCR1 отсутствует** (architectural
  non-feature); **debug entry/exit с pending IRQ недостижим в TB** (нет JTAG/DM-драйвера,
  `tck=0`) — limitation, не заявляется; **store→IRQ при `MIE=1`** остаётся
  микроархитектурно-зависимым (причина: `exu2csr_take_irq = csr2exu_irq & ~exu_busy`);
  новые тесты используют детерминированный шаблон `MIE=0` → `csrsi`.
  Валидация в изоляции: L2 **67/67**, ISA **56/56**, core **17/17**, X4 новых **5/5**,
  wait-state sweep новых **180/180**; полный 77-run/CFG/coverage/formal не перезапускались.
  **В baseline пока не интегрировано** (62 теста/77 прогонов); рекомендуется интегрировать
  для закрытия C31 follow-up (потребует полного re-baseline и review).
- **Waiver-closure tests (Q9/Q10 «добить тесты») — proposal, не в baseline:**
  [`proposals/WTESTS.md`](proposals/WTESTS.md), `proposals/wtests.patch` (5 файлов, apply-check
  OK на `04e6324`). **T-1 `bpu_smc_ibtb_other`** (SMC+fence.i: train IBTB косвенным jalr в X →
  патч X в прямой jal → raw IBTB hit=1, class=other, prio=btb_wins; функционально безопасно,
  `ibtb_predict_vd=0`) — **закрывает 2 бина CG-13** (`other×hit`, `hit×btb_wins`): на
  64-тестовом прогоне **709/962 = 73.70%**, Score **86.1011**, L2 **64/64**, core **80/80**
  (60 plain + 14 special + 6 bench), X4 новых PASS. Если интегрировать T-1, **proposed
  waivers 138→136** (T-1 only; если дополнительно принять N-3 waiver (+1) — 137; T-3 в baseline/без него — 64/80 или 63/78); baseline сейчас — 62/77, 707/962, 138/117 (без изменений).
  **T-3 `bpu_ras_early_trained`**: тест PASS, но `early×trained` **не достижим** — reset-хук
  срабатывает только на posedge, модель RAS обновляется после posedge+1ns; N≤10 даёт
  `early×clean`, N≥11 — `mid×trained`; рекомендация — оставить W-33 waiver с исправленным
  обоснованием (тест опционален). **T-4 `imem×yes`**: **структурно недостижим** —
  `imem_wait=1` требует `~imem_req_ack`, а `ack=~req_fifo_full`; при `q=8` redirect FIFO пуст
  (`ack=1`), при `imem_wait=1` всегда `q≤7`; рекомендуется N-3 waiver с этим обоснованием
  (ранее N-3 был «remaining»). **T-2 CG-07**: BHT16/BTB256 легальна (независимые параметры),
  но нужна новая CFG-сборка + merge covdb + directed alias-тест (эскиз в отчёте) — не
  реализовано, fallback config-scoped waiver. **W-35/W-37** (T-1) реально drop→тест;
  **W-33** (T-3) — waiver с новым rationale; **N-3** (T-4) — waiver/remaining по решению owner.
- **Backend (owner Q14 «нужны») — фактические измерения на fixed RTL (FPGA-поток, не ASIC):**
  [`proposals/BACKEND.md`](proposals/BACKEND.md), `proposals/backend.patch`,
  скрипты `scr1/bpd_docs/backend/` (`run_vivado.sh`, `vivado_backend.tcl`, `run_yosys.sh`,
  `yosys_prep.py`, `core_clk.xdc`; apply-check OK на `04e6324`). Target: `scr1_top_axi`
  (core-cluster FPGA-проекта Nexys4DDR, `xc7a100tcsg324-1`, CPU_CLK 30 MHz; **без board BD/MIG/DDR**,
  т.к. в Vivado нет board-файлов Digilent); Vivado 2023.2 post-route synth+impl+route.
  Fixed (`04e6324`/`bpd@7781aa6`) vs pre-fix (`8b25359`): Slice LUT **13 824** vs 14 060
  (−236, −1.68%); FF **7 738** vs 7 756 (−18); BRAM 16/16; DSP 4/4; WNS CPU_CLK **+2.578** vs
  +1.664 ns; WHS **+0.054** vs +0.074 ns; TNS=THS=0; Fmax ≈ **32.5** vs 31.6 MHz (extrapolated);
  total on-chip power **0.126** vs 0.128 W (vectorless, Medium confidence; dynamic 0.041 vs
  0.044). Yosys cross-check: fixed −28 LUT vs pre-fix (знак/величина LUT-дельты зависят от
  маппера; эффект фиксов на площадь мал ≤~2% LUT). **Ограничения:** это FPGA-измерения
  core-кластера, не board и **не ASIC sign-off**; ASIC PDK/OpenROAD/OpenSTA/power-инструментов
  и SAIF-активности в окружении нет; power — vectorless-оценка; WNS +2.578 ns на 30 MHz —
  запас ~7.7% периода. **M7 остаётся OPEN/NOT READY** (ASIC target/PDK для STA/power,
  интеграция C31/waiver-тестов, formal stronger, финальный clean-tree regression + sign-off).


## 2026-12-25 (4) — интеграция C31F/WTESTS, re-baseline 69/87, FORMAL4

> Ранние записи (2026-12-21, 2026-12-22, 2026-12-25 (1)–(4)) — **исторические снимки** на свои
> даты/хеши; не переписываются. Актуальный baseline (запись (5) ниже) — **`71a681a`** (branch
> `verif_bpd`, 2026-12-25); RTL `scr1/src/**` **не менялся** (== `bpd@7781aa6`, fixes
> `7c15546`+`7781aa6`, merge `b91cee9`, collateral `f9eeb05`). Durable-отчёты: `INT4.md` для
> `71a681a`; [`proposals/INT3.md`](proposals/INT3.md), [`proposals/FORMAL4.md`](proposals/FORMAL4.md)
> — historical for `171a073`.

- **Интегрировано в baseline `171a073` (2026-12-25):**
  - **C31F** (`proposals/c31f.patch`): 4 tracked ISS/TB files (`sim/bpu_l2/iss_main.c`,
    `sim/rvfi_coverif/rv32_iss.{c,h}`, `tb/uvm/core/dpi_iss.c`) + 5 tests
    `bpu_irq_{vectored,timer_mtime,ipic,wfi,reset_pending}`; model: vectored `mtvec`,
    `mtime/mtimecmp`, IPIC 16 lines, WFI, reset-pending.
  - **WTESTS** (`proposals/wtests.patch`): `bpu_smc_ibtb_other` (T-1), `bpu_ras_early_trained`
    (T-3) + special `_mid`, `scr1/tb/uvm/core/run_cov.sh`; `run_cov.sh` also got
    `bpu_irq_reset_pending_mid` (MID_RESET_AT_CYCLE=700) / `_late` (LATE_RESET_AT_END) +
    `PLAIN_ALSO`; `scr1/sim/run_xsim_codecov.sh` list synced.
  - **FORMAL4** (`scr1/bpd_docs/formal/formal4/`, `proposals/formal4.patch`,
    `proposals/FORMAL4.md`) — evidence/proposal, RTL не менялся.
  - **Baseline: 69 BPU tests (57 hand-written + 12 random), 87 core runs (62 plain + 25 special;
    74 unique hex = 68 non-stress + 6 benchmark), 56 ISA.**
- **Чистая регрессия 2026-12-25 (логи `/tmp/int3_logs/*`; durable — `proposals/INT3.md`):**
  L2 **69/69**; imem **414/414** (6×69; clean rerun after race artifact — old
  `sweep_imem.log` not used); dmem **414/414** (6×69); ISA **56/56**; L1 9/9; X-sweep L1
  **130/0** + core **76/76** (65 plain + 11 special; `xfail=0`, SVA0); CFG **52/52**
  (`failures=0`, `micro_bad=0`, `repeat_match=yes`, **290 s**; CFG-01/02/09/12 **69/69**,
  CFG-13 **37/37**, CFG-15 37×6/6); CG-09 **13/13 → 31/34** (3 structural cross proposed, not
  approved); core **87/87 → 709/962 = 73.70%**, xcrg Score **86.1011**; **proposed waivers
  136** (138 − 2: W-35 `other×hit` and W-37 `hit×btb_wins` covered by T-1 `bpu_smc_ibtb_other`,
  CG-13 **37/38**; remaining W-36 `miss×ibtb_wins`), **remaining 117**, adjusted
  **709/826 = 85.84%** (+2 bins vs `f9eeb05`); optional `-a`-equivalent (87 + `wl_stress`):
  **712/962 = 74.01%**, Score **86.2763**, CG-10 **44/136**, remaining 114, adjusted **86.20%**;
  code coverage Verilator **125/125** (69 BPU + 56 ISA; provisional): BPU 95.45/95.24/92.86/
  **51.98**, IFU 94.57/93.79/90.35/74.96, EXU 91.21/88.00/82.11/77.25, scope 93.39/91.99/87.12/
  **65.96**, RTL 65.65/59.04/68.14/55.21; `uncovered` sha `abdb8455…`, toggle sha `d4588937…`;
  xsim code coverage **87/87 PASS, rc=0, 701 s**: SCOPE **94.36/91.86/94.67/6.99%** (301/319,
  237/258, 71/75, 3741/53488; fileavg 35.29), BPU 92.86/94.74/100/3.31, IFU 95.80/93.44/97.96/
  47.44, EXU 93.33/88.78/78.57/55.26, RTL 68.77/58.99/46.62/15.39, ALL 78.92/63.49/62.11/14.04;
  formal re-run leaf 59 covers/4-4 mut, EXU 32/32+7/7, IFU 17/17+2/2.
- **Waivers/remaining (не утверждены):** **136 proposed / 117 remaining**; W-35/W-37 covered
  and removed; **W-33 keep** with corrected rationale (T-3 integrated; `early×trained`
  unreachable due to model reset-hook ordering: N≤10 `early×clean`, N≥11 `mid×trained`; not
  crt0); **N-3 `imem×yes`** candidate (T-4 structurally unreachable; if approved 137/116,
  adjusted 85.94%); **N-1/N-2** candidates; **T-2** CG-07 BHT16/BTB256 config-scoped plan (not
  implemented); CG-09 3 structural cross proposed; waiver review 118 keep/11 reclassify/9
  drop→test prepared (recount needed for T-1); **not approved**.
- **C31/OI-03 follow-up — Integrated/Verified with documented limitations** (integrated in
  `171a073`): **NMI absent in SCR1** — architectural non-feature, not claimed; **debug
  entry/exit with pending IRQ unreachable in TB** (no JTAG/DM driver, `tck=0`) — limitation;
  **store→IRQ at `MIE=1` microarchitecturally timing-dependent** (`exu2csr_take_irq =
  csr2exu_irq & ~exu_busy`) — new tests use deterministic `MIE=0` → `csrsi`. Functional scope
  closed; **owner acceptance of documented limitations remains** (M3 PARTIAL).
- **T-1/T-3/T-4/T-2:** T-1 `bpu_smc_ibtb_other` integrated (CG-13 `other×hit`, `hit×btb_wins`
  hit=1; proposed waivers 138→136); T-3 `bpu_ras_early_trained` integrated (+ special `_mid`);
  `early×trained` unreachable → W-33 keep corrected; T-4 `imem×yes` structurally unreachable →
  N-3 candidate (not approved); T-2 config-scoped plan (not implemented).
- **FORMAL4 summary (`proposals/FORMAL4.md`):** default-size **bounded** PASS — BHT1024 d3
  (1.63 s), BTB256 d3 (22.4 s), IBTB64 d3 (2.59 s); EXU d4 (58.7 s); IFU d1–d6 (79.9 s);
  RAS4 unbounded PROVEN; **default-size unbounded NOT proven except RAS4**; **fix A formally
  proven** — `fv_btb_flush.sv` unbounded (P_SIZE=8; covers 15/15; 2/2 mutations), EXU
  `btb_flush_i=exu_fencei` BMC d4/d5/d6 PASS (covers 35/35 d5; negative control CAUGHT d6),
  IFU flush wiring BMC d6 PASS + negative control CAUGHT; **variant B** shadow-monitor BMC
  d4/d5 PASS, covers **38/38** depth 5 — proposal only, RTL unchanged; **corrupt/non-SMC
  FV-016 limitation remains**; **4-state formal — tool blocker** (only 2-state Yosys 0.71 +
  z3 5.4.1; no sby/4-state formal). M4 remains **OPEN**.
- **Backend — без изменений** (RTL identical): FPGA core-cluster measured 2026-12-25
  (`proposals/BACKEND.md`: fixed vs pre-fix, LUT 13824/14060, FF 7738/7756, WNS +2.578/+1.664 ns
  @30 MHz, power 0.126/0.128 W vectorless; durable logs; raw utilization/power reports not
  preserved, regenerate ~20 min); **ASIC sign-off OPEN** (no PDK/OpenSTA/SAIF; owner requires).
- **Статусы на `171a073`:** D-01/OI-11 — Fixed/Closed (verified); D-02/OI-13 — Fixed/Closed
  (verified); C31/OI-03 follow-up — Integrated/Verified with documented limitations (owner
  acceptance of limitations remains); RAS check — done (no architectural error; RTL unchanged);
  **M2 OPEN** (136 proposed/117 remaining, not approved; `-a`-equiv 712/962);
  **M3 PARTIAL** (functional scope integrated; owner acceptance of limitations + M4 formal);
  **M4 OPEN** (FORMAL4 progress: default bounded, fix A formal, variant B proposal;
  default-unbounded/FV-016/4-state open); **M5 MET** (unchanged); **M6 PARTIAL** (matrix 52/52;
  CG-09 31/34; Verilator 125/125; xsim 87/87; targets not met; FSM/MC-DC deferred;
  coverage-closing tests/waiver approval pending); **M7 OPEN / NOT READY** (backend ASIC
  sign-off, final clean-tree regression/review/owner sign-off pending). Not sign-off.
- **Что не делалось в этом обновлении:** RTL не менялся; waiver list и CG-09 3 cross не
  утверждались; T-2 не реализован; coverage-closing tests не добавлялись; 4-state formal не
  выполнялся (нет инструмента); ASIC synthesis/STA/power не выполнялись; backend FPGA
  заново не измерялся (только прочитан durable-отчёт); финальный clean-tree regression на
  release commit, review и sign-off не выполнялись; коммитов/push нет (doc-sync snapshot).

## 2026-12-25 (5) — COVLINE + COVTOG интеграция, 83/101, codecov/xsim, TB fix

> Ранние записи (2026-12-21, 2026-12-22, 2026-12-25 (1)–(4)) — **исторические снимки** на свои
> даты/хеши; не переписываются. Baseline на момент записи (5) — **`71a681a`** (branch `verif_bpd`,
> 2026-12-25); RTL `scr1/src/**` **не менялся** (== `bpd@7781aa6`, fixes `7c15546`+`7781aa6`,
> merge `b91cee9`, collateral `f9eeb05`). Durable-отчёты: [`proposals/INT4.md`](proposals/INT4.md),
> [`proposals/COVLINE.md`](proposals/COVLINE.md), [`proposals/COVTOG.md`](proposals/COVTOG.md).
> **Актуальная запись — (6) ниже (`0b76537`, COV2+BINS2).**

- **Интегрировано в baseline `71a681a` (2026-12-25):**
  - **COVLINE** (`proposals/COVLINE.md`, `covline.patch`): ISS/TB error-injection
    (`IMEM_ERR_LO/HI`, `DMEM_ERR_LO/HI`; default off; `rv32_set_mem_err`, env/plusargs,
    `scr1_memory_tb_ahb.sv`), TDU/trigger ISS model (CSRs `tselect/tdata*/tinfo`, 4 mcontrol,
    icount; exec/load/store), опциональный `+SB_FULL_TRAPS` (default off, UVM scoreboard),
    `run_l2.sh` auto env `9000..9004` для `bpu_imem_err`/`bpu_dmem_err`, BPU-A-028 exception
    для остановки fetch по IMEM error; 6 тестов `bpu_tdu_trigger`, `bpu_tdu_dtrigger`,
    `bpu_illegal_csr`, `bpu_wfi_halt`, `bpu_imem_err`, `bpu_dmem_err`.
  - **COVTOG** (`proposals/COVTOG.md`, `covtog.patch`): 8 directed тестов `bpu_btb_toggle`,
    `bpu_ibtb_toggle`, `bpu_addr_toggle`, `bpu_ras_toggle`, `bpu_data_toggle`,
    `bpu_straddle_toggle`, `bpu_mret_toggle`, `bpu_trap_csr` (только тесты/`.ld`).
  - **Core UVM / X4 / CFG:** 5 новых special-записей (TDU/illegal/error: `SB_FULL_TRAPS` +
    env `9000..9004` для imem/dmem_err; special-only), plain — 8 COVTOG + `bpu_wfi_halt` +
    `bpu_trap_csr`; X4 — 5 новых specials (90 прогонов = 74 plain + 16 special); CFG-13
    (RVC-free) исключает 2 RVC-зависимых новых теста (`bpu_imem_err`, `bpu_mret_toggle`).
  - **TB-only fix** (`scr1/tb/uvm/core/scr1_memory_tb_ahb.sv`, сверх COVLINE-патча):
    COVTOG выявил при random ack (`DMEM_PATTERN=00000000`) баг TB — pipelined SIM_IRQ read в
    DATA-ветке уходил в IDLE → мастер сэмплировал `HRESP=ERROR` → load access fault
    (`mcause=5`, `bpu_data_toggle`: dut=1075 vs ref=1043). Исправлено TB-only (preload
    `dmem_hrdata_l`, остаться в DATA); **RTL/ISS не менялись**; 10/10 изолированно,
    498/498 sweep PASS. (Отдельный workdir race в `/tmp/int4_l2` — не RTL; канон `/tmp/int4_l2b`.)
  - **Baseline: 83 BPU tests** (71 hand-written = 57 baseline + 6 COVLINE + 8 COVTOG; + 12
    random), **101 core runs** (71 plain + 30 special), **56 ISA**.
- **Clean regression 2026-12-25 (логи `/tmp/int4_logs/*`; durable — `proposals/INT4.md`):**
  L2 **83/83**; imem **498/498** (6×83) + dmem **498/498** (6×83); ISA **56/56**; core UVM
  **101/101** (0 UVM_ERROR/FATAL/SVA/mismatches); functional coverage **709/962 = 73.70%**,
  Score **86.1011**, **136 proposed/117 remaining**, adjusted **85.84%** — **без изменений**
  (0 closed/0 new bins, 253 uncovered идентичны; TDU/access-fault/WFI классы без отдельных
  бинов; `cg_err_neg` уже 13/13); `-a`-эквивалент (101 + `wl_stress`): **712/962 = 74.01%**,
  Score **86.2763**, CG-10 44/136, remaining 114, adjusted 86.20%; X4 L1 **130/0** + core
  **90/90** (74 plain + 16 special; `xfail=0`, SVA0; 5 новых trap/error specials с
  env/SB_FULL_TRAPS); CFG **52/52** (`failures=0`, `micro_bad=0`, `repeat_match=yes`, **273 s**;
  CFG-01/02/09/12 **83/83**, CFG-13 **44/44**, CFG-15 37×6/6); CG-09 **13/13 → 31/34**;
  formal re-run leaf 59 covers/4-4 mut, EXU 32/32+7/7, IFU 17/17+2/2; M5 unchanged (CFG-01
  cycles 696; aggregates 227980/580591; P01–P05 −20.67%, +stress −24.60%).
- **Code coverage Verilator 139/139** (83 BPU + 56 ISA; provisional): RTL 69.16/62.50/71.04/62.53
  (line/branch/expr/toggle; was 65.65/59.04/68.14/55.21); BPU 95.45/95.24/92.86/**85.54**
  (toggle +33.56 pp; BTB 94.69, IBTB 62.60, RAS 60.63, bpred 93.54, BHT 98.75); IFU
  95.65/96.55/94.44/**80.75**; EXU 98.90/98.00/91.23/**83.04**; scope 96.92/96.86/92.97/**83.53**
  (toggle 65.96→83.53, +17.57 pp); `uncovered` sha `41c543c7…`, toggle sha `b3340fca…`;
  закрыты IFU/EXU error/trap/TDU/WFI line/branch/expr; остались debug/HDU-only, IFU
  discard/q_full (при `IMEM=FFFFFFFF`), RAS flush/pop+push structural; **§5.3 targets NOT met**
  (line 96.92<99, branch 96.86<98, expr 92.97<95, toggle 83.53<90; FSM 100% not measured);
  FSM/MC-DC deferred. **xsim code coverage 101/101 PASS, rc=0, 890 s** (`work101`): SCOPE
  **96.87/96.90/96.00/32.16%** (309/319, 250/258, 72/75, 17202/53488; fileavg 50.42), BPU
  92.86/94.74/100/30.17, IFU 96.50/96.72/100/49.68, EXU 99.17/97.96/78.57/63.05, RTL
  75.04/63.64/56.23/34.61, ALL 81.44/66.41/66.88/27.94; §5.3 not met; тесты на закрытие
  toggle (BPU/IFU/EXU toggle <90) остаются.
- **Waivers — не утверждены (без изменений):** **136 proposed / 117 remaining**; W-35/W-37
  covered/removed; W-33 keep corrected rationale; N-3 candidate; N-1/N-2 candidates; T-2 plan;
  CG-09 3 structural cross; review 118/11/9 not approved (recount for T-1); functional coverage
  unchanged COVLINE+COVTOG.
- **Статусы на `71a681a`:** **M2 OPEN** (709/962; 136/117 not approved; `-a` 712/962);
  **M3 PARTIAL** (functional scope integrated; 83/83, TB fix; owner acceptance of C31
  limitations + M4 formal remain); **M4 OPEN** (unchanged: FORMAL4 progress; default-unbounded/
  FV-016/4-state open); **M5 MET** (unchanged); **M6 PARTIAL** (codecov improved 139/139, xsim
  101/101; §5.3 targets not met; FSM/MC-DC deferred; coverage-closing tests partially done —
  BPU toggle 85.54, IFU 80.75, EXU 83.04, scope 83.53; remaining toggle/debug; waivers/CG-09
  3 cross not approved); **M7 OPEN / NOT READY** (backend unchanged, FPGA measured; ASIC open;
  final clean-tree regression/review/sign-off pending). **Not sign-off.**
- **Что не делалось:** RTL не менялся; functional coverage bins не изменились; waiver list и
  CG-09 3 cross не утверждались; FSM/MC-DC не измерялись; backend ASIC не перепроверялся;
  `run_perf.sh` и L1 leaf/replay не перезапускались (RTL/TB L1 не менялись); формальный
  4-state не выполнялся; `-a` полным 102-run циклом `run_cov.sh` не запускался (эквивалент
  merged 101 + `wl_stress`); коммитов/push нет (doc-sync snapshot).

## 2026-12-25 (6) — COV2 wait-state coverage + BINS2 N-1/N-2; §5.3 targets недостижимы

> Ранние записи (2026-12-21, 2026-12-22, 2026-12-25 (1)–(5)) — **исторические снимки** на свои
> даты/хеши; не переписываются. Актуальный baseline после COV2 + BINS2 — **`0b76537`** (branch
> `verif_bpd`, 2026-12-25); RTL `scr1/src/**`, TB и тесты **не менялись** (RTL == `bpd@7781aa6`;
> **83 BPU tests / 101 core runs / 56 ISA**; functional **709/962 = 73.70%**, Score **86.1011**,
> **136 proposed/117 remaining**, adjusted **85.84%**; `-a`-экв. 712/962, 86.2763, CG-10
> 44/136, 114 remaining, 86.20%). Durable-отчёты: [`proposals/COV2.md`](proposals/COV2.md),
> [`proposals/BINS2.md`](proposals/BINS2.md), [`proposals/INT4.md`](proposals/INT4.md).

- **COV2 (wait-state coverage closure; `6e5aba7`; [`proposals/COV2.md`](proposals/COV2.md),
  `proposals/cov2.patch`):** в `scr1/sim/run_codecov.sh` добавлены wait-state coverage runs:
  по умолчанию `COV_WAIT=1` — после штатных **139 L2-прогонов** (83 BPU + 56 ISA) выполняются
  **4 аддитивных wait-state L2-прогона** (`bpu_wfi_halt`, `bpu_imem_err` × `IMEM_PATTERN=FFFFFFF0`,
  `00000000`), тем же строгим L2-гейтом (full-trap + memory; датасеты
  `cov/<test>__imem<pattern>.dat`); `COV_WAIT=0` отключает (ровно 139), конфигурируемые
  `COV_WAIT_PATTERNS`/`COV_WAIT_TESTS` (`all` — все выбранные тесты). Итог: **143/143 PASS**
  (139 default + 4 wait), ~2m40s (2m38.7s), 0 failed; RTL/TB/tests не менялись (`git diff
  -- scr1/src` пуст; `cov2.patch` — только `run_codecov.sh`, +59/−3). `build_info.txt`:
  `default_imem_pattern`, `cov_wait`, `wait_patterns`, `wait_tests`.
- **Новые codecov числа (139 default + 4 wait; Verilator 5.055 provisional):**
  **RTL 69.51/62.80/71.31/62.55** (было 69.16/62.50/71.04/62.53); BPU 95.45/95.24/92.86/85.54;
  **IFU 96.74/97.24/96.49/80.91** (было 95.65/96.55/94.44/80.75); EXU 98.90/98.00/91.23/83.04;
  **scope 97.36/97.21/94.00/83.56** (было 96.92/96.86/92.97/83.53; 221/227 line, 279/287 branch,
  642/683 expr, 8542/10222 toggle). Закрыто ровно 1 line, 1 branch, 7 expr, 4 toggle в IFU:
  line 450 (`imem_resp_discard_req=1`), branch 450 `else`, expr 393/450/656/657/748/769[0]/
  776 (`stop_fetch && !q_has_free_slots`); toggle `imem_resp_discard_cnt[0]`,
  `imem_resp_discard_req`. Новые sha: `uncovered.txt` `41e33a26…`, `uncovered_toggle.txt`
  `19a06684…` (baseline 139: `41c543c7…`/`b3340fca…`). Старые 139-числа (96.92/96.86/92.97/
  83.53 и т.д.) — **historical** (до COV2).
- **Доказанные верхние границы §5.3 (`proposals/COV2.md` §4–§5):** line осталось 6 (debug/HDU 3
  + structural 3) → M-mode max **221/227 = 97.36%**, даже с debug max 224/227 = 98.68% ⇒
  **line ≥ 99 недостижима**; branch осталось 8 (debug 4 + structural 4) → M-mode 97.21%,
  с debug max 98.60% (98% требует закрыть все debug); expr осталось 41 (debug 19 + structural 20
  + reset-only 1 + WFI-open 1) → M-mode max 643/683 = **94.14%**, с debug+warm reset 97.07% ⇒
  **expr ≥ 95 в M-mode недостижима**; toggle осталось 1680 (structural ~1469 + debug 152 +
  open 59) → M-mode max **84.14%**, с debug 85.63% ⇒ **toggle ≥ 90 недостижима**; FSM 100%
  не измеряется (нет инструмента; deferred). **Вывод: цели §5.3 (line ≥99, branch ≥98,
  expr ≥95, toggle ≥90, FSM 100%) в текущем объёме недостижимы без исключений/пересмотра
  scope и debug/DM/TB; нужно решение owner по §5.3 target/waiver.** Структурно: `q_full` /
  `discard_cnt[1:2]` (router пропускает ≤1 незавершённую транзакцию; `pnd∈{0,1}`), expr
  1243/1301 (взаимоисключающие предикаты), 1053 warm-reset-only. xsim code coverage 101/101
  (890 s) для COV_WAIT не перезапускался; числа прежние (SCOPE 96.87/96.90/96.00/32.16%).
- **BINS2 (functional bins N-1/N-2; `0b76537`; [`proposals/BINS2.md`](proposals/BINS2.md),
  `proposals/bins2.patch`, `proposals/bins2_diag/`):** N-1 CG-04 `rvc×p1×rviun_straddle` и
  N-2 CG-06 `steer_misfetch×halfword` **структурно недостижимы при действующем контракте**
  (SMC только с `fence.i`, D-02 fix A): N-1 — прямое противоречие BTB-записи (RVI-high ⇒
  `w0[17:16]==11`) и `fetch_decode` RVC-high (требует `w0[17:16]!=11`); N-2 — halfword-цель
  только для RVC-low/RVI-high, BHT-индекс совпадает, valid-BHT MSB 1→0 без mispredict
  невозможен (BFS + 1-цикл consume→retire). **SMC без `fence.i` (вне контракта)** снимает
  барьер: диагностические `bpu_smc_rvc_p1_nofence` hit=2, `bpu_smc_misfetch_half` hit=1
  (L2/core PASS; с `fence.i` hit=0). Прежний rationale N-2 «SMC не снимает барьер» **неполон** —
  верен для in-contract, не для out-of-contract. Диагностики — только в
  `proposals/bins2_diag/` (НЕ baseline-тесты; baseline остаётся 83/101, 709/962, 136/117,
  85.84%). **Рекомендация: reclassify N-1/N-2 remaining→waiver.** При approval N-1+N-2:
  proposed **136→138**, remaining **117→115**, covered 709/962 без изменений, adjusted
  709/824 = **86.04%**; с N-3: **139/114/86.15%**.
- **Статусы на `0b76537` (2026-12-25):** **M2 OPEN** (709/962; 136/117 not approved; кандидаты
  N-1/N-2/N-3, W-33/T-2, CG-09 3 cross; `-a` 712/962/86.20%); **M3 PARTIAL**; **M4 OPEN**;
  **M5 MET** (unchanged); **M6 PARTIAL** — codecov существенно улучшен (scope
  97.36/97.21/94.00/83.56; BPU toggle 85.54; IFU 96.74/97.24/96.49/80.91; EXU
  98.90/98.00/91.23/83.04), но **цели §5.3 доказанно недостижимы в текущем scope** (line/toggle —
  в принципе; branch/expr требуют debug+exclusion); FSM/MC-DC deferred; waivers/§5.3 decision
  needed; **M7 OPEN / NOT READY** (backend FPGA unchanged, ASIC open; final clean-tree
  regression/review/sign-off pending). **Not sign-off.**
- **Рекомендации owner/lead:** (1) N-1/N-2 — reclassify remaining→waiver (обоснование BINS2;
  не закрывать диагностическими SMC-без-fence тестами — они вне контракта); (2) решение по
  §5.3 — пересмотр target/waiver/exclusions (line/toggle недостижимы в принципе; branch/expr —
  только с debug/DM и TB warm reset; FSM/MC-DC — инструмент позже); (3) для branch/expr, если
  target сохраняется, — debug/HDU-режим (DM/JTAG) и warm reset в L2 coverage TB (1053);
  (4) N-3 (`imem×yes`, T-4) — waiver-кандидат; (5) `-a` (712/962) — отдельно, не входит в
  baseline; (6) waivers 136/117 и CG-09 3 cross — **не одобрены**, отдельный
  revised/minimized список нужен.
- **Что не делалось:** RTL/TB/тесты не менялись; functional bins не закрывались (N-1/N-2 не
  закрыты; diagnostics не в baseline); waivers/CG-09 не утверждались; §5.3 targets/scope не
  пересматривались; debug/DM/JTAG и warm reset в L2 coverage TB не моделировались; xsim
  codecov 101 и полный UVM 83/101 для COV_WAIT не перезапускались (менялся только
  `run_codecov.sh`; проверены 2 representative core UVM xsim); ASIC backend / formal / L1 /
  `run_perf.sh` не перезапускались; финальный clean-tree regression/sign-off не выполнялись;
  коммитов/push нет.
