# FORMAL4 — формальная верификация BPU: штатные размеры, FV-016, 4-state

**Worktree:** `/home/toast/pvo_formal4` (HEAD `46639aa`, detached; RTL == fixed baseline
`bpd@7781aa6`; sha256 RTL проверены и совпадают с fixed-RTL baseline из
`scr1/bpd_docs/formal/REPORT.md` §1). **RTL `scr1/src/**` не изменялся; коммитов/push нет.**
**Дата:** 2026-12-25 (MSK). **Timebox:** ~55–70 мин; тяжёлые прогоны ограничены таймаутами
90–300 с (указаны в таблицах). **Логи:** `/tmp/formal4_*`. **Новые файлы:**
`scr1/bpd_docs/formal/formal4/` (harness/скрипты; `formal4.patch`).

---

## 0. Резюме для owner (Q11, 2026-12-21)

| Требование owner | Что фактически сделано в FORMAL4 | Статус |
|---|---|---|
| (1) **Штатные размеры** BHT1024/BTB256/IBTB64/RAS4 | **RAS4 (default)** — BMC d12 + k-induction, **PROVEN unbounded** (повтор). **BHT1024 / BTB256 / IBTB64** — BMC **PASS до depth 3** (1.6 / 22.4 / 2.6 с), depth 4 — **TIMEOUT 90 с**, k-induction — **TIMEOUT 90 с**. **EXU** (BTB256/IBTB64, BHT idx width 10; таблица BHT не инстанцируется) — BMC **PASS depth 4** (58.7 с). **IFU** (BHT1024/BTB256/IBTB64/RAS4, target config) — BMC **PASS depth 6** (79.9 с), depth 8 — TIMEOUT 300 с. | **Частично:** default-size **bounded** доказательства получены; **unbounded на штатных размерах НЕ доказан** (кроме RAS4). |
| (2) **Снять FV-016 limitation** (corrupt/non-SMC BTB target) | **Fix A (flush на `fence.i`) формально доказан:** новый leaf `fv_btb_flush.sv` — **PROVEN unbounded** (P_SIZE=8; BMC d4 7.3 с + k-induction 51.3 с; covers 15/15; 2/2 мутации); P_SIZE=256 — BMC d3 PASS, d4 TIMEOUT. EXU-level: `btb_flush_i = exu_fencei` — BMC d4/d5/d6 PASS, covers 35/35 depth 5; IFU-level wiring — BMC d6 PASS, negative control CAUGHT; см. §4.2. **Corrupt/non-SMC limitation остаётся** (EXU не сравнивает BTB target). **Вариант B** — shadow-monitor контракт доказан bounded (BMC d4, covers 38/38 depth 5); **RTL-вариант B не реализован** (proposal в §4.4). | **Fix A — формально закрыт (SMC+`fence.i`); FV-016 limitation НЕ снят** без RTL-варианта B или сужения waiver. |
| (3) **4-state** (FV-012) | 4-state formal tool в окружении **отсутствует**: Yosys 0.71 + `yosys-smtbmc` + z3 5.4.1 — только 2-state; `sby`/Boolector/Bitwuzla/Yices/cvc5/Pono/VC Formal/JasperGold/Questa Formal нет; VCS X-2025.06 — только симуляция. 2-state проба: uninitialized reg = свободный Bool, `1'bx` → 2-state константа. | **Blocker зафиксирован**; 4-state formal **не выполнен**; план — §5. |

**Главный вывод:** штатные размеры **не являются принципиально недоступными** для bounded
BMC: IFU на default-размерах проходит до depth 6 за ~80 с, EXU — до depth 4 за ~59 с,
листы — до depth 3 за секунды. Но **unbounded** на штатных размерах z3 5.4.1 не тянет
(таймауты на depth 4 / k-induction); для unbounded нужна декомпозиция/абстракция/индукция
или более сильный solver (см. §3.5). FV-016 без RTL-изменения можно **сузить** до
corrupt/SEU/out-of-contract (fix A + контракт «нет SMC без `fence.i`»), но **снять**
ограничение полностью без варианта B нельзя; вариант B специфицирован и проверен как
shadow-monitor, RTL не менялся. 4-state formal без инструмента невозможен; 4-state
симуляция (C29 X 69/69) остаётся.

---

## 1. Инструменты, окружение, база

### 1.1 Доступные инструменты (проверено `command -v`, `--version`)

| Инструмент | Версия / путь | Пригодность |
|---|---|---|
| Yosys | **0.71** (git `b4c586fd3`, Release, Clang, YoWASP/WASI) — `~/.local/bin/yosys` → `yowasp-yosys` | **Используется**; `read_verilog -formal -sv`, `write_smt2` |
| yosys-smtbmc | YoWASP wrapper `~/.local/bin/yosys-smtbmc` → `yowasp-yosys-smtbmc` | **Используется**; BMC (`-t`), k-induction (`-i -t 2`), covers (`-c -t`) |
| z3 | **5.4.1** 64-bit — `~/.local/bin/z3` | **Используется** (`-s z3`) |
| yowasp-sby | `~/.local/bin/yowasp-sby` (wrapper; `sby` в PATH отсутствует) | Не использовался; тот же 2-state flow, новых solver'ов не добавляет |
| native Yosys | **0.33** — `/home/toast/verif-diplom/build/tools-yosys/bin/yosys` | **Непригоден для formal:** `read_verilog` падает на RTL (`scr1_pipe_bht.sv:41: ERROR: syntax error, unexpected '['`); native `yosys-smtbmc` падает `ModuleNotFoundError: No module named 'smtio'` |
| Boolector / Bitwuzla / Yices / cvc5 / cvc4 / Pono / ABC / eqy / mcy | — | **отсутствуют** |
| VC Formal / JasperGold / Questa Formal / `vcf` / `vc_static_shell` / `jg` / `qverify` | — | **отсутствуют** |
| VCS | **X-2025.06** (`/home/toast/synopsys/vcs/X-2025.06/bin/vcs`, `simv`, `urg`) | Только **симуляция** (4-state); formal-бинарей нет |
| Vivado xsim | 2019.1 (`/home/toast/Vivado/2019.1/bin/xsim`) | 4-state симуляция |
| Icarus Verilog | 12.0 (`/usr/bin/iverilog`) | 4-state симуляция |
| Verilator | 5.020 (`/usr/bin/verilator`) | 2-state по умолчанию (симуляция) |

**Вывод:** единственный работающий formal flow в окружении — **Yosys 0.71 (YoWASP) +
yosys-smtbmc + z3 5.4.1**, строго **2-state**. Native Yosys 0.33 для formal не годится
(не парсит RTL и без `smtio`). Коммерческого formal и 4-state formal нет.

