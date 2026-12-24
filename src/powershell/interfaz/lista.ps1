# SPDX-License-Identifier: GPL-3.0-or-later
# La lista y la página que se manejan con teclas (RF-15). Tres capas: Get-Paso dice qué cambia con una
# tecla y Get-Cuadro cómo se ve, las dos sin tocar la consola; Show-Vista las une con la pantalla.
#
# Vista   Cabecera    líneas fijas de arriba
#         Filas       una lista: @{ titulo } es un encabezado; con id, también alerta, estado y color. Con partes (más
#                     filas, cada una con padre) se despliega. opcion: el id que se marca, si no es el de la fila. marca: va
#                     al final del título y no se corta
#         Arbol       si hay grupos, el de arbol.ps1. Una fila con nodo se marca según sus partes
#         Detalle     id -> líneas del panel de la fila del cursor. Las que faltan las da DetalleDe {param($App, $Fila)}
#                     Si no entran, la última línea es la que tiene fin
#         Completo    {param($App, $Fila)} -> líneas de la página de detalle. Sin él, las del panel
#         Lineas      en lugar de Filas, una página de texto que se desplaza
#         Acciones    clave ui.tecla.* -> acción. Enter: la acción de esa tecla, si tiene
#         Pie         @{ clave; datos }, una por tecla
#         Marcar      {param($App, $Eleccion, $Fila)} -> @{ Eleccion; Avisos }. Sin él se marca sin más
#         Destino     {param($App, $Fila, $Eleccion)} -> lo que va a quedar, en una columna al final. Con él, sin casilla
#         AlertaDe    {param($App, $Fila, $Eleccion)} -> la alerta de la fila con esa elección, si cambia con ella
#         AnchoDestino {param($App, $Eleccion)} -> lo más largo que va a decir Al aplicar con esa elección
#         Columnas    @{ titulo; estado; destino }: los nombres de las columnas, en un renglón arriba de la lista
#         Valores     con filas que traen valores (cada uno @{ id; titulo; estado; valor }): Enter los despliega debajo, en la
#                     misma lista. Elegido {param($App, $Fila, $Eleccion)} dice si un valor es el elegido; ElegirValor
#                     {param($App, $Eleccion, $Fila)} -> @{ Eleccion; Avisos }; PieValores, el pie mientras están abiertos
#         Todos       si se puede marcar todo junto
#         Palabra     se confirma escribiéndola entera, en lugar de con una tecla
#         Lista       lo último que devolvió Get-Lista
# Estado  Cursor (id de la fila), Tope (primera línea a la vista), Eleccion (ids marcados), Abiertos (ids de las filas
#         desplegadas), Desplegado (la fila con los valores abiertos), Avisos, Accion, Escrito (lo escrito de la Palabra)
# Línea   @{ t = texto; c = color; s = sangría }
# Tecla   @{ nombre; letra }: Arriba, Abajo, Derecha, Izquierda, RePag, AvPag, Inicio, Fin, Espacio, Enter, Esc, Letra u Otra

$script:AnchoMinimo = 60
$script:AltoMinimo = 20

# Un dato del registro puede traer caracteres de control, que la consola tomaría como órdenes: van como espacios
function New-Linea($App, [string]$Clave, $Datos = @{}, [string]$Color, [int]$Sangria = 0) {
    @{ t = ((Get-Texto $App.Catalogo.Textos $Clave $Datos) -replace '[\x00-\x1f\x7f-\x9f]', ' '); c = $Color; s = $Sangria }
}
function New-Estado($Eleccion = @()) { @{ Cursor = $null; Tope = 0; Eleccion = @($Eleccion); Abiertos = @(); Desplegado = $null; Avisos = @(); Accion = ''; Escrito = '' } }

# Corta en renglones por palabras. Una palabra más larga que el renglón (una ruta) se parte
function Split-Linea([string]$Texto, [int]$Ancho) {
    $linea = ''
    foreach ($p in $Texto.Split(' ')) {
        if ($linea -and $linea.Length + 1 + $p.Length -gt $Ancho) { $linea; $linea = $p } elseif ($linea) { $linea += ' ' + $p } else { $linea = $p }
        while ($linea.Length -gt $Ancho) { $linea.Substring(0, $Ancho); $linea = $linea.Substring($Ancho) }
    }
    $linea
}
function Split-Lineas($Lineas, [int]$Ancho) {
    foreach ($l in $Lineas) { foreach ($x in Split-Linea $l.t ($Ancho - $l.s)) { @{ t = (' ' * $l.s) + $x; c = $l.c } } }
}
function Get-Recortado([string]$Texto, [int]$Ancho, [string]$Recorte) {
    if ($Texto.Length -le $Ancho) { return $Texto }
    $Texto.Substring(0, [Math]::Max(0, $Ancho - $Recorte.Length)).TrimEnd() + $Recorte
}

