. (Join-Path $PSScriptRoot 'common.ps1')
$p = New-Project
$guard = Join-Path $p '.claude/hooks/scope-guard.ps1'
foreach ($c in @(
    @('pbi-validator', 'validation/queries/M-001.sql', 0),
    @('pbi-validator', 'validation/TEST_LOG.md', 0),
    @('pbi-validator', 'validation/results/M-001_sql.csv', 2),
    @('pbi-validator', 'validation/allowed-literals.txt', 2),
    @('pbi-model-builder', 'A.SemanticModel/definition/model.tmdl', 0),
    @('pbi-model-builder', 'A.SemanticModel/../docs/METRICS.md', 2),
    @('pbi-report-builder', 'docs/handoffs/T-015.md', 0),
    @('pbi-report-builder', 'docs/PAGES.md', 0),
    @('pbi-validator', 'validation/MODEL_REVIEW.md', 0),
    @('pbi-report-builder', 'docs/PAGES.md.txt', 2),
    @('pbi-model-builder', 'docs/PAGES.md', 2),
    @('', 'docs/STATUS.md', 0)
)) {
    $json = @{ agent_type = $c[0]; tool_input = @{ file_path = (Join-Path $p $c[1]) } } | ConvertTo-Json -Compress
    Invoke-Script $guard @() $json
    Check "scope: '$($c[0])' $($c[1]) -> $($c[2])" ($code -eq $c[2]) $output
}
$start = Join-Path $p '.claude/hooks/session-start.ps1'
Invoke-Script $start @() '{"source":"startup"}'
Check 'session start prints the status' (($output -join ' ') -match 'T-001') $output
Check 'no warning while the commit hook is on' (-not (($output -join ' ') -match 'scan is off')) $output
git -C $p config --unset core.hooksPath
Invoke-Script $start @() '{"source":"startup"}'
Check 'warns when the commit hook is off' (($output -join ' ') -match 'scan is off') $output
# Stop hook: docs changed, STATUS.md did not
$stop = Join-Path $p '.claude/hooks/stop-check.ps1'
git -C $p add -A
git -C $p commit -q -m start
Invoke-Script $start @() '{"source":"startup"}'   # notes the commit that this session starts from
Write-File $p 'docs/handoffs/T-008.md' 'x'
Invoke-Script $stop @() '{}'
Check 'main session is asked to update STATUS.md' (($output -join ' ') -match '"block"') $output
Invoke-Script $stop @() '{"agent_type":"pbi-validator"}'
Check 'a session run as a role is not' (-not (($output -join ' ') -match 'block')) $output
Complete-Tests $p
