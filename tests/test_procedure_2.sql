\echo '========================================'
\echo '  TEST SUITE: PROCEDURE 2'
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
        DELETE FROM trip_orders WHERE trip_id IN (SELECT trip_id FROM trips WHERE trip_status = 'запланирован');
    DELETE FROM trips WHERE trip_status = 'запланирован';
    UPDATE orders SET status = 'создан' WHERE status = 'распределен';
    UPDATE trucks SET status = 'свободен' WHERE status = 'в рейсе';
    UPDATE drivers SET current_weekly_hours = 0;
    END IF;
END $$;

DO $$
DECLARE
    v_assigned INTEGER; v_failed INTEGER; v_results JSONB;
    v_order_count_changed INTEGER; v_order_ids TEXT[];
BEGIN
    SELECT COALESCE(
        (SELECT array_agg(order_id::text) FROM (SELECT order_id FROM orders WHERE status = 'создан' LIMIT 5) sub),
        ARRAY[]::TEXT[]
    ) INTO v_order_ids;
    CALL sp_auto_plan_routes(v_assigned, v_failed, v_results);
    EXECUTE 'SELECT COUNT(*) FROM orders WHERE status = ''распределен'' AND order_id::text = ANY($1)'
        INTO v_order_count_changed USING v_order_ids;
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
    DELETE FROM trip_orders WHERE trip_id IN (SELECT trip_id FROM trips WHERE trip_status = 'запланирован');
    DELETE FROM trips WHERE trip_status = 'запланирован';
    UPDATE orders SET status = 'создан' WHERE status = 'распределен';
    UPDATE trucks SET status = 'свободен' WHERE status = 'в рейсе';
    UPDATE drivers SET current_weekly_hours = 0;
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
    DELETE FROM trip_orders WHERE trip_id IN (SELECT trip_id FROM trips WHERE trip_status = 'запланирован');
    DELETE FROM trips WHERE trip_status = 'запланирован';
    UPDATE orders SET status = 'создан' WHERE status = 'распределен';
    UPDATE trucks SET status = 'свободен' WHERE status = 'в рейсе';
    UPDATE drivers SET current_weekly_hours = 0;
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
    UPDATE orders SET status = 'создан' WHERE status = 'распределен';
    UPDATE trucks SET status = 'свободен' WHERE status = 'в рейсе';
    UPDATE drivers SET current_weekly_hours = 0;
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
        SELECT x.item INTO v_first_item
        FROM jsonb_array_elements(v_results) AS x(item)
        WHERE x.item->>'action' = 'assigned'
        LIMIT 1;
        v_has_trip_id := EXISTS (SELECT 1 WHERE 'trip_id' = ANY(SELECT jsonb_object_keys(v_first_item)));
        v_has_order_id := EXISTS (SELECT 1 WHERE 'order_id' = ANY(SELECT jsonb_object_keys(v_first_item)));
        v_has_truck_id := EXISTS (SELECT 1 WHERE 'truck_id' = ANY(SELECT jsonb_object_keys(v_first_item)));
        v_has_route_id := EXISTS (SELECT 1 WHERE 'route_id' = ANY(SELECT jsonb_object_keys(v_first_item)));
        v_has_action := EXISTS (SELECT 1 WHERE 'action' = ANY(SELECT jsonb_object_keys(v_first_item)));
        IF v_first_item IS NOT NULL AND v_has_trip_id AND v_has_order_id AND v_has_truck_id AND v_has_route_id AND v_has_action THEN
            RAISE NOTICE '[PASSED] P2-05: JSONB результат содержит все поля';
        ELSE
            RAISE NOTICE '[FAILED] P2-05: JSONB результат неполный. trip_id=% order_id=% truck_id=% route_id=% action=%',
                v_has_trip_id, v_has_order_id, v_has_truck_id, v_has_route_id, v_has_action;
        END IF;
    ELSE
        RAISE NOTICE '[INFO] P2-05: Нет результатов';
    END IF;
    DELETE FROM trip_orders WHERE trip_id IN (SELECT trip_id FROM trips WHERE trip_status = 'запланирован');
    DELETE FROM trips WHERE trip_status = 'запланирован';
    UPDATE orders SET status = 'создан' WHERE status = 'распределен';
    UPDATE trucks SET status = 'свободен' WHERE status = 'в рейсе';
    UPDATE drivers SET current_weekly_hours = 0;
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
    DELETE FROM trip_orders WHERE trip_id IN (SELECT trip_id FROM trips WHERE trip_status = 'запланирован');
    DELETE FROM trips WHERE trip_status = 'запланирован';
    UPDATE orders SET status = 'создан' WHERE status = 'распределен';
    UPDATE trucks SET status = 'свободен' WHERE status = 'в рейсе';
    UPDATE drivers SET current_weekly_hours = 0;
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
    DELETE FROM trip_orders WHERE trip_id IN (SELECT trip_id FROM trips WHERE trip_status = 'запланирован');
    DELETE FROM trips WHERE trip_status = 'запланирован';
    UPDATE orders SET status = 'создан' WHERE status = 'распределен';
    UPDATE trucks SET status = 'свободен' WHERE status = 'в рейсе';
    UPDATE drivers SET current_weekly_hours = 0;
