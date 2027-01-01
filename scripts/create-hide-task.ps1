$taskName = 'CareerOps Hide Console'
$action = 'powershell.exe -ExecutionPolicy Bypass -File "D:\careerops\web\scripts\hide-web-window.ps1"'
schtasks /Create /TN $taskName /TR "$action" /SC ONLOGON /RU "amitk" /F
if ($LASTEXITCODE -eq 0) { Write-Host "Task '$taskName' created." } else { Write-Error "Failed: $LASTEXITCODE" }
