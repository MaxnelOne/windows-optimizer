# SPDX-License-Identifier: GPL-3.0-or-later
# Una corrida de apertura sobre una copia del repo (git archive <commit>): crea el App como al abrir y arma la lista 5 veces
# en el mismo proceso, con el registro simulado del catálogo. Uso: powershell -File medir-apertura.ps1 <copia>
Set-Location $args[0]; $d = "$($args[0])\pruebas\pester"
. "$d\comun.ps1"; . "$d\comun-consola.ps1"
$s = New-SistemaPrueba (New-RegistroCatalogo); $a = @(); $b = @(); $n = @()
foreach ($i in 1..5) {
  $w = [Diagnostics.Stopwatch]::StartNew(); $app = New-App $catalogo $s (Open-Sesion $s) @{ Simbolos = $true }; $n += $w.ElapsedMilliseconds
  $app.Filas = @{}; $w.Restart(); $v = New-VistaPrincipal $app; [void](Get-Cuadro $app $v (New-Estado) 120 40); $a += $w.ElapsedMilliseconds
  $app.Filas = @{}; $w.Restart(); $v = New-VistaPrincipal $app; $v.Actual = $false; [void](Get-Cuadro $app $v (New-Estado) 120 40); $b += $w.ElapsedMilliseconds
}
$m = { param($x) ($x | Sort-Object)[2] }
"PS$($PSVersionTable.PSVersion.Major) mediana de 5: leer el equipo $(& $m $n) ms; lista con marca $(& $m $a) ms; sin marca $(& $m $b) ms; opciones $($app.Visibles.Count)"
