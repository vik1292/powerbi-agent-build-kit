# Validation without a live connection

The agents can't query the model, so the validator writes the tests and the user runs them.

## Reconcile a metric

1. In phase 2, before any measure exists, the validator writes SQL from `docs/METRICS.md` and `docs/SOURCES.md` **before opening any TMDL**. If it reads the DAX first, it tends to copy the same mistake into the SQL.
2. Once the measures are built, it writes a DAX query for the same grain and filters. Save the pair as `validation/queries/<metric-id>.sql` and `.dax`.
3. Both return aggregates only, in the same four columns: `cut`, `group`, `value` and `cell_n`. `cell_n` is the number of people behind the value, or behind the smaller of numerator and denominator for a ratio. Count it with the same filters as the metric, not over the whole table.
4. The user runs the SQL at the source and the DAX in Desktop's DAX query view, against the same data at the same refresh time, and saves `validation/results/<metric-id>_sql.csv` and `_dax.csv`. The first line must hold the column names. In SQL Server Management Studio that is off by default: Tools > Options > Query Results > SQL Server > Results to Grid > Include column headers.
   DAX query view has no CSV export. Select Copy, which copies the result with its headers, then run `Get-Clipboard | Set-Content validation\results\<metric-id>_dax.csv` in PowerShell. Don't paste into Excel first: it turns `2026-01` into a date. The file is separated by tabs, not commas, and that is fine.
   The leak scan reads `cell_n` and flags any group below the minimum.
5. The validator compares them and adds a row to `validation/TEST_LOG.md`.

Totals can agree while the parts are wrong, so test the total, one time cut and one dimension cut.

## Small groups: all or nothing

If any group in a cut is below the minimum cell size, the query returns **no rows for that cut**. Don't drop only the small rows: anyone could subtract the rest from the total and get the hidden number. Don't merge small groups either. The SQL and DAX would both need the same complicated logic, and a mismatch could come from that instead of the measure.

When a cut comes back empty, the validator replaces it with a coarser one in both queries, and changes nothing else:

- Month, then quarter, then year
- Clinic, then region or another larger grouping in `SOURCES.md`
- If no coarser cut works, test the total only and record that in `TEST_LOG.md`

An empty cut is `not run`, never a pass. If even the total is too small, stop and ask the compliance team.

The examples use a minimum of 11, a count of missed visits, and invented names. Use the number from `CLAUDE.md`.

```sql
WITH base AS (              -- the metric's filters, once
    SELECT v.visit_key, v.person_key, v.visit_date, c.clinic_name
    FROM sched.visit AS v
    LEFT JOIN sched.clinic AS c ON c.clinic_key = v.clinic_key
    WHERE v.status = 'NoShow'
),
cuts AS (
    SELECT 'total' AS cut, 'all' AS grp, COUNT(visit_key) AS val, COUNT(DISTINCT person_key) AS cell_n FROM base
    UNION ALL
    SELECT 'month', CONVERT(char(7), visit_date, 126), COUNT(visit_key), COUNT(DISTINCT person_key) FROM base GROUP BY CONVERT(char(7), visit_date, 126)
    UNION ALL
    SELECT 'clinic', clinic_name, COUNT(visit_key), COUNT(DISTINCT person_key) FROM base GROUP BY clinic_name
),
checked AS (
    SELECT cut, grp, val, cell_n, MIN(cell_n) OVER (PARTITION BY cut) AS smallest FROM cuts
)
SELECT cut, grp AS [group], val AS [value], cell_n
FROM checked
WHERE smallest >= 11
ORDER BY cut, grp;
```

```dax
DEFINE
    MEASURE 'Visit'[_People] = CALCULATE(DISTINCTCOUNTNOBLANK('Visit'[person_key]), 'Visit'[status] = "NoShow")
    VAR _total = ROW("cut", "total", "group", "all", "value", [No Shows], "cell_n", [_People])
    VAR _month =
        SELECTCOLUMNS(
            SUMMARIZECOLUMNS('Date'[Year Month], "v", [No Shows], "n", [_People]),
            "cut", "month", "group", 'Date'[Year Month], "value", [v], "cell_n", [n]
        )
    VAR _clinic =
        SELECTCOLUMNS(
            SUMMARIZECOLUMNS('Clinic'[clinic_name], "v", [No Shows], "n", [_People]),
            "cut", "clinic", "group", 'Clinic'[clinic_name], "value", [v], "cell_n", [n]
        )
EVALUATE
UNION(
    FILTER(_total, [cell_n] >= 11),
    FILTER(_month, MINX(_month, [cell_n]) >= 11),
    FILTER(_clinic, MINX(_clinic, [cell_n]) >= 11)
)
ORDER BY [cut], [group]
```

`_People` exists only in the query. Write its filter from `METRICS.md`, not from the measure's DAX. `DISTINCTCOUNTNOBLANK` ignores blanks, as `COUNT(DISTINCT ...)` does in SQL. The group labels must look the same in both files, such as `2026-01`.

## Tolerance

Counts and sums of exact values must match exactly. Take any other tolerance from `METRICS.md`; never widen one to make a test pass.

## When it fails

The validator logs the difference and the likely cause, and changes nothing. The orchestrator sends the fix to the builder. Common causes: relationship direction, duplicate keys in a dimension, blanks, time zone or date boundaries, distinct count grain, different refresh times, group labels written differently, and a measure that returns 0 where the SQL has no row.

## Final checks

| Check | Who |
|---|---|
| Every visual uses an approved measure | Validator, from PBIR files |
| Every approved metric appears in the report | Validator |
| Filters and interactions work | User |
| Row-level security, per role | User, with "View as", then real accounts |
| Page load time | User, with Performance Analyzer |
| Contrast, alt text, tab order | Validator from files, user by eye |
| Production totals reconcile after publishing | User |
