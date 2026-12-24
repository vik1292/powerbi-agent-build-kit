# Copies the project template into a folder. Never overwrites a file.
param([Parameter(Mandatory = $true)][string]$Target)
$ErrorActionPreference = 'Stop'
$skill = Split-Path $PSScriptRoot -Parent
$src = (Resolve-Path (Join-Path (Join-Path $skill 'assets') 'project')).Path
$guides = (Resolve-Path (Join-Path $skill 'references')).Path
if (-not (Test-Path $Target)) { New-Item -ItemType Directory -Path $Target | Out-Null }
$Target = (Resolve-Path $Target).Path
$made = 0; $skipped = @()
foreach ($f in @(Get-ChildItem -Path $src -Recurse -File -Force) + @(Get-ChildItem -Path $guides -File -Filter *.md)) {
    if ($f.DirectoryName -eq $guides) { $rel = "docs/guide/$($f.Name)" }
    else { $rel = $f.FullName.Substring($src.Length + 1) -replace '\\', '/' }
    $rel = $rel -replace '^claude/', '.claude/' -replace '^githooks/', '.githooks/' -replace '^(gitignore|gitattributes)\.txt$', '.$1'
    $dst = Join-Path $Target $rel
    if (Test-Path $dst) { $skipped += $rel; continue }
    $dir = Split-Path $dst -Parent
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    Copy-Item -LiteralPath $f.FullName -Destination $dst
    if ($rel -eq '.githooks/pre-commit' -and $env:OS -ne 'Windows_NT') { chmod +x $dst }
    $made++
}
Write-Output "Created $made files in $Target"
if ($skipped.Count) { Write-Output "Already there, not changed (merge by hand):"; $skipped | ForEach-Object { "  $_" } }
