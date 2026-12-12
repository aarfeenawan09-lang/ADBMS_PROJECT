# Task 8 - Critical evaluation, ethics and limitations

Data: MusicBrainz database dump of 5 December 2026, loaded into PostgreSQL 18 (schema `mbcore`). About 6.0 million releases, 4.7 million release groups and 3.1 million artists.

## 1. Data limitations

| Issue | What the data shows | Effect on our results |
|---|---|---|
| Coverage | The database is a catalogue of music metadata. It holds what its contributors chose to enter, not every release ever made. The top countries (United States, United Kingdom, Japan, Germany, France) are the ones best catalogued, which need not match where most music is made | Counts show what is catalogued. Without an outside reference list we cannot measure how complete any country or period is |
| Reporting bias | Entries reflect contributors' interests and available sources: well-documented formats and popular artists are easier to enter than obscure ones | Rankings of countries and labels (Chart 3, Chart 8) describe catalogue effort as well as music activity |
| Voluntary reporting | Data is added and corrected by volunteers, so there is no duty to record every field | Many fields are incomplete: 51.1% of labels have no area, 22.7% of artists have no type, 4.8% of releases have no status (Chart 1) |
| Missing periods | Charts 2 and 4 use release years 1960 to 2025. 2.2% of release events have no year and 3.2% of releases have no release event at all, so they cannot appear in any time chart. Catalogue entries for the most recent years may still be growing | The dip from 266,284 official releases in 2024 to about 253,000 in 2025 (read from Chart 2) should not be read as a real decline |
| Changes in coding over time | Release events dated "worldwide" (a way to record digital releases) were about 90,000 in the 2000s but about 730,000 in the 2010s in the first version of Chart 4, before we excluded them. This is a change in how releases are recorded, not 8 times more music | Country trends are only comparable once these entries are excluded, which we did. Other fields (artist type, release status) were probably recorded more fully in later years, but we did not test this |
| Our own choices | We took the earliest release year per release, labelled missing values "(not recorded)", excluded "[Worldwide]", "Europe" and "[no label]", and in Experiment 4 compared only 1960 to 2019 | Every choice is written in the queries. A different choice could change the figures |
| Scope of the checks | `track` and `recording` tables were sampled, and benchmarks ran on one laptop with one user | Performance results do not predict a production server. No result depends on the sampled tables |

## 2. Privacy, licensing and ethical use

| Topic | Position |
|---|---|
| Licence | MusicBrainz documents its core data as CC0 (public domain) and its supplementary data (ratings, tags, annotations, edit history and similar) as CC BY-NC-SA 3.0, which requires credit, non-commercial use and sharing under the same terms. Our queries use core tables only. We do not reuse ratings, tags or annotations, so the non-commercial and share-alike terms do not restrict this coursework. We still credit MusicBrainz as the source |
| Personal data | Artist records name real people and may carry personal details such as birth dates. We used only names, artist type and counts, and we draw no conclusions about individuals. Our audit table (Task 6) stores complete copies of changed artist rows, so in a real system it would need the same access controls as the artist table. Our test change was reversed |
| User data | We did not load or use editor accounts. The dumps are documented as containing non-personal user data only |
| Location data | Only country-level areas are used. There are no addresses or coordinates. A "country" here is where a release was issued, not where an artist is from or lives |
| Company data | Labels are companies. Counts of catalogued releases are not market share, sales or quality, and we make no claim about any company's commercial performance |
| Medical data | None in this dataset. If this method were applied to health data, we would need consent, de-identification and approval before any analysis |
| Responsible use | Results are descriptive. Do not present them as facts about individuals or as grounds for decisions about artists, labels or countries |

## 3. Conclusions the data does not support

| Not supported | Why |
|---|---|
| "Music production grew every year" | We count catalogued releases. Growth also reflects digital distribution and the amount of cataloguing work (Chart 2) |
| "The 2025 decline is real" | Recent years may be incomplete, and one year does not make a trend |
| Sales, popularity, streams, or market share of a label or country | The dataset contains none of these. Label counts (Chart 8) are numbers of catalogue entries |
| Where artists come from or where listeners live | Country means where a release was issued |
| Why the United States grew +2%, Japan +47% or the United Kingdom fell 8% | Chart 4 is descriptive. We tested no cause, and coding practice differs between countries |
| Completeness of the catalogue anywhere | We have no outside reference list to compare against |
| That the data is true | Our equivalence checks show that the original and rewritten queries return the same answers, not that the entries are correct |
| Statistical significance | No hypothesis tests were run. Findings describe this snapshot only |
| That the Q09 rewrite would be faster elsewhere | It was 2.1 times slower on this machine. A different size, hardware or settings could change that |

## Sources

- MusicBrainz, "About" (core data under CC0): https://musicbrainz.org/doc/About
- MusicBrainz Database documentation (core and supplementary data): https://musicbrainz.readthedocs.io/en/latest/musicbrainz_database/index.html
- MusicBrainz Database download page (which dumps carry which licence): https://musicbrainz-docs-development.readthedocs.io/en/latest/musicbrainz_database/download.html
