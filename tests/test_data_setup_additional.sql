TRUNCATE TABLE
    trip_orders, trips, warehouse_operations, cargo_insurances,
    orders, driver_licenses, drivers, trucks, routes,
    warehouses, tariffs, clients, license_categories
RESTART IDENTITY CASCADE;

INSERT INTO license_categories (category_code, description) VALUES
    ('B', 'Легковой автомобиль'),
    ('C', 'Грузовой автомобиль'),
    ('CE', 'Грузовой с прицепом');

INSERT INTO tariffs (tariff_id, name, base_rate, weight_coeff, urgency_coeff) VALUES
    (1, 'стандарт', 5000.00, 1.00, 1.00);

INSERT INTO clients (client_id, name, phone, email) VALUES
    (1, 'ООО СтройТранс', '+74951111111', 'info@stroytrans.ru'),
    (2, 'ИП Иванов А.С.', '+74952222222', 'ivanov@mail.ru');

INSERT INTO warehouses (warehouse_id, name, address, area_m2, max_capacity_m3) VALUES
    (1, 'Склад Полный', 'Москва, ул. Полная, д. 1', 500.00, 100.00),
    (2, 'Склад Полупустой', 'Москва, ул. Полупустая, д. 2', 500.00, 100.00),
    (3, 'Склад Почти Полный', 'Москва, ул. Почтовая, д. 3', 600.00, 100.00);

INSERT INTO routes (route_id, name, origin_point, destination_point, distance_km, planned_duration_min, base_cost) VALUES
    (1, 'Москва → Санкт-Петербург', 'Москва', 'Санкт-Петербург', 705.00, 480, 45000.00);

INSERT INTO trucks (truck_id, plate_number, brand, payload_capacity_kg, cargo_volume_m3, status, required_license_cat) VALUES
    (1, 'А111АА77', 'КАМАЗ 5490', 20000.00, 80.00, 'свободен', 'C'),
    (2, 'Б222ББ77', 'Volvo FH16', 25000.00, 90.00, 'свободен', 'C'),
    (3, 'В333ВВ77', 'MAN TGX', 18000.00, 75.00, 'в рейсе', 'C'),
    (4, 'Г444ГГ77', 'ГАЗон Next', 1000.00, 10.00, 'свободен', 'C'),
    (5, 'Д555ДД77', 'Scania R500', 30000.00, 100.00, 'свободен', 'CE'),
    (6, 'Е666ЕЕ77', 'МАЗ 6523', 22000.00, 85.00, 'свободен', 'C');

INSERT INTO drivers (driver_id, full_name, experience_years, rating, max_weekly_hours, current_weekly_hours) VALUES
    (1, 'Иванов Иван Иванович', 12, 4.80, 40, 10),
    (2, 'Сидоров Сидор Сидорович', 8, 4.90, 40, 39),
    (3, 'Козлов Козел Козлович', 3, 3.90, 40, 0);

INSERT INTO driver_licenses (driver_id, category_code) VALUES
    (1, 'C'),
    (2, 'C'),
    (3, 'B');

INSERT INTO orders (order_id, client_id, tariff_id, pickup_address, delivery_address, cargo_weight_kg, cargo_volume_m3, required_delivery_time, is_urgent, status) VALUES
    (1, 1, 1, 'Москва', 'Санкт-Петербург', 5000.00, 20.00, CURRENT_TIMESTAMP + INTERVAL '5 days', FALSE, 'создан'),
    (2, 2, 1, 'Москва', 'Казань', 25000.00, 20.00, CURRENT_TIMESTAMP + INTERVAL '3 days', FALSE, 'создан'),
    (3, 1, 1, 'Москва', 'Москва', 4000.00, 30.00, CURRENT_TIMESTAMP + INTERVAL '4 days', FALSE, 'создан'),
    (4, 1, 1, 'Москва', 'Москва', 4000.00, 30.00, CURRENT_TIMESTAMP + INTERVAL '4 days', FALSE, 'создан'),
    (5, 2, 1, 'Москва', 'Москва', 4000.00, 35.00, CURRENT_TIMESTAMP + INTERVAL '4 days', FALSE, 'создан'),
    (6, 2, 1, 'Москва', 'Москва', 4000.00, 50.00, CURRENT_TIMESTAMP + INTERVAL '4 days', FALSE, 'создан'),
    (7, 1, 1, 'Москва', 'Москва', 4000.00, 45.00, CURRENT_TIMESTAMP + INTERVAL '4 days', FALSE, 'создан'),
    (8, 2, 1, 'Москва', 'Москва', 4000.00, 46.00, CURRENT_TIMESTAMP + INTERVAL '4 days', FALSE, 'создан');

INSERT INTO warehouse_operations (warehouse_id, order_id, arrival_time, status) VALUES
    (1, 3, CURRENT_TIMESTAMP - INTERVAL '2 days', 'на складе'),
    (1, 4, CURRENT_TIMESTAMP - INTERVAL '2 days', 'на складе'),
    (1, 5, CURRENT_TIMESTAMP - INTERVAL '2 days', 'на складе'),
    (2, 6, CURRENT_TIMESTAMP - INTERVAL '2 days', 'на складе'),
    (3, 7, CURRENT_TIMESTAMP - INTERVAL '2 days', 'на складе'),
    (3, 8, CURRENT_TIMESTAMP - INTERVAL '2 days', 'на складе');

INSERT INTO trips (route_id, truck_id, driver_id, start_time, planned_end_time, actual_end_time, fuel_consumed_liters, trip_status) VALUES
    (1, 1, 1, CURRENT_TIMESTAMP - INTERVAL '10 days', CURRENT_TIMESTAMP - INTERVAL '10 days' + INTERVAL '480 minutes', CURRENT_TIMESTAMP - INTERVAL '10 days' + INTERVAL '480 minutes', 180.00, 'завершен'),
    (1, 2, 1, CURRENT_TIMESTAMP - INTERVAL '1 day', CURRENT_TIMESTAMP - INTERVAL '1 day' + INTERVAL '480 minutes', CURRENT_TIMESTAMP - INTERVAL '1 day' + INTERVAL '500 minutes', 190.00, 'завершен'),
    (1, 3, 1, CURRENT_TIMESTAMP - INTERVAL '12 hours', CURRENT_TIMESTAMP + INTERVAL '8 hours', NULL, NULL, 'в пути');