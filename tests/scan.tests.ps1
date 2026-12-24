# Every value here is invented.
. (Join-Path $PSScriptRoot 'common.ps1')
$p = New-Project
$scan = Join-Path $p 'tools/leak-scan.ps1'
Invoke-Script $scan
Check 'new project is clean' ($code -eq 0) $output

Set-Minimum $p '11'
function Visual([string]$value) { '{"filterConfig":{"filters":[{"filter":{"Where":[{"Condition":{"In":{"Values":[[{"Literal":{"Value":"' + $value + '"}}]]}}}]}}]}}' }
$accent = 'caf' + [char]0xE9
$cases = @(
    @('A.Report/definition/text.json', (Visual "'Jane Sample'"), 'saved filter or slicer value'),
    @('A.Report/definition/number.json', (Visual '12345678L'), 'saved filter or slicer number'),
    @('A.Report/definition/year.json', (Visual '2026L'), ''),
    @('A.Report/definition/allowed.json', (Visual "'North'"), ''),
    @('A.Report/definition/broken.json', '{"a":', 'invalid JSON'),
    @('data/ids.csv', "Region,Patient ID`nNorth,x", 'column that can identify'),
    @('data/names.tsv', "region`t`"First Name`"`nNorth`tx", 'column that can identify'),
    @('data/plain.csv', "Region,Visits`nNorth,40", ''),
    @('validation/results/M-001_sql.csv', "Month,Value,cell_n`n2026-01,5,40`n2026-02,2,4", 'group smaller'),
    @('validation/results/M-002_dax.csv', "Date[Year Month],[Value],[cell_n]`r`n2026-01,5,`"1,240`"`r`n2026-02,0,0`r`n", ''),
    @('validation/results/M-003_sql.csv', "2026-01,5,40", 'no cell_n column'),
    @('validation/results/M-005_dax.csv', "[cut]`t[group]`t[value]`t[cell_n]`r`nmonth`t2026-01`t42`t42`r`n", ''),
    @('validation/results/M-006_dax.csv', "[cut]`t[group]`t[value]`t[cell_n]`r`nclinic`tDogwood`t4`t4`r`n", 'group smaller'),
    @('validation/results/M-004_sql.csv', "Month;cell_n`n2026-01;<11", 'cell_n is not a number'),
    @('A.SemanticModel/definition/roles/R.tmdl', "role R`n`ttablePermission Staff = Staff[Email] = `"Jane Sample`"", 'fixed value in a security role'),
    @('A.SemanticModel/definition/roles/Ok.tmdl', "/// Uses `"Map`"`nrole Ok`n`ttablePermission Map = 'Map'[User] = USERPRINCIPALNAME()", ''),
    @('A.SemanticModel/definition/tables/D.tmdl', "table D`n`tpartition D = calculated`n`t`tsource = DATATABLE(`"a`", STRING, {{`"x`"}})", 'data rows stored'),
    @('A.SemanticModel/definition/tables/Ok.tmdl', "table Ok`n`tmeasure N = DIVIDE([A], [B])`n`tpartition Ok = m`n`t`tsource = Sql.Database(Server, Db)", ''),
    @('validation/queries/a.sql', "select 1 where member_id = '12345678'", 'record number'),
    @('notes/dob.md', 'dob: 1/2/1950', 'birth date'),
    @('notes/run.log', 'call 555-123-4567', 'phone-like'),
    @('notes/file.docx', 'x', 'file type that can hold data'),
    @('notes/blob.xyz', "a$([char]0)b", 'not a text file'),
    @("notes/$accent.md", 'SSN 123-45-6789', 'SSN-like'),
    @('notes/owner.md', 'Owner: allowed@example.com', '')
)
[IO.File]::AppendAllText((Join-Path $p 'validation/allowed-literals.txt'), "North`nallowed@example.com`n")
foreach ($c in $cases) { Write-File $p $c[0] $c[1] }
Write-File $p 'notes/utf16.sql' 'select 1 -- 123-45-6789' ([Text.Encoding]::Unicode)
$cases += , @('notes/utf16.sql', '', 'SSN-like')

function Check-Cases([string]$mode) {
    foreach ($c in $cases) {
        # The console may not be able to print an accented file name, so match on the rest.
        $name = $c[0]; if ($name -match '[^ -~]') { $name = 'notes/caf' }
        $hits = @($output | Where-Object { $_ -like "REVIEW  $name*" })
        if ($c[2]) { Check "$mode $($c[0]) found" (@($hits | Where-Object { $_ -like "*$($c[2])*" }).Count -gt 0) $hits }
        else { Check "$mode $($c[0]) not flagged" ($hits.Count -eq 0) $hits }
    }
    Check "$mode exit code" ($code -eq 1) $output
    Check "$mode prints no values" (-not (($output -join "`n") -match 'Jane|12345678|6789|1950|4567')) $output
}
Invoke-Script $scan; Check-Cases 'full:'
git -C $p add -A
Invoke-Script $scan @('-Staged'); Check-Cases 'staged:'

Invoke-Script $scan @('-Approve', (Join-Path $p 'notes/dob.md')) 'yes'
Check 'approve refuses input that is not typed' ($code -eq 2) $output

$hash = git -C $p hash-object notes/dob.md
[IO.File]::AppendAllText((Join-Path $p 'validation/reviewed-files.txt'), "$hash  notes/dob.md`n")
Invoke-Script $scan
Check 'approved file is skipped' (-not ($output -like '*notes/dob.md*')) $output
Write-File $p 'notes/dob.md' 'dob: 1/2/1951'
Invoke-Script $scan
Check 'approval ends when the file changes' ([bool]($output -like '*notes/dob.md*')) $output
Complete-Tests $p
