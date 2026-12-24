# Checks that this computer and project are set up correctly. Changes nothing in the project and prints no file contents.
#   powershell.exe -NoProfile -ExecutionPolicy Bypass -File tools\doctor.ps1
# OK = fine, NOTE = worth knowing, FIX = something won't work or isn't protected. Exit 0 = nothing to fix, 1 = something to fix.
# Works in Windows PowerShell 5.1 and PowerShell 7. Keep this file plain ASCII: 5.1 misreads anything else.
$root = Split-Path $PSScriptRoot -Parent
$windows = $env:OS -eq 'Windows_NT'
$script:fixes = 0
function Show([string]$level, [string]$text, [string]$todo) {
    if ($level -eq 'FIX') { $script:fixes++ }
    Write-Output ('{0,-5} {1}' -f $level, $text)
    if ($todo) { Write-Output "      -> $todo" }
}
function Complete-Doctor {
    Write-Output ''
    if ($script:fixes) { Write-Output "$script:fixes to fix. Run this again afterwards."; exit 1 }
    Write-Output 'Nothing to fix. This checks the setup, not the dashboard.'
    exit 0
}
function Test-Section([string]$name, [scriptblock]$check) {
    try { & $check } catch { Show 'FIX' "The $name check itself failed ($($_.Exception.GetType().Name))" 'Treat this as not checked.' }
}
Set-Location -LiteralPath $root

# --- PowerShell
if ("$($ExecutionContext.SessionState.LanguageMode)" -ne 'FullLanguage') {
    Show 'FIX' 'Company policy limits what PowerShell scripts can do' 'The leak scan and hooks need full language mode. Ask IT to allow the scripts in this project. Other checks were skipped.'
    Complete-Doctor
}
Test-Section 'PowerShell' {
    $policy = @()
    if ($windows) { $policy = @(Get-ExecutionPolicy -List | Where-Object { "$($_.Scope)" -like '*Policy' -and "$($_.ExecutionPolicy)" -in @('Restricted', 'AllSigned', 'RemoteSigned') }) }
    if ($policy.Count) { Show 'NOTE' "Company policy sets the script rule to $($policy[0].ExecutionPolicy), which overrides Bypass" 'If hooks or commits fail, ask IT to allow the scripts in this project.' }
    else { Show 'OK' "PowerShell $($PSVersionTable.PSVersion) runs scripts" }
}

