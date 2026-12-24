# Power BI project files

```
Name.pbip
Name.SemanticModel/definition/     TMDL: model, tables, relationships, roles, expressions
Name.Report/definition/            PBIR JSON: report.json, pages/, bookmarks/
Name.Report/definition/pages/<page>/visuals/<visual>/visual.json
```

Before writing a model, also read `modeling.md`. Parts of this guide are adapted from Microsoft's skills-for-fabric; see `third-party-notices.md`.

## Edit safely

1. Commit first, so a bad edit can be undone.
2. Have the user save and close, or save, in Desktop. Applying external changes overwrites unsaved Desktop work. If Desktop shows pending Power Query changes, they must apply them first: Desktop keeps those in `.pbi/unappliedChanges.json`, and edits made outside it are lost when they are applied later.
3. Copy the style of a file Desktop wrote. Don't write a schema version from memory: use the `$schema` value already in the project.
4. Save as UTF-8 without BOM. TMDL uses tabs for indentation, and indentation carries meaning.
5. Make small changes. Ask the user to select **Apply external changes** or reopen, and report any error text.

Don't edit `diagramLayout.json`, `semanticModelDiagramLayout.json`, `mobileState.json`, or a `report.json` in the older PBIR-Legacy format. External edits to them aren't supported.

If the project won't open, revert the last commit, confirm that it opens, then reapply half the change at a time.

## TMDL rules

Breaking one of the first five stops the model from loading. The rest cause failed refreshes or messy diffs.

- **Indentation is structure.** One tab per level. A multi-line expression is indented deeper than the property that owns it.
- **Quote names** that have spaces or special characters in single quotes, and double any single quote inside: `'Visit Date'`.
- **`///` is a description** and goes directly above the object. `//` works only inside DAX or M.
- **Point to things that exist.** A relationship, sort column or hierarchy that names a missing column stops the whole model.
- **Leave IDs alone.** Never change or copy a `lineageTag`: two objects with the same one won't load, and new objects don't need one. Never write `PBI_` annotations by hand, and keep the ones that exist.
- **Declare every column.** A partition doesn't create columns. Each one needs a `sourceColumn` that matches the query's output exactly, or refresh fails.
- **Keep the `ref` list current.** If `model.tmdl` lists `ref table` lines (or `ref role`, `ref cultureInfo`, `ref perspective`), add one for each new object of that kind, and remove it when the object goes. It sets the order.
- **One file per table or role**, named after it. Don't move objects between files, reorder properties or reformat lines you didn't change.

To rename or delete something, search the whole project for the old name first: DAX, relationships, sort columns, roles and the `.Report` folder. Reports refer to fields by name and break silently. Ask the user before deleting or renaming anything a page may use.

## Report rules that fail silently

- **Page folder names** may use only letters, digits, `_` and `-`. Desktop skips any other page without an error.
- A new page also goes into `pageOrder` in `pages/pages.json`. Give the folder and the `name` in `page.json` the same value, as Desktop does.
- After renaming a page or visual folder, the user must restart Desktop. **Apply external changes** isn't enough.

## Source switching

Development must run on synthetic data. In order of preference:

1. A synthetic schema on the same kind of source, with server and database as Power Query parameters
2. An `Environment` parameter that switches between synthetic CSV files and the real source. Column names and types must match exactly, and both sources need checking after publishing.

Keep credentials out of files. The user switches parameters in the published copy.

## Report pages

Generated layouts are the weakest part, so have the user build one template page by hand in Desktop. Copy its visuals and change the bindings, positions and names. Each visual needs a unique `name`. Visual quality is the user's call: valid JSON can still look wrong.
