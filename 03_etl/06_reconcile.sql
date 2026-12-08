-- Task 3, step 6: reconcile staging (schema musicbrainz) against final (schema mbcore)
-- Also records the sampling step. Staging counts are exact (count(*)).
SET search_path = mbcore, public;
\timing on

TRUNCATE etl.reconciliation;

WITH m (target, src, note) AS (VALUES
  ('area',                              ARRAY['area'],                                'all rows kept'),
  ('area_type',                         ARRAY['area_type'],                           'all rows kept'),
  ('artist_type',                       ARRAY['artist_type'],                         'all rows kept'),
  ('gender',                            ARRAY['gender'],                              'all rows kept'),
  ('label_type',                        ARRAY['label_type'],                          'all rows kept'),
  ('release_status',                    ARRAY['release_status'],                      'all rows kept'),
  ('release_packaging',                 ARRAY['release_packaging'],                   'all rows kept'),
  ('release_group_primary_type',        ARRAY['release_group_primary_type'],          'all rows kept'),
  ('release_group_secondary_type',      ARRAY['release_group_secondary_type'],        'all rows kept'),
  ('medium_format',                     ARRAY['medium_format'],                       'all rows kept'),
  ('language',                          ARRAY['language'],                            'all rows kept'),
  ('script',                            ARRAY['script'],                              'all rows kept'),
  ('artist',                            ARRAY['artist'],                              'all rows kept; invalid dates set NULL, not removed'),
  ('artist_credit',                     ARRAY['artist_credit'],                       'all rows kept'),
  ('artist_credit_name',                ARRAY['artist_credit_name'],                  'all rows kept'),
  ('label',                             ARRAY['label'],                               'all rows kept'),
  ('release_group',                     ARRAY['release_group'],                       'all rows kept'),
  ('release_group_secondary_type_join', ARRAY['release_group_secondary_type_join'],   'all rows kept'),
  ('release',                           ARRAY['release'],                             'all rows kept'),
  ('release_event',                     ARRAY['release_country','release_unknown_country'], 'two source tables merged'),
  ('release_label',                     ARRAY['release_label'],                       'all rows kept'),
  ('medium',                            ARRAY['medium'],                              'all rows kept'),
  ('recording',                         ARRAY['recording'],                           'sample of the full recording table, all loaded rows kept'),
  ('track',                             ARRAY['track'],                               'sample of the full track table; rows with position < 0 rejected')
)
INSERT INTO etl.reconciliation (target_table, source_tables, source_rows, final_rows, difference, explanation)
SELECT m.target, array_to_string(m.src, ' + '),
       s.n, f.n, s.n - f.n, CASE WHEN s.n = f.n THEN m.note ELSE m.note || ' (CHECK: counts differ)' END
FROM m
CROSS JOIN LATERAL (SELECT sum((xpath('/row/c/text()',
          query_to_xml(format('SELECT count(*) AS c FROM musicbrainz.%I', t), false, true, '')))[1]::text::bigint)::bigint AS n
        FROM unnest(m.src) t) s
CROSS JOIN LATERAL (SELECT (xpath('/row/c/text()',
          query_to_xml(format('SELECT count(*) AS c FROM mbcore.%I', m.target), false, true, '')))[1]::text::bigint AS n) f;

SELECT target_table, source_tables, source_rows, final_rows, difference, explanation
FROM etl.reconciliation ORDER BY target_table;

-- Cleaning transformations recorded
SELECT step_id, table_name, problem, rule_applied, rows_affected FROM etl.transformation_log ORDER BY step_id;

-- Export evidence
\copy (SELECT * FROM etl.reconciliation ORDER BY target_table) TO 'D:/MB/csv/reconciliation.csv' CSV HEADER
\copy (SELECT * FROM etl.transformation_log ORDER BY step_id) TO 'D:/MB/csv/transformation_log.csv' CSV HEADER
