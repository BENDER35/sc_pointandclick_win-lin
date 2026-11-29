@echo off
rem Envoltorio para Windows: doble clic o "install_pointandclick.cmd -DryRun"
setlocal
cd /d "%~dp0"

where powershell.exe >nul 2>nul
if errorlevel 1 (
    echo [x] No se encontro Windows PowerShell. Instale Windows PowerShell 5.1 o posterior.
    if "%~1"=="" pause
    exit /b 1
)

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0install_pointandclick.ps1" %*
set "RC=%ERRORLEVEL%"
if not "%RC%"=="0" (
    echo.
    echo [x] Hubo un error ^(codigo %RC%^). Revise el mensaje anterior.
    if "%~1"=="" pause
    exit /b %RC%
)
echo.
echo [+] Proceso terminado correctamente.
if "%~1"=="" pause
endlocal & exit /b %RC%
