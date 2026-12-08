-- Task 2: first indexing plan (run AFTER the Task 3 ETL load; primary keys and UNIQUE constraints already exist)
-- Task 5 will measure each index with EXPLAIN ANALYZE and drop those that do not help.
SET search_path = mbcore, public;

CREATE INDEX release_release_group_ix   ON release (release_group_id);       -- release group to editions
CREATE INDEX release_artist_credit_ix   ON release (artist_credit_id);       -- credit to releases
CREATE INDEX release_group_credit_ix    ON release_group (artist_credit_id);
CREATE INDEX recording_credit_ix        ON recording (artist_credit_id);
CREATE INDEX track_recording_ix         ON track (recording_id);             -- recording to its tracks
CREATE INDEX acn_artist_ix              ON artist_credit_name (artist_id);   -- artist to credits (reverse of PK)
CREATE INDEX release_event_year_ix      ON release_event (year);             -- time analysis (BQ 1)
CREATE INDEX release_event_country_ix   ON release_event (country_area_id, year); -- country by decade (BQ 1)
CREATE INDEX release_label_label_ix     ON release_label (label_id);         -- label catalogue (BQ 2)
CREATE INDEX release_label_release_ix   ON release_label (release_id);
CREATE INDEX artist_area_ix             ON artist (area_id);                 -- artists by area (BQ 3)
CREATE INDEX label_area_ix              ON label (area_id);
CREATE INDEX release_summary_year_ix    ON release_summary (first_release_year);
CREATE INDEX release_summary_type_year_ix ON release_summary (primary_type, first_release_year);
-- not indexed on purpose: low-cardinality FKs (status, packaging, type, gender) - a scan is cheaper; Task 5 will test this
