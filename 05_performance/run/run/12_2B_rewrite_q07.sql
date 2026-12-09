-- Task 5 experiment step. Open this file, press F5 (no selection needed), record the result.
SET search_path = mbcore, public;

-- Experiment 2B: Q07 rewritten. Run twice.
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
