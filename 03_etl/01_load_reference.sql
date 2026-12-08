-- pgAdmin version: psql meta-commands removed. Open in Query Tool, press F5.
-- Task 3, step 1: empty the target, load lookup tables and area
SET search_path = mbcore, public;
SET synchronous_commit = off;

TRUNCATE release_summary, track, recording, medium, release_label, release_event, release,
         release_group_secondary_type_join, release_group, label, artist_credit_name, artist_credit,
         artist, area, script, language, medium_format, release_group_secondary_type,
         release_group_primary_type, release_packaging, release_status, label_type, gender,
         artist_type, area_type
         RESTART IDENTITY CASCADE;

-- Lookups: identical rows, only unused columns dropped
INSERT INTO area_type                    SELECT id, btrim(name) FROM musicbrainz.area_type;
INSERT INTO artist_type                  SELECT id, btrim(name) FROM musicbrainz.artist_type;
INSERT INTO gender                       SELECT id, btrim(name) FROM musicbrainz.gender;
INSERT INTO label_type                   SELECT id, btrim(name) FROM musicbrainz.label_type;
INSERT INTO release_status               SELECT id, btrim(name) FROM musicbrainz.release_status;
INSERT INTO release_packaging            SELECT id, btrim(name) FROM musicbrainz.release_packaging;
INSERT INTO release_group_primary_type   SELECT id, btrim(name) FROM musicbrainz.release_group_primary_type;
INSERT INTO release_group_secondary_type SELECT id, btrim(name) FROM musicbrainz.release_group_secondary_type;
INSERT INTO medium_format (medium_format_id, name, introduced_year, has_discids)
  SELECT id, btrim(name), year, has_discids FROM musicbrainz.medium_format;
INSERT INTO language (language_id, name, iso_code_1, iso_code_3)
  SELECT id, btrim(name), NULLIF(btrim(iso_code_1), ''), NULLIF(btrim(iso_code_3), '') FROM musicbrainz.language;
INSERT INTO script (script_id, name, iso_code)
  SELECT id, btrim(name), btrim(iso_code) FROM musicbrainz.script;

INSERT INTO etl.transformation_log (table_name, problem, rule_applied, rows_affected, reason)
SELECT 'language', 'blank ISO 639-1/639-3 code stored as empty text', 'NULLIF(btrim(code), '''') -> NULL',
       count(*), 'blank code is a missing value, not a code'
FROM musicbrainz.language WHERE btrim(iso_code_1) = '' OR btrim(iso_code_3) = '';

-- Area (country_area folded in as a flag)
INSERT INTO etl.transformation_log (table_name, problem, rule_applied, rows_affected, reason)
SELECT 'area', 'blank name', 'replaced by ''(unnamed)''', count(*), 'name is NOT NULL and must be non-empty'
FROM musicbrainz.area WHERE btrim(name) = '';
INSERT INTO etl.transformation_log (table_name, problem, rule_applied, rows_affected, reason)
SELECT 'area', 'country_area stored as a separate one-column table', 'folded into area.is_country', count(*),
       'subset table replaced by a boolean flag'
FROM musicbrainz.country_area;

INSERT INTO area (area_id, gid, name, area_type_id, is_country)
SELECT a.id, a.gid, COALESCE(NULLIF(btrim(a.name), ''), '(unnamed)'), a.type, (ca.area IS NOT NULL)
FROM musicbrainz.area a
LEFT JOIN musicbrainz.country_area ca ON ca.area = a.id;
