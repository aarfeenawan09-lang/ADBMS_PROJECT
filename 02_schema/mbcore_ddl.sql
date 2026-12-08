-- Task 2: cleaned 3NF schema "mbcore" (target of the Task 3 ETL)
-- Run in psql:  \i 'D:/MB/repo/02_schema/mbcore_ddl.sql'
-- Source (raw/staging) schema stays untouched in schema "musicbrainz".
-- Indexes beyond keys are in mbcore_indexes.sql (create AFTER the ETL load).

CREATE SCHEMA IF NOT EXISTS mbcore;
SET search_path = mbcore, public;

-- ---------------------------------------------------------------- lookups
CREATE TABLE area_type                  (area_type_id integer PRIMARY KEY, name text NOT NULL UNIQUE);
CREATE TABLE artist_type                (artist_type_id integer PRIMARY KEY, name text NOT NULL UNIQUE);
CREATE TABLE gender                     (gender_id integer PRIMARY KEY, name text NOT NULL UNIQUE);
CREATE TABLE label_type                 (label_type_id integer PRIMARY KEY, name text NOT NULL UNIQUE);
CREATE TABLE release_status             (release_status_id integer PRIMARY KEY, name text NOT NULL UNIQUE);
CREATE TABLE release_packaging          (release_packaging_id integer PRIMARY KEY, name text NOT NULL UNIQUE);
CREATE TABLE release_group_primary_type (primary_type_id integer PRIMARY KEY, name text NOT NULL UNIQUE);
CREATE TABLE release_group_secondary_type (secondary_type_id integer PRIMARY KEY, name text NOT NULL UNIQUE);

CREATE TABLE medium_format (
  medium_format_id integer PRIMARY KEY,
  name             text    NOT NULL UNIQUE,
  introduced_year  smallint CHECK (introduced_year BETWEEN 1000 AND 2026),
  has_discids      boolean NOT NULL DEFAULT false
);

CREATE TABLE language (
  language_id integer PRIMARY KEY,
  name        text NOT NULL,
  iso_code_1  varchar(2),
  iso_code_3  varchar(3)
);
CREATE UNIQUE INDEX language_iso3_uq ON language (iso_code_3) WHERE iso_code_3 IS NOT NULL;

CREATE TABLE script (
  script_id integer PRIMARY KEY,
  name      text NOT NULL,
  iso_code  varchar(4) NOT NULL UNIQUE
);

-- ---------------------------------------------------------------- area
-- country_area (subset of area) is folded in as a flag
CREATE TABLE area (
  area_id      integer PRIMARY KEY,
  gid          uuid    NOT NULL UNIQUE,
  name         text    NOT NULL CHECK (btrim(name) <> ''),
  area_type_id integer REFERENCES area_type,
  is_country   boolean NOT NULL DEFAULT false
);

-- ---------------------------------------------------------------- artist
CREATE TABLE artist (
  artist_id       integer PRIMARY KEY,
  gid             uuid    NOT NULL UNIQUE,
  name            text    NOT NULL CHECK (btrim(name) <> ''),
  sort_name       text    NOT NULL,
  artist_type_id  integer REFERENCES artist_type,
  gender_id       integer REFERENCES gender,
  area_id         integer REFERENCES area,
  begin_area_id   integer REFERENCES area,
  end_area_id     integer REFERENCES area,
  begin_year      smallint CHECK (begin_year BETWEEN 1000 AND 2026),
  begin_month     smallint CHECK (begin_month BETWEEN 1 AND 12),
  begin_day       smallint CHECK (begin_day BETWEEN 1 AND 31),
  end_year        smallint CHECK (end_year BETWEEN 1000 AND 2026),
  end_month       smallint CHECK (end_month BETWEEN 1 AND 12),
  end_day         smallint CHECK (end_day BETWEEN 1 AND 31),
  ended           boolean NOT NULL DEFAULT false,
  comment         text,
  CONSTRAINT artist_end_after_begin CHECK (end_year IS NULL OR begin_year IS NULL OR end_year >= begin_year)
);

-- ---------------------------------------------------------------- artist credit
-- artist_count, ref_count and the credit display name are derived values and are NOT stored here
-- (see view v_artist_credit and the denormalised release_summary)
CREATE TABLE artist_credit (
  artist_credit_id integer PRIMARY KEY,
  gid              uuid UNIQUE
);

CREATE TABLE artist_credit_name (
  artist_credit_id integer  NOT NULL REFERENCES artist_credit ON DELETE CASCADE,
  position         smallint NOT NULL CHECK (position >= 0),
  artist_id        integer  NOT NULL REFERENCES artist,
  credited_name    text     NOT NULL,
  join_phrase      text     NOT NULL DEFAULT '',
  PRIMARY KEY (artist_credit_id, position)
);

-- ---------------------------------------------------------------- label
CREATE TABLE label (
  label_id      integer PRIMARY KEY,
  gid           uuid    NOT NULL UNIQUE,
  name          text    NOT NULL CHECK (btrim(name) <> ''),
  label_type_id integer REFERENCES label_type,
  area_id       integer REFERENCES area,
  label_code    integer CHECK (label_code BETWEEN 1 AND 99999),
  begin_year    smallint CHECK (begin_year BETWEEN 1000 AND 2026),
  end_year      smallint CHECK (end_year BETWEEN 1000 AND 2026),
  ended         boolean NOT NULL DEFAULT false,
  comment       text,
  CONSTRAINT label_end_after_begin CHECK (end_year IS NULL OR begin_year IS NULL OR end_year >= begin_year)
);

