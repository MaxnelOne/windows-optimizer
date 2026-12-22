# Sesion interactiva (-Cuenta interactivo): el script corre en la sesion del escritorio de la cuenta local,
# elevado, al lado de su explorer. Solo lee. Solo ASCII.
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\..\..\vm\control.psm1" -Force
Assert-Laboratorio

$yo = [Security.Principal.WindowsIdentity]::GetCurrent()
$sesion = [Diagnostics.Process]::GetCurrentProcess().SessionId
$r = [ordered]@{}
$r.cuenta = $yo.Name -replace '^.*\\', ''
$r.elevado = ([Security.Principal.WindowsPrincipal]$yo).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
$r.sesion_de_escritorio = $sesion -gt 0
$r.explorer_en_la_misma_sesion = @(Get-Process explorer -ErrorAction SilentlyContinue | Where-Object SessionId -eq $sesion).Count -gt 0
$r.interactivo = [Environment]::UserInteractive
$r.fase = [int]$env:OPTLAB_FASE
[IO.File]::WriteAllText("$env:OPTLAB_SALIDA\resultado.json", ($r | ConvertTo-Json))
$r | Format-List | Out-String
if ($r.elevado -and $r.sesion_de_escritorio -and $r.explorer_en_la_misma_sesion) { exit 0 } else { exit 1 }
