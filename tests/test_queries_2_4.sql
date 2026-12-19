\echo '========================================'
\echo '  TEST SUITE: QUERIES 2 AND 4'
\echo '========================================'
\echo ''
\echo '--- Запрос №2: грузовики без рейсов больше 3 дней ---'

SELECT
    t.plate_number AS truck_number,
    MAX(tr.start_time)::date AS last_trip_date
FROM trucks t
LEFT JOIN trips tr ON tr.truck_id = t.truck_id AND tr.trip_status <> 'отменен'
GROUP BY t.truck_id, t.plate_number
HAVING MAX(tr.start_time) IS NULL
    OR MAX(tr.start_time) < CURRENT_TIMESTAMP - INTERVAL '3 days'
ORDER BY last_trip_date NULLS FIRST;

\echo ''
\echo '--- Запрос №4: склады заполненностью больше 90% ---'

SELECT
    w.address AS warehouse_address,
    ROUND(SUM(o.cargo_volume_m3) / w.max_capacity_m3 * 100.0, 2) AS occupancy_pct
FROM warehouses w
JOIN warehouse_operations wo ON wo.warehouse_id = w.warehouse_id AND wo.status = 'на складе'
JOIN orders o ON o.order_id = wo.order_id
GROUP BY w.warehouse_id, w.address, w.max_capacity_m3
HAVING SUM(o.cargo_volume_m3) / w.max_capacity_m3 * 100.0 > 90.0
ORDER BY occupancy_pct DESC;

DO $$
DECLARE v_count INTEGER;
BEGIN
    SELECT COUNT(*) INTO v_count
    FROM trucks t
    WHERE t.plate_number = 'А111АА77'
      AND NOT EXISTS (
          SELECT 1 FROM trips tr
          WHERE tr.truck_id = t.truck_id
            AND tr.trip_status <> 'отменен'
            AND tr.start_time >= CURRENT_TIMESTAMP - INTERVAL '3 days'
      );
    IF v_count = 1 THEN
        RAISE NOTICE '[PASSED] №2: грузовик А111АА77 с рейсом 10 дней назад попал в выборку';
    ELSE
        RAISE NOTICE '[FAILED] №2: грузовик А111АА77 должен простаивать больше 3 дней';
    END IF;
END $$;

DO $$
DECLARE v_count INTEGER;
BEGIN
    SELECT COUNT(*) INTO v_count
    FROM trucks t
    WHERE t.plate_number = 'Б222ББ77'
      AND NOT EXISTS (
          SELECT 1 FROM trips tr
          WHERE tr.truck_id = t.truck_id
            AND tr.trip_status <> 'отменен'
            AND tr.start_time >= CURRENT_TIMESTAMP - INTERVAL '3 days'
      );
    IF v_count = 0 THEN
        RAISE NOTICE '[PASSED] №2: грузовик Б222ББ77 с рейсом вчера не попал в выборку';
    ELSE
        RAISE NOTICE '[FAILED] №2: грузовик Б222ББ77 ошибочно попал в выборку';
    END IF;
END $$;

DO $$
DECLARE v_count INTEGER;
BEGIN
    SELECT COUNT(*) INTO v_count
    FROM trucks t
    WHERE NOT EXISTS (SELECT 1 FROM trips tr WHERE tr.truck_id = t.truck_id)
      AND t.plate_number = 'Е666ЕЕ77';
    IF v_count = 1 THEN
        RAISE NOTICE '[PASSED] №2: грузовик Е666ЕЕ77 без единого рейса считается простаивающим';
    ELSE
        RAISE NOTICE '[FAILED] №2: грузовик Е666ЕЕ77 должен быть в выборке';
    END IF;
END $$;

DO $$
DECLARE v_pct NUMERIC;
BEGIN
    SELECT ROUND(SUM(o.cargo_volume_m3) / w.max_capacity_m3 * 100.0, 2) INTO v_pct
    FROM warehouses w
    JOIN warehouse_operations wo ON wo.warehouse_id = w.warehouse_id AND wo.status = 'на складе'
    JOIN orders o ON o.order_id = wo.order_id
    WHERE w.warehouse_id = 1
    GROUP BY w.warehouse_id, w.max_capacity_m3;
    IF v_pct = 95.00 THEN
        RAISE NOTICE '[PASSED] №4: склад 1 заполнен на 95%% и должен быть в выборке';
    ELSE
        RAISE NOTICE '[FAILED] №4: у склада 1 ожидалось 95%%, получено %', v_pct;
    END IF;
END $$;

DO $$
DECLARE v_pct NUMERIC;
BEGIN
    SELECT ROUND(SUM(o.cargo_volume_m3) / w.max_capacity_m3 * 100.0, 2) INTO v_pct
    FROM warehouses w
    JOIN warehouse_operations wo ON wo.warehouse_id = w.warehouse_id AND wo.status = 'на складе'
    JOIN orders o ON o.order_id = wo.order_id
    WHERE w.warehouse_id = 2
    GROUP BY w.warehouse_id, w.max_capacity_m3;
    IF v_pct = 50.00 THEN
        RAISE NOTICE '[PASSED] №4: склад 2 заполнен на 50%% и не должен быть в выборке';
    ELSE
        RAISE NOTICE '[FAILED] №4: у склада 2 ожидалось 50%%, получено %', v_pct;
    END IF;
END $$;

DO $$
DECLARE v_count INTEGER;
BEGIN
    SELECT COUNT(*) INTO v_count FROM (
        SELECT w.warehouse_id
        FROM warehouses w
        JOIN warehouse_operations wo ON wo.warehouse_id = w.warehouse_id AND wo.status = 'на складе'
        JOIN orders o ON o.order_id = wo.order_id
        GROUP BY w.warehouse_id, w.max_capacity_m3
        HAVING SUM(o.cargo_volume_m3) / w.max_capacity_m3 * 100.0 > 90.0
    ) filled;
    IF v_count >= 1 THEN
        RAISE NOTICE '[PASSED] №4: выборка непустая, складов больше 90%%: %', v_count;
    ELSE
        RAISE NOTICE '[FAILED] №4: выборка пустая, хотя склад 1 заполнен на 95%%';
    END IF;
END $$;

\echo ''
\echo '========================================'
\echo '  QUERIES 2 AND 4 TEST SUITE COMPLETE'
\echo '========================================'
\echo ''