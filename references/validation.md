# Validation without a live connection

The agents can't query the model, so the validator writes the tests and the user runs them.

## Reconcile a metric

1. In phase 2, before any measure exists, the validator writes SQL from `docs/METRICS.md` and `docs/SOURCES.md` **before opening any TMDL**. If it reads the DAX first, it tends to copy the same mistake into the SQL.
2. Once the measures are built, it writes a DAX query for the same grain and filters. Save the pair as `validation/queries/<metric-id>.sql` and `.dax`.
3. Both return aggregates only, with a `cell_n` column: the number of people behind the row, or behind the smaller of numerator and denominator for a ratio. Both drop rows below the minimum cell size in the query, so small groups never reach a file.
4. The user runs the SQL at the source and the DAX in Desktop's DAX query view, against the same data at the same refresh time, and saves `validation/results/<metric-id>_sql.csv` and `_dax.csv`. The first line must hold the column names. In SQL Server Management Studio that is off by default: Tools > Options > Query Results > SQL Server > Results to Grid > Include column headers.
   The leak scan reads `cell_n` and flags any group below the minimum.
5. The validator compares them and adds a row to `validation/TEST_LOG.md`.

DAX query pattern:

```dax
EVALUATE
FILTER(
    SUMMARIZECOLUMNS(
        'Date'[Year Month],
        "Value", [Measure Name],
        "cell_n", DISTINCTCOUNT('Fact'[Person Key])
    ),
    [cell_n] >= <minimum cell size>
)
ORDER BY 'Date'[Year Month]
```

Totals can agree while the parts are wrong, so test the total, one time cut and one dimension cut.

## Hidden groups can be worked out

If a query drops one small group and the total is also saved, anyone can subtract the visible rows and get the hidden number. When a cut drops rows, use a coarser cut (quarter instead of month) or merge the small groups into one row, so that nothing is dropped and the rows still add up to the total. If neither works, ask the compliance team before saving both the cut and the total.

## Tolerance

Counts and sums of exact values must match exactly. Take any other tolerance from `METRICS.md`; never widen one to make a test pass.

## When it fails

The validator logs the difference and the likely cause, and changes nothing. The orchestrator sends the fix to the builder. Common causes: relationship direction, duplicate keys in a dimension, blanks, time zone or date boundaries, distinct count grain, different refresh times.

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
