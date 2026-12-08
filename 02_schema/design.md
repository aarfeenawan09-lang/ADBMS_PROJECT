# Task 2 - Schema design and normalisation (MusicBrainz, schema `mbcore`)

Raw data stays in schema `musicbrainz` (staging). The cleaned design below is built by `mbcore_ddl.sql` and filled by the Task 3 ETL.

## 1. ER diagram

```mermaid
erDiagram
    AREA_TYPE ||--o{ AREA : classifies
    AREA ||--o{ ARTIST : "located in"
    AREA ||--o{ LABEL : "based in"
    AREA ||--o{ RELEASE_EVENT : "released in"
    ARTIST_TYPE ||--o{ ARTIST : types
    GENDER ||--o{ ARTIST : describes
    ARTIST ||--o{ ARTIST_CREDIT_NAME : "credited as"
    ARTIST_CREDIT ||--|{ ARTIST_CREDIT_NAME : "is made of"
    ARTIST_CREDIT ||--o{ RELEASE_GROUP : credits
    ARTIST_CREDIT ||--o{ RELEASE : credits
    ARTIST_CREDIT ||--o{ RECORDING : credits
    ARTIST_CREDIT ||--o{ TRACK : credits
    RELEASE_GROUP_PRIMARY_TYPE ||--o{ RELEASE_GROUP : types
    RELEASE_GROUP ||--o{ RELEASE_GROUP_SECONDARY_TYPE_JOIN : has
    RELEASE_GROUP_SECONDARY_TYPE ||--o{ RELEASE_GROUP_SECONDARY_TYPE_JOIN : tags
    RELEASE_GROUP ||--|{ RELEASE : "has editions"
    RELEASE_STATUS ||--o{ RELEASE : status
    RELEASE_PACKAGING ||--o{ RELEASE : packaging
    LANGUAGE ||--o{ RELEASE : language
    SCRIPT ||--o{ RELEASE : script
    RELEASE ||--o{ RELEASE_EVENT : "released as"
    RELEASE ||--o{ RELEASE_LABEL : "issued by"
    LABEL_TYPE ||--o{ LABEL : types
    LABEL ||--o{ RELEASE_LABEL : issues
    RELEASE ||--|{ MEDIUM : contains
    MEDIUM_FORMAT ||--o{ MEDIUM : format
    MEDIUM ||--o{ TRACK : lists
    RECORDING ||--o{ TRACK : "appears as"
    RELEASE ||--o| RELEASE_SUMMARY : "summarised in"

    ARTIST {
        integer artist_id PK
        uuid gid UK
        text name
        integer artist_type_id FK
        integer area_id FK
        smallint begin_year
    }
    ARTIST_CREDIT_NAME {
        integer artist_credit_id PK
        smallint position PK
        integer artist_id FK
        text credited_name
    }
    RELEASE {
        integer release_id PK
        integer release_group_id FK
        integer artist_credit_id FK
        integer release_status_id FK
    }
    RELEASE_EVENT {
        bigint release_event_id PK
        integer release_id FK
        integer country_area_id FK
        smallint year
    }
    MEDIUM {
        integer medium_id PK
        integer release_id FK
        integer position
    }
    TRACK {
        integer track_id PK
        integer medium_id FK
        integer recording_id FK
        integer position
    }
    RELEASE_SUMMARY {
        integer release_id PK
        text credit_name
        smallint first_release_year
        integer track_count
    }
```

## 2. Functional dependencies

Universal relation R used for the analysis (a flat export a client would see): release, release group, credit, artist, area, medium, track, recording, label, release event columns.

| # | Functional dependency | Table it becomes |
|---|---|---|
| F1 | release_id -> name, barcode, status_id, packaging_id, language_id, script_id, release_group_id, artist_credit_id, quality | `release` |
| F2 | release_group_id -> name, primary_type_id, artist_credit_id | `release_group` |
| F3 | (artist_credit_id, position) -> artist_id, credited_name, join_phrase | `artist_credit_name` |
| F4 | artist_id -> name, sort_name, artist_type_id, gender_id, area_id, begin_area_id, end_area_id, dates, ended | `artist` |
| F5 | area_id -> name, area_type_id, is_country | `area` |
| F6 | medium_id -> release_id, position, medium_format_id, name; also (release_id, position) -> medium_id | `medium` |
| F7 | track_id -> medium_id, position, number, name, recording_id, artist_credit_id, length, is_data_track; also (medium_id, position) -> track_id | `track` |
| F8 | recording_id -> name, artist_credit_id, length, is_video | `recording` |
| F9 | label_id -> name, label_type_id, area_id, label_code, dates, ended | `label` |
| F10 | release_label_id -> release_id, label_id, catalog_number | `release_label` |
| F11 | (release_id, country_area_id) -> year, month, day | `release_event` |
| F12 | status_id -> status name; packaging_id -> name; primary_type_id -> name; artist_type_id -> name; gender_id -> name; area_type_id -> name; medium_format_id -> name, year, has_discids; language_id -> name, iso codes; script_id -> name, iso code | 11 lookup tables |
| F13 | (release_group_id, secondary_type_id) -> (no attributes) | `release_group_secondary_type_join` |

