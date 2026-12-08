-- pgAdmin version: psql meta-commands removed. Open in Query Tool, press F5.
-- Task 3, step 0: ETL logging and reconciliation tables
-- Pipeline: original dump files -> COPY into schema musicbrainz (staging) -> cleaned load into schema mbcore
CREATE SCHEMA IF NOT EXISTS etl;

CREATE TABLE IF NOT EXISTS etl.transformation_log (
  step_id       serial PRIMARY KEY,
  table_name    text   NOT NULL,
  problem       text   NOT NULL,
  rule_applied  text   NOT NULL,
  rows_affected bigint NOT NULL,
  reason        text   NOT NULL,
  logged_at     timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS etl.reconciliation (
  target_table  text PRIMARY KEY,
  source_tables text NOT NULL,
  source_rows   bigint,
  final_rows    bigint,
  difference    bigint,
  explanation   text,
  checked_at    timestamptz NOT NULL DEFAULT now()
);

TRUNCATE etl.transformation_log RESTART IDENTITY;
TRUNCATE etl.reconciliation;
