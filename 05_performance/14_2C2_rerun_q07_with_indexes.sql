-- Task 5 experiment step. Open this file, press F5 (no selection needed), record the result.
SET search_path = mbcore, public;

-- Experiment 2C step 2: ORIGINAL Q07 again, with the indexes. Run twice.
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
