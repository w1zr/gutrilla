@echo off
rem Double-click me to install Gutrilla on your Quest.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0Install Gutrilla.ps1"
if errorlevel 1 pause
