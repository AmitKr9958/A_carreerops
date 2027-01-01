<#
.SYNOPSIS
    Stops the career-ops web dashboard and its detached PDF server.

.DESCRIPTION
    Finds node processes whose command line matches `scripts/ui-server.mjs`
    (the dashboard, started by Start-CareerOps.ps1) or `generate-pdf.mjs
    --pdf-server` (its detached PDF server child), then stops them and their
    process trees so the port is released.

    Safe to run when nothing is started: it reports "not running" and exits 0.

    Does not touch any other node.exe processes — only career-ops launcher
    scripts are matched.

.PARAMETER Port
    Port the dashboard was bound to (informational only; the process match is
    by command line, default: 3000).

.EXAMPLE
    .\scripts\Stop-CareerOps.ps1
    Stops the dashboard and PDF server.

.EXAMPLE
    .\scripts\Stop-CareerOps.ps1 -Port 3001
    Stops the dashboard running on port 3001 (same match, port is informational).

.NOTES
    Uses taskkill /f /t so child processes (including the detached PDF server)
    are also terminated, releasing the port.
#>
[CmdletBinding()]
param(
    [int]$Port = 3001
)

$ErrorActionPreference = 'Stop'

$patterns = @(
    'scripts/ui-server.mjs',
    'generate-pdf.mjs --pdf-server'
)

$stopped = $false

foreach ($pattern in $patterns) {
    $allProcs = Get-CimInstance Win32_Process -Filter "Name = 'node.exe'" -ErrorAction SilentlyContinue |
        Where-Object { ($_.Properties['CommandLine'].Value) -like "*$pattern*" }
    $procs = $allProcs | ForEach-Object ProcessId | Sort-Object -Unique

    foreach ($procId in $procs) {
        try {
            cmd /c "taskkill /pid $procId /f /t" | Out-Null
            Write-Host "career-ops: stopped process matching '$pattern' (PID $procId)."
            $stopped = $true
        } catch {
            Write-Warning "Could not stop PID $procId matching '$pattern': $_"
        }
    }
}

if (-not $stopped) {
    Write-Host "career-ops: dashboard and PDF server are not running."
}

exit 0