# ---------- qué cambia con una tecla ----------
# Lo que se ve de una vista: @{ Filas; Elegibles; Indice; titulo, alerta y estado: el más largo }. Queda guardado en la
# vista, porque con cientos de filas rehacerlo en cada tecla se nota
function Get-Lista($Vista, $Estado, [int]$Ancho) {
    $de = $Vista.Filas; $clave = ''; if ($Vista.Lineas) { $de = $Vista.Lineas; $clave = "$Ancho" } elseif ($Vista.Arbol) { $clave = [string]::Join("`n", [string[]]@($Estado.Abiertos)) }
    if ($Vista.Valores) { $clave += "`n=$($Estado.Desplegado)" }
    $l = $Vista.Lista; if ($l -and $l.Clave -ceq $clave -and [object]::ReferenceEquals($l.De, $de)) { return $l }
    $filas = New-Object Collections.ArrayList; $hay = New-Object Collections.ArrayList; $indice = @{}
    $l = @{ De = $de; Clave = $clave; Filas = $filas; Elegibles = $hay; Indice = $indice; titulo = 0; alerta = 0; estado = 0; estado_opcion = 0 }
    if ($Vista.Lineas) { foreach ($x in Split-Lineas $de $Ancho) { [void]$filas.Add($x) }; $Vista.Lista = $l; return $l }
    foreach ($f in $de) {
        $todas = @($f); if ($f.partes -and $Estado.Abiertos -ccontains $f.id) { $todas += $f.partes }
        foreach ($x in $todas) {
            if ($x.id) { $indice[$x.id] = $filas.Count; [void]$hay.Add($filas.Count) }; [void]$filas.Add($x)
            # Los valores abiertos van debajo de su fila, y mientras están abiertos el cursor se mueve solo entre ellos
            if ($x.valores -and $Vista.Valores -and $x.id -ceq $Estado.Desplegado) {
                $hay.Clear(); foreach ($v in $x.valores) { $indice[$v.id] = $filas.Count; [void]$hay.Add($filas.Count); [void]$filas.Add($v) }; $l.Abierta = $x
            }
        }
    }
    if ($Estado.Desplegado -and -not $l.Abierta) { $hay.Clear(); foreach ($i in 0..($filas.Count - 1)) { if ($filas[$i].id) { [void]$hay.Add($i) } } }
    foreach ($x in $filas) {
        if (-not $x.id) { continue }
        # Un valor abierto pide lugar para su título (con la marca de elegido); sus notas pueden usar el de Al aplicar
        if ($x.valor_de) { $n = $x.titulo.Length + 6 + [int]$x.sangria; if ($n -gt $l.titulo) { $l.titulo = $n }; continue }
        $n = $x.titulo.Length + ([string]$x.marca).Length; if ($x.padre) { $n += 2 }; if ($n -gt $l.titulo) { $l.titulo = $n }
        if ($x.alerta -and $x.alerta.Length -gt $l.alerta) { $l.alerta = $x.alerta.Length }
        if ($x.estado -and $x.estado.Length -gt $l.estado) { $l.estado = $x.estado.Length }
        if ($x.estado -and -not $x.nodo -and $x.estado.Length -gt $l.estado_opcion) { $l.estado_opcion = $x.estado.Length }
    }
    $Vista.Lista = $l; $l
}

# El cursor en una fila que existe y a la vista, con su encabezado si entra
function Get-Encuadre($Estado, $Lista, [int]$Alto) {
    $e = $Estado.Clone(); $filas = $Lista.Filas; $f = -1; if ($e.Cursor -and $Lista.Indice.ContainsKey($e.Cursor)) { $f = $Lista.Indice[$e.Cursor] }
    # Si la parte ya no está, en su grupo
    if ($f -lt 0 -and $e.Cursor) { $g = $e.Cursor.Split('/')[0]; if ($Lista.Indice.ContainsKey($g)) { $f = $Lista.Indice[$g]; $e.Cursor = $g } }
    if ($f -lt 0 -and $Lista.Elegibles.Count) { $f = $Lista.Elegibles[0]; $e.Cursor = $filas[$f].id }
    if ($f -ge 0) {
        $arriba = $f; while ($arriba -gt 0 -and -not $filas[$arriba - 1].id -and $f - $arriba + 1 -lt $Alto) { $arriba-- }
        if ($e.Tope -gt $arriba) { $e.Tope = $arriba }
        if ($e.Tope -lt $f - $Alto + 1) { $e.Tope = $f - $Alto + 1 }
    }
    $e.Tope = [Math]::Max(0, [Math]::Min($e.Tope, $filas.Count - $Alto))
    $e
}

