BEGIN;

TRUNCATE TABLE
    trip_orders,
    trips,
    warehouse_operations,
    cargo_insurances,
    orders,
    driver_licenses,
    drivers,
    trucks,
    routes,
    warehouses,
    tariffs,
    clients,
    license_categories
RESTART IDENTITY CASCADE;


INSERT INTO license_categories (category_code, description) VALUES
    ('A',  'Мотоцикл'),
    ('B',  'Легковой автомобиль (до 3.5 т)'),
    ('C',  'Грузовой автомобиль (более 3.5 т)'),
    ('D',  'Автобус'),
    ('CE', 'Грузовой автомобиль с прицепом');

INSERT INTO license_categories (category_code, description)
SELECT
    'C' || lpad(g::text, 3, '0'),
    'Подкатегория грузовой категории C, класс ' || g
FROM generate_series(1, 100) AS g;


INSERT INTO tariffs (tariff_id, name, base_rate, weight_coeff, urgency_coeff)
SELECT
    g,
    (ARRAY['Стандарт', 'Экспресс', 'Фрахт', 'Премиум', 'Эконом',
           'Ночной', 'Межгород', 'Регион'])[1 + (g % 8)]
        || '-' || lpad(g::text, 3, '0'),
    ROUND((2500 + (g % 20) * 750)::numeric, 2),
    ROUND((0.8 + (g % 5) * 0.15)::numeric, 2),
    ROUND((0.7 + (g % 6) * 0.2)::numeric, 2)
FROM generate_series(1, 105) AS g;


INSERT INTO clients (client_id, name, phone, email, created_at)
SELECT
    g,
    (ARRAY['ООО', 'ИП', 'АО', 'ПАО'])[1 + (g % 4)]
        || ' ' || (ARRAY['СтройТранс', 'ТехноПром', 'РитейлГрупп', 'АгроСнаб',
                         'ФармаЛогистик', 'МедиаШоп', 'ЭлектронПро', 'НефтеСнаб',
                         'ЛесПром', 'ПродСнаб'])[1 + (g % 10)]
        || '-' || lpad(g::text, 3, '0'),
    '+7916' || lpad(g::text, 7, '0'),
    'client' || g || '@example.ru',
    CURRENT_TIMESTAMP - INTERVAL '1 day' * ((g * 7) % 300)
FROM generate_series(1, 120) AS g;


INSERT INTO warehouses (warehouse_id, name, address, area_m2, max_capacity_m3)
SELECT
    g,
    'Склад №' || g || ' (' || city || ')',
    city || ', ул. Складская, д. ' || (1 + (g % 40)),
    ROUND((1200 + (g % 30) * 250)::numeric, 2),
    CASE WHEN g <= 12 THEN 100::numeric
         ELSE 3000 + (g % 20) * 400
    END
FROM (
    SELECT
        g,
        (ARRAY['Москва', 'Санкт-Петербург', 'Казань', 'Новосибирск',
               'Екатеринбург', 'Нижний Новгород', 'Краснодар', 'Самара',
               'Ростов-на-Дону', 'Уфа', 'Воронеж'])[1 + (g % 11)] AS city
    FROM generate_series(1, 110) AS g
) s;


INSERT INTO routes (route_id, name, origin_point, destination_point,
                    distance_km, planned_duration_min, base_cost)
SELECT
    g,
    origin_city || ' → ' || dest_city,
    origin_city || ', распределительный центр',
    dest_city || ', распределительный центр',
    dist,
    GREATEST(30, ROUND(dist * 0.9)::int),
    ROUND(dist * 55 + 3000, 2)
