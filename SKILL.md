---
name: powerbi-agent-build
description: Plan, build and validate a Power BI dashboard with Claude Code subagents in a HIPAA or other restricted environment, with no MCP servers, plugins or connectors. Use when setting up the project repo and agents, resuming a build ("continue", "where did we leave off", "next task"), running a research, model, report or validation phase on a PBIP project, writing TMDL or PBIR files, reconciling DAX to SQL, or checking files for PHI before a commit, even if the user only says "start the dashboard project".
metadata:
  version: "0.7.0"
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
| `docs/STATUS.md` exists | **Resume or run a task** |
| User has Claude chat but not Claude Code | Read `references/chat-only.md` |

## Set up

1. Read `references/compliance.md`. Ask the user its questions and record the answers in `docs/DECISIONS.md` once it exists. Setup can go ahead while answers are pending, but use synthetic data only and leave gate 0 open until written approval exists.
2. Ask for the project folder, dashboard name, audience, and whether synthetic or de-identified data is available.
3. Run the scaffold from this skill's folder. It never overwrites an existing file; it lists what it skipped, and skipped files need merging by hand.
   `powershell.exe -NoProfile -ExecutionPolicy Bypass -File scripts/scaffold.ps1 -Target "<project folder>"`
   Use `pwsh` in place of `powershell.exe` on macOS, there and in `.claude/settings.json`. If scripts are blocked, copy `assets/project/` by hand and copy this skill's `references/` files to `docs/guide/`, and rename `claude` to `.claude`, `githooks` to `.githooks`, `gitignore.txt` to `.gitignore` and `gitattributes.txt` to `.gitattributes`.
4. Make sure the folder is a Git repo, in an approved location. The Stop hook and the leak scan need Git. Check `git config core.hooksPath`: if the company already sets one, ask the user before replacing it. Otherwise run `git config core.hooksPath .githooks`, so the leak scan runs before every commit. Each new clone needs this again.
5. Ask the user to create a blank project in Power BI Desktop and save it as **Power BI project (.pbip)** in the folder. Desktop must create the first files so their schema versions match the installed release. Keep the path short, and out of OneDrive and SharePoint.
6. Fill in the placeholders in `CLAUDE.md`, `docs/STATUS.md` and `docs/TASKS.md`. Commit.
7. Run `tools/doctor.ps1` the same way as the scaffold. Fix each FIX it lists, or tell the user what only they can fix. A minimum cell size still waiting on compliance stays open.
8. Have the user restart Claude Code in the folder, then check `/agents` and `/hooks`. If either is empty, or you can't launch an agent, read `references/blocked-features.md` and tell the user which protection is lost.

## Resume or run a task

Read `docs/guide/workflow.md` in the project, or `references/workflow.md` here if the project doesn't have it. It covers resuming, running a task, the phases and their gates. Follow it for every task.

## Read when needed

The same guides are in this skill's `references/` folder and, after setup, in the project's `docs/guide/`. In a project, use its own copy.

- `workflow.md`: before resuming or running any task
- `compliance.md`: setup questions, where PHI hides, release checks
- `modeling.md`: before designing tables, writing measures or naming anything
- `powerbi-files.md`: before editing TMDL or PBIR, or when Desktop won't open the project
- `report-design.md`: before planning or building a report page, and when the user reviews one
- `validation.md`: before writing reconciliation SQL, and before phases 3 and 5
- `blocked-features.md`: when hooks, subagents or scripts are blocked
- `prompts.md`: prompts for running a role without subagents
- `chat-only.md`: when Claude Code isn't available

## Pilot first

For a first run, suggest one page, three to five metrics and synthetic data. Then close the session midway and open a new one with only "continue". If it picks up the right task, the documentation works. If it doesn't, fix the docs before adding scope.
