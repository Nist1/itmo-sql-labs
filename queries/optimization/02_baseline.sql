SET TIME ZONE 'UTC';

-- Брони за 10 февраля. Замер до добавления индексов.
EXPLAIN (ANALYZE, BUFFERS)
SELECT *
FROM public.booking
WHERE start_time >= '2026-02-10'
  AND start_time <  '2026-02-11';

-- Отменённые брони за тот же день.
EXPLAIN (ANALYZE, BUFFERS)
SELECT *
FROM public.booking
WHERE start_time >= '2026-02-10'
  AND start_time <  '2026-02-11'
  AND status = 'cancelled';

-- Количество броней рабочего места № 42.
EXPLAIN (ANALYZE, BUFFERS)
SELECT count(*)
FROM public.booking
WHERE workspace_id = 42;
