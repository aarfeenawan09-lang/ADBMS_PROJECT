-- Task 5 experiment step. Open this file, press F5 (no selection needed), record the result.
SET search_path = mbcore, public;

-- Experiment 1C step 1: create the covering index (note how long it takes).
CREATE INDEX exp_release_event_year_cov_ix ON mbcore.release_event (year) INCLUDE (country_area_id);
