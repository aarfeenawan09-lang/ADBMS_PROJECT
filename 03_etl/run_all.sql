-- Rebuild the cleaned database from the loaded staging schema, in this order.
-- Prerequisites (documented in the root README): dump downloaded and verified, core tables extracted,
-- schema "musicbrainz" created and loaded (admin/sql scripts + COPY), track/recording sampled
-- with 03_etl/sample_track_recording.py, keys, indexes and FKs created, 02_schema/mbcore_ddl.sql run.
\set ON_ERROR_STOP on
\i 'D:/MB/repo/03_etl/00_etl_infrastructure.sql'
\i 'D:/MB/repo/03_etl/01_load_reference.sql'
\i 'D:/MB/repo/03_etl/02_load_artist_label.sql'
\i 'D:/MB/repo/03_etl/03_load_releases.sql'
\i 'D:/MB/repo/03_etl/04_load_tracks.sql'
\i 'D:/MB/repo/03_etl/05_build_release_summary.sql'
\i 'D:/MB/repo/02_schema/mbcore_indexes.sql'
ANALYZE;
\i 'D:/MB/repo/03_etl/06_reconcile.sql'
