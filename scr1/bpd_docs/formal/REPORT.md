# Отчёт: формальная верификация BPU (M4, BPU-FV-001..016)

> **COV2/BINS2 note (2026-12-25; COV2 `6e5aba7`, BINS2 `0b76537`):** neither changes RTL
> or the formal scope: **formal re-run PASSED on RTL identical == `bpd@7781aa6` remains
> valid**; baseline 83 BPU / 101 core runs. COV2 adds only 4 wait-state coverage runs to
> the Verilator `run_codecov.sh` (RTL/TB/tests unchanged), BINS2 is functional-bin
> reachability analysis only (diagnostics under `proposals/bins2_diag/`). Formal and
> baseline results below are unchanged.

> **Baseline `71a681a` (current, 2026-12-25; INT4 — COVLINE + COVTOG integrated;
> [`INT4.md`](../proposals/INT4.md)):** baseline
> is the fixed RTL unchanged == `bpd` `7781aa6` (D-01/OI-11 `7c15546` + D-02/OI-13
> `7781aa6`, merged `b91cee9`), with integrated COVLINE + COVTOG collateral (**83 tests /
> 101 core runs**; RTL unchanged, `git diff -- scr1/src` empty). **Formal re-run PASSED**
> on this RTL (re-run provenance `repo_head=872b1f1`; RTL/TB identical to `71a681a`, which
> adds docs only): leaf **59 covers, mutations 4/4** (BHT 11 + BTB 10 + IBTB 8 + RAS
> 2/4/8 10 each; BMC 12/4/4/12/12/12 + k-induction unbounded/small config); EXU **BMC
> depth 4, covers 32/32, mutations 7/7**; IFU **BMC depth 8, covers 17/17 depth 10,
> mutations 2/2** (2-state, bounded/small-config; logs `/tmp/int4_logs/formal_leaf.log`,
> `formal_exu.log`, `formal_ifu.log`). **FORMAL4 (2026-12-25; [`FORMAL4.md`](../proposals/FORMAL4.md),
> [`formal4/`](formal4/README.md), `formal4.patch`) is unchanged** (same RTL; provenance
> HEAD `46639aa`): default-size **bounded** proofs — RAS4 **unbounded** (BMC d12 +
> k-induction); **BHT1024 d3 PASS**, **BTB256 d3 PASS**, **IBTB64 d3 PASS**, d4 and
> k-induction TIMEOUT 90 s; **EXU default d4 PASS**; **IFU default d6 PASS**, d8
> TIMEOUT 300 s; **unbounded at default sizes is NOT proven except RAS4**. **Fix A
> formally proven:** `fv_btb_flush.sv` leaf — P_SIZE=8 **PROVEN unbounded** (covers
> **15/15**, mutations **2/2 CAUGHT**); P_SIZE=256 bounded d3; EXU-level flush **BMC d6
> PASS**, negative control **CAUGHT**; IFU flush wiring **BMC d6 PASS** (+ negative
> control CAUGHT). **Variant B** (EXU target compare): **shadow-monitor** bounded PASS
> d4/d5, covers **38/38**; **proposal only — RTL not changed**. **FV-016 corrupt/non-SMC
> limitation remains**; **4-state formal blocker** (only Yosys 0.71 + yosys-smtbmc +
> z3 5.4.1, strictly 2-state) — **FV-012 4-state OPEN**. **M4 OPEN**; "accepted as-is"
> is NOT claimed. Historical `171a073` (69 tests / 87 runs, same formal results) and
> fixed-RTL `f9eeb05` re-run (leaf 59/4-4, EXU d4 32/32 + 7/7, IFU d8 17/17 + 2/2) are
> retained below.

> **Historical — baseline `171a073` (2026-12-25; INT3, 69 tests / 87 core runs):** baseline is the fixed RTL unchanged
> == `bpd` `7781aa6` (D-01/OI-11 `7c15546` + D-02/OI-13 `7781aa6`, merged `b91cee9`),
> with integrated C31F + WTESTS collateral (**69 tests / 87 core runs**). **Formal re-run
> PASSED** on this RTL: leaf **59 covers, mutations 4/4** (BHT 11 + BTB 10 + IBTB 8 + RAS
> 2/4/8 10 each; BMC+induction, unbounded/small config); EXU **BMC depth 4, covers 32/32,
> mutations 7/7**; IFU **BMC depth 8, covers 17/17 depth 10, mutations 2/2** (2-state,
> bounded/small-config; logs `/tmp/int3_logs/formal_leaf.log`, `formal_exu.log`,
> `formal_ifu.log`). **FORMAL4 (2026-12-25; [`FORMAL4.md`](../proposals/FORMAL4.md),
> [`formal4/`](formal4/README.md), `formal4.patch`):** default-size **bounded** proofs
> obtained — RAS4 **unbounded** (BMC d12 + k-induction, repeated); **BHT1024 d3 PASS**
> (1.63 s), **BTB256 d3 PASS** (22.4 s), **IBTB64 d3 PASS** (2.59 s), d4 and k-induction
> TIMEOUT 90 s; **EXU default d4 PASS** (58.7 s); **IFU default d6 PASS** (79.9 s), d8
> TIMEOUT 300 s; **unbounded at default sizes is NOT proven except RAS4**. **Fix A
> formally proven:** new `fv_btb_flush.sv` leaf — P_SIZE=8 **PROVEN unbounded** (BMC d4 +
> k-induction; covers **15/15**, mutations **2/2 CAUGHT**); P_SIZE=256 bounded d3;
> EXU-level flush **BMC d6 PASS**, negative control **CAUGHT**; IFU flush wiring **BMC d6
> PASS** (+ negative control CAUGHT); `prev_fencei -> valid==0` is non-vacuous only at
> depth ≥6. **Variant B** (EXU target compare): **shadow-monitor** bounded PASS d4/d5,
> covers **38/38**; **proposal only — RTL not changed**. **FV-016 corrupt/non-SMC
> limitation remains** (EXU does not compare BTB target; fix A closes only the SMC +
> `fence.i` path). **4-state formal blocker:** only Yosys 0.71 + yosys-smtbmc + z3 5.4.1
> (strictly 2-state) are available; `sby`/Boolector/Bitwuzla/cvc5/Pono/commercial formal
> and 4-state formal tools are absent — **FV-012 4-state OPEN**. **M4 OPEN**; "accepted
> as-is" is NOT claimed. Historical fixed-RTL `f9eeb05` (2026-12-24) re-run (leaf 59/4-4,
> EXU d4 32/32 + 7/7, IFU d8 17/17 + 2/2) and C31-baseline validation are retained below.

> **Historical C31-baseline note (2026-12-20):** baseline formal **не перезапускался** —
> RTL `scr1/src/**` не изменён (C31 меняет только ISS/TB и добавляет 3 теста
> `bpu_irq_soft/ext/timer`; data commit `6382ef0`), поэтому формальные результаты ниже
> **не затронуты (RTL identical)**; C31/OI-03 интегрирован (baseline 58 тестов / 72
> прогона), IRQ-сценарии F-019 проверяются симуляционно (ISS lock-step / core UVM / X4),
> формальный IRQ-нюанс (retire + `take_irq`) остаётся bounded.
> **Historical validation record — full integrated package on C31-baseline**
> (`0e5f86b` + `integrated_c31.patch`, fixed RTL D-01+D-02 fix A; now applied/integrated on
> `f9eeb05`): formal re-run PASSED — leaf 59 covers/4-4, EXU BMC d4 32/32 + 7/7, IFU BMC
> d8 17/17 + 2/2 (`INTEGRATED_C31.md` §3.8). Исторические числа fix A / combined / full
> integrated — pre-C31 baseline 55 тестов (pre-C31 full 59/74 historical).

**Статус:** частичное закрытие M4 (без overclaim); **M4 — OPEN**. Доказаны (unbounded)
листовые свойства BHT, BTB, IBTB, RAS на малых конфигурациях; RAS дополнительно доказан
unbounded на `P_DEPTH=2` и `8` (триаж `P_DEPTH=2` FAIL закрыт: артефакт Yosys, не баг RTL
— §6). **FORMAL4 (2026-12-25):** получены bounded-доказательства на штатных размерах
(BHT1024/BTB256/IBTB64 — d3; EXU d4; IFU d6; RAS4 — unbounded), формально доказан fix A
(leaf unbounded P_SIZE=8, EXU/IFU d6), специфицирован вариант B (shadow-monitor d4/d5,
38/38 covers; RTL не менялся); 4-state formal — blocker (нет инструмента); FV-016
corrupt/non-SMC limitation остаётся; см. §9 и [`FORMAL4.md`](../proposals/FORMAL4.md).
FV-012 закрыто для листовых блоков и для reset-части IFU/EXU (bounded). Интеграционный
miter IFU (`fv_ifu.sv`, `run_integration.sh`) собран в **целевой** конфигурации
`-DSCR1_CFG_RV32IMC_MAX` (`SCR1_NO_DEC_STAGE` не определён): при A-env-1..7 **bounded BMC
PASS**; covers 17/17 на depth 10 (расширено FV-014: SAFE/RVCLO/STRADDLE commit, EXU
priority над steer commit; cover-прогон depth 10 занял 497.9 с, `COV_TIMEOUT=600`;
straddle-commit cover достигается на поздних шагах — в предыдущем проходе на шаге 9). **FV-010** — отдельный EXU-harness (`fv_exu.sv`, `run_exu_formal.sh`) на реальном
`scr1_pipe_exu.sv` + `scr1_pipe_idu.sv` + IALU/LSU + малых BTB/IBTB: **bounded BMC PASS**
depth 4/5, covers 32/32 на depth 5, 7/7 мутаций; k-induction/unbounded **не доказан**.
**M4 — OPEN (owner 2026-12-21):** требуется больше, чем bounded/малые конфигурации —
доказательства штатных размеров (BHT 1024 / BTB 256 / IBTB 64), снятие ограничения
FV-016 (EXU target compare), 4-state X-проверки (FV-012); «accepted as-is» не
заявляется. Текущий baseline `71a681a` (fixed RTL) — см. верхний блок и §9 (FORMAL4); historical `171a073` и `f9eeb05` — прежние re-runs; FV-016 limitation
(SMC-путь закрыт D-02 fix A; corrupt/non-SMC остаётся) не снят.

**Исторический проход (HEAD `20dada3`, pre-fixed RTL; на момент прохода D-01/D-02 не
были применены — теперь Fixed/Closed: `7c15546`/`7781aa6`, merge `b91cee9`, collateral
`f9eeb05`; см. верхний блок):**
- **FV-014 расширено (bounded PASS; не закрыто полностью):** в `fv_ifu.sv` добавлены явные
  свойства SAFE-class commit (main steer flag + `ends_on_word`, несовместность с
  rvclo/straddle), one-hot класс-флаги в очереди, разбиение `bp_steer_hit` на
  commit/misfetch, исчерпывающий выбор класса commit, SAFE advance (RVI +2 / RVC +1),
  RVCLO +2, STRADDLE +3, misfetch-redirect на `bp_seq_pc` при отсутствии EXU redirect,
  приоритет EXU redirect над steer commit. Covers расширены 13→17 (добавлены SAFE commit,
  RVCLO commit +2, STRADDLE commit +3, EXU redirect над commit). IFU-мутации 2/2 CAUGHT
  (`rvclo_nosteer`, `safe_ends_position`, BMC depth 4). Остаток: unbounded, GSHARE,
  дефолтные размеры.
- **FV-016 (bounded coherent learning + зафиксированное design limitation; НЕ закрыт):** в
  `fv_exu.sv` доказано bounded (depth 5, A-exu-1..5): когерентное обучение direct
  jump/branch — `btb_upd_target == probe_jb_new_pc == (PC+imm)&~1`, stored BTB entry
  target == разрешённая цель; для direct taken jump `bp_mispredict == 0`; при coherent
  BTB hit (target == jb_new_pc) direct jump не даёт mispredict/redirect. Зафиксировано
  **ограничение**: EXU не переносит и не сравнивает BTB target для direct jump/branch;
  при corrupt/mismatch BTB target (witness-cover достигнут на depth 5, 32/32 covers)
  target-mismatch mispredict/redirect не возникает — для conditional branch mispredict
  остаётся чисто direction-only (`!predicted_taken`), для direct jump — 0. Это design
  limitation baseline, owner decision/waiver candidate BPU-A-025/F-016; FV-016 **не
  закрыт**. Мутации `btb_target_direct` и `direct_mispredict` пойманы (7/7).
