# Changelog

The version is set in the `SKILL.md` frontmatter.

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
