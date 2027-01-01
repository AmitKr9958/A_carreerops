<#
.SYNOPSIS
    Validates the career-ops web dashboard and PDF server health.

.DESCRIPTION
    Checks whether the dashboard (ui-server.mjs) and PDF server (generate-pdf.mjs --pdf-server)
    are running and accepting HTTP requests. Exits 0 if healthy, 1 if not.

.PARAMETER Port
    Port the dashboard is expected on (default: 3001).

.PARAMETER Host
    Host the dashboard is bound to (default: 127.0.0.1).

.EXAMPLE
    .\scripts\health-check.ps1
    Validates dashboard on port 3001; exits 0 if healthy, 1 if not.

.EXAMPLE
    .\scripts\health-check.ps1 -Port 3000 -Host localhost
    Validates dashboard on port 3000 with localhost host.

.NOTES
    Uses Get-CimInstance with correct PowerShell 5.1 CIM syntax.
    The HTTP check is best-effort: a process can be running but not yet answering.
#>
[CmdletBinding()]
param(
    [int]$Port = 3001,
    [string]$Host = '127.0.0.1'
)

$ErrorActionPreference = 'Stop'

$url = "http://${Host}:${Port}/"

# Check dashboard process using correct PowerShell 5.1 CIM syntax
$uiAllProcs = Get-CimInstance Win32_Process -Filter "Name = 'node.exe'" -ErrorAction SilentlyContinue |
    Where-Object { ($_.Properties['CommandLine'].Value) -like "*scripts/ui-server.mjs*" }
$uiProcs = $uiAllProcs | ForEach-Object ProcessId | Sort-Object -Unique

$pdfAllProcs = Get-CimInstance Win32_Process -Filter "Name = 'node.exe'" -ErrorAction SilentlyContinue |
    Where-Object { ($_.Properties['CommandLine'].Value) -like "*generate-pdf.mjs --pdf-server*" }
$pdfProcs = $pdfAllProcs | ForEach-Object ProcessId | Sort-Object -Unique

$dashboardRunning = $uiProcs.Count -gt 0
$pdfRunning = $pdfProcs.Count -gt 0

Write-Host "career-ops health check:`n"

# Check HTTP readiness
$httpReady = $false
try {
    $resp = Invoke-WebRequest -Uri $url -Method Get -TimeoutSec 3 -ErrorAction Stop
    $httpReady = $true
    Write-Host "  HTTP ($url): answering (HTTP $($resp.StatusCode))"
} catch {
    Write-Host "  HTTP ($url): not answering yet (Next.js may still be compiling, or the dashboard is stopped)"
}

Write-Host ""

if ($dashboardRunning -and $httpReady) {
    Write-Host "Dashboard:  RUNNING and healthy (responding to HTTP)."
    Write-Host "PDF server: RUNNING" + " stopped"[($pdfRunning -eq $false)]
    exit 0
}
elseif ($dashboardRunning) {
    Write-Host "Dashboard:  RUNNING (process alive, not yet answering HTTP)."
    Write-Host "PDF server: RUNNING" + " stopped"[($pdfRunning -eq $false)]
    Write-Host "`nOverall: dashboard process is running but HTTP not yet ready."
    exit 1
}
else {
    Write-Host "Dashboard:  stopped."
    Write-Host "PDF server: RUNNING" + " stopped"[($pdfRunning -eq $false)]
    Write-Host "`nOverall: dashboard is not running."
    exit 1
}