FROM (
    SELECT
        g,
        (ARRAY['Москва', 'Санкт-Петербург', 'Казань', 'Новосибирск',
               'Екатеринбург', 'Нижний Новгород', 'Краснодар', 'Самара',
               'Ростов-на-Дону', 'Уфа', 'Воронеж'])[origin_idx] AS origin_city,
        (ARRAY['Москва', 'Санкт-Петербург', 'Казань', 'Новосибирск',
               'Екатеринбург', 'Нижний Новгород', 'Краснодар', 'Самара',
               'Ростов-на-Дону', 'Уфа', 'Воронеж'])[dest_idx] AS dest_city,
        (180 + ((g * 149) % 1700))::numeric AS dist
    FROM (
        SELECT
            g,
            ((g - 1) / 10) + 1 AS origin_idx,
            CASE WHEN ((g - 1) % 10) + 1 >= ((g - 1) / 10) + 1
                 THEN ((g - 1) % 10) + 2
                 ELSE ((g - 1) % 10) + 1
            END AS dest_idx
        FROM generate_series(1, 110) AS g
    ) idx
) s;


INSERT INTO trucks (truck_id, plate_number, brand, payload_capacity_kg,
                    cargo_volume_m3, status, required_license_cat)
SELECT
    g,
    (ARRAY['А', 'Б', 'В', 'Г', 'Д', 'Е', 'Ж', 'З', 'И', 'К', 'Л', 'М'])[1 + (g % 12)]
        || lpad((100 + ((g * 37) % 900))::text, 3, '0')
        || (ARRAY['А', 'Б', 'В', 'Г', 'Д', 'Е', 'Ж', 'З', 'И', 'К', 'Л', 'М'])[1 + ((g * 5) % 12)]
        || (ARRAY['А', 'Б', 'В', 'Г', 'Д', 'Е', 'Ж', 'З', 'И', 'К', 'Л', 'М'])[1 + ((g * 7) % 12)]
        || (ARRAY['77', '97', '177', '196', '78'])[1 + (g % 5)],
    (ARRAY['КАМАЗ 5490', 'Volvo FH16', 'MAN TGX', 'DAF XF',
           'Scania R500', 'МАЗ 6523', 'КАМАЗ 6520', 'ГАЗон Next'])[1 + (g % 8)],
    CASE WHEN g % 10 = 0 THEN 35000
         WHEN g % 5 = 0 THEN 28000
         WHEN g % 3 = 0 THEN 22000
         ELSE 15000 + (g % 4) * 2500
    END,
    CASE WHEN g % 10 = 0 THEN 110
         WHEN g % 3 = 0 THEN 90
         ELSE 55 + (g % 4) * 10
    END,
    CASE WHEN g <= 10 THEN 'свободен'
         WHEN g % 10 = 8 THEN 'в рейсе'
         WHEN g % 10 = 9 THEN 'на обслуживании'
         ELSE 'свободен'
    END,
    CASE WHEN g % 10 = 0 THEN 'CE' ELSE 'C' END
FROM generate_series(1, 120) AS g;


INSERT INTO drivers (driver_id, full_name, experience_years, rating,
                     max_weekly_hours, current_weekly_hours)
SELECT
    g,
    (ARRAY['Иванов', 'Смирнов', 'Козлов', 'Волков', 'Соколов', 'Лебедев',
           'Морозов', 'Петров', 'Новиков', 'Федоров', 'Егоров', 'Макаров',
           'Андреев', 'Ковалев', 'Соловьев'])[1 + (g % 15)]
        || ' ' || (ARRAY['Александр', 'Дмитрий', 'Сергей', 'Андрей', 'Михаил',
                         'Иван', 'Павел', 'Николай', 'Владимир', 'Елена',
                         'Ольга', 'Анна'])[1 + (g % 12)]
        || ' ' || (ARRAY['Иванович', 'Сергеевич', 'Петрович', 'Владиславович',
                         'Александрович', 'Николаевич', 'Юрьевич', 'Михайлович',
                         'Владимирович', 'Алексеевна', 'Сергеевна', 'Павловна'])[1 + ((g / 7) % 12)],
    1 + ((g * 11) % 30),
    ROUND((3.6 + ((g * 11) % 14) * 0.1)::numeric, 2),
    CASE WHEN g % 10 = 0 THEN 44
         WHEN g % 10 = 5 THEN 36
         ELSE 40
    END,
    (g * 9) % 32
FROM generate_series(1, 120) AS g;


