-- Task 4: 14 advanced queries on schema mbcore
-- In pgAdmin: run 04_views.sql first. Then SELECT ONE query (from its -- Qnn line to its semicolon) and press F5.
-- (If you press F5 with nothing selected, pgAdmin runs the whole file and shows only the last result.)
-- Note: track and recording are samples (every 12th medium), so track-based figures describe the sample.
SET search_path = mbcore, public;

-- Q01  BQ1 (market analyst): releases per year with running total and 5-year moving average
-- Techniques: CTE, window SUM and AVG with a ROWS frame, temporal grouping
WITH yearly AS (
  SELECT first_release_year AS yr, count(*) AS releases
  FROM mbcore.v_release_decade
  WHERE first_release_year BETWEEN 1950 AND 2025
  GROUP BY first_release_year)
SELECT yr, releases,
       sum(releases) OVER (ORDER BY yr) AS running_total,
       round(avg(releases) OVER (ORDER BY yr ROWS BETWEEN 4 PRECEDING AND CURRENT ROW), 1) AS moving_avg_5y
FROM yearly
ORDER BY yr;

-- Q02  BQ1: decade-on-decade growth of releases
-- Techniques: LAG window function, percentage change
WITH dec AS (
  SELECT decade, count(*) AS releases
  FROM mbcore.v_release_decade
  WHERE decade BETWEEN 1900 AND 2020
  GROUP BY decade)
SELECT decade, releases,
       LAG(releases) OVER (ORDER BY decade) AS previous_decade,
       round(100.0 * (releases - LAG(releases) OVER (ORDER BY decade))
             / NULLIF(LAG(releases) OVER (ORDER BY decade), 0), 1) AS pct_change
FROM dec
ORDER BY decade;

-- Q03  BQ1: releases per decade with empty decades shown as zero
-- Techniques: RECURSIVE CTE generating a decade sequence (the area hierarchy table is not in this extract,
-- so the recursive CTE builds a sequence instead), LEFT JOIN, temporal logic
WITH RECURSIVE decades(decade) AS (
  SELECT 1900
  UNION ALL
  SELECT decade + 10 FROM decades WHERE decade < 2020),
counts AS (
  SELECT decade, count(*) AS releases FROM mbcore.v_release_decade GROUP BY decade)
SELECT d.decade, COALESCE(c.releases, 0) AS releases,
       CASE WHEN c.releases IS NULL THEN 'no dated releases' ELSE 'ok' END AS note
FROM decades d
LEFT JOIN counts c ON c.decade = d.decade
ORDER BY d.decade;

-- Q04  BQ1 and BQ5: releases by decade and release type with subtotals
-- Techniques: GROUP BY ROLLUP, GROUPING()
SELECT decade, primary_type, count(*) AS releases,
       GROUPING(decade) AS decade_subtotal, GROUPING(primary_type) AS type_subtotal
FROM mbcore.v_release_decade
WHERE decade BETWEEN 1960 AND 2020
GROUP BY ROLLUP (decade, primary_type)
ORDER BY decade NULLS LAST, primary_type NULLS LAST;

-- Q05  BQ5 (archivist): how reliable and how packaged is official release data
-- Techniques: GROUPING SETS, multi-table LEFT JOIN
SELECT st.name AS status, pk.name AS packaging, count(*) AS releases
FROM mbcore.release r
LEFT JOIN mbcore.release_status    st ON st.release_status_id    = r.release_status_id
LEFT JOIN mbcore.release_packaging pk ON pk.release_packaging_id = r.release_packaging_id
GROUP BY GROUPING SETS ((st.name), (pk.name), (st.name, pk.name), ())
ORDER BY GROUPING(st.name, pk.name), releases DESC;

-- Q06  BQ2 (label manager): mediums by format and decade for the main formats
-- Techniques: GROUP BY CUBE, join through a view
SELECT f.name AS format, rd.decade, count(*) AS mediums
FROM mbcore.medium m
JOIN mbcore.v_release_decade rd ON rd.release_id = m.release_id
JOIN mbcore.medium_format f ON f.medium_format_id = m.medium_format_id
WHERE f.name IN ('CD', 'Vinyl', 'Cassette', 'Digital Media')
  AND rd.decade BETWEEN 1960 AND 2020
GROUP BY CUBE (f.name, rd.decade)
ORDER BY f.name NULLS LAST, rd.decade NULLS LAST;

-- Q07  BQ2: top 3 labels by number of releases in each of the 10 biggest countries
-- Techniques: CTEs, RANK() OVER (PARTITION BY ...), subquery with IN
WITH label_counts AS (
  SELECT l.label_id, l.name AS label, a.name AS country, count(*) AS releases
  FROM mbcore.release_label rl
  JOIN mbcore.label l ON l.label_id = rl.label_id
  JOIN mbcore.area  a ON a.area_id = l.area_id AND a.is_country
  GROUP BY l.label_id, l.name, a.name),
ranked AS (
  SELECT country, label, releases,
         RANK() OVER (PARTITION BY country ORDER BY releases DESC) AS rnk
  FROM label_counts)
SELECT country, rnk, label, releases
FROM ranked
WHERE rnk <= 3
  AND country IN (SELECT country FROM label_counts GROUP BY country ORDER BY sum(releases) DESC LIMIT 10)
ORDER BY country, rnk;

