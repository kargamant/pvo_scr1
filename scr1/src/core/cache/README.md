# SCR1 caches

Кэши инструкций и данных для SCR1 для Nexys 4 DDR

## Возможности

- direct-mapped, blocking;   
- I-cache: `Critical Word First` и `Early Restart` при заполнении строки;
- D-cache: последовательное заполнение всей строки словами из памяти;
- синхронные одномерные массивы с `ram_style = "block"` (фактическое размещение лучше смотреть в post-synthesis utilization report);
- I-cache - `SCR1_ICACHE_NUM_LINES` строк по `SCR1_ICACHE_LINE_WORDS` слов по 4 байта;  
- D-cache - `SCR1_DCACHE_NUM_LINES` строк по `SCR1_DCACHE_LINE_WORDS` слов по 4 байта;  
- D-cache: write-through, no-write-allocate, byte-enable для частичных stores;
- Предусмотрен bypass для boot BRAM и внешние MMIO;

> По умолчанию I-cache и D-cache сконфигурированы на 64 строки по 4 слова, то есть 1 КиБ.
> Объём и геометрию кэшей можно настраивать, но `SCR1_ICACHE_LINE_WORDS` и `SCR1_DCACHE_LINE_WORDS` должны быть степенью двойки не меньше 2 для корректной работы.


## Архитектура

```mermaid
flowchart LR
    CORE["SCR1 core"]

    IR["scr1_imem_router"]
    DR["scr1_dmem_router"]
    IC["I-cache<br/>64 x 16 байт = 1 КиБ"]
    DC["D-cache<br/>64 x 16 байт = 1 КиБ"]
    IAXI["Instruction AXI bridge"]
    DAXI["Data AXI bridge"]

    TCM["TCM<br/>0xF000_0000–0xF000_FFFF"]
    TIMER["Timer<br/>0xF004_0000–0xF004_001F"]
    AXI["AXI SmartConnect"]
    DDR["DDR2<br/>0x0000_0000–0x07FF_FFFF"]
    BOOT["Boot BRAM<br/>0xFFFF_0000–0xFFFF_FFFF"]
    MMIO["AXI MMIO<br/>UART / ID / clock registers"]

    CORE -- "instruction" --> IR
    IR -- "TCM region / port1" --> TCM
    IR -- "остальные адреса / port0" --> IC
    IC -- "miss или bypass" --> IAXI

    CORE -- "load / store" --> DR
    DR -- "TCM region / port1" --> TCM
    DR -- "timer region / port2" --> TIMER
    DR -- "остальные адреса / port0" --> DC
    DC -- "miss, write-through или bypass" --> DAXI

    IAXI --> AXI
    DAXI --> AXI
    AXI --> DDR
    AXI --> BOOT
    AXI --> MMIO

    classDef cache fill:#ffe49a,stroke:#b77900,stroke-width:3px,color:#111;
    class IC,DC cache;
```

### Диаграммы протоколов

- [Ядро <=> I-cache](./docs/core_icache_protocol.md)
- [Ядро <=> D-cache](./docs/core_dcache_protocol.md)
- [I-cache <=> IMEM](./docs/icache_imem_protocol.md)
- [D-cache <=> DMEM](./docs/dcache_dmem_protocol.md)

## Файлы

| Файл | Назначение |
|---|---|
| [`scr1_icache.sv`](./scr1_icache.sv) | Кэш инструкций |
| [`scr1_dcache.sv`](./scr1_dcache.sv) | Кэш данных |
| [`scr1_cache_wrapper.sv`](./scr1_cache_wrapper.sv) | Общая обёртка и соединение интерфейсов |

Интеграция выполнена в `scr1_top_axi.sv`

## Блочная верификация

- [Устройство тестового окружения](./docs/cache_verification_environment.md)
- [План верификации](./cache_verification_plan.md)

## Текущая конфигурация

| Кэш | Строк | Размер строки | Ёмкость данных | Cacheable |
|---|---:|---:|---:|---|
| I-cache | 64 | 16 байт | 1 КиБ | DDR2 `0x0000_0000–0x07FF_FFFF` |
| D-cache | 64 | 16 байт | 1 КиБ | DDR2 `0x0000_0000–0x07FF_FFFF` |

```systemverilog
.ICACHE_ADDR_MASK     (32'hF800_0000),
.ICACHE_ADDR_PATTERN  ('0),
.DCACHE_ADDR_MASK     (32'hF800_0000),
.DCACHE_ADDR_PATTERN  ('0)
```

Маска `0xF800_0000` выбрана специально для кэширования только адресов из DDR - `0x0000_0000–0x07FF_FFFF`.  

Адреса регистров внешних MMIO не были добавлены из-за сложности поддержания актуальности приходящих и уходящих данных с MMIO.  

Адреса TCM не были включены в кэш, т.к. TCM сама по себе является быстрой памятью и обращения происходят за один такт.  

## Политики

### I-cache

