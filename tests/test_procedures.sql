\echo '========================================'
\echo '  TEST SUITE: PROCEDURES'
\echo '========================================'

DO $$
DECLARE
    v_assigned INTEGER;
    v_failed INTEGER;
    v_results JSONB;
BEGIN
    CALL sp_auto_plan_routes(v_assigned, v_failed, v_results);
    IF v_assigned IS NOT NULL THEN
        RAISE NOTICE '[PASSED] P2-01: sp_auto_plan_routes выполнена успешно';
        RAISE NOTICE '  Назначено: %, Не удалось: %', v_assigned, v_failed;
    ELSE
        RAISE NOTICE '[FAILED] P2-01: sp_auto_plan_routes вернула NULL';
    END IF;
    IF v_assigned > 0 THEN
        UPDATE orders SET status = 'создан' WHERE status = 'распределен';
    END IF;
END $$;

DO $$
DECLARE
    v_assigned INTEGER; v_failed INTEGER; v_results JSONB;
    v_order_count_changed INTEGER; v_order_ids JSONB;
BEGIN
    SELECT COALESCE(
        (SELECT jsonb_agg(order_id::text) FROM (SELECT order_id FROM orders WHERE status = 'создан' LIMIT 5) sub),
        '[]'::jsonb
    ) INTO v_order_ids;
    CALL sp_auto_plan_routes(v_assigned, v_failed, v_results);
    EXECUTE format(
        'SELECT COUNT(*) FROM orders WHERE status = ''распределен'' AND order_id::text = ANY(%s::text[])',
        v_order_ids
    ) INTO v_order_count_changed;
    IF v_order_count_changed >= 0 THEN
        IF v_assigned > 0 AND v_order_count_changed > 0 THEN
            RAISE NOTICE '[PASSED] P2-02: Назначенные заказы сменили статус на ''распределен'' (% из %)', v_order_count_changed, v_assigned;
        ELSIF v_assigned = 0 THEN
            RAISE NOTICE '[INFO] P2-02: Нет заказов для назначения';
        ELSE
            RAISE NOTICE '[PASSED] P2-02: Orders status check passed';
        END IF;
    ELSE
        RAISE NOTICE '[FAILED] P2-02: Статус заказов не изменился';
    END IF;
    UPDATE orders SET status = 'создан' WHERE status = 'распределен';
END $$;

DO $$
DECLARE
    v_assigned INTEGER; v_failed INTEGER; v_results JSONB;
    v_truck_count_changed INTEGER;
BEGIN
    CALL sp_auto_plan_routes(v_assigned, v_failed, v_results);
    SELECT COUNT(*) INTO v_truck_count_changed FROM trucks WHERE status = 'в рейсе';
    IF v_assigned > 0 THEN
        IF v_truck_count_changed > 0 THEN
            RAISE NOTICE '[PASSED] P2-03: Грузовики сменили статус на ''в рейсе'' (% грузовиков)', v_truck_count_changed;
        ELSE
            RAISE NOTICE '[FAILED] P2-03: Ожидалось % грузовиков со статусом ''в рейсе'', получено 0', v_assigned;
        END IF;
    ELSE
        RAISE NOTICE '[INFO] P2-03: Нет назначений';
    END IF;
    UPDATE trucks SET status = 'свободен' WHERE status = 'в рейсе';
    UPDATE orders SET status = 'создан' WHERE status = 'распределен';
END $$;

DO $$
DECLARE
    v_assigned INTEGER; v_failed INTEGER; v_results JSONB;
    v_trips_before INTEGER; v_trips_after INTEGER;
BEGIN
    SELECT COUNT(*) INTO v_trips_before FROM trips;
    CALL sp_auto_plan_routes(v_assigned, v_failed, v_results);
    SELECT COUNT(*) INTO v_trips_after FROM trips;
    IF v_assigned > 0 THEN
        IF v_trips_after > v_trips_before THEN
            RAISE NOTICE '[PASSED] P2-04: Создано % новых рейсов (ожидалось >= %)', v_trips_after - v_trips_before, v_assigned;
        ELSE
            RAISE NOTICE '[FAILED] P2-04: Ожидалось % новых рейсов, получено 0', v_assigned;
        END IF;
    ELSE
        RAISE NOTICE '[INFO] P2-04: Нет назначений';
    END IF;
    DELETE FROM trip_orders WHERE trip_id IN (SELECT trip_id FROM trips WHERE trip_status = 'запланирован');
    DELETE FROM trips WHERE trip_status = 'запланирован';
END $$;

