-- Equivalence check for Experiment 1: the rewrite (1B) and the materialised view (1D) must return the same rows as the original Q14.
-- Expected: all four "only_in" columns = 0.
SET search_path = mbcore, public;
WITH a AS (
  WITH per_country AS (
    SELECT (e.year / 10) * 10 AS decade, a.name AS country, count(*) AS release_events
    FROM mbcore.release_event e JOIN mbcore.area a ON a.area_id = e.country_area_id
    WHERE e.year BETWEEN 1970 AND 2019 GROUP BY (e.year / 10) * 10, a.name),
  ranked AS (SELECT decade, country, release_events,
                    ROW_NUMBER() OVER (PARTITION BY decade ORDER BY release_events DESC) AS rn FROM per_country)
  SELECT decade, rn::int AS rn, country, release_events FROM ranked WHERE rn <= 5),
b AS (
  WITH per_country AS (
    SELECT (e.year / 10) * 10 AS decade, e.country_area_id, count(*) AS release_events
    FROM mbcore.release_event e
    WHERE e.year BETWEEN 1970 AND 2019 AND e.country_area_id IS NOT NULL
    GROUP BY (e.year / 10) * 10, e.country_area_id),
  ranked AS (SELECT pc.decade, a.name AS country, pc.release_events,
                    ROW_NUMBER() OVER (PARTITION BY pc.decade ORDER BY pc.release_events DESC) AS rn
             FROM per_country pc JOIN mbcore.area a ON a.area_id = pc.country_area_id)
  SELECT decade, rn::int AS rn, country, release_events FROM ranked WHERE rn <= 5),
c AS (
  WITH ranked AS (SELECT m.decade, a.name AS country, m.release_events,
                         ROW_NUMBER() OVER (PARTITION BY m.decade ORDER BY m.release_events DESC) AS rn
                  FROM mbcore.mv_events_decade_country m JOIN mbcore.area a ON a.area_id = m.country_area_id
                  WHERE m.decade BETWEEN 1970 AND 2010)
  SELECT decade, rn::int AS rn, country, release_events FROM ranked WHERE rn <= 5)
SELECT (SELECT count(*) FROM a) AS rows_original,
       (SELECT count(*) FROM (SELECT * FROM a EXCEPT SELECT * FROM b) x) AS only_in_original_vs_rewrite,
       (SELECT count(*) FROM (SELECT * FROM b EXCEPT SELECT * FROM a) y) AS only_in_rewrite,
       (SELECT count(*) FROM (SELECT * FROM a EXCEPT SELECT * FROM c) z) AS only_in_original_vs_mv,
       (SELECT count(*) FROM (SELECT * FROM c EXCEPT SELECT * FROM a) w) AS only_in_mv;