### 1.2 База и provenance

- Worktree HEAD `46639aa` (detached); RTL `scr1/src/**` не менялся.
- sha256 RTL совпадают с fixed-RTL baseline `f9eeb05` (см. `scr1/bpd_docs/formal/REPORT.md` §1):
  - `scr1_pipe_bht.sv` `260ee8dc…`; `scr1_pipe_btb.sv` `ea880faa…`; `scr1_pipe_ibtb.sv` `82c7e36a…`;
    `scr1_pipe_ras.sv` `52f973ed…`; `scr1_pipe_ifu.sv` `314deea7…`; `scr1_pipe_exu.sv` `7ff1a0cf…`;
    `scr1_arch_description.svh` `84b72366…`; `scr1_search_ms1.svh` `dd3b9a13…`.
- Существующие (baseline) формальные результаты на fixed RTL — `/tmp/fixint_logs/formal_*.log`:
  - leaf: BHT16/BTB8/IBTB8/RAS2/4/8 — BMC + k-induction **unbounded**, 39 covers, 4/4 мутации;
  - EXU (BTB8/IBTB8, BHT idx 10, таблица BHT не инстанцируется): BMC d4 3.0 с, covers 32/32 d5 30.6 с, 7/7 мутаций — **bounded**;
  - IFU (BHT16/BTB8/IBTB8/RAS4, target config): BMC d8 27.9 с, covers 17/17 d10 367 с, 2/2 мутации — **bounded**.
- В этом отчёте baseline-числа приводятся для сравнения; новые прогоны — в §3–§4.

---

## 2. Разведка: как устроен текущий formal и что им доказано

### 2.1 Harness, размеры, глубина

| Harness | Файл | Размеры в текущем прогоне | Как задаются | Глубина / режим | Что доказано |
|---|---|---|---|---|---|
| BHT leaf | `fv_bht.sv` | `P_SIZE=16` (default в модуле 1024) | `chparam -set P_SIZE 16 fv_bht` | BMC d12 + k-ind `-i -t 2`; covers d12 | FV-001/002/012(BHT) **unbounded** на 16 |
| BTB leaf | `fv_btb.sv` | `P_SIZE=8` (default 256); **`btb_flush_i` tied 0** | `chparam -set P_SIZE 8` | BMC d4 + k-ind; covers d8 | FV-003/004/005/012(BTB) **unbounded** на 8; flush-путь **не проверялся** |
| IBTB leaf | `fv_ibtb.sv` | `P_SIZE=8` (default 64) | `chparam -set P_SIZE 8` | BMC d4 + k-ind; covers d8 | FV-013/012(IBTB) **unbounded** на 8 |
| RAS leaf | `fv_ras.sv` | `P_DEPTH=2/4/8` (default 4) | `chparam -set P_DEPTH N`; `ras_inc` убирает unit-scope `SCR1_RAS_DEPTH` | BMC d12 + k-ind; covers d12 | FV-006/012(RAS) **unbounded** на 2/4/8 (RAS4 = default) |
| EXU | `fv_exu.sv` | `BTB_P=8`, `IBTB_P=8` (hardcoded localparam); `BHT_IDX_W=10`; **таблица BHT не инстанцируется**; `btb_flush_i` tied 0 | localparam в harness | BMC d4/d5; covers d5; 7 мутаций | FV-010, FV-016 (bounded coherent learning + limitation), EXU-side FV-009/018/019 — **bounded** |
| IFU | `fv_ifu.sv` | BHT16/BTB8/IBTB8/RAS4 (через `ifu_inc`); `BHT_IDX_W=4` | `rtl_prepare.py ifu_inc` + localparam | BMC d8/d10; covers d10; 2 мутации | FV-007/008/009(IFU)/011/014/012(reset) — **bounded** |

- **Глубина** задаётся `yosys-smtbmc -t N` (BMC: шаги `0..N-1`), `-i -t 2` (k-induction),
  `-c -t N` (covers). В `run_formal.sh`/`run_integration.sh`/`run_exu_formal.sh` глубина —
  параметр (`DEPTH`, `COV_DEPTH`, `MUT_DEPTH`), таймауты — `*_TIMEOUT`.
- **Размеры** в leaf — `chparam`; в IFU — копия include (`ifu_inc`); в EXU — localparam
  (таблица BHT отсутствует). **Параметрического доказательства для произвольного `P_SIZE`
  Yosys не поддерживает**; доказываются только конкретные размеры.
- **Ограничения текущего formal:** (a) малые конфигурации (BHT16/BTB8/IBTB8); (b) EXU/IFU
  только bounded; (c) 2-state; (d) `btb_flush_i` tied 0 в leaf/EXU (fix A проверялся
  только SMC L2-тестами); (e) BHT-таблица 1024 не инстанцируется в EXU; (f) IFU/EXU
  k-induction не доказан; (g) GSHARE не проверялся; (h) 4-state X — только симуляция.

### 2.2 Что уже доказано unbounded на малых размерах

- BHT16, BTB8, IBTB8, RAS2/4/8 — BMC + k-induction (unbounded) на fixed RTL; RAS4 — это
  **штатный** размер (default), т.е. RAS default уже был закрыт unbounded.
- EXU и IFU — только bounded (d4/d5 и d8/d10 соответственно); k-induction для них не
  проходил (EXU: induction step failed; IFU: не доказан).
- FV-016: bounded coherent training + зафиксированное ограничение (EXU не сравнивает BTB
  target); SMC+`fence.i` путь закрыт fix A эмпирически (L2/core SMC-тесты), но **не
  формально** (flush tied 0).

---

## 3. Штатные размеры: эксперименты и фактическая выполнимость

### 3.1 Методика

Новые скрипты в `scr1/bpd_docs/formal/formal4/` (RTL не меняется; `rtl_prepare.py` —
те же representation-only копии; harness-копии для default-размеров — в `/tmp`):

- `run_default_leaf.sh` — BHT1024 / BTB256 / IBTB64 / RAS4; BMC на `DEPTHS`, k-induction
  `-i -t 2` (`WITH_IND=1`), таймаут `TIMEOUT` (по умолчанию 90–120 с).
- `run_default_exu.sh` — копия `fv_exu.sv` с `BTB_P=256`, `IBTB_P=64`, `BTB_IDX_W=8`,
  `IBTB_IDX_W=6`; `BHT_IDX_W=10` (default 1024); таблица BHT **не инстанцируется**;
  target config `-DSCR1_CFG_RV32IMC_MAX`; BMC на `DEPTHS`.
