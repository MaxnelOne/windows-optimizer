# Reinicio a mitad de la prueba. Fase 1 anota la hora de arranque y pide reiniciar; fase 2 comprueba que la
# VM arranco de nuevo y que lo escrito en el disco sigue ahi. Solo ASCII.
#   -Solo   en lugar de salir con 3010, reinicia la VM el mismo script (como haria un instalador)
param([switch]$Solo)
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\..\..\vm\control.psm1" -Force
Assert-Laboratorio

$marca = 'C:\OptLab\local\reinicio.txt'
$arranque = (Get-CimInstance Win32_OperatingSystem).LastBootUpTime.ToUniversalTime().ToString('o')
"fase $env:OPTLAB_FASE, arranco $arranque"
if ($env:OPTLAB_FASE -eq '1') {
    [IO.File]::WriteAllText($marca, $arranque)
    if ($Solo) { & shutdown.exe /r /t 2 /d p:0:0; Start-Sleep -Seconds 120; exit 1 }
    exit 3010
}
$antes = [IO.File]::ReadAllText($marca)
$r = [ordered]@{ fase = [int]$env:OPTLAB_FASE; reinicio = $antes -ne $arranque; marca_sobrevivio = $true; modo = if ($Solo) { 'el script' } else { '3010' } }
[IO.File]::WriteAllText("$env:OPTLAB_SALIDA\resultado.json", ($r | ConvertTo-Json))
if ($r.fase -eq 2 -and $r.reinicio) { exit 0 } else { exit 1 }
