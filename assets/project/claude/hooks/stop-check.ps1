# Asks Claude to keep going when project files changed this session but STATUS.md didn't.
$root = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
try { $in = [Console]::In.ReadToEnd() | ConvertFrom-Json } catch { exit 0 }
if ($in.stop_hook_active) { exit 0 }
# A session started as one role (claude --agent pbi-...) must leave STATUS.md to the main session.
if ([string]$in.agent_type -like 'pbi-*') { exit 0 }
Set-Location $root
$gitDir = git rev-parse --absolute-git-dir 2>$null
if (-not $gitDir) { exit 0 }
$changed = @(git -c core.quotepath=off ls-files --modified --others --exclude-standard)
$changed += @(git -c core.quotepath=off diff --cached --name-only)
$mark = Join-Path $gitDir 'pbi-session-start'
if (Test-Path $mark) {
    $start = ([IO.File]::ReadAllText($mark)).Trim()
    $head = git rev-parse --verify -q HEAD 2>$null
    if ($head -and $start -eq 'none') { $changed += @(git -c core.quotepath=off ls-tree -r --name-only HEAD) }
    elseif ($head -and $start -ne $head) { $changed += @(git -c core.quotepath=off diff --name-only $start $head) }
}
$changed = @($changed | Where-Object { $_ } | Sort-Object -Unique)
$work = @($changed | Where-Object { $_ -match '^(docs|validation)/|\.(SemanticModel|Report)/' -and $_ -ne 'docs/STATUS.md' })
if ($work.Count -and ($changed -notcontains 'docs/STATUS.md')) {
    @{ decision = 'block'; reason = "$($work.Count) project file(s) changed but docs/STATUS.md didn't. Update docs/TASKS.md and docs/STATUS.md with what was done and the next action, then finish." } | ConvertTo-Json -Compress
}
exit 0
