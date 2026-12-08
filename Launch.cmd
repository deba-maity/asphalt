@echo off
setlocal
if exist "%~dp0exports\Ramayana\Ramayana.exe" (
    start "" "%~dp0exports\Ramayana\Ramayana.exe" %*
    exit /b
)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\setup.ps1"
if errorlevel 1 exit /b 1
powershell.exe -NoProfile -ExecutionPolicy Bypass -Command ". '%~dp0tools\common.ps1'; & (Resolve-Godot) --path '%~dp0ramayana'"
