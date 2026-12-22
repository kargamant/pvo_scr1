# Recovery report — combined fixed RTL (D-01 + D-02 fix A), special + new directed test

Worktree: `/home/toast/pvo_rec` (HEAD `4002a83` + combined patch D-01+D-02 fix A, uncommitted).
No commits/pushes; `/home/toast/pvo_verif_bpd` and other worktrees were not modified
(benchmark hex images and a baseline-RTL source archive were only read/copied to `/tmp`).

## Итог (кратко)

- special `bpu_overlap_rvi_imemwait0` (`IMEM_STALL=00000000`) **подтверждён**: CG-08
  `x_occ_high: q0|h1` **hit=5** и в single-run xcrg, и в полном merged-прогоне.
- найден и провалидирован **легальный directed-тест** под D-01 contract:
  `bpu_steer_rvc_misfetch` (новые `scr1/sim/tests/bpu/bpu_steer_rvc_misfetch.S/.ld`).
  Одним событием закрывает оба потерянных contract-бина:
  - CG-02 `x_head_class_action: cond_rvc|steer_misfetch` — hit=1;
  - CG-06 `x_reason_pcoff: steer_misfetch|p2` — покрыт (`steer_misfetch` × `p2`, `head_pc=0x2002`);
  - плюс CG-08 `q0|h1` восстановлен special-прогоном.
- полный прогон набора из **56 тестов** (`71` прогон = 49 plain + 22 special entries;
  фактически 51 обычный/isa-base + 19 special/bench, см. `tests.list`): **71/71 PASS**,
  **707/962 (73.49%)**, score **85.8847**, **138 proposed waivers (без изменений)**,
  **117 remaining**, adjusted **707/824 = 85.80%** (85.799…).
- рекомендация: принять **combined RTL + `bpu_steer_rvc_misfetch` + special
  `bpu_overlap_rvi_imemwait0`** → 707/962/138/117, новые waivers не нужны.

## (A) Special `bpu_overlap_rvi_imemwait0` — CG-08 `x_occ_high: q0|h1`

- Single-run (core UVM, `bpu_overlap_rvi.hex`, `IMEM_STALL=00000000`, `BPU_COV_VERBOSE`):
  `PASS: 92 instructions`, `UVM_ERROR : 0`, `UVM_FATAL : 0`, `BPU_SVA_SUMMARY CORE failures=0`.
  Single xcrg (`/tmp/rec2_special/report/xcrg_func_cov_report.txt`):
  ```
  Cross Cover Point Table for Inst : cov.cg_ifu_if, Variable :, x_occ_high
  q0,h1,5,1
  ```
  (x_occ_high 2/10 в single-run; merged — 10/10.)
- Полный merged 71-прогон (`/tmp/rec2_cov/cov_work/report/xcrg_func_cov_report.txt`):
  `x_occ_high` 10/10, `q0,h1` hit=5 (строки 2771/2799/2827).
- `run_cov.sh`: special добавлен в `SPECIALS`, `bpu_overlap_rvi` добавлен в `PLAIN_ALSO`
  (обычный прогон сохранён); `run_x4.sh`: special добавлен в `build_default_list`
  (и обновлены счётчики 62→63).
- Специфика D-01: при фиксированном контракте `entered_high` redirect-цель `0x2002`
  без same-cycle imem handshake даёт вход в слово на high-half; `IMEM_STALL=00000000`
  (wait на каждом запросе) обеспечивает фазу ожидания, в которой возможен redirect в
  halfword без handshake и семплирование CG-08 в I-side wait → hit=5.

## (B) Новый легальный directed-тест `bpu_steer_rvc_misfetch`

### Почему старый путь исчез
В baseline `bpu_misfetch` слово `0x2000` (`T`=RVI `beq` low + `A`=RVC `c.bnez` high)
заходило в `0x2002` (high half, `entered_high=1`) по steer от JAL; baseline разрешал
safe-steer при `entered_high=1`, поэтому fetch-side BHT читал stored index
`(0x2000)[10:1]=0` (taken), а head `0x2002` (`cond_rvc`) читал head index
`(0x2002)[10:1]=1` (NT) → `bp_steer_misfetch` с `head_pc=0x2002` (p2). D-01 гейтит
safe/rvclo steer по `~entered_high_ff`, поэтому этот вход больше не steers.