- **D-02/OI-13 — эмпирическое подтверждение limitation (SMC + `fence.i`):** легальный
  self-modifying код (store нового direct JAL/ветви/RVC-low + `fence.i`) оставляет stale
  BTB-цель; fetch уходит на старую цель, EXU не сравнивает BTB target (direction-only
  mispredict), исполняется stale-инструкция — архитектурное расхождение L2 vs ISS.
  Подтверждено `bpu_smc_btb` (`scr1/bpd_docs/proposals/smc_diag`): CFG-01/06/15-03/15-21/15-22 FAIL, CFG-02 PASS;
  варианты cond-branch/RVC-low; ISA `fence_i` не ловит (патчит addi+jalr, не BTB-сайт).
  Root cause: BTB не флашится на `fence.i`, EXU target compare отсутствует (см. §5b
  наблюдение). **FV-016 limitation достижим на легальной программе**; owner decision:
  flush/invalidate BTB на `fence.i` или EXU target compare (последнее закрывает limitation);
  на момент прохода RTL не исправлялся (теперь D-02 fix A исправлен в `7781aa6`, merged
  `b91cee9`, collateral `f9eeb05`); отчёт
  `scr1/bpd_docs/proposals/SMC_FINDINGS.md`; SMC-прототип `bpu_smc_rvc_p1` не интегрирован.
  **Проверенный proposal фикса A** (`scr1/bpd_docs/proposals/D02_FIX.md`; на момент прохода
  не применён; **теперь применён/интегрирован**: `7781aa6`, `b91cee9`, `f9eeb05`): `btb_flush_i` +
  `exu2ifu_fencei_o = exu_queue_vd & exu_queue.fencei_req`; SMC diagnostics 3/3 PASS на
  CFG-01/02/06/15-03/15-21/15-22; formal leaf/EXU/IFU PASSED (covers 17/17, mut 2/2/7/7; flush
  tied 0 в harness); L2 55/55, core 69/69, coverage 707/962, X 61/61 (pre-C31; на C31-baseline fix A не перезапускался). **FV-016 limitation
  corrupt/non-SMC остаётся** (вариант B/EXU target compare не реализован); на fix A
  `bpu_smc_rvc_p1` hit=0/+0 бинов — не интегрировать; owner decision A/B/waiver.
  **D-02 fix A теперь закрывает SMC+`fence.i` путь; corrupt/non-SMC limitation остаётся
  (вариант B/EXU target compare не реализован; owner 2026-12-21 требует снятия
  ограничения — M4 OPEN).** **Combined D-01+D-02 fix A + recovery**
  (scr1/bpd_docs/proposals/{COMBINED.md,RECOVERY.md}; на момент прохода не применён;
  **теперь интегрирован в `f9eeb05`**): leaf 59 covers/4/4, EXU d4/d5 covers 32/32 + 7/7, IFU BMC d8 + covers 17/17 + mut 2/2 (обновлённые D-01 FV-007/014 + D-02 flush tied 0); FV-016 corrupt/non-SMC limitation остаётся; 55-set без recovery 704/962 (138/120), imem 330/330; с `bpu_steer_rvc_misfetch` + special `q0|h1` — 56 тестов/71 прогон, 707/962/85.8847/138/117/85.80%, imem 336/336, core 71/71; 58-set (+3 SMC) 72/72, imem 348/348, coverage 704/962; в минимальном 56/71 варианте X4 63/66, dmem 336/354, matrix/codecov 56 отдельно не перезапускались (исторические); full integrated 59/74: L2 59/59, imem 354/354, dmem 354/354, ISA 56/56, core 74/74, X 66/66 (+L1 130/0), matrix 52/52 (CFG-13 27/27), CG-09 13/13 (31/34), codecov 115/115, 707/962/85.8847/138/117/85.80% (`INTEGRATED.md`); M5 fixed-RTL PASS: `lfsr` 52091→51598, `mix` 26560→26049, `stress` 356361→352611; P01–P05 agg −20.32→−20.67%, +stress −23.98→−24.60%, IPC 0.775/0.825, MPKI/accuracy неизменны; `performance.md` §4a, при принятии заменить §4/claims.
- **Регрессии** (HEAD `20dada3`): leaf `./run_formal.sh` — PASSED (unbounded
  BMC+induction BHT16/BTB8/IBTB8/RAS2/4/8, 39/39 covers, 4/4 мутаций); EXU
  `DEPTH=5 ./run_exu_formal.sh` — PASSED bounded (BMC depth 5 160.3 с, covers 32/32
  depth 5 52.8 с, 7/7 мутаций); IFU `./run_integration.sh` (target config, A-env-1..7) —
  BMC depth 8 PASS (52.5 с в финальном default-прогоне; 86.9 с в первом прогоне под
  нагрузкой), covers 17/17 (497.9 с), 2/2 мутаций; depth 10 BMC-only — PASS (327.4 с, с
  параллельной нагрузкой; в одиночном прогоне ожидаемо быстрее).

Не закрыто / открыто: дефолтные размеры BHT1024/BTB256/IBTB64; unbounded/k-induction для
IFU/EXU; 4-state X (FV-012); формальная временная сшивка FV-009 EXU↔IFU;
**FV-016 limitation (BPU-A-025): SMC + `fence.i` путь закрыт D-02 fix A (`7781aa6`,
flush) но corrupt/non-SMC target-mismatch остаётся** (EXU target compare не реализован);
FV-018/FV-019 полностью (только EXU-часть); утверждение A-env-1..7 / A-exu-1..5 ревью;
обновление таблицы Приложения C. **M4 — OPEN** (owner 2026-12-21 требует сильнее;
текущий re-run на baseline `71a681a` PASS (bounded/small-config; FORMAL4 — §9), historical `171a073`/`f9eeb05` PASS; «accepted as-is» не заявляется) — см. «Остатки до M4».

## 1. База, инструменты, границы

- **Current re-run (baseline `71a681a`, 2026-12-25; INT4):** RTL unchanged == `bpd`
  `7c15546`/`7781aa6`, merge `b91cee9`; integrated COVLINE + COVTOG collateral;
  RTL sha256 below are unchanged. `repo_head=872b1f1f0ce5d12c1bf1f4920575f0b2b50400b7` in
  provenance of `/tmp/int4_logs/formal_*.log` (formal re-run executed on `872b1f1`; the
  same tree was committed with docs as `71a681a`; RTL/TB unchanged). FORMAL4 provenance
  HEAD `46639aa` (RTL identical == `bpd@7781aa6`; `formal4/`; not re-run, unchanged).
  Historical `171a073` re-run (2026-12-25): `repo_head=46639aa`, logs
  `/tmp/int3_logs/formal_*.log`; historical fixed-RTL re-run on `f9eeb05` (2026-12-24):
  logs `/tmp/fixint_logs/formal_leaf.log`, `formal_exu.log`, `formal_ifu.log`.
- **Historical (pre-fix baseline):** Worktree `<repo-root>/pvo_verif_bpd`, ветка `verif_bpd`,
  RTL baseline `bpd@8b25359` (same RTL as `8749fb1`); sha256 проверены и совпадают;
  логи `RESULTS.log`/`RESULTS_extra.log`/`RESULTS_exu.log` в этом каталоге относятся к
  проходу `20dada3`. Во время работы другие агенты двигали HEAD ветки (доки/скрипты/тесты
  вне `scr1/src`), поэтому `repo_head` в этих логах — HEAD на момент каждого прогона;
  доказательства относятся к перечисленным ниже sha256 RTL-файлов.

sha256 RTL (fixed RTL; unchanged in current baseline `71a681a`; historical provenance `171a073`/`f9eeb05`):

```
260ee8dc7d1e4d4191e77923dbadf3bd425bffbd4b1e313e9b33a8bb22009dbf  scr1/src/core/pipeline/scr1_pipe_bht.sv
ea880faae202bae4a9b4200b1121ccccad6f6ac7c7c42ee91c995ebbd1334e85  scr1/src/core/pipeline/scr1_pipe_btb.sv
82c7e36a7ee0f5cfbfc5027d89d2391f88b6c3c89a017f6f1fa8dcd0f113995e  scr1/src/core/pipeline/scr1_pipe_ibtb.sv
52f973edcc42a6baf9b85d1936cafb8535a1742ad13c3b8ce32a6e9b09fd6dae  scr1/src/core/pipeline/scr1_pipe_ras.sv
314deea7ea963cd5a9be0f2063a72d4c45a2273587afcdb583980a732c3d8737  scr1/src/core/pipeline/scr1_pipe_ifu.sv
7ff1a0cf30ffd11096172dd79486f3ea1b053dfa76114b56695a7b6b64795ed8  scr1/src/core/pipeline/scr1_pipe_exu.sv
70b0d5afc2ef9ac0810169b1e5da68c97885a14a6c533af477912a383a42dc42  scr1/src/core/pipeline/scr1_pipe_top.sv
```

Historical pre-fix sha256 (bpd `8b25359`; BTB/IFU/EXU changed by D-02/D-01; BHT/IBTB/RAS
unchanged):

```
260ee8dc7d1e4d4191e77923dbadf3bd425bffbd4b1e313e9b33a8bb22009dbf  scr1/src/core/pipeline/scr1_pipe_bht.sv
839a2b90d3995b1f4293fb29dd21380e9b024fe3bb3288cb06241bbaf380732b  scr1/src/core/pipeline/scr1_pipe_btb.sv
82c7e36a7ee0f5cfbfc5027d89d2391f88b6c3c89a017f6f1fa8dcd0f113995e  scr1/src/core/pipeline/scr1_pipe_ibtb.sv
52f973edcc42a6baf9b85d1936cafb8535a1742ad13c3b8ce32a6e9b09fd6dae  scr1/src/core/pipeline/scr1_pipe_ras.sv
```

- Инструменты (проверены реальным запуском):
  - `yosys` 0.71 (YoWASP/WASI wrapper `/home/toast/.local/bin/yosys`)
  - `z3` 5.4.1 (единственный установленный SMT-солвер: `boolector`, `bitwuzla`, `yices`,
    `cvc4/5`, `mathsat` отсутствуют)
  - `yosys-smtbmc` (YoWASP, тот же пакет)
  - `sby`/`smtbmc` отсутствуют; `yowasp-sby` не использовался — прямой поток
    `yosys -> write_smt2 -> yosys-smtbmc -s z3` работает и воспроизводим.
  - Python 3.12.3; `iverilog` использован только для независимой directed-проверки RAS.
- Ограничение YoWASP/Yosys: WASI видит только CWD, поэтому скрипты копируют RTL, includes и
  harness в `/tmp/bpu_formal.*` (или `/tmp/bpu_formal_ifu.*`) и запускают yosys оттуда.
  Оригинальные `scr1/src/**` только читаются.


## 2. Запуск

```bash
cd <repo-root>/pvo_verif_bpd/scr1/bpd_docs/formal
./run_formal.sh                    # листовые доказательства (RAS 2/4/8) + covers + мутации
# опционально: WITH_DEFAULT=1 ./run_formal.sh   # попытки дефолтных размеров (могут уйти в timeout)

./run_integration.sh               # IFU integration miter: BMC depth 8 + covers 17/17 (depth 10) + 2 мутации -> PASSED (bounded)
DEPTH=6 ./run_integration.sh       # BMC depth 6 + covers 17/17 + мутации
DEPTH=9 ./run_integration.sh       # BMC depth 9 + covers 17/17 + мутации
DEPTH=10 ./run_integration.sh      # BMC depth 10 + covers 17/17 + мутации
DEPTH=10 WITH_COV=0 WITH_MUT=0 ./run_integration.sh  # BMC-only (sweep глубин 6..10)
WITH_MUT=0 ./run_integration.sh    # без IFU-мутаций

./run_exu_formal.sh                # EXU training harness (FV-010/FV-016): BMC depth 4 + covers 32/32 (depth 5) + 7 мутаций (~2 мин)
DEPTH=5 ./run_exu_formal.sh        # BMC depth 5 (~160 с) + covers 32/32 + 7 мутаций -> PASSED (bounded)
WITH_IND=1 ./run_exu_formal.sh     # дополнительно k-induction (-i -t 2); не доказано
```

