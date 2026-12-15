# Ensayo falso: guarda un caso fallado y sale con 0, como antes de I-01. Lo usa fallos-provocados.ps1. Solo ASCII.
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\..\..\ensayos\comun.psm1" -Force
Assert-Laboratorio
[IO.File]::WriteAllText("$env:OPTLAB_SALIDA\7-dice-bien.json", '{"ensayo":"7-dice-bien","esperados":2,"casos":2,"bien":2,"detalle":[{"caso":"uno","bien":true},{"caso":"dos","bien":false}]}')
exit 0
