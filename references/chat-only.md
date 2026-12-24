# With Claude chat only

This covers Claude in the browser or desktop app, without Claude Code. The same documents work, but the user moves files by hand, and subagents, hooks and deny rules don't run. The commit hook still does, because Git runs it.

## Set up on Windows

1. Confirm that chat is approved for this work. The PHI rule doesn't change: anything uploaded to a chat leaves the computer.
2. Copy the contents of `project-template` into a new folder that isn't synced by OneDrive. In File Explorer, turn on View > Show > Hidden items first. If the user only has the skill, make them the same folder as a download: `assets/project/` renamed as `scripts/scaffold.ps1` does, plus the guides in `docs/guide/`.
3. In PowerShell, in that folder:
   ```
   git init
   git config core.hooksPath .githooks
   powershell.exe -NoProfile -ExecutionPolicy Bypass -File tools\doctor.ps1
   ```
   Fix what it lists. It's fine if Claude Code isn't found.

## Work

1. Run each role as its own chat. Paste the body of the matching file from the project's `.claude/agents/` as the first message, or attach it with the role prompt in `prompts.md`.
2. Run `tools\leak-scan.ps1` the same way before attaching anything. Attach `CLAUDE.md`, `STATUS.md`, `docs/guide/workflow.md`, the task row and only the files that task needs.
3. Ask for complete files back, not fragments. Save them into the project and open it in Desktop.
4. End each chat by asking for the handoff note and updated `STATUS.md`. Save and commit both. The leak scan runs on every commit.

Keep the validator's chat separate from the builder's, and don't attach TMDL when asking for SQL, so it can't copy the DAX.
