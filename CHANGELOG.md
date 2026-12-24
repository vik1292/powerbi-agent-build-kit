# Changelog

The version is set in the `SKILL.md` frontmatter.

## 0.7.0 - 2026-12-24
- `tools/lint.ps1` checks the model and report files before Desktop opens them: missing fields, broken references, skipped pages, overlaps, missing formats and metric IDs
- If Microsoft's report validator 0.5.0 is installed, the linter runs its offline check too. It is optional
- `tools/check-role.ps1` lists files a role changed outside its folders, for when hooks are blocked
- The validator reviews the model, in `validation/MODEL_REVIEW.md`, before the user runs any query
- `DECISIONS.md` records blocked features, and the doctor then names the fallback instead of a FIX
- New projects have 21 tasks: the model review is T-011, and the later ones moved down by one

## 0.6.0 - 2026-12-24
Rules adapted from the report skill in Microsoft's skills-for-fabric (MIT):
- The report builder writes a page plan, `docs/PAGES.md`, and the user approves it before any page is built
- New `report-design.md` guide: choosing visuals, layout, wording, access, and a review list with usual causes
- `powerbi-files.md` lists the field slots of common visuals and mistakes that load without a clear error
- No results in titles, text boxes or alt text
- New projects have 20 tasks: planning is T-014, and the later ones moved down by one. A project that is already in phase 4 can carry on as it is

## 0.5.0 - 2026-12-23
Rules adapted from Microsoft's skills-for-fabric (MIT):
- New `modeling.md` guide: shape, relationships, date table, DAX, names and security
- `powerbi-files.md` lists the mistakes that stop a model from loading or make Desktop skip a page
- `validation.md` adds model checks, warning signs, and rerunning every query after a fix
- Handoffs say what wasn't tested and what was noticed but not changed
- For a rate, `cell_n` also counts the people in the rest of the denominator, so a small group can't be worked out by subtraction
- The model keeps a hidden person key, which the small-group check needs
- Measure descriptions start with the meaning and end with the metric ID
- Desktop's `unappliedChanges.json` stays out of Git. In an existing project, add it to `.gitignore` by hand

## 0.4.3 - 2026-12-23
- Added `pilot/`: a checklist, an invented dataset and the answers it should give
- Corrected how to save DAX results: DAX query view has a Copy button, not a CSV export

## 0.4.2 - 2026-12-23
- Simpler rule for small groups: if any group in a cut is too small, the query returns nothing for that cut, and the validator uses a coarser one. Queries no longer drop or merge small groups
- Added matching SQL and DAX patterns to the validation guide. `cell_n` is counted with the metric's own filters
- The role prompt allows `git ls-files`, so a role without search tools can find files

## 0.4.1 - 2026-12-23
Fixes from a trial with skills, hooks and subagents turned off:
- When Claude can't launch an agent, the main session hands over the role prompt instead of doing the role's work itself
- The role prompt rules out shell commands, and recommends `claude --agent` first
- Corrected how to tell that subagents are blocked

## 0.4.0 - 2026-12-23
- Projects now include all the guides, in `docs/guide/`, so they work without the skill or any plugin. To add them to an existing project, run the scaffold again: it never overwrites a file
- Added guides for blocked features, for prompts to paste, and for the workflow, which used to be only in `SKILL.md`
- The README starts with a table for choosing a route
- The Stop hook no longer asks a session started as one role to update `STATUS.md`
- Rechecked the compliance wording against Anthropic's coverage page

## 0.3.0 - 2026-12-23
- Added `tools/doctor.ps1`, which checks the computer and project setup, tries the leak scan on an invented value, and says how to fix each problem

## 0.2.0 - 2026-12-23
- The leak scan runs before every commit, on the staged content
- It now also finds identifying CSV columns, small groups in results, long numbers in saved filters, fixed values in roles, more kinds of inline data, birth dates, and files it can't read
- The user can approve a flagged file with `-Approve`; the approval ends when the file changes
- Result files need a `cell_n` column
- Claude's file tools can't change result files or the scan's exception lists
- Tasks are renumbered: the metrics sign-off is its own task, and the validator writes SQL before the measures exist
- Install steps are written for Windows first, with separate steps for the Claude app
- Added tests, which GitHub runs on Windows PowerShell 5.1 and PowerShell 7

## 0.1.0 - 2026-12-23
- First version under Git: skill, four subagents, hooks, leak scan and project template
- Added `build.py`, which generates `project-template/` and the `.skill` package
- Corrected the install steps in the README
