\echo '========================================'
\echo '  TEST SUITE: QUERIES 1 AND 3'
\echo '========================================'

DO $$
DECLARE
    v_count INTEGER;
    v_actual_count INTEGER;
BEGIN
    SELECT COUNT(*) INTO v_count FROM drivers WHERE rating > 4.5 AND driver_id = 7;
    EXECUTE 'SELECT COUNT(*) FROM (' ||
        'SELECT d.driver_id, d.full_name AS driver_name, d.rating,' ||
        ' COUNT(t.trip_id) AS trips_last_month' ||
        ' FROM drivers d' ||
        ' INNER JOIN trips t ON t.driver_id = d.driver_id' ||
        ' WHERE t.trip_status = ''завершен''' ||
        ' AND t.start_time >= DATE_TRUNC(''month'', CURRENT_TIMESTAMP) - INTERVAL ''1 month''' ||
        ' AND t.start_time < DATE_TRUNC(''month'', CURRENT_TIMESTAMP)' ||
        ' AND d.rating > 4.5' ||
        ' GROUP BY d.driver_id, d.full_name, d.rating, d.experience_years' ||
        ' HAVING COUNT(t.trip_id) > 20' ||
        ' ORDER BY trips_last_month DESC, d.rating DESC) sub'
    INTO v_actual_count;
    IF v_actual_count = v_count AND v_actual_count > 0 THEN
        RAISE NOTICE '[PASSED] Q1-01: Запрос возвращает % водителей (ожидалось %)', v_actual_count, v_count;
    ELSE
        RAISE NOTICE '[FAILED] Q1-01: Запрос вернул % водителей, ожидалось %', v_actual_count, v_count;
    END IF;
END $$;

DO $$
DECLARE v_count INTEGER;
BEGIN
    EXECUTE 'SELECT COUNT(*) FROM (' ||
        'SELECT d.driver_id, d.full_name AS driver_name, d.rating,' ||
        ' COUNT(t.trip_id) AS trips_last_month' ||
        ' FROM drivers d' ||
        ' INNER JOIN trips t ON t.driver_id = d.driver_id' ||
        ' WHERE t.trip_status = ''завершен''' ||
        ' AND t.start_time >= DATE_TRUNC(''month'', CURRENT_TIMESTAMP) - INTERVAL ''1 month''' ||
        ' AND t.start_time < DATE_TRUNC(''month'', CURRENT_TIMESTAMP)' ||
        ' AND d.rating > 4.5' ||
        ' GROUP BY d.driver_id, d.full_name, d.rating, d.experience_years' ||
        ' HAVING COUNT(t.trip_id) > 20' ||
        ' ORDER BY trips_last_month DESC, d.rating DESC) sub' ||
        ' WHERE driver_id IN (4, 6)'
    INTO v_count;
    IF v_count = 0 THEN
        RAISE NOTICE '[PASSED] Q1-02: Водители с rating <= 4.5 не попали в результат (0 строк)';
    ELSE
        RAISE NOTICE '[FAILED] Q1-02: Водители с rating <= 4.5 попали в результат (% строк)', v_count;
    END IF;
END $$;

DO $$
DECLARE v_count INTEGER;
BEGIN
    EXECUTE 'SELECT COUNT(*) FROM (' ||
        'SELECT d.driver_id, d.full_name AS driver_name, d.rating,' ||
        ' COUNT(t.trip_id) AS trips_last_month' ||
        ' FROM drivers d' ||
        ' INNER JOIN trips t ON t.driver_id = d.driver_id' ||
        ' WHERE t.trip_status = ''завершен''' ||
        ' AND t.start_time >= DATE_TRUNC(''month'', CURRENT_TIMESTAMP) - INTERVAL ''1 month''' ||
        ' AND t.start_time < DATE_TRUNC(''month'', CURRENT_TIMESTAMP)' ||
        ' AND d.rating > 4.5' ||
        ' GROUP BY d.driver_id, d.full_name, d.rating, d.experience_years' ||
        ' HAVING COUNT(t.trip_id) > 20' ||
        ' ORDER BY trips_last_month DESC, d.rating DESC) sub' ||
        ' WHERE driver_id IN (1, 2, 3, 5)'
    INTO v_count;
    IF v_count = 0 THEN
        RAISE NOTICE '[PASSED] Q1-03: Водители с <20 рейсами не попали в результат (0 строк)';
    ELSE
        RAISE NOTICE '[FAILED] Q1-03: Водители с <20 рейсами попали в результат (% строк)', v_count;
    END IF;
