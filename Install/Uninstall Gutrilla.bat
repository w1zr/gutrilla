@echo off
rem Double-click me to remove Gutrilla from your Quest.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0Uninstall Gutrilla.ps1"
if errorlevel 1 pause
