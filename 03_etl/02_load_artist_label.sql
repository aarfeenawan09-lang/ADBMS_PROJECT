-- pgAdmin version: psql meta-commands removed. Open in Query Tool, press F5.
-- Task 3, step 2: artist, artist credit, label
SET search_path = mbcore, public;
SET synchronous_commit = off;

-- ---- log the problems found in staging (counts come from the raw data) ----
INSERT INTO etl.transformation_log (table_name, problem, rule_applied, rows_affected, reason)
SELECT 'artist', 'begin year outside 1000-2026 (typos, future years)', 'begin_year, month and day set NULL',
       count(*), 'impossible dates cannot be analysed' FROM musicbrainz.artist
WHERE begin_date_year NOT BETWEEN 1000 AND 2026;
INSERT INTO etl.transformation_log (table_name, problem, rule_applied, rows_affected, reason)
SELECT 'artist', 'end year outside 1000-2026', 'end_year, month and day set NULL',
       count(*), 'impossible dates cannot be analysed' FROM musicbrainz.artist
WHERE end_date_year NOT BETWEEN 1000 AND 2026;
INSERT INTO etl.transformation_log (table_name, problem, rule_applied, rows_affected, reason)
SELECT 'artist', 'end year before begin year (both valid)', 'end date set NULL',
       count(*), 'impossible order; begin date kept' FROM musicbrainz.artist
WHERE end_date_year BETWEEN 1000 AND 2026 AND begin_date_year BETWEEN 1000 AND 2026
  AND end_date_year < begin_date_year;
INSERT INTO etl.transformation_log (table_name, problem, rule_applied, rows_affected, reason)
SELECT 'artist', 'ended = true but no end year', 'kept as is (end date unknown)',
       count(*), 'not an error; end date is simply unknown' FROM musicbrainz.artist
WHERE ended AND end_date_year IS NULL;
INSERT INTO etl.transformation_log (table_name, problem, rule_applied, rows_affected, reason)
SELECT 'artist', 'blank comment stored as empty text', 'NULLIF(btrim(comment), '''') -> NULL',
       count(*), 'blank comment is a missing value' FROM musicbrainz.artist WHERE btrim(comment) = '';
INSERT INTO etl.transformation_log (table_name, problem, rule_applied, rows_affected, reason)
SELECT 'artist', 'blank name', 'replaced by ''(unnamed)''', count(*), 'name is NOT NULL and non-empty'
FROM musicbrainz.artist WHERE btrim(name) = '';

-- ---- artist ----
INSERT INTO artist (artist_id, gid, name, sort_name, artist_type_id, gender_id, area_id, begin_area_id, end_area_id,
                    begin_year, begin_month, begin_day, end_year, end_month, end_day, ended, comment)
SELECT a.id, a.gid, COALESCE(NULLIF(btrim(a.name), ''), '(unnamed)'), btrim(a.sort_name),
       a.type, a.gender, a.area, a.begin_area, a.end_area,
       c.b_year, c.b_month, c.b_day,
       CASE WHEN c.e_year < c.b_year THEN NULL ELSE c.e_year  END,
       CASE WHEN c.e_year < c.b_year THEN NULL ELSE c.e_month END,
       CASE WHEN c.e_year < c.b_year THEN NULL ELSE c.e_day   END,
       a.ended, NULLIF(btrim(a.comment), '')
FROM musicbrainz.artist a
CROSS JOIN LATERAL (SELECT
    CASE WHEN a.begin_date_year BETWEEN 1000 AND 2026 THEN a.begin_date_year END AS b_year,
    CASE WHEN a.begin_date_year IS NULL OR a.begin_date_year BETWEEN 1000 AND 2026 THEN a.begin_date_month END AS b_month,
    CASE WHEN a.begin_date_year IS NULL OR a.begin_date_year BETWEEN 1000 AND 2026 THEN a.begin_date_day END AS b_day,
    CASE WHEN a.end_date_year BETWEEN 1000 AND 2026 THEN a.end_date_year END AS e_year,
    CASE WHEN a.end_date_year IS NULL OR a.end_date_year BETWEEN 1000 AND 2026 THEN a.end_date_month END AS e_month,
    CASE WHEN a.end_date_year IS NULL OR a.end_date_year BETWEEN 1000 AND 2026 THEN a.end_date_day END AS e_day
  ) c;

-- ---- artist credit (derived columns artist_count, ref_count, name are not carried) ----
INSERT INTO artist_credit (artist_credit_id, gid) SELECT id, gid FROM musicbrainz.artist_credit;

INSERT INTO artist_credit_name (artist_credit_id, position, artist_id, credited_name, join_phrase)
SELECT artist_credit, position, artist, COALESCE(NULLIF(btrim(name), ''), '(unnamed)'), COALESCE(join_phrase, '')
FROM musicbrainz.artist_credit_name;

-- ---- label ----
INSERT INTO etl.transformation_log (table_name, problem, rule_applied, rows_affected, reason)
SELECT 'label', 'begin or end year outside 1000-2026', 'year set NULL', count(*),
       'impossible dates cannot be analysed' FROM musicbrainz.label
WHERE begin_date_year NOT BETWEEN 1000 AND 2026 OR end_date_year NOT BETWEEN 1000 AND 2026;
INSERT INTO etl.transformation_log (table_name, problem, rule_applied, rows_affected, reason)
SELECT 'label', 'label_code outside 1-99999', 'set NULL', count(*), 'LC codes have at most 5 digits'
FROM musicbrainz.label WHERE label_code NOT BETWEEN 1 AND 99999;
INSERT INTO etl.transformation_log (table_name, problem, rule_applied, rows_affected, reason)
SELECT 'label', 'blank comment or blank name', 'comment -> NULL, name -> ''(unnamed)''', count(*),
       'blank values are missing values' FROM musicbrainz.label WHERE btrim(comment) = '' OR btrim(name) = '';

INSERT INTO label (label_id, gid, name, label_type_id, area_id, label_code, begin_year, end_year, ended, comment)
SELECT l.id, l.gid, COALESCE(NULLIF(btrim(l.name), ''), '(unnamed)'), l.type, l.area,
       CASE WHEN l.label_code BETWEEN 1 AND 99999 THEN l.label_code END,
       c.b_year,
       CASE WHEN c.e_year < c.b_year THEN NULL ELSE c.e_year END,
       l.ended, NULLIF(btrim(l.comment), '')
FROM musicbrainz.label l
CROSS JOIN LATERAL (SELECT
    CASE WHEN l.begin_date_year BETWEEN 1000 AND 2026 THEN l.begin_date_year END AS b_year,
    CASE WHEN l.end_date_year   BETWEEN 1000 AND 2026 THEN l.end_date_year   END AS e_year) c;