I-cache принимает только чтения. При miss строка остаётся невалидной до полного
заполнения, однако слова запрашиваются по политике Critical Word First: первым
запрашивается слово, которое вызвало miss, после чего refill циклически обходит
остальные слова строки.

Early Restart выдаёт ответ процессору сразу после успешного получения
критического слова, не ожидая окончания refill. Критическое слово одновременно
записывается в data-массив и сохраняется как данные ответа. При этом
I-cache остаётся blocking: новый запрос ядра не принимается, пока фоновое
заполнение текущей строки не завершится или не будет прервано.

При запросе инвалидации после раннего ответа остаток refill прекращается на
границе транзакции памяти. Если ответ памяти уже ожидается, I-cache сначала
принимает его, затем переходит к инвалидации. Незавершённая строка не становится
валидной, а подтверждение инвалидации выдаётся после очистки valid-битов.

### D-cache

D-cache обслуживает load hit локально. Каждый store отправляется нижней памяти,
после успешного store hit копия в кэше обновляется через byte-enable, то есть только конкретный байт/полуслово в строке. Store miss не загружает строку.

Массивы data и tag не сбрасываются, reset очищает только valid-биты и состояние FSM. 

## Мониторинг производительности

В I-cache и D-cache предусмотрены 32-битные счётчики запросов, hit/miss, refill,
ожидания памяти, bypass, ошибок, а также задержек промахов и write-through stores.
Они включаются директивой `SCR1_CACHE_PERF_COUNTERS`; для наблюдения через
`ila_icache_perf` и `ila_dcache_perf` нужно дополнительно включить
`SCR1_DEBUG_ILA` в `scr1_arch_custom.svh`. Счётчики обнуляются по `rst_n` и
переполняются по модулю $2^{32}$.

Основные метрики: `hit_rate = hits / (hits + misses)` и
`average_miss_penalty = miss_cycles / misses`. Поскольку кэши расположены после
роутеров, обращения к TCM и timer в статистику кэшей не входят.

## Ограничения

- один запрос одновременно;
- четыре одиночных чтения на fill, без burst;
- Critical Word First и Early Restart реализованы только в I-cache;
- после раннего ответа I-cache не принимает следующий запрос до завершения оставшейся части refill;
- нет ассоциативности, prefetch и write buffer;
- нет аппаратной когерентности I-cache/D-cache/DMA;

## Бенчмарки

Результаты бенчмарков представлены в
[таблице](https://docs.google.com/spreadsheets/d/1Z09Oc5KWd_BYFXryHQR0jsfkYbIVZM1zehx1FCA-16o/edit?usp=sharing).

## Версии  

### cache_1.4 - Critical Word First и Early Restart в I-cache

- Были добавлены `critical word first` и `early restart` оптимизации;

> Данные оптимизации хорошо изложены в книге Computer Architecture A Quantative Approach by John L. Hennesy David A. Patterson  

### cache_1.3 - добавлена инвалидация кэша по инструкции FENCE.I  

> Инструкция `FENCE.I` нужна для синхронизации записей в память инструкций с послежующей выборкой инструкций. То есть она обеспечивает видимость результата для последующих инструкций.  
> На уровне ядра при декодировании инструкции `FENCE.I` IDU выставляет fencei_req = 1'b1, после чего в EXU генерируется событие `exu_queue_vd & exu_queue.fencei_req`, по которому, во первых, сбрасывается очередь в IFU, а во вторых инвалидируется кэш инструкций.

- Был добавлен обработчик `FENCE.I`, который инвалидирует кэш по запросу от EXU с помощью handshake;
- В код загрузчика `scbl.c` был добавлен вызов `fencei()` перед исполнением загруженной программы. Загрузчик был пересобран, теперь актуальным образом является - `scbl_fencei.mem`;  
- Параметры геометрии кэша вынесены в хэдеры `scr1_arch_description.svh` и `scr1_arch_custom.svh` для NEXYS 4 DDR;  

### cache_1.2 - роутеры перед кэшами

- `imem_router` подключён напрямую к instruction-интерфейсу ядра;
- TCM-инструкции уходят с `port1` в TCM, минуя I-cache;
- `dmem_router` подключён напрямую к data-интерфейсу ядра;
- TCM и timer уходят с `port1`/`port2`, минуя D-cache;
- `port0` каждого роутера подключён к кэшу, а нижняя сторона кэша - к AXI;
- I-cache переведён на одну основную пару параметров `ADDR_MASK/ADDR_PATTERN`, общую по смыслу с D-cache;  

### cache_1.0 - базовая версия

Протестированные геометрии кэшей с одной и той же базовой архитектурой:

- `i1k_d1k`;
- `i16k_d1k`;
- `i32k_d1k`;
- `i1k_d4k`;
- `i1k_d16k`;
- `i32k_d16k`.

## Known bugs  

1. После версии 1.4 инвалидация перестала работать. На данный момент в процессе исправления.  