# Estado + tecla -> estado nuevo. No toca nada más. Lista: la de Get-Lista
function Get-Paso($App, $Estado, $Tecla, $Vista, $Lista, [int]$Alto) {
    $e = Get-Encuadre $Estado $Lista $Alto; $e.Avisos = @(); $e.Accion = ''
    $hay = $Lista.Elegibles; $n = $Tecla.nombre; $salto = [Math]::Max(1, $Alto - 1); $fila = $null; $f = -1
    if ($hay.Count) { $f = $Lista.Indice[$e.Cursor]; $fila = $Lista.Filas[$f] }
    if ('Arriba', 'Abajo', 'RePag', 'AvPag', 'Inicio', 'Fin' -ccontains $n) {
        if (-not $fila) {
            $e.Tope += @{ Arriba = -1; Abajo = 1; RePag = - $salto; AvPag = $salto; Inicio = - $Lista.Filas.Count; Fin = $Lista.Filas.Count }[$n]
            return Get-Encuadre $e $Lista $Alto
        }
        $i = $hay.IndexOf($f); $u = $hay.Count - 1
        switch -CaseSensitive ($n) {
            'Arriba' { $i-- }
            'Abajo' { $i++ }
            'Inicio' { $i = 0 }
            'Fin' { $i = $u }
            # Una pantalla, o la fila de al lado si no hay ninguna tan cerca
            'RePag' { $i--; while ($i -gt 0 -and $hay[$i - 1] -ge $f - $salto) { $i-- } }
            'AvPag' { $i++; while ($i -lt $u -and $hay[$i + 1] -le $f + $salto) { $i++ } }
        }
        $e.Cursor = $Lista.Filas[$hay[[Math]::Max(0, [Math]::Min($u, $i))]].id
        return Get-Encuadre $e $Lista $Alto
    }
    # Valores abiertos: Espacio elige, Enter o Esc cierran y el cursor vuelve a su fila
    if ($e.Desplegado -and $Lista.Abierta) {
        if ('Enter', 'Esc' -ccontains $n) { $e.Cursor = $e.Desplegado; $e.Desplegado = $null; return $e }
        if ($n -ceq 'Espacio' -and $fila.valor_de) { $m = & $Vista.ElegirValor $App $e.Eleccion $fila; $e.Eleccion = @($m.Eleccion); $e.Avisos = @($m.Avisos); return $e }
        $e.Avisos = @(@{ clave = 'ui.aviso.tecla'; datos = @{} }); return $e
    }
    # Espacio sobre un desplegable cerrado lo abre, como Enter: no elige a ciegas (en un interruptor, cambia de valor)
    if (($n -ceq 'Enter' -or ($n -ceq 'Espacio' -and @($fila.valores).Count -gt 2)) -and $Vista.Valores -and $fila.valores) {
        # Abre con el cursor en el valor elegido; si no hay, en el que tiene ahora
        $e.Desplegado = $fila.id; $v = @($fila.valores | Where-Object { & $Vista.Elegido $App $_ $e.Eleccion })
        if (-not $v.Count) { $v = @($fila.valores | Where-Object { $_.actual }) }; if (-not $v.Count) { $v = @($fila.valores) }
        $e.Cursor = $v[0].id; $ultima = $f + $fila.valores.Count; $e.Tope = [Math]::Max($e.Tope, $ultima - $Alto + 1)
        return $e
    }
    if ('Derecha', 'Izquierda' -ccontains $n -and $Vista.Arbol -and $fila) {
        $abierta = $e.Abiertos -ccontains $fila.id
        if ($n -ceq 'Izquierda') {
            if ($fila.padre) { $e.Cursor = $fila.padre; return Get-Encuadre $e $Lista $Alto }
            if ($abierta) { $e.Abiertos = @($e.Abiertos | Where-Object { $_ -cne $fila.id }) }
        }
        elseif ($fila.partes -and -not $abierta) {
            # Sube lo necesario para que se vean las partes
            $e.Abiertos = @($e.Abiertos) + @($fila.id); $ultima = $f + [Math]::Min($fila.partes.Count, $Alto - 1)
            $e.Tope = [Math]::Max($e.Tope, $ultima - $Alto + 1)
        }
        return $e
    }
    if ($n -ceq 'Esc') { $e.Accion = 'volver'; return $e }
    if ($n -ceq 'Enter' -and $Vista.Enter) { $e.Accion = $Vista.Enter; return $e }
    if ($n -ceq 'Espacio' -and $fila) {
        if ($Vista.Marcar) { $m = & $Vista.Marcar $App $e.Eleccion $fila; $e.Eleccion = @($m.Eleccion); $e.Avisos = @($m.Avisos) }
        elseif ($e.Eleccion -ccontains $e.Cursor) { $e.Eleccion = @($e.Eleccion | Where-Object { $_ -cne $e.Cursor }) }
        else { $e.Eleccion = @($e.Eleccion) + @($e.Cursor) }
        return $e
    }
    if ($n -ceq 'Letra' -and $Vista.Palabra) {
        # Se confirma escribiendo la palabra entera; una letra que no sigue la palabra empieza de nuevo
        $w = [string]$e.Escrito + $Tecla.letra
        if (-not $Vista.Palabra.StartsWith($w, [StringComparison]::OrdinalIgnoreCase)) { $w = $Tecla.letra; if (-not $Vista.Palabra.StartsWith($w, [StringComparison]::OrdinalIgnoreCase)) { $w = '' } }
        $e.Escrito = $w
        if ([string]::Equals($w, $Vista.Palabra, 'OrdinalIgnoreCase')) { $e.Accion = 'confirmar' }
        if ($w) { return $e }
    }
    elseif ($n -ceq 'Letra') {
        if ($Vista.Todos -and (Test-Tecla $App $Tecla.letra 'ui.tecla.todos')) {
            $ids = @($hay | ForEach-Object { $Lista.Filas[$_].id }); if ($e.Eleccion.Count -eq $ids.Count) { $ids = @() }
            $e.Eleccion = $ids; return $e
        }
        if ($Vista.Acciones) { foreach ($k in $Vista.Acciones.Keys) { if (Test-Tecla $App $Tecla.letra $k) { $e.Accion = $Vista.Acciones[$k]; return $e } } }
    }
    $e.Avisos = @(@{ clave = 'ui.aviso.tecla'; datos = @{} })
    $e
}

