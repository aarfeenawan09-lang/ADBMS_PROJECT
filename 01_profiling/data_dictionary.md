# Data dictionary - MusicBrainz (Task 1)

Source: MusicBrainz full export `mbdump.tar.bz2` (folder 20261205-002220), loaded 2026-12-08 into PostgreSQL 18, schema `musicbrainz`. Row counts and NULL percentages are exact (`profile_tables.sql`). `track` and `recording` are samples (see findings). Code lists are in `data_quality_findings.md` section 4.

## Tables in scope

| Table | Role | Rows | Columns | Purpose |
|---|---|---:|---:|---|
| `area` | Entity | 120,175 | 14 | Places: countries, subdivisions, cities. Used for artist and label locations. |
| `area_type` | Lookup | 9 | 6 | Types of area. |
| `artist` | Entity | 3,061,239 | 19 | People, groups, orchestras and other credited creators. |
| `artist_credit` | Entity | 3,998,188 | 7 | A credit line (one or more artists) attached to releases, recordings and tracks. |
| `artist_credit_name` | Link | 7,465,419 | 5 | Resolves an artist credit into its ordered list of artists (many-to-many). |
| `artist_type` | Lookup | 6 | 6 | Types of artist. |
| `country_area` | Link | 258 | 1 | Subset of area that are countries; used by release_country. |
| `gender` | Lookup | 5 | 6 | Gender values for artists. |
| `label` | Entity | 358,241 | 16 | Record labels and related companies. |
| `label_type` | Lookup | 12 | 6 | Types of label. |
| `language` | Lookup | 7,846 | 7 | Languages with ISO codes. |
| `medium` | Entity | 6,562,805 | 9 | A disc, tape or other physical or digital medium belonging to a release. |
| `medium_format` | Lookup | 115 | 8 | Medium formats: CD, vinyl, digital, ... |
| `recording` | Entity | 4,539,250 | 9 | A unique audio recording (sampled to recordings used by the sampled tracks). |
| `release` | Entity | 5,986,825 | 14 | A concrete edition of a release group (one product). |
| `release_country` | Link | 13,408,235 | 5 | Release events: a release in a country with a date. |
| `release_group` | Entity | 4,689,479 | 8 | Abstract album, single or EP; groups the editions (releases) of one title. |
| `release_group_primary_type` | Lookup | 5 | 6 | Primary types: album, single, EP, ... |
| `release_group_secondary_type` | Lookup | 12 | 6 | Secondary types: live, compilation, ... |
| `release_group_secondary_type_join` | Link | 998,798 | 3 | Assigns secondary types (live, compilation, ...) to release groups. |
| `release_label` | Link | 5,112,755 | 5 | Which label released a release, with catalogue number. |
| `release_packaging` | Lookup | 24 | 6 | Packaging types. |
| `release_status` | Lookup | 7 | 6 | Release status values. |
| `release_unknown_country` | Link | 498,077 | 4 | Release events where the country is not known. |
| `script` | Lookup | 159 | 5 | Writing systems with ISO codes. |
| `track` | Entity | 4,953,003 | 12 | A track on a medium (sampled: every 12th medium). |

## Columns

### area

Entity, 120,175 rows. Places: countries, subdivisions, cities. Used for artist and label locations.

| Column | Type | NULL % | Meaning |
|---|---|---:|---|
| `id` | integer | 0.00 | Surrogate primary key |
| `gid` | uuid | 0.00 | Public UUID (MBID) used in MusicBrainz URLs; stable across merges |
| `name` | character varying | 0.00 | Place name (country, city, subdivision, ...) |
| `type` | integer | 0.03 | FK to area_type.id: kind of place |
| `edits_pending` | integer | 0.00 | Number of open edits on this row in MusicBrainz voting workflow (editorial, not analytic) |
| `last_updated` | timestamp with time zone | 0.00 | Timestamp of the last change to the row |
| `begin_date_year` | smallint | 99.96 | Start date: year (partial dates are allowed) |
| `begin_date_month` | smallint | 99.97 | Start date: month 1-12 (often NULL) |
| `begin_date_day` | smallint | 99.98 | Start date: day 1-31 (often NULL) |
| `end_date_year` | smallint | 99.93 | End date: year (partial dates are allowed) |
| `end_date_month` | smallint | 99.96 | End date: month 1-12 (often NULL) |
| `end_date_day` | smallint | 99.96 | End date: day 1-31 (often NULL) |
| `ended` | boolean | 0.00 | TRUE if the entity has ended (artist died or disbanded, label dissolved, area dissolved) |
| `comment` | character varying | 0.00 | Disambiguation text that separates entities sharing the same name |

