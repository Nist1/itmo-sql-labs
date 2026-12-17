-- Часть 2. Взаимная блокировка (deadlock).

-- Шаг 0. Любая сессия: исходные цены.
UPDATE workspace SET price_per_hour = 1000 WHERE workspace_id = -501;
UPDATE workspace SET price_per_hour = 1500 WHERE workspace_id = -502;

-- Шаг 1. Сессия A захватывает LAB-A.
BEGIN;
UPDATE workspace SET price_per_hour = price_per_hour + 100 WHERE workspace_id = -501;

-- Шаг 2. Сессия B захватывает LAB-B.
BEGIN;
UPDATE workspace SET price_per_hour = price_per_hour + 100 WHERE workspace_id = -502;

-- Шаг 3. Сессия A пытается изменить LAB-B (ожидает B).
UPDATE workspace SET price_per_hour = price_per_hour + 100 WHERE workspace_id = -502;

-- Шаг 4. Сессия B пытается изменить LAB-A (ожидает A).
UPDATE workspace SET price_per_hour = price_per_hour + 100 WHERE workspace_id = -501;

-- Восстановление исходных цен.
UPDATE workspace SET price_per_hour = 1000 WHERE workspace_id = -501;
UPDATE workspace SET price_per_hour = 1500 WHERE workspace_id = -502;
