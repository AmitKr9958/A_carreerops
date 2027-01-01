Set WshShell = CreateObject("WScript.Shell")
WshShell.Run "cmd /c cd /d ""D:\careerops\web"" ^&^& node ui-server.mjs --port 3001 --no-open", 0, False