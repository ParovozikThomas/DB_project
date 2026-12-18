DELETE FROM trip_orders;
DELETE FROM trips;
DELETE FROM warehouse_operations;
DELETE FROM cargo_insurances;
DELETE FROM orders;
DELETE FROM drivers;
DELETE FROM trucks;

INSERT INTO license_categories (category_code, description) VALUES
('A', 'Мотоцикл'),
('B', 'Легковой автомобиль (до 3.5т)'),
('C', 'Грузовой автомобиль (более 3.5т)'),
('D', 'Автобус'),
('CE', 'Грузовой с прицепом');

INSERT INTO tariffs (name, base_rate, weight_coeff, urgency_coeff) VALUES
('стандарт', 5000.00, 1.0, 1.0),
('экспресс', 8000.00, 1.2, 1.5),
('фрахт', 3000.00, 0.9, 0.8),
('премиум', 12000.00, 1.5, 2.0),
('эконом', 2500.00, 0.8, 0.7);

INSERT INTO clients (name, phone, email) VALUES
('ООО СтройТранс', '+74951111111', 'info@stroytrans.ru'),
('ИП Иванов А.С.', '+74952222222', 'ivanov@mail.ru'),
('ООО ТехноПром', '+74953333333', 'tech@technoprom.ru'),
('OOO РитейлГрупп', '+74954444444', 'orders@retailgroup.ru'),
('ООО АгроСнаб', '+74955555555', 'agrosnab@gmail.com'),
('ИП Петрова М.В.', '+79161111111', 'petrova@gmail.com'),
('ООО ФармаЛогистик', '+74956666666', 'log@pharmalog.ru'),
('ООО МедиаШоп', '+74957777777', 'shop@mediashop.ru'),
('ИП Сидоров К.Л.', '+79162222222', 'sidorov@yandex.ru'),
('ООО ЭлектронПро', '+74958888888', 'proc@electronicpro.ru');

INSERT INTO warehouses (name, address, area_m2, max_capacity_m3) VALUES
('Склад Центральный', 'Москва, ул. Ленина 10', 5000.00, 10000.00),
('Склад Северный', 'Москва, Дмитровское ш. 50', 3000.00, 6000.00),
('Склад Южный', 'Москва, Варшавское ш. 100', 4000.00, 8000.00),
('Склад Восточный', 'Москва, Ярославское ш. 70', 2500.00, 5000.00),
('Склад Западный', 'Москва, Минское ш. 30', 6000.00, 12000.00);

INSERT INTO routes (name, origin_point, destination_point, distance_km, planned_duration_min, base_cost) VALUES
('Москва → Санкт-Петербург', 'Москва, Склад Центральный', 'Санкт-Петербург, Склад Невский', 705.00, 480, 45000.00),
('Москва → Казань', 'Москва, Склад Южный', 'Казань, Склад Центральный', 820.00, 600, 52000.00),
('Москва → Новосибирск', 'Москва, Склад Центральный', 'Новосибирск, Склад Южный', 1587.00, 1140, 95000.00),
('Москва → Екатеринбург', 'Москва, Склад Северный', 'Екатеринбург, Склад Восточный', 1190.00, 840, 72000.00),
('Москва → Нижний Новгород', 'Москва, Склад Южный', 'Нижний Новгород, Склад Центральный', 350.00, 240, 22000.00),
('Москва → Краснодар', 'Москва, Склад Южный', 'Краснодар, Склад Южный', 750.00, 540, 48000.00),
('Москва → Самара', 'Москва, Склад Восточный', 'Самара, Склад Центральный', 550.00, 420, 35000.00),
('Москва → Ростов-на-Дону', 'Москва, Склад Южный', 'Ростов-на-Дону, Склад Южный', 650.00, 480, 42000.00),
('Москва → Уфа', 'Москва, Склад Восточный', 'Уфа, Склад Центральный', 750.00, 570, 48000.00),
('Москва → Воронеж', 'Москва, Склад Центральный', 'Воронеж, Склад Южный', 350.00, 270, 25000.00);