### artist

Entity, 3,061,239 rows. People, groups, orchestras and other credited creators.

| Column | Type | NULL % | Meaning |
|---|---|---:|---|
| `id` | integer | 0.00 | Surrogate primary key |
| `gid` | uuid | 0.00 | Public UUID (MBID) used in MusicBrainz URLs; stable across merges |
| `name` | character varying | 0.00 | Artist name as normally written |
| `sort_name` | character varying | 0.00 | Name used for alphabetical sorting (for example "Beatles, The") |
| `begin_date_year` | smallint | 79.97 | Start date: year (partial dates are allowed) |
| `begin_date_month` | smallint | 88.72 | Start date: month 1-12 (often NULL) |
| `begin_date_day` | smallint | 89.45 | Start date: day 1-31 (often NULL) |
| `end_date_year` | smallint | 94.83 | End date: year (partial dates are allowed) |
| `end_date_month` | smallint | 96.57 | End date: month 1-12 (often NULL) |
| `end_date_day` | smallint | 96.75 | End date: day 1-31 (often NULL) |
| `type` | integer | 22.71 | FK to artist_type.id: person, group, orchestra, ... |
| `area` | integer | 50.31 | FK to area.id: area the artist is associated with |
| `gender` | integer | 57.69 | FK to gender.id (applies to persons) |
| `comment` | character varying | 0.00 | Disambiguation text that separates entities sharing the same name |
| `edits_pending` | integer | 0.00 | Number of open edits on this row in MusicBrainz voting workflow (editorial, not analytic) |
| `last_updated` | timestamp with time zone | 4.43 | Timestamp of the last change to the row |
| `ended` | boolean | 0.00 | TRUE if the entity has ended (artist died or disbanded, label dissolved, area dissolved) |
| `begin_area` | integer | 83.45 | FK to area.id: birth place or formation place |
| `end_area` | integer | 97.47 | FK to area.id: death place or dissolution place |

### artist_credit

Entity, 3,998,188 rows. A credit line (one or more artists) attached to releases, recordings and tracks.

| Column | Type | NULL % | Meaning |
|---|---|---:|---|
| `id` | integer | 0.00 | Surrogate primary key |
| `name` | character varying | 0.00 | Credit string as displayed (for example "A feat. B") |
| `artist_count` | smallint | 0.00 | Number of artists in the credit |
| `ref_count` | integer | 0.00 | Number of releases, recordings and tracks that use this credit |
| `created` | timestamp with time zone | 0.00 | Timestamp when the row was created |
| `edits_pending` | integer | 0.00 | Number of open edits on this row in MusicBrainz voting workflow (editorial, not analytic) |
| `gid` | uuid | 0.00 | Public UUID (MBID) used in MusicBrainz URLs; stable across merges |

### artist_credit_name

Link, 7,465,419 rows. Resolves an artist credit into its ordered list of artists (many-to-many).

| Column | Type | NULL % | Meaning |
|---|---|---:|---|
| `artist_credit` | integer | 0.00 | FK to artist_credit.id (part of key) |
| `position` | smallint | 0.00 | Order of this artist within the credit (part of key) |
| `artist` | integer | 0.00 | FK to artist.id |
| `name` | character varying | 0.00 | Name of the artist as credited on this release |
| `join_phrase` | text | 0.00 | Text joining this name to the next (for example " feat. ") |

