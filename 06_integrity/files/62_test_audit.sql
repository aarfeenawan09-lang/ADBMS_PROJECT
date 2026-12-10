-- Change an artist name, change it back, then show the audit trail (expect 2 new rows).
UPDATE mbcore.artist SET name = name || ' (audit test)'
WHERE artist_id = (SELECT min(artist_id) FROM mbcore.artist);

UPDATE mbcore.artist SET name = replace(name, ' (audit test)', '')
WHERE artist_id = (SELECT min(artist_id) FROM mbcore.artist);

SELECT audit_id, artist_id, action, old_row->>'name' AS old_name, new_row->>'name' AS new_name,
       changed_by, changed_at
FROM mbcore.artist_audit ORDER BY audit_id;
