# Prints STATUS.md, which Claude Code adds to the session, and notes the starting commit.
$root = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$source = ''
try { $source = ([Console]::In.ReadToEnd() | ConvertFrom-Json).source } catch { }
Set-Location $root
if ($source -ne 'compact') {
    $gitDir = git rev-parse --absolute-git-dir 2>$null
    if ($gitDir) {
        $head = git rev-parse --verify -q HEAD 2>$null
        if (-not $head) { $head = 'none' }
        [IO.File]::WriteAllText((Join-Path $gitDir 'pbi-session-start'), $head)
    }
}
$status = Join-Path (Join-Path $root 'docs') 'STATUS.md'
if (Test-Path $status) {
    Write-Output 'Project status from docs/STATUS.md. Follow the session protocol in CLAUDE.md.'
    Get-Content $status -Encoding UTF8
} else {
    Write-Output 'docs/STATUS.md is missing. Tell the user before doing other work.'
}
exit 0
