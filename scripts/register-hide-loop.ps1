$loop = 'powershell.exe -NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File "D:\careerops\web\scripts\hide-web-window-loop.ps1"'
$reg = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
Set-ItemProperty -Path $reg -Name 'CareerOpsHideLoop' -Value $loop -Type String
Write-Host 'CareerOps hide loop registered in HKCU Run.'
