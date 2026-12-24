. (Join-Path $PSScriptRoot 'common.ps1')
$p = New-Project
function Commit { $script:output = @(git -C $p commit -q -m test 2>&1 | ForEach-Object { "$_" }); $script:code = $LASTEXITCODE }
Copy-Item (Join-Path $kit 'pilot/project/*') $p -Recurse
Set-Minimum $p '11'
foreach ($f in Get-ChildItem (Join-Path $kit 'pilot/expected') -Filter *.csv) { Copy-Item -LiteralPath $f.FullName -Destination (Join-Path $p 'validation/results') }
git -C $p add -A
Commit
Check 'first commit, with the pilot data and results, goes through' ($code -eq 0) $output

Write-File $p 'notes.md' 'SSN 123-45-6789'
git -C $p add notes.md
Write-File $p 'notes.md' 'cleaned on disk, not staged'
Commit
Check 'staged PHI stops the commit' ($code -ne 0 -and ($output -join ' ') -match 'SSN-like') $output

git -C $p add notes.md
Write-File $p 'other.md' 'SSN 123-45-6789'
Commit
Check 'a problem in an unstaged file does not stop it' ($code -eq 0) $output

git -C $p add other.md
Remove-Item -LiteralPath (Join-Path $p 'tools/leak-scan.ps1')
Commit
Check 'a missing scan stops the commit' ($code -ne 0) $output

$q = New-Project
Write-File $q 'validation/results/M-001_sql.csv' "Month,cell_n`n2026-01,40"
git -C $q add -A
Invoke-Script (Join-Path $q 'tools/leak-scan.ps1') @('-Staged')
Check 'results need a minimum cell size' ($code -eq 1 -and ($output -join ' ') -match 'minimum cell size is not set') $output
Complete-Tests $p, $q
