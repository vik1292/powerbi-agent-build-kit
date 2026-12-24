# Modeling, DAX and naming

Defaults for a new model. In an existing model, follow what is already there, unless it gives wrong results; then say so first. Parts are adapted from Microsoft's skills-for-fabric; see `third-party-notices.md`.

## Shape

- Star schema: facts hold keys and numbers, dimensions hold attributes. No fact-to-fact relationships.
- Every fact table's description says what one row is.
- Only the tables and columns that the approved metrics, pages and tests need.
- Keep one hidden person key in each fact table, because the tests count people to find small groups. Use a surrogate key, never a record number. If compliance doesn't allow one in the model, stop and tell the user: the DAX results can't then be checked for small groups.
- Hide keys, sort columns and helper columns. Set `summarizeBy: none` on IDs, years, month numbers and codes.
- Month names and labels sort by a number that also covers the year, not by the month number alone.
- Whole-number keys are `int64`. Codes with leading zeros stay text. Money is `decimal`.

## Relationships

- One-to-many, filtering in one direction. Both keys have the same data type, and the "one" side is unique and never blank.
- Don't use two-way or many-to-many filtering to make a visual work or to hide duplicate keys. Report bad keys, so that they are fixed at the source.
- If users filter by two dates, such as booked and visited, use two date tables, not one inactive relationship.

## Date table

- One date table, one row per day, no gaps, covering whole years and every date in the facts. Auto date/time is off.
- Marking it takes two settings: `dataCategory: Time` on the table and `isKey` on the date column. Check both.
- Join on a date without a time part. Fiscal years and week starts are business definitions: ask.

## Measures and DAX

- Every number on a page is a measure. Never sum a column that is a rate, a balance or a mix of units.
- Columns are written `'Table'[Column]`, measures `[Measure]` without a table.
- One definition per business rule: build on existing measures instead of repeating their filters.
- `DIVIDE()` for ratios. Divide the totals; don't average the rates. A count of nothing is blank in DAX but 0 in SQL, so write `DIVIDE([No-Shows] + 0, [Booked Visits])`: the rate is then 0 when there were visits but no no-shows, and blank when there were no visits.
- Otherwise leave blank as blank. Adding `+ 0` or `COALESCE(..., 0)` shows groups that have no data, unless the definition asks for zero.
- In `CALCULATE`, filter a column, not a whole table: `KEEPFILTERS('Date'[Year] = 2026)`, not `FILTER('Date', ...)`.
- A variable keeps the value it had where it was defined. To calculate again under new filters, put the measure itself inside `CALCULATE`.
- No `IFERROR`, and no `FORMAT` for numbers: use a format string.
- Every measure has a format string, a display folder and a `///` description. Start with what it means, its unit and what it excludes, and end with the metric ID, such as `(M-001)`. Copilot reads only about the first 200 characters.

## Names

- Business words in Title Case with spaces: `Visit Date`, not `visit_date` or `DimDate`.
- Facts are plural (`Visits`), dimensions singular (`Clinic`, `Date`). Keys end in `Key`.
- Measures name the metric, not the calculation: `No-Shows`, not `Count of Visits`. Variants go in parentheses: `No-Shows (YTD)`, `No-Show Rate (%)`.

## Security

- A user who matches nothing must see nothing, not everything.
- A user in several roles sees everything that any of those roles allows.
- Row-level security doesn't limit people who can edit the model, including workspace admins, members and contributors. Give readers Viewer access.
- Hiding a table or column isn't security. Anyone with access to the model can still query it.
- Filter on a dimension or a mapping table, never on a person's name.

## Review a model

The validator does this before the user runs any query, because every later fix means running them all again. Read the TMDL, `docs/METRICS.md` and `docs/SOURCES.md`. `tools/lint.ps1` already checks names, formats and references, so look for what it can't judge:

1. **Correctness (high).** Does each measure match its definition: what is counted, included, excluded, and which date? Is a rate, a balance or a mix of units being summed? Is a rate blank where it should be 0?
2. **Exposure (high).** Is there a column about a person that no metric or test needs? Does a role let a user with no match see everything?
3. **Design (medium).** Is one row of each fact table what its description says? Are there two paths between the same tables, or a two-way filter? Does the date table cover the facts?
4. **Size (low to medium).** Are there columns nobody uses, or dates with a time that nobody needs?
5. **Use (low).** Would a reader pick the right measure from its name and description?

Name the object in each finding: "some columns" can't be fixed. The builder makes the fixes that the user approves. The validator doesn't change the model.