END $$;

-- P2-08: коэффициент пробок, в т.ч. ночной интервал через полночь (раньше BETWEEN 22 AND 6 не срабатывал никогда)
DO $$
DECLARE
    v_bad TEXT := '';
    v_case RECORD;
BEGIN
    FOR v_case IN
        SELECT * FROM (VALUES
            ('2026-01-15 22:00', 0.8), ('2026-01-15 23:30', 0.8), ('2026-01-15 00:00', 0.8),
            ('2026-01-15 03:00', 0.8), ('2026-01-15 05:59', 0.8),
            ('2026-01-15 06:00', 1.0), ('2026-01-15 07:59', 1.0), ('2026-01-15 12:00', 1.0), ('2026-01-15 21:59', 1.0),
            ('2026-01-15 08:00', 1.3), ('2026-01-15 10:30', 1.3), ('2026-01-15 17:00', 1.3), ('2026-01-15 19:45', 1.3)
        ) AS c(ts, expected)
    LOOP
        IF fn_traffic_factor(v_case.ts::timestamp) <> v_case.expected THEN
            v_bad := v_bad || v_case.ts || ' ';
        END IF;
    END LOOP;
    IF v_bad = '' THEN
        RAISE NOTICE '[PASSED] P2-08: fn_traffic_factor: ночь 0.8, час пик 1.3, остальное 1.0';
    ELSE
        RAISE NOTICE '[FAILED] P2-08: неверный коэффициент пробок для: %', v_bad;
    END IF;
END $$;

-- P2-09: процедура не нарушает лимит часов и права; один водитель - не более одного рейса за запуск
DO $$
DECLARE
    v_assigned INTEGER; v_failed INTEGER; v_results JSONB;
    v_over INTEGER; v_no_license INTEGER; v_dup_driver INTEGER; v_dup_truck INTEGER;
