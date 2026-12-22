# Las teclas que hacen falta para marcar algo en la lista principal, calculadas con el árbol que muestra ese equipo: así
# no dependen de cuántas opciones traiga el catálogo. Lo usan las pruebas de la consola, simulada y real, y las de la VM.
# Necesita el módulo del programa cargado
function Get-Nodos($App) { foreach ($t in $App.Arbol.Temas) { $t.nodos } }
# Ids: una opción o "clase:id". Parte de la lista plegada y la deja plegada
function Get-Recorrido($App, $Ids) {
    $filas = @(Get-Nodos $App); $en = 0; 'Inicio'
    foreach ($x in $Ids) {
        $i = 0; while ($i -lt $filas.Count -and "$($filas[$i].clase):$($filas[$i].id)" -cne $x -and ($filas[$i].clase -ceq 'conjunto' -or $filas[$i].partes -cnotcontains $x)) { $i++ }
        if ($i -eq $filas.Count) { throw "no está en la lista: $x" }
        for (; $en -lt $i; $en++) { 'Abajo' }; for (; $en -gt $i; $en--) { 'Arriba' }
        if ($filas[$i].clase -ceq 'opcion' -or $x.Contains(':')) { 'Espacio'; continue }
        'Derecha'; for ($n = 0; $n -le [array]::IndexOf($filas[$i].partes, $x); $n++) { 'Abajo' }; 'Espacio'; 'Izquierda'; 'Izquierda'
    }
}
# Todo lo que se puede marcar a la vez: @{ Ids (para Get-Recorrido); Marcadas; Faltan }. Faltan: las que se excluyen con ellas.
# Como en la lista: un grupo no marca lo que no se deshace ni lo que borra datos, que se marca después una por una
function Get-Todo($App) {
    $m = @(); $ids = @()
    foreach ($n in Get-Nodos $App) { if ($n.clase -cne 'conjunto') { $ids += "$($n.clase):$($n.id)"; $m = @((Switch-Eleccion $App $m $n.clase $n.id).Eleccion) } }
    foreach ($x in $App.Arbol.Visibles) { if (@(Get-SinElegir $App.Arbol @($x) (New-Conjunto $m)).Count) { $ids += $x; $m = @((Switch-Nodo $App.Arbol 'opcion' $x $m).Marcadas) } }
    @{ Ids = $ids; Marcadas = $m; Faltan = @($App.Arbol.Visibles | Where-Object { $m -cnotcontains $_ }) }
}
# Los mismos nombres de tecla, en pasos de Invoke-Teclas
function ConvertTo-Pasos($Teclas) {
    $t = @($Teclas); for ($i = 0; $i -lt $t.Count; $i += $n) { $n = 1; while ($i + $n -lt $t.Count -and $t[$i + $n] -ceq $t[$i]) { $n++ }; "tecla $($t[$i]) $n" }
}
