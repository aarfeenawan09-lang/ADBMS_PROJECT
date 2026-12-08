# Task 5 - measured results (fill in from the EXPLAIN plans)

| Exp | Variant | Execution ms | Main scan / join | Buffers read | Faster than baseline? | Why |
|---|---|---:|---|---:|---|---|
| 1A | Q14 baseline | | | | - | |
| 1B | Q14 rewrite (aggregate by id, then join) | | | | | |
| 1C | Q14 covering index on release_event(year) INCLUDE (country_area_id) | | | | | |
| 1D | Q14 on materialised view | | | | | |
| 2A | Q07 baseline | | | | - | |
| 2B | Q07 rewrite | | | | | |
| 2C | Q07 indexes release_label(label_id), label(area_id) | | | | | |
| 3A | Q09 baseline | | | | - | |
| 3B | Q09 rewrite | | | | | |
| 3C | Q09 indexes release(artist_credit_id), artist_credit_name(artist_id) | | | | | |
| 4A | Official albums per decade, normalised joins | | | | - | |
| 4B | Same on release_summary | | | | | |

Indexes that did not help (report them): list each with its `times_used` from pg_stat_user_indexes and the reason (for example the filter returns a large share of the table so a sequential scan is cheaper).
