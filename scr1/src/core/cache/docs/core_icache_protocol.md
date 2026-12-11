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

Порты `icache_invalidate_i` / `icache_invalidate_ack_o` на обёртке
соответствуют `invalidate_i` / `invalidate_ack_o` на I-cache. Это отдельный
интерфейс обслуживания. Сигнатуры не определяют, кто подаёт запрос инвалидации.
