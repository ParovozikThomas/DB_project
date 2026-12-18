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
        AND t.start_time >= DATE_TRUNC('month', CURRENT_TIMESTAMP) - INTERVAL '1 month'
        AND t.start_time < DATE_TRUNC('month', CURRENT_TIMESTAMP)
    ) AS trips_last_month,
    ROUND(
        SUM(r.distance_km) FILTER (
            WHERE t.trip_status = 'завершен'
            AND t.start_time >= DATE_TRUNC('month', CURRENT_TIMESTAMP) - INTERVAL '1 month'
            AND t.start_time < DATE_TRUNC('month', CURRENT_TIMESTAMP)
        ), 2
    ) AS total_distance_km_last_month,
    ROUND(
        SUM(
            EXTRACT(EPOCH FROM (t.actual_end_time - t.start_time)) / 3600.0
        ) FILTER (
            WHERE t.trip_status = 'завершен'
            AND t.start_time >= DATE_TRUNC('month', CURRENT_TIMESTAMP) - INTERVAL '1 month'
            AND t.start_time < DATE_TRUNC('month', CURRENT_TIMESTAMP)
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
WITH 
available_trucks AS (
    SELECT 
        truck_id,
        plate_number,
        brand,
        payload_capacity_kg,
        cargo_volume_m3,
        required_license_cat
    FROM trucks
    WHERE status = 'свободен'
),
pending_orders AS (
    SELECT 
        order_id,
        pickup_address,
        delivery_address,
        cargo_weight_kg,
        cargo_volume_m3,
        required_delivery_time,
        is_urgent,
        CASE WHEN is_urgent THEN 1 ELSE 2 END AS urgency_priority
    FROM orders
    WHERE status = 'создан'
),
compatibility AS (
    SELECT 
        po.order_id,
        at.truck_id,
        at.plate_number,
        at.payload_capacity_kg,
        at.cargo_volume_m3,
        CASE WHEN at.payload_capacity_kg >= po.cargo_weight_kg THEN TRUE ELSE FALSE END AS fits_by_weight,
        CASE WHEN at.cargo_volume_m3 >= po.cargo_volume_m3 THEN TRUE ELSE FALSE END AS fits_by_volume,
        CASE WHEN at.required_license_cat = po.required_license_cat THEN TRUE ELSE FALSE END AS fits_by_license,
        (at.payload_capacity_kg - po.cargo_weight_kg) / NULLIF(at.payload_capacity_kg, 0) * 0.4 +
        (at.cargo_volume_m3 - po.cargo_volume_m3) / NULLIF(at.cargo_volume_m3, 0) * 0.3 +
        CASE WHEN po.is_urgent THEN 0.3 ELSE 0.7 END AS fit_score
    FROM pending_orders po
    CROSS JOIN available_trucks at
    WHERE at.required_license_cat IS NOT NULL
),
best_assignments AS (
    SELECT 
        c.order_id,
        c.truck_id,
        c.plate_number,
        c.cargo_weight_kg,
        c.cargo_volume_m3,
        c.fits_by_weight,
        c.fits_by_volume,
        'свободен' AS truck_status,
        c.fit_score,
        ROW_NUMBER() OVER (
            PARTITION BY c.order_id 
            ORDER BY c.fit_score ASC
        ) AS rn
    FROM compatibility c
    WHERE c.fits_by_weight = TRUE
      AND c.fits_by_volume = TRUE
)
SELECT 
    ba.order_id,
    o.pickup_address,
    o.delivery_address,
    o.cargo_weight_kg,
    o.cargo_volume_m3,
    o.is_urgent,
    o.required_delivery_time,
    ba.truck_id,
    ba.plate_number,
    ba.fits_by_weight,
    ba.fits_by_volume,
    ba.truck_status,
    ROUND(ba.fit_score::numeric, 4) AS optimization_score,
    CASE 
        WHEN ba.fits_by_weight = FALSE THEN 'Груз превышает грузоподъёмность'
        WHEN ba.fits_by_volume = FALSE THEN 'Груз превышает объём кузова'
        ELSE 'Оптимальное назначение'
    END AS assignment_status
FROM best_assignments ba
INNER JOIN orders o ON o.order_id = ba.order_id
WHERE ba.rn = 1
ORDER BY 
    CASE WHEN o.is_urgent THEN 0 ELSE 1 END,
    ba.fit_score ASC;

COMMENT ON VIEW v_optimal_order_truck_assignment IS
    'Оптимальное распределение заказов между грузовиками: минимизация времени и топлива с учётом грузоподъёмности и маршрутов';
