. (Join-Path $PSScriptRoot 'common.ps1')
$p = New-Project
foreach ($f in '.claude/settings.json', '.githooks/pre-commit', '.gitignore', '.gitattributes', 'tools/leak-scan.ps1') {
    Check "scaffold makes $f" (Test-Path -LiteralPath (Join-Path $p $f))
}
Write-File $p 'CLAUDE.md' 'mine'
$again = & (Join-Path $kit 'scripts/scaffold.ps1') -Target $p
Check 'scaffold never overwrites' ([IO.File]::ReadAllText((Join-Path $p 'CLAUDE.md')) -eq 'mine' -and $again[0] -like 'Created 0 files*') $again
$settings = [IO.File]::ReadAllText((Join-Path $p '.claude/settings.json')) | ConvertFrom-Json
foreach ($f in 'cache.abf', 'localSettings.json', 'unappliedChanges.json') {
    $null = git -C $p check-ignore -q "A.SemanticModel/.pbi/$f"
    Check "Git ignores $f" ($LASTEXITCODE -eq 0)
}
Check 'result files are protected' ($settings.permissions.deny -contains 'Edit(validation/results/**)')

# A project made without the skill has every guide, and every file that a project document names exists.
$guides = @(Get-ChildItem (Join-Path $kit 'references') -Filter *.md | ForEach-Object { $_.Name })
foreach ($g in $guides) {
    Check "scaffold copies guide $g" (Test-Path -LiteralPath (Join-Path $p "docs/guide/$g"))
    Check "workflow.md lists $g" ($g -eq 'workflow.md' -or [IO.File]::ReadAllText((Join-Path $kit 'references/workflow.md')).Contains("``$g``"))
}
$made = @(Get-ChildItem -LiteralPath $p -Recurse -File -Force | Where-Object { $_.FullName -notmatch '[\\/]\.git[\\/]' } | ForEach-Object { $_.FullName.Substring($p.Length + 1) -replace '\\', '/' })
$template = Join-Path $kit 'project-template'
$copied = @(Get-ChildItem -LiteralPath $template -Recurse -File -Force | Where-Object { $_.Name -ne '.DS_Store' } | ForEach-Object { $_.FullName.Substring($template.Length + 1) -replace '\\', '/' })
Check 'scaffold and project-template make the same files' (-not (Compare-Object $made $copied)) (Compare-Object $made $copied | ForEach-Object { "$($_.SideIndicator) $($_.InputObject)" })
foreach ($doc in $copied | Where-Object { $_ -like '*.md' }) {
    $text = [IO.File]::ReadAllText((Join-Path $template $doc))
    foreach ($m in [regex]::Matches($text, '`([\w./\\-]+\.(md|ps1|txt))`')) {
        $name = $m.Groups[1].Value -replace '\\', '/'
        $found = @($copied | Where-Object { $_ -eq $name -or $_ -like "*/$name" }).Count -gt 0
        if ($name -eq 'scripts/scaffold.ps1') { $found = $true }   # chat-only.md names it as part of the skill
        Check "$doc names $name" $found
    }
}
foreach ($m in [regex]::Matches([IO.File]::ReadAllText((Join-Path $kit 'SKILL.md')), 'references/[\w-]+\.md')) { Check "SKILL.md names $($m.Value)" (Test-Path (Join-Path $kit $m.Value)) }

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
Check 'tasks were read' ($seen.Count -eq 20)
Complete-Tests $p