-- Q08  BQ2: how concentrated is the label catalogue (labels split into 4 equal groups by size)
-- Techniques: NTILE, nested window over aggregate, view
WITH sized AS (
  SELECT label_id, release_count,
         NTILE(4) OVER (ORDER BY release_count DESC) AS quartile
  FROM mbcore.v_label_catalogue
  WHERE release_count > 0)
SELECT quartile, count(*) AS labels,
       min(release_count) AS min_releases, max(release_count) AS max_releases,
       sum(release_count) AS releases,
       round(100.0 * sum(release_count) / sum(sum(release_count)) OVER (), 1) AS pct_of_all_releases
FROM sized
GROUP BY quartile
ORDER BY quartile;

-- Q09  BQ2: most prolific artists per artist type (heavy query, used again in Task 5)
-- Techniques: 4-table join, DENSE_RANK() per partition, subquery filter, NOT IN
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

-- Q10  BQ3 (data steward): metadata completeness by artist type compared with all artists
-- Techniques: view, aggregate FILTER-style averages, window over aggregates
SELECT artist_type, count(*) AS artists,
       round(100.0 * avg(has_area::int), 1)       AS pct_with_area,
       round(100.0 * avg(has_begin_year::int), 1) AS pct_with_begin_year,
       round(100.0 * avg(has_gender::int), 1)     AS pct_with_gender,
       round(100.0 * avg(has_gender::int)
             - 100.0 * sum(sum(has_gender::int)) OVER () / sum(count(*)) OVER (), 1) AS gender_pts_vs_overall
FROM mbcore.v_artist_completeness
GROUP BY artist_type
ORDER BY artists DESC;

-- Q11  BQ3: which areas have labels but no artists, and the reverse
-- Techniques: set operations EXCEPT, INTERSECT, UNION with UNION ALL of counts
SELECT 'areas with labels but no artists' AS category, count(*) AS areas FROM (
  SELECT area_id FROM mbcore.label  WHERE area_id IS NOT NULL
  EXCEPT
  SELECT area_id FROM mbcore.artist WHERE area_id IS NOT NULL) x
UNION ALL
SELECT 'areas with artists but no labels', count(*) FROM (
  SELECT area_id FROM mbcore.artist WHERE area_id IS NOT NULL
  EXCEPT
  SELECT area_id FROM mbcore.label  WHERE area_id IS NOT NULL) y
UNION ALL
SELECT 'areas with both artists and labels', count(*) FROM (
  SELECT area_id FROM mbcore.artist WHERE area_id IS NOT NULL
  INTERSECT
  SELECT area_id FROM mbcore.label  WHERE area_id IS NOT NULL) z
UNION ALL
SELECT 'areas with an artist or a label', count(*) FROM (
  SELECT area_id FROM mbcore.artist WHERE area_id IS NOT NULL
  UNION
  SELECT area_id FROM mbcore.label  WHERE area_id IS NOT NULL) w;

-- Q12  BQ4 (radio programmer): typical length of official albums by decade (sampled tracks)
-- Techniques: CTE, join through a view, PERCENTILE_CONT (median), outlier filtering using length_outlier
WITH medium_len AS (
  SELECT m.medium_id, rd.decade, count(*) AS tracks, sum(t.length_ms) / 60000.0 AS minutes
  FROM mbcore.track t
  JOIN mbcore.medium m ON m.medium_id = t.medium_id
  JOIN mbcore.v_release_decade rd ON rd.release_id = m.release_id
  WHERE rd.primary_type = 'Album' AND rd.status = 'Official'
    AND rd.decade BETWEEN 1950 AND 2020
    AND NOT t.is_data_track
    AND t.length_ms IS NOT NULL AND NOT t.length_outlier
  GROUP BY m.medium_id, rd.decade)
SELECT decade, count(*) AS mediums_in_sample,
       round(avg(tracks), 1) AS avg_tracks,
       round(percentile_cont(0.5) WITHIN GROUP (ORDER BY minutes)::numeric, 1) AS median_minutes
FROM medium_len
GROUP BY decade
ORDER BY decade;

-- Q13  BQ1 and BQ5: years between editions of the same release group, by release type
-- Techniques: LAG within PARTITION BY, temporal difference, CTE chain
WITH editions AS (
  SELECT r.release_group_id, rd.primary_type, rd.first_release_year AS yr
  FROM mbcore.release r
  JOIN mbcore.v_release_decade rd ON rd.release_id = r.release_id
  WHERE rd.first_release_year BETWEEN 1950 AND 2025),
gaps AS (
  SELECT primary_type,
         yr - LAG(yr) OVER (PARTITION BY release_group_id ORDER BY yr) AS gap_years
  FROM editions)
SELECT COALESCE(primary_type, '(no type)') AS primary_type,
       count(gap_years) AS later_editions,
       round(avg(gap_years), 1) AS avg_years_after_previous_edition,
       count(*) FILTER (WHERE gap_years = 0) AS same_year_editions
FROM gaps
WHERE gap_years IS NOT NULL
GROUP BY primary_type
ORDER BY later_editions DESC;

-- Q14  BQ1: top 5 countries by release events in each decade 1970-2010
-- Techniques: ROW_NUMBER per partition, derived decade expression, join to area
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
SELECT decade, rn, country, release_events
FROM ranked
WHERE rn <= 5
ORDER BY decade, rn;
