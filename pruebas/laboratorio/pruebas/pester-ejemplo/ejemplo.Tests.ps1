# Ejemplo de prueba de Pester que escribe. El encabezado es obligatorio y va fuera del Describe. Solo ASCII.
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\..\..\vm\control.psm1" -Force
Assert-Laboratorio

Describe 'ida y vuelta de un valor' {
    $k = 'Registry::HKEY_CURRENT_USER\Software\OptLabPester'
    It 'escribe y relee' {
        [void](New-Item $k -Force); Set-ItemProperty $k -Name a -Value 5
        (Get-ItemProperty $k).a | Should Be 5
    }
    It 'revierte' {
        Remove-Item $k -Recurse
        Test-Path $k | Should Be $false
    }
}