-- ---------------------------------------------------------------- release group / release
CREATE TABLE release_group (
  release_group_id integer PRIMARY KEY,
  gid              uuid    NOT NULL UNIQUE,
  name             text    NOT NULL CHECK (btrim(name) <> ''),
  artist_credit_id integer NOT NULL REFERENCES artist_credit,
  primary_type_id  integer REFERENCES release_group_primary_type,
  comment          text
);

CREATE TABLE release_group_secondary_type_join (
  release_group_id  integer NOT NULL REFERENCES release_group ON DELETE CASCADE,
  secondary_type_id integer NOT NULL REFERENCES release_group_secondary_type,
  PRIMARY KEY (release_group_id, secondary_type_id)
);

CREATE TABLE release (
  release_id           integer PRIMARY KEY,
  gid                  uuid    NOT NULL UNIQUE,
  name                 text    NOT NULL CHECK (btrim(name) <> ''),
  artist_credit_id     integer NOT NULL REFERENCES artist_credit,
  release_group_id     integer NOT NULL REFERENCES release_group,
  release_status_id    integer REFERENCES release_status,
  release_packaging_id integer REFERENCES release_packaging,
  language_id          integer REFERENCES language,
  script_id            integer REFERENCES script,
  barcode              text,
  quality              smallint CHECK (quality BETWEEN -1 AND 2),
  comment              text
);

-- release_country + release_unknown_country merged: one release event, country may be unknown
CREATE TABLE release_event (
  release_event_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  release_id       integer NOT NULL REFERENCES release ON DELETE CASCADE,
  country_area_id  integer REFERENCES area,
  year             smallint CHECK (year BETWEEN 1900 AND 2026),
  month            smallint CHECK (month BETWEEN 1 AND 12),
  day              smallint CHECK (day BETWEEN 1 AND 31)
);
CREATE UNIQUE INDEX release_event_country_uq
  ON release_event (release_id, country_area_id) WHERE country_area_id IS NOT NULL;
CREATE UNIQUE INDEX release_event_unknown_uq
  ON release_event (release_id) WHERE country_area_id IS NULL;

CREATE TABLE release_label (
  release_label_id integer PRIMARY KEY,
  release_id       integer NOT NULL REFERENCES release ON DELETE CASCADE,
  label_id         integer REFERENCES label,
  catalog_number   text
);

-- ---------------------------------------------------------------- medium / recording / track
CREATE TABLE medium (
  medium_id        integer PRIMARY KEY,
  release_id       integer  NOT NULL REFERENCES release ON DELETE CASCADE,
  position         integer  NOT NULL CHECK (position >= 1),
  medium_format_id integer REFERENCES medium_format,
  name             text,
  CONSTRAINT medium_release_position_uq UNIQUE (release_id, position)
);
-- medium.track_count is derived (count of track rows) and is not stored

CREATE TABLE recording (
  recording_id     integer PRIMARY KEY,
  gid              uuid    NOT NULL UNIQUE,
  name             text    NOT NULL CHECK (btrim(name) <> ''),
  artist_credit_id integer NOT NULL REFERENCES artist_credit,
  length_ms        integer CHECK (length_ms > 0),
  length_outlier   boolean GENERATED ALWAYS AS (length_ms > 14400000) STORED,
  is_video         boolean NOT NULL DEFAULT false,
  comment          text
);

CREATE TABLE track (
  track_id         integer PRIMARY KEY,
  gid              uuid    NOT NULL UNIQUE,
  recording_id     integer NOT NULL REFERENCES recording,
  medium_id        integer NOT NULL REFERENCES medium ON DELETE CASCADE,
  position         integer NOT NULL CHECK (position >= 0),
  number           text,
  name             text    NOT NULL,
  artist_credit_id integer NOT NULL REFERENCES artist_credit,
  length_ms        integer CHECK (length_ms > 0),
  length_outlier   boolean GENERATED ALWAYS AS (length_ms > 14400000) STORED,
  is_data_track    boolean NOT NULL DEFAULT false,
  CONSTRAINT track_medium_position_uq UNIQUE (medium_id, position)
);

-- ---------------------------------------------------------------- deliberate denormalisation
-- One row per release with pre-joined and pre-aggregated facts for dashboards and business questions 1, 2, 5
CREATE TABLE release_summary (
  release_id         integer PRIMARY KEY REFERENCES release ON DELETE CASCADE,
  release_name       text    NOT NULL,
  credit_name        text    NOT NULL,
  primary_type       text,
  status             text,
  first_release_year smallint,
  country_count      integer NOT NULL DEFAULT 0,
  label_count        integer NOT NULL DEFAULT 0,
  medium_count       integer NOT NULL DEFAULT 0,
  track_count        integer NOT NULL DEFAULT 0,
  formats            text,
  refreshed_at       timestamptz NOT NULL DEFAULT now()
);

-- ---------------------------------------------------------------- view for the derived credit display name
CREATE VIEW v_artist_credit AS
SELECT artist_credit_id,
       string_agg(credited_name || join_phrase, '' ORDER BY position) AS credit_name,
       count(*) AS artist_count
FROM artist_credit_name
GROUP BY artist_credit_id;