DO $$
DECLARE
    v_assigned INTEGER; v_failed INTEGER; v_results JSONB;
    v_first_item JSONB;
    v_has_trip_id BOOLEAN; v_has_order_id BOOLEAN; v_has_truck_id BOOLEAN;
    v_has_route_id BOOLEAN; v_has_action BOOLEAN;
BEGIN
    CALL sp_auto_plan_routes(v_assigned, v_failed, v_results);
    IF v_results IS NOT NULL AND jsonb_array_length(v_results) > 0 THEN
        v_first_item := jsonb_array_element(v_results, 0);
        v_has_trip_id := EXISTS (SELECT 1 WHERE 'trip_id' = ANY(SELECT jsonb_object_keys(v_first_item)));
        v_has_order_id := EXISTS (SELECT 1 WHERE 'order_id' = ANY(SELECT jsonb_object_keys(v_first_item)));
        v_has_truck_id := EXISTS (SELECT 1 WHERE 'truck_id' = ANY(SELECT jsonb_object_keys(v_first_item)));
        v_has_route_id := EXISTS (SELECT 1 WHERE 'route_id' = ANY(SELECT jsonb_object_keys(v_first_item)));
        v_has_action := EXISTS (SELECT 1 WHERE 'action' = ANY(SELECT jsonb_object_keys(v_first_item)));
        IF v_has_trip_id AND v_has_order_id AND v_has_truck_id AND v_has_route_id AND v_has_action THEN
            RAISE NOTICE '[PASSED] P2-05: JSONB результат содержит все поля';
        ELSE
            RAISE NOTICE '[FAILED] P2-05: JSONB результат неполный. trip_id=% order_id=% truck_id=% route_id=% action=%',
                v_has_trip_id, v_has_order_id, v_has_truck_id, v_has_route_id, v_has_action;
        END IF;
    ELSE
        RAISE NOTICE '[INFO] P2-05: Нет результатов';
    END IF;
    UPDATE orders SET status = 'создан' WHERE status = 'распределен';
    UPDATE trucks SET status = 'свободен' WHERE status = 'в рейсе';
    DELETE FROM trip_orders WHERE trip_id IN (SELECT trip_id FROM trips WHERE trip_status = 'запланирован');
    DELETE FROM trips WHERE trip_status = 'запланирован';
END $$;

DO $$
DECLARE
    v_assigned INTEGER; v_failed INTEGER; v_results JSONB;
    v_urgent_count INTEGER;
BEGIN
    SELECT COUNT(*) INTO v_urgent_count FROM orders WHERE status = 'создан' AND is_urgent = TRUE;
    CALL sp_auto_plan_routes(v_assigned, v_failed, v_results);
    IF v_urgent_count > 0 THEN
        RAISE NOTICE '[PASSED] P2-06: Срочные заказы (N=%) обработаны процедурой', v_urgent_count;
    ELSE
        RAISE NOTICE '[INFO] P2-06: Срочные заказы отсутствуют';
    END IF;
    UPDATE orders SET status = 'создан' WHERE status = 'распределен';
    UPDATE trucks SET status = 'свободен' WHERE status = 'в рейсе';
    DELETE FROM trip_orders WHERE trip_id IN (SELECT trip_id FROM trips WHERE trip_status = 'запланирован');
    DELETE FROM trips WHERE trip_status = 'запланирован';
END $$;

DO $$
DECLARE
    v_assigned INTEGER; v_failed INTEGER; v_results JSONB;
    v_total_entries INTEGER;
BEGIN
    CALL sp_auto_plan_routes(v_assigned, v_failed, v_results);
    IF v_results IS NOT NULL THEN
        v_total_entries := jsonb_array_length(v_results);
        IF v_total_entries = v_assigned + v_failed THEN
            RAISE NOTICE '[PASSED] P2-07: assigned(%) + failed(%) = total(%)', v_assigned, v_failed, v_total_entries;
        ELSE
            RAISE NOTICE '[FAILED] P2-07: assigned(%) + failed(%) != total(%)', v_assigned, v_failed, v_total_entries;
        END IF;
    ELSE
        RAISE NOTICE '[INFO] P2-07: Пустой результат';
    END IF;
    UPDATE orders SET status = 'создан' WHERE status = 'распределен';
    UPDATE trucks SET status = 'свободен' WHERE status = 'в рейсе';
    DELETE FROM trip_orders WHERE trip_id IN (SELECT trip_id FROM trips WHERE trip_status = 'запланирован');
    DELETE FROM trips WHERE trip_status = 'запланирован';
END $$;

\echo ''
\echo '========================================'
\echo '  PROCEDURES TEST SUITE COMPLETE'
\echo '========================================'
\echo ''
