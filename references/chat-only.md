# With Claude chat only

The same documents work, but the user does the orchestration by hand and nothing is enforced.

1. Confirm that chat is approved for this work. The PHI rule doesn't change.
2. Run each role as its own chat. Paste the body of the matching file from `assets/project/claude/agents/` as the first message.
3. Attach `CLAUDE.md`, `STATUS.md`, the task row and only the files that task needs.
4. Ask for complete files back, not fragments. Save them into the project and open it in Desktop.
5. End each chat by asking for the handoff note and updated `STATUS.md`. Save and commit both.

Keep the validator's chat separate from the builder's, so it can't see the DAX before writing its SQL.
