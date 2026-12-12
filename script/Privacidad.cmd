@echo off
rem Doble clic para abrir el programa de privacidad (pide permisos de administrador).
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Privacidad.ps1" %*
if errorlevel 1 (
    echo.
    echo El programa termino con un error. Lee el mensaje de arriba.
    pause
)
