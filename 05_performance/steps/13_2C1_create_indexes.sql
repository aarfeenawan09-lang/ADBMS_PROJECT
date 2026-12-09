-- Task 5 experiment step. Open this file, press F5 (no selection needed), record the result.
SET search_path = mbcore, public;

-- Experiment 2C step 1: create the join-key indexes (note how long it takes).
CREATE INDEX exp_release_label_label_ix ON mbcore.release_label (label_id);
CREATE INDEX exp_label_area_ix ON mbcore.label (area_id);
ANALYZE mbcore.release_label;
ANALYZE mbcore.label;
