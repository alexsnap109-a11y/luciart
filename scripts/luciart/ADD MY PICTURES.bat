@echo off
powershell -NoProfile -STA -ExecutionPolicy Bypass -File "%~dp0add_pictures.ps1" %*
