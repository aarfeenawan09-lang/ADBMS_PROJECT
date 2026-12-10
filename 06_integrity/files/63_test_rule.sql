-- Run AFTER 61_setup.sql. This statement is SUPPOSED TO FAIL with "Business rule: ...".
UPDATE mbcore.release_event
SET year = EXTRACT(YEAR FROM CURRENT_DATE)::int + 2
WHERE release_id = (SELECT r.release_id FROM mbcore.release r
                    JOIN mbcore.release_status s ON s.release_status_id = r.release_status_id
                    JOIN mbcore.release_event e ON e.release_id = r.release_id
                    WHERE s.name = 'Official' LIMIT 1);
