@echo off
setlocal
pushd "%~dp0" || exit /b 1
where.exe node >nul 2>&1
if errorlevel 1 (
    echo The optional browser launcher needs Node.js 22 or newer. The desktop game runs on its own.
    pause
    exit /b 1
)
node start.mjs --choose --launch
if errorlevel 1 pause
popd
endlocal
