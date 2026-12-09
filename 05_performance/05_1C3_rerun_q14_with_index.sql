-- Task 5 experiment step. Open this file, press F5 (no selection needed), record the result.
SET search_path = mbcore, public;

-- Experiment 1C step 3: the ORIGINAL Q14 again, now with the index. Run twice, record the second run.
EXPLAIN (ANALYZE, BUFFERS)
WITH per_country AS (
  SELECT (e.year / 10) * 10 AS decade, a.name AS country, count(*) AS release_events
  FROM mbcore.release_event e
  JOIN mbcore.area a ON a.area_id = e.country_area_id
  WHERE e.year BETWEEN 1970 AND 2019
  GROUP BY (e.year / 10) * 10, a.name),
ranked AS (
  SELECT decade, country, release_events,
         ROW_NUMBER() OVER (PARTITION BY decade ORDER BY release_events DESC) AS rn
  FROM per_country)
SELECT decade, rn, country, release_events FROM ranked WHERE rn <= 5 ORDER BY decade, rn;
