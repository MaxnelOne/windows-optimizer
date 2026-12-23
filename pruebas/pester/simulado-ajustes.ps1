# SPDX-License-Identifier: GPL-3.0-or-later
# Ajustes simulados para probar la interfaz de la 0.5 (ADR 0024) mientras el motor no los trae (B2). Se carga después de
# comun.ps1. Con el motor listo, Add-AjustesSimulados no hace nada si el catálogo ya tiene ajustes, y Get-EstadoAjuste es
# el del motor.

# Los textos de la interfaz que todavía no están en ui.json (se le proponen a A). Una clave que ya está no se toca
$TextosAjustes = [ordered]@{
    'ui.seccion.acciones' = 'Acciones: no son ajustes y no tienen un valor para volver'
    'ui.columna.ajuste' = 'Ajuste'
    'ui.columna.ahora' = 'Ahora'
    'ui.columna.al_aplicar' = 'Al aplicar'
    'ui.formato.destino' = '→  {valor}'
    'ui.formato.a_medias' = 'A medias: {valor}'
    'ui.formato.como_viene_windows' = '{valor} *'
    'ui.ajuste.hacer' = 'Hacer'
    'ui.marca.desplegable' = '▾'
    'ui.pie.cambiar' = 'Espacio: cambiar'
    'ui.pie.valores' = 'Enter: ver los valores'
    'ui.pie.leyenda_ajustes' = '* como viene Windows   ▾ más de dos valores'
    'ui.titulo.valores' = 'Valores de {titulo}'
    'ui.pie.elegir_valor' = 'Espacio: elegir   Enter: listo'
    'ui.valor.notas' = '{notas}'
    'ui.aviso.valor_actual' = 'Ese valor es el que ya tiene: no hay nada que cambiar.'
}
function Get-IdSimulado([string]$De) { $h = [Security.Cryptography.SHA256]::Create().ComputeHash([Text.Encoding]::UTF8.GetBytes($De)); 'reg-' + -join @($h[0..7] | ForEach-Object { $_.ToString('x2') }) }
# Y los que cambian, porque ya no hay preguntas de Sí o No
$TextosCambiados = [ordered]@{
    'ui.pie.aplicar' = '{tecla}: aplicar ({n} elegidos)'
    'ui.grupo.cuenta' = @{ variable = 'aplicadas'; formas = @{ one = '{marcadas} de {n} elegidas, {aplicadas} aplicada'; other = '{marcadas} de {n} elegidas, {aplicadas} aplicadas' } }
}
function Add-TextosAjustes($Textos) {
    foreach ($k in $TextosAjustes.Keys) { if (-not $Textos.ContainsKey($k)) { $Textos[$k] = $TextosAjustes[$k] } }
    # Solo mientras sigan hablando de Sí
    foreach ($k in $TextosCambiados.Keys) { if (([string]($Textos[$k] | ConvertTo-Json -Compress -Depth 4)).Contains('en Sí')) { $Textos[$k] = $TextosCambiados[$k] } }
}

# Un ajuste por cada opción de un solo átomo de registro REG_DWORD reversible: su valor, más quitarlo («como viene Windows»).
# Las primeras Desplegables suman un tercer valor (el mismo número más uno). Devuelve cuántos armó
function Add-AjustesSimulados($C, [int]$Desplegables = 3, [int]$Maximo = 1000) {
    if ($C.Ajustes -and $C.Ajustes.Count) { return $C.Ajustes.Count }
    $C.Ajustes = @{}; Add-TextosAjustes $C.Textos; $n = 0
    foreach ($o in @($C.Caracteristicas)) {
        if ($n -ge $Maximo -or @($o.atomos).Count -ne 1) { continue }
        $a = $C.PorId[$o.atomos[0]]
        if ($a.tipo -cne 'registro' -or $a.accion -cne 'establecer_valor' -or $a.reversion.reversibilidad -cne 'reversible' -or $a.tipo_dato -cne 'REG_DWORD') { continue }
        # ids con la forma de siempre (el filtro oculta los que no la tienen), sacados de la opción y del valor
        $quita = [OptimizerRebuild.Json]::Copiar($a); $quita.id = Get-IdSimulado "$($o.id)|w"; $quita.accion = 'eliminar_valor'; [void]$quita.Remove('valor'); [void]$quita.Remove('tipo_dato')
        $nuevos = @($quita)
        $valores = @(@{ id = 'optimizada'; atomos = @($a.id) }, @{ id = 'como-viene-windows'; atomos = @($quita.id); como_viene_windows = $true })
        if ($n -lt $Desplegables) {
            $otro = [OptimizerRebuild.Json]::Copiar($a); $otro.id = Get-IdSimulado "$($o.id)|o"; $otro.valor = [long]$a.valor + 1;
            $nuevos += $otro
            $valores = @($valores[1], $valores[0], @{ id = 'otro'; atomos = @($otro.id) })
            foreach ($v in $valores) { $x = $C.PorId[$v.atomos[0]]; if (-not $x) { $x = @($nuevos | Where-Object { $_.id -ceq $v.atomos[0] })[0] }; $C.Textos["ajuste.$($o.id).valor.$($v.id)"] = if ($v.como_viene_windows) { 'Sin el valor' } else { "Valor $($x.valor)" } }
        }
        else { $valores[0].estado = 'desactivada'; $valores[1].estado = 'activada' }
        foreach ($x in $nuevos) { $C.Atomos += $x; $C.PorId[$x.id] = $x }
        $C.Ajustes[$o.id] = @{ caracteristica = $o.id; valores = $valores }; $n++
    }
    $n
}