### country_area

Link, 258 rows. Subset of area that are countries; used by release_country.

| Column | Type | NULL % | Meaning |
|---|---|---:|---|
| `area` | integer | 0.00 | FK to area.id; the areas that are countries (primary key) |

### label

Entity, 358,241 rows. Record labels and related companies.

| Column | Type | NULL % | Meaning |
|---|---|---:|---|
| `id` | integer | 0.00 | Surrogate primary key |
| `gid` | uuid | 0.00 | Public UUID (MBID) used in MusicBrainz URLs; stable across merges |
| `name` | character varying | 0.00 | Label name |
| `begin_date_year` | smallint | 85.77 | Start date: year (partial dates are allowed) |
| `begin_date_month` | smallint | 94.90 | Start date: month 1-12 (often NULL) |
| `begin_date_day` | smallint | 95.98 | Start date: day 1-31 (often NULL) |
| `end_date_year` | smallint | 97.64 | End date: year (partial dates are allowed) |
| `end_date_month` | smallint | 99.23 | End date: month 1-12 (often NULL) |
| `end_date_day` | smallint | 99.44 | End date: day 1-31 (often NULL) |
| `label_code` | integer | 97.98 | Numeric label code (LC number), identifies a label on physical releases |
| `type` | integer | 55.85 | FK to label_type.id |
| `area` | integer | 51.13 | FK to area.id: where the label is based |
| `comment` | character varying | 0.00 | Disambiguation text that separates entities sharing the same name |
| `edits_pending` | integer | 0.00 | Number of open edits on this row in MusicBrainz voting workflow (editorial, not analytic) |
| `last_updated` | timestamp with time zone | 4.08 | Timestamp of the last change to the row |
| `ended` | boolean | 0.00 | TRUE if the entity has ended (artist died or disbanded, label dissolved, area dissolved) |

### medium

Entity, 6,562,805 rows. A disc, tape or other physical or digital medium belonging to a release.

| Column | Type | NULL % | Meaning |
|---|---|---:|---|
| `id` | integer | 0.00 | Surrogate primary key |
| `release` | integer | 0.00 | FK to release.id |
| `position` | integer | 0.00 | Disc number within the release |
| `format` | integer | 3.75 | FK to medium_format.id: CD, vinyl, digital, ... |
| `name` | character varying | 0.00 | Optional disc title |
| `edits_pending` | integer | 0.00 | Number of open edits on this row in MusicBrainz voting workflow (editorial, not analytic) |
| `last_updated` | timestamp with time zone | 0.00 | Timestamp of the last change to the row |
| `track_count` | integer | 0.00 | Number of tracks on the medium (0 means no track list) |
| `gid` | uuid | 0.00 | Public UUID (MBID) used in MusicBrainz URLs; stable across merges |

### recording

Entity, 4,539,250 rows. A unique audio recording (sampled to recordings used by the sampled tracks).

| Column | Type | NULL % | Meaning |
|---|---|---:|---|
| `id` | integer | 0.00 | Surrogate primary key |
| `gid` | uuid | 0.00 | Public UUID (MBID) used in MusicBrainz URLs; stable across merges |
| `name` | character varying | 0.00 | Recording title |
| `artist_credit` | integer | 0.00 | FK to artist_credit.id |
| `length` | integer | 7.89 | Duration in milliseconds |
| `comment` | character varying | 0.00 | Disambiguation text that separates entities sharing the same name |
| `edits_pending` | integer | 0.00 | Number of open edits on this row in MusicBrainz voting workflow (editorial, not analytic) |
| `last_updated` | timestamp with time zone | 11.63 | Timestamp of the last change to the row |
| `video` | boolean | 0.00 | TRUE if the recording is a video |

### release

Entity, 5,986,825 rows. A concrete edition of a release group (one product).