# ---------- cómo se ve ----------
# Marcadas: las de Estado.Eleccion, como conjunto
function Get-Renglon($App, $Vista, $Fila, $Estado, $Marcadas, $Anchos, $Marcas, [string]$Recorte) {
    if (-not $Fila.id) { return @{ t = (Get-Recortado $Fila.titulo $Anchos.todo $Recorte); c = 'Cyan' } }
    if ($Fila.valor_de) {
        # Un valor abierto: debajo del título de su fila, con (•) si es el elegido; sus notas siguen en Ahora y pueden ocupar
        # el lugar de Al aplicar, que un valor no usa
        $aca = $Fila.id -ceq $Estado.Cursor; $si = [bool](& $Vista.Elegido $App $Fila $Estado.Eleccion); $c = $null; if ($si) { $c = 'Green' }
        $radio = $Marcas.no_elegido; if ($si) { $radio = $Marcas.elegido }
        $cursor = $Marcas.cursor; if (-not $aca) { $cursor = ' ' * $cursor.Length }
        $mas = 2 + [int]$Fila.sangria; $largo = $Anchos.titulo - $mas; $signo = ''; if ($Vista.Arbol) { $signo = '  ' }
        # Un valor no tiene alerta: su nombre puede usar también ese lugar
        if ($Anchos.alerta) { $largo += $Anchos.alerta + 2 }
        $t = $cursor + ' ' + $signo + (' ' * ($Marcas.si.Length + 1 + $mas)) + (Get-Recortado ($radio + ' ' + $Fila.titulo) $largo $Recorte).PadRight($largo)
        $t += '  ' + (Get-Recortado ([string]$Fila.estado) ($Anchos.estado + 3 + $Anchos.destino) $Recorte)
        return @{ t = $t.TrimEnd(); c = $c; i = $aca }
    }
    $id = $Fila.id; if ($Fila.opcion) { $id = $Fila.opcion }
    $aca = $Fila.id -ceq $Estado.Cursor; $marca = $Marcas.no; $c = $Fila.color; $dice = $Fila.estado; $signo = ''
    if ($Fila.nodo) {
        $como = Get-EstadoNodo $Vista.Arbol $Fila.nodo $Marcadas; $n = 0; foreach ($x in $Fila.nodo.partes) { if ($Marcadas.Contains($x)) { $n++ } }
        if ($como -cne 'nada') { $c = 'Green'; $marca = $Marcas.parte; if ($como -ceq 'completo') { $marca = $Marcas.si } }
        $dice = Get-Cuenta $App $Fila.nodo $n
    }
    elseif ($Marcadas.Contains($id)) { $marca = $Marcas.si; $c = 'Green' }
    $destino = ''; if ($Vista.Destino) { $destino = [string](& $Vista.Destino $App $Fila $Estado.Eleccion); if ($destino) { $c = 'Green' } elseif (-not $Fila.nodo) { $c = $Fila.color } }
    # La alerta puede depender de lo elegido; sin ella, la fila no lleva su color
    $alerta = [string]$Fila.alerta; if ($Vista.AlertaDe -and -not $Fila.nodo) { $alerta = [string](& $Vista.AlertaDe $App $Fila $Estado.Eleccion); if (-not $alerta -and $c -ceq $Fila.color) { $c = $null } }
    if ($Vista.Arbol) { $signo = '  '; if ($Fila.partes) { $signo = $Marcas.plegado; if ($Estado.Abiertos -ccontains $Fila.id) { $signo = $Marcas.desplegado }; $signo += ' ' } elseif ($Fila.padre) { $signo = '    ' } }
    if ($Vista.Actual) { $ya = ' ' * $Marcas.ya.aplicada.Length; if ($Fila.actual) { $ya = $Marcas.ya[$Fila.actual] }; $marca += ' ' + $ya }
    $cursor = $Marcas.cursor; if (-not $aca) { $cursor = ' ' * $cursor.Length }
    $largo = $Anchos.titulo; if ($Fila.padre) { $largo -= 2 }
    # Con Destino, la casilla queda solo en los grupos, que se marcan enteros o en parte; en el resto, el lugar vacío
    if ($Vista.Destino -and -not $Fila.nodo) { $marca = ' ' * $Marcas.si.Length }; $marca += ' '
    # La marca del título (▾) va siempre, aunque el título se corte
    $m = [string]$Fila.marca; $t = $cursor + ' ' + $signo + $marca + ((Get-Recortado $Fila.titulo ($largo - $m.Length) $Recorte) + $m).PadRight($largo)
    if ($Anchos.alerta) { $t += '  ' + (Get-Recortado $alerta $Anchos.alerta $Recorte).PadRight($Anchos.alerta) }
    # La cuenta de un grupo puede seguir en el lugar de Al aplicar, que un grupo no usa
    $cabe = $Anchos.estado; if ($Vista.Destino -and $Fila.nodo) { $cabe += 3 + $Anchos.destino }
    $e = Get-Recortado ([string]$dice) $cabe $Recorte; if ($destino) { $e = $e.PadRight($Anchos.estado) + '   ' + (Get-Recortado $destino $Anchos.destino $Recorte) }
    $t += '  ' + $e
    @{ t = $t.TrimEnd(); c = $c; i = $aca }
}
# Las marcas de lo que ya está aplicado, del mismo ancho. Sin una fuente que tenga ✓ y ◐, las de ASCII
function Get-MarcasActual($App) {
    $t = $App.Catalogo.Textos; $fin = '_ascii'; if ($App.Pantalla.Simbolos) { $fin = '' }
    $a = Get-Texto $t "ui.marca.aplicada$fin"; $p = Get-Texto $t "ui.marca.aplicada_parte$fin"; $n = [Math]::Max($a.Length, $p.Length)
    @{ aplicada = $a.PadRight($n); parte = $p.PadRight($n) }
}
# Cuántas partes de un grupo están marcadas y cuántas aplicadas
function Get-Cuenta($App, $Nodo, [int]$Marcadas) { Get-Texto $App.Catalogo.Textos 'ui.grupo.cuenta' @{ marcadas = $Marcadas; n = $Nodo.partes.Count; aplicadas = $Nodo.aplicadas } }
function Get-DetalleDe($App, $Vista, $Lista, $Id) {
    if (-not $Id) { return }
    if (-not $Vista.Detalle.ContainsKey($Id) -and $Vista.DetalleDe) { $Vista.Detalle[$Id] = @(& $Vista.DetalleDe $App $Lista.Filas[$Lista.Indice[$Id]]) }
    $Vista.Detalle[$Id]
}

