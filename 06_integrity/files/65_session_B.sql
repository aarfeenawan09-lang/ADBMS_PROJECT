-- SESSION B. Do not press F5 on the whole file: highlight ONE step, then F5.

-- STEP 2 (B): this will hang, which is expected. Go to tab A for step 3.
UPDATE mbcore.t6_label_stats SET release_count = release_count + 10
WHERE label_id = (SELECT min(label_id) FROM mbcore.t6_label_stats);

-- STEP 5 (B): after A commits, both changes are present (+1 and +10)
SELECT * FROM mbcore.t6_label_stats WHERE label_id = (SELECT min(label_id) FROM mbcore.t6_label_stats);

-- STEP 7 (B): run after step 6
BEGIN ISOLATION LEVEL REPEATABLE READ;
SELECT * FROM mbcore.t6_label_stats WHERE label_id = (SELECT min(label_id) FROM mbcore.t6_label_stats);

-- STEP 9 (B): SUPPOSED TO FAIL with "could not serialize access due to concurrent update"
UPDATE mbcore.t6_label_stats SET release_count = release_count + 10
WHERE label_id = (SELECT min(label_id) FROM mbcore.t6_label_stats);

-- STEP 10 (B): resolve by rolling back
ROLLBACK;

-- STEP 11 (B): retry the whole transaction, which now succeeds
BEGIN ISOLATION LEVEL REPEATABLE READ;
UPDATE mbcore.t6_label_stats SET release_count = release_count + 10
WHERE label_id = (SELECT min(label_id) FROM mbcore.t6_label_stats);
COMMIT;
SELECT * FROM mbcore.t6_label_stats WHERE label_id = (SELECT min(label_id) FROM mbcore.t6_label_stats);
