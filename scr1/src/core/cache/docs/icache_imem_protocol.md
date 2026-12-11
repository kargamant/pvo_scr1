# I-cache ↔ IMEM

Метки на стрелках у края схемы — имена портов `scr1_cache_wrapper`, метки
между обёрткой и кэшем — имена портов самого кэша. Каждая пара стрелок
показывает один путь сигнала через границу обёртки. Сигнатуры задают направления
сигналов. Расположение стрелок по вертикали не задаёт задержек в тактах.

```mermaid
sequenceDiagram
    participant C as I-cache
    participant W as scr1_cache_wrapper
    participant M as IMEM

    Note over W: Запрос и поля операции
    C->>W: mem_req_o, mem_cmd_o<br/>mem_addr_o
    W->>M: icache2mem_req_o, icache2mem_cmd_o<br/>icache2mem_addr_o

    Note over W: Подтверждение приёма запроса
    M-->>W: mem2icache_req_ack_i
    W-->>C: mem_req_ack_i

    Note over W: Статус операции и данные при чтении
    M-->>W: mem2icache_resp_i, mem2icache_rdata_i
    W-->>C: mem_resp_i, mem_rdata_i
```

### Протокол

Для чтения I-cache передаёт `req`, команду `RD` и адрес. IMEM-мост
принимает запрос на фронте `clk` при `req && req_ack`. `req_ack` означает,
что мост может принять запрос в свою очередь. При получении последнего слова
по AXI (`RVALID && RREADY && RLAST`) мост возвращает `RDY_OK` с `rdata`
или `RDY_ER`. При ожидании ответа на единственный запрос `resp = NOTRDY`.
[AXI-мост](../../../top/scr1_mem_axi.sv#L126)

Коды `resp` — `NOTRDY = 00`, `RDY_OK = 01`, `RDY_ER = 10`.

### Временная диаграмма

Номер такта обозначает восходящий фронт `clk` в центре столбца.
В примере мост свободен, включён bypass регистров запроса и ответа, а AXI
принимает адрес сразу. Запрос SCR1 и адрес AXI принимаются в такте 1
(0 тактов ожидания приёма). Последнее слово AXI и ответ SCR1 принимаются в
такте 4 (3 такта от приёма запроса в этом примере). Фактический интервал зависит
от готовности моста и AXI. При bypass ответа мост выдаёт `resp` в такте
приёма AXI-ответа.

![waveform](./icache_imem_protocol_waveform.png)

**Исходный код диаграммы в нотации wavedrom**:
```wavedrom
{
  "signal": [
    {"name": "clk", "wave": "n......"},
    {"name": "icache2mem_req_o", "wave": "010...."},
    {"name": "cmd, addr", "wave": "x3x....", "data":["RD, A"]},
    {"name": "mem2icache_req_ack_i", "wave": "1......"},
    {"name": "AXI AR handshake", "wave": "010...."},
    {"name": "AXI R last handshake", "wave": "0...10."},
    {"name": "mem2icache_resp_i", "wave": "2...32.", "data":["NOTRDY", "RDY_OK", "NOTRDY"]},
    {"name": "mem2icache_rdata_i", "wave": "x...3x.", "data":["Q"]}
  ],
  "head": {"tock": 0},
  "config": {"hscale": 2}
}
```
