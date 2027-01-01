# Register career-ops Gmail ingest scheduled job as a Windows Scheduled Task running every 5 hours, hidden via VBScript launcher

$taskName = "CareerOpsGmailIngestJob"
$vbsPath = "D:\careerops\scripts\scheduled-job-gmail-hidden.vbs"
$wscriptPath = "C:\Windows\System32\wscript.exe"

$action = New-ScheduledTaskAction -Execute $wscriptPath `
  -Argument "`"$vbsPath`"" `
  -WorkingDirectory "D:\careerops"

# Runs every 5 hours, indefinitely, starting now
$trigger = New-ScheduledTaskTrigger -Once -At (Get-Date).AddMinutes(1) `
  -RepetitionInterval (New-TimeSpan -Hours 5) `
  -RepetitionDuration (New-TimeSpan -Days 365)

$settings = New-ScheduledTaskSettingsSet `
  -AllowStartIfOnBatteries `
  -DontStopIfGoingOnBatteries `
  -StartWhenAvailable `
  -Hidden `
  -RestartCount 3 `
  -RestartInterval (New-TimeSpan -Minutes 1)

$principal = New-ScheduledTaskPrincipal -UserId $env:USERNAME -LogonType Interactive -RunLevel Limited

# Stop and unregister any existing instance first
Stop-ScheduledTask -TaskName $taskName -ErrorAction SilentlyContinue
Start-Sleep -Seconds 1
Unregister-ScheduledTask -TaskName $taskName -Confirm:$false -ErrorAction SilentlyContinue

Register-ScheduledTask -TaskName $taskName `
  -Action $action -Trigger $trigger -Settings $settings -Principal $principal `
  -Description "career-ops Gmail job-alert ingestion every 5 hours (hidden, via scheduled job runner)" | Out-Null

Write-Host "Task '$taskName' registered: runs every 5 hours, hidden background."

# Start it once now so ingestion begins immediately
Start-ScheduledTask -TaskName $taskName
Start-Sleep -Seconds 8

# Report result
$http = Try { (Invoke-WebRequest -Uri "http://localhost:3001/" -UseBasicParsing -TimeoutSec 3).StatusCode } Catch { $_.Exception.Message }
Write-Host "Dashboard HTTP Status: $http"

$visible = Get-Process node -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 }
if ($visible) {
  Write-Host "WARNING: Found visible node window:" ($visible | Select-Object Id, MainWindowTitle)
} else {
  Write-Host "SUCCESS: Zero visible Node.js windows found!"
}