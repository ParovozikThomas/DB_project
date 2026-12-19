\echo '========================================'
\echo '  TEST SUITE: PROCEDURE 1'
\echo '========================================'

DO $$
DECLARE v_can BOOLEAN; v_res TEXT;
BEGIN
    CALL sp_check_trip_assignment(1, 1, 1, 1, v_can, v_res);
    IF v_can AND v_res LIKE '%можно назначить%' THEN
        RAISE NOTICE '[PASSED] №1: свободный грузовик, легкий груз, права есть, часы в норме — можно назначить';
    ELSE
        RAISE NOTICE '[FAILED] №1: ожидалось «можно назначить», получено: %', v_res;
    END IF;
END $$;

DO $$
DECLARE v_can BOOLEAN; v_res TEXT;
BEGIN
    CALL sp_check_trip_assignment(1, 3, 1, 1, v_can, v_res);
    IF NOT v_can AND v_res LIKE '%не свободен%' THEN
        RAISE NOTICE '[PASSED] №1: грузовик В333ВВ77 уже в рейсе — отказ';
    ELSE
        RAISE NOTICE '[FAILED] №1: ожидался отказ по статусу грузовика, получено: %', v_res;
    END IF;
END $$;

DO $$
DECLARE v_can BOOLEAN; v_res TEXT;
BEGIN
    CALL sp_check_trip_assignment(1, 1, 2, 1, v_can, v_res);
    IF NOT v_can AND v_res LIKE '%грузоподъёмность%' THEN
        RAISE NOTICE '[PASSED] №1: заказ 2 весит 25000 кг при грузоподъемности 20000 кг — отказ';
    ELSE
        RAISE NOTICE '[FAILED] №1: ожидался отказ по грузоподъемности, получено: %', v_res;
    END IF;
END $$;

DO $$
DECLARE v_can BOOLEAN; v_res TEXT;
BEGIN
    CALL sp_check_trip_assignment(3, 1, 1, 1, v_can, v_res);
    IF NOT v_can AND v_res LIKE '%категории прав%' THEN
        RAISE NOTICE '[PASSED] №1: у водителя 3 только категория B, а нужна C — отказ';
    ELSE
        RAISE NOTICE '[FAILED] №1: ожидался отказ по категории прав, получено: %', v_res;
    END IF;
END $$;

DO $$
DECLARE v_can BOOLEAN; v_res TEXT;
BEGIN
    CALL sp_check_trip_assignment(2, 1, 1, 1, v_can, v_res);
    IF NOT v_can AND v_res LIKE '%рабочих часов%' THEN
        RAISE NOTICE '[PASSED] №1: водитель 2 уже отработал 39 из 40 часов, рейс 8 часов не влезает — отказ';
    ELSE
        RAISE NOTICE '[FAILED] №1: ожидался отказ по рабочим часам, получено: %', v_res;
    END IF;
END $$;

\echo ''
\echo '========================================'
\echo '  PROCEDURE 1 TEST SUITE COMPLETE'
\echo '========================================'
\echo ''