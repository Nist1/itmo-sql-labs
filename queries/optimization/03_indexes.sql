-- Индекс 1. Поиск броней по времени начала.
CREATE INDEX idx_booking_start_time ON public.booking (start_time);

EXPLAIN (ANALYZE, BUFFERS)
SELECT *
FROM public.booking
WHERE start_time >= '2026-02-10'
  AND start_time <  '2026-02-11';

-- Индекс 2. Проверяем индекс по статусу отдельно от индекса по времени.
DROP INDEX public.idx_booking_start_time;
CREATE INDEX idx_booking_status ON public.booking (status);

EXPLAIN (ANALYZE, BUFFERS)
SELECT *
FROM public.booking
WHERE start_time >= '2026-02-10'
  AND start_time <  '2026-02-11'
  AND status = 'cancelled';

-- Индекс 3. Статус и время начала в одном индексе.
DROP INDEX public.idx_booking_status;
CREATE INDEX idx_booking_status_start ON public.booking (status, start_time);

EXPLAIN (ANALYZE, BUFFERS)
SELECT *
FROM public.booking
WHERE start_time >= '2026-02-10'
  AND start_time <  '2026-02-11'
  AND status = 'cancelled';

-- Индекс 4. Подсчёт броней одного рабочего места.
DROP INDEX public.idx_booking_status_start;
CREATE INDEX idx_booking_workspace ON public.booking (workspace_id);

EXPLAIN (ANALYZE, BUFFERS)
SELECT count(*)
FROM public.booking
WHERE workspace_id = 42;
