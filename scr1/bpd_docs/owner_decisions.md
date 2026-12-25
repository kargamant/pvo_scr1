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
