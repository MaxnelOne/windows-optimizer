# SPDX-License-Identifier: GPL-3.0-or-later
# Ajustes armados para probar la pantalla de la 0.5 (ADR 0024) en un catálogo chico, y los textos de la pantalla que
# todavía no están en ui.json. El estado lo calcula el motor (Get-EstadoAjuste). Se carga después de comun.ps1.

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
    'ui.pie.elegir_valor' = 'Espacio: elegir   Enter o Esc: cerrar'
    'ui.aviso.valor_actual' = 'Ese valor es el que ya tiene: no hay nada que cambiar.'
    'ui.marca.elegido' = '(•)'
    'ui.marca.no_elegido' = '( )'
}
function Get-IdSimulado([string]$De) { $h = [Security.Cryptography.SHA256]::Create().ComputeHash([Text.Encoding]::UTF8.GetBytes($De)); 'reg-' + -join @($h[0..7] | ForEach-Object { $_.ToString('x2') }) }
# Y los que cambian, porque ya no hay preguntas de Sí o No
$TextosCambiados = [ordered]@{
    'ui.pie.aplicar' = '{tecla}: aplicar ({n} elegidos)'
    'ui.grupo.cuenta' = @{ variable = 'aplicadas'; formas = @{ one = '{marcadas} de {n} elegidas, {aplicadas} aplicada'; other = '{marcadas} de {n} elegidas, {aplicadas} aplicadas' } }
}
function Add-TextosAjustes($Textos) {
    foreach ($k in $TextosAjustes.Keys) { if (-not $Textos.ContainsKey($k)) { $Textos[$k] = $TextosAjustes[$k] } }
    # Las que la pantalla de la 0.5 ya no usa, y se le piden sacar a A
    foreach ($k in 'ui.formato.pregunta', 'ui.pie.leyenda', 'ui.pie.no', 'ui.titulo.valores') { [void]$Textos.Remove($k) }
    # Los valores se abren en la lista: Enter o Esc los cierran (se le pide a A)
    if ($Textos['ui.pie.elegir_valor'] -ceq 'Espacio: elegir   Enter: listo') { $Textos['ui.pie.elegir_valor'] = $TextosAjustes['ui.pie.elegir_valor'] }
    # Solo mientras sigan hablando de Sí
    foreach ($k in $TextosCambiados.Keys) { if (([string]($Textos[$k] | ConvertTo-Json -Compress -Depth 4)).Contains('en Sí')) { $Textos[$k] = $TextosCambiados[$k] } }
}

# Un ajuste por cada opción de un solo átomo de registro REG_DWORD reversible: su valor, más quitarlo («como viene Windows»).
# Las primeras Desplegables suman un tercer valor (el mismo número más uno). Devuelve cuántos armó
function Add-AjustesSimulados($C, [int]$Desplegables = 3, [int]$Maximo = 1000) {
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
