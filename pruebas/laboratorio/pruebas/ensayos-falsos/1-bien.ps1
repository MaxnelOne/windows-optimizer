# Ensayo falso: todo bien. Lo usa fallos-provocados.ps1. Solo ASCII.
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\..\..\ensayos\comun.psm1" -Force
Assert-Laboratorio
Add-Caso 'uno' 1 1; Add-Caso 'dos' 2 2
Save-Ensayo '1-bien' 2
