. (Join-Path $PSScriptRoot 'common.ps1')
function Use-LocalShell([string]$dir) {
    if ($env:OS -eq 'Windows_NT') { return }
    $f = Join-Path $dir '.claude/settings.json'
    [IO.File]::WriteAllText($f, [IO.File]::ReadAllText($f).Replace('powershell.exe', 'pwsh'))
}
function Said([string]$pattern) { return [bool]($output -match $pattern) }
# A temp folder of its own, so that leftovers can only come from this test.
$own = Join-Path ([IO.Path]::GetTempPath()) ('doctor test ' + [guid]::NewGuid().ToString('N').Substring(0, 8))
$null = New-Item -ItemType Directory $own
$env:TEMP = $own; $env:TMP = $own; $env:TMPDIR = $own

# A finished setup
$p = New-Project
Use-LocalShell $p
Set-Minimum $p '11'
Write-File $p 'A.pbip' '{}'
Write-File $p 'A.SemanticModel/definition/model.tmdl' 'model Model'
Write-File $p 'A.Report/definition/report.json' '{}'
$state = (git -C $p status --porcelain -uall) -join "`n"
Invoke-Script (Join-Path $p 'tools/doctor.ps1')
Check 'finished setup has nothing to fix' ($code -eq 0 -and -not (Said '^FIX')) $output
Check 'planted value is caught' (Said '^OK .*invented value') $output
Check 'scope guard is tried' (Said '^OK .*scope guard') $output
Check 'project is unchanged' ($state -eq ((git -C $p status --porcelain -uall) -join "`n"))
Check 'planted value is not printed' (-not (Said '6789')) $output

# Blocked features on record: the fallback instead of a FIX
$decisions = [IO.File]::ReadAllText((Join-Path $p 'docs/DECISIONS.md'))
$settings = [IO.File]::ReadAllText((Join-Path $p '.claude/settings.json'))
Write-File $p 'docs/DECISIONS.md' $decisions.Replace('- Claude hooks:', '- Claude hooks: blocked').Replace('- Subagents:', '- Subagents: **blocked**')
Write-File $p '.claude/settings.json' ($settings -replace '"command": "\w+(\.exe)?"', '"command": "no-such-shell"')
Invoke-Script (Join-Path $p 'tools/doctor.ps1')
Check 'blocked hooks name the fallback' ($code -eq 0 -and (Said '^NOTE .*hooks are blocked') -and (Said 'check-role\.ps1')) $output
Check 'blocked subagents name the fallback' (Said '^NOTE .*subagents are blocked') $output
Write-File $p 'docs/DECISIONS.md' $decisions.Replace('- Claude hooks:', '- Claude hooks: not blocked')
Invoke-Script (Join-Path $p 'tools/doctor.ps1')
Check 'allowed hooks are still checked' ($code -eq 1 -and (Said '^FIX .*no-such-shell')) $output

# A broken setup
$q = New-Project
git -C $q config --unset core.hooksPath
# Written to the file, because Windows PowerShell 5.1 drops an empty argument.
[IO.File]::AppendAllText((Join-Path $q '.git/config'), "[user]`n`tname =`n")
Write-File $q '.claude/settings.json' ([IO.File]::ReadAllText((Join-Path $q '.claude/settings.json')).Replace('powershell.exe', 'no-such-shell'))
Write-File $q 'tools/leak-scan.ps1' 'exit 0'
Write-File $q 'A.pbip' '{}'
Write-File $q 'A.SemanticModel/model.bim' '{}'
Write-File $q 'A.Report/report.json' '{}'
$oneDrive = $env:OneDrive
$env:OneDrive = Split-Path $q -Parent
Invoke-Script (Join-Path $q 'tools/doctor.ps1')
$env:OneDrive = $oneDrive
Check 'broken setup exits 1' ($code -eq 1) $output
foreach ($want in 'OneDrive folder', 'commit hook is off', 'no name or email', 'did not catch', 'no-such-shell', 'minimum cell size is not set', 'older file format') {
    Check "reports: $want" (Said "^FIX .*$want") $output
}

# No repo, a scan that cannot run, and hook scripts gone
$r = New-Project
Use-LocalShell $r
Remove-Item -LiteralPath (Join-Path $r '.git') -Recurse -Force
Write-File $r 'tools/leak-scan.ps1' 'exit 2'
Remove-Item -LiteralPath (Join-Path $r '.claude/hooks/scope-guard.ps1')
Invoke-Script (Join-Path $r 'tools/doctor.ps1')
foreach ($want in 'not a Git repo', 'stops even a clean commit', 'PreToolUse hook script is missing') { Check "reports: $want" (Said "^FIX .*$want") $output }
Check 'a missing Power BI project is only a note' (Said '^NOTE .*Power BI project') $output
Check 'temporary folders are removed' (-not @(Get-ChildItem $own -Filter 'pbi-doctor-*').Count)
Complete-Tests $own
