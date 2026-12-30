$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$runtime = Join-Path $root ".runtime"
$backend = Join-Path $root "backend"
$frontend = Join-Path $root "frontend"
$python = Join-Path $root ".venv\Scripts\python.exe"
$node = (Get-Command node.exe -ErrorAction Stop).Source

if (-not (Test-Path -LiteralPath $python)) {
  throw "Project Python environment not found. Run setup.bat first."
}
New-Item -ItemType Directory -Path $runtime -Force | Out-Null
& (Join-Path $root "stop-hidden.ps1") | Out-Null
$databaseFile = (Join-Path $backend "smartreport.db").Replace("\", "/")
$env:DATABASE_URL = "sqlite+aiosqlite:///$databaseFile"
$env:DEBUG = "false"
$apiPort = 8000
while ($apiPort -lt 8020) {
  $listener = $null
  try {
    $listener = [System.Net.Sockets.TcpListener]::new([System.Net.IPAddress]::Loopback, $apiPort)
    $listener.Start()
    break
  } catch {
    $apiPort += 1
  } finally {
    if ($listener) { $listener.Stop() }
  }
}
if ($apiPort -ge 8020) { throw "No available local backend port between 8000 and 8019." }
$env:SMARTREPORT_BACKEND_URL = "http://127.0.0.1:$apiPort"
$runId = Get-Date -Format "yyyyMMdd-HHmmss"
$apiLog = Join-Path $runtime "backend-$runId.log"
$apiError = Join-Path $runtime "backend-error-$runId.log"
$webLog = Join-Path $runtime "frontend-$runId.log"
$webError = Join-Path $runtime "frontend-error-$runId.log"

$apiProcess = Start-Process -FilePath $python `
  -ArgumentList @("-m", "uvicorn", "app.main:app", "--host", "127.0.0.1", "--port", "$apiPort") `
  -WorkingDirectory $backend -WindowStyle Hidden -PassThru `
  -RedirectStandardOutput $apiLog -RedirectStandardError $apiError
$webProcess = Start-Process -FilePath $node `
  -ArgumentList @("node_modules/vite/bin/vite.js", "--host", "127.0.0.1") `
  -WorkingDirectory $frontend -WindowStyle Hidden -PassThru `
  -RedirectStandardOutput $webLog -RedirectStandardError $webError
Add-Content -LiteralPath (Join-Path $runtime "backend.pids") -Value $apiProcess.Id -Encoding ascii
Add-Content -LiteralPath (Join-Path $runtime "frontend.pids") -Value $webProcess.Id -Encoding ascii

$apiReady = $false
for ($attempt = 0; $attempt -lt 45; $attempt++) {
  if ($apiProcess.HasExited) { throw "Backend exited during startup. Check $apiError." }
  try {
    $health = Invoke-RestMethod -Uri "http://127.0.0.1:$apiPort/api/health" -TimeoutSec 2
    if ($health.status -eq "ok") { $apiReady = $true; break }
  } catch { Start-Sleep -Seconds 1 }
}
if (-not $apiReady) { throw "Backend did not become ready. Check $apiError." }

$webReady = $false
$webUrl = $null
for ($attempt = 0; $attempt -lt 20; $attempt++) {
  if ($webProcess.HasExited) { throw "Frontend exited during startup. Check $webError." }
  $webOutput = Get-Content -LiteralPath $webLog -Raw -ErrorAction SilentlyContinue
  $urlMatch = [regex]::Match($webOutput, 'https?://127\.0\.0\.1:\d+/?')
  if ($urlMatch.Success) { $webUrl = $urlMatch.Value.TrimEnd([char]'/'); $webReady = $true; break }
  Start-Sleep -Milliseconds 500
}
if (-not $webReady) { throw "Frontend did not become ready. Check $webError and $webLog." }
$proxyReady = $false
for ($attempt = 0; $attempt -lt 10; $attempt++) {
  try {
    $proxyHealth = Invoke-RestMethod -Uri "$webUrl/api/health" -TimeoutSec 2
    if ($proxyHealth.status -eq "ok") { $proxyReady = $true; break }
  } catch { Start-Sleep -Milliseconds 500 }
}
if (-not $proxyReady) { throw "Frontend is up but cannot reach the backend. Check $webError and $apiError." }
Set-Content -LiteralPath (Join-Path $runtime "frontend.url") -Value $webUrl -Encoding ascii
Set-Content -LiteralPath (Join-Path $runtime "backend.url") -Value "http://127.0.0.1:$apiPort" -Encoding ascii
Write-Output "SmartReport Studio is running at $webUrl"
Write-Output "Backend API: http://127.0.0.1:$apiPort/docs"
Write-Output "Logs: $apiLog, $apiError, $webLog, $webError"
