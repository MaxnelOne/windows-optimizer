# SPDX-License-Identifier: GPL-3.0-or-later
# Una corrida de aplicar y revertir sobre una copia del repo (git archive <commit>): el caso 0 de catalogo/sesion.json
# (333 átomos), 3 veces en el mismo proceso, con registro y equipo simulados. Uso: powershell -File medir-revertir.ps1 <copia>
$repo = $args[0]; . "$repo\pruebas\pester\comun.ps1"
$doc = Read-Json "$repo\pruebas\vectores\catalogo\sesion.json"; $c = $doc.casos[0]; $at = $doc.atomos
$ap = @(); $rv = @()
foreach ($i in 1..3) {
    $reg = New-RegistroSimulado $c.registro; $eq = New-EquipoSimulado $c.equipo; $s = New-SistemaPrueba $reg $c.usuario_destino $eq; $ses = Open-Sesion $s
    $w = [Diagnostics.Stopwatch]::StartNew(); [void](Invoke-Aplicar $s $ses @($c.aplica | ForEach-Object { $at[$_] })); $ap += $w.ElapsedMilliseconds
    $d = @(Get-RespaldoEnDisco $s); $w.Restart(); [void](Invoke-Revertir $s $ses @(@{ id = $d[0].id })); $rv += $w.ElapsedMilliseconds
}
$m = { param($x) ($x | Sort-Object)[1] }
"PS$($PSVersionTable.PSVersion.Major) mediana de 3, $(@($c.aplica).Count) átomos: aplicar $(& $m $ap) ms; revertir $(& $m $rv) ms; final igual al de partida: $($reg.Volcado() -ceq (Get-Volcado $c.registro))"
