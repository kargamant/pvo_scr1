# Ядро ↔ D-cache

Метки на стрелках у края схемы — имена портов `scr1_cache_wrapper`, метки
между обёрткой и кэшем — имена портов самого кэша. Каждая пара стрелок
показывает один путь сигнала через границу обёртки. Сигнатуры задают направления
сигналов. Расположение стрелок по вертикали не задаёт задержек в тактах.

```mermaid
sequenceDiagram
    participant CPU as Ядро
    participant W as scr1_cache_wrapper
    participant C as D-cache

    Note over W: Запрос и поля операции
    CPU->>W: core2dmem_req_i, core2dmem_cmd_i<br/>core2dmem_addr_i, core2dmem_width_i<br/>core2dmem_wdata_i
    W->>C: cpu_req_i, cpu_cmd_i<br/>cpu_addr_i, cpu_width_i<br/>cpu_wdata_i

    Note over W: Подтверждение приёма запроса
    C-->>W: cpu_req_ack_o
    W-->>CPU: dmem2core_req_ack_o

    Note over W: Статус операции и данные при чтении
    C-->>W: cpu_resp_o, cpu_rdata_o
    W-->>CPU: dmem2core_resp_o, dmem2core_rdata_o
```

### Протокол

LSU выставляет `req`, команду `RD` или `WR`, адрес и размер доступа. Для
`WR` он также передаёт `wdata`. Запрос принят на фронте `clk` при
`req && req_ack`. До `RDY_OK` или `RDY_ER` LSU ждёт и держит `req = 0`
после приёма запроса. При успешном чтении ответ несёт `rdata`, при записи
используется статус. [LSU](../../pipeline/scr1_pipe_lsu.sv#L114)

Коды `resp` — `NOTRDY = 00`, `RDY_OK = 01`, `RDY_ER = 10`.

### Временная диаграмма

Номер такта обозначает восходящий фронт `clk` в центре столбца.
В примере чтение выставлено в такте 1, принято в такте 2 и завершено в такте 4
(1 такт до приёма, 2 такта от приёма до ответа). Запись принята сразу в такте 6
и завершена в такте 9 (0 тактов до приёма, 3 такта от приёма до ответа).
Эти интервалы иллюстрируют обмен и зависят от сигналов кэша.

![waveform](./core_dcache_protocol_waveform.png)

**Исходный код диаграммы в нотации wavedrom**:
```wavedrom
{
  "signal": [
    {"name": "clk", "wave": "n.........."},
    {"name": "core2dmem_req_i", "wave": "01.0..10..."},
    {"name": "cmd, addr, width", "wave": "x3.x..4x...", "data":["RD, A, WORD", "WR, B, WORD"]},
    {"name": "core2dmem_wdata_i", "wave": "x.....4x...", "data":["D"]},
    {"name": "dmem2core_req_ack_o", "wave": "0.10..10..."},
    {"name": "dmem2core_resp_o", "wave": "2...32...32", "data":["NOTRDY", "RDY_OK", "NOTRDY", "RDY_OK", "NOTRDY"]},
    {"name": "dmem2core_rdata_o", "wave": "x...3x.....", "data":["Q"]}
  ],
  "head": {"tock": 0},
  "config": {"hscale": 2}
}
```
