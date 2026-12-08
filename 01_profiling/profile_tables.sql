-- Task 1: Data understanding and profiling (table + column level)
-- Run in psql:  \i 'D:/MB/repo/01_profiling/profile_tables.sql'
-- Prerequisite: data loaded, keys/indexes/FKs created, ANALYZE done.

SET search_path = musicbrainz, public;
\timing on

CREATE SCHEMA IF NOT EXISTS profiling;

-- 1. Tables in scope (the 26 core tables loaded from the original dump)
DROP TABLE IF EXISTS profiling.core_tables;
CREATE TABLE profiling.core_tables (table_name text PRIMARY KEY);
INSERT INTO profiling.core_tables VALUES
 ('area'),('area_type'),('country_area'),
 ('artist'),('artist_type'),('gender'),('artist_credit'),('artist_credit_name'),
 ('label'),('label_type'),
 ('release_group'),('release_group_primary_type'),('release_group_secondary_type'),
 ('release_group_secondary_type_join'),
 ('release'),('release_status'),('release_packaging'),
 ('release_country'),('release_unknown_country'),('release_label'),
 ('medium'),('medium_format'),('track'),('recording'),
 ('language'),('script');

-- 2. Exact row counts and sizes per table
DROP TABLE IF EXISTS profiling.table_profile;
CREATE TABLE profiling.table_profile AS
SELECT ct.table_name,
       (xpath('/row/c/text()',
          query_to_xml(format('SELECT count(*) AS c FROM musicbrainz.%I', ct.table_name),
                       false, true, '')))[1]::text::bigint AS row_count,
       pg_total_relation_size(format('musicbrainz.%I', ct.table_name)::regclass) AS total_bytes
FROM profiling.core_tables ct;

SELECT table_name, row_count, pg_size_pretty(total_bytes) AS total_size
FROM profiling.table_profile
ORDER BY row_count DESC;

-- 3. Column profile: data type, exact NULL count and NULL %
DROP TABLE IF EXISTS profiling.column_profile;
CREATE TABLE profiling.column_profile (
  table_name        text,
  column_name       text,
  data_type         text,
  ordinal           int,
  total_rows        bigint,
  null_count        bigint,
  null_pct          numeric(6,2),
  distinct_estimate bigint,
  PRIMARY KEY (table_name, column_name)
);

INSERT INTO profiling.column_profile (table_name, column_name, data_type, ordinal, total_rows, null_count)
SELECT c.table_name, c.column_name, c.data_type, c.ordinal_position,
       (xpath('/row/t/text()', c.x))[1]::text::bigint,
       (xpath('/row/n/text()', c.x))[1]::text::bigint
FROM (
  SELECT col.table_name, col.column_name, col.data_type, col.ordinal_position,
         query_to_xml(
           format('SELECT count(*) AS t, count(*) FILTER (WHERE %I IS NULL) AS n FROM musicbrainz.%I',
                  col.column_name, col.table_name), false, true, '') AS x
  FROM information_schema.columns col
  JOIN profiling.core_tables ct ON ct.table_name = col.table_name
  WHERE col.table_schema = 'musicbrainz'
) c;

UPDATE profiling.column_profile
SET null_pct = round(100.0 * null_count / NULLIF(total_rows, 0), 2);

-- Distinct counts are PostgreSQL planner estimates from ANALYZE (sampled), labelled as such
UPDATE profiling.column_profile p
SET distinct_estimate = CASE WHEN s.n_distinct < 0
                             THEN round(-s.n_distinct * p.total_rows)::bigint
                             ELSE round(s.n_distinct)::bigint END
FROM pg_stats s
WHERE s.schemaname = 'musicbrainz' AND s.tablename = p.table_name AND s.attname = p.column_name;

-- Columns with the most NULLs (anomaly overview)
SELECT table_name, column_name, data_type, total_rows, null_count, null_pct, distinct_estimate
FROM profiling.column_profile
WHERE null_pct > 50
ORDER BY null_pct DESC, total_rows DESC;

-- 4. Export for the report / data dictionary (client-side, writes to D:\MB\csv)
\copy (SELECT * FROM profiling.table_profile ORDER BY row_count DESC) TO 'D:/MB/csv/table_profile.csv' CSV HEADER
\copy (SELECT * FROM profiling.column_profile ORDER BY table_name, ordinal) TO 'D:/MB/csv/column_profile.csv' CSV HEADER
