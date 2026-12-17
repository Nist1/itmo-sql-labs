# Практика 6. Индексы и EXPLAIN ANALYZE

## Подготовка данных

В `public.booking` добавлены 100 000 броней для 100 рабочих мест. Запрос с `generate_series` создаёт 1000 часовых интервалов, а `CROSS JOIN` применяет расписание к каждому месту. Начало первой брони — 1 января 2026 года в 08:00 UTC, последней — 25 марта в 11:00 UTC. После вставки выполнили `ANALYZE public.booking` для обновления статистики. [SQL подготовки](../queries/optimization/01_setup.sql)

```sql
-- Подготовка данных один раз на пустой схеме, в psql.
-- В исходном запуске PostgreSQL выдал user_id = 3, coworking_id = 1.
-- Для повторения на другой базе сохраняем фактически выданные ID через \gset.
\set ON_ERROR_STOP on
BEGIN;
INSERT INTO public."user" (email, name, password_hash, role)
VALUES ('practice6@example.test', 'Менеджер практики 6', 'test', 'manager')
RETURNING user_id \gset

INSERT INTO public.coworking (name, address, opens_at, closes_at, manager_id)
VALUES ('Учебный коворкинг', 'Учебная улица, 1', '08:00', '22:00', :user_id)
RETURNING coworking_id \gset

INSERT INTO public.workspace (coworking_id, type, code, capacity, price_per_hour)
SELECT :coworking_id, 'desk', 'P6-' || n, 1, 100
FROM generate_series(1, 100) AS g(n);

SET TIME ZONE 'UTC';
WITH slots AS (
    SELECT n,
           timestamptz '2026-01-01 08:00+00'
               + (n / 12) * interval '1 day'
               + (n % 12) * interval '1 hour' AS starts_at
    FROM generate_series(0, 999) AS g(n)
)
INSERT INTO public.booking (workspace_id, user_id, start_time, end_time, status)
SELECT w.workspace_id,
       :user_id,
       s.starts_at,
       s.starts_at + interval '1 hour',
       CASE WHEN (s.n + w.workspace_id) % 20 = 0 THEN 'cancelled'
            ELSE 'confirmed'
       END
FROM public.workspace AS w
CROSS JOIN slots AS s
WHERE w.coworking_id = :coworking_id;
COMMIT;

ANALYZE public.booking;
SELECT count(*) AS bookings,
       count(DISTINCT workspace_id) AS workspaces,
       min(start_time) AS first_start,
       max(start_time) AS last_start
FROM public.booking;
```

![Результат в psql](../screenshots/optimization/01-bookings.png)

## Исходные замеры

Три запроса выполнены с `EXPLAIN (ANALYZE, BUFFERS)` до создания дополнительных индексов. Во всех трёх планах PostgreSQL последовательно просмотрел таблицу (`Seq Scan`). Время взято из строки `Execution Time`, обращения к блокам — из `Buffers` узла выполнения. [SQL запросов](../queries/optimization/02_baseline.sql)

| Запрос | Строк прошло фильтр | Строк отброшено | shared hit | Время, мс |
|---|---:|---:|---:|---:|
| Брони за 10 февраля | 1200 | 98 800 | 1137 | 8,492 |
| Отменённые брони за 10 февраля | 60 | 99 940 | 1137 | 9,624 |
| Количество броней места № 42 | 1000 | 99 000 | 1137 | 8,942 |

Условие по статусу сократило результат за день с 1200 броней до 60. Объём просмотра остался прежним. В третьем запросе узел `Seq Scan` передал 1000 подходящих строк узлу `Aggregate`, который вернул одно число.

### Брони за 10 февраля

```sql
SET TIME ZONE 'UTC';

-- Брони за 10 февраля. Замер до добавления индексов.
EXPLAIN (ANALYZE, BUFFERS)
SELECT *
FROM public.booking
WHERE start_time >= '2026-02-10'
  AND start_time <  '2026-02-11';
```

![Брони за 10 февраля](../screenshots/optimization/02-period-before.png)

### Отменённые брони за 10 февраля

```sql
-- Отменённые брони за тот же день.
EXPLAIN (ANALYZE, BUFFERS)
SELECT *
FROM public.booking
WHERE start_time >= '2026-02-10'
  AND start_time <  '2026-02-11'
  AND status = 'cancelled';
```

![Отменённые брони за 10 февраля](../screenshots/optimization/03-status-period-before.png)

### Количество броней места № 42

```sql
-- Количество броней рабочего места № 42.
EXPLAIN (ANALYZE, BUFFERS)
SELECT count(*)
FROM public.booking
WHERE workspace_id = 42;
```

![Количество броней места № 42](../screenshots/optimization/04-workspace-before.png)

## Сравнение индексов

**Индекс по времени начала.** Для поиска за 10 февраля PostgreSQL выбрал `Index Scan using idx_booking_start_time`. Обе границы дня указаны в `Index Cond`: по ним PostgreSQL нашёл нужный диапазон в индексе. Запрос вернул те же 1200 броней. В этом запуске время уменьшилось с 8,492 до 0,380 мс, а число обращений к блокам при выполнении — с 1137 до 18 (`shared hit=15 read=3`). [SQL эксперимента](../queries/optimization/03_indexes.sql)

