@echo off
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0launcher\MathpathLauncher.ps1"
if errorlevel 1 (
    echo.
    pause
)
