# Workflow

How to resume the project, run a task and pass each gate.

## Resume

1. Read `docs/STATUS.md`, then the task it names in `docs/TASKS.md`, then the last handoff.
2. Check that the files agree with the repo (`git status`, recent commits). If they disagree, trust the repo, fix the docs first and say what was wrong.
3. State the next action in one sentence and start it. For an agent's task, starting it means launching the agent, not doing the work here. Don't ask what to do when STATUS already says.
4. If hooks or commits misbehave, or this is a new clone, run `tools/doctor.ps1` first.
5. If the next action is a user gate, say exactly what the user must do and stop there.

## Run a task

The main session is the orchestrator. It alone edits `STATUS.md`, `TASKS.md` and `DECISIONS.md`, so two agents can't overwrite each other's record of progress.

1. Pick one task whose dependencies are done. Mark it `in progress`.
2. Launch the agent for the phase. If you can't launch agents, don't do the agent's work yourself, even if the user only said "continue". Mark the task `in progress`, give the user the filled-in role prompt from `prompts.md` and the command to start that session, and stop. One session that builds and tests the same thing repeats its own mistakes. Give it the task ID, the files to read, the acceptance test and the handoff path. Run builders one at a time, because the report depends on the model.
3. Check the result yourself: read the diff and the handoff, run the acceptance test, and pass anything under "Not tested" on to the user. After any change to the model or report, run `tools/lint.ps1`: send errors back to the builder, and fix or explain each warning. If hooks are blocked, or the role ran in another session, also run `tools/check-role.ps1` with the role's name. An agent's claim that it finished is not evidence.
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
| 3 Validate model | `pbi-validator` | Model review, reconciliation log | No high findings open; every metric within tolerance |
| 4 Report | `pbi-report-builder` | Page plan, then PBIR pages | User approves the page plan before anything is built, then reviews every page |
| 5 Final validation | `pbi-validator` | Test log, security and speed checks | User acceptance passes |
| 6 Release | main session | Runbook, release notes | User publishes; production totals reconcile |

Validating the model before building visuals keeps one wrong measure from spreading to every page.

If an approved metric changes later, reopen its gate: update `METRICS.md`, get approval again, and rerun its tests.

## Other guides

These are in the same folder. Read one when its moment comes, not all of them at the start.

- `compliance.md`: setup questions, where PHI hides, release checks
- `modeling.md`: before designing tables, writing measures or naming anything, and before the model review
- `powerbi-files.md`: before editing TMDL or PBIR, or when Desktop won't open the project
- `report-design.md`: before planning or building a report page, and when the user reviews one
- `validation.md`: before writing reconciliation SQL, and before phases 3 and 5
- `blocked-features.md`: when skills, hooks, subagents or scripts don't work here
- `prompts.md`: prompts to paste when Claude doesn't pick up the project or can't start an agent
- `chat-only.md`: when Claude Code isn't available
- `third-party-notices.md`: license for the adapted parts; no need to read it
