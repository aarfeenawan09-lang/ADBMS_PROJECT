"""Task 7: SQL -> CSV -> 9 charts -> 07_results.md. Run: python make_charts.py"""
import csv, getpass, os, time
from pathlib import Path
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.ticker import FuncFormatter
import psycopg2

OUT = Path(__file__).resolve().parent
for d in ("charts", "data"):
    (OUT / d).mkdir(exist_ok=True)

MISSING = [("Release: no release event (date or country)",
            "mbcore.release r LEFT JOIN (SELECT DISTINCT release_id FROM mbcore.release_event) e USING (release_id)",
            "e.release_id IS NULL"),
           ("Release: no status", "mbcore.release", "release_status_id IS NULL"),
           ("Release group: no type", "mbcore.release_group", "primary_type_id IS NULL"),
           ("Artist: no type", "mbcore.artist", "artist_type_id IS NULL"),
           ("Label: no area", "mbcore.label", "area_id IS NULL"),
           ("Release event: no country", "mbcore.release_event", "country_area_id IS NULL"),
           ("Release event: no year", "mbcore.release_event", "year IS NULL"),
           ("Release-label link: no label", "mbcore.release_label", "label_id IS NULL")]

SQL = {
 "01_missing": " UNION ALL ".join(
     f"SELECT '{n}', round(100.0 * count(*) FILTER (WHERE {c}) / count(*), 1) FROM {t}" for n, t, c in MISSING)
     + " ORDER BY 2 DESC",
 "02_per_year": """SELECT first_year, count(*) FROM (
     SELECT e.release_id, min(e.year) AS first_year FROM mbcore.release_event e
     JOIN mbcore.release r ON r.release_id = e.release_id
     JOIN mbcore.release_status s ON s.release_status_id = r.release_status_id AND s.name = 'Official'
     GROUP BY e.release_id) x
   WHERE first_year BETWEEN 1960 AND 2025 GROUP BY first_year ORDER BY first_year""",
 "03_countries": """SELECT a.name, count(*) FROM mbcore.release_event e
   JOIN mbcore.area a ON a.area_id = e.country_area_id AND a.is_country
   WHERE a.name NOT IN ('[Worldwide]', 'Europe')
   GROUP BY a.area_id, a.name ORDER BY 2 DESC LIMIT 15""",
 "03b_non_country": """SELECT count(*) FILTER (WHERE a.name IN ('[Worldwide]', 'Europe')), count(*)
   FROM mbcore.release_event e JOIN mbcore.area a ON a.area_id = e.country_area_id""",
 "04_country_decade": """WITH top AS (SELECT e.country_area_id AS id FROM mbcore.release_event e
     JOIN mbcore.area a ON a.area_id = e.country_area_id AND a.is_country
     WHERE a.name NOT IN ('[Worldwide]', 'Europe')
     GROUP BY 1 ORDER BY count(*) DESC LIMIT 5)
   SELECT a.name, (e.year / 10) * 10 AS decade, count(*) FROM mbcore.release_event e
   JOIN top ON top.id = e.country_area_id JOIN mbcore.area a ON a.area_id = top.id
   WHERE e.year BETWEEN 1970 AND 2019 GROUP BY a.name, 2 ORDER BY a.name, 2""",
 "05_group_type": """SELECT COALESCE(t.name, '(not recorded)'), count(*) FROM mbcore.release_group g
   LEFT JOIN mbcore.release_group_primary_type t ON t.primary_type_id = g.primary_type_id
   GROUP BY 1 ORDER BY 2 DESC""",
 "06_status": """SELECT COALESCE(s.name, '(not recorded)'), count(*) FROM mbcore.release r
   LEFT JOIN mbcore.release_status s ON s.release_status_id = r.release_status_id
   GROUP BY 1 ORDER BY 2 DESC""",
 "07_artist_type": """SELECT COALESCE(t.name, '(not recorded)'), count(*) FROM mbcore.artist a
   LEFT JOIN mbcore.artist_type t ON t.artist_type_id = a.artist_type_id
   GROUP BY 1 ORDER BY 2 DESC""",
 "08_labels": """SELECT l.name || COALESCE(' (' || a.name || ')', ''), count(DISTINCT rl.release_id) FROM mbcore.release_label rl
   JOIN mbcore.label l ON l.label_id = rl.label_id
   LEFT JOIN mbcore.area a ON a.area_id = l.area_id WHERE l.name <> '[no label]'
   GROUP BY l.label_id, l.name, a.name ORDER BY 2 DESC LIMIT 15""",
 "09_collab": """WITH n AS (SELECT artist_credit_id, count(DISTINCT artist_id) AS artists
     FROM mbcore.artist_credit_name GROUP BY artist_credit_id)
   SELECT CASE WHEN n.artists >= 5 THEN '5 or more' ELSE n.artists::text END, count(*)
   FROM mbcore.release r JOIN n ON n.artist_credit_id = r.artist_credit_id
   GROUP BY 1 ORDER BY 1""",
}