INSERT INTO trucks (plate_number, brand, payload_capacity_kg, cargo_volume_m3, status, required_license_cat) VALUES
('А100АА77', 'КАМАЗ 5490',  20000.00, 85.00, 'свободен', 'C'),
('Б200ББ77', 'Volvo FH16',  25000.00, 95.00, 'свободен', 'C'),
('В300ВВ77', 'MAN TGX',     18000.00, 75.00, 'свободен', 'C'),
('Г400ГГ77', 'DAF XF',      30000.00, 100.00, 'свободен', 'C'),
('Д500ДД77', 'Scania R500', 22000.00, 90.00, 'свободен', 'C'),
('Е600ЕЕ77', 'МАЗ 6523',    15000.00, 60.00, 'свободен', 'C'),
('Ж700ЖЖ77', 'Volvo FH16',  35000.00, 110.00, 'свободен', 'CE'),
('З800ЗЗ77', 'КАМАЗ 6520',  12000.00, 50.00, 'свободен', 'C'),
('И900ИИ77', 'MAN TGX',     28000.00, 95.00, 'свободен', 'C'),
('К000КК77', 'DAF XF',      16000.00, 65.00, 'свободен', 'C');

INSERT INTO drivers (full_name, experience_years, rating, max_weekly_hours, current_weekly_hours) VALUES
('Смирнов Алексей Петрович',     12, 4.80, 40, 0),
('Козлов Дмитрий Сергеевич',      8, 4.60, 40, 0),
('Попов Иван Николаевич',        15, 4.90, 40, 0),
('Волков Андрей Владиславович',   5, 4.20, 40, 0),
('Зайцев Михаил Александрович',  10, 4.70, 40, 0),
('Лебедев Сергей Иванович',       3, 3.90, 40, 0),
('Соколов Павел Юрьевич',        20, 4.95, 40, 0),
('Новиков Сергей Владимирович',   7, 4.50, 40, 0);

INSERT INTO driver_licenses (driver_id, category_code) VALUES
(1, 'C'), (1, 'CE'),
(2, 'C'),
(3, 'C'), (3, 'CE'),
(4, 'B'),
(5, 'C'), (5, 'CE'),
(6, 'B'),
(7, 'C'), (7, 'CE'),
(8, 'C');

DO $$
DECLARE v_trip_id INTEGER; i INTEGER;
BEGIN
    FOR i IN 1..10 LOOP
        INSERT INTO trips (route_id, truck_id, driver_id, start_time, planned_end_time, actual_end_time, fuel_consumed_liters, trip_status)
        SELECT (i % 10) + 1, ((i % 5) + 1), 1,
            (CURRENT_TIMESTAMP - INTERVAL '30 days') + (i || ' days')::INTERVAL - (random() * 12 || ' hours')::INTERVAL,
            (CURRENT_TIMESTAMP - INTERVAL '30 days') + (i || ' days')::INTERVAL + (random() * 12 || ' hours')::INTERVAL + '4 hours',
            (CURRENT_TIMESTAMP - INTERVAL '30 days') + (i || ' days')::INTERVAL + (random() * 12 || ' hours')::INTERVAL + '4 hours',
            150.00 + random() * 100, 'завершен';
        GET DIAGNOSTICS v_trip_id = ROW_COUNT;
        IF v_trip_id IS NOT NULL AND v_trip_id > 0 THEN
            INSERT INTO orders (client_id, tariff_id, pickup_address, delivery_address, cargo_weight_kg, cargo_volume_m3, required_delivery_time, is_urgent, status, created_at)
            VALUES (1, 1, 'Москва, Склад Центральный', 'Санкт-Петербург', 5000.00 + i * 100, 20.00, CURRENT_TIMESTAMP + '7 days', FALSE, 'создан', CURRENT_TIMESTAMP - INTERVAL '30 days' + (i || ' days')::INTERVAL);
            INSERT INTO trip_orders (trip_id, order_id) VALUES (v_trip_id, (SELECT MAX(order_id) FROM orders));
        END IF;
    END LOOP;
END $$;

