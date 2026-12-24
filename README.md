# Power BI agent build kit

Saved 2026-12-22. Contains no company data.

| Item | Use it for |
|---|---|
| `SKILL.md`, `references/`, `scripts/`, `assets/` | The skill's source files |
| `powerbi-agent-build.skill` | The skill, packaged to install or upload to Claude (generated) |
| `project-template/` | The files the skill creates, ready to copy into a new project (generated) |
| `build.py`, `tests/` | For changing the kit: regenerates the two generated items, and tests the scripts |

## What you need
- Windows with Power BI Desktop. Windows PowerShell 5.1, which comes with Windows, is enough.
- [Git for Windows](https://git-scm.com/download/win)
- Claude Code, or the Claude app if that is all you have
- A project folder with a short path that OneDrive doesn't sync. `Documents` and `Desktop` often are synced; `C:\pbi\my-dashboard` is safer.

## Claude Code: install the skill
1. In PowerShell, from this folder:
   ```powershell
   New-Item -ItemType Directory -Force "$HOME\.claude\skills"
   tar -xf powerbi-agent-build.skill -C "$HOME\.claude\skills"
   ```
   This makes the skill available in every project. For one project only, use its `.claude\skills` folder instead.
2. Open Claude Code in the project folder and say "set up the Power BI agent build".

## Claude app: upload the skill
1. Upload `powerbi-agent-build.skill` in Claude's skill settings.
2. Copy `project-template` to the project folder, then ask Claude to "set up the Power BI agent build in chat only". Subagents and Claude Code hooks don't run in the app.

## Start without the skill
1. Copy everything in `project-template/` into an empty folder, including the hidden files. In File Explorer, turn on View > Show > Hidden items to see them.
2. In that folder, run:
   ```powershell
   git init
   git config core.hooksPath .githooks
   ```
3. Fill in the placeholders in `CLAUDE.md`, and open Claude Code there.

The second Git command makes the leak scan run before every commit. Each new clone needs it again.

## Check the setup
In the project folder, run:
```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File tools\doctor.ps1
```
It lists what's wrong and how to fix it, and changes nothing in the project. Run it after setup, on each new clone, and when hooks or commits misbehave. If PowerShell refuses to run it at all, company policy blocks scripts: ask IT, because the leak scan is blocked too.

## On a Mac
Install PowerShell (`brew install powershell`) and change `powershell.exe` to `pwsh` in `.claude/settings.json`. In the install step, use `mkdir -p` and forward slashes. Power BI Desktop itself still needs Windows.

## Change the kit
1. Edit the skill's source files. For project files, edit `assets/project/`, never `project-template/`.
2. Run `python build.py` (`python3` on a Mac). Add `--check` to only check that everything matches.
3. Run the tests: `powershell.exe -NoProfile -ExecutionPolicy Bypass -File tests\run.ps1`, or `pwsh tests/run.ps1`. GitHub also runs them on Windows after each push.
4. Note the change in `CHANGELOG.md`, and raise the version in `SKILL.md` for a release.

## Before you use it
Get compliance approval before using this on a work computer. Start each project from a fresh copy, and never save a used project back here: it may hold company information.