comma = FuncFormatter(lambda v, _: f"{v:,.0f}")

def save(fig, key):
    fig.tight_layout()
    fig.savefig(OUT / "charts" / f"{key}.png", dpi=150)
    plt.close(fig)

def hbar(key, title, xlabel, pct=False):
    rows = data[key]
    fig, ax = plt.subplots(figsize=(10, 6))
    pos = range(len(rows))  # positions, so identical names never overlap
    bars = ax.barh(pos, [float(r[1]) for r in rows], color="#2f6f9f")
    ax.set_yticks(pos, [r[0] for r in rows])
    ax.invert_yaxis()
    ax.bar_label(bars, fmt=(lambda v: f"{v:.1f}%") if pct else (lambda v: f"{v:,.0f}"), padding=3, fontsize=8)
    ax.set_title(title)
    ax.set_xlabel(xlabel)
    ax.xaxis.set_major_formatter(comma)
    ax.margins(x=0.12)
    save(fig, key)

def draw_year():
    years = data["02_per_year"]
    fig, ax = plt.subplots(figsize=(10, 5))
    ax.plot([r[0] for r in years], [r[1] for r in years], color="#2f6f9f")
    ax.set(title="Have official releases grown over time?", xlabel="Year of first release",
           ylabel="Official releases (count)", ylim=(0, None))
    ax.yaxis.set_major_formatter(comma)
    save(fig, "02_per_year")

series = {}
def draw_country():
    for name, dec, n in data["04_country_decade"]:
        series.setdefault(name, {})[dec] = n
    decades = [1970, 1980, 1990, 2000, 2010]
    fig, ax = plt.subplots(figsize=(10, 5.5))
    for name, v in series.items():
        ax.plot([f"{d}s" for d in decades], [v.get(d, 0) for d in decades], marker="o", label=name)
    ax.set(title="Did the five largest markets grow at the same pace?", xlabel="Decade",
           ylabel="Release events (count)", ylim=(0, None))
    ax.yaxis.set_major_formatter(comma)
    ax.legend()
    save(fig, "04_country_decade")

def draw_collab():
    order = ["1", "2", "3", "4", "5 or more"]
    col = dict(data["09_collab"])
    fig, ax = plt.subplots(figsize=(9, 5))
    bars = ax.bar(order, [col.get(k, 0) for k in order], color="#2f6f9f")
    ax.bar_label(bars, fmt=lambda v: f"{v:,.0f}", fontsize=8)
    ax.set(title="Are most releases credited to a single artist?", xlabel="Artists credited on the release",
           ylabel="Releases (count)")
    ax.yaxis.set_major_formatter(comma)
    save(fig, "09_collab")

DRAW = {
    "01_missing": lambda: hbar("01_missing", "Which fields are most often missing?", "Records missing the value (%)", pct=True),
    "03_countries": lambda: hbar("03_countries", "Which countries have the most releases?", "Release events (count)"),
    "05_group_type": lambda: hbar("05_group_type", "What kind of works are catalogued?", "Release groups (count)"),
    "06_status": lambda: hbar("06_status", "How much of the catalogue is official?", "Releases (count)"),
    "07_artist_type": lambda: hbar("07_artist_type", "Who are the artists?", "Artists (count)"),
    "08_labels": lambda: hbar("08_labels", "Which labels have the most releases?", "Releases (count)"),
    "02_per_year": draw_year, "03b_non_country": lambda: None, "04_country_decade": draw_country, "09_collab": draw_collab,
}

conn = psycopg2.connect(host="localhost", port=5432, dbname="musicbrainz", user="postgres",
                        password=os.environ.get("PGPASSWORD") or getpass.getpass("postgres password: "))
data = {}
with conn.cursor() as cur:
    cur.execute("SET work_mem = '256MB'")
    cur.execute("SET enable_nestloop = off")  # avoids the 11-minute plan seen in Experiment 4A
    for key, sql in SQL.items():
        print("running", key, "...", end=" ", flush=True)
        start = time.time()
        cur.execute(sql)
        data[key] = cur.fetchall()
        with open(OUT / "data" / f"{key}.csv", "w", newline="", encoding="utf-8-sig") as f:
            w = csv.writer(f)
            w.writerow([c[0] for c in cur.description])
            w.writerows(data[key])
        DRAW[key]()
        print(f"picture saved ({time.time() - start:.0f} s)", flush=True)
