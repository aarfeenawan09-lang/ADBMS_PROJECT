-- Task 6 setup: audit trigger, business-rule trigger, demo summary table. Safe to rerun.

-- 1. Audit trail for artist changes
CREATE TABLE IF NOT EXISTS mbcore.artist_audit (
  audit_id   bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  artist_id  bigint      NOT NULL,
  action     text        NOT NULL,
  old_row    jsonb       NOT NULL,
  new_row    jsonb,
  changed_by text        NOT NULL DEFAULT current_user,
  changed_at timestamptz NOT NULL DEFAULT clock_timestamp()
);

CREATE OR REPLACE FUNCTION mbcore.fn_audit_artist() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'DELETE' THEN
    INSERT INTO mbcore.artist_audit (artist_id, action, old_row)
    VALUES (OLD.artist_id, TG_OP, to_jsonb(OLD));
  ELSIF OLD IS DISTINCT FROM NEW THEN
    INSERT INTO mbcore.artist_audit (artist_id, action, old_row, new_row)
    VALUES (OLD.artist_id, TG_OP, to_jsonb(OLD), to_jsonb(NEW));
  END IF;
  RETURN NULL;  -- ignored for AFTER triggers
END $$;

DROP TRIGGER IF EXISTS trg_audit_artist ON mbcore.artist;
CREATE TRIGGER trg_audit_artist AFTER UPDATE OR DELETE ON mbcore.artist
FOR EACH ROW EXECUTE FUNCTION mbcore.fn_audit_artist();

-- 2. Business rule: an Official release cannot be dated after the current year
CREATE OR REPLACE FUNCTION mbcore.fn_check_release_year() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF NEW.year > EXTRACT(YEAR FROM CURRENT_DATE)
     AND EXISTS (SELECT 1 FROM mbcore.release r
                 JOIN mbcore.release_status s ON s.release_status_id = r.release_status_id
                 WHERE r.release_id = NEW.release_id AND s.name = 'Official') THEN
    RAISE EXCEPTION 'Business rule: Official release % cannot have future year %', NEW.release_id, NEW.year
      USING ERRCODE = 'check_violation';
  END IF;
  RETURN NEW;
END $$;

DROP TRIGGER IF EXISTS trg_check_release_year ON mbcore.release_event;
CREATE TRIGGER trg_check_release_year BEFORE INSERT OR UPDATE ON mbcore.release_event
FOR EACH ROW EXECUTE FUNCTION mbcore.fn_check_release_year();

-- 3. Small summary table for the concurrency demo (real data stays untouched)
DROP TABLE IF EXISTS mbcore.t6_label_stats;
CREATE TABLE mbcore.t6_label_stats AS
SELECT label_id, count(*)::int AS release_count
FROM mbcore.release_label WHERE label_id IS NOT NULL
GROUP BY label_id ORDER BY count(*) DESC LIMIT 5;
ALTER TABLE mbcore.t6_label_stats ADD PRIMARY KEY (label_id);
