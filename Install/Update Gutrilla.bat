@echo off
rem Double-click me to update Gutrilla on your Quest to the newest release (needs internet; your saves stay).
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0Update Gutrilla.ps1"
if errorlevel 1 pause
