# Ensayo falso: corren menos casos que los declarados. Lo usa fallos-provocados.ps1. Solo ASCII.
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\..\..\ensayos\comun.psm1" -Force
Assert-Laboratorio
Add-Caso 'uno' 1 1
Save-Ensayo '3-caso-faltante' 2
