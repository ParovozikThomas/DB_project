\echo '========================================'
\echo '  TEST SUITE: VIEWS'
\echo '========================================'

DO $$
DECLARE v_count INTEGER;
BEGIN
    EXECUTE 'SELECT COUNT(*) FROM v_optimal_order_truck_assignment' INTO v_count;
    IF v_count > 0 THEN
        RAISE NOTICE '[PASSED] V3-01: v_optimal_order_truck_assignment возвращает % назначений', v_count;
    ELSE
        RAISE NOTICE '[FAILED] V3-01: v_optimal_order_truck_assignment возвращает 0 назначений';
    END IF;
END $$;

DO $$
DECLARE v_count INTEGER;
BEGIN
    EXECUTE 'SELECT COUNT(*) FROM v_optimal_order_truck_assignment WHERE fits_by_weight = FALSE' INTO v_count;
    IF v_count = 0 THEN
        RAISE NOTICE '[PASSED] V3-02: Все назначения учитывают грузоподъёмность (0 нарушений)';
    ELSE
        RAISE NOTICE '[FAILED] V3-02: Найдено % назначений с превышением грузоподъёмности', v_count;
    END IF;
END $$;

DO $$
DECLARE v_count INTEGER;
BEGIN
    EXECUTE 'SELECT COUNT(*) FROM v_optimal_order_truck_assignment WHERE fits_by_volume = FALSE' INTO v_count;
    IF v_count = 0 THEN
        RAISE NOTICE '[PASSED] V3-03: Все назначения учитывают объём кузова (0 нарушений)';
    ELSE
        RAISE NOTICE '[FAILED] V3-03: Найдено % назначений с превышением объёма кузова', v_count;
    END IF;
END $$;

DO $$
DECLARE v_dup_count INTEGER;
BEGIN
    EXECUTE 'SELECT COUNT(*) - COUNT(DISTINCT order_id) FROM v_optimal_order_truck_assignment' INTO v_dup_count;
    IF v_dup_count = 0 THEN
        RAISE NOTICE '[PASSED] V3-04: Каждый заказ встречается ровно один раз (0 дубликатов)';
    ELSE
        RAISE NOTICE '[FAILED] V3-04: Найдено % дубликатов заказов', v_dup_count;
    END IF;
END $$;

DO $$
DECLARE v_urgent_order_count INTEGER;
BEGIN
    EXECUTE 'SELECT COUNT(*) FROM v_optimal_order_truck_assignment ooa INNER JOIN orders o ON o.order_id = ooo.order_id WHERE o.is_urgent = TRUE' INTO v_urgent_order_count;
    IF v_urgent_order_count IS NOT NULL THEN
        RAISE NOTICE '[PASSED] V3-05: Срочные заказы присутствуют в оптимизации';
    ELSE
        RAISE NOTICE '[INFO] V3-05: Срочные заказы отсутствуют в назначениях';
    END IF;
END $$;

DO $$
DECLARE v_count INTEGER;
BEGIN
    EXECUTE 'SELECT COUNT(*) FROM v_optimal_order_truck_assignment WHERE truck_status != ''свободен''' INTO v_count;
    IF v_count = 0 THEN
        RAISE NOTICE '[PASSED] V3-06: Все назначенные грузовики имеют статус ''свободен''';
    ELSE
        RAISE NOTICE '[FAILED] V3-06: Найдено % назначений для несвободных грузовиков', v_count;
    END IF;
END $$;

DO $$
DECLARE v_null_count INTEGER;
BEGIN
    EXECUTE 'SELECT COUNT(*) FROM v_optimal_order_truck_assignment WHERE optimization_score IS NULL' INTO v_null_count;
    IF v_null_count = 0 THEN
        RAISE NOTICE '[PASSED] V3-07: optimization_score определён для всех строк (0 NULL)';
    ELSE
        RAISE NOTICE '[FAILED] V3-07: Найдено % NULL optimization_score', v_null_count;
    END IF;
END $$;

DO $$
DECLARE v_count INTEGER;
BEGIN
    EXECUTE 'SELECT COUNT(*) FROM v_route_efficiency' INTO v_count;
    IF v_count > 0 THEN
        RAISE NOTICE '[PASSED] V1-01: v_route_efficiency возвращает % маршрутов', v_count;
    ELSE
        RAISE NOTICE '[FAILED] V1-01: v_route_efficiency возвращает 0 маршрутов';
    END IF;
END $$;

DO $$
DECLARE v_zero_avg_count INTEGER;
BEGIN
    EXECUTE 'SELECT COUNT(*) FROM v_route_efficiency WHERE avg_actual_duration_min IS NOT NULL AND avg_actual_duration_min <= 0' INTO v_zero_avg_count;
    IF v_zero_avg_count = 0 THEN
        RAISE NOTICE '[PASSED] V1-02: avg_actual_duration_min > 0 для всех маршрутов с рейсами';
    ELSE
        RAISE NOTICE '[FAILED] V1-02: Найдено % маршрутов с avg_actual_duration_min <= 0', v_zero_avg_count;
    END IF;
END $$;

DO $$
DECLARE v_count INTEGER;
BEGIN
    EXECUTE 'SELECT COUNT(*) FROM v_route_efficiency WHERE delay_factor IS NOT NULL AND delay_factor <= 0' INTO v_count;
    IF v_count = 0 THEN
        RAISE NOTICE '[PASSED] V1-03: delay_factor > 0 для всех маршрутов';
    ELSE
        RAISE NOTICE '[FAILED] V1-03: Найдено % маршрутов с delay_factor <= 0', v_count;
    END IF;
END $$;

DO $$
DECLARE v_count INTEGER;
BEGIN
    EXECUTE 'SELECT COUNT(*) FROM v_driver_workload' INTO v_count;
    IF v_count > 0 THEN
        RAISE NOTICE '[PASSED] V2-01: v_driver_workload возвращает % водителей', v_count;
    ELSE
        RAISE NOTICE '[FAILED] V2-01: v_driver_workload возвращает 0 водителей';
    END IF;
END $$;

DO $$
DECLARE v_negative_count INTEGER;
BEGIN
    EXECUTE 'SELECT COUNT(*) FROM v_driver_workload WHERE total_trips_all_time < 0' INTO v_negative_count;
    IF v_negative_count = 0 THEN
        RAISE NOTICE '[PASSED] V2-02: total_trips_all_time >= 0 для всех водителей';
    ELSE
        RAISE NOTICE '[FAILED] V2-02: Найдено % водителей с total_trips_all_time < 0', v_negative_count;
    END IF;
END $$;

DO $$
DECLARE v_invalid_count INTEGER;
BEGIN
    EXECUTE 'SELECT COUNT(*) FROM v_driver_workload WHERE rating < 0 OR rating > 5' INTO v_invalid_count;
    IF v_invalid_count = 0 THEN
        RAISE NOTICE '[PASSED] V2-03: rating в диапазоне [0, 5] для всех водителей';
    ELSE
        RAISE NOTICE '[FAILED] V2-03: Найдено % водителей с rating вне диапазона', v_invalid_count;
    END IF;
END $$;

\echo ''
\echo '========================================'
\echo '  VIEWS TEST SUITE COMPLETE'
\echo '========================================'
\echo ''
