SELECT
    w.address AS warehouse_address,
    w.max_capacity_m3,
    ROUND(SUM(o.cargo_volume_m3), 2) AS occupied_volume_m3,
    ROUND(SUM(o.cargo_volume_m3) / w.max_capacity_m3 * 100.0, 2) AS occupancy_pct
FROM warehouses w
INNER JOIN warehouse_operations wo
        ON wo.warehouse_id = w.warehouse_id
       AND wo.status = 'на складе'
INNER JOIN orders o
        ON o.order_id = wo.order_id
GROUP BY
    w.warehouse_id,
    w.address,
    w.max_capacity_m3
HAVING SUM(o.cargo_volume_m3) / w.max_capacity_m3 * 100.0 > 90.0
ORDER BY
    occupancy_pct DESC,
    w.address;