Полные логи: [`RESULTS.log`](./RESULTS.log) (листовой прогон), [`RESULTS_extra.log`](./RESULTS_extra.log)
(триаж RAS, интеграционный IFU, дефолтные размеры), [`RESULTS_exu.log`](./RESULTS_exu.log)
(EXU training harness: FV-010, FV-016, EXU-side FV-009/F-018/F-019). Все три лога обновлены
прогонами на HEAD `20dada3` (sha256 RTL — в шапке каждого лога). Скрипт `run_formal.sh`
возвращает 0 только если все доказательства/cover/мутации в ожидаемом статусе; временный
каталог удаляется (`KEEP_WORK=1` оставляет). `run_integration.sh` возвращает 1, если BMC нашёл
контрпример, cover не достигнут/не завершился или мутация не поймана; на depth 6..10 BMC
проходит. Таймауты по умолчанию: EXU `BMC_TIMEOUT=300`, `COV_TIMEOUT=180`; IFU
`BMC_TIMEOUT=300`, `COV_TIMEOUT=600` (одиночный cover-прогон depth 10 ~300 с; при
параллельной нагрузке z3 может не уложиться).

Что делает `run_formal.sh` для каждого harness:

```bash
# пример для BTB (аналогично для BHT/IBTB/RAS)
yosys -p "read_verilog -formal -sv -Iinc rtl/btb.sv harness/fv_btb.sv;
          chparam -set P_SIZE 8 fv_btb; hierarchy -top fv_btb; proc; flatten;
          connect -set probe_valid_q dut.valid_q; ...;
          prep -top fv_btb; async2sync; dffunmap; write_smt2 -wires btb8.smt2"
yosys-smtbmc -s z3 -t 4  btb8.smt2   # BMC base
yosys-smtbmc -s z3 -i -t 2 btb8.smt2 # k-induction (unbounded)
yosys-smtbmc -s z3 -c -t 8 btb8.smt2 # covers
```

## 3. Устройство harness и независимость моделей

- Эталонные модели листовых блоков написаны заново по спецификации плана (§7.2, §2.4,
  Приложение C) и не используют выражения/структуры RTL; для каждого блока своя модель:
  BHT (`fv_bht.sv`), BTB (`fv_btb.sv`), IBTB (`fv_ibtb.sv`), RAS (`fv_ras.sv`).
- Наблюдение внутреннего состояния: после `flatten` Yosys-ом подключаются probe-шины
  (`connect -set probe_* dut.*`) — RTL не инструментируется.
- [`rtl_prepare.py`](./rtl_prepare.py) готовит **только представленческие/конфигурационные**
  копии RTL в `/tmp` (оригинал не меняется):
  - BHT — без изменений;
  - BTB/IBTB — unpacked-массивы регистров переводятся в packed-массивы (та же поэлементная
    семантика), чтобы состояние можно было наблюдать probe-шинами;
  - RAS — `type_..._entry_s [D-1:0]` заменяется двумя packed-векторами `valid`/`ra`
    (Yosys 0.71 не умеет member access к массиву packed-структур); логика стека не меняется;
  - `ras_inc` (новое) — копия `scr1_arch_description.svh` для RAS-сборки, в которой удалён
    **unit-scope** параметр `SCR1_RAS_DEPTH` (он затеняет одноимённый параметр модуля в
    Yosys 0.71; см. §6). Сам `scr1_pipe_ras.sv` и его параметр не тронуты;
  - `ifu`/`ifu_inc` (только для интеграционного harness) — unpacked массивы
    очереди/steer-FIFO -> packed и assignment patterns -> `'0`; конфигурационная копия include
    с малыми таблицами BHT=16, BTB=8, IBTB=8 (RAS=4). RTL-логика не меняется;
  - `search_ms1` (только для EXU harness) — синтаксическая правка мёртвого include
    `scr1_search_ms1.svh` (packed-контейнеры, `return` -> присваивание имени функции,
    снятие меток `endfunction : name`); обе функции нигде не вызываются. Логика EXU не
    меняется. Для EXU harness также используются `btb`/`ibtb` (unpacked -> packed).
  Каждая замена проверяется на ровно одно вхождение; diff печатается в provenance-лог.
- **Assumptions (листовые):** единственное предположение в каждом harness — начальный сброс
  (`past_valid == 0 -> assume(!rst_n)`). Никаких ограничений на входные данные, индексы,
  PC, последовательности чтения/обновления, момент повторного сброса нет. Все входы
  произвольны каждый такт. Свойства проверяются при `rst_n=1` (после сброса), reset-свойства —
  на следующем такте после `rst_n=0` (`rst_d`).
- **Assumptions (интеграционный IFU):** см. §5 (A-env-1..7); все остальные входы произвольны.
- **Assumptions (EXU training):** см. §5b (A-exu-1..5); IDU-команды — реальный декодер
  `scr1_pipe_idu`, а не предположение; MPRF/CSR/IRQ/DMEM-данные произвольны (DMEM-ответ
  только при активной транзакции).
- **Vacuity/over-constraint:** все cover-свойства достигнуты под теми же assumptions; cover-
  режим `yosys-smtbmc -c` завершился `Status: PASSED`. Для листовой части ложных PROVEN
  из-за over-constraint нет.
- **4-state X:** формальный поток 2-state; X-free проверки — отдельная симуляционная
  ответственность (существующие SVA BPU-A-001..004 и др., см.
  [`assertions.md`](../../tb/uvm/bp/docs/assertions.md)); в этом прогоне симуляция не
  перезапускалась.

## 4. Результаты по BPU-FV-001..014

Конфигурации листовых доказательств: BHT `P_SIZE=16`, BTB `P_SIZE=8`, IBTB `P_SIZE=8`,
RAS `P_DEPTH=2/4/8`. Все листовые доказательства ниже — **unbounded**:
BMC base + `yosys-smtbmc -i -t 2` (k-induction, `Temporal induction successful`).

