<#
.SYNOPSIS
    Starts the career-ops web dashboard (and its PDF server) for local use.

.DESCRIPTION
    Launches `npm run ui` from the web/ directory, which starts the Next.js
    dashboard on http://127.0.0.1:3000 by default and spawns the detached PDF
    server (generate-pdf.mjs --pdf-server).

    This is a user-attended launcher: it starts the dashboard so the user can
    open it in a browser and review drafts, reports, CVs, cover letters, and
    follow-up drafts. It does NOT submit applications, send emails, or click
    anything on the user's behalf — Ethical Use requires the user to review
    every application before it is submitted.

.PARAMETER Port
    Port to bind the dashboard to (default: 3001).

.PARAMETER Host
    Host interface to bind to (default: 127.0.0.1).

.PARAMETER NoOpen
    Do not open the browser automatically.

.EXAMPLE
    .\scripts\Start-CareerOps.ps1
    Starts the dashboard on http://127.0.0.1:3000 and opens the browser.

.EXAMPLE
    .\scripts\Start-CareerOps.ps1 -Port 3001 -NoOpen
    Starts on port 3001 without opening a browser.

.NOTES
    Requires Node.js and the web/ dependencies installed (`npm --prefix web ci`).
#>
[CmdletBinding()]
param(
    [int]$Port = 3001,
    [string]$Host = '127.0.0.1',
    [switch]$NoOpen
)

$ErrorActionPreference = 'Stop'

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Definition
$repoRoot = Resolve-Path (Join-Path $scriptDir '..')
$webDir = Join-Path $repoRoot 'web'

if (-not (Test-Path (Join-Path $webDir 'package.json'))) {
    Write-Error "career-ops web directory not found at $webDir"
    exit 1
}

# Verify Node.js is available.
if (-not (Get-Command node -ErrorAction SilentlyContinue)) {
    Write-Error "Node.js is not on PATH. Install Node.js (^22.19.0 or >=23.4.0) and retry."
    exit 1
}

# Verify web dependencies are installed.
if (-not (Test-Path (Join-Path $webDir 'node_modules'))) {
    Write-Warning "Web dependencies are not installed. Run: npm --prefix web ci"
    Write-Error "Cannot start the dashboard without web dependencies."
    exit 1
}

$nodeArgs = @('scripts/ui-server.mjs')
if ($Port -ne 3000) { $nodeArgs += @('--port', $Port.ToString()) }
if ($Host -ne '127.0.0.1') { $nodeArgs += @('--host', $Host) }
if ($NoOpen) { $nodeArgs += '--no-open' }

Write-Host "career-ops: starting web dashboard on ${Host}:${Port} ..."
Write-Host "  repo root: $repoRoot"
Write-Host "  press Ctrl+C to stop. `n"

# Run in the foreground so Ctrl+C stops the dashboard and its child PDF server.
# ui-server.mjs handles its own shutdown (taskkill on Windows) and reports its
# exit code through $LASTEXITCODE.
& node $nodeArgs 2>&1
exit $LASTEXITCODE
