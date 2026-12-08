-- pgAdmin version: psql meta-commands removed. Open in Query Tool, press F5.
-- Task 3, step 3: release group, release, release events, release labels
SET search_path = mbcore, public;
SET synchronous_commit = off;

INSERT INTO etl.transformation_log (table_name, problem, rule_applied, rows_affected, reason)
SELECT 'release_group', 'blank name or blank comment', 'name -> ''(unnamed)'', comment -> NULL', count(*),
       'blank values are missing values' FROM musicbrainz.release_group WHERE btrim(name) = '' OR btrim(comment) = '';
INSERT INTO release_group (release_group_id, gid, name, artist_credit_id, primary_type_id, comment)
SELECT id, gid, COALESCE(NULLIF(btrim(name), ''), '(unnamed)'), artist_credit, type, NULLIF(btrim(comment), '')
FROM musicbrainz.release_group;

INSERT INTO release_group_secondary_type_join (release_group_id, secondary_type_id)
SELECT release_group, secondary_type FROM musicbrainz.release_group_secondary_type_join;

INSERT INTO etl.transformation_log (table_name, problem, rule_applied, rows_affected, reason)
SELECT 'release', 'blank barcode (stored as empty text)', 'NULLIF(btrim(barcode), '''') -> NULL', count(*),
       'blank barcode means no barcode' FROM musicbrainz.release WHERE btrim(barcode) = '';
INSERT INTO etl.transformation_log (table_name, problem, rule_applied, rows_affected, reason)
SELECT 'release', 'blank name or blank comment', 'name -> ''(unnamed)'', comment -> NULL', count(*),
       'blank values are missing values' FROM musicbrainz.release WHERE btrim(name) = '' OR btrim(comment) = '';
INSERT INTO release (release_id, gid, name, artist_credit_id, release_group_id, release_status_id,
                     release_packaging_id, language_id, script_id, barcode, quality, comment)
SELECT id, gid, COALESCE(NULLIF(btrim(name), ''), '(unnamed)'), artist_credit, release_group, status,
       packaging, language, script, NULLIF(btrim(barcode), ''), quality, NULLIF(btrim(comment), '')
FROM musicbrainz.release;

-- release_country + release_unknown_country -> release_event
INSERT INTO etl.transformation_log (table_name, problem, rule_applied, rows_affected, reason)
SELECT 'release_event', 'release year outside 1900-2026 (typos, future years)', 'year, month and day set NULL',
       (SELECT count(*) FROM musicbrainz.release_country WHERE date_year NOT BETWEEN 1900 AND 2026)
     + (SELECT count(*) FROM musicbrainz.release_unknown_country WHERE date_year NOT BETWEEN 1900 AND 2026),
       'impossible dates cannot be analysed';
INSERT INTO etl.transformation_log (table_name, problem, rule_applied, rows_affected, reason)
SELECT 'release_event', 'same fact in release_country and release_unknown_country', 'merged into one table, country may be NULL',
       (SELECT count(*) FROM musicbrainz.release_country) + (SELECT count(*) FROM musicbrainz.release_unknown_country),
       'one place for release dates';

INSERT INTO release_event (release_id, country_area_id, year, month, day)
SELECT release, country,
       CASE WHEN date_year BETWEEN 1900 AND 2026 THEN date_year END,
       CASE WHEN date_year IS NULL OR date_year BETWEEN 1900 AND 2026 THEN date_month END,
       CASE WHEN date_year IS NULL OR date_year BETWEEN 1900 AND 2026 THEN date_day END
FROM musicbrainz.release_country;

INSERT INTO release_event (release_id, country_area_id, year, month, day)
SELECT release, NULL,
       CASE WHEN date_year BETWEEN 1900 AND 2026 THEN date_year END,
       CASE WHEN date_year IS NULL OR date_year BETWEEN 1900 AND 2026 THEN date_month END,
       CASE WHEN date_year IS NULL OR date_year BETWEEN 1900 AND 2026 THEN date_day END
FROM musicbrainz.release_unknown_country;

INSERT INTO etl.transformation_log (table_name, problem, rule_applied, rows_affected, reason)
SELECT 'release_label', 'blank catalogue number (stored as empty text)', 'NULLIF(btrim(catalog_number), '''') -> NULL',
       count(*), 'blank means no catalogue number' FROM musicbrainz.release_label WHERE btrim(catalog_number) = '';
INSERT INTO release_label (release_label_id, release_id, label_id, catalog_number)
SELECT id, release, label, NULLIF(btrim(catalog_number), '') FROM musicbrainz.release_label;
