# Runs every *.tests.ps1 file at the same time, in the PowerShell this was started with. Exit 0 = all passed.
$shell = (Get-Process -Id $PID).Path
$runs = foreach ($t in Get-ChildItem $PSScriptRoot -Filter *.tests.ps1) {
    $log = [IO.Path]::GetTempFileName()
    $process = Start-Process $shell "-NoProfile -ExecutionPolicy Bypass -File `"$($t.FullName)`"" -RedirectStandardOutput $log -RedirectStandardError "$log.err" -NoNewWindow -PassThru
    $null = $process.Handle   # without this, Windows PowerShell 5.1 loses the exit code
    [pscustomobject]@{ Name = $t.Name; Log = $log; Process = $process }
}
$bad = 0
foreach ($r in $runs) {
    $r.Process.WaitForExit()
    Write-Output "== $($r.Name)"
    $lines = @(Get-Content $r.Log, "$($r.Log).err")
    $lines
    # GitHub shows these on the run page, without opening the log.
    if ($env:GITHUB_ACTIONS) { $lines | Where-Object { $_ -like 'FAIL*' } | ForEach-Object { "::error::$($r.Name): $_" } }
    if ($r.Process.ExitCode -ne 0) { $bad++ }
    Remove-Item $r.Log, "$($r.Log).err"
}
if ($bad) { Write-Output "$bad test file(s) failed"; exit 1 }
Write-Output 'All test files passed'
exit 0
