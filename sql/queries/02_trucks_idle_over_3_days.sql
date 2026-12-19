SELECT
    t.plate_number AS truck_number,
    MAX(tr.start_time)::date AS last_trip_date,
    t.status AS truck_status
FROM trucks t
LEFT JOIN trips tr
       ON tr.truck_id = t.truck_id
      AND tr.trip_status <> 'отменен'
GROUP BY
    t.truck_id,
    t.plate_number,
    t.status
HAVING MAX(tr.start_time) IS NULL
    OR MAX(tr.start_time) < CURRENT_TIMESTAMP - INTERVAL '3 days'
ORDER BY
    last_trip_date NULLS FIRST,
    t.plate_number;