# Los ajustes de verdad (catalogo/ajustes/*.json, contrato 1.5.0), cargados como los cargará el motor: sus átomos en
# Atomos y PorId, y cada ajuste por su característica. Devuelve cuántos
function Add-AjustesDeArchivo($C, [string]$Carpeta) {
    if ($C.Ajustes -and $C.Ajustes.Count) { return $C.Ajustes.Count }
    $C.Ajustes = @{}; Add-TextosAjustes $C.Textos
    foreach ($f in [IO.Directory]::GetFiles([IO.Path]::Combine($Carpeta, 'ajustes'), '*.json')) {
        $d = Read-Json $f; foreach ($x in $d.atomos) { $C.Atomos += $x; $C.PorId[$x.id] = $x }; foreach ($a in $d.ajustes) { $C.Ajustes[$a.caracteristica] = $a }
    }
    $C.Ajustes.Count
}

# Lo que muestra un ajuste (ADR 0024 §3), como estado_ajuste de herramientas/contrato/referencia.py. Lecturas: id de átomo
# -> lo que devuelve Get-Lectura (captura, codigo, deteccion). Ausente: ninguna captura de sus átomos encontró el valor
if (-not (Get-Command Get-EstadoAjuste -ErrorAction SilentlyContinue)) {
    # global: la consola la llama desde su propio ámbito, como llamará a la del motor
    function global:Get-EstadoAjuste($Ajuste, $Detecciones, $Motivos, $Lecturas) {
        $valores = New-Object Collections.ArrayList
        foreach ($v in $Ajuste.valores) { $xs = @($v.atomos | Where-Object { $Motivos.ContainsKey($_) -and -not $Motivos[$_] }); if ($xs.Count) { [void]$valores.Add(@{ v = $v; xs = $xs }) } }
        if ($valores.Count -lt 2) { return @{ estado = 'sin_ajuste'; valor = $null } }
        foreach ($p in $valores) { foreach ($x in $p.xs) { if ($Detecciones[$x] -ceq 'desconocido') { return @{ estado = 'no_se_pudo_leer'; valor = $null } } } }
        foreach ($p in $valores) { if (-not @($p.xs | Where-Object { $Detecciones[$_] -cne 'aplicado' }).Count) { return @{ estado = 'actual'; valor = $p.v.id } } }
        $mejor = $null; $max = 0
        foreach ($p in $valores) { if ($p.xs.Count -lt 2) { continue }; $k = @($p.xs | Where-Object { $Detecciones[$_] -ceq 'aplicado' }).Count; if ($k -gt $max) { $max = $k; $mejor = $p.v.id } }
        if ($mejor) { return @{ estado = 'a_medias'; valor = $mejor } }
        $ausente = $true
        foreach ($p in $valores) { foreach ($x in $p.xs) { $l = $Lecturas[$x].captura; if ($l -and $l.ContainsKey('valor_existia') -and $l.valor_existia) { $ausente = $false } } }
        @{ estado = $(if ($ausente) { 'sin_configurar' } else { 'otro_valor' }); valor = $null }
    }
}
