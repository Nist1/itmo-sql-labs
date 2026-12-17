-- Часть 1. Фантомное чтение (phantom read).
-- 4 прогона - по одному на каждый режим

-- Шаг 0. Любая сессия: удалить фантом из предыдущего прогона.
DELETE FROM workspace WHERE workspace_id = -503 AND coworking_id = -501;

-- Шаг 1. Сессия A: выборка рабочих мест.
BEGIN;
SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
SELECT workspace_id, code
FROM workspace
WHERE coworking_id = -501
ORDER BY code;
-- Ожидается: LAB-A, LAB-B (2 строки).

-- Шаг 2. Сессия B: добавить рабочее место.
BEGIN;
SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
INSERT INTO workspace (workspace_id, coworking_id, type, code, capacity, price_per_hour)
VALUES (-503, -501, 'desk', 'LAB-C', 1, 1300);
COMMIT;

-- Шаг 3. Сессия A: повторить тот же запрос.
SELECT workspace_id, code
FROM workspace
WHERE coworking_id = -501
ORDER BY code;
COMMIT;

-- После завершения всех прогонов, любая сессия:
DELETE FROM workspace WHERE workspace_id = -503 AND coworking_id = -501;
