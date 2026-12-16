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

-- дорожные коридоры и их базовые характеристики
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

-- журнал движения через склады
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