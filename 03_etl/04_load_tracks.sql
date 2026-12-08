-- pgAdmin version: psql meta-commands removed. Open in Query Tool, press F5.
-- Task 3, step 4: medium, recording, track (track and recording are the sampled tables)
SET search_path = mbcore, public;
SET synchronous_commit = off;

INSERT INTO etl.transformation_log (table_name, problem, rule_applied, rows_affected, reason)
SELECT 'medium', 'blank medium name', 'NULLIF(btrim(name), '''') -> NULL', count(*), 'blank means no disc title'
FROM musicbrainz.medium WHERE btrim(name) = '';
INSERT INTO medium (medium_id, release_id, position, medium_format_id, name)
SELECT id, release, position, format, NULLIF(btrim(name), '') FROM musicbrainz.medium;

INSERT INTO etl.transformation_log (table_name, problem, rule_applied, rows_affected, reason)
SELECT 'recording', 'length <= 0', 'length set NULL', count(*), 'a duration must be positive'
FROM musicbrainz.recording WHERE length <= 0;
INSERT INTO etl.transformation_log (table_name, problem, rule_applied, rows_affected, reason)
SELECT 'recording', 'length over 4 hours (outlier)', 'kept, flagged by length_outlier = true', count(*),
       'may be a real long recording or a data entry error; not deleted'
FROM musicbrainz.recording WHERE length > 14400000;
INSERT INTO etl.transformation_log (table_name, problem, rule_applied, rows_affected, reason)
SELECT 'recording', 'blank name or blank comment', 'name -> ''(unnamed)'', comment -> NULL', count(*),
       'blank values are missing values' FROM musicbrainz.recording WHERE btrim(name) = '' OR btrim(comment) = '';
INSERT INTO recording (recording_id, gid, name, artist_credit_id, length_ms, is_video, comment)
SELECT id, gid, COALESCE(NULLIF(btrim(name), ''), '(unnamed)'), artist_credit,
       CASE WHEN length > 0 THEN length END, video, NULLIF(btrim(comment), '')
FROM musicbrainz.recording;

INSERT INTO etl.transformation_log (table_name, problem, rule_applied, rows_affected, reason)
SELECT 'track', 'position below 0', 'row rejected', count(*), 'position must be 0 or more'
FROM musicbrainz.track WHERE position < 0;
INSERT INTO etl.transformation_log (table_name, problem, rule_applied, rows_affected, reason)
SELECT 'track', 'length <= 0', 'length set NULL', count(*), 'a duration must be positive'
FROM musicbrainz.track WHERE length <= 0;
INSERT INTO etl.transformation_log (table_name, problem, rule_applied, rows_affected, reason)
SELECT 'track', 'length over 4 hours (outlier)', 'kept, flagged by length_outlier = true', count(*),
       'may be a real long track or a data entry error; not deleted'
FROM musicbrainz.track WHERE length > 14400000;
INSERT INTO etl.transformation_log (table_name, problem, rule_applied, rows_affected, reason)
SELECT 'track', 'position 0 (pre-gap track)', 'kept', count(*), 'position 0 is valid for a hidden pre-gap track'
FROM musicbrainz.track WHERE position = 0;
INSERT INTO etl.transformation_log (table_name, problem, rule_applied, rows_affected, reason)
SELECT 'track', 'blank track name', 'name -> ''(unnamed)''', count(*), 'name is NOT NULL and non-empty'
FROM musicbrainz.track WHERE btrim(name) = '';
INSERT INTO track (track_id, gid, recording_id, medium_id, position, number, name, artist_credit_id,
                   length_ms, is_data_track)
SELECT id, gid, recording, medium, position, number, COALESCE(NULLIF(btrim(name), ''), '(unnamed)'),
       artist_credit, CASE WHEN length > 0 THEN length END, is_data_track
FROM musicbrainz.track
WHERE position >= 0;
