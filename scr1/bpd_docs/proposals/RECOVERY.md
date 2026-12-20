# Recovery of combined-fix lost coverage bins (`q0|h1`, `cond_rvc|smc`, `steer_misfetch×p2`)

> **Note (2026-12-20):** numbers in this document (55-set / 58-set (+3 SMC) / recovery
> 56/71 / full 59/74) are **historical relative to the pre-C31 55-test baseline** and are
> kept unchanged. The C31-integrated baseline is now 58 tests / 72 runs (55 + 3 IRQ);
> applying the combined/recovery/full packages on top of it gives 58+4=62 tests etc.
> **Full package on C31-baseline re-validated (62 tests / 77 runs, `integrated_c31.patch`,
> `INTEGRATED_C31.md`); 59/74 — historical pre-C31.** See `C31INT_REPORT.md` and `INTEGRATED_C31.md`.


Источник: worktree `/home/toast/pvo_rec` (HEAD `4002a83` + combined D-01+D-02 fix A, uncommitted);
это самодостаточная durable-сводка (полный worktree-отчёт `/home/toast/pvo_rec/RECOVERY_REPORT.md` в repo не входит).
Новые файлы: `rec_new/bpu_steer_rvc_misfetch.S/.ld`; diff скриптов — `rec_special.patch`.

## Итог

- **Special `bpu_overlap_rvi_imemwait0`** (`IMEM_STALL=00000000`) подтверждён: CG-08
  `x_occ_high: q0|h1` **hit=5** (single-run и merged); `run_cov.sh` (`SPECIALS` +
  `PLAIN_ALSO += bpu_overlap_rvi`) и `run_x4.sh` (62→63 core: 51 plain+11 special → 52 plain+11 special) обновлены.
- **Легальный directed-тест `bpu_steer_rvc_misfetch`** найден и провалидирован; одним событием
  закрывает оба потерянных D-01 contract-бина: CG-02 `x_head_class_action:
  cond_rvc|steer_misfetch` hit=1 и CG-06 `x_reason_pcoff: steer_misfetch×p2` (head_pc=0x2002).
  Механизм (D-01-compliant, `entered_high=0`): слово 0x2000 = `0xE00900E3` (`T`=RVI `beq`
  low, `A`=RVC `c.bnez` high); вход в `A` без high-half entry через 32-битный `LUI` на
  0x1FFE поверх границы слов (`0x1FFC` word=`0x00370001`, `0x1FFE` instr=`0x00E30037` =
  `LUI x0,0x00E30`); последовательный fetch 0x2000 (`entered_high=0`, `pc_new_req_i2=0`)
  даёт BTB hit safe=1, fetch-side BHT[0]=taken; head 0x1FFC c.nop → 0x1FFE LUI (+4) →
  0x2002 `A` (`q_steered_head=1`, RVC-high, `ends_on_word`, head BHT idx 1 untrained NT,
  `s0=0` NT) → `bp_steer_misfetch` redirect на seq 0x2004 (корректный путь, EXU mispredict
  нет). Тест легален и PASS на **baseline RTL** и на combined fixed RTL, от D-01/D-02 не
  зависит (нет high-half safe-steer, нет `fence.i`/SMC).
- **Валидация:** L2 full-trap **56/56** (new test 71 instr, 0 mismatches, MEM identical);
  imem 6 паттернов **336/336** (new test 6/6); core UVM **71/71 PASS** (0 UVM_ERROR/SVA/
  mismatch; single new test 72 instr); baseline RTL L2/core new test PASS; CFG-13 RVC-free:
  тест содержит RVC через `.word 0xE009` → авто-исключается `run_cfg` (RVC-free set 25);
  X4 single-test new PASS (`xchecks=846 xfail=0`, 0 mismatches, SVA0); полный X4 63 и
  config matrix/codecov не перезапускались.

## Итоговые числа (combined RTL + `bpu_steer_rvc_misfetch` + special, полный 71-прогон)

- **56 тестов** (44 рукописных + 12 random), **71 прогон** (`tests.list`=71; 61 уникальный
  hex = 55 BPU non-stress + 6 benchmark), **71/71 PASS**.
- **707/962 = 73.49%**, **Score 85.8847**, **138 proposed waivers (без изменений)**,
  **117 remaining**, reachable 824, adjusted **707/824 = 85.80%** — полностью совпадает с
  baseline-числами; **новых waivers не требуется**.
- Per-CG: CG-02 **77/92** (15 waivers, 0 remaining), CG-06 **96/122** (25 waivers, 1 remaining:
  `steer_misfetch×halfword`), CG-08 **36/39** (2 waivers, 1 remaining: `x_stall_flush imem×yes`),
  CG-04 66/74, CG-01 63/68, CG-12 13/13, остальные без изменений.
- Восстановление: CG-02 76→77 (`cond_rvc|steer_misfetch`), CG-06 95→96 (`steer_misfetch×p2`),
  CG-08 35→36 (`q0|h1`).

## Рекомендация owner

Принимать **combined RTL (D-01 + D-02 fix A) + `bpu_steer_rvc_misfetch` + special
`bpu_overlap_rvi_imemwait0`** (+ опционально 3 SMC-регрессии `bpu_smc_btb*`):
**56 тестов / 71 прогон / 707/962 / 85.8847 / 138 waivers / 117 remaining / 85.80%**, без
новых waivers. С 3 SMC-регрессиями на C31-baseline — full integrated **62 теста / 77 прогонов / 67 hex /
707/962 / 85.8847 / 138/117 / 85.80%** (проверен end-to-end, `INTEGRATED_C31.md`; pre-C31
59/74 — historical `INTEGRATED.md`). M5 fixed-RTL PASS
(`lfsr` 51598, `mix` 26049, `stress` 352611; P01–P05 −20.67%, +stress −24.60%); `performance.md`
§4a добавлен, при принятии D-01 заменить §4/claims; полный sign-off re-run (L2/imem/dmem/ISA/core/
X/formal/codecov/config/coverage) обязателен.

## Полный интегрированный пакет

`integrated_c31.patch` (+3 SMC-регрессии на C31-baseline `0e5f86b`) проверен end-to-end: **62 теста / 77 прогонов / 67 уникальных hex**, 77/77 PASS, **707/962, 85.8847, 138/117, 85.80%**, L2 62/62, imem 372/372, dmem 372/372, ISA 56/56, X 69/69 (+L1 130/0), matrix 52/52 (CFG-01/02/09/12 62/62, CFG-13 30/30), CG-09 13/13 (31/34), codecov 118/118, formal PASSED, optional `-a` **78/78 → 710/962/86.0599/CG-10 44/136/114/86.17%**, M5 fixed-RTL PASS (`INTEGRATED_C31.md`). **Pre-C31 historical (`INTEGRATED.md`):** `integrated_full.patch` 59/74, L2 59/59, imem 354/354, X 66/66, CFG-13 27/27, codecov 115/115.

## Не проверено

В минимальном 56-тест/71-прогон варианте полный X4 63/66, config matrix/codecov на 56 тестах,
dmem 6×56 отдельно не перезапускались (для full integrated на C31-baseline 62/77 всё проверено: X 69/69, matrix
52/52, codecov 118/118, dmem 372/372, imem 372/372); `-a` stress/off-union, синтез/area/timing, формальная
динамика flush-пути; pre-C31 baseline был 55 тестов / 69 прогонов / 707/962 / 138/117,
текущий main — C31-integrated 58/72 (proposal/test D-01/D-02 не интегрированы).
