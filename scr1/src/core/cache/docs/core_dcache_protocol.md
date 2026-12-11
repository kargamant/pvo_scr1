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

`width` задаёт размер доступа. `wdata` несёт данные записи, `rdata` — данные чтения.

Порты `dcache_flush_i` / `dcache_flush_ack_o` на обёртке соответствуют
`flush_i` / `flush_ack_o` на D-cache. Это отдельный интерфейс обслуживания.
Сигнатуры не определяют, кто подаёт запрос `flush`.
