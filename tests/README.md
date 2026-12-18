# LogiTrans — SQL Test Suite

## Описание

Набор SQL-тестов для логистической компании LogiTrans. Тесты покрывают:
- Запросы (queries)
- Представления (views)
- Хранимые процедуры (procedures)

## Структура

| Файл | Назначение |
|------|-----------|
| `test_data_setup.sql` | Подготовка тестовых данных |
| `test_queries.sql` | Тесты для SQL-запросов (01 — водители, 03 — маршруты) |
| `test_views.sql` | Тесты для представлений (v_route_efficiency, v_driver_workload, v_optimal_order_truck_assignment) |
| `test_procedures.sql` | Тесты для хранимых процедур (sp_auto_plan_routes) |
| `test_runner.sql` | Главный скрипт-оркестратор: запускает все тесты по порядку |

## Запуск

### Вариант 1: psql

```bash
psql -U postgres -d logitrans_db -f tests/test_runner.sql
```

### Вариант 2: Docker

```bash
cat tests\test_runner.sql | docker exec -i logitrans_postgres psql -U postgres -d logitrans_db
```

### Вариант 3: По отдельности

```bash
psql -U postgres -d logitrans_db -f tests/test_data_setup.sql
psql -U postgres -d logitrans_db -f tests/test_queries.sql
psql -U postgres -d logitrans_db -f tests/test_views.sql
psql -U postgres -d logitrans_db -f tests/test_procedures.sql
```

## Формат тестов

Тесты используют `DO $$ ... $$ LANGUAGE plpgsql` блоки для программной проверки результатов с `RAISE NOTICE`.

Каждый тест возвращает `[PASSED]` или `[FAILED]`.
