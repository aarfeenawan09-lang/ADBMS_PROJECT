-- Equivalence check for Experiment 3: rewrite (3B) vs original Q09 (takes about 2 minutes). Expected: both "only_in" columns = 0.
SET search_path = mbcore, public;
WITH a AS (
  SELECT artist_type, name, releases::numeric AS releases, rank_in_type::int AS rank_in_type FROM (
    SELECT artist_type, name, releases, DENSE_RANK() OVER (PARTITION BY artist_type ORDER BY releases DESC) AS rank_in_type FROM (
      SELECT a.artist_id, a.name, COALESCE(t.name, '(no type)') AS artist_type, count(DISTINCT r.release_id) AS releases
      FROM mbcore.artist a JOIN mbcore.artist_credit_name acn ON acn.artist_id = a.artist_id
      JOIN mbcore.release r ON r.artist_credit_id = acn.artist_credit_id
      LEFT JOIN mbcore.artist_type t ON t.artist_type_id = a.artist_type_id
      WHERE a.name NOT IN ('Various Artists', '[unknown]', '[no artist]', '[anonymous]', '[traditional]')
      GROUP BY a.artist_id, a.name, t.name) per_artist) ranked
  WHERE rank_in_type <= 3),
b AS (
  WITH credit_releases AS (SELECT artist_credit_id, count(*) AS releases FROM mbcore.release GROUP BY artist_credit_id),
  per_artist AS (
    SELECT a.artist_id, a.name, COALESCE(t.name, '(no type)') AS artist_type, sum(cr.releases) AS releases
    FROM mbcore.artist a
    -- FIX: one row per artist per credit, so releases are not counted twice
    JOIN (SELECT DISTINCT artist_id, artist_credit_id FROM mbcore.artist_credit_name) acn ON acn.artist_id = a.artist_id
    JOIN credit_releases cr ON cr.artist_credit_id = acn.artist_credit_id
    LEFT JOIN mbcore.artist_type t ON t.artist_type_id = a.artist_type_id
    WHERE a.name NOT IN ('Various Artists', '[unknown]', '[no artist]', '[anonymous]', '[traditional]')
    GROUP BY a.artist_id, a.name, t.name)
  SELECT artist_type, name, releases::numeric AS releases, rank_in_type::int AS rank_in_type
    FROM (SELECT artist_type, name, releases, DENSE_RANK() OVER (PARTITION BY artist_type ORDER BY releases DESC) AS rank_in_type FROM per_artist) x
  WHERE rank_in_type <= 3)
SELECT (SELECT count(*) FROM a) AS rows_original, (SELECT count(*) FROM b) AS rows_rewrite,
       (SELECT count(*) FROM (SELECT * FROM a EXCEPT SELECT * FROM b) x) AS only_in_original,
       (SELECT count(*) FROM (SELECT * FROM b EXCEPT SELECT * FROM a) y) AS only_in_rewrite;