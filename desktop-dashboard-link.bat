@echo off
REM Career Ops Dashboard Permanent Link
REM This file opens the dashboard in your default browser
REM The dashboard is always running in the background as a Windows service
REM No need to start/stop it manually

set "DASHBOARD_URL=http://127.0.0.1:3001"

echo ========================================
echo Career Ops Dashboard Launcher
echo ========================================
echo.
echo The dashboard is always running in the background.
echo Opening: %DASHBOARD_URL%
echo.

REM Open in default browser
start "" "%DASHBOARD_URL%"

echo Dashboard opened successfully!
echo.
echo You can also bookmark: %DASHBOARD_URL%
echo.