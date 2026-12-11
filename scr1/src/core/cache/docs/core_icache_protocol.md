# Ядро ↔ I-cache

Метки на стрелках у края схемы — имена портов `scr1_cache_wrapper`, метки
между обёрткой и кэшем — имена портов самого кэша. Каждая пара стрелок
показывает один путь сигнала через границу обёртки. Сигнатуры задают направления
сигналов. Расположение стрелок по вертикали не задаёт задержек в тактах.

```mermaid
sequenceDiagram
    participant CPU as Ядро
    participant W as scr1_cache_wrapper
    participant C as I-cache

    Note over W: Запрос и поля операции
    CPU->>W: core2imem_req_i, core2imem_cmd_i<br/>core2imem_addr_i
    W->>C: cpu_req_i, cpu_cmd_i<br/>cpu_addr_i

    Note over W: Подтверждение приёма запроса
    C-->>W: cpu_req_ack_o
    W-->>CPU: imem2core_req_ack_o

    Note over W: Статус операции и данные при чтении
    C-->>W: cpu_resp_o, cpu_rdata_o
    W-->>CPU: imem2core_resp_o, imem2core_rdata_o
```

### Протокол

IFU выставляет `req`, команду `RD` и адрес выровненного слова. Запрос принят на
фронте `clk` при `req && req_ack`. IFU учитывает ответ при `RDY_OK` или `RDY_ER`
без отдельного подтверждения ответа. При обычной выборке успешный ответ несёт
слово инструкции в `rdata`. [IFU](../../pipeline/scr1_pipe_ifu.sv#L585)

Коды `resp` — `NOTRDY = 00`, `RDY_OK = 01`, `RDY_ER = 10`.

### Временная диаграмма

Номер такта обозначает восходящий фронт `clk` в центре столбца.
В примере IFU выставляет запрос в такте 1. Запрос принимается в такте 2, ответ
считывается в такте 4. Ожидание приёма занимает 1 такт, от приёма до ответа
проходит 2 такта. Оба интервала условные и зависят от сигналов кэша.

![waveform](./core_icache_protocol_waveform.png)

**Исходный код диаграммы в нотации wavedrom**:
```wavedrom
{
  "signal": [
    {"name": "clk", "wave": "n......"},
    {"name": "core2imem_req_i", "wave": "01.0..."},
    {"name": "cmd, addr", "wave": "x3.x...", "data":["RD, A"]},
    {"name": "imem2core_req_ack_o", "wave": "0.10..."},
    {"name": "imem2core_resp_o", "wave": "2...32.", "data":["NOTRDY", "RDY_OK", "NOTRDY"]},
    {"name": "imem2core_rdata_o", "wave": "x...3x.", "data":["Q"]}
  ],
  "head": {"tock": 0},
  "config": {"hscale": 2}
}
```