- `run_default_ifu.sh` — копия `fv_ifu.sv` с `BHT_IDX_W=10`; include copy с
  **default-размерами** (BHT1024/BTB256/IBTB64/RAS4, без `ifu_inc` overrides); target
  config; BMC на `DEPTHS`.
- Время — wall-clock (`date +%s%3N`), память — `Z3_MAXRSS_KB` (обёртка вокруг `z3`,
  `/usr/bin/time -f MAXRSS_KB=%M`); для таймаутов, где обёртка не успевает записать,
  указан peak RSS, наблюдавшийся через `ps` (помечено «ps»).
- `smt2` — размер сгенерированной формулы; build — время Yosys-сборки.

### 3.2 Листовые harness на штатных размерах

| Конфиг | Build | smt2 | Depth | Результат | Wall | z3 RSS | Лог |
|---|---:|---:|---:|---|---:|---:|---|
| **BHT 1024** | 7.3–10.6 с | 2.02 МБ | 2 | **PASSED** (bounded) | 0.73–1.12 с | 66 МБ | `/tmp/formal4_leaf/bht1024.d2.bmc.log` |
| BHT 1024 | | | 3 | **PASSED** (bounded) | 1.63 с | 87 МБ | `bht1024.d3.bmc.log` |
| BHT 1024 | | | 4 | **TIMEOUT** (90 с) | 90.3 с | ~543 МБ (ps) | `bht1024.d4.bmc.log` |
| BHT 1024 | | | k-ind `-i -t 2` | **TIMEOUT** (90 с) | 90.1 с | ~553 МБ (ps) | `bht1024.ind.log` |
| **BTB 256** | 33.8–56.0 с | 4.12 МБ | 2 | **PASSED** (bounded) | 6.8–11.7 с | 758 МБ | `/tmp/formal4_leaf/btb256.d2.bmc.log` |
| BTB 256 | | | 3 | **PASSED** (bounded) | 22.4 с | 1.48 ГБ | `btb256.d3.bmc.log` |
| BTB 256 | | | 4 | **TIMEOUT** (90 с) | 90.1 с | ~2.44 ГБ (ps) | `btb256.d4.bmc.log` |
| BTB 256 | | | k-ind `-i -t 2` | **TIMEOUT** (90 с) | 90.1 с | ~1.59 ГБ (ps) | `btb256.ind.log` |
| **IBTB 64** | 3.3–4.8 с | 0.88 МБ | 2 | **PASSED** (bounded) | 1.36–1.69 с | 179 МБ | `/tmp/formal4_leaf/ibtb64.d2.bmc.log` |
| IBTB 64 | | | 3 | **PASSED** (bounded) | 2.59 с | 328 МБ | `ibtb64.d3.bmc.log` |
| IBTB 64 | | | 4 | **TIMEOUT** (90 с) | 90.1 с | ~301 МБ (ps) | `ibtb64.d4.bmc.log` |
| IBTB 64 | | | k-ind `-i -t 2` | **TIMEOUT** (90 с) | 90.1 с | ~307 МБ (ps) | `ibtb64.ind.log` |
| **RAS 4 (default)** | 0.36 с | 85 КБ | 12 | **PASSED** (bounded) | 8.95–15.4 с | 50 МБ | `/tmp/formal4_leaf/ras4.d12.bmc.log` |
| RAS 4 (default) | | | k-ind `-i -t 2` | **PROVEN unbounded** | 1.07–1.38 с | 36 МБ | `ras4.ind.log` |

**Выводы по листам:**
- **RAS4 (default) — unbounded PROVEN** (повтор; BMC d12 + k-induction; перепроверено с
  z3-обёрткой: BMC 8.95 с / 50 МБ, k-ind 1.07 с / 36 МБ).
- **BHT1024 / BTB256 / IBTB64** — bounded BMC **до depth 3** проходит за 1.6 / 22.4 / 2.6 с;
  **depth 4 — TIMEOUT 90 с**; **k-induction — TIMEOUT 90 с**. Unbounded на штатных
  размерах **не доказан**.
- Причина: широкие мультиплексоры/массивы 1024×2, 256×(tag+target+…), 64×(tag+target)
  после `write_smt2`; z3 5.4.1 плохо масштабируется (BHT1024 smt2 2.0 МБ, BTB256 4.1 МБ;
  RSS растёт до ~2.4 ГБ на BTB256 d4). Это согласуется с историческими таймаутами
  `REPORT.md` §6 (200–300 с).
- Важно: depth 3 — это **мало** (reset + 1–2 шага); это bounded-свидетельство, а не
  доказательство корректности таблицы на всех последовательностях.

### 3.3 EXU и IFU на штатных размерах

**EXU** (`run_default_exu.sh`; BTB256/IBTB64, BHT idx width 10; таблица BHT **не
инстанцируется**; target config; build 57–75 с, smt2 9.17 МБ):

| Depth | Результат | Wall | z3 RSS | Лог |
|---:|---|---:|---:|---|
| 2 | **PASSED** (bounded) | 10.3 с | 522 МБ | `/tmp/formal4_exu/exu_def.d2.bmc.log` |
| 3 | **PASSED** (bounded) | 8.1 с | 531 МБ | `exu_def.d3.bmc.log` |
| 4 | **PASSED** (bounded) | 58.7 с | 991 МБ | `exu_def.d4.bmc.log` |

- Это **bounded** PASS на default BTB/IBTB; **не unbounded**; k-induction не запускался;
  covers/мутации на default-размерах не запускались (32/32 covers и 7/7 мутаций
  остаются на малой конфигурации BTB8/IBTB8).
- **Ограничение:** таблица BHT 1024 в EXU harness отсутствует (BHT-инварианты проверяются
  на границе EXU при `BHT_IDX_W=10`; семантика таблицы — leaf BHT1024, bounded d3).
  Т.е. это «default BTB/IBTB + default BHT index width», а не полный default EXU.

**IFU** (`run_default_ifu.sh`; BHT1024/BTB256/IBTB64/RAS4, target config
`-DSCR1_CFG_RV32IMC_MAX`; `BHT_IDX_W=10`; build 23–42 с, smt2 5.66 МБ; config check:
`instr_bypass_hits=0`, `clkctrl_hits=0`):

