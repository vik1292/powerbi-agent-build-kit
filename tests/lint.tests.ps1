. (Join-Path $PSScriptRoot 'common.ps1')
$p = New-Project
$bin = Join-Path ([IO.Path]::GetTempPath()) ('pbi bin ' + [guid]::NewGuid().ToString('N').Substring(0, 8))
$lint = Join-Path $p 'tools/lint.ps1'
$keepPath = $env:PATH
# Without a real validator from this computer
$env:PATH = (@($env:PATH.Split([IO.Path]::PathSeparator)) | Where-Object { $_ -and -not (Test-Path (Join-Path $_ 'powerbi-report-author*')) }) -join [IO.Path]::PathSeparator
function Lint { Invoke-Script $lint }
function Said([string]$pattern) { return [bool]($output -match $pattern) }
Lint
Check 'nothing to check yet' ($code -eq 0 -and (Said 'no model or report')) $output

# A good project
$t = "`t"
$model = "model Model`n`nref table Visits`nref table Clinic`nref table Date`n"
$visits = @"
/// One row per visit.
table Visits
${t}lineageTag: aaa-1

$t/// Visits missed. Excludes cancellations. (M-001)
${t}measure No-Shows =
$t$t$t``````
$t${t}measure Fake Name = 1
$t$t$t``````
$t${t}formatString: #,0
$t${t}displayFolder: Visits

${t}column 'Clinic Key'
$t${t}dataType: int64
$t${t}isHidden
$t${t}sourceColumn: clinic_key

${t}column 'Visit Date'
$t${t}isHidden
$t${t}sourceColumn: visit_date

${t}partition Visits = m
$t${t}mode: import
$t${t}source =
$t$t$t${t}let x = 1 in x
"@
$clinic = "table Clinic`n`n`tcolumn 'Clinic Key'`n`t`tisHidden`n`t`tsourceColumn: clinic_key`n`n`tcolumn 'Clinic Name'`n`t`tsourceColumn: clinic_name`n"
$date = "table Date`n`tdataCategory: Time`n`n`tcolumn Date`n`t`tisKey`n`t`tsourceColumn: [Date]`n`n`tcolumn Month`n`t`tsourceColumn: [Month]`n`t`tsortByColumn: 'Month Number'`n`n`tcolumn 'Month Number'`n`t`tisHidden`n`t`tsourceColumn: [Month Number]`n"
$links = "relationship a`n`tfromColumn: Visits.'Clinic Key'`n`ttoColumn: Clinic.'Clinic Key'`n`nrelationship b`n`tfromColumn: Visits.'Visit Date'`n`ttoColumn: Date.Date`n"
$metrics = "# Metrics`n`n## M-001 No-shows`n- **Status:** approved`n"
$plan = "# Page plan`n`n## Main page`n`n- **Status:** approved`n"
function New-Visual([string]$id, [int]$x, [string]$kind, [string]$table, [string]$field) {
    return '{"name":"' + $id + '","position":{"x":' + $x + ',"y":100,"width":300,"height":200},"visual":{"visualType":"cardVisual","query":{"queryState":{"Data":{"projections":[{"field":{"' + $kind + '":{"Expression":{"SourceRef":{"Entity":"' + $table + '"}},"Property":"' + $field + '"}}}]}}},"visualContainerObjects":{"title":[{"properties":{"text":{"expr":{"Literal":{"Value":"''No-shows''"}}}}}],"general":[{"properties":{"altText":{"expr":{"Literal":{"Value":"''No-shows, all months''"}}}}}]}}}'
}
$def = 'A.SemanticModel/definition'; $pages = 'A.Report/definition/pages'
$good = @{
    "$def/model.tmdl" = $model; "$def/relationships.tmdl" = $links; "$def/tables/Visits.tmdl" = $visits; "$def/tables/Clinic.tmdl" = $clinic; "$def/tables/Date.tmdl" = $date
    'docs/METRICS.md' = $metrics; 'docs/PAGES.md' = $plan
    'A.Report/definition.pbir' = '{"datasetReference":{"byPath":{"path":"../A.SemanticModel"}}}'
    'A.Report/definition/report.json' = '{}'
    "$pages/pages.json" = '{"pageOrder":["main"]}'
    "$pages/main/page.json" = '{"name":"main","displayName":"Main page","width":1280,"height":720}'
    "$pages/main/visuals/v1/visual.json" = (New-Visual 'v1' 24 'Measure' 'Visits' 'No-Shows')
    "$pages/main/visuals/v2/visual.json" = (New-Visual 'v2' 340 'Measure' 'visits' 'no-shows')
}
function Reset-Files { foreach ($f in $good.Keys) { Write-File $p $f $good[$f] } }
Reset-Files
$state = (git -C $p status --porcelain -uall) -join "`n"
Lint
Check 'a good project has no findings' ($code -eq 0 -and (Said '^0 errors, 0 warnings')) $output
Check 'the linter changes nothing' ($state -eq ((git -C $p status --porcelain -uall) -join "`n"))

