-- Task 5 experiment step. Open this file, press F5 (no selection needed), record the result.
SET search_path = mbcore, public;

-- Experiment 3C step 1: create the join-key indexes (note how long it takes).
CREATE INDEX exp_release_credit_ix ON mbcore.release (artist_credit_id);
CREATE INDEX exp_acn_artist_ix ON mbcore.artist_credit_name (artist_id);
ANALYZE mbcore.release;
ANALYZE mbcore.artist_credit_name;
