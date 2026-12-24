# Power BI agent build kit

Saved 2026-12-22. Contains no company data.

| Item | Use it for |
|---|---|
| `SKILL.md`, `references/`, `scripts/`, `assets/` | The skill's source files |
| `powerbi-agent-build.skill` | The skill, packaged to install or upload to Claude (generated) |
| `project-template/` | A complete new project, guides included. Works without the skill (generated) |
| `pilot/` | A checklist and invented data for a first try |
| `build.py`, `tests/` | For changing the kit: regenerates the two generated items, and tests the scripts |

## What you need
- Windows with Power BI Desktop. Windows PowerShell 5.1, which comes with Windows, is enough.
- [Git for Windows](https://git-scm.com/download/win)
- Claude Code, or the Claude app if that is all you have
- A project folder with a short path that OneDrive doesn't sync. `Documents` and `Desktop` often are synced; `C:\pbi\my-dashboard` is safer.

## Choose a route

You don't need any plugins, connectors or MCP servers. You don't need the skill either: every route gives the same project files and guides.

| You have | Use | What you give up |
|---|---|---|
| Claude Code, and skills are allowed | Route A | Nothing |
| Claude Code, but no skills or plugins | Route B | You copy the files yourself |
| Only the Claude app | Route C | Subagents and Claude's hooks; you move files by hand |

Not sure whether skills are allowed? Use route B. In regulated organizations, skills are off until an admin turns them on. If hooks, subagents or PowerShell scripts are blocked too, read `docs/guide/blocked-features.md` in the project.

### Route A: Claude Code with the skill
1. In PowerShell, from this folder:
   ```powershell
   New-Item -ItemType Directory -Force "$HOME\.claude\skills"
   tar -xf powerbi-agent-build.skill -C "$HOME\.claude\skills"
   ```
   This makes the skill available in every project. For one project only, use its `.claude\skills` folder instead.
2. Open Claude Code in the project folder and say "set up the Power BI agent build".

### Route B: Claude Code without the skill
1. Copy everything in `project-template/` into an empty folder, including the hidden files. In File Explorer, turn on View > Show > Hidden items to see them.
2. In that folder, run:
   ```powershell
   git init
   git config core.hooksPath .githooks
   ```
   The second command makes the leak scan run before every commit. Each new clone needs it again.
3. Open Claude Code there and paste the setup prompt from `docs/guide/prompts.md`.

### Route C: the Claude app
1. Do steps 1 and 2 of route B.
2. Follow `docs/guide/chat-only.md` in the project folder.

If your organization allows skills in the app, you can also upload the skill, so that Claude knows the process. Uploads are ZIP files: make a copy of `powerbi-agent-build.skill` and rename it to end in `.zip`.

## Check the setup
In the project folder, run:
```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File tools\doctor.ps1
```
It lists what's wrong and how to fix it, and changes nothing in the project. Run it after setup, on each new clone, and when hooks or commits misbehave. If PowerShell refuses to run it at all, company policy blocks scripts: ask IT, because the leak scan is blocked too.

## On a Mac
Install PowerShell (`brew install powershell`) and change `powershell.exe` to `pwsh` in `.claude/settings.json`. In the install step, use `mkdir -p` and forward slashes. Power BI Desktop itself still needs Windows.

## Try it first
[`pilot/`](pilot/README.md) has a checklist, an invented dataset and the right answers, so you can test the kit on your own PC before using it for real work.

## Change the kit
1. Edit the skill's source files. For project files, edit `assets/project/`, and for guides, `references/`. Never edit `project-template/`.
2. Run `python build.py` (`python3` on a Mac). Add `--check` to only check that everything matches.
3. Run the tests: `powershell.exe -NoProfile -ExecutionPolicy Bypass -File tests\run.ps1`, or `pwsh tests/run.ps1`. GitHub also runs them on Windows after each push.
4. Note the change in `CHANGELOG.md`, and raise the version in `SKILL.md` for a release.

## License notices
Some modeling, report, file and testing rules are adapted from Microsoft's [skills-for-fabric](https://github.com/microsoft/skills-for-fabric) (MIT). See `references/third-party-notices.md`.

## Before you use it
Get compliance approval before using this on a work computer. Start each project from a fresh copy, and never save a used project back here: it may hold company information.
