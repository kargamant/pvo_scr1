# FORMAL4 — дополнительные формальные эксперименты (BPU, M4)

Каталог добавлен в рамках задачи FORMAL4 (owner Q11, 2026-12-21): проверка
выполнимости формальных доказательств на **штатных размерах** BPU
(BHT 1024 / BTB 256 / IBTB 64 / RAS 4), формальное усиление **FV-016 / D-02**
(flush на `fence.i`) и анализ **4-state** ограничения. RTL `scr1/src/**` не
изменяется; все скрипты работают с временными копиями через
`../rtl_prepare.py` (representation-only transforms) и временными копиями
harness в `/tmp`.

Инструменты: Yosys 0.71 (YoWASP/WASI) + `yosys-smtbmc` + z3 5.4.1 (2-state).
Полный отчёт: `/home/toast/pvo_formal4/FORMAL4_REPORT.md`; логи: `/tmp/formal4_*`.

## Скрипты

| Скрипт | Что делает | Логи |
|---|---|---|
| `run_default_leaf.sh` | Листовые harness на штатных размерах: BHT 1024, BTB 256, IBTB 64, RAS 4. BMC на глубинах `DEPTHS` + k-induction (`WITH_IND=1`). | `/tmp/formal4_leaf/` |
| `run_default_exu.sh` | EXU harness с BTB 256 / IBTB 64 (BHT index width 10; таблица BHT не инстанцируется). BMC на `DEPTHS`. | `/tmp/formal4_exu/` |
| `run_default_ifu.sh` | IFU integration miter с BHT 1024 / BTB 256 / IBTB 64 / RAS 4 (target config `-DSCR1_CFG_RV32IMC_MAX`; `BHT_IDX_W=10` в копии harness). BMC на `DEPTHS`. | `/tmp/formal4_ifu/` |
| `run_btb_flush.sh` | Новый leaf harness `fv_btb_flush.sv`: `btb_flush_i` — свободный вход; unbounded (BMC + k-induction) доказывает семантику D-02 flush (очистка valid с приоритетом над записью, подавление записи, отсутствие stale hit) + 2 мутации. | `/tmp/formal4_btbflush/` |
| `run_exu_fencei_flush.sh` | EXU harness, в копии которого `btb_flush_i` подключён к реальному `exu_fencei`; проверяет, что после `FENCE.I` BTB пуст и stale hit невозможен; negative control — `btb_flush_i` tied off. | `/tmp/formal4_exuflush/` |
| `run_ifu_fencei_flush.sh` | IFU harness (малая конфигурация), `exu2ifu_fencei_i` свободен; проверяет связку `exu2ifu_fencei_i -> i_btb.btb_flush_i`: после FENCE.I `i_btb.valid_q == 0`; negative control — `btb_flush_i` tied 0 в копии IFU. | `/tmp/formal4_ifuflush/` |
| `run_fv016_variantB.sh` | Shadow-monitor варианта B (EXU target compare) на реальных сигналах RTL: контракт компаратора (нет mismatch → поведение = baseline; mismatch → mispredict+redirect; coherent hit/не-direct не затронуты). RTL не меняется. | `/tmp/formal4_variantB/` |

## Быстрый запуск

```bash
cd scr1/bpd_docs/formal/formal4
./run_default_leaf.sh bht1024          # DEPTHS="2 4" TIMEOUT=90 по умолчанию
DEPTHS="3" WITH_IND=0 ./run_default_leaf.sh btb256
DEPTHS="4" ./run_default_exu.sh
DEPTHS="6" ./run_default_ifu.sh
./run_btb_flush.sh                     # P_SIZE=8; P_SIZE=256 BMC_DEPTH=3 ...
./run_exu_fencei_flush.sh              # DEPTH=4/5/6; NEG_DEPTH=6
./run_fv016_variantB.sh                # DEPTH=4; COV_DEPTH=5
```

## Краткие результаты (подробности — в FORMAL4_REPORT.md)

- **RAS 4 (default)**: BMC d12 + k-induction — **PROVEN unbounded** (повтор).
- **BHT 1024 / BTB 256 / IBTB 64**: BMC **PASS до depth 3** (BHT 1.6 с, IBTB 2.6 с,
  BTB 22.4 с); depth 4 — **TIMEOUT 90 с**; k-induction — **TIMEOUT 90 с**.
  Unbounded на штатных размерах **не доказан**.
- **EXU (BTB 256 / IBTB 64, BHT idx 10)**: BMC **PASS depth 4** (58.7 с, z3 0.99 ГБ);
  таблица BHT 1024 в harness не инстанцируется; bounded, не unbounded.
- **IFU (BHT 1024 / BTB 256 / IBTB 64 / RAS 4, target config)**: BMC **PASS depth 6**
  (79.9 с, z3 2.10 ГБ); depth 8 — TIMEOUT 300 с; bounded, не unbounded.
- **D-02 flush (fix A)**: leaf `fv_btb_flush` — **PROVEN unbounded** (P_SIZE=8:
  BMC d4 7.3 с + k-induction 51.3 с, covers 15/15, 2/2 мутации); P_SIZE=256 —
  BMC d3 PASS (16.4 с), d4 TIMEOUT, k-ind TIMEOUT, covers 8/15 (timeout), мутации
  2/2 CAUGHT. EXU-level flush — BMC d4/d5/d6 PASS (d6 292.8 с), covers 35/35 depth 5;
  negative control d6 — CAUGHT 160 с (d5 MISSED). IFU-level flush (wiring) — BMC d6
  PASS (6.4 с), covers 17/19 depth 8 (оба новых flush-cover достигнуты), negative
  control CAUGHT 8 с. Подробности — в отчёте.
- **FV-016 variant B**: shadow-monitor BMC d4 PASS, covers 38/38 depth 5;
  RTL-вариант B **не реализован** (только proposal в отчёте).
- **4-state**: 4-state formal tool в окружении **отсутствует**; Yosys/SMT2 —
  2-state; blocker зафиксирован в отчёте.
