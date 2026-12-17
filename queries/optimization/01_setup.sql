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
