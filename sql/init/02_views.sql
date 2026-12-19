DROP VIEW IF EXISTS v_route_efficiency CASCADE;
CREATE VIEW v_route_efficiency AS
SELECT 
    r.route_id,
    r.name AS route_name,
    r.origin_point,
    r.destination_point,
    r.distance_km,
    r.planned_duration_min AS planned_duration_min,
    r.base_cost AS base_cost,
    ROUND(
        AVG(
            EXTRACT(EPOCH FROM (
                t.actual_end_time - t.start_time
            )) / 60.0
        ) FILTER (WHERE t.actual_end_time IS NOT NULL AND t.trip_status = 'завершен'),
    2) AS avg_actual_duration_min,
    COUNT(t.trip_id) FILTER (WHERE t.trip_status = 'завершен') AS completed_trips_count,
    ROUND(
        AVG(t.fuel_consumed_liters) FILTER (WHERE t.fuel_consumed_liters IS NOT NULL AND t.trip_status = 'завершен'),
    2) AS avg_fuel_consumed_liters,
    ROUND(AVG(r.base_cost) FILTER (WHERE t.trip_status = 'завершен'), 2) AS avg_trip_cost,
    ROUND(
        AVG(
            CASE 
                WHEN t.trip_status = 'завершен' AND t.actual_end_time IS NOT NULL THEN
                    EXTRACT(EPOCH FROM (t.actual_end_time - t.start_time)) / 60.0
                    / NULLIF(r.planned_duration_min, 0)
                ELSE NULL
            END
        ), 4
    ) AS delay_factor
FROM routes r
LEFT JOIN trips t ON t.route_id = r.route_id
GROUP BY 
    r.route_id, r.name, r.origin_point, r.destination_point,
    r.distance_km, r.planned_duration_min, r.base_cost;

COMMENT ON VIEW v_route_efficiency IS 
    'Эффективность маршрутов: среднее время доставки, расход топлива, стоимость для каждого маршрута';

DROP VIEW IF EXISTS v_driver_workload CASCADE;
CREATE VIEW v_driver_workload AS
SELECT 
    d.driver_id,
    d.full_name AS driver_name,
    d.rating,
    d.experience_years,
    d.max_weekly_hours,
    d.current_weekly_hours,
    COUNT(t.trip_id) FILTER (
        WHERE t.trip_status = 'завершен' 
        AND t.start_time >= CURRENT_TIMESTAMP - INTERVAL '30 days'
        AND t.start_time <= CURRENT_TIMESTAMP
    ) AS trips_last_month,
    ROUND(
        SUM(r.distance_km) FILTER (
            WHERE t.trip_status = 'завершен'
            AND t.start_time >= CURRENT_TIMESTAMP - INTERVAL '30 days'
            AND t.start_time <= CURRENT_TIMESTAMP
        ), 2
    ) AS total_distance_km_last_month,
    ROUND(
        SUM(
            EXTRACT(EPOCH FROM (t.actual_end_time - t.start_time)) / 3600.0
        ) FILTER (
            WHERE t.trip_status = 'завершен'
            AND t.start_time >= CURRENT_TIMESTAMP - INTERVAL '30 days'
            AND t.start_time <= CURRENT_TIMESTAMP
        ), 2
    ) AS total_hours_last_month,
    COUNT(t.trip_id) FILTER (
        WHERE t.trip_status IN ('завершен', 'в пути')
        AND t.start_time >= DATE_TRUNC('month', CURRENT_TIMESTAMP)
    ) AS trips_current_month,
    ROUND(
        SUM(r.distance_km) FILTER (
            WHERE t.trip_status IN ('завершен', 'в пути')
            AND t.start_time >= DATE_TRUNC('month', CURRENT_TIMESTAMP)
        ), 2
    ) AS distance_current_month_km,
    COUNT(t.trip_id) AS total_trips_all_time
FROM drivers d
LEFT JOIN trips t ON t.driver_id = d.driver_id
LEFT JOIN routes r ON r.route_id = t.route_id
GROUP BY 
    d.driver_id, d.full_name, d.rating, d.experience_years,
    d.max_weekly_hours, d.current_weekly_hours;

COMMENT ON VIEW v_driver_workload IS 
    'Загруженность водителей: количество рейсов и общее расстояние для каждого водителя за последний месяц';

