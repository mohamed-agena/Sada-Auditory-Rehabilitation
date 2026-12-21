@echo off
cd /d "%~dp0..\sada"
python preview.py
if errorlevel 1 pause
