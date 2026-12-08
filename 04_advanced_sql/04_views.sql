-- Task 4: views (run once in pgAdmin Query Tool, press F5)
SET search_path = mbcore, public;

-- View 1: releases that have a known first release year, with their decade
CREATE OR REPLACE VIEW mbcore.v_release_decade AS
SELECT release_id, release_name, credit_name, primary_type, status, first_release_year,
       (first_release_year / 10) * 10 AS decade,
       country_count, label_count, medium_count, track_count, formats
FROM mbcore.release_summary
WHERE first_release_year IS NOT NULL;

-- View 2: one row per artist with completeness flags (business question 3)
CREATE OR REPLACE VIEW mbcore.v_artist_completeness AS
SELECT a.artist_id, a.name, COALESCE(t.name, '(no type)') AS artist_type,
       (a.area_id       IS NOT NULL) AS has_area,
       (a.gender_id     IS NOT NULL) AS has_gender,
       (a.begin_year    IS NOT NULL) AS has_begin_year,
       (a.begin_area_id IS NOT NULL) AS has_begin_area
FROM mbcore.artist a
LEFT JOIN mbcore.artist_type t ON t.artist_type_id = a.artist_type_id;

-- View 3: catalogue size per label (business question 2)
CREATE OR REPLACE VIEW mbcore.v_label_catalogue AS
SELECT l.label_id, l.name, ar.name AS area_name, count(rl.release_id) AS release_count
FROM mbcore.label l
LEFT JOIN mbcore.area ar ON ar.area_id = l.area_id
LEFT JOIN mbcore.release_label rl ON rl.label_id = l.label_id
GROUP BY l.label_id, l.name, ar.name;