$v1 = "$pages/main/visuals/v1/visual.json"; $tables = "$def/tables"
# file, text to replace, new text, level, expected message
$cases = @(
    @("$tables/Visits.tmdl", 'measure No-Shows =', 'measure No Shows =', 'ERROR', 'measure name with spaces'),
    @("$tables/Visits.tmdl", "`tcolumn 'Clinic Key'", "  column 'Clinic Key'", 'ERROR', 'indented with spaces'),
    @("$tables/Visits.tmdl", 'sourceColumn: clinic_key', 'summarizeBy: none', 'ERROR', 'no sourceColumn'),
    @("$tables/Visits.tmdl", 'M-001', 'M-009', 'ERROR', "M-009, which isn't in docs/METRICS.md"),
    @("$tables/Visits.tmdl", ' (M-001)', '', 'WARN', 'no metric ID'),
    @("$tables/Visits.tmdl", 'formatString: #,0', 'isSimpleMeasure', 'WARN', 'no format string'),
    @("$tables/Visits.tmdl", 'displayFolder: Visits', 'isSimpleMeasure', 'WARN', 'no display folder'),
    @("$tables/Visits.tmdl", "`t`tisHidden`n`t`tsourceColumn: visit_date", "`t`tsourceColumn: visit_date", 'WARN', 'Visit Date\] is visible'),
    @("$tables/Clinic.tmdl", "table Clinic`n", "table Clinic`n`tlineageTag: aaa-1`n", 'ERROR', 'lineageTag is already used'),
    @("$tables/Clinic.tmdl", "`tcolumn 'Clinic Name'", "`tmeasure no-shows = 1`n`n`tcolumn 'Clinic Name'", 'ERROR', 'second measure'),
    @("$tables/Date.tmdl", "sortByColumn: 'Month Number'", 'sortByColumn: Gone', 'ERROR', 'sorts by \[Gone\]'),
    @("$tables/Date.tmdl", "`t`tisKey`n", '', 'WARN', 'no column marked isKey'),
    @("$tables/Date.tmdl", "`tdataCategory: Time`n", '', 'WARN', 'no table is marked as the date table'),
    @("$def/relationships.tmdl", "Clinic.'Clinic Key'", "Clinic.'Old Key'", 'ERROR', "relationship uses 'Clinic'\[Old Key\]"),
    @("$def/relationships.tmdl", "`ttoColumn: Date.Date", "`tcrossFilteringBehavior: bothDirections`n`ttoColumn: Date.Date", 'WARN', 'both directions'),
    @("$def/model.tmdl", "ref table Clinic`n", '', 'WARN', "'Clinic' has no 'ref table'"),
    @("$def/model.tmdl", 'model Model', "model Model`n`nannotation __PBI_TimeIntelligenceEnabled = 1", 'WARN', 'auto date/time is on'),
    @('docs/METRICS.md', 'approved', 'draft', 'WARN', "M-001, which isn't approved"),
    @('docs/METRICS.md', 'approved', "approved`n`n## M-002 Rate`n- **Status:** approved", 'WARN', 'M-002 is approved, but no measure'),
    @('docs/PAGES.md', 'approved', 'draft', 'WARN', 'not an approved page'),
    @($v1, '"No-Shows"', '"No Shows"', 'ERROR', "uses 'Visits'\[No Shows\], which isn't in the model"),
    @($v1, '"Entity":"Visits"', '"Entity":"Clinic"', 'ERROR', "that measure is in 'Visits'"),
    @($v1, '"Entity":"Visits"', '"Entity":"Visit"', 'ERROR', "uses table 'Visit'"),
    @($v1, '"Measure"', '"Column"', 'ERROR', 'as a column, but it is a measure'),
    @($v1, '{"Measure":{"Expression":{"SourceRef":{"Entity":"Visits"}},"Property":"No-Shows"}}', '{"Aggregation":{"Expression":{"Column":{"Expression":{"SourceRef":{"Entity":"Clinic"}},"Property":"Clinic Name"}},"Function":5}}', 'WARN', 'calculates a total from column'),
    @($v1, '"Measure":{"Expression":{"SourceRef":{"Entity":"Visits"}},"Property":"No-Shows"}', '"Column":{"Expression":{"SourceRef":{"Entity":"Visits"}},"Property":"Clinic Key"}', 'WARN', 'hidden column'),
    @($v1, '"query":{', '"filters":{"From":[{"Name":"c","Entity":"Clinic","Type":0}],"Where":[{"Column":{"Expression":{"SourceRef":{"Source":"c"}},"Property":"Gone"}}]},"query":{', 'ERROR', "uses 'Clinic'\[Gone\]"),
    @($v1, '"x":24', '"x":1100', 'ERROR', 'partly outside the page'),
    @($v1, '"x":24', '"x":200', 'WARN', 'overlaps visual v1'),
    @($v1, '"name":"v1"', '"name":"v2"', 'ERROR', 'same name as'),
    @($v1, '"title"', '"subTitle"', 'WARN', 'has no title'),
    @($v1, '"altText"', '"other"', 'WARN', 'has no alt text'),
    @($v1, "''No-shows''".Replace("''", "'"), 'No-shows', 'ERROR', 'needs single quotes'),
    @($v1, "'No-shows'", "'No-shows: 8675'", 'WARN', 'contains a number'),
    @($v1, '"query":{', '"sortDefinition":{},"query":{', 'ERROR', 'goes inside query'),
    @($v1, 'cardVisual', 'multiRowCard', 'WARN', 'outdated'),
    @($v1, '"visual":{', '"visual":', 'ERROR', 'not valid JSON'),
    @("$pages/pages.json", '"main"', '', 'ERROR', 'not listed in pageOrder'),
    @("$pages/pages.json", '"main"', '"main","gone"', 'ERROR', 'lists page gone'),
    @("$pages/main/page.json", 'Main page', 'Template', 'WARN', 'delete it before release')
)
foreach ($c in $cases) {
    $old = $good[$c[0]] -replace "`r", ''; $new = $old.Replace($c[1], $c[2])
    Write-File $p $c[0] $new
    Lint
    Check "$($c[3]): $($c[4])" ($new -cne $old -and (Said "^$($c[3]) .*$($c[4])") -and $code -eq [int]($c[3] -eq 'ERROR')) $output
    Check "title is not printed: $($c[4])" (-not (Said '8675')) $output
    Write-File $p $c[0] $good[$c[0]]
}
Write-File $p "$pages/bad name/page.json" '{"name":"bad name","displayName":"Main page"}'
Lint
Check 'a page folder that Desktop skips' ($code -eq 1 -and (Said '^ERROR .*Desktop skips this page')) $output
Remove-Item -LiteralPath (Join-Path $p "$pages/bad name") -Recurse