| ID | Свойство | Где реализовано | Тип / результат | Assumptions | Cover | Ограничения |
|---|---|---|---|---|---|---|
| BPU-FV-001 | Выходы и состояние BHT = независимой модели при произвольных read/update (2 порта) | [`fv_bht.sv`](./fv_bht.sv) строки 105–118 (модель 45–68), probes 49–50 | **PROVEN unbounded**: BMC depth 12 (4.7 с) + induction (0.5 с), `P_SIZE=16` | только нач. reset | 11/11 (включая оба порта, first taken/not-taken, sat 11/00, reset, trained) | Дефолт `P_SIZE=1024` не доказан (timeout, см. §6) |
| BPU-FV-002 | Насыщение BHT 11/00, warm start (10/01), sticky valid до сброса | [`fv_bht.sv`](./fv_bht.sv) строки 121–148 | **PROVEN unbounded**: тот же прогон, BMC depth 12 + induction | только нач. reset | 11/11 | Дефолтный размер — не доказан |
| BPU-FV-003 | BTB hit ⇔ valid & tag; target/safe/is_cond/rvclo/bht_index = запись | [`fv_btb.sv`](./fv_btb.sv) строки 144–173 (модель 65–97) | **PROVEN unbounded**: BMC depth 4 (2.8 с) + induction (17.7 с), `P_SIZE=8` | только нач. reset | 10/10 (hit, tag-alias miss, все классы, bht_index, reset) | BMC base только depth 4 (solver scaling); дефолт `256` не завершён. Поля невалидных записей — don't-care (маска по `m_valid`) |
| BPU-FV-004 | BTB update пишет ровно обученную запись/поля; иначе не пишет | [`fv_btb.sv`](./fv_btb.sv) строки 176–194 | **PROVEN unbounded**: в составе FV-003 (state equality + явные проверки записи) | только нач. reset | 10/10 (классы safe/is_cond/rvclo, bht_index) | «No write otherwise» доказано для `valid` и полей валидных записей; данные невалидных записей не сбрасываются и не специфицированы (don't-care) |
| BPU-FV-005 | BTB: нет false hit при совпадении индекса и различии тега | [`fv_btb.sv`](./fv_btb.sv) строки 197–210 | **PROVEN unbounded**: в составе FV-003 | только нач. reset | 10/10 (alias miss + alias query после train) | — (для `P_SIZE=8`; дефолт — см. §6) |
| BPU-FV-006 | RAS: LIFO, overflow (вытеснение нижней), underflow (pop empty), push+pop, flush = модели | [`fv_ras.sv`](./fv_ras.sv) строки 106–135 (модель 45–87) | **PROVEN unbounded** для `P_DEPTH=2` (BMC 12 3.0 с + ind 0.7 с), `P_DEPTH=4` (9.9 с + 1.2 с, дефолт), `P_DEPTH=8` (44.2 с + 3.5 с) | только нач. reset | 10/10 на каждой из 2/4/8 | `P_DEPTH=2` FAIL из прошлого прогона триажирован: артефакт Yosys (unit-scope параметр), не RTL-баг; исправлено в `ras_inc`, доказательство включено в `run_formal.sh` (§6). RAS в IFU вызывается с `flush=0` (ограничение A-05) |
| BPU-FV-007 | Steer request ⇒ все условия steer, никогда при redirect | [`fv_ifu.sv`](./fv_ifu.sv): assert-блок FV-007/A-012/A-017; `run_integration.sh` | **BOUNDED PASS, target config** (`-DSCR1_CFG_RV32IMC_MAX`): в этом проходе BMC depth 8 PASS (52.5 с), depth 10 PASS (327.4 с, BMC-only); предыдущие прогоны depth 6/7/9 PASS (15.2/41.9/95.7 с) — на прежней версии harness без FV-014-расширения | A-env-1..7 (см. §5) | 17/17 на depth 10 (straddle-commit cover достигается на поздних шагах — в прошлом проходе шаг 9; SAFE/RVCLO/STRADDLE commit + EXU priority) | Не unbounded; BHT16/BTB8/IBTB8/RAS4. Конфигурация F18 (NO_DEC_STAGE) исключена (A-02/OI-02); см. §5 |
| BPU-FV-008 | EXU redirect выигрывает у predictor redirect/steer в том же такте | [`fv_ifu.sv`](./fv_ifu.sv): блок FV-008 | **BOUNDED PASS, target config** до depth 10 включительно | A-env-1..7 | 17/17 | Не unbounded; target mux/priority проверены на реальном IFU RTL |
| BPU-FV-009 | Нет потерянного EXU redirect | [`fv_ifu.sv`](./fv_ifu.sv): временной блок (head_pc/fetch addr/очередь); [`fv_exu.sv`](./fv_exu.sv): EXU-side redirect/priority | **BOUNDED PASS**: IFU-сторона — target config до depth 10; **EXU-сторона** — BMC depth 5 (160.3 с; depth 4 4.3 с): при разрешённом mispredict `exu2ifu_pc_new_req_o=1` в том же такте, цель = `jb_new_pc`/`inc_pc`, приоритет trap/irq/mret > wfi > fencei > mispredict | IFU: A-env-1..7; EXU: A-exu-1..5 (§5b) | IFU 17/17; EXU 32/32 (depth 5) | Не unbounded (ни EXU, ни IFU); временная liveness «pending redirect не потерян» между EXU и IFU формально не сшита (композиция bounded-свойств обеих сторон) |
| BPU-FV-010 | Training только на retired control transfer; инвариант индекса | [`fv_exu.sv`](./fv_exu.sv) + [`run_exu_formal.sh`](./run_exu_formal.sh) (реальный `scr1_pipe_exu` + `scr1_pipe_idu` + IALU/LSU + BTB8/IBTB8) | **BOUNDED PASS** (BMC): depth 4 (4.3 с) и depth 5 (160.3 с, с новыми FV-016 assert-ами; до них 90.8 с); covers 32/32 (depth 5, 52.8 с); 7/7 мутаций. **Не unbounded** (`k-induction` `-i -t 2`: induction step failed за 16.9 с в прошлом проходе — инвариант очереди/IDU-контракта не индуктивен из произвольного состояния; в этом проходе k-induction не перепроверялся; bounded BMC остаётся) | A-exu-1..5: нач. reset; debug/TDU idle; метаданные IFU согласованы при enqueue (`bp_index == enq_pc[10:1]`, gshare off, классы RAS/IBTB/predicted-taken); CSR exception только на CSR-доступ и `csr_new_pc[0]=0`; DMEM-ответ только при LSU BUSY. См. §5b | 32/32 (BHT taken/NT/index, BTB cond/direct/safe/rvclo/NT/indirect, IBTB non-ret/return/direct, trap/exception, IRQ+retire, mispredict/redirect, ras/ibtb hit/miss, reset, FV-016 coherent direct-jump training/BTB hit/target-mismatch witness) | Bounded depth ≤5; BHT-таблица 1024 не инстанцируется (только выходы EXU; таблица — leaf FV-001/002 на `P_SIZE=16`); BTB/IBTB — `P_SIZE=8`; k-induction/unbounded не доказан; 4-state X нет; дефолтные размеры не доказаны |
| BPU-FV-011 | Head PC shadow consistency и границы очереди | [`fv_ifu.sv`](./fv_ifu.sv): блок A-env-5/очереди/head-PC + временной блок | **BOUNDED PASS до depth 10** в target config (A-env-1..7); без A-env-7 depth 8 FAIL из-за несогласованного обучения BTB (artifact, §5) | A-env-1..7 | 17/17 | depth-8 контрпример — out-of-contract (несогласованное обучение EXU↔IMEM), не дефект baseline |
| BPU-FV-012 | Reset очищает valid state; 4-state X-free | BHT: [`fv_bht.sv`](./fv_bht.sv):150–158; BTB: [`fv_btb.sv`](./fv_btb.sv):214–220; IBTB: [`fv_ibtb.sv`](./fv_ibtb.sv):141–147; RAS: [`fv_ras.sv`](./fv_ras.sv):139–146; IFU: [`fv_ifu.sv`](./fv_ifu.sv) reset-блок; EXU: [`fv_exu.sv`](./fv_exu.sv) reset-блок | **PARTIAL / PROVEN для листовых (2-state reset)**: BHT/BTB/IBTB/RAS — reset очищает valid (BHT также счётчики; RAS весь стек); `hit`/`valid_o`=0. IFU reset-часть (head_pc, очередь/указатели, straddle pend) — **BOUNDED PASS до depth 10** (target config). EXU reset-часть (pc=RST_VECTOR, queue_vd=0, training=0, BTB/IBTB valid=0) — **BOUNDED PASS** depth 4/5. 4-state X — **не проверялось здесь** | только нач. reset + `rst_d` (+ A-env-1..7 для IFU; + A-exu-1..5 для EXU) | 11/10/8/10; IFU 17/17; EXU 32/32 | 4-state X-проверки — симуляция (BPU-A-001..004, не перезапускалась). Данные BTB/IBTB не сбрасываются (валидность стробирует), что соответствует RTL |
| BPU-FV-013 | IBTB hit/tag/target/update = независимой модели; нет false hit при index/tag alias | [`fv_ibtb.sv`](./fv_ibtb.sv) строки 101–138 (модель 47–67) | **PROVEN unbounded**: BMC depth 4 (2.7 с) + induction (8.6 с), `P_SIZE=8` | только нач. reset | 8/8 (hit, alias miss, alias после train, aligned/odd halfword, reset) | BMC base depth 4; дефолт `64` не завершён; данные невалидных записей don't-care |
| BPU-FV-014 | Steer-классы safe/rvc_low/straddle: arm/apply, приоритеты, commit/squash | [`fv_ifu.sv`](./fv_ifu.sv): блок FV-014 + временной блок | **BOUNDED PASS до depth 10**, target config (A-env-1..7): было — rvclo/straddle gating, arm/apply/pend, FIFO class flags, rvclo +2, straddle squash; **стало (+ расширение)**: SAFE-class commit (main flag + ends-on-word, несовместность с rvclo/straddle), one-hot класс-флаги в очереди, `bp_steer_hit` = commit/misfetch partition, исчерпывающий выбор класса commit, SAFE advance (RVI +2 / RVC +1), RVCLO +2, STRADDLE +3 (flush wins), misfetch-redirect на `bp_seq_pc` без EXU redirect, приоритет EXU redirect над steer commit | A-env-1..7 | 17/17 (depth 10; +SAFE commit, RVCLO commit +2, STRADDLE commit +3, EXU>commit) | Не unbounded; GSHARE и дефолтные размеры не проверялись; IFU-мутации 2/2 (rvclo_nosteer, safe_ends_position) |
| BPU-FV-016 | Direct-BTB target coherence (обучение) и target-mismatch limitation | [`fv_exu.sv`](./fv_exu.sv): assert-блоки FV-010/FV-016 + stored-entry; [`run_exu_formal.sh`](./run_exu_formal.sh) | **BOUNDED coherent learning + LIMITATION (НЕ закрыт)**, depth 5: `btb_upd_target == probe_jb_new_pc == (PC+imm)&~1` для direct jump/branch; stored BTB target == разрешённая цель; direct taken jump `bp_mispredict == 0`; coherent BTB hit: direct jump без mispredict, branch — direction-only. **Ограничение (BPU-A-025/F-016):** при corrupt/mismatch BTB target EXU не выставляет target-mismatch mispredict/redirect (witness-cover достигнут); для branch mispredict = direction-only `!predicted_taken` | A-exu-1..5 (§5b) | 32/32 (depth 5; вкл. coherent direct-jump training, coherent BTB hit, target-mismatch witness); мутации `btb_target_direct`, `direct_mispredict` CAUGHT | **Не закрыт (M4 OPEN)**: design limitation BPU-A-025/F-016; **D-02 fix A (`7781aa6`, `btb_flush_i` на `FENCE.I`, merged `b91cee9`, collateral `f9eeb05`) закрывает SMC+`fence.i` путь** (SMC diagnostics 3/3 PASS; `bpu_smc_btb*`), **corrupt/non-SMC** mismatch остаётся (вариант B/EXU target compare не реализован; owner требует снятия ограничения). Current baseline `71a681a` re-run (fixed RTL): EXU BMC depth 4 PASS, covers 32/32, mut 7/7; historical `171a073`/`f9eeb05` same. Historical D-02: D-02/OI-13 эмпирически подтверждал достижимость limitation через SMC + `fence.i` (stale BTB target; CFG-02 PASS, CFG-01/06/15-03/15-21/15-22 FAIL; `scr1/bpd_docs/proposals/SMC_FINDINGS.md`); bounded, не unbounded; mismatch-witness в harness достижим благодаря произвольному потоку IDU |

Итог: FV-001..006, FV-013 — PROVEN unbounded (на указанных конфигурациях; RAS — 2/4/8),
FV-012 — PROVEN для reset-состояния листовых блоков + bounded IFU reset + bounded EXU reset;
FV-007/008/009/011/014 — **bounded PASS до depth 10 включительно** в целевом baseline
`CFG_RV32IMC_MAX` (при A-env-1..7); **FV-010 — BOUNDED PASS** (EXU harness, depth 4 и 5,
32/32 covers, 7/7 мутаций; не unbounded; A-exu-1..5, §5b). **FV-016 — bounded coherent
learning + зафиксированное design limitation (НЕ закрыт; BPU-A-025/F-016, §5b)**.
FV-018/F-019 формально закрыты только в EXU-части (§5b), не целиком. Cover-трассы листовых:
39/39 (11+10+8+10); интеграционный IFU: 17/17 (depth 10); EXU: 32/32 (depth 5).

## 5. Интеграция IFU (FV-007/008/009/011/014) — что сделано и что найдено

**Сделано.** Yosys 0.71 после представленческих правок `rtl_prepare.py prep_ifu` (packed-массивы
очереди/steer-FIFO) и `ifu_inc` (малые таблицы BHT 16/BTB 8/IBTB 8/RAS 4) разбирает и
элаборирует **реальный** `scr1_pipe_ifu.sv` вместе с `scr1_pipe_bpred.sv` и листовыми
`bht/btb/ibtb/ras`. Построен miter [`fv_ifu.sv`](./fv_ifu.sv) и скрипт
[`run_integration.sh`](./run_integration.sh): IFU инстанцируется без изменений, внутренние
сигналы наблюдаются probe-шинами после `flatten`.

**Конфигурация — целевая.** Сборка идёт с `-DSCR1_CFG_RV32IMC_MAX` (как
`scr1/sim/bpu_l2/build_l2.sh:25` и `scr1/tb/uvm/core/run.sh:34`): в
`scr1_arch_description.svh` выбирается рекомендованный блок, где **`SCR1_NO_DEC_STAGE` не
определён** (а также нет `SCR1_NO_EXE_STAGE`, `SCR1_NEW_PC_REG`, `SCR1_CLKCTRL_EN`). Скрипт
проверяет это по собранному smt2: `instr_bypass_hits=0`, `ifu2pipe_imem_txns_pnd_hits=0`
(в custom-сборке с `NO_DEC_STAGE` было бы 10 вхождений `instr_bypass`). Custom-конфигурация
(`SCR1_NO_DEC_STAGE` определён, bypass-путь `SCR1_BYPASS_RVI_RDATA_QUEUE`) — это исключённая
комбинация **F18/OI-02** (план A-02, CFG-16), не целевой baseline.

Проверяемые свойства (на реальных уравнениях RTL):
- FV-007/A-012/A-017: `btb_steer_req` ⇒ `hit & (safe | (rvclo & ~entered_high)) & dir_ok &
  handshake & ifu_fsm_fetch & ~pc_new_req_i2 & ~straddle_pend_ff`; steer никогда не выдаётся
  при EXU/predictor redirect и при `straddle_pend_ff`; `exu_redirect ⇒ !bp_redirect_req &
  !btb_steer_req & !btb_straddle_arm & !straddle_apply`.
- FV-008: `exu_redirect ⇒ pc_new_req_i2 & pc_new_i2 == exu_pc`; без EXU redirect
  `pc_new_req_i2 == bp_redirect_req`, `pc_new_i2` = `bp_seq_pc` (misfetch) или `bp_any_target`;
  `bp_steer_commit` не вызывает flush.
- FV-009 (IFU-сторона): на следующем такте после EXU redirect `ifu_head_pc == exu_pc`, очередь
  пуста, `imem_addr_ff` = `exu_pc[31:2]` (+1 слово при handshake в такте redirect в целевом
  конфиге без `SCR1_NEW_PC_REG`, либо ровно `exu_pc[31:2]` при `SCR1_NEW_PC_REG`); аналогично
  для любого `pc_new_req_i2`.
- FV-011: `q_ocpd_h <= 8`, `q_is_empty == (q_wptr == q_rptr)`, `q_ocpd_h == q_wptr - q_rptr`,
  `q_wr_en -> !q_flush_req`, `q_rd_vd -> !q_is_empty & vd & rdy`; правило обновления
  `ifu_head_pc` (приоритет EXU > predictor redirect > steer commit > seq) и сохранение при
  `!ifu_head_pc_upd`; инварианты выравнивания PC (A-env-5).
- FV-014 (расширено в этом проходе): `btb_straddle_arm` (класс rvi_unaligned, handshake,
  fsm_fetch, без redirect/pend); rvclo-гейт `entered_high_ff`; `straddle_pend` блокирует
  steer/arm; `straddle_apply`; `bp_rvclo_squash`/`bp_straddle_squash` ⇒ commit+consumed+
  класс+позиция; advance `q_rptr_next` +2/+3 (без flush); содержимое steer-FIFO по классам;
  arm/apply, захват target/unaligned, сохранение/очистка pend. **Добавлено:** one-hot
  класс-флаги `q_steered_head`/`q_steered_rvclo_head`/`q_steered_straddle_head`;
  независимые выражения `bp_ends_on_word`, `bp_rvclo_pos`, `bp_straddle_pos`;
  `bp_steer_hit` = (SAFE main flag & ends-on-word | RVCLO | STRADDLE) & branch & consumed;
  commit/misfetch partition; SAFE commit ⇒ ends-on-word и несовместен с rvclo/straddle
  squash; исчерпывающий выбор класса commit; SAFE advance: RVI +2 / RVC +1, RVCLO +2,
  STRADDLE +3 (flush wins); `bp_steer_misfetch` ⇒ redirect на `bp_seq_pc` (если не EXU);
  приоритет EXU redirect над steer commit/commit не флашит сам.
- FV-012 (IFU reset): после сброса `ifu_head_pc==0`, очередь пуста, указатели 0,
  `straddle_pend_ff==0`.

**Assumptions (все задокументированы в `fv_ifu.sv`):**
- A-env-1: только начальный reset (`past_valid==0 -> assume(!rst_n)`).
- A-env-2: IMEM отвечает только при наличии pending-запроса
  (`imem_resp_received -> imem_pnd_txns_cnt != 0`).
- A-env-3: EXU обучает только легальные классы BTB (`safe` и `rvclo` не одновременно).
- A-env-4: `hdu2ifu_pbuf_fetch_i == 0` — debug-only путь Program Buffer выведен за скобки.
- A-env-5: **легальное выравнивание PC (bit0=0)** для `exu2ifu_pc_new_i` и PC/target обучения
  BTB/IBTB (RISC-V с RVC — 2-байтное выравнивание; bit1 может быть 1;
  `scr1_pipe_exu.sv:204,805,844` `SCR1_JUMP_MASK=32'hFFFF_FFFE`; `scr1_pipe_bpred.sv:64-70,111` —
  immediate с LSB 0). Проверяются инварианты `ifu_head_pc[0]=0`, `pc_new_i2[0]=0`,
  `bp_any_target[0]=0`, `bp_predict_pc[0]=0`, `bp_seq_pc[0]=0`, BTB hit target[0]=0,
  RAS/IBTB target[0]=0, `ifu2imem_addr_o[1:0]=0`.
- A-env-6: **контракт stop_fetch/IDU уровня ядра**: `pipe2ifu_stop_fetch_i = wfi_run2halt |
  fetch_pbuf` (`scr1_pipe_top.sv:304-307`, pbuf выключен A-env-4 → только импульс WFI run→halt,
  `exu.sv:732`); во время halt EXU queue barrier держит `exu2idu_rdy_o=0`
  (`exu.sv:385,1025`) ⇒ `idu2ifu_rdy_i=0`, возобновление — только через EXU redirect
  (`exu.sv:802`). Формально: после импульса `stop_fetch` и до EXU redirect
  `assume(!idu2ifu_rdy_i)`.
- A-env-7: **когерентность обучения EXU→IFU с потоком потреблённых инструкций.** В ядре EXU
  обучает на retired-инструкции (`scr1_pipe_exu.sv:934-957`): `btb_upd_pc = pc_curr_ff`,
  `btb_upd_target = jb_new_pc` (фактическая цель), `safe = ~(pc[1]^instr_rvc)`,
  `rvclo = instr_rvc & ~pc[1]`, `is_cond = branch_req`; IBTB: `upd_pc = pc_curr_ff`,
  `target = jb_new_pc`. Для прямых JAL/branch `jb_new_pc = PC + imm` = ровно предикторная цель
  IFU (`bp_predict_pc`) той же выбранной инструкции. Harness хранит последние `HIST=6`
  потреблённых инструкций (PC, цель предиктора, класс) и требует, чтобы каждый импульс
  обучения BTB/IBTB ссылался на одну из них с совпадающими ПК/целью/классом (для IBTB цель
  произвольна — регистровая). Исключает несогласованное обучение (цель ≠ фактическая цель
  инструкции, обучение для никогда не выбранного PC). Self-modifying code (устаревшая запись
  BTB после смены слова инструкции) вне области: RISC-V требует `fence.i`.
Все остальные входы (IMEM data/ack/response, IDU ready вне halt, EXU redirect/training data)
произвольны каждый такт.

**Результаты в целевой конфигурации (`-DSCR1_CFG_RV32IMC_MAX`, A-env-1..7):**
- `DEPTH=6`: **PASSED** (15.2 с; с A-env-1..5/6; A-env-7 только сужает окружение).
- `DEPTH=7`: **PASSED bounded** (41.9 с).
- `DEPTH=8`: **PASSED bounded** — в этом проходе финальный default-прогон 52.5 с
  (первый прогон под параллельной нагрузкой 86.9 с); в прошлом проходе 43.8 с — ПОСЛЕ
  добавления A-env-7. До A-env-7 на depth 8 был FAIL `q_ocpd_h > 8` (см. «История» ниже:
  artifact несогласованного обучения BTB).
- `DEPTH=9`: **PASSED bounded** (95.7 с; прошлый проход; в этом проходе не перепроверялся).
- `DEPTH=10`: **PASSED bounded** — в этом проходе BMC-only 327.4 с (при параллельной
  нагрузке z3); в прошлом проходе 215.8 с.
- **Covers:** **17/17** на `COV_DEPTH=10` (497.9 с в этом проходе; `COV_TIMEOUT=600`):
  cover `bp_steer_commit && bp_straddle_squash` и новый `bp_straddle_squash && +3`
  достигаются на поздних шагах — нужен цикл обучение straddle-ветки → возврат на её слово
  → hit→arm→apply→commit (в предыдущем проходе — шаг 9; при 180 с z3 не успевал).
  В неудачной попытке этого прохода (параллельно с depth-10 BMC, таймаут 420 с) было
  достигнуто 15/17 и не осталось времени на эти два straddle-cover'а — это таймаут
  решателя, а не нарушение свойств; одиночный default-прогон (`DEPTH=8` + covers +
  мутации) прошёл 17/17. Новые FV-014 covers SAFE commit (шаг 7), RVCLO commit +2
  (шаг 7) и EXU redirect над steer commit (шаг 7) достигнуты на малых шагах. Таким
  образом straddle-squash и SAFE/RVCLO/EXU-priority пути FV-014 в когерентном
  окружении невакуумны.

**История контрпримеров и их разбор (для прозрачности):**
0. **Depth-8 (до A-env-7) — artifact несогласованного обучения BTB/IBTB (НЕ дефект baseline).**
   По VCD (`cex_d8.vcd`, 8 тактов): на t=10 EXU обучает BTB для PC `0x74` с target `0x40004`
   и `safe=1`, тогда как в IMEM по `0x74` лежит JAL `0x61a000ef` с фактической целью `0x68E`
   (BTFN на голове `0x74` даёт `bp_predict_pc=0x68E`, t=40). BTB-steer на слове `0x74`
   (query word `imem_addr_ff=0x1d`) уводит fetch на `0x40004`; на t=20/25 EXU «обучает» BTB
   для никогда не выбранного PC `0x40004` с target `0x7FC` и классом straddle
   (`safe=0, rvclo=0`), из-за чего слово `0x40004` помечается straddle-флагом. На t=40
   голова `0x74` делает `bp_steer_commit` с `ifu_head_pc <= bp_predict_pc = 0x68E` без flush,
   хотя в очереди слово `0x40004`; на t=50 голова `0x68E` (bit1=1) + straddle-флаг →
   `bp_straddle_squash`, `q_rptr_next = 4+3 = 7` при `q_wptr_next = 6` → `q_rptr=7 > q_wptr=6`,
   `q_ocpd_h=15`. В ядре `btb_upd_target = jb_new_pc` той же инструкции
   (`exu.sv:934-957`), поэтому target BTB для PC `0x74` всегда равен фактической цели JAL,
   а обучение для никогда не выбранного PC невозможно. Это **out-of-contract вход harness**
   (неограниченное несогласованное обучение EXU↔IMEM), а не дефект target baseline;
   закрыт A-env-7 (исключён из доказательной базы; отдельное наблюдение для excluded/out-of-contract
   окружения, аналогично F18).
1. Custom-конфигурация (`SCR1_NO_DEC_STAGE` = исключённая F18/OI-02), первый след
   `pc_new_i2=0x3` / `ifu_head_pc=0x3` (bit0=1) — **out-of-contract** нечётный байтовый PC;
   A-env-5 добавлен, след заменён.
2. Custom-конфигурация (F18), с A-env-5: depth 7 FAIL (50.5 с), легальный PC
   `ifu_head_pc=0xb02b6` (bit0=0, bit1=1): bypass `SCR1_BYPASS_RVI_RDATA_QUEUE` + straddle
   squash +3 → `q_rptr=3 > q_wptr=2`, `q_ocpd_h=15`. Наблюдение для **исключённой** F18
   конфигурации (не baseline-дефект).
3. Целевая конфигурация без A-env-6: depth 7 FAIL (44.9 с) на шаге 6 — импульс
   `pipe2ifu_stop_fetch_i=1` при `idu2ifu_rdy_i=1` (в ядре невозможно: halt ⇒ rdy=0);
   после A-env-6 depth 7 PASS.
4. Целевая конфигурация с A-env-1..6: depth 7 PASS, depth 8 FAIL → разобран в п.0 (A-env-7).
5. Целевая конфигурация с A-env-1..7: depth 6,7,8,9,10 PASS bounded (depth 10 — 215.8 с);
   covers 17/17 на depth 10 (497.9 с в этом проходе). Unbounded-доказательство интеграции не выполнялось.

**Не сделано / остаётся:** unbounded/k-induction для IFU и EXU (k-induction не индуктивен);
FV-010 и EXU-сторона FV-009/F-018/F-019 **выполнены bounded** (depth 4/5, covers 32/32,
7/7 мутаций — см. §5b); временная сшивка liveness EXU↔IFU не формализована; **FV-016**:
когерентное обучение и limitation зафиксированы bounded; D-02 fix A (`7781aa6`) закрывает
SMC+`fence.i` путь, но target-mismatch corrupt/non-SMC direct-BTB не обнаруживается —
требуется снятие ограничения (EXU target compare, BPU-A-025/F-016); FV-016 не закрыт,
M4 OPEN; F-019 IRQ/retire-нюанс — открытое наблюдение; **FV-014**: safe-class/priorities
расширены bounded (covers 17/17, IFU-мутации 2/2), но unbounded/GSHARE/default sizes
открыты; default sizes BHT1024/BTB256/IBTB64 не доказаны; 4-state X-checks не
выполнялись; F18 formal не завершён (только наблюдение по контрпримеру). Текущий re-run
на baseline `71a681a` (fixed RTL) PASSED (leaf 59/4-4, EXU d4 c32/32+7/7, IFU d8 c17/17+2/2),
historical `171a073`/`f9eeb05` — тот же результат; FORMAL4 — §9; те же bounded/small-config ограничения;
см. верхний блок.

## 5b. EXU training harness — FV-010, FV-016 (и EXU-сторона FV-009/F-018/F-019)

**Сделано.** Построен harness [`fv_exu.sv`](./fv_exu.sv) и скрипт
[`run_exu_formal.sh`](./run_exu_formal.sh) на **реальном RTL**:
`scr1_pipe_exu.sv` + `scr1_pipe_idu.sv` (комбинационный декодер, так что легальность
команд IDU→EXU — это реальный контракт декодера, а не предположение) +
`scr1_pipe_ialu.sv` + `scr1_pipe_lsu.sv`, а также реальные `scr1_pipe_btb.sv` и
`scr1_pipe_ibtb.sv` (инстанцированы малыми `P_SIZE=8`, `IDX_W=3`), ведомые реальными
training-выходами EXU. Конфигурация — целевая `-DSCR1_CFG_RV32IMC_MAX` (DBG/TDU присутствуют,
но их входы удерживаются неактивными — A-exu-2); include — дефолтный (`BHT=1024` →
`SCR1_BP_BHT_IDX_W=10`, gshare off). BHT-таблица 1024 записей в harness **не инстанцируется**
(непрактично для BMC); импульс/индекс/значение BHT проверяются на границе EXU, а поведение
таблицы — leaf-доказательством FV-001/002 (`fv_bht.sv`, `P_SIZE=16`).

**Подготовка RTL (только представление/синтаксис, см. `rtl_prepare.py`).**
BTB/IBTB — unpacked→packed (для probe-шин), как в листовых harness. Добавлен kind
`search_ms1`: `scr1_pipe_ialu.sv` подключает `scr1_search_ms1.svh`, который Yosys 0.71 не
парсит (unpacked struct/arrays, `return`, `endfunction : label`); обе функции в этом
include — мёртвый код (нигде не вызываются), переписаны представленчески (packed,
присваивание имени функции, снятие меток). Логика EXU/IDU/IALU/LSU не менялась; diff
печатается в provenance. Probe-шины подключаются `connect -nomap` после `flatten`
(важно: без `-nomap` Yosys 0.71 теряет связи для алиасных проводов EXU).

**Что доказано (bounded BMC, depth 4 и depth 5).** Все свойства проверяются при
`past_valid && rst_n`; для каждого такта входы IDU (`ifu2idu_instr_i`, `ifu_vd`,
`imem_err`), MPRF/CSR/DMEM-данные, `csr2exu_irq_i`, `mstatus_mie_up` и направление ветвей
произвольны (кроме A-exu-1..5 ниже).

- **BHT training (FV-010, F-006/F-019):**
  `exu2ifu_bp_upd_vd_o == (retire && branch_req)` (retire = `exu_queue_vd & exu_rdy` =
  `exu2pipe_instret_o`), т.е. импульс ровно на retired conditional branch;
  `exu2ifu_bp_upd_taken_o == IALU branch condition` (независимая модель сравнения
  `op1/op2` по `ialu_cmd`, не выражение RTL); `exu2ifu_bp_upd_index_o == bp_index_ff`
  (carried fetch index) и **инвариант индекса**: при `gshare off` для валидной очереди
  `bp_index_ff == pc_curr_ff[10:1]`, а при обучении
  `exu2ifu_bp_upd_index_o == pc_curr_ff[10:1]`. Нет обучения при
  `!retire`/`!branch_req`/`exu_exc_req`/`take_exc`; коды BHT (taken/NT) покрыты covers.
- **BTB training (F-010):** `exu2ifu_bp_btb_upd_vd_o == (retire && (branch_taken ||
  (jump_req && sum2_op==PC_IMM)))` — только retired taken conditional branch или direct
  jump (`jal`/`c.jal`/`c.j`); нет обучения для not-taken, indirect/return
  (`sum2_op==REG_IMM`), trap/не-retired. Поля: `pc==pc_curr_ff`,
  `target==jb_new_pc` (независимая адресная модель), `safe == ~(pc[1]^instr_rvc)`,
  `is_cond == branch_req`, `rvclo == instr_rvc & ~pc[1]`, `safe & rvclo` несовместны.
  **Stored entry (BTB8):** после импульса запись по `wr_idx=PC[4:2]` имеет
  `valid=1`, `tag=PC[31:5]`, `target/safe/is_cond/rvclo` = переданным полям и
  **`bht_index_q[wr_idx] == PC[10:1]`** (дефолтная ширина BHT-индекса 10 — буквально).
  Без импульса состояние BTB не меняется (сравнение с предыдущим состоянием, все поля).
- **IBTB training (F-010 / F-027):** `exu2ifu_bp_ibtb_upd_vd_o == (retire &&
  jump_req && sum2_op==REG_IMM)`; `pc==pc_curr_ff`, `target==jb_new_pc`; нет обучения для
  direct jump (`PC_IMM`), ветвей, trap, не-retired. **Наблюдение RTL:** IBTB обучается
  на **всех** retired indirect jump, включая возвраты (`jalr`/`c.jr`/`c.jalr` —
  комментарий RTL `scr1_pipe_exu.sv:949-954`: «Returns are trained here too but never
  predicted (RAS wins)»). Это соответствует RTL и формулировке плана «resolved indirect
  jump»; cover `ibtb_upd_vd && is_ret_cmd` подтверждает достижимость. Для возвратов
  предсказание идёт из RAS (RAS priority в IFU), не из IBTB. **Stored entry (IBTB8):**
  запись по `wr_idx=PC[3:1]` имеет `valid=1`, `tag=PC[31:4]`, `target==jb_new_pc`;
  без импульса состояние не меняется. Для дефолтного `P_SIZE=64` (`IDX_W=6`) формулы
  RTL дают `idx=PC[6:1]`, `tag=PC[31:7]` (`scr1_pipe_ibtb.sv:45-48`), но формально на
  64 записях дефолтный размер не доказан (как и leaf FV-013).
- **RAS:** в EXU **нет** training-канала RAS; push/pop/link выполняются спекулятивно в
  IFU (`scr1_pipe_ifu.sv:1287-1312`), `ras_flush_i=1'b0` (A-05). EXU проверяет только
  carried RAS prediction и `ras_hit`; F-015 (wrong-path RAS) этим harness не покрывается
  (leaf FV-006 — только политика стека; FV-015 остаётся открытым).
- **Mispredict/redirect (EXU-side FV-009/F-016/F-018):**
  независимые определения `jb_taken`, `jb_new_pc`, `inc_pc`, `bp_dir_pred`, `ras_hit`,
  `ibtb_hit`, `bp_mispredict` и `bp_recover_seq`; маска `ras_hit|ibtb_hit` всегда
  подавляет mispredict; классификация по классам (ветвь/taken-NT, direct jump, non-return
  indirect, return, non-control) при A-exu-3. `exu2ifu_pc_new_req_o` — точная OR-сумма
  источников; при mispredict запрос выставляется в том же такте (EXU-side «не потерян»);
  приоритет цели: `init_pc > {trap,irq,mret} > wfi_run_start > fencei > bp_recover_seq >
  default(jb_new_pc)`; для not-taken mispredict цель = RVC-aware `inc_pc` (`+2/+4`), для
  taken — `jb_new_pc` (LSB=0).
- **FV-016 (target coherence + limitation; bounded, НЕ закрыт):**
  - *Когерентное обучение (PROVEN bounded, depth 5):* для любого BTB-обновления
    `exu_btb_upd_target == probe_jb_new_pc == (PC + imm) & 32'hFFFF_FFFE` (независимая
    PC+imm модель `direct_target_ref`); direct jump обучает BTB ровно при retire и
    target == `PC+imm`; taken conditional branch — та же формула; **stored entry**
    (BTB8) после обучения имеет `target_q[idx] == prev_jb_new_pc` (разрешённая цель).
    Для direct taken jump `bp_mispredict == 0`, `probe_jb_taken == 1`; при coherent BTB
    hit (`btb_hit && btb_target == jb_new_pc`) direct jump не даёт mispredict/redirect.
    Для conditional branch при совпадающей цели mispredict остаётся direction-only
    (`!predicted_taken`), т.к. BTB несёт только цель, а не направление.
  - *Ограничение (зафиксировано свойством + witness-cover; owner decision/waiver
    BPU-A-025/F-016):* EXU не переносит BTB-target для direct jump/branch и не сравнивает
    его. Свойство: при `direct_taken_vd && btb_hit && btb_target != jb_new_pc` (corrupt /
    stale / self-modified entry) target-mismatch mispredict/redirect **не возникает**:
    для direct jump `bp_mispredict == 0` и `!redirect_mispred`; для taken conditional
    branch `bp_mispredict == !predicted_taken` (чисто direction-only). Cover
    `direct_taken_vd && probe_exu_rdy && btb_hit && (btb_target != jb_new_pc_ref) &&
    !probe_bp_mispredict` **достигнут на depth 5** (32/32 covers) — mismatch-сценарий
    невакуумен. В реальном ядре PC не переиспользуется с другой инструкцией без
    `fence.i` (self-modifying code вне области), поэтому целостность цели обеспечивается
    когерентным обучением; аппаратного обнаружения corrupt direct-BTB target нет.
    Это ограничение baseline, не FV-010-дефект; **FV-016 не закрывается** без решения
    владельца (waiver/архитектурное требование). Мутации `btb_target_direct` (искажение
    target для direct jump) и `direct_mispredict` (ложный mispredict на direct jump)
    **CAUGHT**.
  - *Update (fixed RTL `f9eeb05`, 2026-12-24):* D-02 fix A (`7781aa6`: `btb_flush_i` on
    `FENCE.I`, EXU `exu2ifu_fencei_o`) **closes the SMC + `fence.i` path** that reached the
    limitation in the historical run (SMC diagnostics 3/3 PASS; `bpu_smc_btb*`); the
    **corrupt / non-SMC** target-mismatch limitation remains (no EXU BTB-target compare;
    variant B not implemented). Re-run on `f9eeb05` PASSED (EXU BMC d4, covers 32/32,
    mut 7/7); **FV-016 is not closed; M4 OPEN**; owner requires removal of the limitation.
- **Trap/exception/IRQ (F-019, EXU-часть):** при `exu_exc_req`/`take_exc` training
  подавлен (следствие реального контракта IDU: `exc_req -> !branch_req && !jump_req` и
  A-exu-4/A-exu-5); cover «exceptioning retired instruction без training» достигнут.
  **Нюанс IRQ:** training не гейтится `exu2csr_take_irq_o`; если IRQ взят в том же такте,
  что и retiring control transfer (`exu_queue_vd & rdy`), инструкция считается
  retired (`instret=1`, `mepc=next PC`), и обучение происходит. Это достижимо и покрыто
  cover'ом `retire && branch_req && take_irq`; ранее IRQ не генерировались в среде
  (A-03, `OI-03`), теперь C31/OI-03 интегрирован: `bpu_irq_soft/ext/timer` генерируют
  soft/ext/timer IRQ в симуляции (ISS lock-step/core/X4 PASS), но формальный harness
  (RTL identical) не перезапускался, поэтому это по-прежнему зафиксировано как
  поведение/вопрос, а не как дефект. Утверждение «training подавлен при IRQ» в RTL **не** выполняется для
  одновременного IRQ+retire; для исключений — выполняется.
- **Reset (EXU-часть FV-012):** после reset `pc_curr_ff == SCR1_RST_VECTOR (0x200)`,
  `exu_queue_vd=0`, training-импульсы 0, BTB/IBTB valid=0.

**Assumptions (A-exu; все в `fv_exu.sv`):**
- **A-exu-1:** только начальный reset (`past_valid==0 -> assume(!rst_n)`); дальнейшие
  входы/сброс произвольны.
- **A-exu-2:** debug/TDU-входы неактивны (`hdu2exu_*` = 0/`no_commit` и т.д.;
  `tdu2exu_*`, `tdu2lsu_*` = 0) — debug-only пути вне области (аналогично A-env-4 для IFU).
  HDU/TDU-логика остаётся в модели, но в idle-состоянии.
- **A-exu-3:** когерентность carried IFU-метаданных с инструкцией, **в момент успешного
  enqueue** (`exu_queue_en && !exu2ifu_pc_new_req_o`):
  (i) `ifu2exu_bp_index_i == enq_pc[10:1]`, где `enq_pc = queue_vd ? pc_curr_next : pc_curr_ff`
  (формула IFU `ifu2exu_bp_index_o = ifu_head_pc[10:1] ^ gshare_hash`, gshare off);
  (ii) `ifu2exu_bp_predicted_taken_i` = 1 для direct jump, 0 для non-branch/indirect,
  для conditional branch произвольно (bpred: JAL/`c.jal` taken, JALR/non-branch 0);
  (iii) `ifu2exu_bp_ras_vd_i` только для return-класса (`jalr`/`c.jr` с rs1∈{x1,x5},
  rd∉{x1,x5} для RVI), `ifu2exu_bp_ibtb_vd_i` только для non-return indirect; они
  взаимоисключающие. Это контракт IFU→EXU; IFU-сторона формулы индекса и классов
  структурно следует из `scr1_pipe_ifu.sv:1222-1354`, но отдельным формальным
  утверждением в `fv_ifu.sv` не добавлялась (бюджет; см. «Остатки»).
- **A-exu-4:** CSR-контракт: `csr2exu_rw_exc_i` только при CSR-доступе
  (`exu2csr_r_req_o || exu2csr_w_req_o`; `scr1_pipe_csr.sv:984`), `csr2exu_new_pc_i[0]=0`
  (halfword-aligned trap/MRET PC при RVC).
- **A-exu-5:** DMEM-контракт: ответ памяти `RDY_OK/RDY_ER` только при активной транзакции
  (LSU FSM BUSY; аналог A-env-2 для IMEM). Без этого произвольный `RDY_ER` при отсутствии
  LSU-запроса давал ложный `lsu_exc_req` на любой инструкции (найденный контрпример:
  JALR с `dmem_resp=RDY_ER` и `lsu_req=0`; в ядре невозможно). Входы IDU-инструкций,
  MPRF-данные, DMEM-канал/ответы (в рамках A-exu-5), `csr2exu_irq_i`,
  `mstatus_mie_up_i` — произвольны.

**Результаты (`RESULTS_exu.log`, прогон `DEPTH=5`, HEAD `20dada3`):**
- Сборка: 969 589 байт smt2, 2.1 с; warnings только про свободные top-входы.
- **BMC depth 5:** PASSED, 160.3 с (bounded; НЕ unbounded; с новыми FV-016 assert-ами;
  до расширения было 90.8 с). **BMC depth 4 (default):** PASSED, 4.3 с; covers 32/32 depth 5 (51.6 с); 7/7 мутаций.
- **Covers depth 5:** 32/32, 52.8 с (BHT taken/NT, halfword PC, ненулевой индекс; BTB
  cond/direct/safe/rvclo/NT/indirect; IBTB non-return/return/direct; non-retired
  stalled; exception без training; IRQ+retire; mispredict taken/NT; redirect; RAS/IBTB
  hit/miss; trap/irq/mret/fencei redirect; stored BTB/IBTB entries; **FV-016**: coherent
  direct-jump training, coherent BTB hit без mispredict, target-mismatch witness). Cover
  «stalled conditional branch» невозможен с реальным IDU/EXU (ветвь не стопится:
  `ialu_rdy=1`), заменён на достижимый «stalled instruction без training»; универсальные
  свойства «нет обучения при `!retire`» остаются доказанными для произвольных входов.
- **Мутации 7/7 CAUGHT** (BMC counterexample, ≤5 с каждая): неверный BHT-индекс;
  инвертированный BHT taken; BTB training на not-taken ветви; IBTB training на direct
  jump; BHT training без гейта `branch_req` (обучение на non-control/trap/load);
  **FV-016**: `btb_target_direct` (target direct jump искажён `^4`) и
  `direct_mispredict` (ложный mispredict на direct jump).
- **k-induction:** отдельная попытка `yosys-smtbmc -s z3 -i -t 2` на том же smt2
  завершилась `Temporal induction failed!` за 16.9 с (induction step: assert'ы BTB
  training legality на `fv_exu.sv:649-650` — из произвольного состояния очередь может
  содержать нелегальную комбинацию, т.е. инвариант IDU-контракта/очереди не индуктивен
  без явных state-инвариантов). `WITH_IND=1` воспроизводит попытку; **unbounded-
  доказательства нет**, заявляется только bounded BMC.

**Ограничения FV-010/FV-016 (честно):** bounded BMC depth ≤5, не unbounded/k-induction;
BHT-таблица 1024 не инстанцирована (только EXU-выходы + leaf FV-001/002 на 16 записях);
BTB/IBTB `P_SIZE=8`; дефолтные размеры BHT 1024 / BTB 256 / IBTB 64 не доказаны;
4-state X не проверялся; RVM-датапас (MUL/DIV) и LSU присутствуют в модели, но их
функциональная корректность не является целью; A-exu-1..5 не утверждены ревью; **FV-016
не закрыт** — доказано лишь bounded coherent learning, а design limitation (EXU не
обнаруживает corrupt/mismatch direct-BTB target) зафиксирована; D-02 fix A (`7781aa6`)
закрывает SMC+`fence.i` путь, corrupt/non-SMC остаётся, owner (2026-12-21) требует снятия
ограничения (EXU target compare, BPU-A-025/F-016), **M4 OPEN**; FV-018 (полная
recovery/архитектурная эквивалентность), FV-019 (IRQ, traps в ядре) закрыты только в
EXU-части; FV-009 остаётся bounded и без формальной временной сшивки EXU↔IFU.

## 6. Дефолтные конфигурации, таймауты и триаж RAS `P_DEPTH=2`

- **RAS `P_DEPTH=2` FAIL — триаж закрыт: артефакт harness/инструмента, НЕ баг RTL.**
  Причина: `scr1_pipe_ras.sv` включает `scr1_arch_description.svh`, где на unit-scope объявлен
  `parameter int unsigned SCR1_RAS_DEPTH = 4;` (строка 163). Yosys 0.71 разрешает имя
  `SCR1_RAS_DEPTH` внутри `scr1_pipe_ras` в пользу unit-scope параметра и игнорирует
  одноимённый параметр модуля (`parameter ... SCR1_RAS_DEPTH = 4` в заголовке). В результате
  `chparam -set P_DEPTH 2` (через `.SCR1_RAS_DEPTH(P_DEPTH)` в `fv_ras`) элаборировал DUT
  по-прежнему на 4 записи (`stack_q_valid[3:0]`, `stack_q_ra[127:0]`), тогда как модель и
  probe harness были на 2 записи → FAIL `fv_ras.sv:108/109/131/132` на шаге 6 (depth 7).
  Минимальный репро: `parameter int unsigned D=4; module m #(parameter int unsigned D=8)
  (input [D-1:0] x, output [D-1:0] y); ...` + `chparam -set D 2 m` → ширина провода 4.
  Исправление: `rtl_prepare.py ras_inc` удаляет unit-scope `SCR1_RAS_DEPTH` только в копии
  include для RAS-сборки (`-Iinc_ras`); параметр/логика модуля не тронуты. После правки
  `P_DEPTH=2`, `4`, `8` проходят BMC depth 12 + k-induction unbounded (времена в таблице §4)
  и 10/10 covers. Независимая directed-проверка неизменённого RTL в `iverilog` при
  `SCR1_RAS_DEPTH=2` подтверждает LIFO/overflow/underflow: push A,B,C → top C, pop → B,
  pop → empty (старейшая запись A вытеснена). Вывод: для config-matrix RAS 2/4/8 доказаны;
  дефекта RTL нет. Примечание: в IFU глубина RAS задаётся unit-scope `SCR1_RAS_DEPTH`
  (`.SCR1_RAS_DEPTH(SCR1_RAS_DEPTH)`), т.е. смена только дефолта модуля на IFU не влияет.
- **BHT default (`P_SIZE=1024`)**: `-i -t 2` не завершился за 200 с (z3, max RSS 577 МБ,
  rc=124; `RESULTS_extra.log`); `-i -t 1` завершается за 3.3 с FAIL на reset-проверках
  `fv_bht.sv:154–157`, т.к. reset/prev-свойствам нужны 2 шага истории — это не результат по
  существу. Причина: packed-массивы 1024×2 бит в RTL/модели после `write_smt2` дают широкие
  мультиплексоры; z3 5.4.1 плохо масштабируется. Размер smt2: bht1024 — 2.0 МБ.
- **BTB default (`256`) и IBTB default (`64`)**: `-i -t 2` не завершились (btb256: 200 с,
  max RSS 1.62 ГБ; ibtb64: 300 с, max RSS 369 МБ; rc=124); в отчётной базе только
  малые конфигурации (`P_SIZE=8`). `WITH_DEFAULT=1 ./run_formal.sh` воспроизводит попытки с
  `DEFAULT_TIMEOUT` (по умолчанию 90 с) и фиксирует TIMEOUT/INCOMPLETE.
  Параметрическое доказательство для произвольного `P_SIZE` Yosys не поддерживает; доказаны
  только конкретные размеры, что не является полным параметрическим аргументом.
- **Инструменты**: обычные `sby`/`smtbmc` отсутствуют; `yowasp-sby` не использовался;
  других SMT-солверов нет. Yosys 0.71 (WASI) требует `async2sync; dffunmap` перед
  `write_smt2` при асинхронном сбросе; не умеет member access к массиву packed-структур
  (обход — flatten RAS в `rtl_prepare.py`) и не поддерживает `->` в immediate-assert
  парсере (в `fv_ifu.sv` импликации записаны как `!A || B`); неверно разрешает
  unit-scope/модульные одноимённые параметры (см. RAS выше). `yosys-smtbmc` не всегда
  возвращает ненулевой код при FAIL — скрипты проверяют `Status: PASSED/FAILED` в логе.

## 7. Мутационные проверки («зубы»)

Мутации вносятся только в копии RTL в `/tmp` (скрипт делает это автоматически); оригинал
`scr1/src/**` не меняется. Все 4 листовые мутации пойманы (BMC counterexample):

| Мутация | Где (копия в `/tmp`) | Прогон | Результат |
|---|---|---|---|
| Снят предохранитель насыщения BHT (`11 -> 00` при taken) | `rtl/bht_mut.sv` | `bht16` BMC depth 8 | **CAUGHT**: `Assert failed fv_bht.sv:108` (state equality), также 110/112/131 (saturation/sticky) |
| BTB: `btb_hit_o = valid_q[rd_idx]` (игнор тега) | `rtl/btb_mut.sv` | `btb8` BMC depth 4 | **CAUGHT**: `fv_btb.sv:147,148,150,202` (hit/alias) |
| IBTB: `ibtb_hit_o = valid_q[rd_idx]` (игнор тега) | `rtl/ibtb_mut.sv` | `ibtb8` BMC depth 4 | **CAUGHT**: `fv_ibtb.sv:103,104,106` |
| RAS: push не сдвигает старые записи вниз | `rtl/ras_mut.sv` | `ras4` BMC depth 8 | **CAUGHT**: `fv_ras.sv:112` (state equality) |

EXU harness (`fv_exu.sv`, `run_exu_formal.sh`) — 7 мутаций, все **CAUGHT** (BMC
counterexample, ≤5 с; детали в [`RESULTS_exu.log`](./RESULTS_exu.log) и §5b):

| Мутация EXU (копия в `/tmp`) | Где | Прогон | Результат |
|---|---|---|---|
| Неверный BHT-индекс (`exu_bp_index ^ 1`) | `rtl/exu_bht_index.sv` | `mut_bht_index` BMC depth 5 | **CAUGHT**: assert инварианта индекса (fv_exu.sv:647) |
| Инвертированный BHT taken | `rtl/exu_bht_taken.sv` | `mut_bht_taken` | **CAUGHT**: assert taken value (fv_exu.sv:648) |
| BTB training на not-taken ветви (`btb_train_taken = branch_req | direct`) | `rtl/exu_btb_nt.sv` | `mut_btb_nt` | **CAUGHT**: assert BTB training legality (fv_exu.sv:662) |
| IBTB training на direct jump (снят `REG_IMM` гейт) | `rtl/exu_ibtb_direct.sv` | `mut_ibtb_direct` | **CAUGHT**: assert IBTB training legality (fv_exu.sv:714) |
| BHT training без гейта `branch_req` (на non-control/trap/load) | `rtl/exu_bht_nonctrl.sv` | `mut_bht_nonctrl` | **CAUGHT**: assert BHT training legality (fv_exu.sv:645) |
| **FV-016**: target direct-jump BTB искажён (`jb_new_pc ^ 4`) | `rtl/exu_btb_target_direct.sv` | `mut_btb_target_direct` BMC depth 5 | **CAUGHT**: `exu_btb_upd_target == jb_new_pc_ref` (fv_exu.sv:673) |
| **FV-016**: ложный mispredict на direct jump (добавлен в `bp_mispredict`) | `rtl/exu_direct_mispredict.sv` | `mut_direct_mispredict` BMC depth 5 | **CAUGHT**: `probe_bp_mispredict == mispredict_ref` (fv_exu.sv:622) |

Интеграционный `fv_ifu.sv` (`run_integration.sh`) — **2 мутации FV-014, обе CAUGHT**
(BMC depth 4, ≤1 с; детали в [`RESULTS.log`](./RESULTS.log)/[`RESULTS_extra.log`](./RESULTS_extra.log) и §5):

| Мутация IFU (копия в `/tmp`) | Где | Прогон | Результат |
|---|---|---|---|
| `rvclo_nosteer`: `bp_rvclo_pos` игнорирует `q_steered_rvclo_head` | `rtl/ifu_rvclo_nosteer.sv` | `mut_rvclo_nosteer` BMC depth 4 | **CAUGHT**: `assert (bp_rvclo_pos == ...)` (fv_ifu.sv:541–542) |
| `safe_ends_position`: `bp_ends_on_word = ~(pc[1] | is_rvc)` (неверно для RVC на odd half) | `rtl/ifu_safe_ends_position.sv` | `mut_safe_ends_position` BMC depth 4 | **CAUGHT**: `assert (bp_ends_on_word == ...)` (fv_ifu.sv:540) |

Дополнительно «зубы» IFU подтверждены историей контрпримеров при неполных assumptions
(odd PC → A-env-5; несогласованное обучение → A-env-7; stop_fetch вне контракта → A-env-6).

## 8. Остатки до M4 sign-off

**M4 — OPEN.** Текущий baseline `71a681a` (fixed RTL; re-run 2026-12-25: leaf 59 covers / 4/4 mut;
EXU BMC d4, covers 32/32, 7/7 mut; IFU BMC d8, covers 17/17, 2/2 mut; bounded/small
configs, см. верхний блок; FORMAL4 — §9), но перечисленные ниже остатки не закрыты; owner (2026-12-21)
требует сильнее и **«accepted as-is» не принимает**. D-02 fix A закрывает SMC+`fence.i`
путь; FV-016 corrupt/non-SMC limitation остаётся; дефолтные размеры, unbounded и 4-state
X не доказаны.

- [~] **Дефолтные размеры** `BHT 1024`, `BTB 256`, `IBTB 64`: **bounded**-доказательства
      получены в FORMAL4 (§9): RAS4 unbounded (BMC d12 + k-induction); BHT1024/BTB256/IBTB64
      d3 (d4/k-induction TIMEOUT 90 s); EXU default d4 (58.7 s); IFU default d6 (79.9 s;
      d8 TIMEOUT 300 s). **Unbounded на штатных размерах НЕ доказан (кроме RAS4)** —
      первое требование owner закрыто лишь частично (bounded, с явной глубиной).
- [x] **Depth-8 контрпример (до A-env-7) закрыт как artifact:** несогласованное обучение
      BTB/IBTB (PC `0x74` target `0x40004` при фактической цели JAL `0x68E`; обучение для
      невыбранного PC `0x40004`). Закрыт A-env-7; после него depth 8 PASS. Отдельно:
      формально не проверена F18-конфигурация (`SCR1_NO_DEC_STAGE` определён) — наблюдение
      по depth-7 контрпримеру (`0xb02b6`) относится к excluded/OI-02, не к baseline.
- [ ] Дальнейшие bound'ы (>10) и unbounded-доказательство интеграции (k-induction) —
      не выполнялись; cover straddle-commit требует ~5 мин (COV_TIMEOUT=600 в скрипте;
      при параллельной нагрузке z3 возможен таймаут — прогонять одиночно).
- [ ] FV-007/008/009/011/014 — после исправления/триажа: довести до unbounded (k-induction)
      или явно обосновать bound; **EXU-сторона FV-009 и FV-010 выполнены bounded (§5b)** —
      осталось: k-induction/unbounded для EXU; формальная сшивка EXU→IFU (временная
      liveness «redirect не потерян»); добавить IFU-сторону инварианта `ifu2exu_bp_index_o ==
      head_pc[10:1]` в `fv_ifu.sv` (сейчас это A-exu-3 assumption + структурный факт RTL).
      **FV-014:** расширение safe-class/priorities выполнено bounded (covers 17/17,
      IFU-мутации 2/2); остаток — unbounded/k-induction, GSHARE, дефолтные размеры,
      независимая модель классов и мутации на straddle/приоритеты. **FV-016:** fix A **формально доказан** в FORMAL4 (§9): `fv_btb_flush.sv` leaf —
      P_SIZE=8 PROVEN unbounded, covers 15/15, mutations 2/2; P_SIZE=256 bounded d3;
      EXU-level flush BMC d6 PASS + negative control CAUGHT; IFU flush wiring BMC d6 PASS.
      **Corrupt/non-SMC limitation remains** (EXU не сравнивает BTB target); вариант B —
      только shadow-monitor (d4/d5, 38/38 covers) + proposal, **RTL не менялся**; owner
      требует снятия ограничения (EXU target compare, BPU-A-025/F-016) — **FV-016 не
      закрыт, M4 OPEN**. FV-018/F-019 — только EXU-часть.
- [ ] FV-010: BHT-таблица 1024 в EXU harness не инстанцирована (выходы EXU + leaf FV-001/002
      на `P_SIZE=16`); BTB/IBTB `P_SIZE=8`; дефолтная формула IBTB `PC[6:1]/PC[31:7]`
      следует из RTL-параметра, но формально на 64 записях не доказана; 4-state X нет.
- [ ] FV-012 — формальный reset для EXU и 4-state X-checks (сейчас листовые + bounded IFU
      reset + существующая симуляционная база). **4-state formal — blocker (§9.4):**
      в окружении только 2-state Yosys 0.71 + z3 5.4.1; 4-state formal не выполнен,
      FV-012 4-state **OPEN**; 4-state simulation (C29 X 90/90) — отдельное evidence.
- [~] Повторить листовые доказательства на дефолтных размерах (`BHT 1024`, `BTB 256`,
      `IBTB 64`): **bounded d3 получены (FORMAL4 §9.1)**; unbounded на default-размерах —
      только RAS4; для BHT/BTB/IBTB d4/k-induction TIMEOUT 90 s; нужна оптимизация
      представления/солвера (SymbiYosys/Yosys-Slang, bitwuzla/boolector, иерархическая/
      симметрийная редукция) или параметрический аргумент.
- [ ] Решить по pbuf/debug-пути (A-env-4): проверить head-steer-флаги при
      `hdu2ifu_pbuf_fetch_i` (наблюдалось чтение stale `q_steered` при пустой очереди).
- [ ] Утвердить assumptions (листовые: начальный reset; IFU: A-env-1..7; EXU: A-exu-1..5) и
      cover-трассы (листовые 39/39, IFU 17/17, EXU 32/32) на ревью; обновить таблицу
      Приложения C плана после закрытия интеграционных FV.

---

## 9. FORMAL4 (2026-12-25) — штатные размеры, fix A, вариант B, 4-state

> **Follow-up отчёт:** [`FORMAL4.md`](../proposals/FORMAL4.md); harness/скрипты —
> [`formal4/`](formal4/README.md) (`formal4.patch`, только новые файлы; **RTL не
> менялся**). База: HEAD `46639aa`, RTL identical == `bpd@7781aa6` (sha256 §1).
> **M4 остаётся OPEN.** Формальные прогоны — 2-state, Yosys 0.71 + yosys-smtbmc + z3
> 5.4.1; логи `/tmp/formal4_*`.

### 9.1 Штатные размеры — получены только bounded-доказательства

| Harness | Размеры | Глубина / режим | Результат | Время / оговорка |
|---|---|---|---|---|
| BHT leaf | `P_SIZE=1024` (default) | BMC d3 | **PASSED (bounded)** | 1.63 s; d4 TIMEOUT 90 s; k-induction TIMEOUT 90 s |
| BTB leaf | `P_SIZE=256` (default) | BMC d3 | **PASSED (bounded)** | 22.4 s; d4/k-induction TIMEOUT 90 s |
| IBTB leaf | `P_SIZE=64` (default) | BMC d3 | **PASSED (bounded)** | 2.59 s; d4/k-induction TIMEOUT 90 s |
| RAS leaf | `P_DEPTH=4` (default) | BMC d12 + k-induction | **PROVEN unbounded** | повтор default-размера |
| EXU default | BTB256/IBTB64, `BHT_IDX_W=10`; таблица BHT не инстанцируется | BMC d4 | **PASSED (bounded)** | 58.7 s; covers/mutations на default не перезапускались |
| IFU default | BHT1024/BTB256/IBTB64/RAS4, target config | BMC d6 | **PASSED (bounded)** | 79.9 s; d8 TIMEOUT 300 s; covers/mutations не перезапускались |

**Итог:** штатные размеры **не являются принципиально недоступными** для bounded BMC
(листы — секунды, EXU d4 — ~59 s, IFU d6 — ~80 s), но **unbounded на штатных размерах
НЕ доказан, кроме RAS4**: BHT1024/BTB256/IBTB64 упираются в d4/k-induction TIMEOUT 90 s.
Bounded-результаты — не sign-off unbounded; для unbounded нужна декомпозиция/абстракция/
индукция или более сильный solver ([`FORMAL4.md`](../proposals/FORMAL4.md) §3.5).

### 9.2 Fix A (D-02 flush на `fence.i`) — формально доказан

- **Leaf `fv_btb_flush.sv`** (`formal4/run_btb_flush.sh`): `btb_flush_i` — свободный вход
  (не tied 0), независимая модель учитывает flush с приоритетом над записью.
  **P_SIZE=8:** BMC d4 PASS (7.3 s) + k-induction `-i -t 2` **PROVEN unbounded** (51.3 s);
  covers **15/15**; мутации **2/2 CAUGHT** (`no_clear`, `wr_not_gated`). **P_SIZE=256:**
  BMC d3 PASS (16.4 s); d4/k-induction TIMEOUT 90 s; covers d8 — 8/15 (timeout 60 s);
  обе мутации CAUGHT. Доказано: flush очищает весь `valid_q`, подавляет same-cycle запись,
  после flush нет stale hit; при `flush=0` исходная семантика сохраняется.
- **EXU-level flush** (`run_exu_fencei_flush.sh`): `btb_flush_i` подключён к реальному
  `exu_fencei`, модель учитывает flush; BMC d4 PASS (2.65 s), d5 PASS (146.3 s),
  **d6 PASS (292.8 s)**; covers **35/35** depth 5; **negative control d6 — CAUGHT**
  (160 s; d5 — MISSED: witness `exu_fencei && valid != 0` на шаге 4, assertion
  `prev_fencei -> valid==0` проверяется на шаге 5, поэтому нужен depth ≥6).
- **IFU-level flush wiring** (`run_ifu_fencei_flush.sh`): `exu2ifu_fencei_i ->
  i_btb.btb_flush_i`; малая конфигурация BHT16/BTB8/IBTB8/RAS4, target config:
  **BMC d6 PASS** (6.4 s); covers d8 — 17/19 (оба новых flush-cover достигнуты; 2 старых
  cover требуют depth 10); **negative control CAUGHT** (8 s).
- **Что доказано / не доказано:** fix A закрывает **SMC + `fence.i`** путь (семантика
  flush unbounded на P_SIZE=8; EXU/IFU wiring — bounded d6; сквозного miter EXU+IFU нет).
  **Corrupt/SEU/non-SMC target mismatch остаётся** — EXU не переносит и не сравнивает BTB
  target; **FV-016 limitation не снят**.

### 9.3 Вариант B (EXU target compare) — shadow-monitor + proposal, RTL не менялся

- `run_fv016_variantB.sh` добавляет в копию `fv_exu.sv` shadow-монитор:
  `varB_target_mismatch = direct_taken_vd && btb_hit && (btb_target != jb_new_pc_ref)`,
  `varB_mispredict = probe_bp_mispredict | varB_target_mismatch`.
- **BMC d4 PASS** (4.25 s), **d5 PASS** (113.3 s); covers **38/38** depth 5 (включая
  witness mismatch на direct jump/branch и coherent hit). Свойства: нет mismatch →
  поведение совпадает с baseline; mismatch на direct taken → mispredict + redirect на
  `jb_new_pc`; coherent hit / не-direct → mismatch невозможен.
- Это **спецификация/монитор**, не RTL-реализация: **RTL-вариант B не применялся**,
  area/timing не измерялись. Proposal (sideband BTB target + компаратор в EXU, контракт
  D-02, объём изменений) — [`FORMAL4.md`](../proposals/FORMAL4.md) §4.4. Если owner
  требует снять corrupt/non-SMC limitation — реализовать вариант B и обновить
  `fv_exu.sv`/UVM/SMC-тесты; иначе — явно сузить waiver BPU-A-025/F-016.

### 9.4 4-state formal (FV-012) — tool blocker, OPEN

- В окружении **нет 4-state formal tool**: единственный работающий flow — Yosys 0.71 +
  yosys-smtbmc + z3 5.4.1, строго **2-state**. `sby`/Boolector/Bitwuzla/Yices/cvc5/Pono/
  VC Formal/JasperGold/Questa Formal отсутствуют; VCS X-2025.06 — только симуляция.
- 2-state проба: uninitialized reg → свободный Bool; `1'bx` → 2-state константа; в SMT2
  нет 4-state значений. **4-state formal не выполнен; FV-012 4-state — OPEN (blocker).**
- 4-state **симуляция** — отдельное evidence: C29 X-sweep **90/90** core runs + L1 130/0
  ([`x4_xcheck.md`](../x4_xcheck.md)); 2-state formal reset-часть FV-012 остаётся
  (leaf unbounded, IFU/EXU bounded).

### 9.5 Статус M4 после FORMAL4

**M4 — OPEN** («accepted as-is» не заявляется). Закрыто/усилено: default-size bounded
(BHT1024/BTB256/IBTB64 d3, EXU d4, IFU d6; RAS4 unbounded); fix A формально доказан
(SMC+`fence.i`); вариант B специфицирован и проверен как shadow-monitor. Остаётся:
unbounded на штатных размерах (BHT/BTB/IBTB/EXU/IFU; только RAS4 закрыт), IFU default
covers/mutations/k-induction, сквозной miter EXU↔IFU, **FV-016 corrupt/non-SMC**
(вариант B или сужение waiver), 4-state formal (FV-012, tool blocker), ревью assumptions
A-env/A-exu, unbounded FV-007/008/009/011/014, FV-018/019 полностью.
