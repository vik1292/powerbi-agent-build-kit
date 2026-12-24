# Looks for places PHI could be saved in project files. Prints file names and finding types, never values.
#   leak-scan.ps1                  scan every project file that Git would track
#   leak-scan.ps1 -Staged          scan what is about to be committed (the pre-commit hook runs this)
#   leak-scan.ps1 -Approve <file>  the user confirms a flagged file; any later change to it is flagged again
# Exit 0 = nothing found, 1 = review needed, 2 = the scan failed. A clean result is not proof that no PHI is present.
# Works in Windows PowerShell 5.1 and PowerShell 7. Keep this file plain ASCII: 5.1 misreads anything else.
param([switch]$Staged, [string]$Approve)
$ErrorActionPreference = 'Stop'
trap { Write-Output "The leak scan failed, so nothing is cleared: line $($_.InvocationInfo.ScriptLineNumber), $($_.Exception.GetType().Name)"; exit 2 }

$root = Split-Path $PSScriptRoot -Parent
$validation = Join-Path $root 'validation'
$reviewedFile = Join-Path $validation 'reviewed-files.txt'

function Start-Git([string]$arguments, [bool]$useInput) {
    $info = New-Object System.Diagnostics.ProcessStartInfo 'git', $arguments
    $info.WorkingDirectory = $root
    $info.UseShellExecute = $false
    $info.RedirectStandardOutput = $true
    $info.RedirectStandardInput = $useInput
    $info.StandardOutputEncoding = New-Object System.Text.UTF8Encoding $false
    return [System.Diagnostics.Process]::Start($info)
}
function Get-GitLines([string]$arguments) {
    $p = Start-Git $arguments $false
    $out = $p.StandardOutput.ReadToEnd()
    $p.WaitForExit()
    if ($p.ExitCode -ne 0) { throw 'git failed' }
    return @($out -split '\0|\r?\n' | Where-Object { $_ })
}
function Get-FileHashInGit([string]$path) { return @(Get-GitLines "hash-object -- `"$path`"")[0] }
function Read-ListFile([string]$path) {
    if (-not (Test-Path -LiteralPath $path)) { return @() }
    return @([IO.File]::ReadAllLines($path) | ForEach-Object { $_.Trim() } | Where-Object { $_ -and -not $_.StartsWith('#') })
}

if ($Approve) {
    if ([Console]::IsInputRedirected) { Write-Output 'Only the user can approve a file. Run this in your own PowerShell window.'; exit 2 }
    $full = (Resolve-Path -LiteralPath $Approve).ProviderPath
    $base = $root.TrimEnd('\', '/') + [IO.Path]::DirectorySeparatorChar
    if (-not $full.StartsWith($base, [StringComparison]::OrdinalIgnoreCase)) { Write-Output 'That file is not in this project.'; exit 2 }
    $rel = $full.Substring($base.Length) -replace '\\', '/'
    if ((Read-Host "Have you opened $rel and confirmed that it holds no PHI? Type yes") -ne 'yes') { Write-Output 'Not approved.'; exit 1 }
    [IO.File]::AppendAllText($reviewedFile, "$(Get-FileHashInGit $rel)  $rel`n")
    Write-Output "Approved $rel as it is now."
    exit 0
}

$allow = @(Read-ListFile (Join-Path $validation 'allowed-literals.txt'))
$reviewed = @(Read-ListFile $reviewedFile | ForEach-Object { ($_ -split '\s+')[0] })
$minimum = 0
$claudeFile = Join-Path $root 'CLAUDE.md'
if ((Test-Path $claudeFile) -and [IO.File]::ReadAllText($claudeFile) -match '(?im)^\W*Minimum cell size[^:\r\n]*:\s*(\d+)') { $minimum = [int]$Matches[1] }

$script:found = @()
$script:current = @()
function Add-Finding([string]$what) { $script:current += $what }

# --- Power BI report files: values saved in filters, slicers and bookmarks
function Find-Literals($node, [bool]$inFilter) {
    if ($null -eq $node -or $node -is [string] -or $node -is [ValueType]) { return }
    if ($node -is [System.Collections.IEnumerable]) { foreach ($n in $node) { Find-Literals $n $inFilter }; return }
    foreach ($p in $node.PSObject.Properties) {
        if ($inFilter -and $p.Name -eq 'Literal' -and $p.Value.Value -is [string]) {
            $v = $p.Value.Value
            if ($v.StartsWith("'") -or $v.StartsWith('datetime')) {
                if ($allow -notcontains $v.Trim("'")) { Add-Finding 'saved filter or slicer value' }
            } elseif ($v -match '^-?(\d{5,})(\.\d+)?[LDM]?$') {
                # Shorter numbers are usually years, ranks or flags.
                if ($allow -notcontains $v -and $allow -notcontains $Matches[1]) { Add-Finding 'saved filter or slicer number' }
            }
        }
        $deeper = $inFilter -or ($p.Name -in @('filter', 'filters', 'filterConfig', 'Where', 'selection'))
        Find-Literals $p.Value $deeper
    }
}

# --- CSV files: identifying columns, and small groups in results
$identifying = '^(patient|member|subscriber|beneficiary|person|provider)?(mrn|ssn|dob|firstname|lastname|middlename|fullname|surname|name|birthdate|dateofbirth|address|address1|street|streetaddress|email|emailaddress|phone|phonenumber|zip|zipcode|postalcode)$|^(patient|member|subscriber|beneficiary|medicalrecord|account|policy)(id|no|num|number|key)$|^socialsecurity(no|num|number)?$'
function Split-CsvLine([string]$line, [string]$separator) {
    $names = @()
    foreach ($m in [regex]::Matches($line, '(?:^|' + [regex]::Escape($separator) + ')(?:"((?:[^"]|"")*)"|([^' + [regex]::Escape($separator) + ']*))')) { $names += ($m.Groups[1].Value + $m.Groups[2].Value) }
    return $names
}
function Test-Csv([string]$file, [string]$text) {
    $lines = @($text -split '\r?\n' | Where-Object { $_.Trim() })
    if (-not $lines.Count) { return }
    $separator = @(',', ';', "`t") | Sort-Object { -($lines[0].Split($_).Count) } | Select-Object -First 1
    # DAX query view writes headers such as Date[Year Month] or [cell_n]; keep the part in brackets.
    $header = @(Split-CsvLine $lines[0] $separator | ForEach-Object { if ($_ -match '\[([^\]]+)\]\s*$') { $Matches[1] } else { $_ } } | ForEach-Object { $_.Trim().ToLowerInvariant() })
    foreach ($h in $header) { if (($h -replace '[^a-z0-9]', '') -match $identifying) { Add-Finding 'column that can identify a person' } }

    if ($file -notmatch '^validation/results/') { return }
    if (-not $minimum) { Add-Finding 'minimum cell size is not set in CLAUDE.md, so small groups were not checked'; return }
    $index = [array]::IndexOf($header, 'cell_n')
    if ($index -lt 0) { Add-Finding 'no cell_n column in the first line, so small groups were not checked'; return }
    if ($lines.Count -lt 2) { return }
    $columns = @(0..($header.Count - 1) | ForEach-Object { "c$_" })
    foreach ($row in @($lines[1..($lines.Count - 1)] | ConvertFrom-Csv -Delimiter $separator -Header $columns)) {
        $n = 0.0
        $isNumber = [double]::TryParse([string]$row."c$index", [Globalization.NumberStyles]'Float,AllowThousands', [Globalization.CultureInfo]::InvariantCulture, [ref]$n)
        if (-not $isNumber) { Add-Finding 'cell_n is not a number' }
        elseif ($n -ne 0 -and $n -lt $minimum) { Add-Finding 'group smaller than the minimum cell size' }
    }
}

# --- Any text file
$person = '(?<![A-Za-z])(MRN|SSN|(member|patient|subscriber|beneficiary|medical.?record).?(id|no|num|number))(?![A-Za-z])'
$patterns = @{
    'SSN-like number'          = '\b\d{3}-\d{2}-\d{4}\b'
    'email address'            = '\b[\w.+-]+@[\w-]+\.[A-Za-z]{2,}\b'
    'phone-like number'        = '\(\d{3}\)\s?\d{3}-\d{4}|\b\d{3}-\d{3}-\d{4}\b'
    'record number with value' = "(?i)$person\W{1,6}[A-Z]{0,3}\d{5,}"
    'birth date with value'    = '(?i)(?<![A-Za-z])(dob|birth.?date|date.?of.?birth)(?![A-Za-z])\W{1,6}(\d{1,2}[/-]\d{1,2}[/-]\d{2,4}|\d{4}-\d{2}-\d{2})'
}
$inlineData = '(?i)Binary\.FromText|#table\s*\(|\bDATATABLE\s*\(|Table\.From(Records|Rows|Columns|List)\s*\(|\bsource\s*=\s*\{'

function Test-Content([string]$file, [byte[]]$bytes) {
    if ($file -match '\.(abf|pbix|pbit|xlsx?|xlsm|xlsb|docx?|pptx?|msg|parquet|bak|db|sqlite|mdb|accdb|png|jpe?g|gif|bmp|tiff?|pdf|zip|7z|gz)$') { Add-Finding 'file type that can hold data; review or remove'; return }
    # StreamReader follows a byte order mark, which SQL Server tools often write.
    $reader = New-Object IO.StreamReader (New-Object IO.MemoryStream (, $bytes)), ([Text.Encoding]::UTF8), $true
    $text = $reader.ReadToEnd()
    if ($text.IndexOf([char]0) -ge 0) { Add-Finding 'not a text file, so it was not checked; review or remove'; return }
    foreach ($k in $patterns.Keys) {
        foreach ($m in [regex]::Matches($text, $patterns[$k])) { if ($allow -notcontains $m.Value) { Add-Finding $k } }
    }
    if ($file -match '\.(tmdl|bim)$') {
        if ($text -match $inlineData) { Add-Finding 'data rows stored in the model file' }
        if ($file -match '/roles/' -or $text -match '(?m)^\s*tablePermission\b') {
            $code = $text -replace '(?m)^\s*///.*$', ''
            foreach ($m in [regex]::Matches($code, '"([^"\r\n]+)"|[=<>,{]\s*(\d{5,})\b')) {
                if ($allow -notcontains ($m.Groups[1].Value + $m.Groups[2].Value)) { Add-Finding 'fixed value in a security role' }
            }
        }
    }
    if ($file -match '\.(csv|tsv)$') { Test-Csv $file $text }
    if ($file -match '\.Report/.*\.json$') {
        $json = $null
        try { $json = $text | ConvertFrom-Json } catch { Add-Finding 'invalid JSON; not checked' }
        Find-Literals $json $false
    }
}
function Save-Findings([string]$file, [string]$hash) {
    if ($script:current.Count) {
        if (-not $hash) { $hash = Get-FileHashInGit $file }
        if ($reviewed -notcontains $hash) {
            foreach ($g in ($script:current | Group-Object)) { $script:found += "REVIEW  ${file}: $($g.Name) x$($g.Count)" }
        }
    }
    $script:current = @()
}

try { $null = Get-GitLines 'rev-parse --git-dir' } catch { Write-Output 'Not a Git repo, or Git is not installed, so nothing was scanned.'; exit 2 }
$scanned = 0
if ($Staged) {
    # Read the staged copy, which can differ from the file on disk. One git process serves every file.
    $entries = @(Get-GitLines '-c core.quotepath=off diff --cached --raw --no-abbrev --no-renames --diff-filter=ACMT')
    $git = Start-Git 'cat-file --batch' $true
    $in = $git.StandardInput.BaseStream; $out = $git.StandardOutput.BaseStream
    function Send-Line([string]$s) { $b = [Text.Encoding]::ASCII.GetBytes("$s`n"); $in.Write($b, 0, $b.Length); $in.Flush() }
    function Read-Line { $s = ''; while (($c = $out.ReadByte()) -ne 10) { if ($c -lt 0) { throw 'git stopped' }; $s += [char]$c }; return $s }
    Send-Line 'start'; $null = Read-Line   # Windows PowerShell can put a byte order mark before the first line
    foreach ($e in $entries) {
        $meta, $file = $e -split "`t", 2
        $mode, $hash = ($meta -split ' ')[1, 3]
        if ($mode -eq '160000') { Add-Finding 'Git submodule; not checked'; Save-Findings $file $hash; continue }
        Send-Line $hash
        $size = [int]((Read-Line) -split ' ')[2]
        $bytes = New-Object byte[] $size
        $at = 0
        while ($at -lt $size) { $n = $out.Read($bytes, $at, $size - $at); if ($n -le 0) { throw 'git stopped' }; $at += $n }
        $null = $out.ReadByte()
        Test-Content $file $bytes
        Save-Findings $file $hash
        $scanned++
    }
    $git.StandardInput.Close(); $git.WaitForExit()
} else {
    $deleted = @(Get-GitLines '-c core.quotepath=off ls-files --deleted')
    foreach ($file in @(Get-GitLines '-c core.quotepath=off ls-files --cached --others --exclude-standard' | Sort-Object -Unique)) {
        if ($deleted -contains $file) { continue }
        Test-Content $file ([IO.File]::ReadAllBytes((Join-Path $root $file)))
        Save-Findings $file ''
        $scanned++
    }
}

if ($script:found.Count) {
    $script:found
    Write-Output "Scanned $scanned files. The user should open these files and check them."
    Write-Output 'If a file is safe, the user runs tools/leak-scan.ps1 -Approve <file> in their own PowerShell window.'
    exit 1
}
Write-Output "Scanned $scanned files. Nothing found by these checks."
exit 0
