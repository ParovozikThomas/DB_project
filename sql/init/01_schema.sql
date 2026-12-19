DROP TABLE IF EXISTS cargo_insurances CASCADE;
DROP TABLE IF EXISTS trip_orders CASCADE;
DROP TABLE IF EXISTS trips CASCADE;
DROP TABLE IF EXISTS warehouse_operations CASCADE;
DROP TABLE IF EXISTS orders CASCADE;
DROP TABLE IF EXISTS routes CASCADE;
DROP TABLE IF EXISTS tariffs CASCADE;
DROP TABLE IF EXISTS warehouses CASCADE;
DROP TABLE IF EXISTS driver_licenses CASCADE;
DROP TABLE IF EXISTS drivers CASCADE;
DROP TABLE IF EXISTS trucks CASCADE;
DROP TABLE IF EXISTS license_categories CASCADE;
DROP TABLE IF EXISTS clients CASCADE;

CREATE TABLE clients (
    client_id SERIAL PRIMARY KEY,
    name VARCHAR(150) NOT NULL,
    phone VARCHAR(20) NOT NULL UNIQUE,
    email VARCHAR(100),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE license_categories (
    category_code VARCHAR(5) PRIMARY KEY,
    description VARCHAR(100) NOT NULL
);

CREATE TABLE tariffs (
    tariff_id SERIAL PRIMARY KEY,
    name VARCHAR(50) NOT NULL UNIQUE,
    base_rate NUMERIC(10, 2) NOT NULL CHECK (base_rate >= 0),
    weight_coeff NUMERIC(5, 2) NOT NULL DEFAULT 1.0,
    urgency_coeff NUMERIC(5, 2) NOT NULL DEFAULT 1.0
);

CREATE TABLE warehouses (
    warehouse_id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    address TEXT NOT NULL,
    area_m2 NUMERIC(8, 2) NOT NULL CHECK (area_m2 > 0),
    max_capacity_m3 NUMERIC(8, 2) NOT NULL CHECK (max_capacity_m3 > 0)
);


CREATE TABLE routes (
    route_id SERIAL PRIMARY KEY,
    name VARCHAR(150) NOT NULL,
    origin_point TEXT NOT NULL,
    destination_point TEXT NOT NULL,
    distance_km NUMERIC(8, 2) NOT NULL CHECK (distance_km > 0),
    planned_duration_min INT NOT NULL CHECK (planned_duration_min > 0),
    base_cost NUMERIC(10, 2) NOT NULL CHECK (base_cost >= 0)
);

CREATE TABLE trucks (
    truck_id SERIAL PRIMARY KEY,
    plate_number VARCHAR(15) NOT NULL UNIQUE,
    brand VARCHAR(50) NOT NULL,
    payload_capacity_kg NUMERIC(8, 2) NOT NULL CHECK (payload_capacity_kg > 0),
    cargo_volume_m3 NUMERIC(6, 2) NOT NULL CHECK (cargo_volume_m3 > 0),
    status VARCHAR(20) NOT NULL DEFAULT 'свободен'
        CHECK (status IN ('свободен', 'в рейсе', 'на обслуживании')),
    required_license_cat VARCHAR(5) NOT NULL REFERENCES license_categories(category_code) ON DELETE RESTRICT
);

CREATE TABLE drivers (
    driver_id SERIAL PRIMARY KEY,
    full_name VARCHAR(150) NOT NULL,
    experience_years INT NOT NULL DEFAULT 0 CHECK (experience_years >= 0),
    rating NUMERIC(3, 2) NOT NULL DEFAULT 5.0 CHECK (rating BETWEEN 0.0 AND 5.0),
    max_weekly_hours INT NOT NULL DEFAULT 40 CHECK (max_weekly_hours > 0),
    current_weekly_hours INT NOT NULL DEFAULT 0 CHECK (current_weekly_hours >= 0)
);

CREATE TABLE driver_licenses (
    driver_id INT NOT NULL REFERENCES drivers(driver_id) ON DELETE CASCADE,
    category_code VARCHAR(5) NOT NULL REFERENCES license_categories(category_code) ON DELETE RESTRICT,
    PRIMARY KEY (driver_id, category_code)
);

CREATE TABLE orders (
    order_id SERIAL PRIMARY KEY,
    client_id INT NOT NULL REFERENCES clients(client_id),
    tariff_id INT NOT NULL REFERENCES tariffs(tariff_id),
    pickup_address TEXT NOT NULL,
    delivery_address TEXT NOT NULL,
    cargo_weight_kg NUMERIC(8, 2) NOT NULL CHECK (cargo_weight_kg > 0),
    cargo_volume_m3 NUMERIC(6, 2) NOT NULL CHECK (cargo_volume_m3 > 0),
    required_delivery_time TIMESTAMP NOT NULL,
    is_urgent BOOLEAN NOT NULL DEFAULT FALSE,
    status VARCHAR(30) NOT NULL DEFAULT 'создан'
        CHECK (status IN ('создан', 'распределен', 'в пути', 'доставлен', 'отменен')),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE cargo_insurances (
    insurance_id SERIAL PRIMARY KEY,
    order_id INT NOT NULL UNIQUE REFERENCES orders(order_id) ON DELETE CASCADE,
    company_name VARCHAR(100) NOT NULL,
    coverage_amount NUMERIC(12, 2) NOT NULL CHECK (coverage_amount > 0),
    premium_cost NUMERIC(8, 2) NOT NULL CHECK (premium_cost > 0),
    is_active BOOLEAN NOT NULL DEFAULT TRUE
);


CREATE TABLE warehouse_operations (
    operation_id SERIAL PRIMARY KEY,
    warehouse_id INT NOT NULL REFERENCES warehouses(warehouse_id),
    order_id INT NOT NULL REFERENCES orders(order_id) ON DELETE CASCADE,
    arrival_time TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    departure_time TIMESTAMP,
    status VARCHAR(30) NOT NULL DEFAULT 'на складе'
        CHECK (status IN ('на складе', 'убыл', 'утерян/поврежден'))
);

CREATE TABLE trips (
    trip_id SERIAL PRIMARY KEY,
    route_id INT NOT NULL REFERENCES routes(route_id),
    truck_id INT NOT NULL REFERENCES trucks(truck_id),
    driver_id INT NOT NULL REFERENCES drivers(driver_id),
    start_time TIMESTAMP,
    planned_end_time TIMESTAMP NOT NULL,
    actual_end_time TIMESTAMP,
    fuel_consumed_liters NUMERIC(6, 2) CHECK (fuel_consumed_liters >= 0),
    trip_status VARCHAR(20) NOT NULL DEFAULT 'запланирован'
        CHECK (trip_status IN ('запланирован', 'в пути', 'завершен', 'отменен'))
);

CREATE TABLE trip_orders (
    trip_id INT NOT NULL REFERENCES trips(trip_id) ON DELETE CASCADE,
    order_id INT NOT NULL REFERENCES orders(order_id) ON DELETE RESTRICT,
    loaded_at TIMESTAMP,
    unloaded_at TIMESTAMP,
    PRIMARY KEY (trip_id, order_id)
);


-- ============================================================
-- Служебные функции (используются представлениями и процедурами)
-- ============================================================

-- Коэффициент пробок по часу начала рейса.
--   утренний час пик 08:00-10:59 и вечерний 17:00-19:59 -> 1.3 (дольше)
--   ночь 22:00-05:59                                     -> 0.8 (быстрее)
--   остальное время                                      -> 1.0
-- Ночной интервал пересекает полночь, поэтому условие записано через OR
-- (BETWEEN 22 AND 6 не выполняется никогда, т.к. 22 > 6).
CREATE OR REPLACE FUNCTION fn_traffic_factor(p_ts TIMESTAMP)
RETURNS NUMERIC
LANGUAGE sql
IMMUTABLE
AS $$
    SELECT CASE
        WHEN EXTRACT(HOUR FROM p_ts) BETWEEN 8 AND 10  THEN 1.3
        WHEN EXTRACT(HOUR FROM p_ts) BETWEEN 17 AND 19 THEN 1.3
        WHEN EXTRACT(HOUR FROM p_ts) >= 22
          OR EXTRACT(HOUR FROM p_ts) < 6               THEN 0.8
        ELSE 1.0
    END::NUMERIC;
$$;

COMMENT ON FUNCTION fn_traffic_factor(TIMESTAMP) IS
    'Коэффициент пробок по часу суток: час пик 1.3, ночь (22:00-05:59) 0.8, иначе 1.0';

-- Подбор маршрута под заказ: сначала прямое направление, затем обратное.
-- Возвращает NULL, если подходящего маршрута нет. ORDER BY делает выбор детерминированным.
CREATE OR REPLACE FUNCTION fn_match_route(p_pickup TEXT, p_delivery TEXT)
RETURNS INT
LANGUAGE sql
STABLE
AS $$
    SELECT rt.route_id
    FROM routes rt
    WHERE (LOWER(rt.origin_point) LIKE '%' || LOWER(p_pickup) || '%'
           AND LOWER(rt.destination_point) LIKE '%' || LOWER(p_delivery) || '%')
       OR (LOWER(rt.origin_point) LIKE '%' || LOWER(p_delivery) || '%'
           AND LOWER(rt.destination_point) LIKE '%' || LOWER(p_pickup) || '%')
    ORDER BY rt.route_id
    LIMIT 1;
$$;

COMMENT ON FUNCTION fn_match_route(TEXT, TEXT) IS
    'Маршрут, соответствующий адресам загрузки/выгрузки заказа (NULL, если не найден)';

-- Оценка расхода топлива, л: (18 л/100км + 0.5 л/100км на тонну грузоподъёмности)
-- с надбавкой до +25% за загрузку кузова. Чем крупнее грузовик, тем больше расход,
-- поэтому «лишний» запас по грузоподъёмности стоит денег.
CREATE OR REPLACE FUNCTION fn_estimate_fuel(
    p_distance_km NUMERIC, p_payload_kg NUMERIC, p_cargo_kg NUMERIC)
RETURNS NUMERIC
LANGUAGE sql
IMMUTABLE
AS $$
    SELECT ROUND(
        p_distance_km / 100.0
        * (18 + 0.5 * p_payload_kg / 1000.0)
        * (1 + 0.25 * LEAST(p_cargo_kg / NULLIF(p_payload_kg, 0), 1)), 2);
$$;

COMMENT ON FUNCTION fn_estimate_fuel(NUMERIC, NUMERIC, NUMERIC) IS
    'Оценка расхода топлива (л) для грузовика заданной грузоподъёмности на заданное расстояние';
