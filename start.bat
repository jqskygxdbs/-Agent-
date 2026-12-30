@echo off
chcp 65001 >nul
cd /d "%~dp0"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0start-hidden.ps1"
if errorlevel 1 (
  echo Startup failed. See the message above or logs in .runtime.
  pause
  exit /b 1
)
for /f "usebackq delims=" %%U in ("%~dp0.runtime\frontend.url") do start "" "%%U"