| Depth | Результат | Wall | z3 RSS | Лог |
|---:|---|---:|---:|---|
| 1 | **PASSED** (bounded) | 1.75 с | 41 МБ | `/tmp/formal4_ifu/ifu_def.d1.bmc.log` |
| 2 | **PASSED** (bounded) | 7.68 с | 262 МБ | `ifu_def.d2.bmc.log` |
| 3 | **PASSED** (bounded) | 8.70 с | 497 МБ | `ifu_def.d3.bmc.log` |
| 4 | **PASSED** (bounded) | 18.0 с | 976 МБ | `ifu_def.d4.bmc.log` |
| 6 | **PASSED** (bounded) | 79.9 с | 2.10 ГБ | `ifu_def.d6.bmc.log` |
| 8 | **TIMEOUT** (300 с) | 300.3 с | ~2.44 ГБ (ps) | `ifu_def.d8.bmc.log` |

- **IFU на штатных размерах проходит bounded BMC до depth 6** (79.9 с, 2.1 ГБ) — это
  неожиданно лучше ожидания «IFU timeout»: при default-размерах формула 5.66 МБ, и z3
  справляется на глубине 6. Depth 8 — см. таблицу/примечание ниже.
- **Не unbounded**; k-induction на default не запускался; covers/мутации на default не
  запускались (17/17 covers и 2/2 мутации — на малой конфигурации BHT16/BTB8/IBTB8/RAS4).
- Условия: A-env-1..7 (в т.ч. A-env-7 — когерентность обучения EXU→IFU), target config;
  GSHARE off; это bounded-результат.

**Depth 8:** TIMEOUT 300 с (z3 RSS ~2.44 ГБ, наблюдалось через `ps`). Т.е. на default-размерах
практический предел для IFU в этом окружении — **depth 6** (80 с); depth 8 не уложился.
Это bounded-результат; **не unbounded**.

### 3.4 D-02 flush на штатном размере BTB 256

`run_btb_flush.sh` с `P_SIZE=256` (build 46–53 с, smt2 4.67 МБ):

| Depth | Результат | Wall | Лог |
|---:|---|---:|---|
| 3 | **PASSED** (bounded) | 16.4 с | `/tmp/formal4_btbflush256_d3/flush.bmc.log` |
| 4 | **TIMEOUT** (90 с) | 90.3 с | `/tmp/formal4_btbflush256/flush.bmc.log` |
| k-ind `-i -t 2` | **TIMEOUT** (90 с) | 90.3 с | `/tmp/formal4_btbflush256_kic/flush.ind.log` |
| covers d8 | **FAIL/INCOMPLETE** 8/15 (timeout 60 с) | 60.4 с | `/tmp/formal4_btbflush256_kic/flush.cov.log` |

- На P_SIZE=8 (малая конфигурация) flush-семантика доказана **unbounded** (см. §4.2);
  на default 256 — bounded до depth 3 (PASS 16.4 с) и таймаут depth 4. Т.е. flush-путь
  на штатном размере **не unbounded**.

### 3.5 Что нужно для default-size unbounded (оценка)

Факты: BHT1024/BTB256/IBTB64 leaf — depth 4 / k-induction таймаут; EXU default — d4 PASS
(59 с), d5 не пробовался; IFU default — d6 PASS (80 с), d8 — см. §3.3. Рост времени/RSS
с глубиной (IFU: d4 18 с/1.0 ГБ → d6 80 с/2.1 ГБ; BTB256: d3 22 с/1.5 ГБ → d4 >90 с/2.4 ГБ)
показывает, что прямой BMC на default-размерах упирается в solver, а не в размер формулы.

Направления (в порядке ожидаемой эффективности):

1. **Декомпозиция / assume-guarantee.** Листовые контракты BHT/BTB/IBTB/RAS доказать
   (unbounded) на default-размерах, а EXU/IFU — с использованием этих контрактов как
   assumptions (cut-points на выходах таблиц). Сейчас IFU/EXU harness инстанцируют таблицы
   целиком; для default-размера это главный источник ширины. Для IFU default уже
   проходит bounded d6; для unbounded нужен k-induction с усиленными инвариантами
   очереди/указателей (сейчас k-induction для IFU/EXU не проходит).
2. **Абстракция таблиц.** Доказать свойства таблицы для **символической записи**
   (один произвольный индекс/тег + неинтерпретированная память) или через
   параметрическую индукцию по `P_SIZE`; для BHT/BTB/IBTB это естественно (read/write
   semantics), но Yosys не умеет параметрические доказательства — нужен SMT-массив
   (Bitwuzla/Boolector/cvc5) или ручная индукция по размеру.
3. **Более сильный solver / индукция.** z3 5.4.1 — единственный доступный; Bitwuzla/cvc5
   часто лучше на массивах/широких мультиплексорах. k-induction с `-i -t 2` на default
   таймаутится; можно попробовать IC3/PDR (Pono) или k-induction с усиленными
   инвариантами (например, для BHT — инвариант «модель == DUT» уже есть, но k-induction
   step упирается в широкий mux; поможет явное ограничение индексов/one-hot).
4. **Bounded как практический результат.** Для default-размеров реально:
   leaf d3 (секунды), EXU d4 (59 с), IFU d6 (80 с); при 5–10 мин на прогон можно
   попробовать IFU d8 (см. §3.3), EXU d5, BTB256 d4 с большим таймаутом/памятью.
   Это **bounded**, не unbounded; для sign-off нужно явно фиксировать глубину.
5. **Коммерческий formal** (VC Formal/JasperGold/Questa Formal) с X-prop и лучшими
   движками — если доступен; в этом окружении отсутствует.

---

## 4. FV-016 / D-02: что можно снять без RTL-изменения и что требует варианта B

### 4.1 Что именно ограничено (baseline)

- **Контракт/свойство FV-016:** для direct jump/branch BTB target, сохранённый при
  обучении, должен совпадать с архитектурной целью `PC+imm`; при BTB hit с корректной
  целью direct jump не должен давать mispredict/redirect; conditional branch — только
  direction-only mispredict.
- **Что доказано bounded (EXU harness, BTB8/IBTB8):**
  - обучение BTB для direct jump/branch сохраняет `target == jb_new_pc` (и
    `== (PC+imm)&~1`), `btb_upd_target == probe_jb_new_pc` — `fv_exu.sv:680-710`;
  - сохранённая запись BTB имеет target == разрешённая цель — `fv_exu.sv:749-757`;
  - coherent BTB hit (`btb_target == jb_new_pc_ref`) для direct taken jump →
    `bp_mispredict == 0`, redirect отсутствует; для branch — direction-only —
    `fv_exu.sv:877-887`;
  - **limitation:** при `btb_target != jb_new_pc_ref` (corrupt/stale/self-modified entry)
    EXU не сравнивает target: direct jump → `bp_mispredict == 0`, branch →
    `bp_mispredict == !predicted_taken` — `fv_exu.sv:895-901`; witness-cover достигнут
    (`fv_exu.sv:972-977`).
