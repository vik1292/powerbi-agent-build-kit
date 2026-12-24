# Looks for places PHI could be saved in project files. Prints file names and finding types, never values.
# Exit 0 = nothing found, 1 = review needed. A clean result is not proof that no PHI is present.
$root = Split-Path $PSScriptRoot -Parent
Set-Location $root
$allowFile = Join-Path (Join-Path $root 'validation') 'allowed-literals.txt'
$allow = @()
if (Test-Path $allowFile) { $allow = @(Get-Content $allowFile -Encoding UTF8 | Where-Object { $_ -and -not $_.StartsWith('#') } | ForEach-Object { $_.Trim() }) }
$script:found = @()
function Add-Finding($file, $what) { $script:found += [pscustomobject]@{ File = $file; Finding = $what } }

function Find-Literals($node, [bool]$inFilter, $file) {
    if ($null -eq $node -or $node -is [string] -or $node -is [ValueType]) { return }
    if ($node -is [System.Collections.IEnumerable]) { foreach ($n in $node) { Find-Literals $n $inFilter $file }; return }
    foreach ($p in $node.PSObject.Properties) {
        if ($inFilter -and $p.Name -eq 'Literal' -and $p.Value.Value -is [string]) {
            $v = $p.Value.Value
            if (($v.StartsWith("'") -or $v.StartsWith('datetime')) -and ($allow -notcontains $v.Trim("'"))) { Add-Finding $file 'saved filter or slicer value' }
        }
        $deeper = $inFilter -or ($p.Name -in @('filter', 'filters', 'filterConfig', 'Where', 'selection'))
        Find-Literals $p.Value $deeper $file
    }
}

$patterns = @{
    'SSN-like number'          = '\b\d{3}-\d{2}-\d{4}\b'
    'email address'            = '\b[\w.+-]+@[\w-]+\.[A-Za-z]{2,}\b'
    'phone-like number'        = '\(\d{3}\)\s?\d{3}-\d{4}|\b\d{3}-\d{3}-\d{4}\b'
    'record number with value' = '(?i)\b(MRN|member.?id|patient.?id)\b\W{1,3}\d{5,}'
}
$files = @(git -c core.quotepath=off ls-files --cached --others --exclude-standard 2>$null)
if ($LASTEXITCODE -ne 0) { Write-Output 'Not a Git repo, so nothing was scanned.'; exit 1 }
$scanned = 0
foreach ($f in ($files | Sort-Object -Unique)) {
    if (-not (Test-Path -LiteralPath $f)) { continue }
    if ($f -match '\.(abf|pbix|xlsx|xls|parquet|bak|png|jpg|jpeg|pdf|zip)$') { Add-Finding $f 'file type that can hold data; review or remove'; continue }
    if ($f -notmatch '\.(json|tmdl|md|csv|sql|dax|txt|m|pbip|platform)$') { continue }
    $scanned++
    $text = [IO.File]::ReadAllText((Join-Path $root $f))
    foreach ($k in $patterns.Keys) { if ($text -match $patterns[$k]) { Add-Finding $f $k } }
    if ($f -match '\.tmdl$' -and $text -match 'Binary\.FromText|#table\(') { Add-Finding $f 'data rows stored in the model file' }
    if ($f -match '\.Report/.*\.json$') {
        try { Find-Literals ($text | ConvertFrom-Json) $false $f } catch { Add-Finding $f 'invalid JSON; not checked' }
    }
}
if ($script:found.Count) {
    $script:found | Group-Object File, Finding | ForEach-Object { "REVIEW  $($_.Group[0].File): $($_.Group[0].Finding) x$($_.Count)" }
    Write-Output "Scanned $scanned files. The user should open these files and check them."
    exit 1
}
Write-Output "Scanned $scanned files. Nothing found by these checks."
exit 0
