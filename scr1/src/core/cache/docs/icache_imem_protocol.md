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

Диаграмма показывает одну транзакцию на портах IMEM.
