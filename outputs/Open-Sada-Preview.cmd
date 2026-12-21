@echo off
setlocal
pushd "%~dp0..\sada" || exit /b 1
if not exist "pubspec.yaml" goto :failed
if not exist "lib\main.dart" goto :failed
rem Electron drops empty environment variables. Never pass a partial
rem command-line configuration to Git in this Code process.
if defined GIT_CONFIG_COUNT if not "%GIT_CONFIG_COUNT%"=="0" (
  for /l %%n in (0,1,%GIT_CONFIG_COUNT%) do (
    if defined GIT_CONFIG_KEY_%%n if not defined GIT_CONFIG_VALUE_%%n set "GIT_CONFIG_COUNT=0"
  )
)
where flutter >nul 2>nul || goto :failed
where code >nul 2>nul || goto :failed
call flutter --version >nul || goto :failed
if /i "%~1"=="--check" (
  call flutter run -d web-server --web-port 8767 --no-web-resources-cdn
) else (
  python server\start.py || goto :failed
  call code --new-window "%CD%"
)
popd
exit /b 0
:failed
echo Could not start Sada. Check the project folder, Flutter and VS Code.
pause
exit /b 1
