@echo off
setlocal
title Windows config setup
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0setup.ps1" %*
set "RESULT=%ERRORLEVEL%"
echo.
if not "%RESULT%"=="0" (
    echo Windows config setup failed with exit code %RESULT%.
) else (
    echo Windows config setup completed.
)
echo.
pause
exit /b %RESULT%