INSERT INTO driver_licenses (driver_id, category_code)
SELECT g, 'C' FROM generate_series(1, 120) AS g;

INSERT INTO driver_licenses (driver_id, category_code)
SELECT g, 'CE' FROM generate_series(1, 120) AS g WHERE g % 3 = 0;


INSERT INTO orders (order_id, client_id, tariff_id, pickup_address, delivery_address,
                    cargo_weight_kg, cargo_volume_m3, required_delivery_time,
                    is_urgent, status, created_at)
SELECT
    g,
    1 + (g % 120),
    1 + (g % 105),
    pickup_city || ', распределительный центр',
    delivery_city || ', распределительный центр',
    800 + ((g * 911) % 14000),
    CASE WHEN g <= 48 THEN 24::numeric ELSE 12 + ((g * 31) % 65) END,
    CASE WHEN order_status = 'доставлен'
              THEN CURRENT_TIMESTAMP - INTERVAL '1 day' * ((g % 20) + 1)
         WHEN order_status = 'отменен'
              THEN CURRENT_TIMESTAMP - INTERVAL '1 day' * ((g % 10) + 1)
         ELSE CURRENT_TIMESTAMP + INTERVAL '1 day' * (1 + (g % 14))
    END,
    (g % 4 = 0),
    order_status,
    CURRENT_TIMESTAMP - INTERVAL '1 day' * ((g * 17) % 90)
FROM (
    SELECT
        g,
        (ARRAY['Москва', 'Санкт-Петербург', 'Казань', 'Новосибирск',
               'Екатеринбург', 'Нижний Новгород', 'Краснодар', 'Самара',
               'Ростов-на-Дону', 'Уфа', 'Воронеж'])[origin_idx] AS pickup_city,
        (ARRAY['Москва', 'Санкт-Петербург', 'Казань', 'Новосибирск',
               'Екатеринбург', 'Нижний Новгород', 'Краснодар', 'Самара',
               'Ростов-на-Дону', 'Уфа', 'Воронеж'])[dest_idx] AS delivery_city,
        CASE WHEN g % 10 IN (0, 1, 2) THEN 'создан'
             WHEN g % 10 IN (3, 4) THEN 'распределен'
             WHEN g % 10 = 5 THEN 'в пути'
             WHEN g % 10 = 9 THEN 'отменен'
             ELSE 'доставлен'
        END AS order_status
    FROM (
        SELECT
            g,
            (((g - 1) % 110) / 10) + 1 AS origin_idx,
            CASE WHEN (((g - 1) % 110) % 10) + 1 >= (((g - 1) % 110) / 10) + 1
                 THEN (((g - 1) % 110) % 10) + 2
                 ELSE (((g - 1) % 110) % 10) + 1
            END AS dest_idx
        FROM generate_series(1, 700) AS g
    ) idx
) s;


INSERT INTO cargo_insurances (insurance_id, order_id, company_name,
                              coverage_amount, premium_cost, is_active)
SELECT
    g,
    g,
    (ARRAY['Ингосстрах', 'СОГАЗ', 'АльфаСтрахование',
           'Ресо-Гарантия', 'ВСК', 'Ренессанс'])[1 + (g % 6)],
    cov,
    ROUND(cov * 0.02, 2),
    (g % 10 <> 9)
FROM (
    SELECT
        g,
        (50000 + ((g * 7919) % 900000))::numeric AS cov
    FROM generate_series(1, 180) AS g
) s;


INSERT INTO warehouse_operations (operation_id, warehouse_id, order_id,
                                  arrival_time, departure_time, status)
SELECT
    g,
    warehouse_id,
    order_id,
    arrival,
    CASE WHEN op_status = 'убыл' THEN arrival + INTERVAL '2 days' END,
    op_status
