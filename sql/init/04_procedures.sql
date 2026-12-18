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
    v_truck_rec RECORD;
    v_route_rec RECORD;
    v_new_trip_id INTEGER;
    v_assigned INTEGER := 0;
    v_failed INTEGER := 0;
    v_results_arr JSONB := '[]'::jsonb;
    v_trip_start_time TIMESTAMP;
    v_trip_planned_end TIMESTAMP;
    v_route_duration_min INTEGER;
    v_traffic_factor NUMERIC;
    v_assignment_id TEXT;
    v_cost NUMERIC;
    v_result_item JSONB;
BEGIN
    v_trip_start_time := CURRENT_TIMESTAMP;

    FOR v_order_rec IN
        SELECT 
            o.order_id,
            o.client_id,
            o.pickup_address,
            o.delivery_address,
            o.cargo_weight_kg,
            o.cargo_volume_m3,
            o.required_delivery_time,
            o.is_urgent,
            o.tariff_id,
            t.name AS tariff_name,
            t.base_rate,
            t.weight_coeff,
            t.urgency_coeff,
            CASE WHEN o.is_urgent THEN 0 ELSE 1 END AS priority,
            o.required_delivery_time
        FROM orders o
        INNER JOIN tariffs t ON t.tariff_id = o.tariff_id
        WHERE o.status = 'создан'
        ORDER BY 
            CASE WHEN o.is_urgent THEN 0 ELSE 1 END ASC,
            o.required_delivery_time ASC
    LOOP
        SELECT 
            tr.truck_id,
            tr.plate_number,
            tr.brand,
            tr.payload_capacity_kg,
            tr.cargo_volume_m3,
            tr.status
        INTO v_truck_rec
        FROM trucks tr
        WHERE tr.status = 'свободен'
          AND tr.payload_capacity_kg >= v_order_rec.cargo_weight_kg
          AND tr.cargo_volume_m3 >= v_order_rec.cargo_volume_m3
          AND EXISTS (
              SELECT 1 
              FROM driver_licenses dl
              WHERE dl.category_code = tr.required_license_cat
          )
        ORDER BY 
            (tr.payload_capacity_kg - v_order_rec.cargo_weight_kg) / NULLIF(tr.payload_capacity_kg, 0),
            (tr.cargo_volume_m3 - v_order_rec.cargo_volume_m3) / NULLIF(tr.cargo_volume_m3, 0)
        LIMIT 1;

        IF NOT FOUND THEN
            v_failed := v_failed + 1;
            v_assignment_id := 'ORDER-' || v_order_rec.order_id;
            v_result_item := jsonb_build_object(
                'action', 'failed',
                'order_id', v_order_rec.order_id,
                'pickup', v_order_rec.pickup_address,
                'delivery', v_order_rec.delivery_address,
                'weight_kg', v_order_rec.cargo_weight_kg,
                'volume_m3', v_order_rec.cargo_volume_m3,
                'is_urgent', v_order_rec.is_urgent,
                'reason', 'Нет подходящего свободного грузовика (грузоподъёмность, объём или категория прав)',
                'assignment_id', v_assignment_id
            );
            v_results_arr := v_results_arr || v_result_item;
            CONTINUE;
        END IF;

        SELECT 
            rt.route_id,
            rt.name,
            rt.distance_km,
            rt.planned_duration_min,
            rt.base_cost,
            rt.origin_point,
            rt.destination_point
        INTO v_route_rec
        FROM routes rt
        WHERE 
            (LOWER(rt.origin_point) LIKE '%' || LOWER(v_order_rec.pickup_address) || '%'
             AND LOWER(rt.destination_point) LIKE '%' || LOWER(v_order_rec.delivery_address) || '%')
            OR
            (LOWER(rt.origin_point) LIKE '%' || LOWER(v_order_rec.delivery_address) || '%'
             AND LOWER(rt.destination_point) LIKE '%' || LOWER(v_order_rec.pickup_address) || '%')
        LIMIT 1;

        IF NOT FOUND THEN
            SELECT 
                rt.route_id,
                rt.name,
                rt.distance_km,
                rt.planned_duration_min,
                rt.base_cost,
                rt.origin_point,
                rt.destination_point
            INTO v_route_rec
            FROM routes rt
            ORDER BY rt.distance_km ASC
            LIMIT 1;

            IF NOT FOUND THEN
                v_failed := v_failed + 1;
                v_assignment_id := 'ORDER-' || v_order_rec.order_id;
                v_result_item := jsonb_build_object(
                    'action', 'failed',
                    'order_id', v_order_rec.order_id,
                    'pickup', v_order_rec.pickup_address,
                    'delivery', v_order_rec.delivery_address,
                    'reason', 'Маршрут не найден',
                    'assignment_id', v_assignment_id
                );
                v_results_arr := v_results_arr || v_result_item;
                CONTINUE;
            END IF;
        END IF;

        v_route_duration_min := v_route_rec.planned_duration_min;
        v_traffic_factor := CASE
            WHEN EXTRACT(HOUR FROM v_trip_start_time) BETWEEN 8 AND 10 THEN 1.3
            WHEN EXTRACT(HOUR FROM v_trip_start_time) BETWEEN 17 AND 19 THEN 1.3
            WHEN EXTRACT(HOUR FROM v_trip_start_time) BETWEEN 22 AND 6 THEN 0.8
            ELSE 1.0
        END;

        v_route_duration_min := CEIL(v_route_duration_min * v_traffic_factor)::INTEGER;

        v_trip_planned_end := v_trip_start_time + (v_route_duration_min || ' minutes')::INTERVAL;

        INSERT INTO trips (
            route_id,
            truck_id,
            driver_id,
            start_time,
            planned_end_time,
            trip_status
        )
        VALUES (
            v_route_rec.route_id,
            v_truck_rec.truck_id,
            NULL,
            v_trip_start_time,
            v_trip_planned_end,
            'запланирован'
        )
        RETURNING trip_id INTO v_new_trip_id;

        INSERT INTO trip_orders (trip_id, order_id, loaded_at)
        VALUES (v_new_trip_id, v_order_rec.order_id, v_trip_start_time);

        UPDATE orders 
        SET status = 'распределен'
        WHERE order_id = v_order_rec.order_id;

        UPDATE trucks 
        SET status = 'в рейсе'
        WHERE truck_id = v_truck_rec.truck_id;

        v_cost := v_route_rec.base_cost 
            * v_order_rec.weight_coeff 
            * v_order_rec.urgency_coeff 
            * v_traffic_factor;

        v_assignment_id := 'ASSIGN-' || v_new_trip_id || '-ORD' || v_order_rec.order_id;
        v_result_item := jsonb_build_object(
            'action', 'assigned',
            'assignment_id', v_assignment_id,
            'trip_id', v_new_trip_id,
            'order_id', v_order_rec.order_id,
            'truck_id', v_truck_rec.truck_id,
            'truck_plate', v_truck_rec.plate_number,
            'truck_brand', v_truck_rec.brand,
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
            'delivery', v_order_rec.delivery_address
        );
        v_results_arr := v_results_arr || v_result_item;
        v_assigned := v_assigned + 1;

    END LOOP;

    assigned_count := v_assigned;
    failed_count := v_failed;
    results := v_results_arr;

END;
$$;

COMMENT ON PROCEDURE sp_auto_plan_routes IS 
    'Автоматическое планирование маршрутов: анализирует активные заказы, строит оптимальные маршруты с учётом пробок, приоритета срочных заказов и доступности грузовиков. Выводит список назначений и маршрутов.';
