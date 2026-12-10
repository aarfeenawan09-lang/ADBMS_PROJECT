-- SESSION A. Do not press F5 on the whole file: highlight ONE step, then F5.

-- ===== Scenario 1: lock wait (READ COMMITTED) =====
-- STEP 1 (A)
BEGIN;
UPDATE mbcore.t6_label_stats SET release_count = release_count + 1
WHERE label_id = (SELECT min(label_id) FROM mbcore.t6_label_stats);

-- STEP 3 (A): while B is waiting, show who blocks whom
SELECT pid, pg_blocking_pids(pid) AS blocked_by, wait_event_type, wait_event, state, left(query, 60) AS query
FROM pg_stat_activity WHERE cardinality(pg_blocking_pids(pid)) > 0;

-- STEP 4 (A): release the lock, then look at tab B
COMMIT;

-- ===== Scenario 2: update conflict (REPEATABLE READ) =====
-- STEP 6 (A)
BEGIN ISOLATION LEVEL REPEATABLE READ;
SELECT * FROM mbcore.t6_label_stats WHERE label_id = (SELECT min(label_id) FROM mbcore.t6_label_stats);

-- STEP 8 (A)
UPDATE mbcore.t6_label_stats SET release_count = release_count + 1
WHERE label_id = (SELECT min(label_id) FROM mbcore.t6_label_stats);
COMMIT;
