\echo '============================================='
\echo '  LOGITRANS — PROCEDURE DEMO FOR PREZENTSIYA'
\echo '============================================='
\echo ''

-----------------------------------------------
-- STEP 1: Show the procedures exist
-----------------------------------------------
\echo '>>> Шаг 1: Проверяем, что процедуры созданы'
SELECT routine_name, routine_type
FROM information_schema.routines
WHERE routine_schema = 'public'
  AND routine_name IN ('sp_check_trip_assignment', 'sp_auto_plan_routes');
\echo ''

-----------------------------------------------
-- STEP 2: Show initial data (orders, trucks, drivers)
-----------------------------------------------
\echo '>>> Шаг 2: Исходные данные — заказы со статусом ''создан'''
SELECT order_id, pickup_address, delivery_address,
       cargo_weight_kg, cargo_volume_m3, is_urgent, status
FROM orders
WHERE status = 'создан'
ORDER BY is_urgent DESC, order_id
LIMIT 10;
\echo ''

\echo '>>> Шаг 3: Доступные грузовики'
SELECT truck_id, plate_number, brand,
       payload_capacity_kg, cargo_volume_m3,
       status, required_license_cat
FROM trucks
ORDER BY truck_id
LIMIT 10;
\echo ''

\echo '>>> Шаг 4: Водители'
SELECT driver_id, full_name, current_weekly_hours, max_weekly_hours, rating
FROM drivers
ORDER BY driver_id
LIMIT 10;
\echo ''

-----------------------------------------------
-- STEP 5: TEST sp_check_trip_assignment
-----------------------------------------------
\echo '===================================================='
\echo '  ТЕСТИРОВАНИЕ: sp_check_trip_assignment (Проверка)'
\echo '===================================================='
\echo ''

\echo '>>> Тест №1: Валидная пара (водитель 1, грузовик 1, заказ 1, маршрут 1)'
DO $$
DECLARE v_can BOOLEAN; v_res TEXT;
BEGIN
    CALL sp_check_trip_assignment(1, 1, 1, 1, v_can, v_res);
    RAISE NOTICE '[RESULT] can_assign=% | %', v_can, v_res;
END $$;
\echo ''

\echo '>>> Тест №2: Грузовик уже в рейсе — отказ'
DO $$
DECLARE v_can BOOLEAN; v_res TEXT;
BEGIN
    CALL sp_check_trip_assignment(1, 3, 1, 1, v_can, v_res);
    RAISE NOTICE '[RESULT] can_assign=% | %', v_can, v_res;
END $$;
\echo ''

\echo '>>> Тест №3: Превышение грузоподъёмности — отказ'
DO $$
DECLARE v_can BOOLEAN; v_res TEXT;
BEGIN
    CALL sp_check_trip_assignment(1, 1, 2, 1, v_can, v_res);
    RAISE NOTICE '[RESULT] can_assign=% | %', v_can, v_res;
END $$;
\echo ''

\echo '>>> Тест №4: Неправильная категория прав — отказ'
DO $$
DECLARE v_can BOOLEAN; v_res TEXT;
BEGIN
    CALL sp_check_trip_assignment(3, 1, 1, 1, v_can, v_res);
    RAISE NOTICE '[RESULT] can_assign=% | %', v_can, v_res;
END $$;
\echo ''

\echo '>>> Тест №5: Превышение лимита рабочих часов — отказ'
DO $$
DECLARE v_can BOOLEAN; v_res TEXT;
BEGIN
    CALL sp_check_trip_assignment(2, 1, 1, 1, v_can, v_res);
    RAISE NOTICE '[RESULT] can_assign=% | %', v_can, v_res;
END $$;
\echo ''

-----------------------------------------------
-- STEP 6: TEST sp_auto_plan_routes
-----------------------------------------------
\echo '===================================================='
\echo '  ТЕСТИРОВАНИЕ: sp_auto_plan_routes (Авто-маршруты)'
\echo '===================================================='
\echo ''

\echo '>>> Вызов sp_auto_plan_routes — автоматическое назначение'
DO $$
DECLARE v_assigned INTEGER; v_failed INTEGER; v_results JSONB;
BEGIN
    CALL sp_auto_plan_routes(v_assigned, v_failed, v_results);
    RAISE NOTICE '[SUMMARY] Назначено: %, Не удалось: %', v_assigned, v_failed;
END $$;
\echo ''

\echo '>>> Результат в JSONB (назначения)'
DO $$
DECLARE v_assigned INTEGER; v_failed INTEGER; v_results JSONB;
BEGIN
    CALL sp_auto_plan_routes(v_assigned, v_failed, v_results);
    RAISE NOTICE '%', v_results;
END $$;
\echo ''

\echo '>>> Показываем созданные рейсы'
SELECT trip_id, route_id, truck_id, driver_id,
       trip_status, start_time, planned_end_time
FROM trips
ORDER BY trip_id DESC
LIMIT 15;
\echo ''

\echo '>>> Статус заказов после планирования'
SELECT status, COUNT(*) as cnt
FROM orders
GROUP BY status
ORDER BY status;
\echo ''

\echo '>>> Статус грузовиков после планирования'
SELECT status, COUNT(*) as cnt
FROM trucks
GROUP BY status
ORDER BY status;
\echo ''

-----------------------------------------------
-- STEP 7: Cleanup (reset state for re-runs)
-----------------------------------------------
\echo '>>> Очистка: удаляем запланированные рейсы'
DELETE FROM trip_orders WHERE trip_id IN (SELECT trip_id FROM trips WHERE trip_status = 'запланирован');
DELETE FROM trips WHERE trip_status = 'запланирован';
UPDATE orders SET status = 'создан' WHERE status = 'распределен';
UPDATE trucks SET status = 'свободен' WHERE status = 'в рейсе';
UPDATE drivers SET current_weekly_hours = 0;
\echo ''

\echo '>>> Сброс завершён — данные готовы к повторному запуску'
\echo ''
\echo '============================================='
\echo '  DEMO COMPLETE'
\echo '============================================='
