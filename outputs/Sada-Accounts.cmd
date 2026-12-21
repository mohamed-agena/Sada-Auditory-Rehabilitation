@echo off
setlocal
pushd "%~dp0..\sada" || exit /b 1
python server\start.py
if errorlevel 1 (
  pause
  exit /b 1
)
start "" "http://127.0.0.1:8789/phone.html"
popd
