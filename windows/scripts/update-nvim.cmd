@echo off
setlocal
title Neovim config update
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0update-nvim.ps1" %*
set "RESULT=%ERRORLEVEL%"
echo.
if not "%RESULT%"=="0" (
    echo Neovim config update failed with exit code %RESULT%.
) else (
    echo Neovim config update completed.
)
echo.
pause
exit /b %RESULT%
