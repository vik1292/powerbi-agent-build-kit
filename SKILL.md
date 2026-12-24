---
name: powerbi-agent-build
description: Plan, build and validate a Power BI dashboard with Claude Code subagents in a HIPAA or other restricted environment, with no MCP servers, plugins or connectors. Use when setting up the project repo and agents, resuming a build ("continue", "where did we leave off", "next task"), running a research, model, report or validation phase on a PBIP project, writing TMDL or PBIR files, reconciling DAX to SQL, or checking files for PHI before a commit, even if the user only says "start the dashboard project".
metadata:
  version: "0.3.0"
---

# Power BI agent build

Four subagents research, build and validate a Power BI project saved as text files (PBIP). The repo is the shared memory, because subagents start with no knowledge of the conversation and return only a summary. Anything not written to a file is lost.

## The rule behind everything else

Agents work on metadata, synthetic data and approved aggregates. They never see PHI. The user runs anything that touches real data.

If PHI appears in a file, a message or a tool result, stop. Don't repeat, summarize or commit it. Tell the user which file or step it came from, without the value, and let them follow their incident process. This matters because session transcripts are stored on the computer, so repeating a value spreads it.

## Pick the mode

| Situation | Do this |
|---|---|
| No `docs/STATUS.md` in the project | **Set up** |
| `docs/STATUS.md` exists | **Resume** |
| User has Claude chat but not Claude Code | Read `references/chat-only.md` |

## Set up

1. Read `references/compliance.md`. Ask the user its questions and record the answers in `docs/DECISIONS.md` once it exists. Setup can go ahead while answers are pending, but use synthetic data only and leave gate 0 open until written approval exists.
2. Ask for the project folder, dashboard name, audience, and whether synthetic or de-identified data is available.
3. Run the scaffold from this skill's folder. It never overwrites an existing file; it lists what it skipped, and skipped files need merging by hand.
   `powershell.exe -NoProfile -ExecutionPolicy Bypass -File scripts/scaffold.ps1 -Target "<project folder>"`
   Use `pwsh` in place of `powershell.exe` on macOS, there and in `.claude/settings.json`. If scripts are blocked, copy `assets/project/` by hand and rename `claude` to `.claude`, `githooks` to `.githooks`, `gitignore.txt` to `.gitignore` and `gitattributes.txt` to `.gitattributes`.
4. Make sure the folder is a Git repo, in an approved location. The Stop hook and the leak scan need Git. Check `git config core.hooksPath`: if the company already sets one, ask the user before replacing it. Otherwise run `git config core.hooksPath .githooks`, so the leak scan runs before every commit. Each new clone needs this again.
5. Ask the user to create a blank project in Power BI Desktop and save it as **Power BI project (.pbip)** in the folder. Desktop must create the first files so their schema versions match the installed release. Keep the path short, and out of OneDrive and SharePoint.
6. Fill in the placeholders in `CLAUDE.md`, `docs/STATUS.md` and `docs/TASKS.md`. Commit.
7. Run `tools/doctor.ps1` the same way as the scaffold. Fix each FIX it lists, or tell the user what only they can fix. A minimum cell size still waiting on compliance stays open.
8. Have the user restart Claude Code in the folder, then check `/agents` and `/hooks`. If the organization blocks hooks, tell the user: the session protocol in `CLAUDE.md` still applies, but nothing enforces it.

## Resume

1. Read `docs/STATUS.md`, then the task it names in `docs/TASKS.md`, then the last handoff.
2. Check that the files agree with the repo (`git status`, recent commits). If they disagree, trust the repo, fix the docs first and say what was wrong.
3. State the next action in one sentence and start it. Don't ask what to do when STATUS already says.
4. If hooks or commits misbehave, or this is a new clone, run `tools/doctor.ps1` first.
5. If the next action is a user gate, say exactly what the user must do and stop there.

## Run a task

The main session is the orchestrator. It alone edits `STATUS.md`, `TASKS.md` and `DECISIONS.md`, so two agents can't overwrite each other's record of progress.

1. Pick one task whose dependencies are done. Mark it `in progress`.
2. Launch the agent for the phase. Give it the task ID, the files to read, the acceptance test and the handoff path. Run builders one at a time, because the report depends on the model.
3. Check the result yourself: read the diff and the handoff, and run the acceptance test. An agent's claim that it finished is not evidence.
4. Run `tools/leak-scan.ps1`. Resolve every finding before committing. Only the user can clear one, with `-Approve` in their own PowerShell window. The commit hook scans again; never use `--no-verify`.
5. Update `TASKS.md` with the evidence and `STATUS.md` with the next action. Commit both with the work, using the task ID.

If a task fails its test twice, stop and write what was tried in the handoff. Repeated blind fixes usually mean the metric definition or the source mapping is wrong.

## Phases and gates

Don't start a phase until the user has approved the gate before it. Record who approved it, and when, in `DECISIONS.md`.

| Phase | Agent | Output | Gate |
|---|---|---|---|
| 0 Setup | main session | Repo, agents, templates | Compliance signs off in writing |
| 1 Research | `pbi-researcher` | Requirements, metrics, source map; then the main session makes synthetic data to match | Business owner signs `METRICS.md` |
| 2 Model | `pbi-validator` for SQL, then `pbi-model-builder` | Reconciliation SQL, TMDL | Opens and refreshes in Desktop |
| 3 Validate model | `pbi-validator` | Reconciliation log | Every metric within tolerance |
| 4 Report | `pbi-report-builder` | PBIR pages | User reviews every page |
| 5 Final validation | `pbi-validator` | Test log, security and speed checks | User acceptance passes |
| 6 Release | main session | Runbook, release notes | User publishes; production totals reconcile |

Validating the model before building visuals keeps one wrong measure from spreading to every page.

If an approved metric changes later, reopen its gate: update `METRICS.md`, get approval again, and rerun its tests.

## Read when needed

- `references/compliance.md`: setup questions, where PHI hides, release checks
- `references/powerbi-files.md`: before editing TMDL or PBIR, or when Desktop won't open the project
- `references/validation.md`: before phases 3 and 5
- `references/chat-only.md`: when Claude Code isn't available

## Pilot first

For a first run, suggest one page, three to five metrics and synthetic data. Then close the session midway and open a new one with only "continue". If it picks up the right task, the documentation works. If it doesn't, fix the docs before adding scope.