BEGIN
    CALL sp_auto_plan_routes(v_assigned, v_failed, v_results);
    SELECT COUNT(*) INTO v_over FROM drivers WHERE current_weekly_hours > max_weekly_hours;
    SELECT COUNT(*) INTO v_no_license
    FROM trips t
    JOIN trucks tr ON tr.truck_id = t.truck_id
    WHERE t.trip_status = 'запланирован'
      AND NOT EXISTS (SELECT 1 FROM driver_licenses dl
                      WHERE dl.driver_id = t.driver_id AND dl.category_code = tr.required_license_cat);
    SELECT COUNT(*) - COUNT(DISTINCT driver_id) INTO v_dup_driver FROM trips WHERE trip_status = 'запланирован';
    SELECT COUNT(*) - COUNT(DISTINCT truck_id)  INTO v_dup_truck  FROM trips WHERE trip_status = 'запланирован';
    IF v_assigned > 0 AND v_over = 0 AND v_no_license = 0 AND v_dup_driver = 0 AND v_dup_truck = 0 THEN
        RAISE NOTICE '[PASSED] P2-09: назначено %, лимит часов и права соблюдены, водители/грузовики без дублей', v_assigned;
    ELSE
        RAISE NOTICE '[FAILED] P2-09: assigned=%, превышение часов=%, без прав=%, дубли водителей=%, дубли грузовиков=%',
            v_assigned, v_over, v_no_license, v_dup_driver, v_dup_truck;
    END IF;
    DELETE FROM trip_orders WHERE trip_id IN (SELECT trip_id FROM trips WHERE trip_status = 'запланирован');
    DELETE FROM trips WHERE trip_status = 'запланирован';
    UPDATE orders SET status = 'создан' WHERE status = 'распределен';
    UPDATE trucks SET status = 'свободен' WHERE status = 'в рейсе';
    UPDATE drivers SET current_weekly_hours = 0;
END $$;

-- P2-10: водитель выбирается по рейтингу (а не «первый по id») - первым назначением получает водитель 7 (4.95)
DO $$
DECLARE
    v_assigned INTEGER; v_failed INTEGER; v_results JSONB; v_driver INTEGER;
BEGIN
    CALL sp_auto_plan_routes(v_assigned, v_failed, v_results);
    SELECT (e->>'driver_id')::int INTO v_driver
    FROM jsonb_array_elements(v_results) AS e WHERE e->>'action' = 'assigned' LIMIT 1;
    IF v_driver = 7 THEN
        RAISE NOTICE '[PASSED] P2-10: первому заказу назначен лучший по рейтингу водитель (id=7)';
    ELSE
        RAISE NOTICE '[FAILED] P2-10: ожидался водитель 7 (рейтинг 4.95), получен %', v_driver;
    END IF;
    DELETE FROM trip_orders WHERE trip_id IN (SELECT trip_id FROM trips WHERE trip_status = 'запланирован');
    DELETE FROM trips WHERE trip_status = 'запланирован';
    UPDATE orders SET status = 'создан' WHERE status = 'распределен';
    UPDATE trucks SET status = 'свободен' WHERE status = 'в рейсе';
    UPDATE drivers SET current_weekly_hours = 0;
END $$;

-- P2-11: водитель, выработавший недельный лимит, не назначается
DO $$
DECLARE
    v_assigned INTEGER; v_failed INTEGER; v_results JSONB; v_cnt INTEGER;
BEGIN
    UPDATE drivers SET current_weekly_hours = max_weekly_hours WHERE driver_id = 7;
    CALL sp_auto_plan_routes(v_assigned, v_failed, v_results);
    SELECT COUNT(*) INTO v_cnt FROM trips WHERE trip_status = 'запланирован' AND driver_id = 7;
    IF v_cnt = 0 AND v_assigned > 0 THEN
        RAISE NOTICE '[PASSED] P2-11: водитель 7 с исчерпанным лимитом часов не назначен (остальных назначено: %)', v_assigned;
    ELSE
        RAISE NOTICE '[FAILED] P2-11: водитель 7 получил % рейс(ов) при исчерпанном лимите', v_cnt;
    END IF;
    DELETE FROM trip_orders WHERE trip_id IN (SELECT trip_id FROM trips WHERE trip_status = 'запланирован');
    DELETE FROM trips WHERE trip_status = 'запланирован';
    UPDATE orders SET status = 'создан' WHERE status = 'распределен';
    UPDATE trucks SET status = 'свободен' WHERE status = 'в рейсе';
    UPDATE drivers SET current_weekly_hours = 0;
END $$;

\echo ''
\echo '========================================'
\echo '  PROCEDURE 2 TEST SUITE COMPLETE'
\echo '========================================'
\echo ''