| Column | Type | NULL % | Meaning |
|---|---|---:|---|
| `id` | integer | 0.00 | Surrogate primary key |
| `gid` | uuid | 0.00 | Public UUID (MBID) used in MusicBrainz URLs; stable across merges |
| `name` | character varying | 0.00 | Release title |
| `artist_credit` | integer | 0.00 | FK to artist_credit.id |
| `release_group` | integer | 0.00 | FK to release_group.id: the album or single this edition belongs to |
| `status` | integer | 4.80 | FK to release_status.id: official, promotion, bootleg, ... |
| `packaging` | integer | 40.98 | FK to release_packaging.id: jewel case, digipak, ... |
| `language` | integer | 14.42 | FK to language.id: language of the track listing |
| `script` | integer | 13.85 | FK to script.id: writing system of the track listing |
| `barcode` | character varying | 39.37 | Barcode (EAN or UPC) as text |
| `comment` | character varying | 0.00 | Disambiguation text that separates entities sharing the same name |
| `edits_pending` | integer | 0.00 | Number of open edits on this row in MusicBrainz voting workflow (editorial, not analytic) |
| `quality` | smallint | 0.00 | Data-quality rating of the release entry (-1 default, 0 low, 1 normal, 2 high) |
| `last_updated` | timestamp with time zone | 1.59 | Timestamp of the last change to the row |

### release_country

Link, 13,408,235 rows. Release events: a release in a country with a date.

| Column | Type | NULL % | Meaning |
|---|---|---:|---|
| `release` | integer | 0.00 | FK to release.id (part of key) |
| `country` | integer | 0.00 | FK to country_area.area (part of key) |
| `date_year` | smallint | 2.32 | Release date in that country: year |
| `date_month` | smallint | 13.55 | Release date in that country: month |
| `date_day` | smallint | 14.87 | Release date in that country: day |

### release_group

Entity, 4,689,479 rows. Abstract album, single or EP; groups the editions (releases) of one title.

| Column | Type | NULL % | Meaning |
|---|---|---:|---|
| `id` | integer | 0.00 | Surrogate primary key |
| `gid` | uuid | 0.00 | Public UUID (MBID) used in MusicBrainz URLs; stable across merges |
| `name` | character varying | 0.00 | Title shared by all editions |
| `artist_credit` | integer | 0.00 | FK to artist_credit.id |
| `type` | integer | 2.23 | FK to release_group_primary_type.id: album, single, EP, ... |
| `comment` | character varying | 0.00 | Disambiguation text that separates entities sharing the same name |
| `edits_pending` | integer | 0.00 | Number of open edits on this row in MusicBrainz voting workflow (editorial, not analytic) |
| `last_updated` | timestamp with time zone | 0.00 | Timestamp of the last change to the row |

### release_group_secondary_type_join

Link, 998,798 rows. Assigns secondary types (live, compilation, ...) to release groups.

| Column | Type | NULL % | Meaning |
|---|---|---:|---|
| `release_group` | integer | 0.00 | FK to release_group.id (part of key) |
| `secondary_type` | integer | 0.00 | FK to release_group_secondary_type.id (part of key) |
| `created` | timestamp with time zone | 0.00 | Timestamp when the row was created |

### release_label

Link, 5,112,755 rows. Which label released a release, with catalogue number.

| Column | Type | NULL % | Meaning |
|---|---|---:|---|
| `id` | integer | 0.00 | Surrogate primary key |
| `release` | integer | 0.00 | FK to release.id |
| `label` | integer | 1.25 | FK to label.id (NULL when only a catalogue number is known) |
| `catalog_number` | character varying | 37.17 | Catalogue number printed on the release |
| `last_updated` | timestamp with time zone | 0.00 | Timestamp of the last change to the row |

### release_unknown_country

Link, 498,077 rows. Release events where the country is not known.

| Column | Type | NULL % | Meaning |
|---|---|---:|---|
| `release` | integer | 0.00 | FK to release.id |
| `date_year` | smallint | 0.01 | Release date with unknown country: year |
| `date_month` | smallint | 30.07 | Release date with unknown country: month |
| `date_day` | smallint | 33.39 | Release date with unknown country: day |

