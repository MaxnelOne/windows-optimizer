@echo off
rem ====================================================================
rem  Optimizer - doble clic aca para abrir el programa.
rem  No se instala nada. Pide permisos de administrador (aviso de Windows).
rem ====================================================================
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0optimizer.ps1" %*
if errorlevel 1 (
    echo.
    echo El programa termino con un error. Lee el mensaje de arriba.
    pause
)
