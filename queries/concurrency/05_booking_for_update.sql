-- Часть 3. Защита от двойной брони: SELECT FOR UPDATE.

-- Шаг 0. Любая сессия: очистка только тестовых броней данного эксперимента.
DELETE FROM booking
WHERE workspace_id = -501 AND user_id IN (-502, -503);

-- Шаг 1. Сессия A: захватить блокировку рабочего места.
BEGIN;
SELECT workspace_id FROM workspace
WHERE workspace_id = -501
FOR UPDATE;

-- Шаг 2. Сессия B: попытаться захватить то же место (ожидание).
BEGIN;
SELECT workspace_id FROM workspace
WHERE workspace_id = -501
FOR UPDATE;

-- Шаг 3. Сессия A: проверить пересечение интервалов [start_time, end_time).
SELECT booking_id
FROM booking
WHERE workspace_id = -501 AND status <> 'cancelled'
  AND start_time < '2027-01-15 12:00+03'
  AND end_time > '2027-01-15 10:00+03';
-- Если проверка вернула 0 строк, создать бронь под удерживаемой блокировкой.
INSERT INTO booking (workspace_id, user_id, start_time, end_time, status)
VALUES (-501, -502, '2027-01-15 10:00+03', '2027-01-15 12:00+03', 'pending');
COMMIT;

-- Шаг 4. Сессия B: SELECT FOR UPDATE завершится, затем отдельная проверка.
SELECT booking_id
FROM booking
WHERE workspace_id = -501 AND status <> 'cancelled'
  AND start_time < '2027-01-15 12:00+03'
  AND end_time > '2027-01-15 10:00+03';
-- Ожидается: 1 строка. Интервал занят, вставку не выполняем.
ROLLBACK;

-- Шаг 5. Любая сессия: ожидается единственная бронь клиента -502.
SELECT booking_id, workspace_id, user_id, start_time, end_time, status
FROM booking
WHERE workspace_id = -501;
