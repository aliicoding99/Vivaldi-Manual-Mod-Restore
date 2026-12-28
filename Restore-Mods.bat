@echo off
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Restore-Mods.ps1" -ShowStatus
set "RESULT=%ERRORLEVEL%"
if "%RESULT%"=="0" (
    echo.
    echo Mods restored. You can now reopen Vivaldi.
) else (
    echo.
    echo Restore failed. Check the messages above and restore.log.
)
pause
exit /b %RESULT%
