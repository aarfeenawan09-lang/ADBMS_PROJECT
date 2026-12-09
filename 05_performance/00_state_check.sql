-- Task 5 experiment step. Open this file, press F5 (no selection needed), record the result.
SET search_path = mbcore, public;

-- Expected result: 0
SELECT count(*) AS planned_indexes_present FROM pg_indexes WHERE schemaname = 'mbcore' AND indexname LIKE '%\_ix';
