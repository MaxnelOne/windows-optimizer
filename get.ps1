<#
  Windows Optimizer - lanzador rapido.
  Descarga el programa a una carpeta temporal y lo abre (pide permisos de administrador).

  Uso (en PowerShell):
    irm https://raw.githubusercontent.com/MaxnelOne/windows-optimizer/master/get.ps1 | iex
#>
$ErrorActionPreference = 'Stop'
try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 } catch {}

$base = 'https://raw.githubusercontent.com/MaxnelOne/windows-optimizer/master/script'
$dir  = Join-Path $env:TEMP 'windows-optimizer'
New-Item -ItemType Directory -Force -Path $dir | Out-Null

Write-Host 'Descargando Windows Optimizer...' -ForegroundColor Cyan
Invoke-WebRequest -UseBasicParsing "$base/optimizer.ps1" -OutFile (Join-Path $dir 'optimizer.ps1')
# TrustedInstaller es opcional: si no se puede bajar, el programa funciona igual.
try { Invoke-WebRequest -UseBasicParsing "$base/TrustedInstaller.ps1" -OutFile (Join-Path $dir 'TrustedInstaller.ps1') } catch {}

$ps1 = Join-Path $dir 'optimizer.ps1'
Write-Host 'Abriendo (vas a ver el aviso de administrador de Windows)...' -ForegroundColor Cyan
Start-Process powershell -Verb RunAs -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$ps1`""
