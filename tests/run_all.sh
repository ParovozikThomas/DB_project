#!/usr/bin/env bash
# Прогон всех тестов и итоговая сводка: ./tests/run_all.sh [имя_БД]
# Требует psql в PATH и доступ к БД (PGHOST/PGUSER/PGPASSWORD при необходимости).
# Внимание: тесты очищают данные таблиц - запускайте на пустой/учебной БД
# (на docker-стенде: docker compose exec logitrans-db bash /tests/run_all.sh logitrans_db).
DB=${1:-logitrans_db}
cd "$(dirname "$0")"
OUT=$(psql -q -d "$DB" -f test_runner.sql 2>&1)
echo "$OUT" | grep -E "\[(PASSED|FAILED|WARNING|INFO)\]|ERROR"
P=$(echo "$OUT" | grep -c "\[PASSED\]"); F=$(echo "$OUT" | grep -c "\[FAILED\]"); E=$(echo "$OUT" | grep -c "ERROR")
echo "ИТОГО: PASSED=$P FAILED=$F ERRORS=$E"
[ "$F" -eq 0 ] && [ "$E" -eq 0 ]