### Механизм нового теста (D-01-compliant, `entered_high=0`)
Слово `0x2000` по-прежнему `0xE00900E3`:
- low `T` = RVI `beq s2,x0,-512` (safe=1, RVI low, `pc[1]=0`);
- high `A` = RVC `c.bnez s0,+2` (`cond_rvc`, `head_pc[1]=1` → p2).
Вход в `A` без high-half entry: прямо перед словом `0x2000` лежит 32-битная
инструкция на `0x1FFE`, пересекающая границу слов:
- `0x1FFC` word = `0x00370001` (`c.nop` в low, `0x0037` в high);
- `0x1FFE` instruction = `{word2000.lo=0x00E3, word1FFC.hi=0x0037}` = `0x00E30037`
  = `LUI x0, 0x00E30` (безвредно, 4 байта, `rd=x0`);
- таким образом, последовательный fetch слова `0x2000` идёт с `entered_high=0`,
  а head после `0x1FFE` (`LUI`, +4) попадает ровно на `0x2002` (`A`), минуя `T`.
Training pass (`s2=0`, вход на `0x2000`): `T` taken → `0x1E00`, аллоцирует BTB-запись
слова `0x2000`: `safe=1`, `is_cond=1`, `stored bht_index=0`, `target=0x1E00`,
`BHT[0]=taken (10)`.
Misfetch pass: `0x1E00` trampoline `JAL x0,0x1FFC` → fetch `0x1FFC`, затем sequential
`0x2000` (`entered_high=0`, `pc_new_req_i2=0`): BTB hit, fetch-side BHT[0]=taken →
`btb_steer_req` срабатывает и маркирует слово `0x2000` steered. Head `0x1FFC` (`c.nop`)
→ `0x1FFE` (`LUI`, +4) → `0x2002` (`A`). У `A`: `q_steered_head=1`, `ends_on_word=1`
(RVC high), head-side BHT index `(0x2002)[10:1]=1` (untrained, BTFN forward = not-taken),
`s0=0` (A архитектурно NT, target +2 = fall-through `0x2004`) →
`bp_steer_misfetch=1`, redirect на seq `0x2004` = корректный путь; EXU mispredict нет.
Событие: `head_pc=0x2002`, class `cond_rvc`, action `steer_misfetch`, reason
`steer_misfetch` (`only_bpu`), `pcoff=p2`, target align word. Это ровно оба потерянных
contract-бина, и оно не использует high-half entry и не использует SMC/fence.i.

### Валидация
- Self-check: `a0==0` через `ret`; core UVM `[TEST] PASS: 72 instructions`,
  `UVM_ERROR : 0`, `UVM_FATAL : 0`, `BPU_SVA_SUMMARY CORE failures=0`.
- L2 full-trap (combined fixed RTL `/tmp/rec2_l2`):
  `L2 PASS bpu_steer_rvc_misfetch ... 71 instructions, 0 mismatches; MEM PASS 262144 words identical`.
  Полный набор: **56/56 PASS**.
- imem 6 паттернов (`FFFFFFFF 55555555 AAAAAAAA 7FFFFFFF FFFFFEFE 00000000`, dmem=FFFFFFFF):
  new test **6/6 PASS**; полный набор **6×56 = 336/336 PASS** (`/tmp/rec2_imem_<ip>.log`).
- Baseline RTL (архив `git archive HEAD` = `4002a83` в `/tmp/rec2_base_src`, без правки
  worktree): L2 full-trap **PASS** (71 instructions, 0 mismatches, memory identical);
  core UVM **PASS** (72 instructions, 0 UVM_ERROR/SVA); baseline single xcrg:
  `cond_rvc,steer_misfetch` hit=1 (и `q0,h1` hit=4 на baseline). Т.е. тест легален и
  PASS и на baseline, и на combined fixed RTL; он не зависит от D-01/D-02 (нет
  `entered_high=1` safe-steer и нет `fence.i`/SMC).
- CFG-13 RVC-free: тест содержит RVC-полуслова (`0xE009` c.bnez, `0x0001` c.nop) через
  `.word`; `run_cfg.sh` автоматически исключает его по regex `\.word[[:space:]]+0xE009`
  (как `bpu_misfetch*`). RVC-free множество остаётся 25 тестов; CFG-13/config matrix
  в этом цикле не перезапускались.

### Bin hits в merged xcrg (71 прогон)
- `x_head_class_action`: 23/32, `cond_rvc,steer_misfetch` hit=1 (merged report line 989).
- `x_reason_pcoff`: 14/16; uncovered 2 = `exu_target×{p0,p2}` (proposed waivers);
  `steer_misfetch×p2` покрыт (`cp_reason` 7/8, `steer_misfetch` hit=26, uncovered только
  `exu_target`). Т.е. remaining CG-06 — только `x_reason_align: steer_misfetch×halfword`.