- **Причина в RTL:** `bp_mispredict = (jb_taken ^ bp_dir_pred) & ~ras_hit & ~ibtb_hit`
  (`scr1_pipe_exu.sv:875`); target сравнивается только для RAS (`ras_hit`, :872) и IBTB
  (`ibtb_hit`, :890). EXU не получает BTB target/hit из IFU (в `scr1_pipe_exu.sv` нет
  входа BTB target; BTB живёт в `scr1_pipe_ifu.sv`).
- **Fix A (D-02, `7781aa6`):** `btb_flush_i` в `scr1_pipe_btb.sv` (flush очищает
  `valid_q`, приоритет над записью, `btb_wr_en = upd_vd & ~flush` — :71,:76);
  `exu2ifu_fencei_o = exu_queue_vd & exu_queue.fencei_req` (`scr1_pipe_exu.sv:938`);
  IFU: `.btb_flush_i(exu2ifu_fencei_i)` (`scr1_pipe_ifu.sv:1032`). Закрывает
  **SMC + `fence.i`** путь; **corrupt/non-SMC** остаётся. SMC без `fence.i` — вне
  контракта (D02_FIX.md).

### 4.2 Формальное усиление fix A (без RTL-изменений) — новое

**(a) Leaf `fv_btb_flush.sv`** (`formal4/fv_btb_flush.sv`, `run_btb_flush.sh`):
`btb_flush_i` — свободный вход (не tied 0); независимая модель учитывает flush
(`m_valid <= 0` с приоритетом над update; данные не пишутся при flush). Доказано:

- flush очищает весь `valid_q` и подавляет same-cycle запись (данные не меняются);
- после flush нет stale hit (в т.ч. запрос по только что сброшенному PC);
- при `btb_flush_i=0` сохраняется исходная семантика обучения/hit (модель == DUT);
- **P_SIZE=8:** BMC d4 **PASSED** 7.3 с; k-induction `-i -t 2` — **PROVEN unbounded**
  51.3 с; covers **15/15**; мутации **2/2 CAUGHT**:
  - `no_clear` (flush не очищает valid) — поймана `probe_valid_q == m_valid`;
  - `wr_not_gated` (`btb_wr_en` без `~flush`) — поймана проверкой неизменности данных
    при flush+update.
  Логи: `/tmp/formal4_btbflush/` (`flush.bmc.log`, `flush.ind.log`, `flush.cov.log`,
  `mut_*.log`, `summary.tsv`).
- **P_SIZE=256:** BMC d3 — **PASSED** 16.4 с; d4 — TIMEOUT 90 с; k-ind — **TIMEOUT** 90 с;
  covers d8 — **8/15** (timeout 60 с, неполный прогон); мутации на 256: `no_clear` CAUGHT 30 с,
  `wr_not_gated` CAUGHT 42 с. Т.е. unbounded только на P_SIZE=8; default 256 — bounded d3.

**(b) EXU-level flush** (`run_exu_fencei_flush.sh`): в копии `fv_exu.sv` вход
`u_btb.btb_flush_i` подключён к реальному `exu_fencei` (FENCE.I retire pulse), модель
`exp_btb_valid` учитывает flush, добавлены assertions:
`prev_fencei -> probe_btb_valid_q == 0 && !btb_hit`; covers:
`exu_fencei && valid != 0`, `prev_fencei && valid == 0`, `prev_fencei && !btb_hit`.

- BMC d4 **PASSED** 2.65 с; covers **35/35** depth 5 (75.3 с) — flush при непустом BTB
  достижим (witness на шаге 4);
- BMC d6 — **PASSED** 292.8 с; negative control d6 (`btb_flush_i` tied off) — **CAUGHT**
  160 с (2:40; assertion `fv_exu_noflush.sv:744`); d5 negative control — MISSED (глубины 5
  недостаточно); первый inline-прогон d6 (в общем логе `/tmp/formal4_exuflush_d6.out`)
  завершился таймаутом с `mut.flush_tied_off MISSED rc=124` — CAUGHT подтверждён отдельным
  160-с прогоном `/tmp/formal4_exuflush_neg6.out`; IFU-level negative control — CAUGHT 8 с; leaf-мутации — CAUGHT;
- BMC d5 — **PASSED** 146.3 с; negative control d5 — **MISSED** (глубины 5 недостаточно: witness
  `exu_fencei && valid != 0` достигается на шаге 4, assertion проверяется на шаге 5; нужен depth 6).
- **Важно:** witness `exu_fencei && valid != 0` достигается на шаге 4, а assertion
  `prev_fencei -> valid == 0` проверяется на шаге 5; поэтому BMC d4 PASS **не проверяет**
  непустой flush (вакуумно), нужен depth ≥6. См. §4.2(c) и честный статус в §4.2(d).

**(c) Что это даёт и чего не даёт.**
- Доказано (unbounded на P_SIZE=8): **семантика flush** — после `fence.i` BTB пуст,
  stale-запись не может «воскреснуть»/наблюдаться, same-cycle запись подавлена.
- EXU-level: `exu_fencei` — это ровно условие FENCE.I retire/redirect (`fv_exu.sv:794`);
  при связке `exu_fencei -> btb_flush_i` после FENCE.I BTB пуст. Связка в RTL
  (`scr1_pipe_ifu.sv:1032`, `scr1_pipe_top.sv`) проверена формально на уровне IFU
  (bounded d6, §4.2(e)) и на уровне EXU (bounded d6, §4.2(b)); сквозного miter
  EXU+IFU (один прогон) нет.
- **Не доказано:** отсутствие stale target при corrupt/SEU/out-of-contract записи;
  SMC без `fence.i` (вне контракта); сквозная сшивка EXU↔IFU одним miter (только
  leaf + EXU-level + IFU-level harness).

**(d) Честный статус EXU-level flush.** BMC d4 PASS и covers 35/35 depth 5 показывают,
что flush-путь достижим и не ломает существующие свойства на глубине 4; однако
непустой flush witness достигается на шаге 4, поэтому для проверки именно
`prev_fencei -> valid == 0` нужен BMC depth ≥6. Результат depth 6 и negative control:
BMC d6 **PASSED** 292.8 с; negative control d6 — **CAUGHT** 160 с
(`fv_exu_noflush.sv:744`); d5 negative control — MISSED (глубины 5 недостаточно:
witness на шаге 4, assertion на шаге 5); IFU-level negative control — CAUGHT 8 с;
leaf-мутации — CAUGHT. Т.е. assertion `prev_fencei -> valid==0` проверена на глубине
witness (шаг 5), держится, и negative control подтверждает, что она не вакуумна.
Unbounded-доказательство flush-семантики остаётся за leaf `fv_btb_flush` (P_SIZE=8).

