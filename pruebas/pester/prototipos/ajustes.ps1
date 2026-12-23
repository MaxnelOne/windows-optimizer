# SPDX-License-Identifier: GPL-3.0-or-later
# Prototipo de la pantalla de Activar y Desactivar (0.5.0, ADR 0024, P-54 a P-57), con datos simulados. No usa el motor:
# solo arma el texto que vería la persona, para aprobar el diseño antes de tocar nada más.
# Uso: powershell -File ajustes.ps1 [-Ancho 110] [-Abierto] (con -Abierto, la lista de valores del ajuste marcado)
param([int]$Ancho = 110, [switch]$Abierto)

# Cada ajuste: título (el nombre de la función, U-1), estado según la tabla del ADR 0024 §3, valores en orden y lo elegido
# sin aplicar. Las acciones (lo que no es ajuste, §5) van aparte, con su aviso.
$ajustes = @(
    @{ t = 'Telemetría'; valores = 'Activada', 'Desactivada'; actual = 'Activada'; elegido = 'Desactivada' }
    @{ t = 'Publicidad personalizada'; valores = 'Activada', 'Desactivada'; actual = 'Desactivada' }
    @{ t = 'Historial de actividad'; valores = 'Activada', 'Desactivada'; estado = 'Sin configurar' }
    @{ t = 'Ubicación en la búsqueda'; valores = 'Activada', 'Desactivada'; estado = 'No se pudo leer' }
    @{ t = 'Demora de los menús'; valores = 'Sin demora (0 ms)', '200 ms', '400 ms'; windows = '400 ms'; actual = '400 ms'; elegido = '200 ms' }
    @{ t = 'Volcado de memoria'; valores = 'Sin volcado', 'Volcado chico', 'Volcado del núcleo', 'Volcado completo'; windows = 'Volcado del núcleo'; estado = 'Otro valor'; elegido = 'Volcado chico' }
    @{ t = 'Atajo de cinco Mayús (teclas especiales)'; valores = 'Activada', 'Desactivada'; actual = 'Activada' }
    @{ t = 'Efectos visuales'; valores = 'Los decide Windows', 'Mejor apariencia', 'Mejor rendimiento'; windows = 'Los decide Windows'; estado = 'A medias'; medias = 'Mejor rendimiento' }
    @{ t = 'Limpieza automática del disco'; valores = 'Activada', 'Desactivada'; actual = 'Desactivada'; elegido = 'Activada'; empresa = $true }
)
$acciones = @(
    @{ t = 'Quitar Xbox Game Bar'; estado = 'Instalada'; elegido = $true; aviso = 'No se puede deshacer desde el programa: hay que volver a instalarla desde la Tienda' }
    @{ t = 'Borrar el historial de puntos de restauración'; estado = ''; aviso = 'No se puede deshacer' }
)

function Get-Columna([string]$s, [int]$n) { if ($s.Length -gt $n) { $s.Substring(0, $n - 1) + '…' } else { $s.PadRight($n) } }
$pend = @($ajustes | Where-Object { $_.elegido }).Count + @($acciones | Where-Object { $_.elegido }).Count
$l = New-Object System.Collections.Generic.List[string]
$l.Add((Get-Columna ' Optimizer-Rebuild 0.5.0 · Privacidad y rendimiento' ($Ancho - 24)) + "$pend cambios sin aplicar".PadLeft(23))
$l.Add('')
$l.Add('   ' + (Get-Columna 'Ajuste' 46) + (Get-Columna 'Ahora' 28) + '   ' + 'Al aplicar')
$i = 0
foreach ($a in $ajustes) {
    $ahora = if ($a.estado -ceq 'A medias') { "A medias: $($a.medias)" } elseif ($a.estado) { $a.estado } else { $a.actual }
    if ($a.windows -and $a.actual -ceq $a.windows) { $ahora += ' *' }
    $tipo = if ($a.valores.Count -gt 2) { ' ▾' } else { '' }
    $queda = if ($a.elegido) { "→  $($a.elegido)" } else { '' }
    $cursor = if ($i -eq 4) { '>' } else { ' ' }
    $l.Add(" $cursor " + (Get-Columna "$($a.t)$tipo" 46) + (Get-Columna $ahora 28) + '   ' + $queda + $(if ($a.empresa) { '   (la empresa puede pisarlo)' } else { '' }))
    if ($Abierto -and $i -eq 4) {
        foreach ($v in $a.valores) {
            $marca = if ($v -ceq $a.elegido) { '(•)' } else { '( )' }
            $notas = @(); if ($v -ceq $a.actual) { $notas += 'actual' }; if ($v -ceq $a.windows) { $notas += 'como viene Windows' }
            $l.Add('       ' + $marca + ' ' + (Get-Columna $v 34) + ($notas -join ' · '))
        }
    }
    $i++
}
$l.Add('')
$l.Add('   Acciones (no son ajustes: no tienen un valor para volver)')
foreach ($a in $acciones) {
    $l.Add('   ! ' + (Get-Columna $a.t 44) + (Get-Columna $a.estado 28) + '   ' + $(if ($a.elegido) { '→  Hacer' } else { '' }))
    $l.Add('       ' + $a.aviso + '. Se confirma escribiendo SI.')
}
$l.Add('')
$l.Add(' * como viene Windows    ▾ tiene más de dos valores')
$l.Add(' Espacio: cambiar   Enter: ver los valores   D: detalle   A: aplicar   R: revertir   Esc: salir')
$l
