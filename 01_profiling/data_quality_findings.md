# Task 1 - Data quality findings (MusicBrainz, loaded 2026-12-08)

Scope: 26 core tables, 199 columns. Full data for all tables except `track` (4,953,003 of 59,422,336 rows, every 12th medium) and `recording` (4,539,250 rows used by the sampled tracks).

## 1. Anomalies found (feeds the Task 3 transformation log)

| # | Table.field | Check | Rows affected | Observation | Planned handling (Task 3) |
|---|---|---|---|---|---|
| 1 | artist.ended / end_date_year | ended = true but no end year | 30,324 | End date unknown, not an error | Keep; flag as "end date unknown" |
| 2 | artist.end_date_year | end year < begin year | 2 | Impossible order | Set end date NULL, log |
| 3 | artist.begin_date_year | outside 1000-2026 | 161 (range -535 to 4428) | Typos and future years | NULL out invalid years, log |
| 4 | release_country.date_year | outside 1900-2026 | 1,841 (range 206 to 3006) | Typos and future years | NULL out invalid years, log |
| 5 | recording.length | > 4 hours | 753 (max 522,076,000 ms) | Outlier durations | Flag, do not delete |
| 6 | track.length | > 4 hours | 746 (max 720,255,000 ms) | Outlier durations | Flag, do not delete |
| 7 | track.position | < 1 | 106 | Probably position 0 (hidden pre-gap track) | Inspect, keep if valid |
| 8 | medium.track_count | range 0 to 2,609 | - | 0 means no track list; 2,609 is extreme | Flag extremes |

Checks that found nothing: empty names (artist, release, recording), names with leading/trailing spaces, months outside 1-12, days outside 1-31, label end before begin, negative track_count, recording/track length <= 0.

## 2. Duplicates and keys

| Check | Result | Reading |
|---|---|---|
| Artists sharing name + comment | 0 groups | MusicBrainz keeps (name, comment) unique |
| Most repeated artist names | Indigo 250, Legion 110, Vortex 88, Merlin 87 | Legitimate homonyms, not duplicates |
| Duplicate gid (artist, release, recording) | 0 | Good key integrity |

## 3. NULL profile highlights

| Pattern | Examples | Reading |
|---|---|---|
| Partial dates | area date parts 99.9% NULL; label 86-99%; artist begin_date_year 80% | Dates are often year-only or absent |
| Incomplete artist metadata | artist.area 50.3%, gender 57.7%, begin_area 83.5% NULL | Data-quality gap for business question 3 |
| Incomplete label metadata | label.type 55.9%, area 51.1%, label_code 98.0% NULL | Labels poorly described |
| Structural NULLs | end_area 97.5%, end_date_year 94.8% (artists still active); `parent` 100% NULL in 6 code tables; language ISO codes 94-98% | Expected, not errors |

Distinct counts in `column_profile.csv` are PostgreSQL planner estimates (sampled by ANALYZE); NULL counts and row counts are exact.

## 4. Coded values (loaded code tables)

| Code table | Codes | Main values |
|---|---|---|
| area_type | 9 | 1 Country, 2 Subdivision, 3 City, 4 Municipality, 5 District, 6 Island, 7 County, 8 Military base, 9 Indigenous territory |
| artist_type | 6 | 1 Person, 2 Group, 3 Other, 4 Character, 5 Orchestra, 6 Choir |
| gender | 5 | 1 Male, 2 Female, 3 Other, 4 Not applicable, 5 Non-binary |
| label_type | 12 | 1 Distributor, 2 Holding, 3 Production, 4 Original Production, 5 Bootleg Production, 6 Reissue Production, 7 Publisher, 8 Rights Society, 9 Imprint, 10 Manufacturer, 11 Creative Agency, 12 Broadcaster |
| release_status | 7 | 1 Official, 2 Promotion, 3 Bootleg, 4 Pseudo-Release, 5 Withdrawn, 6 Cancelled, 38 Expunged |
| release_group_primary_type | 5 | 1 Album, 2 Single, 3 EP, 11 Other, 12 Broadcast |
| release_group_secondary_type | 12 | 1 Compilation, 2 Soundtrack, 3 Spokenword, 4 Interview, 5 Audiobook, 6 Live, 7 Remix, 8 DJ-mix, 9 Mixtape/Street, 10 Demo, 11 Audio drama, 12 Field recording |
| release_packaging | 24 | 1 Jewel Case, 2 Slim Jewel Case, 3 Digipak, 4 Cardboard/Paper Sleeve, 5 Other, 6 Keep Case, 7 None, 8 Cassette Case, 9 Book, ... |
| medium_format | 115 | 1 CD, 2 DVD, 7 Vinyl, 8 Cassette, 12 Digital Media, 13 Other, 20 Blu-ray, 29 7" Vinyl, 31 12" Vinyl, ... (full list in coded_values.csv) |

Note: the id column is not contiguous (for example release_status 38, medium_format 128-211) because MusicBrainz never reuses ids of removed codes.
