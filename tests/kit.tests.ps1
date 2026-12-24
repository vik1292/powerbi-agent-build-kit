. (Join-Path $PSScriptRoot 'common.ps1')
$p = New-Project
foreach ($f in '.claude/settings.json', '.githooks/pre-commit', '.gitignore', '.gitattributes', 'tools/leak-scan.ps1') {
    Check "scaffold makes $f" (Test-Path -LiteralPath (Join-Path $p $f))
}
Write-File $p 'CLAUDE.md' 'mine'
$again = & (Join-Path $kit 'scripts/scaffold.ps1') -Target $p
Check 'scaffold never overwrites' ([IO.File]::ReadAllText((Join-Path $p 'CLAUDE.md')) -eq 'mine' -and $again[0] -like 'Created 0 files*') $again
$settings = [IO.File]::ReadAllText((Join-Path $p '.claude/settings.json')) | ConvertFrom-Json
Check 'result files are protected' ($settings.permissions.deny -contains 'Edit(validation/results/**)')

# Windows PowerShell 5.1 misreads non-ASCII characters in a script saved without a byte order mark.
foreach ($f in Get-ChildItem (Join-Path $kit 'assets'), (Join-Path $kit 'scripts'), $PSScriptRoot -Recurse -Filter *.ps1) {
    Check "$($f.Name) is plain ASCII" (-not ([IO.File]::ReadAllText($f.FullName) -match '[^\x00-\x7F]'))
}
Check 'commit hook has LF line endings' (-not [IO.File]::ReadAllText((Join-Path $p '.githooks/pre-commit')).Contains("`r"))

# Tasks: every prerequisite exists and comes earlier in the list.
$seen = @()
foreach ($line in [IO.File]::ReadAllLines((Join-Path $kit 'assets/project/docs/TASKS.md')) | Where-Object { $_ -match '^\| T-' }) {
    $cells = $line.Split('|') | ForEach-Object { $_.Trim() }
    foreach ($need in [regex]::Matches($cells[5], 'T-\d+')) { Check "$($cells[1]) needs $need" ($seen -contains $need.Value) }
    $seen += $cells[1]
}
Check 'tasks were read' ($seen.Count -eq 19)
Complete-Tests $p
