# hide-web-window.ps1 — Hides any visible console window belonging to the
# career-ops web service process whose title starts with "next-".
#
# Task Scheduler starts the task with LogonType=InteractiveToken, which allocates a
# console window for the process. The service XML already carries <Hidden>true</Hidden>,
# but that only hides the task from Task Scheduler's UI — it does not hide the console
# window Windows allocates for an InteractiveToken process.
#
# Run this once from PowerShell (inside VS Code or any shell):
#   powershell -ExecutionPolicy Bypass -File .\scripts\hide-web-window.ps1
#
# To make it permanent, re-install the service so the task definition below is used:
#   node scripts/web-service.mjs install
Add-Type -MemberDefinition '[DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);' -Name Win32 -Namespace Native

$hidden = 0
$found = Get-Process node -ErrorAction SilentlyContinue |
  Where-Object { $_.MainWindowTitle -like 'next-*' -and $_.MainWindowHandle -ne 0 }

if (-not $found) {
  Write-Output "No visible 'next-*' console window found among node processes."
  exit 0
}

foreach ($proc in $found) {
  $result = [Native.Win32]::ShowWindow($proc.MainWindowHandle, $hidden)
  if ($result) {
    Write-Output "Hidden console window for PID $($proc.Id) ('$($proc.MainWindowTitle)')."
  } else {
    Write-Output "Failed to hide console window for PID $($proc.Id) ('$($proc.MainWindowTitle)')."
  }
}
