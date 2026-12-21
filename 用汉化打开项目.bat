@echo off
setlocal DisableDelayedExpansion
chcp 65001 >nul
powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -File "%~dp0Godot-ZH\Start.ps1" -PickProject %*
if errorlevel 1 pause