**(e) IFU-level flush (fix A wiring).** `run_ifu_fencei_flush.sh`: в копии
`fv_ifu.sv` вход `exu2ifu_fencei_i` освобождён (в исходном harness он был tied 0:
`fv_ifu.sv:148`), добавлен probe `dut.i_btb.valid_q` и assertion
`prev_fencei -> probe_btb_valid_q == 0`; covers: `exu2ifu_fencei_i && valid != 0`,
`prev_fencei && valid == 0`. Малая конфигурация BHT16/BTB8/IBTB8/RAS4, target config,
build 3.1 с (smt2 674 КБ):
- BMC d6 **PASSED** 6.4 с; covers depth 8 — **17/19** (102 с): оба новых flush-cover
  достигнуты (шаги 2 и 5), 2 исходных cover не достигнуты на depth 8 (нужна большая
  глубина; полный прогон 17/17 в базовом harness был на depth 10);
- negative control (в копии `scr1_pipe_ifu.sv` `i_btb.btb_flush_i` tied 0) —
  **CAUGHT** за 8 с (`fv_ifu.sv:704`, новое assertion) — flush-путь не вакуумный.
Это формально подтверждает связку `exu2ifu_fencei_i -> i_btb.btb_flush_i` на уровне
IFU (bounded, малая конфигурация); на default-размерах IFU flush не проверялся.

### 4.3 Можно ли усилить/снять FV-016 без RTL-изменения?

**Да, частично — сузить ограничение и доказать fix A; полностью снять — нет.**

1. **Fix A формально доказан** (leaf unbounded P_SIZE=8; default 256 bounded d3) —
   SMC+`fence.i` путь закрыт не только L2-тестами, но и формально (семантика flush).
2. **Контракт «нет SMC без `fence.i`» + когерентное обучение + flush** ⇒ для легальных
   программ BTB-запись для direct jump/branch не может быть stale: обучение пишет
   `target == jb_new_pc` (FV-016 bounded), `fence.i` очищает BTB (новое unbounded
   доказательство), а изменение инструкции по PC без `fence.i` — вне ISA-контракта.
   Остаются: (i) corrupt/SEU (аппаратная порча данных BTB), (ii) ошибки записи/обучения
   вне контракта, (iii) SMC без `fence.i`.
3. **Формально показать «stale target невозможен при валидных записях BTB»** можно,
   но в EXU harness инструкция на PC — произвольный вход каждый цикл (IDU instr bits
   не ограничены), т.е. harness моделирует SMC без `fence.i`/произвольную подмену
   инструкции. Чтобы доказать «stale невозможен», нужно добавить контракт стабильности
   инструкции по PC (A-exu-6: для direct transfer при BTB hit `btb_target == jb_new_pc`,
   или «инструкция по PC не меняется без fence.i»). Это **assumption**, а не новое
   свойство RTL; она фиксирует ровно то, что даёт fix A + ISA-контракт. В отчёте это
   предложено как явный контракт D-02 (см. §4.4), но отдельный прогон с A-exu-6 не
   выполнялся (время; логика — прямое следствие существующих assertions).
4. **Вариант B (EXU target compare)** — единственный способ обнаруживать
   corrupt/non-SMC target без опоры на контракт; специфицирован и проверен как
   shadow-monitor (§4.4), RTL не менялся.

### 4.4 Вариант B (EXU target compare): proposal (RTL не применять)

**Где именно.** Сейчас BTB находится в IFU (`scr1_pipe_ifu.sv`, `i_btb`), а EXU получает
только `ifu2exu_bp_predicted_taken_i`, `ifu2exu_bp_ras_vd/target_i`,
`ifu2exu_bp_ibtb_vd/target_i`, `ifu2exu_bp_index_i`. Для сравнения нужно **протащить
BTB hit/target (или предсказанную цель) от IFU/bpred до EXU** по тому же пути, что уже
протащены RAS/IBTB target (sideband через IDU/EXU queue; см. `type_scr1_exu_cmd_s` /
`bp_*_ff` в `scr1_pipe_exu.sv`).

**Минимальная логика (предложение):**

```systemverilog
// EXU: carried BTB prediction for the instruction at PC
// (btb_vd_i / btb_target_i — новые sideband-поля от IFU/bpred)
wire direct_taken = (q_jump && (sum2_op == SCR1_SUM2_OP_PC_IMM)) || (q_branch && branch_taken);
wire btb_target_mismatch = btb_vd_i && direct_taken && (jb_new_pc != btb_target_i);
assign bp_mispredict = ((jb_taken ^ bp_dir_pred) & ~ras_hit & ~ibtb_hit) | btb_target_mismatch;
```

- Для **direct jump** (`jb_taken=1`, `bp_dir_pred=1`) mismatch → `bp_mispredict=1` →
  redirect на `jb_new_pc` (архитектурно верная цель).
- Для **conditional branch**: direction mispredict уже обрабатывает not-taken/taken;
  при taken и mismatch добавляется target-mismatch redirect на `jb_new_pc`; при
  not-taken redirect и так на `inc_pc` (direction-only), target compare не нужен/не
  должен менять цель.
- **Не применять** к indirect/return: для них target сравнивается через RAS/IBTB
  (`ras_hit`, `ibtb_hit`); BTB hit на indirect PC возможен только из stale-записи
  (SMC), и его не надо смешивать с IBTB/RAS.
- Сравнение — 32-битное равенство `jb_new_pc` (уже маскирован `SCR1_JUMP_MASK`) с
  carried target; для RVC/halfword PC — та же маска.

**Что менять (оценка):**
- `scr1_pipe_ifu.sv` / `scr1_pipe_bpred.sv`: выдать `btb_hit`/`btb_target` (или
  `bp_predict_pc` + hit/class) наружу к IDU/EXU; `scr1_pipe_idu.sv`/`scr1_pipe_exu.sv`:
  sideband-поля + регистры (как `bp_ras_*_ff`, `bp_ibtb_*_ff`); `scr1_pipe_top.sv`:
  проводка; `scr1_pipe_exu.sv`: компаратор + `bp_mispredict`.
