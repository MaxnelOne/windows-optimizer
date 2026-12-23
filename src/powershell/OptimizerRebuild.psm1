# SPDX-License-Identifier: GPL-3.0-or-later
# Motor PowerShell de Optimizer-Rebuild. Compatible con Windows PowerShell 5.1 y PowerShell 7.
$ErrorActionPreference = 'Stop'

if (-not ('OptimizerRebuild.Json' -as [type])) {
    Add-Type -Path @('nativo\Datos.cs', 'nativo\Sistema.cs', 'nativo\Simulado.cs', 'nativo\Equipo.cs', 'nativo\Paquetes.cs', 'interfaz\Dibujo.cs' | ForEach-Object { [IO.Path]::Combine($PSScriptRoot, $_) })
}
foreach ($f in 'motor\catalogo.ps1', 'motor\tipos.ps1', 'motor\arbol.ps1', 'motor\registro.ps1', 'motor\lectura.ps1', 'motor\equipo.ps1', 'motor\paquetes.ps1', 'motor\respaldo.ps1', 'motor\operaciones.ps1', 'motor\ajustes.ps1', 'motor\sistema.ps1', 'interfaz\salida.ps1', 'interfaz\lista.ps1', 'interfaz\elevacion.ps1', 'interfaz\detalle.ps1', 'interfaz\consola.ps1') {
    . ([IO.Path]::Combine($PSScriptRoot, $f))
}
Export-ModuleMember -Function *