### track

Entity, 4,953,003 rows. A track on a medium (sampled: every 12th medium).

| Column | Type | NULL % | Meaning |
|---|---|---:|---|
| `id` | integer | 0.00 | Surrogate primary key |
| `gid` | uuid | 0.00 | Public UUID (MBID) used in MusicBrainz URLs; stable across merges |
| `recording` | integer | 0.00 | FK to recording.id |
| `medium` | integer | 0.00 | FK to medium.id |
| `position` | integer | 0.00 | Order of the track on the medium |
| `number` | text | 0.00 | Track number as printed (text, for example "A1") |
| `name` | character varying | 0.00 | Track title as printed on the release |
| `artist_credit` | integer | 0.00 | FK to artist_credit.id |
| `length` | integer | 9.36 | Duration in milliseconds |
| `edits_pending` | integer | 0.00 | Number of open edits on this row in MusicBrainz voting workflow (editorial, not analytic) |
| `last_updated` | timestamp with time zone | 0.00 | Timestamp of the last change to the row |
| `is_data_track` | boolean | 0.00 | TRUE if the track is data, not audio |

### area_type

Lookup, 9 rows. Types of area.

| Column | Type | NULL % | Meaning |
|---|---|---:|---|
| `id` | integer | 0.00 | Surrogate primary key |
| `name` | character varying | 0.00 | Display name of the code |
| `parent` | integer | 100.00 | Parent code in a hierarchy of codes (mostly NULL) |
| `child_order` | integer | 0.00 | Display order among sibling codes |
| `description` | text | 0.00 | Free-text explanation of the code |
| `gid` | uuid | 0.00 | Public UUID (MBID) used in MusicBrainz URLs; stable across merges |

### artist_type

Lookup, 6 rows. Types of artist.

| Column | Type | NULL % | Meaning |
|---|---|---:|---|
| `id` | integer | 0.00 | Surrogate primary key |
| `name` | character varying | 0.00 | Display name of the code |
| `parent` | integer | 66.67 | Parent code in a hierarchy of codes (mostly NULL) |
| `child_order` | integer | 0.00 | Display order among sibling codes |
| `description` | text | 16.67 | Free-text explanation of the code |
| `gid` | uuid | 0.00 | Public UUID (MBID) used in MusicBrainz URLs; stable across merges |

### gender

Lookup, 5 rows. Gender values for artists.

| Column | Type | NULL % | Meaning |
|---|---|---:|---|
| `id` | integer | 0.00 | Surrogate primary key |
| `name` | character varying | 0.00 | Display name of the code |
| `parent` | integer | 100.00 | Parent code in a hierarchy of codes (mostly NULL) |
| `child_order` | integer | 0.00 | Display order among sibling codes |
| `description` | text | 80.00 | Free-text explanation of the code |
| `gid` | uuid | 0.00 | Public UUID (MBID) used in MusicBrainz URLs; stable across merges |

### label_type

Lookup, 12 rows. Types of label.

| Column | Type | NULL % | Meaning |
|---|---|---:|---|
| `id` | integer | 0.00 | Surrogate primary key |
| `name` | character varying | 0.00 | Display name of the code |
| `parent` | integer | 75.00 | Parent code in a hierarchy of codes (mostly NULL) |
| `child_order` | integer | 0.00 | Display order among sibling codes |
| `description` | text | 58.33 | Free-text explanation of the code |
| `gid` | uuid | 0.00 | Public UUID (MBID) used in MusicBrainz URLs; stable across merges |

### language

Lookup, 7,846 rows. Languages with ISO codes.

| Column | Type | NULL % | Meaning |
|---|---|---:|---|
| `id` | integer | 0.00 | Surrogate primary key |
| `iso_code_2t` | character | 93.82 | ISO 639-2 code (terminology) |
| `iso_code_2b` | character | 93.82 | ISO 639-2 code (bibliographic) |
| `iso_code_1` | character | 97.63 | ISO 639-1 two-letter code |
| `name` | character varying | 0.00 | Language name in English |
| `frequency` | smallint | 0.00 | Display priority flag: 0 hides the language from selection lists, higher shows it more prominently |
| `iso_code_3` | character | 0.84 | ISO 639-3 three-letter code |

