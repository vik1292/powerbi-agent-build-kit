# Power BI agent build kit

Saved 2026-12-22. Contains no company data.

| Item | Use it for |
|---|---|
| `SKILL.md`, `references/`, `scripts/`, `assets/` | The skill's source files |
| `powerbi-agent-build.skill` | The skill, packaged to install or upload to Claude (generated) |
| `project-template/` | The files the skill creates, ready to copy into a new project (generated) |
| `build.py` | Regenerates the two generated items |

## Start a new project with the skill
1. Unpack the skill into `.claude/skills/` in the project folder. From this folder, in PowerShell or a Mac terminal:
   ```
   mkdir "<project folder>/.claude/skills"
   tar -xf powerbi-agent-build.skill -C "<project folder>/.claude/skills"
   ```
   On a Mac, use `mkdir -p`. If the folder already exists, skip `mkdir`. To have the skill in every project on this computer, use `$HOME/.claude/skills` instead.
2. Open Claude Code in the project and say "set up the Power BI agent build".

## Start without the skill
1. Copy everything in `project-template/` into an empty folder, including the hidden `.claude` folder and `.gitignore`. On a Mac, press Cmd+Shift+. in Finder to see them.
2. Run `git init`, fill in the placeholders in `CLAUDE.md`, and open Claude Code there.

On a Mac, change `powershell.exe` to `pwsh` in `.claude/settings.json`, and install PowerShell. Power BI Desktop itself needs Windows.

## Change the kit
1. Edit the skill's source files. For project files, edit `assets/project/`, never `project-template/`.
2. Run `python3 build.py`. To only check that everything matches, run `python3 build.py --check`.
3. Note the change in `CHANGELOG.md`, and raise the version in `SKILL.md` for a release.

## Before you use it
Get compliance approval before using this on a work computer. Start each project from a fresh copy, and never save a used project back here: it may hold company information.
