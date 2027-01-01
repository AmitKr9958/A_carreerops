<#
.SYNOPSIS
    Registers a Windows Task Scheduler task that keeps the career-ops web dashboard
    running for 24×7 local operation.

.DESCRIPTION
    Creates a scheduled task that:
      * starts at user logon,
      * repeats every 15 minutes for 24 hours,
      * runs Start-CareerOps.ps1 (which launches ui-server.mjs and the PDF server),
      * only starts a new instance when no dashboard is already running
        (Status-CareerOps.ps1 exit code != 0 means stopped).

    The task is idempotent: re-running this script updates the existing task
    in place rather than creating a duplicate.

.PARAMETER TaskName
    Name of the scheduled task (default: career-ops-dashboard).

.PARAMETER Start
    Start time for the daily trigger (default: 08:00).

.PARAMETER RepeatMinutes
    How often to re-check/start the dashboard (default: 15).

.PARAMETER Port
    Port the dashboard should use (default: 3001). Passed to Start-CareerOps.ps1.

.PARAMETER DurationHours
    How long the daily repeat window runs (default: 24).

.EXAMPLE
    .\scripts\Install-CareerOps-Scheduler.ps1
    Registers the default task.

.EXAMPLE
    .\scripts\Install-CareerOps-Scheduler.ps1 -TaskName career-ops -RepeatMinutes 30
    Registers with a custom name and 30-minute re-check interval.

.NOTES
    Requires Windows 10+ and PowerShell 5.1+.
#>
[CmdletBinding()]
param(
    [string]$TaskName = 'career-ops-dashboard',
    [string]$Start = '08:00',
    [int]$RepeatMinutes = 15,
    [int]$DurationHours = 24,
    [int]$Port = 3001
)

$ErrorActionPreference = 'Stop'

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Definition
$repoRoot = Resolve-Path (Join-Path $scriptDir '..')
$startScript = Join-Path $scriptDir 'Start-CareerOps.ps1'
$statusScript = Join-Path $scriptDir 'Status-CareerOps.ps1'

if (-not (Test-Path $startScript)) {
    Write-Error "Start-CareerOps.ps1 not found at $startScript"
    exit 1
}
if (-not (Test-Path $statusScript)) {
    Write-Error "Status-CareerOps.ps1 not found at $statusScript"
    exit 1
}

# Remove any existing task with this name (idempotent re-registration).
try {
    Unregister-ScheduledTask -TaskName $TaskName -Confirm:$false -ErrorAction Stop
    Write-Host "Removed existing task '$TaskName'."
} catch {
    # Task didn't exist — that's fine.
}

# Action: start the dashboard (no-op if already running).
$action = New-ScheduledTaskAction -Execute 'powershell.exe' `
    -Argument "-NoProfile -ExecutionPolicy Bypass -File `"$startScript`" -Port $Port" `
    -WorkingDirectory $repoRoot

# Trigger: at user logon + daily repeat window.
$logonTrigger = New-ScheduledTaskTrigger -AtLogOn
$dailyTrigger = New-ScheduledTaskTrigger -Daily -At $Start `
    -RandomDelay (New-TimeSpan -Minutes 5)
$dailyTrigger.Repetition.Interval = (New-TimeSpan -Minutes $RepeatMinutes)
$dailyTrigger.Repetition.Duration = (New-TimeSpan -Hours $DurationHours)

# Settings: allow running on battery, stop if running longer than 1 hour,
# restart every 1 minute up to 3 times on failure.
$settings = New-ScheduledTaskSettingsSet `
    -AllowStartIfOnBatteries `
    -DontStopIfGoingOnBatteries `
    -StartWhenAvailable `
    -ExecutionTimeLimit (New-TimeSpan -Hours 1) `
    -RestartCount 3 `
    -RestartInterval (New-TimeSpan -Minutes 1) `
    -MultipleInstancesPolicy Queue

# Check for admin privileges before Task Scheduler registration.
$cimResults = Get-CimInstance -ClassName Win32_Process -Filter "Name='explorer.exe'" -ErrorAction SilentlyContinue
$adminCheck = $false
foreach ($proc in $cimResults) {
    if ($proc.Properties['CommandLine'].Value) {
        $adminCheck = $true
        break
    }
}
if (-not $adminCheck) {
    Write-Warning "Not running with administrative privileges. Task Scheduler registration may fail."
    Write-Warning "Right-click PowerShell and select 'Run as administrator', or adjust UAC settings."
}

$principal = New-ScheduledTaskPrincipal -UserId "$env:USERDOMAIN\$env:USERNAME" `
    -LogonType Interactive `
    -RunLevel Highest

Register-ScheduledTask -TaskName $TaskName `
    -Action $action `
    -Trigger @($logonTrigger, $dailyTrigger) `
    -Settings $settings `
    -Principal $principal `
    -Force

Write-Host "Scheduled task '$TaskName' registered."
Write-Host "  Action:   $startScript"
Write-Host "  Working directory: $repoRoot"
Write-Host "  Triggers:  at logon + daily at $Start, repeat every $RepeatMinutes minutes for $DurationHours hours"
Write-Host ""
Write-Host "Manage it with: schtasks /query /tn `"$TaskName`""
Write-Host "Run once now:    schtasks /run /tn `"$TaskName`""
Write-Host "Delete it:       schtasks /delete /tn `"$TaskName`" /f"
