# Keeps each subagent inside its own folder. The main session isn't limited.
$root = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
try { $in = [Console]::In.ReadToEnd() | ConvertFrom-Json } catch {
    [Console]::Error.WriteLine('Blocked: could not read the hook input.'); exit 2
}
$allowed = @{
    'pbi-researcher'     = '^docs/(REQUIREMENTS|METRICS|SOURCES)\.md$'
    'pbi-model-builder'  = '^[^/]+\.SemanticModel/'
    'pbi-report-builder' = '^([^/]+\.Report/|docs/PAGES\.md$)'
    'pbi-validator'      = '^validation/(queries/|(TEST_LOG|MODEL_REVIEW)\.md$)'
}
$agent = [string]$in.agent_type
if (-not $allowed.ContainsKey($agent)) { exit 0 }
$path = [string]$in.tool_input.file_path
if (-not $path) { [Console]::Error.WriteLine('Blocked: no file path in the request.'); exit 2 }
if (-not [IO.Path]::IsPathRooted($path)) { $path = Join-Path $root $path }
$full = [IO.Path]::GetFullPath($path) -replace '\\', '/'
$base = ([IO.Path]::GetFullPath($root) -replace '\\', '/').TrimEnd('/') + '/'
if ($full.StartsWith($base, [StringComparison]::OrdinalIgnoreCase)) {
    $rel = $full.Substring($base.Length)
    if ($rel -match $allowed[$agent] -or $rel -match '^docs/handoffs/T-[^/]+\.md$') { exit 0 }
}
[Console]::Error.WriteLine("Blocked: $agent can't write there. Put the request in your handoff for the main session.")
exit 2
