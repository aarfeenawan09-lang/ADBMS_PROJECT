-- Task 5 experiment step. Open this file, press F5 (no selection needed), record the result.
SET search_path = mbcore, public;

-- Experiment 1D step 3: Q14 answered from the materialised view. Run twice.
EXPLAIN (ANALYZE, BUFFERS)
WITH ranked AS (
  SELECT m.decade, a.name AS country, m.release_events,
         ROW_NUMBER() OVER (PARTITION BY m.decade ORDER BY m.release_events DESC) AS rn
  FROM mbcore.mv_events_decade_country m
  JOIN mbcore.area a ON a.area_id = m.country_area_id
  WHERE m.decade BETWEEN 1970 AND 2010)
SELECT decade, rn, country, release_events FROM ranked WHERE rn <= 5 ORDER BY decade, rn;
