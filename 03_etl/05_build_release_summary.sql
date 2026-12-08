-- pgAdmin version: psql meta-commands removed. Open in Query Tool, press F5.
-- Task 3, step 5: build the denormalised release_summary (one row per release)
SET search_path = mbcore, public;
SET work_mem = '256MB';

TRUNCATE release_summary;

INSERT INTO release_summary (release_id, release_name, credit_name, primary_type, status, first_release_year,
                             country_count, label_count, medium_count, track_count, formats)
SELECT r.release_id, r.name, COALESCE(vc.credit_name, ''), pt.name, st.name,
       ev.first_year, COALESCE(ev.countries, 0), COALESCE(rl.labels, 0),
       COALESCE(m.mediums, 0), COALESCE(m.tracks, 0), m.formats
FROM release r
LEFT JOIN v_artist_credit vc ON vc.artist_credit_id = r.artist_credit_id
LEFT JOIN release_group rg ON rg.release_group_id = r.release_group_id
LEFT JOIN release_group_primary_type pt ON pt.primary_type_id = rg.primary_type_id
LEFT JOIN release_status st ON st.release_status_id = r.release_status_id
LEFT JOIN (SELECT release_id, min(year) AS first_year, count(country_area_id) AS countries
           FROM release_event GROUP BY release_id) ev ON ev.release_id = r.release_id
LEFT JOIN (SELECT release_id, count(*) AS labels
           FROM release_label GROUP BY release_id) rl ON rl.release_id = r.release_id
LEFT JOIN (SELECT me.release_id, count(DISTINCT me.medium_id) AS mediums, count(t.track_id) AS tracks,
                  string_agg(DISTINCT f.name, ', ' ORDER BY f.name) AS formats
           FROM medium me
           LEFT JOIN track t ON t.medium_id = me.medium_id
           LEFT JOIN medium_format f ON f.medium_format_id = me.medium_format_id
           GROUP BY me.release_id) m ON m.release_id = r.release_id;

INSERT INTO etl.transformation_log (table_name, problem, rule_applied, rows_affected, reason)
SELECT 'release_summary', 'track_count only covers sampled tracks (every 12th medium)', 'documented limitation',
       count(*) FILTER (WHERE track_count = 0), 'releases whose mediums are not in the sample show 0 tracks'
FROM release_summary;
