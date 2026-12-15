# Para probar el lanzador: un script que termina mal de varias maneras. Solo ASCII.
param([ValidateSet('codigo', 'error', 'colgado', 'salida')][string]$Modo)
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\..\vm\control.psm1" -Force
Assert-Laboratorio
switch ($Modo) {
    'codigo' { exit 7 }
    'error' { throw 'error a proposito' }
    'colgado' { while ($true) { Start-Sleep 5 } }
    'salida' {
        $b = New-Object byte[] (64MB)
        1..12 | ForEach-Object { [IO.File]::WriteAllBytes("$env:OPTLAB_SALIDA\relleno-$_.bin", $b) }
        while ($true) { Start-Sleep 5 }
    }
}