FROM (
    SELECT
        g,
        CASE WHEN g <= 48 THEN 1 + ((g - 1) % 12)
             ELSE 13 + ((g * 7) % 98)
        END AS warehouse_id,
        CASE WHEN g <= 48 THEN g
             ELSE 49 + ((g - 49) % 212)
        END AS order_id,
        CURRENT_TIMESTAMP - INTERVAL '1 day' * ((g * 11) % 60)
            - INTERVAL '1 hour' * ((g * 5) % 20) AS arrival,
        CASE WHEN g <= 48 THEN 'на складе'
             WHEN g % 3 = 0 THEN 'на складе'
             ELSE 'убыл'
        END AS op_status
    FROM generate_series(1, 260) AS g
) s;


INSERT INTO trips (trip_id, route_id, truck_id, driver_id, start_time,
                   planned_end_time, actual_end_time, fuel_consumed_liters,
                   trip_status)
SELECT
    g,
    route_id,
    g,
    g,
    start_ts,
    start_ts + make_interval(mins => planned_min),
    start_ts + make_interval(mins => ROUND(planned_min * 1.1)::int),
    ROUND(dist * 0.32, 2),
    'завершен'
FROM (
    SELECT
        g,
        g AS route_id,
        CURRENT_TIMESTAMP - INTERVAL '1 day' * (5 + g)
            - INTERVAL '1 hour' * (g % 12) AS start_ts,
        (SELECT planned_duration_min FROM routes r WHERE r.route_id = g) AS planned_min,
        (SELECT distance_km FROM routes r WHERE r.route_id = g) AS dist
    FROM generate_series(1, 10) AS g
) s;

INSERT INTO trips (trip_id, route_id, truck_id, driver_id, start_time,
                   planned_end_time, actual_end_time, fuel_consumed_liters,
                   trip_status)
SELECT
    10 + g,
    route_id,
    truck_id,
    driver_id,
    start_ts,
    start_ts + make_interval(mins => planned_min),
    CASE WHEN trip_st = 'завершен'
         THEN start_ts + make_interval(mins => ROUND(planned_min * factor)::int)
    END,
    CASE WHEN trip_st = 'завершен' THEN ROUND(dist * 0.32, 2) END,
    trip_st
FROM (
    SELECT
        *,
        CASE WHEN route_id % 9 = 0 THEN 1.45
             WHEN g % 5 = 0 THEN 1.15
             ELSE 0.95 + (g % 10) * 0.02
        END AS factor,
        CASE WHEN g % 17 = 0 THEN 'отменен'
             WHEN (g % 60) < 2 THEN 'в пути'
             ELSE 'завершен'
        END AS trip_st
    FROM (
        SELECT
            g,
            1 + ((g * 31) % 110) AS route_id,
            11 + ((g * 37) % 110) AS truck_id,
            1 + ((g * 47) % 120) AS driver_id,
            CURRENT_TIMESTAMP - INTERVAL '1 day' * ((g * 13) % 60)
                - INTERVAL '1 hour' * ((g * 7) % 20) AS start_ts,
            (SELECT planned_duration_min FROM routes r WHERE r.route_id = 1 + ((g * 31) % 110)) AS planned_min,
            (SELECT distance_km FROM routes r WHERE r.route_id = 1 + ((g * 31) % 110)) AS dist
        FROM generate_series(1, 600) AS g
    ) raw
) s;


-- Демо для запроса 1 (водители с рейтингом > 4.5 и более чем 20 рейсами за последние 30 суток).
-- Три водителя с высоким рейтингом получают 22 / 26 / 31 завершённый рейс, равномерно
-- распределённые по последним ~28 суткам (даты считаются от CURRENT_TIMESTAMP, поэтому
-- результат не зависит от дня запуска).
INSERT INTO trips (trip_id, route_id, truck_id, driver_id, start_time,
                   planned_end_time, actual_end_time, fuel_consumed_liters, trip_status)
SELECT
    (SELECT MAX(trip_id) FROM trips) + ROW_NUMBER() OVER (ORDER BY d.driver_id, n),
    1 + ((d.driver_id * 5 + n) % 110),
    1 + ((d.driver_id + n) % 9),
    d.driver_id,
    st.start_ts,
    st.start_ts + make_interval(mins => r.planned_duration_min),
    st.start_ts + make_interval(mins => r.planned_duration_min),
    ROUND(r.distance_km * 0.32, 2),
    'завершен'
