-- Часть 1. Неповторяемое чтение (non-repeatable read).
-- 4 прогона - по одному на каждый режим

-- Шаг 0. Любая сессия: восстановление исходной цены.
UPDATE workspace SET price_per_hour = 1000 WHERE workspace_id = -501;

-- Шаг 1. Сессия A: первое чтение.
BEGIN;
SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
SELECT price_per_hour FROM workspace WHERE workspace_id = -501;
-- Ожидается: 1000.

-- Шаг 2. Сессия B: изменение цены и фиксация транзакции.
BEGIN;
SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
UPDATE workspace SET price_per_hour = 1200 WHERE workspace_id = -501;
COMMIT;

-- Шаг 3. Сессия A: повторное чтение в той же транзакции.
SELECT price_per_hour FROM workspace WHERE workspace_id = -501;
COMMIT;

-- После завершения всех прогонов, любая сессия:
UPDATE workspace SET price_per_hour = 1000 WHERE workspace_id = -501;
