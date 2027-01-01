<#
.SYNOPSIS
    Reports whether the career-ops web dashboard and PDF server are running.

.DESCRIPTION
    Checks for node processes whose command line matches `scripts/ui-server.mjs`
    (the dashboard) or `generate-pdf.mjs --pdf-server` (its detached PDF server
    child). Also attempts a lightweight HTTP check against the dashboard URL so
    you can tell whether it is actually answering, not just alive as a process.

    Exits 0 when the dashboard is running and answering; exit 1 otherwise.
    Safe to run when nothing is started.

.PARAMETER Port
    Port the dashboard is expected on (default: 3001).

.PARAMETER Host
    Host the dashboard is bound to (default: 127.0.0.1).

.EXAMPLE
    .\scripts\Status-CareerOps.ps1
    Reports running/stopped state and attempts an HTTP readiness check.

.EXAMPLE
    .\scripts\Status-CareerOps.ps1 -Port 3001
    Checks the dashboard on port 3001.

.NOTES
    The HTTP readiness check is best-effort: a process can be running but not
    yet answering (Next.js is still compiling), in which case status reports
    "starting" and exits 0.
#>
[CmdletBinding()]
param(
    [int]$Port = 3001,
    [string]$Host = '127.0.0.1'
)

$ErrorActionPreference = 'Stop'

$url = "http://${Host}:${Port}/"

function Find-Procs([string]$pattern) {
    $procs = Get-CimInstance Win32_Process -Filter "Name = 'node.exe'" -ErrorAction SilentlyContinue |
        Where-Object { ($_.Properties['CommandLine'].Value) -like "*$pattern*" }
    $procIds = @()
    foreach ($p in $procs) { $procIds += $p.ProcessId }
    $procIds | Sort-Object -Unique
}

$uiPids = Find-Procs 'scripts/ui-server.mjs'
$pdfPids = Find-Procs 'generate-pdf.mjs --pdf-server'

$dashboardRunning = $uiPids.Count -gt 0
$pdfRunning = $pdfPids.Count -gt 0

Write-Host "career-ops status:`n"

if ($dashboardRunning) {
    Write-Host "  Dashboard:  RUNNING (PID $($uiPids -join ','))"
} else {
    Write-Host "  Dashboard:  stopped"
}

if ($pdfRunning) {
    Write-Host "  PDF server: RUNNING (PID $($pdfPids -join ','))"
} else {
    Write-Host "  PDF server: stopped"
}

# Best-effort HTTP readiness check.
$ready = $false
try {
    $resp = Invoke-WebRequest -Uri $url -Method Get -TimeoutSec 3 -ErrorAction Stop
    $ready = $true
    Write-Host "  HTTP ($url): answering (HTTP $($resp.StatusCode))"
} catch {
    Write-Host "  HTTP ($url): not answering yet (Next.js may still be compiling, or the dashboard is stopped)"
}

if ($dashboardRunning -and $ready) {
    Write-Host "`nOverall: running and ready."
    exit 0
}
elseif ($dashboardRunning) {
    Write-Host "`nOverall: running (process alive, not yet answering HTTP)."
    exit 0
}
else {
    Write-Host "`nOverall: stopped."
    exit 1
}
