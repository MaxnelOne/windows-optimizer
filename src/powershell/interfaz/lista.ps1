# SPDX-License-Identifier: GPL-3.0-or-later
# La lista y la página que se manejan con teclas (RF-15). Tres capas: Get-Paso dice qué cambia con una
# tecla y Get-Cuadro cómo se ve, las dos sin tocar la consola; Show-Vista las une con la pantalla.
#
# Vista   Cabecera    líneas fijas de arriba
#         Filas       una lista: @{ titulo } es un encabezado; con id, también alerta, estado y color
#         Detalle     id -> líneas del panel de la fila del cursor
#         Lineas      en lugar de Filas, una página de texto que se desplaza
#         Acciones    clave ui.tecla.* -> acción. Enter: la acción de esa tecla, si tiene
#         Pie         @{ clave; datos }, una por tecla
#         Marcar      {param($App, $Eleccion, $Id)} -> @{ Eleccion; Avisos }. Sin él se marca sin más
#         Todos       si se puede marcar todo junto
# Estado  Cursor (id de la fila), Tope (primera línea a la vista), Eleccion (ids marcados), Avisos, Accion
# Línea   @{ t = texto; c = color; s = sangría }
# Tecla   @{ nombre; letra }: Arriba, Abajo, RePag, AvPag, Inicio, Fin, Espacio, Enter, Esc, Letra u Otra

$script:AnchoMinimo = 60
$script:AltoMinimo = 20

# Un dato del registro puede traer caracteres de control, que la consola tomaría como órdenes: van como espacios
function New-Linea($App, [string]$Clave, $Datos = @{}, [string]$Color, [int]$Sangria = 0) {
    @{ t = ((Get-Texto $App.Catalogo.Textos $Clave $Datos) -replace '[\x00-\x1f\x7f-\x9f]', ' '); c = $Color; s = $Sangria }
}
function New-Estado($Eleccion = @()) { @{ Cursor = $null; Tope = 0; Eleccion = @($Eleccion); Avisos = @(); Accion = '' } }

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
# Posiciones de las filas en las que se puede parar el cursor
function Get-Elegibles($Filas) { for ($i = 0; $i -lt $Filas.Count; $i++) { if ($Filas[$i].id) { $i } } }
function Get-FilaDe($Filas, $Id) { for ($i = 0; $i -lt $Filas.Count; $i++) { if ($Filas[$i].id -and $Filas[$i].id -ceq $Id) { return $i } }; -1 }

# El cursor en una fila que existe y a la vista, con su encabezado si entra
function Get-Encuadre($Estado, $Filas, [int]$Alto) {
    $e = $Estado.Clone(); $f = Get-FilaDe $Filas $e.Cursor
    $primero = @(Get-Elegibles $Filas | Select-Object -First 1)
    if ($f -lt 0 -and $primero.Count) { $f = $primero[0]; $e.Cursor = $Filas[$f].id }
    if ($f -ge 0) {
        $arriba = $f; while ($arriba -gt 0 -and -not $Filas[$arriba - 1].id -and $f - $arriba + 1 -lt $Alto) { $arriba-- }
        if ($e.Tope -gt $arriba) { $e.Tope = $arriba }
        if ($e.Tope -lt $f - $Alto + 1) { $e.Tope = $f - $Alto + 1 }
    }
    $e.Tope = [Math]::Max(0, [Math]::Min($e.Tope, $Filas.Count - $Alto))
    $e
}

