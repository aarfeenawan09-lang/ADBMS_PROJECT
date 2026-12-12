# Task 7 - Visualisation

SQL is in `07_queries.sql`, result sets in `data/`, charts in `charts/`, built with Python matplotlib. Bar and line value axes start at zero.

## Which fields are most often missing? (data quality)

![Which fields are most often missing? (data quality)](charts/01_missing.png)

**Finding:** The biggest gap is "Label: no area" at 51.1% of records, followed by "Artist: no type" at 22.7%. Results that depend on these fields cover only part of the catalogue.

*Chart choice: Sorted bar: ranks percentages.*

## Have official releases grown over time? (time)

![Have official releases grown over time? (time)](charts/02_per_year.png)

**Finding:** The busiest year was 2024, with 266,284 official releases, against 3,558 in 1960. Releases without a recorded date are not counted.

*Chart choice: Line: change over a continuous period.*

## Which countries have the most releases? (geography)

![Which countries have the most releases? (geography)](charts/03_countries.png)

**Finding:** United States leads with 887,876 release events, followed by United Kingdom and Japan. 17% of release events with a recorded place are dated worldwide or Europe instead of a country and are left out.

*Chart choice: Sorted bar: compares categories.*

## Did the five largest markets grow at the same pace? (time and geography)

![Did the five largest markets grow at the same pace? (time and geography)](charts/04_country_decade.png)

**Finding:** No: from the 2000s to the 2010s, releases grew by more than 5% in France (+28%), Japan (+47%); stayed about level in Germany (+5%), United States (+2%); and fell in United Kingdom (-8%).

*Chart choice: Multi-line: compares trends.*

## What kind of works are catalogued?

![What kind of works are catalogued?](charts/05_group_type.png)

**Finding:** Album is the largest group, at 51% of all release groups, followed by Single at 32%.

*Chart choice: Sorted bar: easier to read than a pie.*

## How much of the catalogue is official?

![How much of the catalogue is official?](charts/06_status.png)

**Finding:** 91% of releases are marked official; the rest are other kinds or have no status.

*Chart choice: Sorted bar: shows a dominant category.*

## Who are the artists?

![Who are the artists?](charts/07_artist_type.png)

**Finding:** The largest category is "Person", at 54% of artists. 23% have no type recorded.

*Chart choice: Sorted bar: compares categories.*

## Which labels have the most releases?

![Which labels have the most releases?](charts/08_labels.png)

**Finding:** Columbia (United States) has the most, with 43,722 releases, followed by Polydor (United Kingdom) with 27,572.

*Chart choice: Sorted bar: long names stay readable.*

## Are most releases credited to a single artist?

![Are most releases credited to a single artist?](charts/09_collab.png)

**Finding:** 88% of releases are credited to one artist, so collaborations are the exception.

*Chart choice: Column: ordered groups.*