- `x_occ_high`: 10/10, `q0,h1` hit=5.
- CG-02 `cg_head_predict` **77/92** (15 waivers, 0 remaining), CG-06 `cg_redirect`
  **96/122** (25 waivers, 1 remaining), CG-08 `cg_ifu_if` **36/39** (2 waivers, 1 remaining).

## Итоговые числа (полный 71-прогон, combined RTL + new test + special)

```
71/71 PASS; tests.list = 71 entries (61 unique hex: 55 BPU non-stress + 6 benchmark)
Coverage Score: 85.8847
TOTAL: 707/962 = 73.49%
waivers: 138 (proposed, unchanged); remaining: 962-707-138 = 117
adjusted: 707/(962-138) = 707/824 = 85.80%
```
Per-CG (merged): pred_fetch 63/68; head_predict **77/92**; resolve_train 122/181;
steer 66/74; ras 92/100; redirect **96/122**; alias 34/40; ifu_if **36/39**;
config 12/34; perf 41/136; reset_init 20/25; err_neg 13/13; ibtb 35/38.
Сравнение с combined 55-test (704/962): CG-02 76→77 (loss restored), CG-06 95→96
(loss restored), CG-08 35→36 (q0|h1 restored special), остальные без изменений.
Score совпадает с baseline (85.8847).

## Файлы в worktree (не закоммичены)
- `scr1/sim/tests/bpu/bpu_steer_rvc_misfetch.S`, `...ld` — новый тест; копии в
  `/home/toast/pvo_rec/rec_new/`.
- `scr1/tb/uvm/core/run_cov.sh` — special `bpu_overlap_rvi_imemwait0`, `PLAIN_ALSO`
  (+`bpu_overlap_rvi`) — из применённого combined-патча, без доп. правок.
- `scr1/sim/run_x4.sh` — special в `build_default_list` (из patch) + обновлены
  комментарии/счётчики: 63-run default = 52 plain + 11 special.
- `rec_scripts.diff` — `git diff` скриптов `run_cov.sh` + `run_x4.sh`.
- `RECOVERY_REPORT.md` — этот отчёт.
- Логи/отчёты прогонов (в `/tmp`, эфемерны): `/tmp/rec2_cov_full.log`,
  `/tmp/rec2_cov/cov_work/report/xcrg_func_cov_report.txt`,
  `/tmp/rec2_cov/cov_work/tests.list`, `/tmp/rec2_special/report/...`,
  `/tmp/rec2_new/report/...`, `/tmp/rec2_imem_*.log`, `/tmp/rec2_l2_full.log`.

## Что не проверено / риски
- **X4/X-injection:** выполнен только single-test core X4 для нового теста
  (`TESTS_DIR=/tmp/rec2_bpu run_x4.sh core --build --tests bpu_steer_rvc_misfetch`, out
  `/tmp/x4_rec2`): `PASS bpu_steer_rvc_misfetch | PASS: 72 instructions | SVA failures=0 |
  xchecks=846 xfail=0 inject=1 inj_cycles=105 inj[bht=102 btb=98 ibtb=102 ras=104] |
  0 mismatches`. Полный 63-прогонный X4 sweep (52 plain + 11 special) и L1 X-injection
  не запускались; default core list в `run_x4.sh` обновлён до 63.
- Config matrix (CFG-01..15) не перезапускалась; CFG-13 RVC-free авто-исключает тест
  (regex по `.word 0xE009`), RVC-free множество остаётся 25 тестов; счётчики/коммент
  `run_cfg.sh` (30 excluded of 55) не обновлялись.
- Полный dmem sweep 6×56 не перезапускался (сделан imem 6×56 = 336/336 и imem 6/6 для
  нового теста); dmem-паттерн new test проверен только при FFFFFFFF.
- Formal/физические прогоны не перезапускались (изменений RTL нет, только test/scripts).
- Тест привязан к конкретной раскладке слов `0x1FFC`/`0x2000` и к BHT/BTB размерам
  all-on конфигурации (как и существующие `bpu_misfetch*`), для других CFG не проверялся.
- SMC-тесты `bpu_smc_btb*`/`bpu_smc_rvc_p1` в набор не добавлялись (в
  `scr1/sim/tests/bpu/` их нет); набор — 56 тестов (55 прежних + новый).
