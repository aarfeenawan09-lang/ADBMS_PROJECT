-- Task 5 experiment step. Open this file, press F5 (no selection needed), record the result.
SET search_path = mbcore, public;

-- Experiment 4B: same question on release_summary. Run twice.
EXPLAIN (ANALYZE, BUFFERS)
SELECT decade, count(*) AS releases
FROM mbcore.v_release_decade
WHERE primary_type = 'Album' AND status = 'Official' AND decade BETWEEN 1960 AND 2020
GROUP BY decade
ORDER BY decade;
