-- Task 5 experiment step. Open this file, press F5 (no selection needed), record the result.
SET search_path = mbcore, public;

-- Was the covering index used? Record times_used and index_size.
SELECT relname AS table_name, indexrelname AS index_name, idx_scan AS times_used, pg_size_pretty(pg_relation_size(indexrelid)) AS index_size
FROM pg_stat_user_indexes WHERE schemaname = 'mbcore' AND indexrelname = 'exp_release_event_year_cov_ix';