DO $$
DECLARE v_trip_id INTEGER; i INTEGER;
BEGIN
    FOR i IN 1..8 LOOP
        INSERT INTO trips (route_id, truck_id, driver_id, start_time, planned_end_time, actual_end_time, fuel_consumed_liters, trip_status)
        SELECT (i % 10) + 1, ((i % 5) + 3), 2,
            (CURRENT_TIMESTAMP - INTERVAL '30 days') + (i || ' days')::INTERVAL - (random() * 12 || ' hours')::INTERVAL,
            (CURRENT_TIMESTAMP - INTERVAL '30 days') + (i || ' days')::INTERVAL + (random() * 12 || ' hours')::INTERVAL + '4 hours',
            (CURRENT_TIMESTAMP - INTERVAL '30 days') + (i || ' days')::INTERVAL + (random() * 12 || ' hours')::INTERVAL + '4 hours',
            150.00 + random() * 100, 'завершен';
        GET DIAGNOSTICS v_trip_id = ROW_COUNT;
    END LOOP;
END $$;

DO $$
DECLARE v_trip_id INTEGER; i INTEGER;
BEGIN
    FOR i IN 1..12 LOOP
        INSERT INTO trips (route_id, truck_id, driver_id, start_time, planned_end_time, actual_end_time, fuel_consumed_liters, trip_status)
        SELECT (i % 10) + 1, ((i % 5) + 1), 3,
            (CURRENT_TIMESTAMP - INTERVAL '30 days') + (i || ' days')::INTERVAL - (random() * 12 || ' hours')::INTERVAL,
            (CURRENT_TIMESTAMP - INTERVAL '30 days') + (i || ' days')::INTERVAL + (random() * 12 || ' hours')::INTERVAL + '4 hours',
            (CURRENT_TIMESTAMP - INTERVAL '30 days') + (i || ' days')::INTERVAL + (random() * 12 || ' hours')::INTERVAL + '4 hours',
            150.00 + random() * 100, 'завершен';
        GET DIAGNOSTICS v_trip_id = ROW_COUNT;
    END LOOP;
END $$;

DO $$
DECLARE v_trip_id INTEGER; i INTEGER;
BEGIN
    FOR i IN 1..6 LOOP
        INSERT INTO trips (route_id, truck_id, driver_id, start_time, planned_end_time, actual_end_time, fuel_consumed_liters, trip_status)
        SELECT (i % 10) + 1, ((i % 5) + 2), 5,
            (CURRENT_TIMESTAMP - INTERVAL '30 days') + (i || ' days')::INTERVAL - (random() * 12 || ' hours')::INTERVAL,
            (CURRENT_TIMESTAMP - INTERVAL '30 days') + (i || ' days')::INTERVAL + (random() * 12 || ' hours')::INTERVAL + '4 hours',
            (CURRENT_TIMESTAMP - INTERVAL '30 days') + (i || ' days')::INTERVAL + (random() * 12 || ' hours')::INTERVAL + '4 hours',
            150.00 + random() * 100, 'завершен';
        GET DIAGNOSTICS v_trip_id = ROW_COUNT;
    END LOOP;
END $$;

DO $$
DECLARE v_trip_id INTEGER; i INTEGER;
BEGIN
    FOR i IN 1..25 LOOP
        INSERT INTO trips (route_id, truck_id, driver_id, start_time, planned_end_time, actual_end_time, fuel_consumed_liters, trip_status)
        SELECT (i % 10) + 1, ((i % 5) + 1), 7,
            (CURRENT_TIMESTAMP - INTERVAL '30 days') + (i || ' days')::INTERVAL - (random() * 12 || ' hours')::INTERVAL,
            (CURRENT_TIMESTAMP - INTERVAL '30 days') + (i || ' days')::INTERVAL + (random() * 12 || ' hours')::INTERVAL + '4 hours',
            (CURRENT_TIMESTAMP - INTERVAL '30 days') + (i || ' days')::INTERVAL + (random() * 12 || ' hours')::INTERVAL + '4 hours',
            150.00 + random() * 100, 'завершен';
        GET DIAGNOSTICS v_trip_id = ROW_COUNT;
    END LOOP;
END $$;