FROM (
    SELECT driver_id, (ARRAY[22, 26, 31])[rk] AS cnt
    FROM (
        SELECT driver_id, ROW_NUMBER() OVER (ORDER BY driver_id) AS rk
        FROM drivers WHERE rating > 4.5
    ) x
    WHERE rk <= 3
) d
CROSS JOIN LATERAL generate_series(1, d.cnt) AS n
JOIN routes r ON r.route_id = 1 + ((d.driver_id * 5 + n) % 110)
CROSS JOIN LATERAL (
    SELECT CURRENT_TIMESTAMP - make_interval(hours => 40 + (n * 620 / d.cnt)) AS start_ts
) st;


INSERT INTO trip_orders (trip_id, order_id, loaded_at, unloaded_at)
SELECT
    tr.trip_id,
    CASE WHEN tr.trip_id <= 10 THEN tr.trip_id
         ELSE 49 + ((tr.trip_id - 11) % 652)
    END,
    tr.start_time,
    tr.actual_end_time
FROM trips tr;


SELECT setval(pg_get_serial_sequence('clients', 'client_id'),
              (SELECT MAX(client_id) FROM clients));
SELECT setval(pg_get_serial_sequence('tariffs', 'tariff_id'),
              (SELECT MAX(tariff_id) FROM tariffs));
SELECT setval(pg_get_serial_sequence('warehouses', 'warehouse_id'),
              (SELECT MAX(warehouse_id) FROM warehouses));
SELECT setval(pg_get_serial_sequence('routes', 'route_id'),
              (SELECT MAX(route_id) FROM routes));
SELECT setval(pg_get_serial_sequence('trucks', 'truck_id'),
              (SELECT MAX(truck_id) FROM trucks));
SELECT setval(pg_get_serial_sequence('drivers', 'driver_id'),
              (SELECT MAX(driver_id) FROM drivers));
SELECT setval(pg_get_serial_sequence('orders', 'order_id'),
              (SELECT MAX(order_id) FROM orders));
SELECT setval(pg_get_serial_sequence('cargo_insurances', 'insurance_id'),
              (SELECT MAX(insurance_id) FROM cargo_insurances));
SELECT setval(pg_get_serial_sequence('warehouse_operations', 'operation_id'),
              (SELECT MAX(operation_id) FROM warehouse_operations));
SELECT setval(pg_get_serial_sequence('trips', 'trip_id'),
              (SELECT MAX(trip_id) FROM trips));

COMMIT;


DO $$
BEGIN
    RAISE NOTICE '═══════════════════════════════════════════';
    RAISE NOTICE 'ИНИЦИАЛИЗАЦИОННЫЕ ДАННЫЕ ЗАГРУЖЕНЫ:';
    RAISE NOTICE '  license_categories: %',   (SELECT count(*) FROM license_categories);
    RAISE NOTICE '  tariffs:            %',   (SELECT count(*) FROM tariffs);
    RAISE NOTICE '  clients:            %',   (SELECT count(*) FROM clients);
    RAISE NOTICE '  warehouses:         %',   (SELECT count(*) FROM warehouses);
    RAISE NOTICE '  routes:             %',   (SELECT count(*) FROM routes);
    RAISE NOTICE '  trucks:             %',   (SELECT count(*) FROM trucks);
    RAISE NOTICE '  drivers:            %',   (SELECT count(*) FROM drivers);
    RAISE NOTICE '  driver_licenses:    %',   (SELECT count(*) FROM driver_licenses);
    RAISE NOTICE '  orders:             %',   (SELECT count(*) FROM orders);
    RAISE NOTICE '  cargo_insurances:   %',   (SELECT count(*) FROM cargo_insurances);
    RAISE NOTICE '  warehouse_operations: %', (SELECT count(*) FROM warehouse_operations);
    RAISE NOTICE '  trips:              %',   (SELECT count(*) FROM trips);
    RAISE NOTICE '  trip_orders:        %',   (SELECT count(*) FROM trip_orders);
    RAISE NOTICE '═══════════════════════════════════════════';
END $$;