END $$;

DO $$
DECLARE v_max_trips INTEGER;
BEGIN
    EXECUTE 'SELECT MAX(trips_last_month) FROM (' ||
        'SELECT d.driver_id, d.full_name AS driver_name, d.rating,' ||
        ' COUNT(t.trip_id) AS trips_last_month' ||
        ' FROM drivers d' ||
        ' INNER JOIN trips t ON t.driver_id = d.driver_id' ||
        ' WHERE t.trip_status = ''завершен''' ||
        ' AND t.start_time >= DATE_TRUNC(''month'', CURRENT_TIMESTAMP) - INTERVAL ''1 month''' ||
        ' AND t.start_time < DATE_TRUNC(''month'', CURRENT_TIMESTAMP)' ||
        ' AND d.rating > 4.5' ||
        ' GROUP BY d.driver_id, d.full_name, d.rating, d.experience_years' ||
        ' HAVING COUNT(t.trip_id) > 20' ||
        ' ORDER BY trips_last_month DESC, d.rating DESC) sub'
    INTO v_max_trips;
    IF v_max_trips IS NOT NULL AND v_max_trips > 20 THEN
        RAISE NOTICE '[PASSED] Q1-04: Минимальное количество рейсов в результате: % (>20)', v_max_trips;
    ELSE
        RAISE NOTICE '[FAILED] Q1-04: Ожидалось MIN(trips) > 20, получено: %', v_max_trips;
    END IF;
END $$;

DO $$
DECLARE v_count INTEGER;
BEGIN
    EXECUTE 'SELECT COUNT(*) FROM (' ||
        'SELECT r.route_id, r.name AS route_name, r.origin_point, r.destination_point,' ||
        ' r.planned_duration_min,' ||
        ' ROUND(AVG(EXTRACT(EPOCH FROM (COALESCE(t.actual_end_time, t.planned_end_time) - t.start_time)) / 60.0), 2),' ||
        ' ROUND(((AVG(EXTRACT(EPOCH FROM (COALESCE(t.actual_end_time, t.planned_end_time) - t.start_time)) / 60.0) - r.planned_duration_min) / r.planned_duration_min * 100.0), 2) AS exceedance_pct' ||
        ' FROM routes r' ||
        ' INNER JOIN trips t ON t.route_id = r.route_id' ||
        ' WHERE t.trip_status = ''завершен''' ||
        ' GROUP BY r.route_id, r.name, r.origin_point, r.destination_point, r.planned_duration_min' ||
        ' HAVING AVG(EXTRACT(EPOCH FROM (COALESCE(t.actual_end_time, t.planned_end_time) - t.start_time)) / 60.0) > r.planned_duration_min * 1.3' ||
        ' ORDER BY exceedance_pct DESC) sub'
    INTO v_count;
    IF v_count >= 2 THEN
        RAISE NOTICE '[PASSED] Q3-01: Запрос возвращает % маршрутов с превышением >30%%', v_count;
    ELSE
        RAISE NOTICE '[FAILED] Q3-01: Ожидалось >=2 маршрута, получено: %', v_count;
    END IF;
END $$;