## 3. Normalisation steps

| Step | Problem in the flat relation | Decomposition |
|---|---|---|
| 1NF | Repeating groups: several artists per credit, several labels per release, several countries per release, several secondary types per release group | Separate rows in `artist_credit_name`, `release_label`, `release_event`, `release_group_secondary_type_join`. All date parts are atomic (year, month, day) because partial dates are real in the data |
| 2NF | Attributes of artist, release, medium and recording repeat for every row of the composite key (release, track, label, country, ...) | One table per determinant: F1, F2, F4, F6, F7, F8, F9 |
| 3NF | Transitive dependencies: release -> status_id -> status name, artist -> type_id -> type name, medium -> format_id -> format name, and similar | Lookup tables (F12). Area name and type are held once in `area` |
| BCNF | Check every determinant is a superkey | All determinants above are keys of their table. `medium` and `track` have two candidate keys (surrogate id and natural key), both are determinants and both superkeys, so BCNF holds. `language` has several ISO code candidate keys, also fine |

Derived attributes removed from the raw design, because they depend on rows of other tables and go stale on update (update anomaly):

| Raw column | Why dropped | Replacement |
|---|---|---|
| `artist_credit.artist_count` | = count of `artist_credit_name` rows | `v_artist_credit.artist_count` |
| `artist_credit.name` | = concatenation of credited names and join phrases | `v_artist_credit.credit_name` |
| `artist_credit.ref_count` | = number of releases, recordings, tracks using the credit | computed on demand |
| `medium.track_count` | = count of `track` rows (and would not match the sampled tracks) | `COUNT(*)` on `track` |
| `edits_pending` (all tables) | MusicBrainz voting workflow, not analytical | dropped |

## 4. Other differences from the raw schema

| Change | Reason |
|---|---|
| `release_country` + `release_unknown_country` merged into `release_event` (country may be NULL) | Same fact stored in two tables; one place for release dates |
| `country_area` folded into `area.is_country` | A one-column subset table |
| Area and label month/day dropped (99.9% and 95% NULL) | No business question needs them |
| Code-table columns `parent`, `child_order`, `description`, `gid` dropped | Unused, 60-100% NULL |
| `track.length` and `recording.length` > 4 hours kept but flagged by `length_outlier` | Task 1 found 746 and 753 outliers; flag instead of deleting |
| Invalid years (artist, label outside 1000-2026; release year outside 1900-2026) are rejected by CHECK | ETL sets them NULL and logs the count (161 and 1,841 rows found in Task 1) |

## 5. Deliberate denormalisation: `release_summary`

| Item | Detail |
|---|---|
| What | One row per release holding release name, credit display name, primary type, status, first release year, counts of countries, labels, mediums, tracks, and a list of formats |
| Why | Business questions 1, 2 and 5 otherwise join 6 to 8 tables over `release_event` (13.4M rows), `medium` (6.6M) and `artist_credit_name` (7.5M) for each dashboard query |
| Cost | Duplicated data and a refresh step (rebuilt by the ETL; `refreshed_at` records when). Stale between refreshes |
| Evidence | Task 5 will compare EXPLAIN ANALYZE of the normalised join with the same question on `release_summary` and report the measured difference |

## 6. Keys and constraints

| Type | Where |
|---|---|
| Primary keys | Every table; natural composite keys on `artist_credit_name` and the secondary-type join table |
| Foreign keys | All relationships in the diagram; `ON DELETE CASCADE` only on child rows that cannot live alone (credit names, events, labels, mediums, tracks, summary) |
| UNIQUE | `gid` on all entities, lookup names, `(release_id, position)` on `medium`, `(medium_id, position)` on `track`, one event per `(release, country)` and one with unknown country |
| NOT NULL | Names, keys and credits that every row must have |
| CHECK | Month 1-12, day 1-31, year ranges, end year >= begin year, length > 0, quality -1 to 2, positions >= 0 or 1, non-empty names |
| Open question | `release_event.country_area_id` points to `area`, not only to countries; the ETL loads only areas flagged `is_country` there |

## 7. First indexing plan

See `mbcore_indexes.sql` (created after the ETL load for speed).

| Index | Supports |
|---|---|
| `release (release_group_id)`, `release (artist_credit_id)` | Release group to editions, credit to releases |
| `track (recording_id)`, `artist_credit_name (artist_id)` | Reverse lookups |
| `release_event (year)` and `(country_area_id, year)` | Releases by country and decade (BQ 1) |
| `release_label (label_id)` | Label catalogue size (BQ 2) |
| `artist (area_id)`, `label (area_id)` | Metadata completeness by area (BQ 3) |
| `release_summary (first_release_year)` and `(primary_type, first_release_year)` | Dashboard queries (BQ 1, 5) |
| Deliberately not indexed | Low-cardinality foreign keys (status, packaging, type, gender); Task 5 tests this |