DO $$
DECLARE v_trip_id INTEGER; i INTEGER;
BEGIN
    FOR i IN 1..15 LOOP
        INSERT INTO trips (route_id, truck_id, driver_id, start_time, planned_end_time, actual_end_time, fuel_consumed_liters, trip_status)
        SELECT (i % 10) + 1, ((i % 5) + 1), 4,
            (CURRENT_TIMESTAMP - INTERVAL '30 days') + (i || ' days')::INTERVAL - (random() * 12 || ' hours')::INTERVAL,
            (CURRENT_TIMESTAMP - INTERVAL '30 days') + (i || ' days')::INTERVAL + (random() * 12 || ' hours')::INTERVAL + '4 hours',
            (CURRENT_TIMESTAMP - INTERVAL '30 days') + (i || ' days')::INTERVAL + (random() * 12 || ' hours')::INTERVAL + '4 hours',
            150.00 + random() * 100, 'завершен';
        GET DIAGNOSTICS v_trip_id = ROW_COUNT;
    END LOOP;
END $$;

DO $$
DECLARE v_trip_id INTEGER; i INTEGER;
BEGIN
    FOR i IN 1..5 LOOP
        INSERT INTO trips (route_id, truck_id, driver_id, start_time, planned_end_time, actual_end_time, fuel_consumed_liters, trip_status)
        VALUES (1, 1, 1,
            (CURRENT_TIMESTAMP - INTERVAL '20 days') + (i || ' days')::INTERVAL,
            (CURRENT_TIMESTAMP - INTERVAL '20 days') + (i || ' days')::INTERVAL + '8 hours',
            (CURRENT_TIMESTAMP - INTERVAL '20 days') + (i || ' days')::INTERVAL + '11 hours', 350.00, 'завершен');
        GET DIAGNOSTICS v_trip_id = ROW_COUNT;
    END LOOP;
END $$;

DO $$
DECLARE v_trip_id INTEGER; i INTEGER;
BEGIN
    FOR i IN 1..5 LOOP
        INSERT INTO trips (route_id, truck_id, driver_id, start_time, planned_end_time, actual_end_time, fuel_consumed_liters, trip_status)
        VALUES (2, 2, 3,
            (CURRENT_TIMESTAMP - INTERVAL '15 days') + (i || ' days')::INTERVAL,
            (CURRENT_TIMESTAMP - INTERVAL '15 days') + (i || ' days')::INTERVAL + '10 hours',
            (CURRENT_TIMESTAMP - INTERVAL '15 days') + (i || ' days')::INTERVAL + '12 hours 30 min', 400.00, 'завершен');
        GET DIAGNOSTICS v_trip_id = ROW_COUNT;
    END LOOP;
END $$;

DO $$
DECLARE v_trip_id INTEGER; i INTEGER;
BEGIN
    FOR i IN 1..5 LOOP
        INSERT INTO trips (route_id, truck_id, driver_id, start_time, planned_end_time, actual_end_time, fuel_consumed_liters, trip_status)
        VALUES (3, 3, 7,
            (CURRENT_TIMESTAMP - INTERVAL '10 days') + (i || ' days')::INTERVAL,
            (CURRENT_TIMESTAMP - INTERVAL '10 days') + (i || ' days')::INTERVAL + '19 hours',
            (CURRENT_TIMESTAMP - INTERVAL '10 days') + (i || ' days')::INTERVAL + '25 hours', 600.00, 'завершен');
        GET DIAGNOSTICS v_trip_id = ROW_COUNT;
    END LOOP;
END $$;

DO $$
DECLARE v_trip_id INTEGER; i INTEGER;
BEGIN
    FOR i IN 1..5 LOOP
        INSERT INTO trips (route_id, truck_id, driver_id, start_time, planned_end_time, actual_end_time, fuel_consumed_liters, trip_status)
        VALUES (5, 4, 5,
            (CURRENT_TIMESTAMP - INTERVAL '5 days') + (i || ' days')::INTERVAL,
            (CURRENT_TIMESTAMP - INTERVAL '5 days') + (i || ' days')::INTERVAL + '4 hours',
            (CURRENT_TIMESTAMP - INTERVAL '5 days') + (i || ' days')::INTERVAL + '3 hours 20 min', 100.00, 'завершен');
        GET DIAGNOSTICS v_trip_id = ROW_COUNT;
    END LOOP;
END $$;

UPDATE trips SET start_time = CURRENT_TIMESTAMP - INTERVAL '10 days', planned_end_time = CURRENT_TIMESTAMP - INTERVAL '9 days', trip_status = 'завершен'
WHERE truck_id = 5 AND trip_status != 'завершен';