# Estado + tecla -> estado nuevo. No toca nada más. Filas: las de la lista, o los renglones de la página
function Get-Paso($App, $Estado, $Tecla, $Vista, $Filas, [int]$Alto) {
    $e = Get-Encuadre $Estado $Filas $Alto; $e.Avisos = @(); $e.Accion = ''
    $hay = @(Get-Elegibles $Filas); $n = $Tecla.nombre; $salto = [Math]::Max(1, $Alto - 1)
    if ('Arriba', 'Abajo', 'RePag', 'AvPag', 'Inicio', 'Fin' -ccontains $n) {
        if (-not $hay.Count) {
            $e.Tope += @{ Arriba = -1; Abajo = 1; RePag = - $salto; AvPag = $salto; Inicio = - $Filas.Count; Fin = $Filas.Count }[$n]
            return Get-Encuadre $e $Filas $Alto
        }
        $f = Get-FilaDe $Filas $e.Cursor; $antes = @($hay | Where-Object { $_ -lt $f }); $despues = @($hay | Where-Object { $_ -gt $f }); $a = $f
        switch -CaseSensitive ($n) {
            'Arriba' { if ($antes.Count) { $a = $antes[-1] } }
            'Abajo' { if ($despues.Count) { $a = $despues[0] } }
            'Inicio' { $a = $hay[0] }
            'Fin' { $a = $hay[-1] }
            # Una pantalla, o la fila de al lado si no hay ninguna tan cerca
            'RePag' { if ($antes.Count) { $cerca = @($antes | Where-Object { $_ -ge $f - $salto }); $a = $antes[-1]; if ($cerca.Count) { $a = $cerca[0] } } }
            'AvPag' { if ($despues.Count) { $cerca = @($despues | Where-Object { $_ -le $f + $salto }); $a = $despues[0]; if ($cerca.Count) { $a = $cerca[-1] } } }
        }
        $e.Cursor = $Filas[$a].id
        return Get-Encuadre $e $Filas $Alto
    }
    if ($n -ceq 'Esc') { $e.Accion = 'volver'; return $e }
    if ($n -ceq 'Enter' -and $Vista.Enter) { $e.Accion = $Vista.Enter; return $e }
    if ($n -ceq 'Espacio' -and $hay.Count) {
        if ($Vista.Marcar) { $m = & $Vista.Marcar $App $e.Eleccion $e.Cursor; $e.Eleccion = @($m.Eleccion); $e.Avisos = @($m.Avisos) }
        elseif ($e.Eleccion -ccontains $e.Cursor) { $e.Eleccion = @($e.Eleccion | Where-Object { $_ -cne $e.Cursor }) }
        else { $e.Eleccion = @($e.Eleccion) + @($e.Cursor) }
        return $e
    }
    if ($n -ceq 'Letra') {
        if ($Vista.Todos -and (Test-Tecla $App $Tecla.letra 'ui.tecla.todos')) {
            $ids = @($hay | ForEach-Object { $Filas[$_].id }); if ($e.Eleccion.Count -eq $ids.Count) { $ids = @() }
            $e.Eleccion = $ids; return $e
        }
        if ($Vista.Acciones) { foreach ($k in $Vista.Acciones.Keys) { if (Test-Tecla $App $Tecla.letra $k) { $e.Accion = $Vista.Acciones[$k]; return $e } } }
    }
    $e.Avisos = @(@{ clave = 'ui.aviso.tecla'; datos = @{} })
    $e
}

# ---------- cómo se ve ----------
function Get-Renglon($Fila, $Estado, $Anchos, $Marcas, [string]$Recorte) {
    if (-not $Fila.id) { return @{ t = (Get-Recortado $Fila.titulo $Anchos.todo $Recorte); c = 'Cyan' } }
    $aca = $Fila.id -ceq $Estado.Cursor; $si = $Estado.Eleccion -ccontains $Fila.id
    $marca = $Marcas.no; $c = $Fila.color; if ($si) { $marca = $Marcas.si; $c = 'Green' }
    $cursor = $Marcas.cursor; if (-not $aca) { $cursor = ' ' * $cursor.Length }
    $t = $cursor + ' ' + $marca + ' ' + (Get-Recortado $Fila.titulo $Anchos.titulo $Recorte).PadRight($Anchos.titulo)
    if ($Anchos.alerta) { $t += '  ' + ([string]$Fila.alerta).PadRight($Anchos.alerta) }
    @{ t = $t + '  ' + $Fila.estado; c = $c; i = $aca }
}
function Get-Mayor($Textos) { $n = 0; foreach ($t in $Textos) { if ($t -and $t.Length -gt $n) { $n = $t.Length } }; $n }

# Las teclas que valen, en los renglones que hagan falta. Antes: una clave más, al principio
function Get-Pie($App, $Vista, $Estado, [int]$Ancho, [string]$Antes) {
    $todas = @($Vista.Pie); if ($Antes) { $todas = @(New-Pie $Antes) + $todas }; $actual = ''
    foreach ($p in $todas) {
        # La cantidad de marcadas se cuenta al dibujar
        $d = @{ n = $Estado.Eleccion.Count }; foreach ($k in $p.datos.Keys) { $d[$k] = $p.datos[$k] }
        $x = Get-Texto $App.Catalogo.Textos $p.clave $d
        if (-not $actual) { $actual = $x } elseif ($actual.Length + 3 + $x.Length -le $Ancho) { $actual += '   ' + $x } else { @{ t = $actual; c = 'Cyan' }; $actual = $x }
    }
    @{ t = $actual; c = 'Cyan' }
}