# Las teclas que valen, en los renglones que hagan falta. Antes: una clave más, al principio
function Get-Pie($App, $Vista, $Estado, [int]$Ancho, [string]$Antes) {
    $todas = @($Vista.Pie); if ($Estado.Desplegado -and $Vista.PieValores) { $todas = @($Vista.PieValores) }; if ($Antes) { $todas = @(New-Pie $Antes) + $todas }; $actual = ''
    foreach ($p in $todas) {
        # La cantidad de marcadas se cuenta al dibujar
        $d = @{ n = $Estado.Eleccion.Count }; foreach ($k in $p.datos.Keys) { $d[$k] = $p.datos[$k] }
        $x = Get-Texto $App.Catalogo.Textos $p.clave $d
        if (-not $actual) { $actual = $x } elseif ($actual.Length + 3 + $x.Length -le $Ancho) { $actual += '   ' + $x } else { @{ t = $actual; c = 'Cyan' }; $actual = $x }
    }
    @{ t = $actual; c = 'Cyan' }
}
# Todos los renglones de la pantalla: @{ Lineas (@{ t; c; i = cursor }); Lista; Alto; Estado; Chica }
function Get-Cuadro($App, $Vista, $Estado, [int]$Ancho, [int]$Alto) {
    $t = $App.Catalogo.Textos; $recorte = Get-Texto $t 'ui.marca.recorte'; $raya = Get-Texto $t 'ui.marca.raya'
    if ($Ancho -lt $script:AnchoMinimo -or $Alto -lt $script:AltoMinimo) {
        $l = @(Split-Lineas @(New-Linea $App 'ui.aviso.ventana_chica' @{ ancho = $script:AnchoMinimo + 1; alto = $script:AltoMinimo } 'Yellow') ([Math]::Max(1, $Ancho)))
        while ($l.Count -lt $Alto) { $l += @{ t = '' } }
        return @{ Lineas = @($l | Select-Object -First $Alto); Estado = $Estado; Chica = $true }
    }
    $cabeza = @($Vista.Cabecera | ForEach-Object { @{ t = (Get-Recortado $_.t $Ancho $recorte); c = $_.c } })
    $pie = @(Get-Pie $App $Vista $Estado $Ancho)
    $avisos = @(Split-Lineas @($Estado.Avisos | ForEach-Object { New-Linea $App $_.clave $_.datos 'Yellow' }) $Ancho)
    # Si no entran todos, se ve el principio: son lo que pasó con la última tecla
    $avisos = @($avisos | Select-Object -First 2); while ($avisos.Count -lt 2) { $avisos += @{ t = '' } }

    $queda = $Alto - $cabeza.Count - 1 - $avisos.Count - $pie.Count; $panel = 0
    if ($Vista.Detalle) { $queda--; $panel = [Math]::Min(12, [int][Math]::Floor($queda * 0.45)); $queda -= $panel }
    $lista = Get-Lista $Vista $Estado $Ancho; $filas = $lista.Filas
    if ($Vista.Lineas) {
        if ($filas.Count -gt $queda) { $pie = @(Get-Pie $App $Vista $Estado $Ancho 'ui.pie.desplazar'); $queda = $Alto - $cabeza.Count - 1 - $avisos.Count - $pie.Count }
    }
    $columnas = $null; if ($Vista.Columnas -and -not $Vista.Lineas) { $queda-- }
    $e = Get-Encuadre $Estado $lista $queda

    $cuerpo = @(for ($i = $e.Tope; $i -lt $filas.Count -and $i -lt $e.Tope + $queda; $i++) { $filas[$i] })
    if (-not $Vista.Lineas) {
        $marcas = @{}; foreach ($k in 'cursor', 'si', 'no') { $marcas[$k] = Get-Texto $t "ui.marca.$k" }
        if ($Vista.Arbol) { foreach ($k in 'parte', 'plegado', 'desplegado') { $marcas[$k] = Get-Texto $t "ui.marca.$k" } }
        if ($Vista.Valores) { foreach ($k in 'elegido', 'no_elegido') { $marcas[$k] = Get-Texto $t "ui.marca.$k" } }
        # Todas del mismo ancho, para que los títulos queden en columna
        $mayor = 0; foreach ($k in 'si', 'no', 'parte') { if ($marcas[$k] -and $marcas[$k].Length -gt $mayor) { $mayor = $marcas[$k].Length } }
        foreach ($k in 'si', 'no', 'parte') { if ($marcas[$k]) { $marcas[$k] = $marcas[$k].PadRight($mayor) } }
        $fijo = $marcas.cursor.Length + $marcas.si.Length + 4; if ($Vista.Destino) { $fijo += 3 }
        if ($Vista.Arbol) { $fijo += 2 }
        if ($Vista.Actual) { $marcas.ya = Get-MarcasActual $App; $fijo += $marcas.ya.aplicada.Length + 1 }
        $w = @{ todo = $Ancho; alerta = $lista.alerta; estado = $lista.estado; destino = 0 }
        if ($Vista.Destino) {
            # Con Al aplicar (ADR 0024) el título tiene prioridad: Ahora toma lo que piden las opciones (la cuenta de un grupo
            # sigue en el lugar de Al aplicar, que un grupo no usa), Al aplicar guarda 15 (→ y Desactivadas) y se queda con lo
            # que sobre. La alerta no se achica: el aviso de lo irreversible va entero (P-46)
            $w.estado = [Math]::Max($lista.estado_opcion, 1); $w.destino = 15
            # Lo elegido con una etiqueta más larga (Predeterminada, La elige cada persona) agranda Al aplicar: no se corta
            if ($Vista.AnchoDestino) { $w.destino = [Math]::Max(15, [int](& $Vista.AnchoDestino $App $e.Eleccion)) }
            $libre = $Ancho - $fijo - $w.estado - $w.destino; if ($w.alerta) { $libre -= $w.alerta + 2 }
            foreach ($k in 'estado', 'destino') { $quita = [Math]::Max(0, [Math]::Min(24 - $libre, $w[$k] - @{ estado = 11; destino = 9 }[$k])); $w[$k] -= $quita; $libre += $quita }
            $w.titulo = [Math]::Max(1, [Math]::Min($libre, $lista.titulo)); $w.destino += [Math]::Max(0, $libre - $w.titulo)
        }
        else {
            $libre = $Ancho - $fijo - $w.estado; if ($w.alerta) { $libre -= $w.alerta + 2 }
            # En una ventana angosta se achica todo, no solo el título
            foreach ($k in 'alerta', 'estado') { $quita = [Math]::Max(0, [Math]::Min(24 - $libre, $w[$k] - 9)); $w[$k] -= $quita; $libre += $quita }
            $w.titulo = [Math]::Min($libre, $lista.titulo)
        }
        $marcadas = New-Conjunto $e.Eleccion
        $cuerpo = @(foreach ($f in $cuerpo) { Get-Renglon $App $Vista $f $e $marcadas $w $marcas $recorte })
        if ($Vista.Columnas) {
            $k = $Vista.Columnas; $sangria = ' ' * ($marcas.cursor.Length + 1 + $marcas.si.Length + 1 + $(if ($Vista.Arbol) { 2 } else { 0 }))
            $x = $sangria + (Get-Recortado $k.titulo $w.titulo $recorte).PadRight($w.titulo); if ($w.alerta) { $x += '  ' + ''.PadRight($w.alerta) }
            $x += '  ' + (Get-Recortado $k.estado $w.estado $recorte).PadRight($w.estado) + '   ' + (Get-Recortado $k.destino $w.destino $recorte)
            $columnas = @{ t = $x.TrimEnd(); c = 'DarkGray' }
        }
    }
    while ($cuerpo.Count -lt $queda) { $cuerpo += @{ t = '' } }
    if ($columnas) { $cuerpo = @($columnas) + $cuerpo }

    $tramo = ''
    if ($filas.Count -gt $queda) { $tramo = ' ' + (Get-Texto $t 'ui.formato.tramo' @{ desde = $e.Tope + 1; hasta = [Math]::Min($filas.Count, $e.Tope + $queda); total = $filas.Count }) }
    $largo = [Math]::Max(0, $Ancho - $tramo.Length)
    $l = $cabeza + @(@{ t = ($raya * $largo) + $tramo; c = 'DarkGray' }) + $cuerpo
    if ($Vista.Detalle) {
        $de = @(Get-DetalleDe $App $Vista $lista $e.Cursor); $d = @(Split-Lineas $de $Ancho)
        if ($d.Count -gt $panel) {
            $ultima = @($de | Where-Object { $_.fin }); if (-not $ultima.Count) { $ultima = @(New-Linea $App 'ui.aviso.hay_mas' @{ tecla = (Get-Texto $t 'ui.tecla.detalle') } 'Yellow') }
            $d = @($d | Select-Object -First ($panel - 1)) + @(Split-Lineas $ultima $Ancho | Select-Object -First 1)
        }
        while ($d.Count -lt $panel) { $d += @{ t = '' } }
        $l += @(@{ t = $raya * $Ancho; c = 'DarkGray' }) + $d
    }
    @{ Lineas = $l + $avisos + $pie; Lista = $lista; Ancho = $Ancho; Alto = $queda; Estado = $e; Chica = $false }
}

