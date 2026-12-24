# Power BI project files

```
Name.pbip
Name.SemanticModel/definition/     TMDL: model, tables, relationships, roles, expressions
Name.Report/definition/            PBIR JSON: report.json, pages/, bookmarks/
Name.Report/definition/pages/<page>/visuals/<visual>/visual.json
```

## Edit safely

1. Commit first, so a bad edit can be undone.
2. Have the user save and close, or save, in Desktop. Applying external changes overwrites unsaved Desktop work.
3. Copy the style of a file Desktop wrote. Don't write a schema version from memory: use the `$schema` value already in the project.
4. Save as UTF-8 without BOM. TMDL uses tabs for indentation, and indentation carries meaning.
5. Make small changes. Ask the user to select **Apply external changes** or reopen, and report any error text.

Don't edit `diagramLayout.json`, `semanticModelDiagramLayout.json`, `mobileState.json`, or a `report.json` in the older PBIR-Legacy format. External edits to them aren't supported.

If the project won't open, revert the last commit, confirm that it opens, then reapply half the change at a time.

## Model conventions

- Star schema: facts hold keys and numbers, dimensions hold attributes, one-direction filters by default
- One marked date table; auto date/time off
- Measures, not calculated columns, for anything aggregated
- `DIVIDE()` for ratios, so a zero denominator gives blank
- Every measure has a `///` description naming its ID in `METRICS.md`, a format string and a display folder
- Hide keys and columns users shouldn't pick

## Source switching

Development must run on synthetic data. In order of preference:

1. A synthetic schema on the same kind of source, with server and database as Power Query parameters
2. An `Environment` parameter that switches between synthetic CSV files and the real source. Column names and types must match exactly, and both sources need checking after publishing.

Keep credentials out of files. The user switches parameters in the published copy.

## Report pages

Generated layouts are the weakest part, so have the user build one template page by hand in Desktop. Copy its visuals and change the bindings, positions and names. Each visual needs a unique `name`. Visual quality is the user's call: valid JSON can still look wrong.
