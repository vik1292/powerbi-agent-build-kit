# Checks the Power BI model and report files for mistakes that Desktop reports badly or not at all. Changes nothing.
#   powershell.exe -NoProfile -ExecutionPolicy Bypass -File tools\lint.ps1
# ERROR = will break or give wrong pages, WARN = breaks a rule of this project. Exit 0 = no errors, 1 = errors, 2 = the check failed.
# Prints names of files, tables, fields and visuals, never titles or filter values. It doesn't look for PHI: leak-scan.ps1 does.
# If Microsoft's report validator is installed in the tested version, its offline check runs too.
# Works in Windows PowerShell 5.1 and PowerShell 7. Keep this file plain ASCII: 5.1 misreads anything else.
$ErrorActionPreference = 'Stop'
trap { Write-Output "The check failed, so nothing is confirmed: line $($_.InvocationInfo.ScriptLineNumber), $($_.Exception.GetType().Name)"; exit 2 }
$testedValidator = '0.5.0'
$root = Split-Path $PSScriptRoot -Parent
$script:errors = 0; $script:warnings = 0; $script:lines = @()   # collected, because a function's output becomes its return value
function Get-Rel([string]$path) { return $path.Substring($root.TrimEnd('\', '/').Length + 1) -replace '\\', '/' }
function Add-Error([string]$where, [string]$what) { $script:errors++; $script:lines += "ERROR $where : $what" }
function Add-Warning([string]$where, [string]$what) { $script:warnings++; $script:lines += "WARN  $where : $what" }
function Read-Doc([string]$rel) {
    $f = Join-Path $root $rel
    if (Test-Path -LiteralPath $f) { return [IO.File]::ReadAllText($f) }
    return ''
}
$name = "('(?:[^']|'')+'|[^\s='.]+)"
function Get-Name([string]$text) {
    if ($text.StartsWith("'")) { return $text.Substring(1, $text.Length - 2).Replace("''", "'") }
    return $text
}

# --- Model
function Read-Model($folder) {
    # Hashtables made with @{} ignore upper and lower case, as Power BI does.
    $model = @{ Tables = @{}; Measures = @{}; Refs = @(); Relationships = @(); Tags = @{}; AutoDate = $false }
    foreach ($file in Get-ChildItem -LiteralPath (Join-Path $folder.FullName 'definition') -Recurse -File -Filter *.tmdl) {
        $rel = Get-Rel $file.FullName
        $table = $null; $item = $null; $link = $null; $fence = $false; $notes = @(); $n = 0; $spaces = $false
        foreach ($line in [IO.File]::ReadAllLines($file.FullName)) {
            $n++
            $ticks = [regex]::Matches($line, '```').Count
            if ($fence) { if ($ticks % 2) { $fence = $false }; continue }
            if ($ticks % 2) { $fence = $true }
            if ($line -match '^\t*///\s?(.*)$') { $notes += $Matches[1]; continue }
            if (-not $line.Trim()) { continue }
            if (-not $spaces -and $line -match '^ +(measure|column|partition|hierarchy|dataType|lineageTag|fromColumn|toColumn)\b') {
                $spaces = $true; Add-Error "${rel}:$n" 'indented with spaces; use tabs. Other checks of this file may be wrong'
            }
            if ($line -match '^\t*lineageTag:\s*(\S+)') {
                $tag = $Matches[1]
                if ($model.Tags.ContainsKey($tag)) { Add-Error "${rel}:$n" "lineageTag is already used in $($model.Tags[$tag]); the model won't load" } else { $model.Tags[$tag] = "${rel}:$n" }
            }
            if ($line -match '^\S') {
                $table = $null; $item = $null; $link = $null
                if ($line -cmatch "^table $name\s*$") {
                    $t = Get-Name $Matches[1]
                    if (-not $model.Tables.ContainsKey($t)) { $model.Tables[$t] = @{ Name = $t; File = "${rel}:$n"; Columns = @{}; Measures = @{}; Hierarchies = @{}; Time = $false; Auto = ($t -match '^(LocalDateTable|DateTableTemplate)_') } }
                    $table = $model.Tables[$t]
                }
                elseif ($line -cmatch '^table ') { Add-Error "${rel}:$n" 'a table name with spaces or special characters needs single quotes' }
                elseif ($line -cmatch "^ref table $name\s*$") { $model.Refs += Get-Name $Matches[1] }
                elseif ($line -cmatch '^relationship ') { $link = @{ File = "${rel}:$n"; From = ''; To = ''; Both = $false; Many = $false }; $model.Relationships += $link }
                elseif ($line -match '^annotation __PBI_TimeIntelligenceEnabled\s*=\s*1') { $model.AutoDate = $true }
            }
            elseif ($link -and $line -match '^\t(\w+):\s*(.+?)\s*$') {
                switch ($Matches[1]) {
                    'fromColumn' { $link.From = $Matches[2] }
                    'toColumn' { $link.To = $Matches[2] }
                    'crossFilteringBehavior' { $link.Both = $Matches[2] -eq 'bothDirections' }
                    'toCardinality' { $link.Many = $Matches[2] -eq 'many' }
                }
            }
            elseif ($table -and $line -match '^\t[^\t]') {
                $item = $null
                if ($line -cmatch "^\t(measure|column) $name\s*(=.*)?$") {
                    $kind = $Matches[1]; $label = Get-Name $Matches[2]; $calculated = [bool]$Matches[3]
                    $item = @{ Name = $label; Kind = $kind; Table = $table.Name; File = "${rel}:$n"; Notes = ($notes -join ' '); Calculated = $calculated; Source = $false; Format = $false; Folder = $false; Hidden = $false; Key = $false; SortBy = '' }
                    if ($kind -eq 'column') { $table.Columns[$label] = $item }
                    else {
                        if ($model.Measures.ContainsKey($label)) { Add-Error "${rel}:$n" "a second measure is called [$label]; names must be unique in the model" }
                        $model.Measures[$label] = $item; $table.Measures[$label] = $item
                    }
                }
                elseif ($line -cmatch '^\t(measure|column) ') { Add-Error "${rel}:$n" "a $($Matches[1]) name with spaces or special characters needs single quotes" }
                elseif ($line -cmatch "^\thierarchy $name\s*$") { $table.Hierarchies[(Get-Name $Matches[1])] = $true }
                elseif ($line -match '^\tdataCategory:\s*Time\s*$') { $table.Time = $true }
            }
            elseif ($item -and $line -match '^\t\t(\w+)\s*(?:[:=]\s*(.*?))?\s*$') {
                switch ($Matches[1]) {
                    'formatString' { $item.Format = $true }
                    'formatStringDefinition' { $item.Format = $true }
                    'displayFolder' { $item.Folder = $true }
                    'sourceColumn' { $item.Source = $true }
                    'isHidden' { $item.Hidden = $Matches[2] -ne 'false' }
                    'isKey' { $item.Key = $Matches[2] -ne 'false' }
                    'sortByColumn' { $item.SortBy = Get-Name $Matches[2] }
                }
            }
            $notes = @()
        }
    }
    return $model
}
function Test-Model($model, [string]$folder) {
    $metrics = @{}
    foreach ($part in [regex]::Split((Read-Doc 'docs/METRICS.md'), '(?m)^## (?=M-\d)')) {
        if ($part -match '^(M-\d+)') { $id = $Matches[1]; $metrics[$id] = $part -match '(?im)^\W*Status\W*approved\b' }
    }
    $own = @($model.Tables.Values | Where-Object { -not $_.Auto } | Sort-Object { $_.Name })
    if ($model.AutoDate -or $own.Count -ne $model.Tables.Count) { Add-Warning $folder 'auto date/time is on; turn it off in Desktop under Options > Data Load' }
    foreach ($t in $own) {
        if ($model.Refs.Count -and $model.Refs -notcontains $t.Name) { Add-Warning $t.File "table '$($t.Name)' has no 'ref table' line in model.tmdl" }
        if ($t.Time -and -not @($t.Columns.Values | Where-Object { $_.Key }).Count) { Add-Warning $t.File "date table '$($t.Name)' has no column marked isKey" }
        foreach ($c in $t.Columns.Values | Sort-Object { $_.Name }) {
            if (-not $c.Source -and -not $c.Calculated) { Add-Error $c.File "column [$($c.Name)] has no sourceColumn" }
            if ($c.SortBy -and -not $t.Columns.ContainsKey($c.SortBy)) { Add-Error $c.File "column [$($c.Name)] sorts by [$($c.SortBy)], which doesn't exist" }
        }
    }
    foreach ($r in $model.Refs) { if (-not $model.Tables.ContainsKey($r)) { Add-Warning "$folder/definition/model.tmdl" "'ref table' names '$r', which doesn't exist" } }
    if ($own.Count -gt 1 -and -not @($own | Where-Object { $_.Time }).Count) { Add-Warning $folder 'no table is marked as the date table (dataCategory: Time)' }
    foreach ($link in $model.Relationships) {
        $automatic = $false
        foreach ($end in 'From', 'To') {
            if ($link[$end] -notmatch "^$name\.$name$") { Add-Error $link.File "the $($end.ToLower())Column can't be read; write Table.'Column Name'"; continue }
            $t = Get-Name $Matches[1]; $c = Get-Name $Matches[2]
            if (-not $model.Tables.ContainsKey($t) -or -not $model.Tables[$t].Columns.ContainsKey($c)) { Add-Error $link.File "the relationship uses '$t'[$c], which doesn't exist; the model won't load"; continue }
            if ($model.Tables[$t].Auto) { $automatic = $true }
            elseif ($end -eq 'From' -and -not $automatic) { $from = $model.Tables[$t].Columns[$c] }
        }
        if ($automatic) { continue }
        if ($from -and -not $from.Hidden) { Add-Warning $from.File "key column [$($from.Name)] is visible; hide it" }
        $from = $null
        if ($link.Both) { Add-Warning $link.File 'the relationship filters in both directions' }
        if ($link.Many) { Add-Warning $link.File 'the relationship is many-to-many' }
    }
    $used = @{}
    foreach ($m in $model.Measures.Values | Sort-Object { $_.Name }) {
        $ids = @([regex]::Matches($m.Notes, 'M-\d+') | ForEach-Object { $_.Value })
        foreach ($id in $ids) {
            $used[$id] = $true
            if (-not $metrics.ContainsKey($id)) { Add-Error $m.File "measure [$($m.Name)] names $id, which isn't in docs/METRICS.md" }
            elseif (-not $metrics[$id]) { Add-Warning $m.File "measure [$($m.Name)] is built on $id, which isn't approved" }
        }
        if ($m.Hidden) { continue }
        if (-not $m.Notes) { Add-Warning $m.File "measure [$($m.Name)] has no /// description" }
        elseif (-not $ids.Count) { Add-Warning $m.File "the description of measure [$($m.Name)] has no metric ID" }
        if (-not $m.Format) { Add-Warning $m.File "measure [$($m.Name)] has no format string" }
        if (-not $m.Folder) { Add-Warning $m.File "measure [$($m.Name)] has no display folder" }
    }
    if ($model.Measures.Count) {
        foreach ($id in $metrics.Keys | Sort-Object) { if ($metrics[$id] -and -not $used.ContainsKey($id)) { Add-Warning 'docs/METRICS.md' "$id is approved, but no measure names it" } }
    }
}

# --- Report
function Read-Json([string]$path) {
    try { return [IO.File]::ReadAllText($path) | ConvertFrom-Json } catch { Add-Error (Get-Rel $path) 'not valid JSON'; return $null }
}
function Get-Prop($node, [string]$path) {
    foreach ($p in $path.Split('.')) {
        if ($node -is [array]) { $node = $node[0] }
        if ($null -eq $node -or $node -isnot [Management.Automation.PSCustomObject] -or -not $node.PSObject.Properties[$p]) { return $null }
        $node = $node.PSObject.Properties[$p].Value
    }
    return , $node
}
# Collects every field a file uses: @{ Kind; Table; Field; Summed }
function Find-Fields($node, [hashtable]$alias, [bool]$summed) {
    if ($node -is [array]) { foreach ($x in $node) { Find-Fields $x $alias $summed }; return }
    if ($node -isnot [Management.Automation.PSCustomObject]) { return }
    $from = $node.PSObject.Properties['From']
    if ($from) {
        $alias = $alias.Clone()
        foreach ($x in @($from.Value)) { if ($x.PSObject.Properties['Name'] -and $x.PSObject.Properties['Entity']) { $alias[[string]$x.Name] = [string]$x.Entity } }
    }
    foreach ($p in $node.PSObject.Properties) {
        if ($p.Name -in 'Column', 'Measure') {
            $source = Get-Prop $p.Value 'Expression.SourceRef'; $field = Get-Prop $p.Value 'Property'
            if ($source -and $field) {
                $t = Get-Prop $source 'Entity'
                if (-not $t) { $t = $alias[[string](Get-Prop $source 'Source')] }
                if ($t) { @{ Kind = $p.Name; Table = [string]$t; Field = [string]$field; Summed = $summed; Extension = [bool](Get-Prop $source 'Schema') } }
                continue
            }
        }
        Find-Fields $p.Value $alias ($p.Name -eq 'Aggregation' -or ($summed -and $p.Name -eq 'Expression'))
    }
}
function Test-Fields($json, [string]$rel, $model) {
    $seen = @{}
    foreach ($f in @(Find-Fields $json @{} $false)) {
        $id = "$($f.Kind)|$($f.Table)|$($f.Field)|$($f.Summed)"
        if ($seen.ContainsKey($id)) { continue }
        $seen[$id] = $true
        $label = "'$($f.Table)'[$($f.Field)]"
        if ($f.Extension) { Add-Warning $rel "$label is a measure made in the report; put it in the model"; continue }
        if (-not $model) { continue }
        $t = $model.Tables[$f.Table]
        if (-not $t) { Add-Error $rel "uses table '$($f.Table)', which isn't in the model"; continue }
        $isColumn = $t.Columns.ContainsKey($f.Field); $isMeasure = $t.Measures.ContainsKey($f.Field)
        if (-not $isColumn -and -not $isMeasure) {
            $hint = ''
            if ($model.Measures.ContainsKey($f.Field)) { $hint = "; that measure is in '$($model.Measures[$f.Field].Table)'" }
            Add-Error $rel "uses $label, which isn't in the model$hint"
        }
        elseif ($f.Kind -eq 'Measure' -and -not $isMeasure) { Add-Error $rel "uses $label as a measure, but it is a column" }
        elseif ($f.Kind -eq 'Column' -and -not $isColumn) { Add-Error $rel "uses $label as a column, but it is a measure" }
        elseif ($f.Kind -eq 'Column' -and $f.Summed) { Add-Warning $rel "calculates a total from column $label; use a measure" }
        elseif ($f.Kind -eq 'Column' -and $t.Columns[$f.Field].Hidden) { Add-Warning $rel "shows or filters by hidden column $label" }
    }
}
function Test-Text($visual, [string]$path, [string]$what, [string]$rel) {
    $value = Get-Prop $visual $path
    if ($null -eq $value) { Add-Warning $rel "has no $what"; return }
    if ($value -is [string]) { Add-Error $rel "the $what is plain text; it must be an expression like the ones Desktop writes"; return }
    $literal = Get-Prop $value 'expr.Literal.Value'
    if ($null -eq $literal) { return }
    if ("$literal" -notmatch "^'[\s\S]*'$") { Add-Error $rel "the $what needs single quotes inside the double quotes"; return }
    if ("$literal".Trim("'").Trim() -eq '') { Add-Warning $rel "has no $what" }
    elseif ("$literal" -match '\d') { Add-Warning $rel "the $what contains a number; make sure it isn't a result" }
}
function Test-Report($folder, $model) {
    $definition = Join-Path $folder.FullName 'definition'
    if (Test-Path -LiteralPath (Join-Path $definition 'reportExtensions.json')) { Add-Warning "$($folder.Name)/definition/reportExtensions.json" 'the report has its own measures; put them in the model' }
    $path = Join-Path $definition 'report.json'
    if (Test-Path -LiteralPath $path) { $json = Read-Json $path; if ($json) { Test-Fields $json (Get-Rel $path) $model } }
    $pagesFolder = Join-Path $definition 'pages'
    if (-not (Test-Path -LiteralPath $pagesFolder)) { return }
    $order = $null
    $orderFile = Join-Path $pagesFolder 'pages.json'
    if (Test-Path -LiteralPath $orderFile) { $json = Read-Json $orderFile; if ($json) { $order = @(Get-Prop $json 'pageOrder' | ForEach-Object { $_ }) } }
    $approved = @{}
    foreach ($part in [regex]::Split((Read-Doc 'docs/PAGES.md'), '(?m)^## ')) {
        if ($part -match '^([^\r\n]+)') { $title = $Matches[1].Trim(); $approved[$title] = $part -match '(?im)^\W*Status\W*approved\b' }
    }
    $names = @()
    foreach ($dir in Get-ChildItem -LiteralPath $pagesFolder -Directory) {
        $page = "$(Get-Rel $dir.FullName)"
        if ($dir.Name -notmatch '^[A-Za-z0-9_-]+$') { Add-Error $page 'the folder name may use only letters, digits, _ and -; Desktop skips this page' }
        $file = Join-Path $dir.FullName 'page.json'
        if (-not (Test-Path -LiteralPath $file)) { Add-Error $page 'has no page.json'; continue }
        $json = Read-Json $file
        if (-not $json) { $names += $dir.Name; continue }
        $id = [string](Get-Prop $json 'name'); $names += $id
        if ($id -ne $dir.Name) { Add-Warning "$page/page.json" 'the name is not the same as the folder name' }
        if ($null -ne $order -and $order -notcontains $id) { Add-Error $page 'is not listed in pageOrder in pages.json' }
        $display = [string](Get-Prop $json 'displayName')
        if ($display -like 'Template*') { Add-Warning $page 'is the template page; delete it before release' }
        elseif ($approved.Count -and -not $approved[$display]) { Add-Warning $page 'is not an approved page in docs/PAGES.md' }
        Test-Fields $json "$page/page.json" $model
        Test-Visuals $dir.FullName ([double](Get-Prop $json 'width')) ([double](Get-Prop $json 'height')) $model
    }
    foreach ($id in $order) { if ($names -notcontains $id) { Add-Error (Get-Rel $orderFile) "lists page $id, which doesn't exist" } }
}
function Test-Visuals([string]$pageFolder, [double]$width, [double]$height, $model) {
    $folder = Join-Path $pageFolder 'visuals'
    if (-not (Test-Path -LiteralPath $folder)) { return }
    $ids = @{}; $boxes = @()
    foreach ($dir in Get-ChildItem -LiteralPath $folder -Directory) {
        $file = Join-Path $dir.FullName 'visual.json'
        $rel = Get-Rel $file
        if (-not (Test-Path -LiteralPath $file)) { Add-Error (Get-Rel $dir.FullName) 'has no visual.json'; continue }
        $json = Read-Json $file
        if (-not $json) { continue }
        $id = [string](Get-Prop $json 'name')
        if ($ids.ContainsKey($id)) { Add-Error $rel "has the same name as $($ids[$id])" } else { $ids[$id] = $rel }
        foreach ($p in 'visualContainerObjects', 'sortDefinition') { if ($json.PSObject.Properties[$p]) { Add-Error $rel "$p is in the wrong place, so it is ignored or rejected" } }
        $visual = Get-Prop $json 'visual'
        if (-not $visual) { continue }   # a group of visuals
        if ($visual.PSObject.Properties['sortDefinition']) { Add-Error $rel 'sortDefinition is in the wrong place; it goes inside query' }
        $type = [string](Get-Prop $visual 'visualType')
        if ($type -in 'multiRowCard', 'map', 'filledMap') { Add-Warning $rel "$type is an outdated visual type" }
        Test-Fields $json $rel $model
        if (Get-Prop $visual 'query.queryState') {
            Test-Text $visual 'visualContainerObjects.title.properties.text' 'title' $rel
            Test-Text $visual 'visualContainerObjects.general.properties.altText' 'alt text' $rel
        }
        $pos = Get-Prop $json 'position'
        if (-not $pos -or $json.PSObject.Properties['parentGroupName'] -or (Get-Prop $json 'isHidden')) { continue }   # inside a group, positions count from the group
        $box = @{ Rel = $rel; Name = $dir.Name; X = [double]$pos.x; Y = [double]$pos.y; R = [double]$pos.x + [double]$pos.width; B = [double]$pos.y + [double]$pos.height }
        if ($box.X -lt 0 -or $box.Y -lt 0 -or ($width -and $box.R -gt $width + 0.5) -or ($height -and $box.B -gt $height + 0.5)) { Add-Error $rel 'is partly outside the page' }
        if ($type -in 'shape', 'basicShape', 'image') { continue }   # often a background, on purpose
        foreach ($o in $boxes) {
            if ($box.X -lt $o.R - 0.5 -and $o.X -lt $box.R - 0.5 -and $box.Y -lt $o.B - 0.5 -and $o.Y -lt $box.B - 0.5) { Add-Warning $rel "overlaps visual $($o.Name)" }
        }
        $boxes += $box
    }
}

# --- Microsoft's report validator, only if it is installed. Offline, and without its messages, which can quote file contents.
function Test-WithValidator($reports) {
    if (-not (Get-Command powerbi-report-author -ErrorAction SilentlyContinue)) { return }
    $ErrorActionPreference = 'Continue'
    $version = "$(powerbi-report-author --version 2>$null | Select-Object -First 1)".Trim()
    if ($version -ne $testedValidator) { $script:lines += "Microsoft's report validator was skipped: this kit was tested with $testedValidator, not $version."; return }
    foreach ($r in $reports) {
        $data = $null
        try { $data = ((powerbi-report-author validate --no-schema $r.FullName 2>$null) -join "`n" | ConvertFrom-Json).data } catch { }
        if (-not $data -or -not $data.result) { Add-Warning $r.Name "Microsoft's report validator gave no result"; continue }
        $script:lines += "Microsoft's report validator checked $($r.Name): $($data.errorCount) errors, $($data.warningCount) warnings"
        if (-not $data.PSObject.Properties['diagnostics'] -or -not $data.diagnostics) { continue }
        foreach ($d in $data.diagnostics.PSObject.Properties) {
            foreach ($i in @($d.Value.items)) {
                $where = $r.Name
                if ($i.PSObject.Properties['file'] -and $i.file) { $where = ("$($i.file)" -replace '\\', '/').Replace(($root.TrimEnd('\', '/') -replace '\\', '/') + '/', '') }
                if ($d.Value.severity -eq 'error') { Add-Error $where "validator: $($d.Name)" } else { Add-Warning $where "validator: $($d.Name)" }
            }
        }
    }
}

$models = @{}
$folders = @(Get-ChildItem -LiteralPath $root -Directory | Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName 'definition') })
$modelFolders = @($folders | Where-Object { $_.Name -like '*.SemanticModel' }); $reports = @($folders | Where-Object { $_.Name -like '*.Report' })
if (-not $modelFolders.Count -and -not $reports.Count) { Write-Output 'There are no model or report files to check yet.'; exit 0 }
foreach ($m in $modelFolders) {
    $models[$m.Name] = Read-Model $m
    Test-Model $models[$m.Name] $m.Name
}
foreach ($r in $reports) {
    $link = Join-Path $r.FullName 'definition.pbir'; $target = $null
    if (Test-Path -LiteralPath $link) { $json = Read-Json $link; if ($json) { $target = Get-Prop $json 'datasetReference.byPath.path' } }
    $model = $null
    if ($target) { $model = $models[(Split-Path "$target" -Leaf)] }
    if (-not $model) { Add-Warning "$($r.Name)/definition.pbir" 'does not point to a model in this project, so its fields were not checked' }
    Test-Report $r $model
}
Test-WithValidator $reports
$script:lines
Write-Output "$script:errors errors, $script:warnings warnings. This checks files, not numbers or looks: open the project in Desktop too."
exit [int]($script:errors -gt 0)
