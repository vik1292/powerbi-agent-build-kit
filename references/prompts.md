# Prompts to paste

For when Claude doesn't pick up the project by itself, or can't start an agent. Change the parts in brackets. Never paste PHI.

## Set up a new project

> Read `CLAUDE.md`, then `docs/guide/compliance.md` and `docs/guide/workflow.md`. We are in phase 0. Ask me the compliance questions one at a time and record my answers in `docs/DECISIONS.md`. Then ask for the dashboard name and audience, and fill in the placeholders in `CLAUDE.md` and `docs/STATUS.md`. Tell me when to create the blank project in Power BI Desktop. Use synthetic data only.

## Start or resume a session

> Read `CLAUDE.md` and follow it for this whole session. Then read `docs/STATUS.md`, the task it names in `docs/TASKS.md`, and `docs/guide/workflow.md`. Tell me the next action in one sentence and start it.

## Run a role in its own session

| Phase | Role |
|---|---|
| 1 Research | `pbi-researcher` |
| 2 Model: reconciliation SQL | `pbi-validator` |
| 2 Model: tables and measures | `pbi-model-builder` |
| 3 and 5 Validation | `pbi-validator` |
| 4 Report | `pbi-report-builder` |

> Read `CLAUDE.md`, then `.claude/agents/[role].md`. For this whole session you are that role, and its rules apply to you. Do task [T-000] from `docs/TASKS.md` and nothing else. Change only the files that role may change. Don't edit STATUS, TASKS or DECISIONS, and don't commit: the main session does that, even if a hook asks you to. Finish by writing `docs/handoffs/[T-000].md` and tell me what I need to check.

## Check a role's work, in the main session

> Task [T-000] was done by [role] in another session. Read `docs/handoffs/[T-000].md` and the diff. Check that only files that role may change were changed, using the table in `docs/guide/blocked-features.md`. Run the task's acceptance test, or tell me what I must run. Then run the leak scan, update `docs/TASKS.md` and `docs/STATUS.md`, and commit with the task ID. The handoff is a claim, not evidence.

## Phases 0 and 6

The main session does these itself. Use the start prompt.
