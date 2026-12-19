DROP PROCEDURE IF EXISTS sp_check_trip_assignment(INT, INT, INT, INT);

CREATE OR REPLACE PROCEDURE sp_check_trip_assignment(
    IN p_driver_id INT,
    IN p_truck_id INT,
    IN p_order_id INT,
    IN p_route_id INT,
    OUT o_can_assign BOOLEAN,
    OUT o_result TEXT
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_driver drivers%ROWTYPE;
    v_truck trucks%ROWTYPE;
    v_order orders%ROWTYPE;
    v_route routes%ROWTYPE;
    v_planned_hours NUMERIC := 0;
BEGIN

    SELECT * INTO v_driver FROM drivers d WHERE d.driver_id = p_driver_id;
    IF NOT FOUND THEN
        o_can_assign := FALSE;
        o_result := 'НЕЛЬЗЯ НАЗНАЧИТЬ: водитель не найден (driver_id='
                    || COALESCE(p_driver_id::text, 'NULL') || ')';
        RAISE NOTICE '%', o_result;
        RETURN;
    END IF;

    SELECT * INTO v_truck FROM trucks t WHERE t.truck_id = p_truck_id;
    IF NOT FOUND THEN
        o_can_assign := FALSE;
        o_result := 'НЕЛЬЗЯ НАЗНАЧИТЬ: грузовик не найден (truck_id='
                    || COALESCE(p_truck_id::text, 'NULL') || ')';
        RAISE NOTICE '%', o_result;
        RETURN;
    END IF;

    SELECT * INTO v_order FROM orders o WHERE o.order_id = p_order_id;
    IF NOT FOUND THEN
        o_can_assign := FALSE;
        o_result := 'НЕЛЬЗЯ НАЗНАЧИТЬ: заказ не найден (order_id='
                    || COALESCE(p_order_id::text, 'NULL') || ')';
        RAISE NOTICE '%', o_result;
        RETURN;
    END IF;

    IF p_route_id IS NOT NULL THEN
        SELECT * INTO v_route FROM routes r WHERE r.route_id = p_route_id;
        IF NOT FOUND THEN
            o_can_assign := FALSE;
            o_result := 'НЕЛЬЗЯ НАЗНАЧИТЬ: маршрут не найден (route_id='
                        || COALESCE(p_route_id::text, 'NULL') || ')';
            RAISE NOTICE '%', o_result;
            RETURN;
        END IF;
        v_planned_hours := ROUND(v_route.planned_duration_min / 60.0, 2);
    END IF;


    IF v_truck.status <> 'свободен' THEN
        o_can_assign := FALSE;
        o_result := 'НЕЛЬЗЯ НАЗНАЧИТЬ: грузовик не свободен (номер '
                    || v_truck.plate_number || ', статус: ' || v_truck.status || ')';
        RAISE NOTICE '%', o_result;
        RETURN;
    END IF;


    IF v_order.cargo_weight_kg > v_truck.payload_capacity_kg THEN
        o_can_assign := FALSE;
        o_result := 'НЕЛЬЗЯ НАЗНАЧИТЬ: груз превышает грузоподъёмность (груз '
                    || v_order.cargo_weight_kg || ' кг > грузовик '
                    || v_truck.payload_capacity_kg || ' кг)';
        RAISE NOTICE '%', o_result;
        RETURN;
    END IF;

    IF v_order.cargo_volume_m3 > v_truck.cargo_volume_m3 THEN
        o_can_assign := FALSE;
        o_result := 'НЕЛЬЗЯ НАЗНАЧИТЬ: груз превышает объём кузова (груз '
                    || v_order.cargo_volume_m3 || ' м3 > грузовик '
                    || v_truck.cargo_volume_m3 || ' м3)';
        RAISE NOTICE '%', o_result;
        RETURN;
    END IF;


    IF NOT EXISTS (
        SELECT 1
        FROM driver_licenses dl
        WHERE dl.driver_id = v_driver.driver_id
          AND dl.category_code = v_truck.required_license_cat
    ) THEN
        o_can_assign := FALSE;
        o_result := 'НЕЛЬЗЯ НАЗНАЧИТЬ: у водителя нет необходимой категории прав (требуется '
                    || v_truck.required_license_cat || ', водитель '
                    || v_driver.full_name || ')';
        RAISE NOTICE '%', o_result;
        RETURN;
    END IF;


    IF v_driver.current_weekly_hours + v_planned_hours
           > v_driver.max_weekly_hours THEN
        o_can_assign := FALSE;
        o_result := 'НЕЛЬЗЯ НАЗНАЧИТЬ: превышен лимит рабочих часов водителя (занято '
                    || v_driver.current_weekly_hours || ' ч + рейс '
                    || v_planned_hours || ' ч > максимум '
                    || v_driver.max_weekly_hours || ' ч в неделю)';
        RAISE NOTICE '%', o_result;
        RETURN;
    END IF;


    o_can_assign := TRUE;
    o_result := 'можно назначить: водитель ' || v_driver.full_name
                || ' (категория ' || v_truck.required_license_cat || '), грузовик '
                || v_truck.plate_number || ', заказ №' || v_order.order_id
                || ' (груз ' || v_order.cargo_weight_kg || ' кг / '
                || v_order.cargo_volume_m3 || ' м3)'
                || CASE WHEN p_route_id IS NOT NULL
                        THEN ', маршрут «' || v_route.name || '» (' || v_planned_hours || ' ч)'
                        ELSE '' END
                || ', занятость водителя: ' || v_driver.current_weekly_hours
                || ' ч из ' || v_driver.max_weekly_hours || ' ч в неделю';
    RAISE NOTICE '%', o_result;
END;
$$;

COMMENT ON PROCEDURE sp_check_trip_assignment(INT, INT, INT, INT) IS
    'Проверка перед назначением рейса';

-----------------------------------------------
-----------------------------------------------

DROP PROCEDURE IF EXISTS sp_auto_plan_routes();

CREATE OR REPLACE PROCEDURE sp_auto_plan_routes(
    OUT assigned_count INTEGER,
    OUT failed_count INTEGER,
    OUT results JSONB
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_order_rec RECORD;
    v_cand RECORD;
    v_route_rec RECORD;
    v_new_trip_id INTEGER;
    v_assigned INTEGER := 0;
    v_failed INTEGER := 0;
    v_results_arr JSONB := '[]'::jsonb;
    v_trip_start_time TIMESTAMP;
    v_trip_planned_end TIMESTAMP;
    v_route_duration_min INTEGER;
    v_trip_hours NUMERIC;
    v_traffic_factor NUMERIC;
    v_cost NUMERIC;
    v_reason TEXT;
BEGIN
    v_trip_start_time := CURRENT_TIMESTAMP;
    -- Коэффициент пробок один на весь пакет (все рейсы стартуют «сейчас»).
    -- Ночью (22:00-05:59) он 0.8, в часы пик 1.3.
    v_traffic_factor := fn_traffic_factor(v_trip_start_time);

    -- Срочные заказы первыми, внутри группы - по дедлайну
    FOR v_order_rec IN
        SELECT
            o.order_id, o.pickup_address, o.delivery_address,
            o.cargo_weight_kg, o.cargo_volume_m3, o.required_delivery_time,
            o.is_urgent, t.weight_coeff, t.urgency_coeff
        FROM orders o
        INNER JOIN tariffs t ON t.tariff_id = o.tariff_id
        WHERE o.status = 'создан'
        ORDER BY CASE WHEN o.is_urgent THEN 0 ELSE 1 END,
                 o.required_delivery_time,
                 o.order_id
    LOOP
        -- 1. Маршрут под заказ (если точного нет - самый короткий из имеющихся)
        SELECT rt.route_id, rt.name, rt.distance_km, rt.planned_duration_min, rt.base_cost
        INTO v_route_rec
        FROM routes rt
        WHERE rt.route_id = COALESCE(
            fn_match_route(v_order_rec.pickup_address, v_order_rec.delivery_address),
            (SELECT r2.route_id FROM routes r2 ORDER BY r2.distance_km, r2.route_id LIMIT 1));

        IF NOT FOUND THEN
            v_failed := v_failed + 1;
            v_results_arr := v_results_arr || jsonb_build_object(
                'action', 'failed',
                'order_id', v_order_rec.order_id,
                'pickup', v_order_rec.pickup_address,
                'delivery', v_order_rec.delivery_address,
                'is_urgent', v_order_rec.is_urgent,
                'reason', 'Маршрут не найден',
                'assignment_id', 'ORDER-' || v_order_rec.order_id);
            CONTINUE;
        END IF;

        -- 2. Длительность рейса с учётом пробок -> часы, которые рейс «съест» у водителя
        v_route_duration_min := CEIL(v_route_rec.planned_duration_min * v_traffic_factor)::INTEGER;
        v_trip_hours := ROUND(v_route_duration_min / 60.0, 2);
        v_trip_planned_end := v_trip_start_time + make_interval(mins => v_route_duration_min);

        -- 3. Грузовик + водитель одним запросом.
        --    Грузовик: свободен, вмещает вес и объём; берём наименее «избыточный».
        --    Водитель: нужная категория прав, лимит недельных часов не превышается
        --    (текущие часы + длительность рейса <= максимум), нет незавершённого рейса;
        --    из подходящих - с лучшим рейтингом, при равенстве - менее загруженный.
        SELECT tr.truck_id, tr.plate_number, tr.brand, tr.required_license_cat,
               d.driver_id, d.full_name AS driver_name, d.rating AS driver_rating
        INTO v_cand
        FROM trucks tr
        CROSS JOIN LATERAL (
            SELECT dr.driver_id, dr.full_name, dr.rating
            FROM drivers dr
            JOIN driver_licenses dl
              ON dl.driver_id = dr.driver_id
             AND dl.category_code = tr.required_license_cat
            WHERE dr.current_weekly_hours + v_trip_hours <= dr.max_weekly_hours
              AND NOT EXISTS (
                  SELECT 1 FROM trips tp
                  WHERE tp.driver_id = dr.driver_id
                    AND tp.trip_status IN ('запланирован', 'в пути'))
            ORDER BY dr.rating DESC, dr.current_weekly_hours ASC, dr.driver_id
            LIMIT 1
        ) d
        WHERE tr.status = 'свободен'
          AND tr.payload_capacity_kg >= v_order_rec.cargo_weight_kg
          AND tr.cargo_volume_m3    >= v_order_rec.cargo_volume_m3
        ORDER BY (tr.payload_capacity_kg - v_order_rec.cargo_weight_kg) / NULLIF(tr.payload_capacity_kg, 0),
                 (tr.cargo_volume_m3 - v_order_rec.cargo_volume_m3) / NULLIF(tr.cargo_volume_m3, 0),
                 tr.truck_id
        LIMIT 1;

        IF NOT FOUND THEN
            -- Уточняем причину отказа
            IF EXISTS (SELECT 1 FROM trucks tr
                       WHERE tr.status = 'свободен'
                         AND tr.payload_capacity_kg >= v_order_rec.cargo_weight_kg
                         AND tr.cargo_volume_m3    >= v_order_rec.cargo_volume_m3) THEN
                v_reason := 'Есть подходящий грузовик, но нет водителя с нужной категорией прав, '
                            || 'свободного часами (рейс ' || v_trip_hours || ' ч) и без активного рейса';
            ELSE
                v_reason := 'Нет свободного грузовика с достаточной грузоподъёмностью и объёмом кузова';
            END IF;

            v_failed := v_failed + 1;
            v_results_arr := v_results_arr || jsonb_build_object(
                'action', 'failed',
                'order_id', v_order_rec.order_id,
                'pickup', v_order_rec.pickup_address,
                'delivery', v_order_rec.delivery_address,
                'weight_kg', v_order_rec.cargo_weight_kg,
                'volume_m3', v_order_rec.cargo_volume_m3,
                'is_urgent', v_order_rec.is_urgent,
                'reason', v_reason,
                'assignment_id', 'ORDER-' || v_order_rec.order_id);
            CONTINUE;
        END IF;

        -- 4. Фиксируем назначение
        INSERT INTO trips (route_id, truck_id, driver_id, start_time, planned_end_time, trip_status)
        VALUES (v_route_rec.route_id, v_cand.truck_id, v_cand.driver_id,
                v_trip_start_time, v_trip_planned_end, 'запланирован')
        RETURNING trip_id INTO v_new_trip_id;

        INSERT INTO trip_orders (trip_id, order_id, loaded_at)
        VALUES (v_new_trip_id, v_order_rec.order_id, v_trip_start_time);

        UPDATE orders SET status = 'распределен' WHERE order_id = v_order_rec.order_id;
        UPDATE trucks SET status = 'в рейсе'     WHERE truck_id = v_cand.truck_id;
        -- Часы рейса сразу ложатся на водителя: следующие заказы пакета это учтут
        UPDATE drivers SET current_weekly_hours = current_weekly_hours + CEIL(v_trip_hours)::INT
        WHERE driver_id = v_cand.driver_id;

        v_cost := v_route_rec.base_cost
                  * v_order_rec.weight_coeff
                  * v_order_rec.urgency_coeff
                  * v_traffic_factor;

        v_results_arr := v_results_arr || jsonb_build_object(
            'action', 'assigned',
            'assignment_id', 'ASSIGN-' || v_new_trip_id || '-ORD' || v_order_rec.order_id,
            'trip_id', v_new_trip_id,
            'order_id', v_order_rec.order_id,
            'truck_id', v_cand.truck_id,
            'truck_plate', v_cand.plate_number,
            'truck_brand', v_cand.brand,
            'driver_id', v_cand.driver_id,
            'driver_name', v_cand.driver_name,
            'driver_rating', v_cand.driver_rating,
            'route_id', v_route_rec.route_id,
            'route_name', v_route_rec.name,
            'distance_km', v_route_rec.distance_km,
            'planned_duration_min', v_route_duration_min,
            'traffic_factor', v_traffic_factor,
            'start_time', v_trip_start_time,
            'planned_end_time', v_trip_planned_end,
            'estimated_cost', ROUND(v_cost, 2),
            'is_urgent', v_order_rec.is_urgent,
            'pickup', v_order_rec.pickup_address,
            'delivery', v_order_rec.delivery_address);
        v_assigned := v_assigned + 1;
    END LOOP;

    assigned_count := v_assigned;
    failed_count := v_failed;
    results := v_results_arr;
END;
$$;

COMMENT ON PROCEDURE sp_auto_plan_routes IS
    'Автоматическое планирование маршрутов: срочные заказы первыми, учёт пробок (час пик 1.3, ночь 0.8), подбор грузовика по грузоподъёмности/объёму и водителя по категории прав и лимиту недельных часов (лучший рейтинг). Возвращает назначения и отказы в JSONB.';
