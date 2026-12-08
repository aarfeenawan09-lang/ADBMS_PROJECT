-- Task 1: Data quality profiling (duplicates, ranges, anomalies, coded values)
-- Run in psql:  \i 'D:/MB/repo/01_profiling/profile_quality.sql'
-- Every check returns a count; record the numbers in the report.

SET search_path = musicbrainz, public;
\timing on

-- A. Check counts (one row per check)
SELECT 'artist: begin year outside 1000-2026' AS check_name, count(*) AS rows_affected
FROM artist WHERE begin_date_year < 1000 OR begin_date_year > 2026
UNION ALL SELECT 'artist: end year before begin year', count(*)
FROM artist WHERE end_date_year < begin_date_year
UNION ALL SELECT 'artist: month not in 1-12', count(*)
FROM artist WHERE begin_date_month NOT BETWEEN 1 AND 12 OR end_date_month NOT BETWEEN 1 AND 12
UNION ALL SELECT 'artist: day not in 1-31', count(*)
FROM artist WHERE begin_date_day NOT BETWEEN 1 AND 31 OR end_date_day NOT BETWEEN 1 AND 31
UNION ALL SELECT 'artist: ended = true but no end year', count(*)
FROM artist WHERE ended AND end_date_year IS NULL
UNION ALL SELECT 'artist: ended = false but has end year', count(*)
FROM artist WHERE NOT ended AND end_date_year IS NOT NULL
UNION ALL SELECT 'artist: empty name', count(*)
FROM artist WHERE btrim(name) = ''
UNION ALL SELECT 'artist: name has leading/trailing space', count(*)
FROM artist WHERE name <> btrim(name)
UNION ALL SELECT 'label: end year before begin year', count(*)
FROM label WHERE end_date_year < begin_date_year
UNION ALL SELECT 'release: empty name', count(*)
FROM release WHERE btrim(name) = ''
UNION ALL SELECT 'release_country: year outside 1900-2026', count(*)
FROM release_country WHERE date_year < 1900 OR date_year > 2026
UNION ALL SELECT 'release_country: month not in 1-12', count(*)
FROM release_country WHERE date_month NOT BETWEEN 1 AND 12
UNION ALL SELECT 'release_country: day not in 1-31', count(*)
FROM release_country WHERE date_day NOT BETWEEN 1 AND 31
UNION ALL SELECT 'medium: negative track_count', count(*)
FROM medium WHERE track_count < 0
UNION ALL SELECT 'recording: length <= 0', count(*)
FROM recording WHERE length <= 0
UNION ALL SELECT 'recording: length > 4 hours', count(*)
FROM recording WHERE length > 14400000
UNION ALL SELECT 'recording: empty name', count(*)
FROM recording WHERE btrim(name) = ''
UNION ALL SELECT 'track: length <= 0', count(*)
FROM track WHERE length <= 0
UNION ALL SELECT 'track: length > 4 hours', count(*)
FROM track WHERE length > 14400000
UNION ALL SELECT 'track: position < 1', count(*)
FROM track WHERE position < 1;

-- B. Duplicates
-- B1. Artists that share the same name and the same comment (candidates for duplicates)
SELECT count(*) AS duplicate_name_groups, coalesce(sum(n), 0) AS rows_in_groups
FROM (SELECT name, comment, count(*) AS n
      FROM artist GROUP BY name, comment HAVING count(*) > 1) d;

-- B2. Top 10 most repeated artist names (shows legitimate homonyms such as common names)
SELECT name, count(*) AS n FROM artist GROUP BY name ORDER BY n DESC LIMIT 10;

-- B3. Key uniqueness (should all be 0 duplicates)
SELECT 'artist.gid duplicates' AS check_name, count(*) - count(DISTINCT gid) AS dups FROM artist
UNION ALL SELECT 'release.gid duplicates', count(*) - count(DISTINCT gid) FROM release
UNION ALL SELECT 'recording.gid duplicates', count(*) - count(DISTINCT gid) FROM recording;

-- C. Ranges
SELECT 'artist begin year' AS field, min(begin_date_year), max(begin_date_year) FROM artist
UNION ALL SELECT 'release_country year', min(date_year), max(date_year) FROM release_country
UNION ALL SELECT 'recording length (ms)', min(length), max(length) FROM recording
UNION ALL SELECT 'track length (ms)', min(length), max(length) FROM track
UNION ALL SELECT 'medium track_count', min(track_count), max(track_count) FROM medium;

-- D. Sample coverage (limitation caused by sampling track by medium id)
-- Uses a single pass over track (fast) instead of a lookup per medium (very slow)
SELECT (SELECT count(*) FROM medium) AS mediums,
       (SELECT count(DISTINCT medium) FROM track) AS mediums_with_tracks;

-- E. Coded values (for the data dictionary)
SELECT 'area_type' AS code_table, id, name FROM area_type
UNION ALL SELECT 'artist_type', id, name FROM artist_type
UNION ALL SELECT 'gender', id, name FROM gender
UNION ALL SELECT 'label_type', id, name FROM label_type
UNION ALL SELECT 'release_status', id, name FROM release_status
UNION ALL SELECT 'release_packaging', id, name FROM release_packaging
UNION ALL SELECT 'release_group_primary_type', id, name FROM release_group_primary_type
UNION ALL SELECT 'release_group_secondary_type', id, name FROM release_group_secondary_type
UNION ALL SELECT 'medium_format', id, name FROM medium_format
ORDER BY 1, 2;

-- F. Export coded values for the dictionary
\copy (SELECT 'area_type' AS code_table, id, name FROM area_type UNION ALL SELECT 'artist_type', id, name FROM artist_type UNION ALL SELECT 'gender', id, name FROM gender UNION ALL SELECT 'label_type', id, name FROM label_type UNION ALL SELECT 'release_status', id, name FROM release_status UNION ALL SELECT 'release_packaging', id, name FROM release_packaging UNION ALL SELECT 'release_group_primary_type', id, name FROM release_group_primary_type UNION ALL SELECT 'release_group_secondary_type', id, name FROM release_group_secondary_type UNION ALL SELECT 'medium_format', id, name FROM medium_format ORDER BY 1, 2) TO 'D:/MB/csv/coded_values.csv' CSV HEADER
