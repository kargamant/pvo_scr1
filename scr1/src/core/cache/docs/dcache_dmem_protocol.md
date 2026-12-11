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

`width` задаёт размер доступа. `wdata` несёт данные записи, `rdata` — данные чтения.