### medium_format

Lookup, 115 rows. Medium formats: CD, vinyl, digital, ...

| Column | Type | NULL % | Meaning |
|---|---|---:|---|
| `id` | integer | 0.00 | Surrogate primary key |
| `name` | character varying | 0.00 | Format name |
| `parent` | integer | 13.91 | Parent code in a hierarchy of codes (mostly NULL) |
| `child_order` | integer | 0.00 | Display order among sibling codes |
| `year` | smallint | 14.78 | Year the format was introduced |
| `has_discids` | boolean | 0.00 | TRUE if discs of this format can have disc IDs |
| `description` | text | 66.09 | Free-text explanation of the code |
| `gid` | uuid | 0.00 | Public UUID (MBID) used in MusicBrainz URLs; stable across merges |

### release_group_primary_type

Lookup, 5 rows. Primary types: album, single, EP, ...

| Column | Type | NULL % | Meaning |
|---|---|---:|---|
| `id` | integer | 0.00 | Surrogate primary key |
| `name` | character varying | 0.00 | Display name of the code |
| `parent` | integer | 100.00 | Parent code in a hierarchy of codes (mostly NULL) |
| `child_order` | integer | 0.00 | Display order among sibling codes |
| `description` | text | 0.00 | Free-text explanation of the code |
| `gid` | uuid | 0.00 | Public UUID (MBID) used in MusicBrainz URLs; stable across merges |

### release_group_secondary_type

Lookup, 12 rows. Secondary types: live, compilation, ...

| Column | Type | NULL % | Meaning |
|---|---|---:|---|
| `id` | integer | 0.00 | Surrogate primary key |
| `name` | text | 0.00 | Secondary type name (compilation, live, remix, ...) |
| `parent` | integer | 100.00 | Parent code in a hierarchy of codes (mostly NULL) |
| `child_order` | integer | 0.00 | Display order among sibling codes |
| `description` | text | 0.00 | Free-text explanation of the code |
| `gid` | uuid | 0.00 | Public UUID (MBID) used in MusicBrainz URLs; stable across merges |

### release_packaging

Lookup, 24 rows. Packaging types.

| Column | Type | NULL % | Meaning |
|---|---|---:|---|
| `id` | integer | 0.00 | Surrogate primary key |
| `name` | character varying | 0.00 | Display name of the code |
| `parent` | integer | 100.00 | Parent code in a hierarchy of codes (mostly NULL) |
| `child_order` | integer | 0.00 | Display order among sibling codes |
| `description` | text | 58.33 | Free-text explanation of the code |
| `gid` | uuid | 0.00 | Public UUID (MBID) used in MusicBrainz URLs; stable across merges |

### release_status

Lookup, 7 rows. Release status values.

| Column | Type | NULL % | Meaning |
|---|---|---:|---|
| `id` | integer | 0.00 | Surrogate primary key |
| `name` | character varying | 0.00 | Display name of the code |
| `parent` | integer | 100.00 | Parent code in a hierarchy of codes (mostly NULL) |
| `child_order` | integer | 0.00 | Display order among sibling codes |
| `description` | text | 0.00 | Free-text explanation of the code |
| `gid` | uuid | 0.00 | Public UUID (MBID) used in MusicBrainz URLs; stable across merges |

### script

Lookup, 159 rows. Writing systems with ISO codes.

| Column | Type | NULL % | Meaning |
|---|---|---:|---|
| `id` | integer | 0.00 | Surrogate primary key |
| `iso_code` | character | 0.00 | ISO 15924 four-letter script code |
| `iso_number` | character | 0.00 | ISO 15924 three-digit script number |
| `name` | character varying | 0.00 | Script name |
| `frequency` | smallint | 0.00 | Display priority flag (0 hidden) |
