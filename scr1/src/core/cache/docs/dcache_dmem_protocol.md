# D-cache ↔ DMEM

Метки на стрелках у края схемы — имена портов `scr1_cache_wrapper`, метки
между обёрткой и кэшем — имена портов самого кэша. Каждая пара стрелок
показывает один путь сигнала через границу обёртки. Сигнатуры задают направления
сигналов. Расположение стрелок по вертикали не задаёт задержек в тактах.

```mermaid
sequenceDiagram
    participant C as D-cache
    participant W as scr1_cache_wrapper
    participant M as DMEM

    Note over W: Запрос и поля операции
    C->>W: mem_req_o, mem_cmd_o<br/>mem_addr_o, mem_width_o<br/>mem_wdata_o
    W->>M: dcache2mem_req_o, dcache2mem_cmd_o<br/>dcache2mem_addr_o, dcache2mem_width_o<br/>dcache2mem_wdata_o

    Note over W: Подтверждение приёма запроса
    M-->>W: mem2dcache_req_ack_i
    W-->>C: mem_req_ack_i

    Note over W: Статус операции и данные при чтении
    M-->>W: mem2dcache_resp_i, mem2dcache_rdata_i
    W-->>C: mem_resp_i, mem_rdata_i
```

### Протокол

D-cache передаёт `req`, команду, адрес, размер доступа и `wdata` для записи.
DMEM-мост принимает запрос на фронте `clk` при `req && req_ack`. При чтении
мост возвращает статус по последнему слову AXI (`RVALID && RREADY && RLAST`)
и выдаёт `rdata` при успехе. Статус записи определяется ответом AXI
(`BVALID && BREADY`). Для обеих операций ответ имеет код `RDY_OK` или
`RDY_ER`. [AXI-мост](../../../top/scr1_mem_axi.sv#L126)

Коды `resp` — `NOTRDY = 00`, `RDY_OK = 01`, `RDY_ER = 10`.

### Временная диаграмма

Номер такта обозначает восходящий фронт `clk` в центре столбца.
В примере мост свободен при подаче каждого запроса, включён bypass регистров
запроса и ответа. Чтение принято в такте 1, результат получен в такте 4
(3 такта). Запись принята в такте 6. AXI принимает её адрес в такте 6 и данные
в такте 7, статус приходит в такте 10 (4 такта от приёма запроса). В обоих
случаях ожидание `req_ack` занимает 0 тактов. Задержки AXI условные.

![waveform](./dcache_dmem_protocol_waveform.png)

**Исходный код диаграммы в нотации wavedrom**:
```wavedrom
{
  "signal": [
    {"name": "clk", "wave": "n..........."},
    {"name": "dcache2mem_req_o", "wave": "010...10...."},
    {"name": "cmd, addr, width", "wave": "x3x...4x....", "data":["RD, A, WORD", "WR, B, WORD"]},
    {"name": "dcache2mem_wdata_o", "wave": "x.....4x....", "data":["D"]},
    {"name": "mem2dcache_req_ack_i", "wave": "1..........."},
    {"name": "AXI AR handshake", "wave": "010........."},
    {"name": "AXI R last handshake", "wave": "0...10......"},
    {"name": "AXI AW handshake", "wave": "0.....10...."},
    {"name": "AXI W last handshake", "wave": "0......10..."},
    {"name": "AXI B handshake", "wave": "0.........10"},
    {"name": "mem2dcache_resp_i", "wave": "2...32....32", "data":["NOTRDY", "RDY_OK", "NOTRDY", "RDY_OK", "NOTRDY"]},
    {"name": "mem2dcache_rdata_i", "wave": "x...3x......", "data":["Q"]}
  ],
  "head": {"tock": 0},
  "config": {"hscale": 2}
}
```
