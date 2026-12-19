-- Проверки ПОСЛЕ загрузки стартовых данных (06_initial_data.sql).
-- Показывают, что демо-стенд пригоден для защиты: данных достаточно, запрос 1 не пустой,
-- представление 3 не предлагает один грузовик нескольким заказам.

DO $$
DECLARE
    v_avg NUMERIC;
    v_q1 INTEGER;
    v_dup INTEGER;
    v_assigned INTEGER;
    v_night NUMERIC;
BEGIN
    SELECT AVG(cnt) INTO v_avg FROM (
        SELECT COUNT(*) AS cnt FROM license_categories UNION ALL
        SELECT COUNT(*) FROM tariffs UNION ALL
        SELECT COUNT(*) FROM clients UNION ALL
        SELECT COUNT(*) FROM warehouses UNION ALL
        SELECT COUNT(*) FROM routes UNION ALL
        SELECT COUNT(*) FROM trucks UNION ALL
        SELECT COUNT(*) FROM drivers UNION ALL
        SELECT COUNT(*) FROM driver_licenses UNION ALL
        SELECT COUNT(*) FROM orders UNION ALL
        SELECT COUNT(*) FROM cargo_insurances UNION ALL
        SELECT COUNT(*) FROM warehouse_operations UNION ALL
        SELECT COUNT(*) FROM trips UNION ALL
        SELECT COUNT(*) FROM trip_orders) t;
    RAISE NOTICE '[%] POST-1: в среднем % строк на таблицу (требуется >= 100)',
        CASE WHEN v_avg >= 100 THEN 'PASSED' ELSE 'FAILED' END, ROUND(v_avg, 1);

    -- тот же отбор, что в sql/queries/01_drivers_excellent_performance.sql
    SELECT COUNT(*) INTO v_q1 FROM (
        SELECT d.driver_id
        FROM drivers d
        JOIN trips t ON t.driver_id = d.driver_id
        WHERE t.trip_status = 'завершен'
          AND t.start_time >= CURRENT_TIMESTAMP - INTERVAL '30 days'
          AND t.start_time <= CURRENT_TIMESTAMP
          AND d.rating > 4.5
        GROUP BY d.driver_id
        HAVING COUNT(t.trip_id) > 20) q;
    RAISE NOTICE '[%] POST-2: запрос 1 на стартовых данных возвращает % водителей (нужно >= 1)',
        CASE WHEN v_q1 >= 1 THEN 'PASSED' ELSE 'FAILED' END, v_q1;

    SELECT COUNT(*) - COUNT(DISTINCT truck_id), COUNT(*) INTO v_dup, v_assigned
    FROM v_optimal_order_truck_assignment;
    RAISE NOTICE '[%] POST-3: представление 3: назначений %, дублей грузовиков %',
        CASE WHEN v_dup = 0 AND v_assigned > 0 THEN 'PASSED' ELSE 'FAILED' END, v_assigned, v_dup;

    v_night := fn_traffic_factor(TIMESTAMP '2026-01-15 23:00');
    RAISE NOTICE '[%] POST-4: ночной коэффициент пробок в 23:00 = % (ожидается 0.8)',
        CASE WHEN v_night = 0.8 THEN 'PASSED' ELSE 'FAILED' END, v_night;
END $$;
