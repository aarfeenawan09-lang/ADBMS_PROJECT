-- Task 5: performance experiments (run in pgAdmin Query Tool, ONE block at a time: select ONLY that block, then press F5)
-- Never press F5 with nothing selected: pgAdmin would run the whole file as one transaction, and VACUUM fails inside it.
-- Rules for fair measurement:
--   * Start from the current state: no "_ix" indexes exist yet (check below). Do NOT run mbcore_indexes.sql before this.
--   * Run each EXPLAIN twice and record the second run (warm cache). Copy the plan text into 05_performance/plans/<name>.txt
--   * Record: Execution Time (ms), Planning Time, the scan types (Seq Scan / Index Scan / Index Only Scan), rows removed, shared read/hit buffers.
SET search_path = mbcore, public;

-- 0. State check: must return 0
SELECT count(*) AS planned_indexes_present FROM pg_indexes WHERE schemaname = 'mbcore' AND indexname LIKE '%\_ix';

-- ===================================================================================
-- EXPERIMENT 1  Query Q14 (top 5 countries per decade). Baseline measured in pgAdmin: 6 min 17 s
-- ===================================================================================
-- 1A BEFORE (baseline)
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

-- 1B TECHNIQUE: query rewrite (aggregate on country id first, join the 258 country rows afterwards)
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

-- 1C TECHNIQUE: covering index, then re-run the ORIGINAL query (1A text) and compare
-- 1C-1: select ONLY the next line and press F5
CREATE INDEX exp_release_event_year_cov_ix ON mbcore.release_event (year) INCLUDE (country_area_id);
-- 1C-2: select ONLY the next line and press F5 (VACUUM cannot run together with other statements in pgAdmin)
VACUUM (ANALYZE) mbcore.release_event;
-- 1C-3: now re-run block 1A and record it as "1C index"

-- 1D TECHNIQUE: materialised view of the aggregate, queried instead of the 13.9M-row table
CREATE MATERIALIZED VIEW mbcore.mv_events_decade_country AS
SELECT (year / 10) * 10 AS decade, country_area_id, count(*) AS release_events
FROM mbcore.release_event
WHERE year IS NOT NULL AND country_area_id IS NOT NULL
GROUP BY (year / 10) * 10, country_area_id;
CREATE INDEX exp_mv_decade_ix ON mbcore.mv_events_decade_country (decade, release_events DESC);
ANALYZE mbcore.mv_events_decade_country;

EXPLAIN (ANALYZE, BUFFERS)
WITH ranked AS (
  SELECT m.decade, a.name AS country, m.release_events,
         ROW_NUMBER() OVER (PARTITION BY m.decade ORDER BY m.release_events DESC) AS rn
  FROM mbcore.mv_events_decade_country m
  JOIN mbcore.area a ON a.area_id = m.country_area_id
  WHERE m.decade BETWEEN 1970 AND 2010)
SELECT decade, rn, country, release_events FROM ranked WHERE rn <= 5 ORDER BY decade, rn;
-- also record: how long CREATE MATERIALIZED VIEW took (the cost of the technique) and its size:
SELECT pg_size_pretty(pg_total_relation_size('mbcore.mv_events_decade_country')) AS mv_size;

-- ===================================================================================
-- EXPERIMENT 2  Query Q07 (top 3 labels per country)
-- ===================================================================================
-- 2A BEFORE (baseline)
EXPLAIN (ANALYZE, BUFFERS)
WITH label_counts AS (
  SELECT l.label_id, l.name AS label, a.name AS country, count(*) AS releases
  FROM mbcore.release_label rl
  JOIN mbcore.label l ON l.label_id = rl.label_id
  JOIN mbcore.area  a ON a.area_id = l.area_id AND a.is_country
  GROUP BY l.label_id, l.name, a.name),
ranked AS (
  SELECT country, label, releases, RANK() OVER (PARTITION BY country ORDER BY releases DESC) AS rnk
  FROM label_counts)
SELECT country, rnk, label, releases FROM ranked
WHERE rnk <= 3 AND country IN (SELECT country FROM label_counts GROUP BY country ORDER BY sum(releases) DESC LIMIT 10)
ORDER BY country, rnk;

-- 2B TECHNIQUE: query rewrite (count per label_id first, join afterwards, label_counts scanned once)
EXPLAIN (ANALYZE, BUFFERS)
WITH per_label AS (
  SELECT label_id, count(*) AS releases FROM mbcore.release_label WHERE label_id IS NOT NULL GROUP BY label_id),
label_counts AS (
  SELECT l.label_id, l.name AS label, a.name AS country, pl.releases
  FROM per_label pl
  JOIN mbcore.label l ON l.label_id = pl.label_id
  JOIN mbcore.area  a ON a.area_id = l.area_id AND a.is_country),
top_countries AS (
  SELECT country FROM label_counts GROUP BY country ORDER BY sum(releases) DESC LIMIT 10),
ranked AS (
  SELECT country, label, releases, RANK() OVER (PARTITION BY country ORDER BY releases DESC) AS rnk
  FROM label_counts WHERE country IN (SELECT country FROM top_countries))
SELECT country, rnk, label, releases FROM ranked WHERE rnk <= 3 ORDER BY country, rnk;

