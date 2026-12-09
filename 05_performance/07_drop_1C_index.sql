-- Task 5 experiment step. Open this file, press F5 (no selection needed), record the result.
SET search_path = mbcore, public;

-- Remove the index so later baselines (experiment 4) are not affected.
DROP INDEX mbcore.exp_release_event_year_cov_ix;