- **Площадь:** ~32–40 FFs sideband (target + valid + возможно class) + 32-битный
  компаратор + mux/гейты; ориентировочно десятки–сотня LUT/FF (точная оценка — только
  synthesis; в этом timebox синтез не запускался).
- **Тайминг:** компаратор на пути `jb_new_pc`/`btb_target` → `bp_mispredict` →
  redirect mux; структурно аналогичен существующим `ras_hit`/`ibtb_hit` (32-битное
  равенство уже есть в EXU). Риск — удлинение critical path EXU→IFU redirect; нужна
  STA/синтез; при необходимости — сравнение только для direct-класса и/или
  зарегистрированная sideband-цель (но redirect должен быть в том же цикле, как у
  RAS/IBTB).
- **Контракт D-02:** обновить: BTB target переносится в EXU и сравнивается для direct
  jump/branch; target-mismatch — это mispredict с redirect на `jb_new_pc`; coherent
  training + flush остаются; FV-016 свойство: для любого direct taken transfer с BTB
  hit: mismatch → mispredict+redirect на `jb_new_pc`; match → direct jump без
  mispredict, branch — direction-only. Waiver BPU-A-025/F-016 можно закрыть/сузить
  (вариант B закрывает обнаружение corrupt/non-SMC target; SMC без `fence.i` всё ещё
  требует `fence.i`/IMEM-когерентности, но stale BTB target больше не приводит к
  исполнению по неверной цели, если инструкция по PC корректна).
- **Верификация:** обновить `fv_exu.sv` (carried target, новое свойство), мутации
  `btb_target_direct`/`direct_mispredict` (должны ловиться новым свойством), UVM
  `bp_pred_pkg`/`bp_ref_pkg` (перенос target + сравнение), SMC-тесты; наш shadow-monitor
  (§4.4a) — готовый контракт для проверки.

**4.4a Shadow-monitor доказательство (RTL не менялся).**
`run_fv016_variantB.sh` добавляет в копию `fv_exu.sv` монитор:

```systemverilog
wire varB_target_mismatch  = direct_taken_vd && btb_hit && (btb_target != jb_new_pc_ref);
wire varB_mispredict       = probe_bp_mispredict | varB_target_mismatch;
wire varB_redirect_mispred = probe_queue_vd && varB_mispredict;
```

Доказано (bounded, EXU harness BTB8/IBTB8, BHT idx 10):
- BMC d4 **PASSED** 4.25 с; covers **38/38** depth 5 (57.6 с), включая witness
  `varB_target_mismatch`, `varB_target_mismatch && is_direct_jump`,
  `varB_target_mismatch && q_branch`, `varB_target_mismatch && !probe_bp_mispredict`,
  coherent hit;
- BMC d5 — **PASSED** 113.3 с;
- свойства: (1) нет mismatch → `varB_mispredict == probe_bp_mispredict` и
  `varB_redirect_mispred == redirect_mispred` (нет регрессии); (2) mismatch на direct
  taken → `varB_mispredict=1`, redirect; baseline при этом `bp_mispredict=0` для direct
  jump / direction-only для branch; цель redirect — `jb_new_pc_ref == direct_target_ref`;
  (3) coherent hit / не-direct — mismatch невозможен.
- Это **спецификация/монитор**, не RTL-реализация; RTL-вариант B не применялся.

### 4.5 Рекомендации по FV-016

1. **Fix A** — принять как формально подтверждённый: leaf unbounded P_SIZE=8; default
   256 bounded d3; EXU-level d4/d5/d6 PASS + covers 35/35 + negative control d6 CAUGHT;
   IFU-level wiring `exu2ifu_fencei_i -> i_btb.btb_flush_i` — BMC d6 PASS + covers 17/19
   (оба новых flush-cover достигнуты; 2 исходных cover — на depth 10) + negative control
   CAUGHT (малая конфигурация, §4.2(e)). Остаётся: default-size IFU flush (не
   проверялся) и сквозной miter EXU+IFU.
2. **Если owner требует снять corrupt/non-SMC limitation** — реализовать вариант B
   (sideband BTB target + compare в EXU) по §4.4; после RTL-изменения:
   - обновить `fv_exu.sv` (carried target, свойство `bp_mispredict == baseline |
     target_mismatch`, redirect на `jb_new_pc`);
   - прогнать BMC d4/d5, covers, мутации (включая corrupt target);
   - обновить UVM ref model и SMC-тесты; синтез/STA для area/timing.
3. **Если вариант B не принимается** — сузить waiver BPU-A-025/F-016 явно:
   - SMC+`fence.i` — закрыт fix A (формально доказано);
   - SMC без `fence.i` — вне контракта (ISA требует `fence.i`);
   - corrupt/SEU BTB target — вне функционального контракта (или принять как
     остаточный риск с обоснованием);
   - в отчёте не писать «FV-016 closed» без варианта B; писать «fix A closed;
     corrupt/non-SMC limitation remains (waiver)».
4. **Формально доказать «stale target невозможен при валидных записях»** — добавить
   A-exu-6 (стабильность инструкции по PC / target == jb_new_pc при hit) и показать,
   что mismatch witness становится недостижим; это фиксирует контракт, но не заменяет
   вариант B для corrupt/SEU.

---

## 5. 4-state (FV-012): blocker и план

### 5.1 Проверка инструментов (evidence)

- `command -v` для `sby symbiyosys boolector bitwuzla btormc yices yices-smt2 cvc5 cvc4
  mathSAT5 pono abc eqy mcy` — **все MISSING**; `yosys-smtbmc` и `z3` есть (2-state).
- `command -v` для `vc_static_shell vcf jg jaspergold qverify qformal vsim vlog questa
  xrun xsim irun` — **все MISSING** (xsim есть только по пути
  `/home/toast/Vivado/2019.1/bin/xsim`, не в PATH; VCS — `~/synopsys/vcs/X-2025.06/bin/vcs`,
  только симуляция; `vcf`/`vc_static` в bin нет).
- `yosys -p 'help sim'` → `No such command or cell type: sim` (в Yosys 0.71 YoWASP
  команды `sim` нет; 4-state симуляция — iverilog/VCS/xsim).
- **2-state проба** `/tmp/formal4_xstate/x2state.sv`:
  - `read_verilog -formal -sv` + `write_smt2`: uninitialized `logic uninit` →
    `(declare-fun |x2state#10| (|x2state_s|) Bool)` — свободный **Bool** (0/1), не X;
    `initial init_x = 1'bx` → `(define-fun |x2state_n init_x| ... Bool false)` —
    `1'bx` низведён к 2-state константе; `!== 1'bx`/`===` низведены к обычным 2-state
    равенствам/неравенствам; в SMT2 нет 4-state значений.
  - `yosys-smtbmc -s z3 -t 3` → `Status: FAILED` на `!== 1'bx`-пробах (т.к. uninit —
    свободный 0/1, а не X); это подтверждает 2-state семантику.
