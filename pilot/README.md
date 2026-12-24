# Pilot checklist

One page, three metrics, invented data. The goal is to find out whether the kit works on a real Windows PC with Power BI Desktop, not to make a good dashboard. Write down every place you got stuck or had to guess. If you stop partway, what you have is still useful.

Never add real data to this project.

## 1. Set up
- [ ] Install Power BI Desktop, Git for Windows and Claude Code.
- [ ] Follow route A or B in the main [README](../README.md), with `C:\pbi\pilot` as the project folder. Stop when Claude asks its first question.
- [ ] From the kit's folder, copy in the pilot's notes and data:
  ```powershell
  Copy-Item pilot\project\* C:\pbi\pilot -Recurse
  ```
- [ ] Answer Claude's questions from the table below, and tell it: "This is a pilot with invented data. My notes are in `notes/` and the synthetic data is in `data/`."
- [ ] In Power BI Desktop, use File > Save as to save a blank report in that folder as a Power BI project (.pbip). Close Desktop.
- [ ] In the project folder, run the doctor and fix what it lists:
  ```powershell
  powershell.exe -NoProfile -ExecutionPolicy Bypass -File tools\doctor.ps1
  ```

| If Claude asks about | Answer |
|---|---|
| Approved Claude setup, agents, hooks, skills | What is true on this PC |
| Sensitivity labels | Not needed for the pilot |
| Where the repo lives | Local Git only |
| Minimum cell size | 11. It is made up for the pilot |
| Transcript retention | 30 days |
| Who signs off | You, as "pilot owner" |
| Which no-show definition | The director's: a cancellation is never a no-show |
| Tolerance | Counts: exact. Rate: equal when rounded to 4 decimals |
| Small numbers on the page | Show them. The data is invented |
| Row-level security | None in the pilot |

## 2. Research
- [ ] Say "continue" until the requirements, metrics and source map are written. Claude should ask about the two no-show definitions instead of choosing one.
- [ ] **Restart test:** close Claude Code, open it again and say only "continue". It should name the right next task.
- [ ] Read `docs/METRICS.md`, then approve the metrics.

## 3. Model
- [ ] Say "continue" until the SQL and the model are written.
- [ ] Run `tools\lint.ps1` the same way as the doctor. Write down any finding that seems wrong.
- [ ] Open the `.pbip` file. Write down whether it opens, and copy any error message exactly.
- [ ] Select Refresh. If Claude changes files while Desktop is open, save in Desktop first, then select **Apply external changes**.

## 4. Check the numbers
You have no SQL Server for the pilot, so the SQL results are ready-made.

- [ ] Copy each file from `pilot\expected\` to `validation\results\`, and rename it to match the metric's ID, such as `M-001_sql.csv`. Tell Claude that you did, and that they stand in for running the SQL.
- [ ] Open each `.dax` file, paste it into DAX query view and select Run. Then select Copy, and in PowerShell, in the project folder:
  ```powershell
  Get-Clipboard | Set-Content validation\results\M-001_dax.csv
  ```
- [ ] Do the same for `checks.dax`, saved as `checks_dax.csv`. Every value should be 0.
- [ ] The clinic cut for no-shows and the rate should come back **empty**: one clinic has too few people. Claude should switch to region. If you see clinic rows for those two, write that down.
- [ ] Say "continue" to have the results compared. The overall figures should be:

| Metric | Total |
|---|---|
| No-shows | 248 |
| Completed visits | 1115 |
| No-show rate | 0.1820, shown as 18.2% |

## 5. Report
- [ ] Say "continue" to get a page plan in `docs/PAGES.md`. Ask for one page with a card, a column chart, a table and a slicer. Change what you don't like, then approve it.
- [ ] Build a template page by hand in Desktop with one visual of each type in the plan. It doesn't have to look good. Save and close.
- [ ] Say "continue" to have the page built. Run `tools\lint.ps1` again, then open the page and go through the review list in `docs/guide/report-design.md`.
- [ ] Describe what is wrong in words, and let Claude fix it once. Write down what it couldn't fix.

## 6. Send back
Copy this into a message or an issue. Attach `docs/handoffs/`, `docs/STATUS.md` and `validation/TEST_LOG.md`.

```
Windows version, Power BI Desktop version, Claude Code version:
Route A or B:
Were skills, hooks, subagents or PowerShell scripts blocked?
Doctor: anything it got wrong?
Restart test: did "continue" pick the right task?
Linter: findings that were wrong, or problems it missed:
Model review: useful, or noise?
Model: did it open and refresh? Error messages:
DAX queries: did they run? Did the clinic cut come back empty?
Did the totals match?
Page plan: did you have to change much?
Report page: did it open? What failed on the review list, before and after one fix?
Where I got stuck or had to guess:
Last step I finished:
```

---
To change the data, edit `make_data.py` and run `python pilot/make_data.py`. Never edit the CSV files by hand.
