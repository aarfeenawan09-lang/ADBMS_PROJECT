-- Task 5 experiment step. Open this file, press F5 (no selection needed), record the result.
SET search_path = mbcore, public;

-- Record the size of the materialised view.
SELECT pg_size_pretty(pg_total_relation_size('mbcore.mv_events_decade_country')) AS mv_size;
