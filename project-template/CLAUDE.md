# [Dashboard name]

Power BI project built by subagents. The repo is the shared memory: if it isn't in a file, the next session won't know it.

## Data rule
- Never read, request, paste or write PHI. Work from metadata, synthetic data and approved aggregates.
- Minimum cell size for any aggregate: [number from compliance]
- If PHI appears anywhere, stop. Name the file, not the value, and tell the user.
- The user runs all queries against real data.

## Session protocol
1. Read `docs/STATUS.md`, then the task it names in `docs/TASKS.md`, then `docs/guide/workflow.md`.
2. Do one task, using the agent for its phase. If you can't launch that agent, never do its work in this session: give the user the role prompt from `docs/guide/prompts.md` and stop. If hooks or scripts are blocked, follow `docs/guide/blocked-features.md`.
3. Check the diff and run the task's acceptance test. After any change to the model or report, run `tools/lint.ps1`.
4. Run `tools/leak-scan.ps1`. Only the user clears a finding. The commit hook runs it again; never bypass it.
5. Update `docs/TASKS.md` and `docs/STATUS.md`, then commit with the task ID.

Only the main session edits STATUS, TASKS and DECISIONS. Agents write a handoff in `docs/handoffs/`.

## Gates
Don't start a phase until the user has approved the gate before it. Record approvals in `docs/DECISIONS.md`.

## Where things are
- `docs/guide/`: how to work here. `workflow.md` lists the other guides and when to read each; don't read them all at the start.
- `docs/METRICS.md`: approved definitions. The only source for what a number means.
- `docs/SOURCES.md`: tables, columns and mapping
- `docs/REQUIREMENTS.md`: audience, questions, pages
- `docs/PAGES.md`: approved plan for each report page
- `*.SemanticModel/`: TMDL. `*.Report/`: PBIR JSON.
- `validation/`: model review, queries, aggregate results, test log

## Files
- UTF-8 without BOM. TMDL is indented with tabs.
- Copy the `$schema` version already in the project.
- Commit before editing model or report files.
