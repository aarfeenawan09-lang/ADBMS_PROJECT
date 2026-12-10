# Task 5 - Performance analysis (measured on PostgreSQL 18, mbcore schema)

Method: `EXPLAIN (ANALYZE, BUFFERS)` in pgAdmin, one step per file in `steps/`, indexes created only for the experiment and dropped afterwards. Times are execution times of the warm run. The first Q14 run (6 min 17 s) was a cold start, reading from disk. Plans are in `plans/`.

## 1. Results

| Exp | Query | Variant | Execution (ms) | vs baseline | Buffers read | Cost of the technique |
|---|---|---|---:|---:|---:|---|
| 1A | Q14 top countries per decade | Baseline | 12,387 | - | 86,986 | - |
| 1B | | Rewrite: aggregate by country id, then join | 1,854 | 6.7x faster | 86,892 | none |
| 1C | | Covering index `release_event(year) INCLUDE (country_area_id)` | 11,636 | 1.06x faster | 21,067 | 305 MB, 21.9 s to build, VACUUM 3 s |
| 1D | | Materialised view | 7.7 | about 1,600x faster | 9 | 168 kB, built in 2.2 s, goes stale until refreshed |
| 2A | Q07 top labels per country | Baseline | 7,062 | - | 35,026 (+35,284 temp) | - |
| 2B | | Rewrite: count per label first | 3,792 | 1.9x faster | 30,815 | none |
| 2C | | Indexes `release_label(label_id)`, `label(area_id)` | 5,301 | 1.3x faster | 4,966 | 40 MB + 2.6 MB, 6.8 s to build |
| 3A | Q09 most prolific artists | Baseline | 37,698 | - | 204,204 | - |
| 3B | | Rewrite: releases per credit first, duplicate artist-credit pairs removed | 78,969 | **2.1x slower** | 1,152,915 | none |
| 3C | | Indexes `release(artist_credit_id)`, `artist_credit_name(artist_id)` | 37,603 | no real change (1.00x) | 188,939 | 67 MB + 87 MB, 36 s to build |
| 4A | Official albums per decade | Normalised joins | 690,293 | - | 12.4M | - |
| 4B | | `release_summary` (denormalised) | 1,623 | 425x faster | 91,934 | 895 MB, 10 min 23 s to build, refresh needed |

## 2. Why each result happened

| Exp | Explanation (from the plan) |
|---|---|
| 1B | The baseline joined 7.27M `release_event` rows to `area` before grouping. The rewrite groups by id first, so only about 3,000 partial rows are joined, and the planner also ran the scan in parallel with 2 workers |
| 1C | The index turned the scan into an Index Only Scan with 0 heap fetches and read 4.1x fewer buffers, but the year filter keeps 7.58M of 13.9M rows (55%). The join and aggregation of those rows still dominate, so the time barely moved. An index helps little when a query needs a large share of the table |
| 1D | The aggregate is computed once. The query then reads 1,057 pre-aggregated rows. The price is the refresh step and stale data between refreshes |
| 2B | `label_counts` was built by sorting 3.6M joined rows on disk (external merge, about 35,000 temp blocks). Counting per label first sorts and hashes about 300,000 rows instead |
| 2C | Nested loop with 127,834 index probes into `release_label`, index only. Better than baseline, but still sorts 109,165 label counts on disk. The index on `label(area_id)` was used only 2 times and the plan still seq-scans `label`, so it did not help |
| 3B | A negative result. The first version returned 21 rows but 3 differed, because it double-counted releases when an artist appeared twice in one credit. The corrected version matches the original exactly. Removing duplicates reads 7.47M `artist_credit_name` rows through the primary key, then sorts them (about 21 s), and the main joins run in a single process, while the baseline joins in parallel with 2 workers. Row estimates were also low (1.9M expected, 7.4M actual in the first join) |
| 3C | Both indexes were used only 2 times and the plan still uses hash joins with parallel sequential scans. The joins touch most of both tables, so a sequential scan is cheaper than millions of index probes. Not worth 154 MB |
| 4A/4B | The planner could not estimate a filter on `min(year)` (a computed aggregate), expected 1 row, and chose nested loops: 4,094,475 lookups in `release_pkey` and 3,714,558 in `release_group_pkey`. `release_summary` holds the answer pre-joined, so one parallel scan is enough |

## 3. Indexes that did not help (report these)

| Index | Size | Times used | Verdict |
|---|---:|---:|---|
| `exp_release_event_year_cov_ix` | 305 MB | 13 (includes accidental reruns) | Drop: 6% gain for 305 MB |
| `exp_label_area_ix` | 2.6 MB | 2 | Drop: not used by the join |
| `exp_release_credit_ix` | 67 MB | 2 | Drop |
| `exp_acn_artist_ix` | 87 MB | 2 | Drop |
| `exp_release_label_label_ix` | 40 MB | 127,836 | Useful but beaten by the rewrite. Keep only if Q07 stays in production |

## 4. Conclusions and recommendations

| # | Recommendation |
|---|---|
| 1 | Prefer query rewrites that reduce rows before joining (Q14, Q07), but always check the result against the original: see files `24` to `27` in this folder |
| 2 | Do not add indexes for queries that read more than about a third of a table (Q14 year filter, Q09) |
| 3 | Keep `release_summary` (895 MB) and rebuild it after each ETL load. It removed 11 minutes from the album-per-decade question |
| 4 | Keep `mv_events_decade_country` if the country-per-decade chart is used often, with `REFRESH MATERIALIZED VIEW` after the ETL |
| 5 | Raise `work_mem` for reporting sessions, since most plans spill sorts and hashes to disk with the default setting |
| 6 | Run `ANALYZE` after every load. Poor row estimates caused the worst plan (4A) and also appeared in 3B |

## 5. Limits of this analysis

| Limit | Detail |
|---|---|
| Single machine, single user | No concurrency. Timings depend on this laptop's disk and cache |
| 4A and 4B differ slightly in the last decade | 4A filters `first_year <= 2020`, 4B filters `decade <= 2020`, which includes 2021 to 2026. The speed comparison stands, but `27_equiv_4.sql` compares the two on 1960 to 2010 only. A fully matched 4A re-run would take 11 minutes |
| 3A and 3B were re-measured on 10-12-2026 | The rewrite was corrected after the equivalence check. 3C keeps its earlier timing |
| `track` and `recording` are sampled | Only Q12 touches them. No experiment depends on them |
