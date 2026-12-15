# Prueba falsa, para fallos-provocados.ps1. Solo ASCII.
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\..\..\vm\control.psm1" -Force
Assert-Laboratorio

Describe 'falsa' { It 'una buena' { 1 | Should Be 1 }; It 'salteada' -Skip { 1 | Should Be 1 } }
