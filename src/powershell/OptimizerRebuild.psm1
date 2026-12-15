# SPDX-License-Identifier: GPL-3.0-or-later
# Motor PowerShell de Optimizer-Rebuild. Compatible con Windows PowerShell 5.1 y PowerShell 7.
$ErrorActionPreference = 'Stop'

if (-not ('OptimizerRebuild.Json' -as [type])) {
    Add-Type -Path @('Datos.cs', 'Sistema.cs', 'Simulado.cs' | ForEach-Object { [IO.Path]::Combine($PSScriptRoot, 'nativo', $_) })
}
foreach ($f in 'motor\catalogo.ps1', 'motor\registro.ps1', 'motor\respaldo.ps1', 'motor\operaciones.ps1', 'motor\sistema.ps1', 'interfaz\salida.ps1', 'interfaz\consola.ps1') {
    . ([IO.Path]::Combine($PSScriptRoot, $f))
}
Export-ModuleMember -Function *
