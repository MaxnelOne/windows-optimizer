# SPDX-License-Identifier: GPL-3.0-or-later
# Ajustes: una opción con valores que se excluyen, y qué muestra cada uno (ADR 0024).

# Qué muestra un ajuste (ADR 0024 §3): @{ estado; valor }. Detecciones: id -> resultado de detectar; Visibles: ids que pasan el
# filtro; Ausente: falta el valor de todos sus objetivos. estado es sin_ajuste (menos de dos valores visibles: se muestra como
# opción de un solo sentido), no_se_pudo_leer, actual, a_medias, sin_configurar u otro_valor; valor, el id que corresponde o $null
function Get-EstadoValores($Ajuste, $Detecciones, $Visibles, [bool]$Ausente) {
    $vis = @{}; foreach ($x in @($Visibles)) { $vis[$x] = 1 }
    $valores = @(foreach ($v in $Ajuste.valores) { $xs = @($v.atomos | Where-Object { $vis.ContainsKey($_) }); if ($xs.Count) { , @($v, $xs) } })
    if ($valores.Count -lt 2) { return @{ estado = 'sin_ajuste'; valor = $null } }
    foreach ($p in $valores) { foreach ($x in $p[1]) { if ($Detecciones[$x] -ceq 'desconocido') { return @{ estado = 'no_se_pudo_leer'; valor = $null } } } }
    foreach ($p in $valores) { if (-not @($p[1] | Where-Object { $Detecciones[$_] -cne 'aplicado' }).Count) { return @{ estado = 'actual'; valor = $p[0].id } } }
    # A medias: el valor de varios átomos con más aplicados; si empatan, el primero en el orden del ajuste
    $mejor = $null; $max = 0
    foreach ($p in $valores) {
        if ($p[1].Count -lt 2) { continue }
        $n = @($p[1] | Where-Object { $Detecciones[$_] -ceq 'aplicado' }).Count
        if ($n -gt $max) { $max = $n; $mejor = $p[0].id }
    }
    if ($mejor) { return @{ estado = 'a_medias'; valor = $mejor } }
    @{ estado = $(if ($Ausente) { 'sin_configurar' } else { 'otro_valor' }); valor = $null }
}
# Lo mismo con lo que tiene la sesión. Visibles: los átomos sin motivo. Ausente: todos los visibles leyeron un valor de registro
# que no existe. Lecturas: id -> la captura leída, como las guarda Update-Estado en $App.Lecturas
function Get-EstadoAjuste($Ajuste, $Detecciones, $Motivos, $Lecturas) {
    $vis = @(foreach ($v in $Ajuste.valores) { foreach ($x in $v.atomos) { if (-not $Motivos[$x]) { $x } } })
    $ausente = [bool]$vis.Count
    foreach ($x in $vis) { $c = $Lecturas[$x]; if (-not ($c -and $c.ContainsKey('valor_existia') -and $c.valor_existia -eq $false)) { $ausente = $false; break } }
    Get-EstadoValores $Ajuste $Detecciones $vis $ausente
}