conn.close()
(OUT / "07_queries.sql").write_text("".join(f"-- {k}\n{s};\n\n" for k, s in SQL.items()), encoding="utf-8")
years = data["02_per_year"]

# ---- findings, built from the actual results ----
def share(key, name):
    return 100 * dict(data[key]).get(name, 0) / sum(r[1] for r in data[key])

miss, c3, g, art, lab = (data[k] for k in ("01_missing", "03_countries", "05_group_type", "07_artist_type", "08_labels"))
peak = max(years, key=lambda r: r[1])
chg = {n: 100 * (v.get(2010, 0) - v.get(2000, 0)) / max(v.get(2000, 0), 1) for n, v in series.items()}
up = [f"{n} (+{c:.0f}%)" for n, c in chg.items() if c > 5]
level = [f"{n} ({c:+.0f}%)" for n, c in chg.items() if -5 <= c <= 5]
down = [f"{n} ({c:.0f}%)" for n, c in chg.items() if c < -5]
top_art = art[0]

F = [
 ("01_missing", "Which fields are most often missing? (data quality)", "Sorted bar: ranks percentages",
  f"The biggest gap is \"{miss[0][0]}\" at {float(miss[0][1]):.1f}% of records, followed by \"{miss[1][0]}\" at {float(miss[1][1]):.1f}%. Results that depend on these fields cover only part of the catalogue."),
 ("02_per_year", "Have official releases grown over time? (time)", "Line: change over a continuous period",
  f"The busiest year was {peak[0]}, with {peak[1]:,} official releases, against {years[0][1]:,} in {years[0][0]}. Releases without a recorded date are not counted."),
 ("03_countries", "Which countries have the most releases? (geography)", "Sorted bar: compares categories",
  f"{c3[0][0]} leads with {c3[0][1]:,} release events, followed by {c3[1][0]} and {c3[2][0]}. {100 * data['03b_non_country'][0][0] / data['03b_non_country'][0][1]:.0f}% of release events with a recorded place are dated worldwide or Europe instead of a country and are left out."),
 ("04_country_decade", "Did the five largest markets grow at the same pace? (time and geography)", "Multi-line: compares trends",
  ("No: " if sum(bool(x) for x in (up, level, down)) > 1 else "Yes: ") + "from the 2000s to the 2010s, releases grew by more than 5% in " + (", ".join(up) or "none of the five markets") + "; stayed about level in " + (", ".join(level) or "none") + "; and fell in " + (", ".join(down) or "none") + "."),
 ("05_group_type", "What kind of works are catalogued?", "Sorted bar: easier to read than a pie",
  f"{g[0][0]} is the largest group, at {share('05_group_type', g[0][0]):.0f}% of all release groups, followed by {g[1][0]} at {share('05_group_type', g[1][0]):.0f}%."),
 ("06_status", "How much of the catalogue is official?", "Sorted bar: shows a dominant category",
  f"{share('06_status', 'Official'):.0f}% of releases are marked official; the rest are other kinds or have no status."),
 ("07_artist_type", "Who are the artists?", "Sorted bar: compares categories",
  f"The largest category is \"{top_art[0]}\", at {share('07_artist_type', top_art[0]):.0f}% of artists. {share('07_artist_type', '(not recorded)'):.0f}% have no type recorded."),
 ("08_labels", "Which labels have the most releases?", "Sorted bar: long names stay readable",
  f"{lab[0][0]} has the most, with {lab[0][1]:,} releases, followed by {lab[1][0]} with {lab[1][1]:,}."),
 ("09_collab", "Are most releases credited to a single artist?", "Column: ordered groups",
  f"{share('09_collab', '1'):.0f}% of releases are credited to one artist, so collaborations are the exception." if share('09_collab', '1') > 50 else
  f"Only {share('09_collab', '1'):.0f}% of releases are credited to one artist, so shared credits are common."),
]
md = ["# Task 7 - Visualisation", "", "SQL is in `07_queries.sql`, result sets in `data/`, charts in `charts/`, built with Python matplotlib. Bar and line value axes start at zero.", ""]
for key, q, why, finding in F:
    md += [f"## {q}", "", f"![{q}](charts/{key}.png)", "", f"**Finding:** {finding}", "", f"*Chart choice: {why}.*", ""]
(OUT / "07_results.md").write_text("\n".join(md), encoding="utf-8")
print("Done: 9 charts in", OUT / "charts")
