-- Equivalence check for Experiment 4. WARNING: runs the slow normalised query again (about 11 minutes).
-- Compared on decades 1960-2010 only, because the original 4A stops at year 2020 while 4B counts the whole 2020s.
SET search_path = mbcore, public;
WITH a AS (
  SELECT (ev.first_year / 10) * 10 AS decade, count(*) AS releases
  FROM mbcore.release r
  JOIN mbcore.release_group rg ON rg.release_group_id = r.release_group_id
  JOIN mbcore.release_group_primary_type pt ON pt.primary_type_id = rg.primary_type_id AND pt.name = 'Album'
  JOIN mbcore.release_status st ON st.release_status_id = r.release_status_id AND st.name = 'Official'
  JOIN (SELECT release_id, min(year) AS first_year FROM mbcore.release_event GROUP BY release_id) ev ON ev.release_id = r.release_id
  WHERE ev.first_year BETWEEN 1960 AND 2019
  GROUP BY (ev.first_year / 10) * 10),
b AS (
  SELECT decade, count(*) AS releases FROM mbcore.v_release_decade
  WHERE primary_type = 'Album' AND status = 'Official' AND decade BETWEEN 1960 AND 2010 GROUP BY decade)
SELECT (SELECT count(*) FROM (SELECT * FROM a EXCEPT SELECT * FROM b) x) AS only_in_normalised,
       (SELECT count(*) FROM (SELECT * FROM b EXCEPT SELECT * FROM a) y) AS only_in_summary;
