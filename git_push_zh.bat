@echo off
cd /d "%~dp0"
title Vault Git Tool ZH
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0git_push_zh.ps1"
if errorlevel 1 pause
exit /b %ERRORLEVEL%
