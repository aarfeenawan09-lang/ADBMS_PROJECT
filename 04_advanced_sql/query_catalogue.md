# Task 4 - query catalogue

| Query | Business question | Stakeholder | Techniques |
|---|---|---|---|
| Q01 | BQ1 releases per year | Market analyst | CTE, running SUM, 5-year moving AVG (window frame) |
| Q02 | BQ1 decade growth | Market analyst | LAG, percentage change |
| Q03 | BQ1 releases per decade, gaps shown as 0 | Market analyst | Recursive CTE (sequence), LEFT JOIN, temporal |
| Q04 | BQ1 and BQ5 decade by release type | Market analyst, archivist | ROLLUP, GROUPING() |
| Q05 | BQ5 status and packaging | Archivist | GROUPING SETS |
| Q06 | BQ2 format by decade | Label manager | CUBE, view join |
| Q07 | BQ2 top labels per country | Label manager | RANK, CTEs, IN subquery |
| Q08 | BQ2 catalogue concentration | Label manager | NTILE, nested window |
| Q09 | BQ2 most prolific artists per type | Label manager | 4-table join, DENSE_RANK, NOT IN (Task 5 candidate) |
| Q10 | BQ3 metadata completeness | Data steward | View, window over aggregate |
| Q11 | BQ3 areas with labels vs artists | Data steward | EXCEPT, INTERSECT, UNION |
| Q12 | BQ4 album length by decade | Radio programmer | PERCENTILE_CONT, outlier flag (sampled tracks) |
| Q13 | BQ1 and BQ5 gap between editions | Archivist | LAG over partition, temporal difference |
| Q14 | BQ1 top countries per decade | Market analyst | ROW_NUMBER over partition |

Requirement coverage: window functions (Q01, Q02, Q07, Q08, Q09, Q13, Q14), CTEs (most queries), recursive CTE (Q03), joins and subqueries (Q07, Q09, Q12), set operations (Q11), ROLLUP/CUBE/GROUPING SETS (Q04, Q05, Q06), three views (v_release_decade, v_artist_completeness, v_label_catalogue), temporal logic (Q01 to Q04, Q13, Q14).
