# Business questions (Task 1)

| # | Business question | Stakeholder | Tables used |
|---|---|---|---|
| 1 | Which countries and decades produced the most releases, and how has that changed over time? | Music-industry market analyst | `release_country`, `country_area`, `area` |
| 2 | Which labels and artists have the largest catalogues, and in which formats (CD, vinyl, digital)? | Label A&R manager / catalogue curator | `release_label`, `label`, `release`, `medium`, `medium_format` |
| 3 | How complete is the artist metadata (missing area, gender, dates), and where are the gaps worst? | Data steward / community editor | `artist`, `artist_type`, `gender`, `area` |
| 4 | What is the typical album length (tracks per medium, recording duration) by decade and release type? | Radio programmer / playlist editor | `track`, `recording`, `medium`, `release_group`, `release_group_primary_type` |
| 5 | Which release statuses and packaging types dominate, and how reliable is official release data? | Archivist / record-store buyer | `release`, `release_status`, `release_packaging` |