```sql
-- Индекс 1. Поиск броней по времени начала.
CREATE INDEX idx_booking_start_time ON public.booking (start_time);

EXPLAIN (ANALYZE, BUFFERS)
SELECT *
FROM public.booking
WHERE start_time >= '2026-02-10'
  AND start_time <  '2026-02-11';
```

![План после создания индекса](../screenshots/optimization/05-period-start-index.png)

**Индекс по статусу.** По условию `status = 'cancelled'` PostgreSQL нашёл 5000 строк. Фильтр по дате отбросил 4940 из них, оставив 60 броней за 10 февраля. Время уменьшилось с 9,624 до 4,286 мс. Число обращений к блокам осталось близким к исходному — 1143 (`shared hit=1137 read=6`) при исходных 1137.

```sql
-- Индекс 2. Проверяем индекс по статусу отдельно от индекса по времени.
DROP INDEX public.idx_booking_start_time;
CREATE INDEX idx_booking_status ON public.booking (status);

EXPLAIN (ANALYZE, BUFFERS)
SELECT *
FROM public.booking
WHERE start_time >= '2026-02-10'
  AND start_time <  '2026-02-11'
  AND status = 'cancelled';
```

![План с индексом по статусу](../screenshots/optimization/06-status-index.png)

**Составной индекс по статусу и времени.** Статус и обе границы дня вошли в `Index Cond`. PostgreSQL сразу выбрал 60 отменённых броней за 10 февраля. Время выполнения составило 0,108 мс против 4,286 мс с индексом только по статусу и 9,624 мс в исходном плане. Число обращений к блокам при выполнении сократилось с 1143 для индекса по статусу до 16 (`shared hit=14 read=2`).

```sql
-- Индекс 3. Статус и время начала в одном индексе.
DROP INDEX public.idx_booking_status;
CREATE INDEX idx_booking_status_start ON public.booking (status, start_time);

EXPLAIN (ANALYZE, BUFFERS)
SELECT *
FROM public.booking
WHERE start_time >= '2026-02-10'
  AND start_time <  '2026-02-11'
  AND status = 'cancelled';
```

![План с составным индексом](../screenshots/optimization/07-status-start-index.png)

**Индекс по рабочему месту.** Для подсчёта броней места № 42 PostgreSQL выбрал `Index Only Scan`. Индекс вернул 1000 записей, а `Heap Fetches: 0` показывает, что обращаться к строкам таблицы не потребовалось. Время уменьшилось с 8,942 до 0,297 мс, число обращений к блокам — с 1137 до 7 (`shared hit=4 read=3`).

```sql
-- Индекс 4. Подсчёт броней одного рабочего места.
DROP INDEX public.idx_booking_status_start;
CREATE INDEX idx_booking_workspace ON public.booking (workspace_id);

EXPLAIN (ANALYZE, BUFFERS)
SELECT count(*)
FROM public.booking
WHERE workspace_id = 42;
```

![План подсчёта с индексом](../screenshots/optimization/08-workspace-index.png)

## Партиционирование по месяцам

Для эксперимента скопировали 100 000 броней в отдельную временную таблицу `booking_monthly`. Ключ партиционирования — `start_time`. Для января, февраля и марта создали по одной партиции. Затем повторили запрос за 10 февраля к родительской таблице. [SQL эксперимента](../queries/optimization/04_partitioning.sql)

В плане единственный узел сканирования — `Seq Scan on booking_feb`. По границам дат PostgreSQL исключил январь и март до выполнения запроса. Это и есть отсечение партиций (partition pruning). Внутри февраля последовательный просмотр проверил 33 600 строк, из которых 1200 подошли, а 32 400 были отброшены. В исходной таблице тот же запрос проверил все 100 000 строк.

```sql
-- Учебная копия с теми же столбцами и данными.
SET TIME ZONE 'UTC';
CREATE TEMP TABLE booking_monthly (LIKE public.booking)
PARTITION BY RANGE (start_time);

CREATE TEMP TABLE booking_jan PARTITION OF booking_monthly
    FOR VALUES FROM ('2026-01-01') TO ('2026-02-01');
CREATE TEMP TABLE booking_feb PARTITION OF booking_monthly
    FOR VALUES FROM ('2026-02-01') TO ('2026-03-01');
CREATE TEMP TABLE booking_mar PARTITION OF booking_monthly
    FOR VALUES FROM ('2026-03-01') TO ('2026-04-01');

INSERT INTO booking_monthly SELECT * FROM public.booking;
ANALYZE booking_monthly;

EXPLAIN (ANALYZE, BUFFERS)
SELECT *
FROM booking_monthly
WHERE start_time >= '2026-02-10'
  AND start_time <  '2026-02-11';
```

![План с отсечением партиций](../screenshots/optimization/09-partition-pruning.png)

Время выполнения составило 4,417 мс при 382 обращениях к локальным блокам временной таблицы. Для исходной таблицы до добавления индекса получили 8,492 мс, а с индексом по времени — 0,380 мс. Это отдельные замеры. Отсечение партиций подтверждает сам план, где указан только февраль.
