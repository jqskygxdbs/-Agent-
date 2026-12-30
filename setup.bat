@echo off
chcp 65001 >nul
title SmartReport Studio Setup
cd /d "%~dp0"

where python >nul 2>nul
if errorlevel 1 (
  echo Python 3.11 or newer was not found on PATH.
  pause
  exit /b 1
)
python -c "import sys; sys.exit(0 if sys.version_info >= (3, 11) else 1)"
if errorlevel 1 (
  echo Python 3.11 or newer is required.
  pause
  exit /b 1
)
where npm >nul 2>nul
if errorlevel 1 (
  echo Node.js 20 or newer was not found on PATH.
  pause
  exit /b 1
)

if not exist ".venv\Scripts\python.exe" (
  echo Creating an isolated Python environment...
  python -m venv .venv
  if errorlevel 1 goto :failed
)

echo Installing backend dependencies into .venv...
call ".venv\Scripts\python.exe" -m pip install -r backend\requirements-simple.txt
if errorlevel 1 goto :failed

echo Installing frontend dependencies...
call npm install --prefix frontend
if errorlevel 1 goto :failed

echo Setup completed. Run start.bat to launch the project.
pause
exit /b 0

:failed
echo Setup failed. Review the error above and retry.
pause
exit /b 1
