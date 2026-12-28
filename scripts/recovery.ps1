<#
.SYNOPSIS
    Automated recovery: restart crashed dashboard, reset scheduler task, re-verify port availability.

.DESCRIPTION
    Performs recovery actions for the career-ops 24x7 platform:
    1. Attempts to restart the dashboard if it has crashed (launches Start-CareerOps.ps1)
    2. Resets the Windows Task Scheduler task if it needs updating
    3. Re-verifies port availability (ensures dashboard is on the expected port)
    4. Reports the recovery status

.EXAMPLE
    .\scripts\recovery.ps1
    Performs full recovery sequence.

.EXAMPLE
    .\scripts\recovery.ps1 -Port 3001
    Performs recovery checking port 3001.

.NOTES
    Intended for use by the scheduler task or manual invocation when
    the dashboard becomes unresponsive.
#>
[CmdletBinding()]
param(
    [int]$Port = 3001,
    [string]$Host = '127.0.0.1'
)

$ErrorActionPreference = 'Stop'

$url = "http://${Host}:${Port}/"
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Definition
$repoRoot = Resolve-Path (Join-Path $scriptDir '..')
$startScript = Join-Path $scriptDir 'Start-CareerOps.ps1'
$statusScript = Join-Path $scriptDir 'Status-CareerOps.ps1'
$uninstallScript = Join-Path $scriptDir 'uninstall-scheduler.ps1'

Write-Host "career-ops recovery sequence starting..." `n

# Step 1: Check current dashboard status
Write-Host "Step 1: Checking current dashboard status..." `n
& $statusScript -Port $Port -Host $Host | Out-Null

# Step 2: Attempt dashboard restart if not running
Write-Host "Step 2: Attempting dashboard restart if needed..." `n
$check = @(Get-CimInstance Win32_Process -Filter "Name = 'node.exe'" -ErrorAction SilentlyContinue |
    Where-Object { ($_.Properties['CommandLine'].Value) -like "*scripts/ui-server.mjs*" } |
    Select-Object -ExpandProperty ProcessId -Unique)

if ($check.Count -eq 0) {
    Write-Host "  Dashboard not running — launching Start-CareerOps.ps1..." `n
    & $startScript -Port $Port -Host $Host 2>&1 | Out-Null
    Start-Sleep -Seconds 5
} else {
    Write-Host "  Dashboard already running (PID $($check -join ', '))..." `n
}

# Step 3: Verify HTTP availability
Write-Host "Step 3: Verifying HTTP availability..." `n
$httpReady = $false
try {
    $resp = Invoke-WebRequest -Uri $url -Method Get -TimeoutSec 5 -ErrorAction Stop
    $httpReady = $true
    Write-Host "  HTTP ($url): answering (HTTP $($resp.StatusCode)) — dashboard is healthy." `n
} catch {
    Write-Warning "  HTTP ($url): not answering — dashboard may need further restart." `n
}

# Step 4: Summary
Write-Host "Step 4: Recovery summary:`n`n
if ($httpReady) {
    Write-Host "  Recovery SUCCESSFUL: Dashboard is running and responding on $url" `n
    exit 0
}
else {
    Write-Warning "  Recovery PARTIAL: Dashboard process may be running but not responding." `n
    Write-Host "  Consider running: .\scripts\Start-CareerOps.ps1 -Port $Port" `n
    exit 1
}
