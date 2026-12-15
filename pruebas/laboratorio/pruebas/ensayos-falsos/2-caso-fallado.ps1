# Ensayo falso: un caso da distinto. Lo usa fallos-provocados.ps1. Solo ASCII.
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\..\..\ensayos\comun.psm1" -Force
Assert-Laboratorio
Add-Caso 'uno' 1 1; Add-Caso 'dos' 2 3
Save-Ensayo '2-caso-fallado' 2
