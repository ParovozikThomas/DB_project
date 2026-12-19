# LogiTrans — БД логистической компании

Проект реляционной базы данных на **PostgreSQL 17** для управления перевозками: клиенты, заказы, водители, грузовики, маршруты, склады и рейсы.

## Структура

```
sql/
├── init/            # Инициализация (выполняются автоматически при первом старте)
│   ├── 01_schema.sql        # 13 таблиц (clients, drivers, trucks, routes, orders, trips, ...)
│   ├── 02_views.sql         # 3 представления (эффективность маршрутов, нагрузка водителей, подбор грузовика)
│   ├── 03_procedures.sql    # 2 хранимые процедуры (проверка назначения рейса, автопланирование)
│   ├── 04_indexes.sql       # индексы под частые запросы
│   ├── 05_tests.sql         # запуск тестов при инициализации
│   └── 06_initial_data.sql  # тестовые/стартовые данные
└── queries/         # аналитические запросы
    ├── 01_drivers_excellent_performance.sql     # водители с рейтингом > 4.5 и их рейсы
    ├── 02_trucks_idle_over_3_days.sql           # грузовики без рейсов более 3 дней
    ├── 03_routes_exceeding_time.sql             # маршруты с превышением планового времени
    └── 04_warehouses_overfilled_90_percent.sql  # склады, заполненные на 90%+
tests/              # автотесты (запросы, представления, процедуры)
```

## Быстрый старт

```bash
docker compose up -d
```

При первом запуске автоматически создадутся схема, представления, процедуры, индексы, прогонятся тесты и загрузятся стартовые данные.

| Сервис   | Адрес                    | Логин / Пароль          |
|----------|--------------------------|-------------------------|
| Postgres | `localhost:5432`         | `postgres` / `1234`     |
| pgAdmin  | http://localhost:5050    | `admin@logitrans.com` / `1234` |

Переменные окружения (`DB_NAME`, `DB_USER`, `DB_PASSWORD`, `PGADMIN_*`) можно переопределить в `.env`.

## Запуск запросов и тестов

```bash
docker compose exec logitrans-db psql -U postgres -d logitrans_db -f /queries/01_drivers_excellent_performance.sql
docker compose exec logitrans-db psql -U postgres -d logitrans_db -f /tests/test_runner.sql
```
