# hide-web-window-permanent.ps1 — Install a Task Scheduler task to run hide-web-window.ps1 at logon

$ErrorActionPreference = "Stop"

# Find the script location (this script's directory)
$scriptDir = Split-Path -Path $MyInvocation.MyCommand.Path -Parent
$hideScript = Join-Path "D:\careerops\web\scripts" "hide-web-window.ps1"

# Verify the script exists
if (-not (Test-Path $hideScript)) {
    Write-Error "hide-web-window.ps1 not found at $hideScript"
}

# Task Scheduler XML definition
$xml = @"
<?xml version="1.0" encoding="UTF-16"?>
<Task version="1.2" xmlns="http://schemas.microsoft.com/windows/7/mit/task">
  <RegistrationInfo>
    <Date>2025-12-29T00:00:00.000000</Date>
    <Author>CareerOps</Author>
    <Description>Hide the career-ops web console window at logon</Description>
  </RegistrationInfo>
  <Triggers>
    <LogonTrigger>
      <Enabled>true</Enabled>
    </LogonTrigger>
  </Triggers>
  <Actions Context="Author">
    <Exec>
      <Command>powershell.exe</Command>
      <Arguments>-ExecutionPolicy Bypass -File "$(Resolve-Path $hideScript)"</Arguments>
    </Exec>
  </Actions>
  <Settings>
    <AllowStartIfOnBatteries>true</AllowStartIfOnBatteries>
    <DontStopIfGoingOnBatteries>true</DontStopIfGoingOnBatteries>
    <RunOnlyIfNetworkAvailable>false</RunOnlyIfNetworkAvailable>
    <WakeToRun>false</WakeToRun>
    <RunInTestEnvironment>true</RunInTestEnvironment>
    <DontStopOnIdleEnd>true</DontStopIfGoingOnBatteries>
    <ExecutionTimeLimit>PT1H</ExecutionTimeLimit>
    <Priority>7</Priority>
  </Settings>
</Task>
"@

# Create temporary file with UTF-16 BOM
$tempFile = Join-Path $env:TEMP "career-ops-hide-task.xml"
$utf16 = [System.IO.StreamWriter]::new($tempFile, $false, [System.Text.Encoding]::Unicode)
$utf16.Write($xml)
$utf16.Close()

# Create the task
$taskName = "CareerOps Hide Web Console"
$createResult = schtasks /Create /TN "$taskName" /XML "$tempFile" /F

if ($LASTEXITCODE -ne 0) {
    Write-Error "Failed to create task: $createResult"
}

Write-Host "Task '$taskName' created successfully. It will run at each logon to hide the console window."

# Clean up temp file
Remove-Item $tempFile -Force
