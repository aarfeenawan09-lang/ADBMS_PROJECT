-- Task 5 experiment step. Open this file, press F5 (no selection needed), record the result.
SET search_path = mbcore, public;

-- Experiment 4A: official albums per decade, normalised joins. Run twice. (Keep experiment indexes from 3C if they exist; note it.)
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
