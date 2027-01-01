@echo off
REM Career-ops Dashboard - Permanent Hidden Background Launcher
REM Creates a scheduled task that runs the dashboard hidden on login
REM Double-click this file, enter your password when prompted for admin access

set "ROOT_DIR=D:\careerops"
set "SCRIPTS_DIR=%ROOT_DIR%\scripts"
set "VBS_FILE=%SCRIPTS_DIR%\start-dashboard-hidden.vbs"
set "TASK_NAME=CareerOpsDashboard"

echo Career-ops Dashboard - Permanent Hidden Background Setup
echo ==========================================================
echo.

REM Create scripts directory if needed
if not exist "%SCRIPTS_DIR%" (
    mkdir "%SCRIPTS_DIR%"
    echo Created scripts directory.
)

REM Check for Node.js
where /p node >nul 2>&1
if errorlevel 1 (
    echo ERROR: Node.js is not installed or not in PATH.
    echo Please install Node.js from https://nodejs.org
    pause
    exit /b 1
)

REM Create the hidden VBScript for completely windowless execution using a here-string approach
echo Creating hidden launcher script...
(
    echo Set WshShell = CreateObject("WScript.Shell")
    echo WshShell.Run "cmd /c cd /d ""D:\careerops\web"" ^&^& node ui-server.mjs --port 3001 --no-open", 0, False
) > "%VBS_FILE%"

echo Hidden VBScript created.
echo.

REM Register the scheduled task with auto-start on login
echo Registering Windows Scheduled Task (requires administrator privileges)...
echo.

powershell -NoProfile -ExecutionPolicy Bypass -Command ^
  "$action = New-ScheduledTaskAction -Execute 'wscript.exe' -Argument '//nologo \"%VBS_FILE%\"'; ^
   $trigger = New-ScheduledTaskTrigger -AtLogOn; ^
   $settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable -Hidden -RestartCount 3 -RestartInterval (New-TimeSpan -Minutes 1); ^
   $principal = New-ScheduledTaskPrincipal -UserId $env:USERNAME -LogonType Interactive -RunLevel Limited; ^
   $taskName = '%TASK_NAME%'; ^
   Unregister-ScheduledTask -TaskName $taskName -Confirm:$false -ErrorAction SilentlyContinue; ^
   Register-ScheduledTask -TaskName $taskName -Action $action -Trigger $trigger -Settings $settings -Principal $principal -Description 'Career-ops dashboard hidden background service' | Out-Null; ^
   Write-Host 'Task registered successfully.'"

if %ERRORLEVEL% NEQ 0 (
    echo.
    echo ERROR: Failed to register scheduled task.
    echo Please run this script as Administrator (right-click > "Run as administrator").
    pause
    exit /b 1
)

REM Start the dashboard now
echo Starting dashboard...
schtasks /Run /TN "%TASK_NAME%" >nul 2>&1
timeout /t 3 /nobreak >nul

echo.
echo ==========================================================
echo SUCCESS! The dashboard is now running in hidden background.
echo ==========================================================
echo.
echo What this does:
echo   - Dashboard runs on http://localhost:3001/
echo   - No windows will appear on your desktop
echo   - Auto-starts every time you log in
echo   - Restarts automatically if it crashes (up to 3 times)
echo.
echo To manage the task:
echo   - Stop:  schtasks /End /TN "%TASK_NAME%"
echo   - Delete: schtasks /Delete /TN "%TASK_NAME%" /F
echo   - Status: schtasks /Query /TN "%TASK_NAME%"
echo.
echo To access the dashboard: Open http://localhost:3001/ in your browser
echo.
pause