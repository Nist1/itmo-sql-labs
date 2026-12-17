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