# Todos los renglones de la pantalla: @{ Lineas (@{ t; c; i = cursor }); Filas; Alto; Estado; Chica }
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
    if ($Vista.Lineas) {
        $filas = @(Split-Lineas $Vista.Lineas $Ancho)
        if ($filas.Count -gt $queda) { $pie = @(Get-Pie $App $Vista $Estado $Ancho 'ui.pie.desplazar'); $queda = $Alto - $cabeza.Count - 1 - $avisos.Count - $pie.Count }
    }
    else { $filas = @($Vista.Filas) }
    $e = Get-Encuadre $Estado $filas $queda

    $cuerpo = @($filas | Select-Object -Skip $e.Tope -First $queda)
    if (-not $Vista.Lineas) {
        $opciones = @(foreach ($f in $filas) { if ($f.id) { $f } })
        $marcas = @{ cursor = (Get-Texto $t 'ui.marca.cursor'); si = (Get-Texto $t 'ui.marca.si'); no = (Get-Texto $t 'ui.marca.no') }; $fijo = $marcas.cursor.Length + $marcas.si.Length + 4
        $w = @{ todo = $Ancho; alerta = (Get-Mayor @(foreach ($f in $opciones) { $f.alerta })); estado = (Get-Mayor @(foreach ($f in $opciones) { $f.estado })) }
        $libre = $Ancho - $fijo - $w.estado; if ($w.alerta) { $libre -= $w.alerta + 2 }
        $w.titulo = [Math]::Min($libre, (Get-Mayor @(foreach ($f in $opciones) { $f.titulo })))
        $cuerpo = @(foreach ($f in $cuerpo) { Get-Renglon $f $e $w $marcas $recorte })
    }
    while ($cuerpo.Count -lt $queda) { $cuerpo += @{ t = '' } }

    $tramo = ''
    if ($filas.Count -gt $queda) { $tramo = ' ' + (Get-Texto $t 'ui.formato.tramo' @{ desde = $e.Tope + 1; hasta = [Math]::Min($filas.Count, $e.Tope + $queda); total = $filas.Count }) }
    $largo = [Math]::Max(0, $Ancho - $tramo.Length)
    $l = $cabeza + @(@{ t = ($raya * $largo) + $tramo; c = 'DarkGray' }) + $cuerpo
    if ($Vista.Detalle) {
        $d = @(); if ($e.Cursor) { $d = @(Split-Lineas $Vista.Detalle[$e.Cursor] $Ancho) }
        if ($d.Count -gt $panel) { $d = @($d | Select-Object -First ($panel - 1)) + @(Split-Lineas @(New-Linea $App 'ui.aviso.hay_mas' @{ tecla = (Get-Texto $t 'ui.tecla.detalle') } 'Yellow') $Ancho | Select-Object -First 1) }
        while ($d.Count -lt $panel) { $d += @{ t = '' } }
        $l += @(@{ t = $raya * $Ancho; c = 'DarkGray' }) + $d
    }
    @{ Lineas = $l + $avisos + $pie; Filas = $filas; Alto = $queda; Estado = $e; Chica = $false }
}

# ---------- las dos juntas ----------
# Muestra una vista hasta que una tecla pide algo. Devuelve el estado, con Accion
function Show-Vista($App, $Vista, $Estado) {
    # Lo que se apretó antes de ver esta pantalla no cuenta: una tecla mantenida no confirma nada
    & $App.Pantalla.Vaciar
    $c = $null; $reloj = [Diagnostics.Stopwatch]::StartNew()
    while ($true) {
        # Con una tecla mantenida se atienden todas y se dibuja cada tanto, así el cursor no se atrasa
        if ($c -and -not $c.Chica -and $reloj.ElapsedMilliseconds -lt 80 -and (& $App.Pantalla.HayTecla)) { $c.Estado = $Estado }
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
        $Estado = Get-Paso $App $c.Estado $k $Vista $c.Filas $c.Alto
        if ($Estado.Accion -ceq 'detalle') {
            if ($Vista.Detalle -and $Estado.Cursor) { [void](Show-Pagina $App 'ui.titulo.detalle' $Vista.Detalle[$Estado.Cursor]); if ($App.Salir) { $Estado.Accion = 'volver'; return $Estado } }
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
# Una página de texto. Con Confirmar (@{ clave; datos }, lo que se pregunta) devuelve $true solo si se apretó
# la tecla de confirmar; sin eso, Enter o Esc vuelven
function Show-Pagina($App, [string]$Titulo, $Lineas, $Confirmar) {
    $v = @{ Cabecera = @(New-Cabecera $App $Titulo); Lineas = @($Lineas); Pie = @() }
    if ($Confirmar) {
        $d = @{ tecla = (Get-Texto $App.Catalogo.Textos 'ui.tecla.confirmar') }; foreach ($k in $Confirmar.datos.Keys) { $d[$k] = $Confirmar.datos[$k] }
        $v.Acciones = @{ 'ui.tecla.confirmar' = 'confirmar' }; $v.Pie += (New-Pie $Confirmar.clave $d), (New-Pie 'ui.pie.cancelar')
    }
    else { $v.Enter = 'volver'; $v.Pie += New-Pie 'ui.pie.seguir' }
    (Show-Vista $App $v (New-Estado)).Accion -ceq 'confirmar'
}
