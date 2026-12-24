# If a feature is blocked

An organization can turn off parts of Claude, and it may not say so. The project still works, because everything it needs is in its files. What changes is how much is enforced, and how much you have to check yourself.

Run `tools\doctor.ps1` first. It finds setup mistakes that look like a blocked feature.

| Blocked | How you notice | Do this | Protection lost |
|---|---|---|---|
| Plugins, connectors, MCP servers | - | Nothing. The project doesn't use them | None |
| Skills | Claude doesn't know "set up the Power BI agent build" | Use the setup and start prompts in `prompts.md` | None |
| Claude's hooks | No project status at the start of a session; `/hooks` is empty | See "Without hooks" | Folder limits and the STATUS reminder |
| Subagents | Claude says it can't start an agent, or hands you a role prompt instead. `/agents` can still list them | See "Without subagents" | Some separation between roles |
| Project instructions (`CLAUDE.md`) | Claude doesn't know the data rule when asked | Paste the start prompt in every session | Rules last only as long as you paste them |
| Claude Code | - | Follow `chat-only.md` | Folder limits, deny rules and the STATUS reminder |
| PowerShell scripts | The doctor or a commit fails with a message about script policy | See "Without PowerShell scripts" | The leak scan, so stop committing |

Some organizations allow only the plugins they provide. That can block the hooks and the skill here as well, so treat both as blocked.

Record what is blocked under "Blocked features" in `docs/DECISIONS.md`, so that later sessions know and the doctor names the fallback.

## Without hooks

The leak scan still runs on every commit, because Git runs it, not Claude. The rest is up to you:

1. Start each session with the start prompt.
2. After each agent finishes, run the folder check with the name of its role. It lists files outside this table. Look at each one, and undo it unless the change is yours.
   ```powershell
   powershell.exe -NoProfile -ExecutionPolicy Bypass -File tools\check-role.ps1 pbi-validator
   ```
3. Before you close a session, check that `docs/STATUS.md` names the right next action.

| Role | May change |
|---|---|
| `pbi-researcher` | `docs/REQUIREMENTS.md`, `docs/METRICS.md`, `docs/SOURCES.md` |
| `pbi-model-builder` | The `.SemanticModel` folder |
| `pbi-report-builder` | `docs/PAGES.md`, the `.Report` folder |
| `pbi-validator` | `validation/queries/`, `validation/MODEL_REVIEW.md`, `validation/TEST_LOG.md` |
| All four | Their own handoff in `docs/handoffs/` |

Nobody but the user changes `validation/results/`, `validation/allowed-literals.txt` or `validation/reviewed-files.txt`.

## Without subagents

Run each role in its own session, one at a time.

1. In a normal session, the main one, say "continue". Claude picks the task, marks it `in progress` and gives you the role prompt. If it starts doing the role's work itself, stop it.
2. Start the role in a new PowerShell window, in the project folder: `claude --agent pbi-validator`. The folder limits still apply if hooks are allowed. Paste the role prompt.
3. If that is refused, start `claude` as usual and use the same prompt. The tool and folder limits don't apply then, so check the changed files as in "Without hooks".
4. Close the role's session. Back in the main one, use the check prompt.

Always start the validator in a new session. If it has seen the DAX, it tends to copy the same mistake into its SQL.

## Without PowerShell scripts

Commits stop, on purpose: without the leak scan, nothing checks for PHI. Don't use `--no-verify`, and don't turn the hook off. You can keep working on files, but don't commit or share them until this is solved.

Send IT this note, and change the parts in brackets:

> I need to run a few PowerShell scripts that are stored in my project folder, [folder]. They check files for patient information before I save them to version control, and check that the project is set up correctly.
>
> The scripts are in the `tools` and `.claude\hooks` folders. They run as me, without administrator rights, and don't use the network. Only one script changes project files: `leak-scan.ps1` adds a line to `validation\reviewed-files.txt` when I approve a file. `session-start.ps1` also saves a marker inside the `.git` folder, and `doctor.ps1` uses a temporary folder that it deletes.
>
> Could you allow them, for example by signing them or by adding a rule for that folder? The current policy blocks them: [paste the error message].

If IT says no, ask the compliance team how files should be checked instead. That is their decision, not one for you or Claude.
