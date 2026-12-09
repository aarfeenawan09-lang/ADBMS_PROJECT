-- Task 5 experiment step. Open this file, press F5 (no selection needed), record the result.
SET search_path = mbcore, public;

-- Experiment 1D step 1: build the materialised view. Record how long this takes (the cost of the technique).
CREATE MATERIALIZED VIEW mbcore.mv_events_decade_country AS
SELECT (year / 10) * 10 AS decade, country_area_id, count(*) AS release_events
FROM mbcore.release_event
WHERE year IS NOT NULL AND country_area_id IS NOT NULL
GROUP BY (year / 10) * 10, country_area_id;
CREATE INDEX exp_mv_decade_ix ON mbcore.mv_events_decade_country (decade, release_events DESC);
ANALYZE mbcore.mv_events_decade_country;
