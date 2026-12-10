-- Equivalence check for Experiment 2: rewrite (2B) vs original Q07. Expected: both "only_in" columns = 0.
SET search_path = mbcore, public;
WITH a AS (
  WITH label_counts AS (
    SELECT l.label_id, l.name AS label, a.name AS country, count(*) AS releases
    FROM mbcore.release_label rl JOIN mbcore.label l ON l.label_id = rl.label_id
    JOIN mbcore.area a ON a.area_id = l.area_id AND a.is_country
    GROUP BY l.label_id, l.name, a.name),
  ranked AS (SELECT country, label, releases, RANK() OVER (PARTITION BY country ORDER BY releases DESC) AS rnk FROM label_counts)
  SELECT country, rnk::int AS rnk, label, releases FROM ranked
  WHERE rnk <= 3 AND country IN (SELECT country FROM label_counts GROUP BY country ORDER BY sum(releases) DESC LIMIT 10)),
b AS (
  WITH per_label AS (SELECT label_id, count(*) AS releases FROM mbcore.release_label WHERE label_id IS NOT NULL GROUP BY label_id),
  label_counts AS (
    SELECT l.label_id, l.name AS label, a.name AS country, pl.releases
    FROM per_label pl JOIN mbcore.label l ON l.label_id = pl.label_id
    JOIN mbcore.area a ON a.area_id = l.area_id AND a.is_country),
  top_countries AS (SELECT country FROM label_counts GROUP BY country ORDER BY sum(releases) DESC LIMIT 10),
  ranked AS (SELECT country, label, releases, RANK() OVER (PARTITION BY country ORDER BY releases DESC) AS rnk
             FROM label_counts WHERE country IN (SELECT country FROM top_countries))
  SELECT country, rnk::int AS rnk, label, releases FROM ranked WHERE rnk <= 3)
SELECT (SELECT count(*) FROM a) AS rows_original, (SELECT count(*) FROM b) AS rows_rewrite,
       (SELECT count(*) FROM (SELECT * FROM a EXCEPT SELECT * FROM b) x) AS only_in_original,
       (SELECT count(*) FROM (SELECT * FROM b EXCEPT SELECT * FROM a) y) AS only_in_rewrite;
