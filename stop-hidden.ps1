$ErrorActionPreference = "Continue"
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$runtime = Join-Path $root ".runtime"
foreach ($entry in @(@("backend.pids", "python"), @("frontend.pids", "node"), @("backend.pid", "python"), @("frontend.pid", "node"))) {
  $pidFile = Join-Path $runtime $entry[0]
  if (-not (Test-Path -LiteralPath $pidFile)) { continue }
  foreach ($processId in (Get-Content -LiteralPath $pidFile)) {
    if (-not $processId) { continue }
    $process = Get-Process -Id ([int]$processId) -ErrorAction SilentlyContinue
    $expectedPath = if ($entry[1] -eq "python") {
      Join-Path $root ".venv\Scripts\python.exe"
    } else {
      (Get-Command node.exe -ErrorAction SilentlyContinue).Source
    }
    if ($process -and $process.ProcessName -eq $entry[1] -and $process.Path -eq $expectedPath) {
      Stop-Process -Id $process.Id -Force -ErrorAction SilentlyContinue
    }
  }
  Remove-Item -LiteralPath $pidFile -Force
}
Write-Output "SmartReport Studio stopped. SQLite data remains in backend\smartreport.db."