# --- Folder
Test-Section 'folder' {
    $here = $root.TrimEnd('\', '/') + '/' -replace '\\', '/'
    $synced = $here -match '/OneDrive[^/]*/'
    foreach ($v in @($env:OneDrive, $env:OneDriveCommercial, $env:OneDriveConsumer)) {
        if ($v -and $here.StartsWith(($v.TrimEnd('\', '/') + '/' -replace '\\', '/'), [StringComparison]::OrdinalIgnoreCase)) { $synced = $true }
    }
    if ($synced) { Show 'FIX' 'The project is in a OneDrive folder' 'Move it to a folder that is not synced, such as C:\pbi\my-dashboard.' }
    else { Show 'OK' 'The project is not in a OneDrive folder' }
    if ($windows -and $root.Length -gt 100) { Show 'NOTE' "The folder path is $($root.Length) characters long" 'Power BI adds long file names, and Windows can fail past 260. A shorter folder is safer.' }
}

# --- Git
$git = [bool](Get-Command git -ErrorAction SilentlyContinue)
$inRepo = $false
if (-not $git) { Show 'FIX' 'Git was not found' 'Install Git for Windows, then open a new PowerShell window. Without it nothing scans for PHI.' }
else {
    Test-Section 'Git' {
        $prefix = git rev-parse --show-prefix 2>$null
        if ($LASTEXITCODE -ne 0) { Show 'FIX' 'The project is not a Git repo' 'Run: git init' }
        elseif ($prefix) { Show 'FIX' 'The project is a subfolder of another Git repo, so the commit hook will not be found' 'Move the project to its own folder, then run: git init' }
        else { $script:inRepo = $true; Show 'OK' 'The project is a Git repo' }
        if (-not (git config user.name) -or -not (git config user.email)) { Show 'FIX' 'Git has no name or email set, so commits will fail' 'Run: git config --global user.name "..." and git config --global user.email "..."' }
    }
}
if ($script:inRepo) {
    Test-Section 'commit hook' {
        $hooks = git config core.hooksPath
        if ($hooks -eq '.githooks') { Show 'OK' 'The commit hook is turned on' }
        elseif ($hooks) { Show 'FIX' 'Git uses a different hooks folder, so the leak scan does not run on commit' 'Your company may have set it. Ask before running: git config core.hooksPath .githooks' }
        else { Show 'FIX' 'The commit hook is off, so the leak scan does not run on commit' 'Run: git config core.hooksPath .githooks' }
    }
}

# --- Leak scan: try the project's own hook on an invented value, in a temporary repo
function Test-LeakScan {
    $hook = Join-Path (Join-Path $root '.githooks') 'pre-commit'
    $scan = Join-Path $PSScriptRoot 'leak-scan.ps1'
    foreach ($f in @($hook, $scan)) {
        if (-not (Test-Path -LiteralPath $f)) { Show 'FIX' "$(Split-Path $f -Leaf) is missing" 'Copy it again from the kit.'; return }
    }
    if ([IO.File]::ReadAllText($hook).Contains("`r")) { Show 'FIX' 'The commit hook has Windows line endings, which can stop it running' 'Copy .githooks and .gitattributes again from the kit.' }
    $temp = Join-Path ([IO.Path]::GetTempPath()) ('pbi-doctor-' + [guid]::NewGuid().ToString('N').Substring(0, 8))
    try {
        $null = New-Item -ItemType Directory -Path (Join-Path $temp 'tools'), (Join-Path $temp '.githooks')
        Copy-Item -LiteralPath $hook -Destination (Join-Path $temp '.githooks')
        Copy-Item -LiteralPath $scan -Destination (Join-Path $temp 'tools')
        $options = @('-C', $temp, '-c', 'user.name=doctor', '-c', 'user.email=doctor@localhost', '-c', 'commit.gpgsign=false', '-c', 'core.hooksPath=.githooks')
        $null = git @options init -q 2>&1
        [IO.File]::WriteAllText((Join-Path $temp 'clean.md'), 'nothing here')
        $null = git @options add clean.md 2>&1
        $null = git @options commit -q -m clean 2>&1
        if ($LASTEXITCODE -ne 0) { Show 'FIX' 'The commit hook stops even a clean commit' 'The leak scan probably cannot start. Run tools\leak-scan.ps1 to see why; company policy may block scripts.'; return }
        [IO.File]::WriteAllText((Join-Path $temp 'planted.md'), 'SSN ' + '123-45' + '-6789')
        $null = git @options add planted.md 2>&1
        $said = @(git @options commit -q -m planted 2>&1 | ForEach-Object { "$_" }) -join ' '
        if ($LASTEXITCODE -ne 0 -and $said -match 'SSN-like') { Show 'OK' 'The leak scan caught an invented value and stopped the commit' }
        else { Show 'FIX' 'The leak scan did not catch an invented value' 'Copy tools and .githooks again from the kit. On a Mac, also run: chmod +x .githooks/pre-commit' }
    } finally {
        if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force -ErrorAction SilentlyContinue }
    }
}
if ($git) { Test-Section 'leak scan' { Test-LeakScan } }

# --- Claude Code
$decisions = ''
$decisionsFile = Join-Path (Join-Path $root 'docs') 'DECISIONS.md'
if (Test-Path -LiteralPath $decisionsFile) { $decisions = [IO.File]::ReadAllText($decisionsFile) }
function Test-Blocked([string]$feature) { return $decisions -match "(?im)^\W*${feature}:\W*blocked\b" }
Test-Section 'Claude Code' {
    if (Get-Command claude -ErrorAction SilentlyContinue) {
        $version = "$(claude --version 2>$null | Select-Object -First 1)"
        if ($version -match '\d+(\.\d+)+') { Show 'OK' "Claude Code $($Matches[0]) is installed" }
        else { Show 'NOTE' 'Claude Code is installed, but did not give a version' }
    } else { Show 'NOTE' 'Claude Code was not found' 'Fine if you use the Claude app: the agents and Claude hooks do not run there, but the commit hook does.' }
}
Test-Section 'Claude hooks' {
    $file = Join-Path (Join-Path $root '.claude') 'settings.json'
    if (-not (Test-Path -LiteralPath $file)) { Show 'FIX' '.claude/settings.json is missing' 'Copy the .claude folder again from the kit. It is hidden by default.'; return }
    try { $settings = [IO.File]::ReadAllText($file) | ConvertFrom-Json } catch { Show 'FIX' '.claude/settings.json is not valid JSON, so its rules and hooks may be ignored' 'Correct it, or copy it again from the kit.'; return }
    if (Test-Blocked 'Claude hooks') { Show 'NOTE' 'Your records say Claude hooks are blocked, so they were not checked' 'After each role, run tools\check-role.ps1 with the name of the role. See "Without hooks" in docs/guide/blocked-features.md.'; return }
    $bad = $false
    foreach ($hookName in 'SessionStart', 'PreToolUse', 'Stop') {
        $commands = @($settings.hooks.$hookName | ForEach-Object { $_.hooks } | Where-Object { $_ })
        if (-not $commands.Count) { $bad = $true; Show 'FIX' "The $hookName hook is missing from .claude/settings.json" 'Copy it again from the kit.'; continue }
        foreach ($c in $commands) {
            if (-not (Get-Command $c.command -ErrorAction SilentlyContinue)) { $bad = $true; Show 'FIX' "The $hookName hook uses $($c.command), which is not on this computer" 'On a Mac, change powershell.exe to pwsh in .claude/settings.json.' }
            foreach ($a in @($c.args | Where-Object { $_ -like '*.ps1' })) {
                if (-not (Test-Path -LiteralPath $a.Replace('${CLAUDE_PROJECT_DIR}', $root))) { $bad = $true; Show 'FIX' "The $hookName hook script is missing" 'Copy .claude/hooks again from the kit.' }
            }
        }
    }
    if ($bad) { return }
    $guard = Join-Path (Join-Path (Join-Path $root '.claude') 'hooks') 'scope-guard.ps1'
    $request = @{ agent_type = 'pbi-validator'; tool_input = @{ file_path = (Join-Path $root 'CLAUDE.md') } } | ConvertTo-Json -Compress
    $shell = (Get-Process -Id $PID).Path
    $null = $request | & $shell -NoProfile -ExecutionPolicy Bypass -File $guard 2>&1
    if ($LASTEXITCODE -eq 2) { Show 'OK' 'The Claude hooks are in place, and the scope guard blocks an agent outside its folder' }
    else { Show 'FIX' 'The scope guard did not block an agent outside its folder' 'Copy .claude/hooks again from the kit.' }
}

if (Test-Blocked 'Subagents') { Show 'NOTE' 'Your records say subagents are blocked' 'Run each role in its own session. See "Without subagents" in docs/guide/blocked-features.md.' }
Test-Section 'report validator' {
    # Optional, so a missing one is not worth a line. lint.ps1 holds the tested version.
    if (-not (Get-Command powerbi-report-author -ErrorAction SilentlyContinue)) { return }
    $tested = [regex]::Match([IO.File]::ReadAllText((Join-Path $PSScriptRoot 'lint.ps1')), "testedValidator = '([^']+)'").Groups[1].Value
    $version = "$(powerbi-report-author --version 2>$null | Select-Object -First 1)".Trim()
    if ($version -eq $tested) { Show 'OK' "Microsoft's report validator $version is installed, and lint.ps1 uses it" }
    else { Show 'NOTE' "Microsoft's report validator is version '$version', but this kit was tested with $tested, so lint.ps1 skips it" }
}

# --- Project files
Test-Section 'CLAUDE.md' {
    $file = Join-Path $root 'CLAUDE.md'
    if (-not (Test-Path -LiteralPath $file)) { Show 'FIX' 'CLAUDE.md is missing' 'Copy it again from the kit.'; return }
    $text = [IO.File]::ReadAllText($file)
    if ($text -match '(?im)^\W*Minimum cell size[^:\r\n]*:\s*\d+') { Show 'OK' 'The minimum cell size is set' }
    else { Show 'FIX' 'The minimum cell size is not set in CLAUDE.md, so small groups cannot be checked' 'Use the number from your compliance team. Do not guess one.' }
    if ($text.Contains('[Dashboard name]')) { Show 'NOTE' 'CLAUDE.md still has the placeholder dashboard name' }
}
Test-Section 'Power BI project' {
    $folders = @(Get-ChildItem -LiteralPath $root -Directory)
    $model = @($folders | Where-Object { $_.Name -like '*.SemanticModel' })
    $report = @($folders | Where-Object { $_.Name -like '*.Report' })
    if (-not $model.Count -or -not $report.Count -or -not @(Get-ChildItem -LiteralPath $root -File -Filter *.pbip).Count) {
        Show 'NOTE' 'There is no complete Power BI project here yet' 'In Power BI Desktop, save a blank report in this folder as a Power BI project (.pbip). This is task T-002.'
        return
    }
    $old = @(($model + $report) | Where-Object { -not (Test-Path -LiteralPath (Join-Path $_.FullName 'definition')) })
    if ($old.Count) { Show 'FIX' 'The Power BI project uses an older file format that the agents cannot edit safely' 'In Desktop, turn on the TMDL and PBIR formats if they are listed under Options > Preview features, then save again.' }
    else { Show 'OK' 'The Power BI project is in the text formats the agents use' }
}
Complete-Doctor
