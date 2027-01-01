# Register career-ops dashboard as a Windows Scheduled Task using wscript.exe (completely windowless)

$taskName = "CareerOpsDashboard"
$vbsPath = "D:\careerops\scripts\start-dashboard-hidden.vbs"
$wscriptPath = "C:\Windows\System32\wscript.exe"

$action = New-ScheduledTaskAction -Execute $wscriptPath `
  -Argument "`"$vbsPath`"" `
  -WorkingDirectory "D:\careerops"

$trigger = New-ScheduledTaskTrigger -AtLogOn -User $env:USERNAME
$settings = New-ScheduledTaskSettingsSet `
  -AllowStartIfOnBatteries `
  -DontStopIfGoingOnBatteries `
  -StartWhenAvailable `
  -Hidden `
  -RestartCount 3 `
  -RestartInterval (New-TimeSpan -Minutes 1)

$principal = New-ScheduledTaskPrincipal -UserId $env:USERNAME -LogonType Interactive -RunLevel Limited

# Stop and kill any existing visible node servers on port 3001
Stop-ScheduledTask -TaskName $taskName -ErrorAction SilentlyContinue
Start-Sleep -Seconds 1
Unregister-ScheduledTask -TaskName $taskName -Confirm:$false -ErrorAction SilentlyContinue

Get-Process node -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 } | Stop-Process -Force -ErrorAction SilentlyContinue

Register-ScheduledTask -TaskName $taskName `
  -Action $action -Trigger $trigger -Settings $settings -Principal $principal `
  -Description "career-ops dashboard hidden background service at logon (port 3001)" | Out-Null

Write-Host "Task '$taskName' registered with VBScript background launcher."
Start-ScheduledTask -TaskName $taskName
Start-Sleep -Seconds 6

# Check process and HTTP
$http = Try { (Invoke-WebRequest -Uri "http://localhost:3001/" -UseBasicParsing -TimeoutSec 3).StatusCode } Catch { $_.Exception.Message }
Write-Host "HTTP Status: $http"

$visible = Get-Process node -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 }
if ($visible) {
  Write-Host "WARNING: Found visible node window:" ($visible | Select-Object Id, MainWindowTitle)
} else {
  Write-Host "SUCCESS: Zero visible Node.js windows found!"
}
