-- Практика 5. Подготовка данных.
BEGIN;

INSERT INTO "user" (user_id, email, name, password_hash, role)
VALUES
    (-501, 'lab5.manager@test.local', 'Manager', 'test', 'manager'),
    (-502, 'lab5.client1@test.local', 'Client 1', 'test', 'client'),
    (-503, 'lab5.client2@test.local', 'Client 2', 'test', 'client');

INSERT INTO coworking (coworking_id, name, address, opens_at, closes_at, manager_id)
VALUES (-501, 'Concurrency Lab', 'Test address', '08:00', '22:00', -501);

INSERT INTO workspace (workspace_id, coworking_id, type, code, capacity, price_per_hour)
VALUES
    (-501, -501, 'desk', 'LAB-A', 1, 1000),
    (-502, -501, 'desk', 'LAB-B', 1, 1500);

COMMIT;

SELECT workspace_id, code, price_per_hour
FROM workspace
WHERE coworking_id = -501
ORDER BY code;
