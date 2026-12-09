-- Task 5 experiment step. Open this file, press F5 (no selection needed), record the result.
SET search_path = mbcore, public;

-- Experiment 3C step 2: ORIGINAL Q09 again, with the indexes. Run twice.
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
