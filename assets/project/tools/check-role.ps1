# Lists the files changed since the last commit and says which ones a role may not change. Changes nothing.
#   powershell.exe -NoProfile -ExecutionPolicy Bypass -File tools\check-role.ps1 pbi-validator
#   Add -Since <commit> if the role made commits of its own.
# For when Claude's hooks are blocked, or a role ran in a normal session. Exit 0 = fine, 1 = files outside the role, 2 = the check failed.
# Works in Windows PowerShell 5.1 and PowerShell 7. Keep this file plain ASCII: 5.1 misreads anything else.
param([string]$Role, [string]$Since = 'HEAD')
$root = Split-Path $PSScriptRoot -Parent
# The same list as in .claude/hooks/scope-guard.ps1.
$allowed = @{
    'pbi-researcher'     = '^docs/(REQUIREMENTS|METRICS|SOURCES)\.md$'
    'pbi-model-builder'  = '^[^/]+\.SemanticModel/'
    'pbi-report-builder' = '^([^/]+\.Report/|docs/PAGES\.md$)'
    'pbi-validator'      = '^validation/(queries/|(TEST_LOG|MODEL_REVIEW)\.md$)'
}
if (-not $Role -or -not $allowed.ContainsKey($Role)) { Write-Output "Name the role: $(($allowed.Keys | Sort-Object) -join ', ')"; exit 2 }
Set-Location -LiteralPath $root
try { [Console]::OutputEncoding = New-Object Text.UTF8Encoding $false } catch { }
$null = git rev-parse --verify -q "$Since^{commit}" 2>$null
if ($LASTEXITCODE -ne 0) { Write-Output 'There is no such commit to compare with. Commit the starting files first.'; exit 2 }
$files = @(git -c core.quotepath=off diff --name-only --no-renames $Since --)
if ($LASTEXITCODE -ne 0) { Write-Output 'Git could not list the changes.'; exit 2 }
$files += @(git -c core.quotepath=off ls-files --others --exclude-standard)
if ($LASTEXITCODE -ne 0) { Write-Output 'Git could not list the new files.'; exit 2 }
$files = @($files | Where-Object { $_ } | Sort-Object -Unique)
if (-not $files.Count) { Write-Output 'Nothing has changed.'; exit 0 }
$outside = 0
foreach ($f in $files) {
    if ($f -match $allowed[$Role] -or $f -match '^docs/handoffs/T-[^/]+\.md$') { Write-Output "OK      $f" }
    elseif ($f -match '^docs/(STATUS|TASKS|DECISIONS)\.md$') { Write-Output "MAIN    $f  (only the main session edits this; check that it did)" }
    else { $outside++; Write-Output "OUTSIDE $f" }
}
if ($outside) { Write-Output "$outside changed file(s) outside what $Role may change. Look at each one before you undo it: the change may be yours."; exit 1 }
Write-Output "Every other change is one that $Role may make."
exit 0
