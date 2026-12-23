# SPDX-License-Identifier: GPL-3.0-or-later
# 10 corridas alternadas (antes, después; después, antes; ...) en Windows PowerShell 5.1 y en PowerShell 7, cada una en un
# proceso nuevo, anotando la carga de CPU al empezar.
# Uso: powershell -File correr10.ps1 <guion> <copia de antes> <copia de después> <salida.tsv>
param([string]$Guion, [string]$Antes, [string]$Despues, [string]$Salida)
$cop = @{ antes = $Antes; despues = $Despues }
Set-Content $Salida "corrida`tversion`tpowershell`tcarga_cpu_al_empezar`tresultado" -Encoding UTF8
for ($i = 1; $i -le 10; $i++) {
    $orden = if ($i % 2) { 'antes', 'despues' } else { 'despues', 'antes' }
    foreach ($v in $orden) {
        foreach ($ps in 'powershell', 'pwsh') {
            $carga = (Get-CimInstance Win32_Processor).LoadPercentage
            if ($ps -eq 'pwsh') { $env:PSModulePath = $null }
            $r = & $ps -NoProfile -ExecutionPolicy Bypass -File $Guion $cop[$v]
            Add-Content $Salida "$i`t$v`t$ps`t$carga`t$r" -Encoding UTF8
        }
    }
}