MOD = 12
SRC = r"D:\MB\mbdump"

rec_ids = set()
n_in = n_out = 0
with open(SRC + r"\track", "r", encoding="utf-8", newline="") as f, \
     open(SRC + r"\track_sample", "w", encoding="utf-8", newline="") as o:
    for line in f:
        n_in += 1
        cols = line.split("\t", 4)          # id, gid, recording, medium, ...
        if int(cols[3]) % MOD == 0:         # keep every 12th medium
            o.write(line)
            rec_ids.add(int(cols[2]))
            n_out += 1
print("track rows read:", n_in, "kept:", n_out)

kept = 0
with open(SRC + r"\recording", "r", encoding="utf-8", newline="") as f, \
     open(SRC + r"\recording_sample", "w", encoding="utf-8", newline="") as o:
    for line in f:
        if int(line.split("\t", 1)[0]) in rec_ids:
            o.write(line)
            kept += 1
print("recording rows kept:", kept)