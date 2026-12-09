-- Task 5 experiment step. Open this file, press F5 (no selection needed), record the result.
SET search_path = mbcore, public;

-- Experiment 1B: Q14 rewritten (aggregate by country id, then join). Run twice.
EXPLAIN (ANALYZE, BUFFERS)
WITH per_country AS (
  SELECT (e.year / 10) * 10 AS decade, e.country_area_id, count(*) AS release_events
  FROM mbcore.release_event e
  WHERE e.year BETWEEN 1970 AND 2019 AND e.country_area_id IS NOT NULL
  GROUP BY (e.year / 10) * 10, e.country_area_id),
ranked AS (
  SELECT pc.decade, a.name AS country, pc.release_events,
         ROW_NUMBER() OVER (PARTITION BY pc.decade ORDER BY pc.release_events DESC) AS rn
  FROM per_country pc JOIN mbcore.area a ON a.area_id = pc.country_area_id)
SELECT decade, rn, country, release_events FROM ranked WHERE rn <= 5 ORDER BY decade, rn;
