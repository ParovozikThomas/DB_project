SELECT
    r.route_id,
    r.name AS route_name,
    r.origin_point,
    r.destination_point,
    r.planned_duration_min AS planned_duration_minutes,
    ROUND(AVG(
        EXTRACT(EPOCH FROM (
            COALESCE(t.actual_end_time, t.planned_end_time) - t.start_time
        )) / 60.0
    ), 2) AS avg_actual_duration_min,
    ROUND(
        (
            AVG(
                EXTRACT(EPOCH FROM (
                    COALESCE(t.actual_end_time, t.planned_end_time) - t.start_time
                )) / 60.0
            ) - r.planned_duration_min
        ) / r.planned_duration_min * 100.0,
    2) AS exceedance_pct
FROM routes r
INNER JOIN trips t ON t.route_id = r.route_id
WHERE t.trip_status = 'завершен'
GROUP BY r.route_id, r.name, r.origin_point, r.destination_point, r.planned_duration_min
HAVING AVG(
        EXTRACT(EPOCH FROM (
            COALESCE(t.actual_end_time, t.planned_end_time) - t.start_time
        )) / 60.0
    ) > r.planned_duration_min * 1.3
ORDER BY exceedance_pct DESC;
