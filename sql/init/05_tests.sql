\echo ''
\echo '>>> Запуск автоматического набора тестов (tests/test_runner.sql)...'
\cd /tests
\i 'test_runner.sql'
\echo '<<< Тесты завершены, далее будет загружен файл 06_initial_data.sql'