DROP VIEW IF EXISTS v_optimal_order_truck_assignment CASCADE;
CREATE VIEW v_optimal_order_truck_assignment AS
-- Распределение заказов по свободным грузовикам: ОДИН грузовик - НЕ БОЛЕЕ ОДНОГО заказа.
-- Алгоритм: жадный последовательный (рекурсивный CTE).
--   1) заказы упорядочиваются: срочные первыми, затем по дедлайну доставки;
--   2) каждый заказ по очереди получает самый экономичный по топливу из ещё
--      не занятых грузовиков, подходящих по грузоподъёмности и объёму кузова;
--   3) занятые грузовики переносятся в массив used и исключаются на следующих шагах.
-- Расход топлива считается по расстоянию подобранного маршрута и размеру грузовика
-- (fn_estimate_fuel), время в пути - по плановой длительности маршрута с учётом
-- коэффициента пробок на текущий час (fn_traffic_factor).
-- Это эвристика: она гарантирует допустимость (нет повторов, вес/объём соблюдены),
-- но не глобальный минимум - для него нужен венгерский алгоритм (задача о назначениях).
WITH RECURSIVE
pending_orders AS (
    SELECT
        ROW_NUMBER() OVER (
            ORDER BY CASE WHEN o.is_urgent THEN 0 ELSE 1 END,
                     o.required_delivery_time,
                     o.order_id
        ) AS rn,
        o.order_id,
        o.cargo_weight_kg,
        o.cargo_volume_m3,
        o.is_urgent,
        o.required_delivery_time,
        COALESCE(fn_match_route(o.pickup_address, o.delivery_address),
                 (SELECT r2.route_id FROM routes r2 ORDER BY r2.distance_km, r2.route_id LIMIT 1)
        ) AS route_id
    FROM orders o
    WHERE o.status = 'создан'
),
order_routes AS (
    SELECT
        po.rn, po.order_id, po.cargo_weight_kg, po.cargo_volume_m3,
        po.is_urgent, po.required_delivery_time,
        r.route_id, r.distance_km,
        CEIL(r.planned_duration_min * fn_traffic_factor(LOCALTIMESTAMP))::INT AS est_duration_min
    FROM pending_orders po
    LEFT JOIN routes r ON r.route_id = po.route_id
),
candidates AS (
    SELECT
        orr.rn,
        t.truck_id,
        fn_estimate_fuel(COALESCE(orr.distance_km, 0), t.payload_capacity_kg, orr.cargo_weight_kg) AS est_fuel_liters
    FROM order_routes orr
    JOIN trucks t
      ON t.status = 'свободен'
     AND t.payload_capacity_kg >= orr.cargo_weight_kg
     AND t.cargo_volume_m3    >= orr.cargo_volume_m3
    WHERE EXISTS (SELECT 1 FROM driver_licenses dl WHERE dl.category_code = t.required_license_cat)
),
plan AS (
    SELECT 0 AS rn, NULL::INT AS order_id, NULL::INT AS truck_id,
           NULL::NUMERIC AS est_fuel_liters, ARRAY[]::INT[] AS used
    UNION ALL
    SELECT
        p.rn + 1,
        orr.order_id,
        b.truck_id,
        b.est_fuel_liters,
        CASE WHEN b.truck_id IS NULL THEN p.used ELSE p.used || b.truck_id END
    FROM plan p
    JOIN order_routes orr ON orr.rn = p.rn + 1
    LEFT JOIN LATERAL (
        SELECT c.truck_id, c.est_fuel_liters
        FROM candidates c
        WHERE c.rn = orr.rn
          AND NOT (c.truck_id = ANY (p.used))
        ORDER BY c.est_fuel_liters, c.truck_id
        LIMIT 1
    ) b ON TRUE
)
SELECT
    pl.order_id,
    o.pickup_address,
    o.delivery_address,
    o.cargo_weight_kg,
    o.cargo_volume_m3,
    o.is_urgent,
    o.required_delivery_time,
    pl.truck_id,
    t.plate_number,
    (t.payload_capacity_kg >= o.cargo_weight_kg) AS fits_by_weight,
    (t.cargo_volume_m3     >= o.cargo_volume_m3) AS fits_by_volume,
    t.status AS truck_status,
    pl.est_fuel_liters AS optimization_score,
    'Назначен (грузовик закреплён за одним заказом)'::TEXT AS assignment_status,
    orr.route_id,
    orr.distance_km AS est_distance_km,
    orr.est_duration_min,
    pl.est_fuel_liters AS est_fuel_liters,
    (CURRENT_TIMESTAMP + make_interval(mins => orr.est_duration_min)
        <= o.required_delivery_time) AS arrives_on_time
FROM plan pl
JOIN order_routes orr ON orr.order_id = pl.order_id
JOIN orders o ON o.order_id = pl.order_id
JOIN trucks t ON t.truck_id = pl.truck_id
WHERE pl.truck_id IS NOT NULL
ORDER BY pl.rn;

COMMENT ON VIEW v_optimal_order_truck_assignment IS
    'Распределение заказов по свободным грузовикам (1 грузовик = 1 заказ, жадный алгоритм: срочные первыми, минимум топлива, с учётом грузоподъёмности, объёма и маршрута)';
