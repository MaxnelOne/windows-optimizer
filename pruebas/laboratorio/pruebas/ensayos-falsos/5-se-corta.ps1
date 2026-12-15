# Ensayo falso: sale con 0 antes de guardar. Lo usa fallos-provocados.ps1. Solo ASCII.
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\..\..\ensayos\comun.psm1" -Force
Assert-Laboratorio
Add-Caso 'uno' 1 1
exit 0
