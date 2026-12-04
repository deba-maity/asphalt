@echo off
setlocal
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\play_ramayana.ps1" %*
if errorlevel 1 (
    echo.
    echo Mithila could not start. Read the error above.
    if "%~1"=="" pause
    exit /b 1
)
