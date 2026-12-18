SELECT
    d.driver_id,
    d.full_name AS driver_name,
    d.rating,
    d.experience_years,
    COUNT(t.trip_id) AS trips_last_month
FROM drivers d
INNER JOIN trips t ON t.driver_id = d.driver_id
WHERE t.trip_status = 'завершен'
  AND t.start_time >= DATE_TRUNC('month', CURRENT_TIMESTAMP) - INTERVAL '1 month'
  AND t.start_time < DATE_TRUNC('month', CURRENT_TIMESTAMP)
  AND d.rating > 4.5
GROUP BY
    d.driver_id,
    d.full_name,
    d.rating,
    d.experience_years
HAVING COUNT(t.trip_id) > 20
ORDER BY trips_last_month DESC, d.rating DESC;