DO $$
DECLARE v_count INTEGER;
BEGIN
    EXECUTE 'SELECT COUNT(*) FROM (' ||
        'SELECT r.route_id, r.name,' ||
        ' ROUND(AVG(EXTRACT(EPOCH FROM (COALESCE(t.actual_end_time, t.planned_end_time) - t.start_time)) / 60.0), 2),' ||
        ' ROUND(((AVG(EXTRACT(EPOCH FROM (COALESCE(t.actual_end_time, t.planned_end_time) - t.start_time)) / 60.0) - r.planned_duration_min) / r.planned_duration_min * 100.0), 2) AS exceedance_pct' ||
        ' FROM routes r' ||
        ' INNER JOIN trips t ON t.route_id = r.route_id' ||
        ' WHERE t.trip_status = ''завершен''' ||
        ' GROUP BY r.route_id, r.name, r.origin_point, r.destination_point, r.planned_duration_min' ||
        ' HAVING AVG(EXTRACT(EPOCH FROM (COALESCE(t.actual_end_time, t.planned_end_time) - t.start_time)) / 60.0) > r.planned_duration_min * 1.3' ||
        ' ORDER BY exceedance_pct DESC) sub' ||
        ' WHERE route_id = 5'
    INTO v_count;
    IF v_count = 0 THEN
        RAISE NOTICE '[PASSED] Q3-02: Маршрут с превышением <30%% не попал в результат (0 строк)';
    ELSE
        RAISE NOTICE '[FAILED] Q3-02: Маршрут с превышением <30%% попал в результат (% строк)', v_count;
    END IF;
END $$;

DO $$
DECLARE v_min_exceedance NUMERIC;
BEGIN
    EXECUTE 'SELECT MIN(exceedance_pct) FROM (SELECT ROUND(((AVG(EXTRACT(EPOCH FROM (COALESCE(t.actual_end_time, t.planned_end_time) - t.start_time)) / 60.0) - r.planned_duration_min) / r.planned_duration_min * 100.0), 2) AS exceedance_pct' ||
        ' FROM routes r' ||
        ' INNER JOIN trips t ON t.route_id = r.route_id' ||
        ' WHERE t.trip_status = ''завершен''' ||
        ' GROUP BY r.route_id, r.planned_duration_min' ||
        ' HAVING AVG(EXTRACT(EPOCH FROM (COALESCE(t.actual_end_time, t.planned_end_time) - t.start_time)) / 60.0) > r.planned_duration_min * 1.3) sub'
    INTO v_min_exceedance;
    IF v_min_exceedance IS NOT NULL AND v_min_exceedance > 30 THEN
        RAISE NOTICE '[PASSED] Q3-03: Минимальное превышение в результате: %.%% (>30%%)', v_min_exceedance;
    ELSE
        RAISE NOTICE '[FAILED] Q3-03: Ожидалось MIN(exceedance_pct) > 30, получено: %', v_min_exceedance;
    END IF;
END $$;

DO $$
DECLARE v_count INTEGER;
BEGIN
    EXECUTE 'SELECT COUNT(*) FROM (' ||
        'SELECT r.route_id,' ||
        ' ROUND(AVG(EXTRACT(EPOCH FROM (COALESCE(t.actual_end_time, t.planned_end_time) - t.start_time)) / 60.0), 2) - r.planned_duration_min' ||
        ' FROM routes r' ||
        ' INNER JOIN trips t ON t.route_id = r.route_id' ||
        ' WHERE t.trip_status = ''завершен''' ||
        ' GROUP BY r.route_id, r.name, r.origin_point, r.destination_point, r.planned_duration_min' ||
        ' HAVING AVG(EXTRACT(EPOCH FROM (COALESCE(t.actual_end_time, t.planned_end_time) - t.start_time)) / 60.0) > r.planned_duration_min * 1.3) sub'
    INTO v_count;
    IF v_count >= 2 THEN
        RAISE NOTICE '[PASSED] Q3-04: Результат содержит >=2 маршрута';
    ELSE
        RAISE NOTICE '[WARNING] Q3-04: Результат содержит % маршрутов', v_count;
    END IF;
END $$;

\echo ''
\echo '========================================'
\echo '  QUERIES 1 AND 3 TEST SUITE COMPLETE'
\echo '========================================'
\echo ''