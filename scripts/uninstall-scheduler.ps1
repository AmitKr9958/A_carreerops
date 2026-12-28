<#
.SYNOPSIS
    Cleanly unregisters the Windows Task Scheduler task created by Install-CareerOps-Scheduler.ps1.

.DESCRIPTION
    Removes the career-ops dashboard scheduled task. The task is identified by its name
    (default: career-ops-dashboard). Provides cleanup confirmation.

.EXAMPLE
    .\scripts\uninstall-scheduler.ps1
    Unregisters the default task 'career-ops-dashboard'.

.EXAMPLE
    .\scripts\uninstall-scheduler.ps1 -TaskName career-ops
    Unregisters a task with a custom name.

.NOTES
    Uses schtasks /delete /f for clean removal. Safe to run when no task exists
    (will report gracefully).
#>
[CmdletBinding()]
param(
    [string]$TaskName = 'career-ops-dashboard'
)

$ErrorActionPreference = 'Stop'

Write-Host "career-ops: uninstalling scheduled task '$TaskName'...`n"

try {
    Unregister-ScheduledTask -TaskName $TaskName -Confirm:$false -ErrorAction Stop
    Write-Host "  Task '$TaskName' unregistered successfully."
    Write-Host "career-ops: scheduled task removal complete."
    exit 0
}
catch {
    Write-Warning "Could not unregister task '$TaskName': $_"
    Write-Host "  The task may already be deleted, or you may not have sufficient privileges."
    # Try using schtasks CLI as fallback
    try {
        schtasks /delete /tn $TaskName /f | Out-Null
        Write-Host "  Task '$TaskName' deleted via schtasks CLI fallback."
        exit 0
    } catch {
        Write-Warning "Fallback schtasks delete also failed: $_"
        exit 1
    }
}