# ---------- las dos juntas ----------
# Muestra una vista hasta que una tecla pide algo. Devuelve el estado, con Accion
function Show-Vista($App, $Vista, $Estado) {
    # Lo que se apretó antes de ver esta pantalla no cuenta: una tecla mantenida no confirma nada
    & $App.Pantalla.Vaciar
    $c = $null; $reloj = [Diagnostics.Stopwatch]::StartNew()
    while ($true) {
        # Con una tecla mantenida se atienden todas y se dibuja cada tanto, así el cursor no se atrasa
        if ($c -and -not $c.Chica -and $reloj.ElapsedMilliseconds -lt 80 -and (& $App.Pantalla.HayTecla)) { $c.Estado = $Estado; $c.Lista = Get-Lista $Vista $Estado $c.Ancho }
        else {
            $w = & $App.Pantalla.Tamano
            $c = Get-Cuadro $App $Vista $Estado $w.Ancho $w.Alto
            & $App.Pantalla.Dibujar $c.Lineas
            $reloj.Reset(); $reloj.Start()
        }
        $k = & $App.Pantalla.LeerTecla
        if ($null -eq $k) { $App.Salir = $true; $Estado = $c.Estado.Clone(); $Estado.Accion = 'volver'; return $Estado }
        if ($k.nombre -ceq 'Tamano') { continue }
        if ($c.Chica) {
            # Sin ver la lista solo se puede volver
            if ($k.nombre -ceq 'Esc') { $Estado = $Estado.Clone(); $Estado.Accion = 'volver'; return $Estado }
            continue
        }
        $Estado = Get-Paso $App $c.Estado $k $Vista $c.Lista $c.Alto
        if ($Estado.Accion -ceq 'detalle') {
            if ($Vista.Detalle -and $Estado.Cursor) {
                if ($Vista.Completo) { $l = @(& $Vista.Completo $App $c.Lista.Filas[$c.Lista.Indice[$Estado.Cursor]]) } else { $l = Get-DetalleDe $App $Vista $c.Lista $Estado.Cursor }
                [void](Show-Pagina $App 'ui.titulo.detalle' $l); if ($App.Salir) { $Estado.Accion = 'volver'; return $Estado }
            }
            $Estado.Accion = ''; continue
        }
        if ($Estado.Accion) { return $Estado }
    }
}
function New-Cabecera($App, [string]$Titulo, $Datos = @{}) {
    New-Linea $App $Titulo $Datos 'Cyan'
    if ($App.Sistema.Simulado) { New-Linea $App 'ui.simulacion.aviso' @{} 'Magenta' }
}
function New-Pie([string]$Clave, $Datos = @{}) { @{ clave = $Clave; datos = $Datos } }
# Una página de texto. Con Confirmar (@{ clave; datos; palabra }, lo que se pregunta) devuelve $true solo si se apretó
# la tecla de confirmar, o con palabra si se escribió ui.tecla.confirmar_peligro; sin eso, Enter o Esc vuelven
function Show-Pagina($App, [string]$Titulo, $Lineas, $Confirmar) {
    $v = @{ Cabecera = @(New-Cabecera $App $Titulo); Lineas = @($Lineas); Pie = @() }
    if ($Confirmar) {
        $d = @{ tecla = (Get-Texto $App.Catalogo.Textos 'ui.tecla.confirmar') }; foreach ($k in $Confirmar.datos.Keys) { $d[$k] = $Confirmar.datos[$k] }
        # Con algo que no se deshace o que borra datos no alcanza una tecla: se escribe una palabra (P-46)
        if ($Confirmar.palabra) { $v.Palabra = Get-Texto $App.Catalogo.Textos 'ui.tecla.confirmar_peligro'; $d.tecla = $v.Palabra }
        else { $v.Acciones = @{ 'ui.tecla.confirmar' = 'confirmar' } }
        $v.Pie += (New-Pie $Confirmar.clave $d), (New-Pie 'ui.pie.cancelar')
    }
    else { $v.Enter = 'volver'; $v.Pie += New-Pie 'ui.pie.seguir' }
    (Show-Vista $App $v (New-Estado)).Accion -ceq 'confirmar'
}