# The leak scan, not the linter, catches a value saved in a slicer.
Write-File $p $v1 $good[$v1].Replace('"query":{', '"objects":{"general":[{"properties":{"filter":{"filter":{"Where":[{"Literal":{"Value":"''Someone''"}}]}}}}]},"query":{')
Invoke-Script (Join-Path $p 'tools/leak-scan.ps1')
Check 'leak scan catches a saved slicer value' ($code -eq 1 -and (Said 'saved filter or slicer value')) $output
Reset-Files

# Microsoft's validator: a stand-in that repeats a value in its message
function Set-Validator([string]$version, [string]$reply) {
    $null = New-Item -ItemType Directory -Force $bin
    [IO.File]::WriteAllText((Join-Path $bin 'reply.json'), $reply)
    if ($env:OS -eq 'Windows_NT') {
        [IO.File]::WriteAllText((Join-Path $bin 'powerbi-report-author.cmd'), "@echo off`r`nif `"%1`"==`"--version`" (echo $version) else (echo %* > `"%~dp0args.txt`" & type `"%~dp0reply.json`")`r`n")
    } else {
        $f = Join-Path $bin 'powerbi-report-author'
        [IO.File]::WriteAllText($f, "#!/bin/sh`nd=`$(dirname `"`$0`")`nif [ `"`$1`" = --version ]; then echo $version; else echo `"`$@`" > `"`$d/args.txt`"; cat `"`$d/reply.json`"; fi`n")
        chmod +x $f
    }
}
$env:PATH = $bin + [IO.Path]::PathSeparator + $env:PATH
Set-Validator '0.5.0' '{"data":{"result":"failed","errorCount":1,"warningCount":0,"diagnostics":{"PBIR_ROLE_UNKNOWN":{"severity":"error","items":[{"message":"secret 8675","file":"x/visual.json"}]}}}}'
Lint
Check 'validator findings are shown' ($code -eq 1 -and (Said '^ERROR .*PBIR_ROLE_UNKNOWN')) $output
Check 'validator messages are not printed' (-not (Said '8675')) $output
Check 'validator runs offline' ([IO.File]::ReadAllText((Join-Path $bin 'args.txt')) -match '^validate --no-schema ') $output
Set-Validator '0.5.0' '{"data":{"result":"succeeded","errorCount":0,"warningCount":0}}'
Lint
Check 'a clean validator result' ($code -eq 0 -and (Said 'validator checked A.Report: 0 errors')) $output
Set-Validator '9.9.9' '{}'
Lint
Check 'another validator version is skipped' ($code -eq 0 -and (Said 'was skipped')) $output
$env:PATH = $keepPath

