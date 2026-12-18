\echo '========================================'
\echo '  LogiTrans SQL Test Suite'
\echo '========================================'
\echo ''
\echo 'Старт: ' || CURRENT_TIMESTAMP
\echo ''

\echo '>>> Шаг 1: Тестовые данные...'
\i 'test_data_setup.sql'
\echo ''

\echo '>>> Шаг 2: Тесты запросов...'
\i 'test_queries.sql'
\echo ''

\echo '>>> Шаг 3: Тесты представлений...'
\i 'test_views.sql'
\echo ''

\echo '>>> Шаг 4: Тесты процедур...'
\i 'test_procedures.sql'
\echo ''

\echo '========================================'
\echo '  ALL TESTS COMPLETE'
\echo '========================================'
\echo ''
\echo 'Финиш: ' || CURRENT_TIMESTAMP
