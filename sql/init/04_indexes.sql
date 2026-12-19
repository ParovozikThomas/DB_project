CREATE INDEX IF NOT EXISTS idx_trips_truck_start
    ON trips (truck_id, start_time DESC);


CREATE INDEX IF NOT EXISTS idx_trips_driver_status_start
    ON trips (driver_id, start_time DESC)
    WHERE trip_status = 'завершен';


CREATE INDEX IF NOT EXISTS idx_trips_route_status_start
    ON trips (route_id, start_time DESC)
    WHERE trip_status = 'завершен';


CREATE INDEX IF NOT EXISTS idx_warehouse_ops_warehouse_status
    ON warehouse_operations (warehouse_id, status)
    INCLUDE (order_id);


CREATE INDEX IF NOT EXISTS idx_orders_status_urgent_delivery
    ON orders (status, is_urgent, required_delivery_time);


CREATE INDEX IF NOT EXISTS idx_trucks_status_capacity
    ON trucks (status, payload_capacity_kg, cargo_volume_m3);


CREATE INDEX IF NOT EXISTS idx_driver_licenses_category
    ON driver_licenses (category_code, driver_id);


CREATE INDEX IF NOT EXISTS idx_drivers_rating
    ON drivers (rating DESC);


CREATE INDEX IF NOT EXISTS idx_trip_orders_order_id
    ON trip_orders (order_id);
