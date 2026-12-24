# Shared by the test files. Works in Windows PowerShell 5.1 and PowerShell 7.
$kit = Split-Path $PSScriptRoot -Parent
$shell = (Get-Process -Id $PID).Path
$script:failed = 0; $script:passed = 0
function Check([string]$name, [bool]$ok, $detail) {
    if ($ok) { $script:passed++ } else { $script:failed++; Write-Output "FAIL  $name"; if ($detail) { $detail | ForEach-Object { "      $_" } } }
}
function New-Project {
    $dir = Join-Path ([IO.Path]::GetTempPath()) ('pbi kit ' + [guid]::NewGuid().ToString('N').Substring(0, 8))   # a space, on purpose
    $null = & (Join-Path $kit 'scripts/scaffold.ps1') -Target $dir
    git -C $dir init -q
    git -C $dir config user.name test
    git -C $dir config user.email 'test@localhost'
    git -C $dir config commit.gpgsign false
    git -C $dir config core.autocrlf false
    git -C $dir config core.hooksPath .githooks
    return $dir
}
function Write-File([string]$dir, [string]$rel, [string]$text, $encoding) {
    $path = Join-Path $dir $rel
    $null = New-Item -ItemType Directory -Force (Split-Path $path -Parent)
    if (-not $encoding) { $encoding = New-Object Text.UTF8Encoding $false }
    [IO.File]::WriteAllText($path, $text, $encoding)
}
function Invoke-Script([string]$file, [string[]]$arguments, [string]$stdin) {
    $script:output = @($stdin | & $shell -NoProfile -ExecutionPolicy Bypass -File $file @arguments 2>&1 | ForEach-Object { "$_" })
    $script:code = $LASTEXITCODE
}
function Set-Minimum([string]$dir, [string]$n) {
    $f = Join-Path $dir 'CLAUDE.md'
    [IO.File]::WriteAllText($f, [IO.File]::ReadAllText($f).Replace('[number from compliance]', $n))
}
function Complete-Tests([string[]]$folders) {
    foreach ($d in $folders) { Remove-Item -LiteralPath $d -Recurse -Force }
    Write-Output "$script:passed passed, $script:failed failed"
    exit [int]($script:failed -gt 0)
}
