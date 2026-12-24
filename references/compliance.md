# Compliance

This is a working checklist, not legal advice. The company's compliance team decides. Product terms change, so check the linked pages.

## Ask before setup

1. **Which Claude setup is approved?** On Anthropic's HIPAA-ready Enterprise plan, the Business Associate Agreement (BAA) can cover Claude Code in the terminal and the desktop Code tab. The VS Code and JetBrains extensions, MCP servers and plugins aren't covered. On Bedrock, Google Cloud or Foundry, that provider's agreement applies instead.
   - https://code.claude.com/docs/en/hipaa-setup
   - https://support.claude.com/en/articles/17318731
2. **Are project agents, hooks and skills allowed?** The coverage page doesn't mention subagents or `CLAUDE.md`. Admins can block hooks and skills. Get a written answer.
3. **Are sensitivity labels mandatory?** PBIP doesn't support them. The options are an exception for the development project, or a labeled PBIX as the released file.
4. **Where may the repo live?** An approved internal Git server, or local Git only.
5. **What is the minimum cell size for aggregates?** Record the number in `CLAUDE.md`. Don't guess one.
6. **How long may session transcripts stay on the computer?** They sit in `~/.claude/projects/`; `cleanupPeriodDays` sets how long.

## Where PHI hides

| Place | Why | Control |
|---|---|---|
| `.pbi/cache.abf` | Local copy of the model's data | Synthetic data in development; ignored by Git; read denied |
| `visual.json`, `bookmarks.json` | Filter and slicer selections save literal values | Clear selections before saving; leak scan |
| TMDL "Enter data" tables | Rows are stored in the file, encoded | Leak scan flags them |
| Role definitions | Filters can name a person | Use a mapping table; leak scan flags fixed values |
| Test results | Small groups can identify someone | Minimum cell size; leak scan checks the `cell_n` column |
| Screenshots | They show whatever is on screen | Synthetic data only |
| Prompts and transcripts | Anything pasted is stored | Don't paste rows |

The deny rules in `.claude/settings.json` are a backup. They cover Claude's file tools and the shell commands it recognizes, not every program. The real control is that PHI is never in the project folder.

## What the leak scan can't see

It runs before every commit once `core.hooksPath` is set. It matches patterns, so it misses names in free text, filter numbers under five digits, and identifying columns with unusual names. `git commit --no-verify` skips it. Only the user clears a finding, with `tools/leak-scan.ps1 -Approve <file>`; the approval ends when the file changes.

## Before release

- Leak scan is clean, and the user has reviewed the full diff
- Source parameter points to production only in the published copy
- Row-level security is tested in the service with real user accounts, by the user
- Export and sharing settings follow company policy