# Which files may a role change?
$role = Join-Path $p 'tools/check-role.ps1'
Invoke-Script $role @('pbi-validator')
Check 'no first commit yet' ($code -eq 2) $output
git -C $p add -A; git -C $p -c core.hooksPath=none commit -q -m start
Invoke-Script $role @('pbi-validator')
Check 'nothing changed' ($code -eq 0 -and (Said 'Nothing has changed')) $output
Invoke-Script $role @('someone')
Check 'unknown role' ($code -eq 2 -and (Said 'pbi-model-builder')) $output
Write-File $p 'validation/queries/M 1.sql' 'x'; Write-File $p 'validation/MODEL_REVIEW.md' 'x'; Write-File $p 'docs/handoffs/T-011.md' 'x'; Write-File $p 'docs/STATUS.md' 'x'
Invoke-Script $role @('pbi-validator')
Check 'a role inside its folders' ($code -eq 0 -and (Said '^MAIN .*STATUS') -and (Said '^OK .*M 1\.sql')) $output
Invoke-Script $role @('pbi-report-builder')
Check 'a role outside its folders' ($code -eq 1 -and (Said '^OUTSIDE validation/queries/M 1\.sql')) $output
Remove-Item -LiteralPath (Join-Path $p "$tables/Clinic.tmdl")
Invoke-Script $role @('pbi-validator')
Check 'a deleted file counts' ($code -eq 1 -and (Said '^OUTSIDE .*Clinic\.tmdl')) $output
git -C $p add -A; git -C $p -c core.hooksPath=none commit -q -m role
Invoke-Script $role @('pbi-validator', '-Since', 'HEAD~1')
Check 'changes the role committed itself' ($code -eq 1 -and (Said '^OUTSIDE .*Clinic\.tmdl')) $output

# Both scripts must allow the same files.
$lists = foreach ($f in 'tools/check-role.ps1', '.claude/hooks/scope-guard.ps1') { ([regex]::Match([IO.File]::ReadAllText((Join-Path $p $f)), '(?s)\$allowed = @\{.*?\n\}').Value) -replace "`r", '' }
Check 'check-role and scope-guard have the same list' ($lists[0] -and $lists[0] -ceq $lists[1])
Complete-Tests @($p, $bin)
