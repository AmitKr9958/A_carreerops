Add-Type -MemberDefinition '[DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);' -Name Win32 -Namespace Native

$log = 'D:\careerops\data\hide-web-window.log'

while ($true) {
  $found = Get-Process node -ErrorAction SilentlyContinue |
    Where-Object { $_.MainWindowTitle -like 'next-*' -and $_.MainWindowHandle -ne 0 }

  foreach ($proc in $found) {
    [Native.Win32]::ShowWindow($proc.MainWindowHandle, 0) | Out-Null
    Add-Content -Path $log -Value "$(Get-Date -Format o) Hid PID $($proc.Id) '$($proc.MainWindowTitle)'"
  }

  Start-Sleep -Seconds 2
}