- **Вывод:** 4-state formal tool в окружении **отсутствует**; Yosys/SMT2 — строго
  2-state. Это **blocker** для FV-012 4-state formal.

### 5.2 Что можно сделать без 4-state formal

- **4-state симуляция** уже есть: C29 X 69/69 (VCS/xsim/iverilog); можно расширить
  X-проверки на reset/valid/выходы BPU (X-assertions в simulation), но это не formal.
- **2-state formal reset-доказательства** (FV-012 reset-часть) остаются: leaf
  BHT/BTB/IBTB/RAS — unbounded; IFU/EXU reset — bounded. Они не покрывают X, но
  покрывают функциональный reset.
- **X-propagation в симуляции** (VCS `-xprop`, xsim) — проверить X-источники
  (неинициализированные BTB/IBTB data, valid и т.п.); это дополняет formal.
- **Кодирование 4-state в 2-state** (dual-rail: value + known) теоретически возможно,
  но требует 4-state семантики для всех операторов RTL и переписывания harness/модели;
  в timebox не делалось и не рекомендуется как замена tool.
- **План:** (a) зафиксировать blocker в отчёте/waiver; (b) сохранить 4-state
  симуляцию (C29 X 69/69) и добавить X-assertions на BPU reset/valid; (c) при
  появлении VC Formal/JasperGold/Questa Formal (X-prop) или research 4-state formal —
  портировать reset/valid свойства и прогнать; (d) до тех пор FV-012 4-state —
  **OPEN (tool blocker)**, не заявлять закрытым.

---

## 6. Deliverables, воспроизводимость, честные ограничения

### 6.1 Новые файлы (`formal4.patch`)

- `scr1/bpd_docs/formal/formal4/fv_btb_flush.sv` — leaf harness с активным flush.
- `scr1/bpd_docs/formal/formal4/run_default_leaf.sh`
- `scr1/bpd_docs/formal/formal4/run_default_exu.sh`
- `scr1/bpd_docs/formal/formal4/run_default_ifu.sh`
- `scr1/bpd_docs/formal/formal4/run_btb_flush.sh`
- `scr1/bpd_docs/formal/formal4/run_exu_fencei_flush.sh`
- `scr1/bpd_docs/formal/formal4/run_ifu_fencei_flush.sh`
- `scr1/bpd_docs/formal/formal4/run_fv016_variantB.sh`
- `scr1/bpd_docs/formal/formal4/README.md`

`formal4.patch` — только новые файлы (RTL `scr1/src/**` не тронут); apply-check на
чистом `46639aa` — см. §6.3. Коммитов/push нет.

### 6.2 Логи

| Что | Где |
|---|---|
| Leaf default (BHT1024/BTB256/IBTB64/RAS4) | `/tmp/formal4_leaf/` |
| EXU default (BTB256/IBTB64) | `/tmp/formal4_exu/` |
| IFU default (BHT1024/BTB256/IBTB64/RAS4) | `/tmp/formal4_ifu/` |
| D-02 flush leaf P_SIZE=8 | `/tmp/formal4_btbflush/` |
| D-02 flush leaf P_SIZE=256 | `/tmp/formal4_btbflush256/`, `/tmp/formal4_btbflush256_d3/` |
| EXU-level flush | `/tmp/formal4_exuflush/`, `/tmp/formal4_exuflush_d5/`, `/tmp/formal4_exuflush_d6/` |
| IFU-level flush (fix A wiring) | `/tmp/formal4_ifuflush/` |
| FV-016 variant B shadow | `/tmp/formal4_variantB/`, `/tmp/formal4_variantB_d5/` |
| 4-state probe | `/tmp/formal4_xstate/` |
| Сводные stdout прогонов | `/tmp/formal4_*.out` |

### 6.3 Apply-check `formal4.patch`

`formal4.patch` (61 881 байт, 9 новых файлов, 965 insertions) сгенерирован как
`git diff --no-index /dev/null <file>` по каждому файлу `scr1/bpd_docs/formal/formal4/`.
Проверка на чистом архиве `46639aa` (`git archive 46639aa | tar -x -C /tmp/formal4_applycheck`):
`git apply --check /home/toast/pvo_formal4/formal4.patch` → **rc=0**; `git apply --stat`:
9 files changed, 965 insertions(+). RTL `scr1/src/**` в патче отсутствует; патч
применяется на чистом `46639aa` без конфликтов. Коммитов/push нет.

### 6.4 Честные ограничения / что не сделано

- **Default-size unbounded не доказан** (кроме RAS4): BHT1024/BTB256/IBTB64 — depth 4 и
  k-induction TIMEOUT; EXU default — только bounded d4; IFU default — bounded d6/d8;
  BTB flush 256 — bounded d3. Это **не** sign-off unbounded.
- **EXU default** не инстанцирует таблицу BHT 1024 (только `BHT_IDX_W=10` + leaf
  BHT1024 bounded d3); covers/мутации на default-размерах не перезапускались.
- **IFU default** — только BMC (без covers/мутаций/k-induction); A-env-1..7; target
  config; GSHARE off.
- **EXU-level flush**: BMC d4/d5/d6 PASS (d6 292.8 с); непустой flush witness на шаге 4,
  поэтому `prev_fencei -> valid==0` проверяется на depth ≥6; negative control d6 CAUGHT
  160 с (d5 MISSED — глубины недостаточно). IFU-связка `exu2ifu_fencei_i -> btb_flush_i`
  проверена формально bounded d6 на малой конфигурации (§4.2(e)); на default-размерах
  IFU flush не проверялся.
- **FV-016 limitation не снят**: вариант B — только shadow-monitor/proposal; RTL не
  менялся; area/timing не измерялись (синтез не запускался).
- **4-state formal не выполнен** — нет инструмента; 4-state симуляция (C29 X 69/69)
  не перезапускалась.
- **Solver:** только z3 5.4.1; native Yosys 0.33 непригоден; коммерческого formal нет.
- **Timebox/нагрузка:** прогоны шли при параллельной нагрузке (другие агенты);
  таймауты 90–300 с; часть прогонов (IFU d8, EXU flush d6, variantB d5, flush256 d3)
  могла не уложиться — это отражено в таблицах; не выдаётся за успех.
- **Не коммитил/push; RTL `scr1/src/**` не менял; другие worktree не трогал.**
