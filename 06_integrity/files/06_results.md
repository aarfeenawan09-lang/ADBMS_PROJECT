# Task 6 - Integrity, triggers and transactions (PostgreSQL 18, mbcore schema)

## 1. Triggers

| Object | Fires | Purpose |
|---|---|---|
| `trg_audit_artist` on `mbcore.artist` | AFTER UPDATE OR DELETE, per row | Stores old and new row (jsonb), user and time in `mbcore.artist_audit` |
| `trg_check_release_year` on `mbcore.release_event` | BEFORE INSERT OR UPDATE, per row | Business rule: an Official release cannot be dated after the current year |

A trigger is used for the rule because it depends on two other tables (`release`, `release_status`), which a CHECK constraint cannot safely query.

| Test | Script | Result |
|---|---|---|
| Rename artist 1 and rename it back | `62_test_audit.sql` | 2 audit rows: `Various Artists` to `Various Artists (audit test)` and back, by `postgres` |
| Set an Official release to year 2028 | `63_test_rule.sql` | Rejected, SQLSTATE 23514: `Official release 5173982 cannot have future year 2028` |

## 2. Concurrency

Two pgAdmin sessions (A and B) updated the same row (label 235) of the demo summary table `mbcore.t6_label_stats`, so source data was not changed.

### Scenario 1: lock wait (READ COMMITTED, the default)

| Step | Session | Action | Observed |
|---|---|---|---|
| 1 | A | BEGIN, add 1, no commit | `UPDATE 1` |
| 2 | B | add 10 | Waits |
| 3 | A | Query `pg_stat_activity` | PID 13892 (B) blocked by 12832 (A), wait type `Lock` on the transaction id |
| 4 | A | COMMIT | B completes after 51.5 s with `UPDATE 1` |
| 5 | B | SELECT | 45,935, containing both changes |

Resolution: the row lock makes B wait. When A commits, B applies its change to the new row version, so no update is lost.

### Scenario 2: update conflict (REPEATABLE READ)

| Step | Session | Action | Observed |
|---|---|---|---|
| 6 | A | BEGIN REPEATABLE READ, SELECT | 45,935 |
| 7 | B | BEGIN REPEATABLE READ, SELECT | 45,935 |
| 8 | A | add 1, COMMIT | Committed |
| 9 | B | add 10 | Error 40001: `could not serialize access due to concurrent update` |
| 10 | B | ROLLBACK | Transaction discarded |
| 11 | B | Retry the whole transaction | Succeeds, 45,946 |

Resolution: B's snapshot was older than A's commit, so PostgreSQL refused the update. The application must roll back and retry on SQLSTATE 40001.

## 3. Comparison and recommendation

| Level | Behaviour on the same row | Use when |
|---|---|---|
| READ COMMITTED | Waits, then updates the latest version | Simple increments such as `count = count + 1` |
| REPEATABLE READ | Fails if the row changed after the snapshot | A decision depends on values read earlier; add retry logic |

Keep transactions short: in scenario 1, B was blocked for as long as A stayed open.

## 4. Limits

| Limit | Detail |
|---|---|
| Existing rows are not checked | The rule applies only to new inserts and updates of `release_event` |
| Status changes are not checked | Changing a release to Official does not fire the rule; a second trigger on `release` would be needed |
| Inserts are not audited | The audit trigger covers UPDATE and DELETE only |