-- 2C TECHNIQUE: indexes on the join keys, then re-run 2A
CREATE INDEX exp_release_label_label_ix ON mbcore.release_label (label_id);
CREATE INDEX exp_label_area_ix ON mbcore.label (area_id);
ANALYZE mbcore.release_label; ANALYZE mbcore.label;
-- now re-run block 2A and record it as "2C index"

-- ===================================================================================
-- EXPERIMENT 3  Query Q09 (most prolific artists per type)
-- ===================================================================================
-- 3A BEFORE (baseline)
EXPLAIN (ANALYZE, BUFFERS)
SELECT artist_type, name, releases, rank_in_type
FROM (
  SELECT artist_type, name, releases,
         DENSE_RANK() OVER (PARTITION BY artist_type ORDER BY releases DESC) AS rank_in_type
  FROM (
    SELECT a.artist_id, a.name, COALESCE(t.name, '(no type)') AS artist_type,
           count(DISTINCT r.release_id) AS releases
    FROM mbcore.artist a
    JOIN mbcore.artist_credit_name acn ON acn.artist_id = a.artist_id
    JOIN mbcore.release r ON r.artist_credit_id = acn.artist_credit_id
    LEFT JOIN mbcore.artist_type t ON t.artist_type_id = a.artist_type_id
    WHERE a.name NOT IN ('Various Artists', '[unknown]', '[no artist]', '[anonymous]', '[traditional]')
    GROUP BY a.artist_id, a.name, t.name) per_artist) ranked
WHERE rank_in_type <= 3
ORDER BY artist_type, rank_in_type, releases DESC;

-- 3B TECHNIQUE: query rewrite (count releases once per credit, no COUNT(DISTINCT) over the big join)
EXPLAIN (ANALYZE, BUFFERS)
WITH credit_releases AS (
  SELECT artist_credit_id, count(*) AS releases FROM mbcore.release GROUP BY artist_credit_id),
per_artist AS (
  SELECT a.artist_id, a.name, COALESCE(t.name, '(no type)') AS artist_type, sum(cr.releases) AS releases
  FROM mbcore.artist a
  JOIN mbcore.artist_credit_name acn ON acn.artist_id = a.artist_id
  JOIN credit_releases cr ON cr.artist_credit_id = acn.artist_credit_id
  LEFT JOIN mbcore.artist_type t ON t.artist_type_id = a.artist_type_id
  WHERE a.name NOT IN ('Various Artists', '[unknown]', '[no artist]', '[anonymous]', '[traditional]')
  GROUP BY a.artist_id, a.name, t.name)
SELECT artist_type, name, releases, rank_in_type
FROM (SELECT artist_type, name, releases,
             DENSE_RANK() OVER (PARTITION BY artist_type ORDER BY releases DESC) AS rank_in_type
      FROM per_artist) x
WHERE rank_in_type <= 3
ORDER BY artist_type, rank_in_type, releases DESC;

-- 3C TECHNIQUE: indexes on the join keys, then re-run 3A
CREATE INDEX exp_release_credit_ix ON mbcore.release (artist_credit_id);
CREATE INDEX exp_acn_artist_ix ON mbcore.artist_credit_name (artist_id);
ANALYZE mbcore.release; ANALYZE mbcore.artist_credit_name;
-- now re-run block 3A and record it as "3C index"

-- ===================================================================================
-- EXPERIMENT 4  Justify the denormalised release_summary (Task 2 promise)
-- Question: official albums per decade, 1960-2020
-- ===================================================================================
-- 4A NORMALISED joins
EXPLAIN (ANALYZE, BUFFERS)
SELECT (ev.first_year / 10) * 10 AS decade, count(*) AS releases
FROM mbcore.release r
JOIN mbcore.release_group rg ON rg.release_group_id = r.release_group_id
JOIN mbcore.release_group_primary_type pt ON pt.primary_type_id = rg.primary_type_id AND pt.name = 'Album'
JOIN mbcore.release_status st ON st.release_status_id = r.release_status_id AND st.name = 'Official'
JOIN (SELECT release_id, min(year) AS first_year FROM mbcore.release_event GROUP BY release_id) ev
  ON ev.release_id = r.release_id
WHERE ev.first_year BETWEEN 1960 AND 2020
GROUP BY (ev.first_year / 10) * 10
ORDER BY decade;

-- 4B DENORMALISED release_summary
EXPLAIN (ANALYZE, BUFFERS)
SELECT decade, count(*) AS releases
FROM mbcore.v_release_decade
WHERE primary_type = 'Album' AND status = 'Official' AND decade BETWEEN 1960 AND 2020
GROUP BY decade
ORDER BY decade;

-- ===================================================================================
-- After measuring: which experimental indexes were actually used?
-- ===================================================================================
SELECT relname AS table_name, indexrelname AS index_name, idx_scan AS times_used,
       pg_size_pretty(pg_relation_size(indexrelid)) AS index_size
FROM pg_stat_user_indexes
WHERE schemaname = 'mbcore' AND indexrelname LIKE 'exp\_%'
ORDER BY relname;
-- Drop an experimental index that did not help (report it as evidence), for example:
-- DROP INDEX mbcore.exp_release_event_year_cov_ix;
