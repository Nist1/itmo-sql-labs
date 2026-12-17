-- Часть 3. Защита от двойной брони: EXCLUDE.

-- Шаг 0. Любая сессия: удалить тестовые брони.
DELETE FROM booking
WHERE workspace_id = -501 AND user_id IN (-502, -503);

-- Шаг 1. Сессия A: создать бронь, пока не фиксировать.
BEGIN;
INSERT INTO booking (workspace_id, user_id, start_time, end_time, status)
VALUES (-501, -502, '2027-01-15 10:00+03', '2027-01-15 12:00+03', 'pending');

-- Шаг 2. Сессия B: попытаться создать бронь на тот же интервал.
BEGIN;
INSERT INTO booking (workspace_id, user_id, start_time, end_time, status)
VALUES (-501, -503, '2027-01-15 10:00+03', '2027-01-15 12:00+03', 'pending');
-- Ожидается блокировка до завершения транзакции A.

-- Шаг 3. Сессия A.
COMMIT;

-- Шаг 4. Сессия B: ожидается ошибка SQLSTATE 23P01
ROLLBACK;

-- Шаг 5. Любая сессия: в таблице осталась одна бронь клиента -502.
SELECT booking_id, workspace_id, user_id, start_time, end_time, status
FROM booking
WHERE workspace_id = -501;
