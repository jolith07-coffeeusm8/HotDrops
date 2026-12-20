@echo off
rem Creates an "ASHD Hot Drops" shortcut on your Desktop (see README.txt). No admin rights. Only creates the .lnk.
setlocal
cd /d "%~dp0"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Make_Desktop_Shortcut.ps1" %*
echo.
pause
endlocal
