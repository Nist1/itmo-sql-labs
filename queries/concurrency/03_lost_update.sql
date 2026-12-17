-- Часть 1. Потерянное обновление (lost update).
-- A увеличивает цену на 200, B — на 300. Оба читают исходные 1000.
-- Если оба изменения применены, результат должен быть 1500.
-- 4 прогона - по одному на каждый режим

-- Шаг 0. Любая сессия: восстановить начальную цену.
UPDATE workspace SET price_per_hour = 1000 WHERE workspace_id = -501;

-- Шаг 1. Сессия A: чтение.
BEGIN;
SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
SELECT price_per_hour FROM workspace WHERE workspace_id = -501;
-- 1000.

-- Шаг 2. Сессия B: чтение.
BEGIN;
SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
SELECT price_per_hour FROM workspace WHERE workspace_id = -501;
-- 1000.

-- Шаг 3. Сессия A: записать вычисленный результат.
UPDATE workspace SET price_per_hour = 1200 WHERE workspace_id = -501;
COMMIT;

-- Шаг 4. Сессия B: записать результат, вычисленный из старого значения.
UPDATE workspace SET price_per_hour = 1300 WHERE workspace_id = -501;
-- При успешном UPDATE выполнить:
COMMIT;

-- Если получена ошибка 40001 (could not serialize access due to concurrent update),
-- вместо COMMIT выполнить ROLLBACK;

-- Шаг 5. Любая сессия: проверить итог.
SELECT price_per_hour FROM workspace WHERE workspace_id = -501;

-- После завершения всех прогонов восстановить цену:
UPDATE workspace SET price_per_hour = 1000 WHERE workspace_id = -501;
