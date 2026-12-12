-- 01_missing
SELECT 'Release: no release event (date or country)', round(100.0 * count(*) FILTER (WHERE e.release_id IS NULL) / count(*), 1) FROM mbcore.release r LEFT JOIN (SELECT DISTINCT release_id FROM mbcore.release_event) e USING (release_id) UNION ALL SELECT 'Release: no status', round(100.0 * count(*) FILTER (WHERE release_status_id IS NULL) / count(*), 1) FROM mbcore.release UNION ALL SELECT 'Release group: no type', round(100.0 * count(*) FILTER (WHERE primary_type_id IS NULL) / count(*), 1) FROM mbcore.release_group UNION ALL SELECT 'Artist: no type', round(100.0 * count(*) FILTER (WHERE artist_type_id IS NULL) / count(*), 1) FROM mbcore.artist UNION ALL SELECT 'Label: no area', round(100.0 * count(*) FILTER (WHERE area_id IS NULL) / count(*), 1) FROM mbcore.label UNION ALL SELECT 'Release event: no country', round(100.0 * count(*) FILTER (WHERE country_area_id IS NULL) / count(*), 1) FROM mbcore.release_event UNION ALL SELECT 'Release event: no year', round(100.0 * count(*) FILTER (WHERE year IS NULL) / count(*), 1) FROM mbcore.release_event UNION ALL SELECT 'Release-label link: no label', round(100.0 * count(*) FILTER (WHERE label_id IS NULL) / count(*), 1) FROM mbcore.release_label ORDER BY 2 DESC;

-- 02_per_year
SELECT first_year, count(*) FROM (
     SELECT e.release_id, min(e.year) AS first_year FROM mbcore.release_event e
     JOIN mbcore.release r ON r.release_id = e.release_id
     JOIN mbcore.release_status s ON s.release_status_id = r.release_status_id AND s.name = 'Official'
     GROUP BY e.release_id) x
   WHERE first_year BETWEEN 1960 AND 2025 GROUP BY first_year ORDER BY first_year;

-- 03_countries
SELECT a.name, count(*) FROM mbcore.release_event e
   JOIN mbcore.area a ON a.area_id = e.country_area_id AND a.is_country
   WHERE a.name NOT IN ('[Worldwide]', 'Europe')
   GROUP BY a.area_id, a.name ORDER BY 2 DESC LIMIT 15;

-- 03b_non_country
SELECT count(*) FILTER (WHERE a.name IN ('[Worldwide]', 'Europe')), count(*)
   FROM mbcore.release_event e JOIN mbcore.area a ON a.area_id = e.country_area_id;

-- 04_country_decade
WITH top AS (SELECT e.country_area_id AS id FROM mbcore.release_event e
     JOIN mbcore.area a ON a.area_id = e.country_area_id AND a.is_country
     WHERE a.name NOT IN ('[Worldwide]', 'Europe')
     GROUP BY 1 ORDER BY count(*) DESC LIMIT 5)
   SELECT a.name, (e.year / 10) * 10 AS decade, count(*) FROM mbcore.release_event e
   JOIN top ON top.id = e.country_area_id JOIN mbcore.area a ON a.area_id = top.id
   WHERE e.year BETWEEN 1970 AND 2019 GROUP BY a.name, 2 ORDER BY a.name, 2;

-- 05_group_type
SELECT COALESCE(t.name, '(not recorded)'), count(*) FROM mbcore.release_group g
   LEFT JOIN mbcore.release_group_primary_type t ON t.primary_type_id = g.primary_type_id
   GROUP BY 1 ORDER BY 2 DESC;

-- 06_status
SELECT COALESCE(s.name, '(not recorded)'), count(*) FROM mbcore.release r
   LEFT JOIN mbcore.release_status s ON s.release_status_id = r.release_status_id
   GROUP BY 1 ORDER BY 2 DESC;

-- 07_artist_type
SELECT COALESCE(t.name, '(not recorded)'), count(*) FROM mbcore.artist a
   LEFT JOIN mbcore.artist_type t ON t.artist_type_id = a.artist_type_id
   GROUP BY 1 ORDER BY 2 DESC;

-- 08_labels
SELECT l.name || COALESCE(' (' || a.name || ')', ''), count(DISTINCT rl.release_id) FROM mbcore.release_label rl
   JOIN mbcore.label l ON l.label_id = rl.label_id
   LEFT JOIN mbcore.area a ON a.area_id = l.area_id WHERE l.name <> '[no label]'
   GROUP BY l.label_id, l.name, a.name ORDER BY 2 DESC LIMIT 15;

-- 09_collab
WITH n AS (SELECT artist_credit_id, count(DISTINCT artist_id) AS artists
     FROM mbcore.artist_credit_name GROUP BY artist_credit_id)
   SELECT CASE WHEN n.artists >= 5 THEN '5 or more' ELSE n.artists::text END, count(*)
   FROM mbcore.release r JOIN n ON n.artist_credit_id = r.artist_credit_id
   GROUP BY 1 ORDER BY 1;

