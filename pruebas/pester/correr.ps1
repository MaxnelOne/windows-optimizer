# Corre todas las pruebas del motor en Windows PowerShell 5.1 y en PowerShell 7, con el Pester 3.4 de Windows.
#   powershell -NoProfile -ExecutionPolicy Bypass -File pruebas\pester\correr.ps1
# Nada escribe en el registro ni en el sistema. Termina con 0 si todo pasó en las dos.
param([switch]$SoloEsta)
$ErrorActionPreference = 'Stop'

if ($SoloEsta) {
    $m = Get-Module -ListAvailable Pester | Where-Object { $_.Version.Major -eq 3 } | Select-Object -First 1
    if (-not $m) { Import-Module "$env:ProgramFiles\WindowsPowerShell\Modules\Pester\3.4.0\Pester.psd1" } else { Import-Module $m.Path }
    $r = Invoke-Pester -Script $PSScriptRoot -PassThru
    "PowerShell $($PSVersionTable.PSVersion): $($r.PassedCount) de $($r.TotalCount) en $([int]$r.Time.TotalSeconds) s"
    if ($r.PassedCount -ne $r.TotalCount -or $r.TotalCount -lt 1) { exit 1 }
    exit 0
}
$mal = 0; $resumen = @()
foreach ($exe in 'powershell.exe', 'pwsh.exe') {
    if (-not (Get-Command $exe -ErrorAction SilentlyContinue)) { $resumen += "$($exe): no está en este equipo"; $mal = 1; continue }
    $salida = @(& $exe -NoProfile -ExecutionPolicy Bypass -File $PSCommandPath -SoloEsta | ForEach-Object { $_; Write-Host $_ })
    if ($LASTEXITCODE) { $mal = 1 }
    $resumen += $salida[-1]
}
Write-Host ''
$resumen | ForEach-Object { Write-Host $_ }
Write-Host $(if ($mal) { 'RESULTADO: FALLA' } else { 'RESULTADO: OK' })
exit $mal