INSERT INTO orders (client_id, tariff_id, pickup_address, delivery_address, cargo_weight_kg, cargo_volume_m3, required_delivery_time, is_urgent, status, created_at) VALUES
(1, 1, 'Москва, Склад Центральный', 'Санкт-Петербург, Склад Невский', 5000.00, 30.00, CURRENT_TIMESTAMP + '2 days', FALSE, 'создан', CURRENT_TIMESTAMP),
(2, 2, 'Москва, Склад Южный', 'Казань, Склад Центральный', 8000.00, 40.00, CURRENT_TIMESTAMP + '1 day', TRUE, 'создан', CURRENT_TIMESTAMP),
(3, 1, 'Москва, Склад Центральный', 'Екатеринбург, Склад Восточный', 12000.00, 50.00, CURRENT_TIMESTAMP + '3 days', FALSE, 'создан', CURRENT_TIMESTAMP),
(4, 3, 'Москва, Склад Северный', 'Нижний Новгород, Склад Центральный', 3000.00, 15.00, CURRENT_TIMESTAMP + '5 days', FALSE, 'создан', CURRENT_TIMESTAMP),
(5, 5, 'Москва, Склад Южный', 'Краснодар, Склад Южный', 7000.00, 35.00, CURRENT_TIMESTAMP + '4 days', TRUE, 'создан', CURRENT_TIMESTAMP),
(6, 2, 'Москва, Склад Восточный', 'Самара, Склад Центральный', 10000.00, 45.00, CURRENT_TIMESTAMP + '2 days', FALSE, 'создан', CURRENT_TIMESTAMP),
(7, 1, 'Москва, Склад Центральный', 'Воронеж, Склад Южный', 4000.00, 20.00, CURRENT_TIMESTAMP + '6 days', FALSE, 'создан', CURRENT_TIMESTAMP),
(8, 4, 'Москва, Склад Южный', 'Ростов-на-Дону, Склад Южный', 15000.00, 60.00, CURRENT_TIMESTAMP + '3 days', TRUE, 'создан', CURRENT_TIMESTAMP);

INSERT INTO warehouse_operations (warehouse_id, order_id, arrival_time, status) VALUES
(1, (SELECT MAX(order_id) FROM orders), CURRENT_TIMESTAMP - INTERVAL '2 days', 'на складе');

COMMIT;

DO $$
DECLARE
    v_licenses INTEGER; v_tariffs INTEGER; v_clients INTEGER; v_warehouses INTEGER;
    v_routes INTEGER; v_trucks INTEGER; v_drivers INTEGER; v_driver_lics INTEGER;
    v_orders INTEGER; v_trips INTEGER;
BEGIN
    SELECT COUNT(*) INTO v_licenses FROM license_categories;
    SELECT COUNT(*) INTO v_tariffs FROM tariffs;
    SELECT COUNT(*) INTO v_clients FROM clients;
    SELECT COUNT(*) INTO v_warehouses FROM warehouses;
    SELECT COUNT(*) INTO v_routes FROM routes;
    SELECT COUNT(*) INTO v_trucks FROM trucks;
    SELECT COUNT(*) INTO v_drivers FROM drivers;
    SELECT COUNT(*) INTO v_driver_lics FROM driver_licenses;
    SELECT COUNT(*) INTO v_orders FROM orders;
    SELECT COUNT(*) INTO v_trips FROM trips;

    RAISE NOTICE '═══════════════════════════════════════════';
    RAISE NOTICE 'ТЕСТОВЫЕ ДАННЫЕ ЗАГРУЖЕНЫ:';
    RAISE NOTICE '  license_categories: %', v_licenses;
    RAISE NOTICE '  tariffs:            %', v_tariffs;
    RAISE NOTICE '  clients:            %', v_clients;
    RAISE NOTICE '  warehouses:         %', v_warehouses;
    RAISE NOTICE '  routes:             %', v_routes;
    RAISE NOTICE '  trucks:             %', v_trucks;
    RAISE NOTICE '  drivers:            %', v_drivers;
    RAISE NOTICE '  driver_licenses:    %', v_driver_lics;
    RAISE NOTICE '  orders:             %', v_orders;
    RAISE NOTICE '  trips:              %', v_trips;
    RAISE NOTICE '═══════════════════════════════════════════';
END $$;
