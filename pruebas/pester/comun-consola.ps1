# Lo que comparten las pruebas que manejan la consola con teclado simulado. Se carga después de comun.ps1
$catalogo = Open-Catalogo "$Repo\catalogo"
# Marcas que no pueden salir de otro lado: todo lo que no quede entre ellas es un texto suelto en el código
$abre = [string][char]0x27E6; $cierra = [string][char]0x27E7
function Get-Marcado($Textos) {
    $r = New-Object 'Collections.Generic.Dictionary[string,object]' ([StringComparer]::Ordinal)
    foreach ($k in $Textos.Keys) {
        $t = $Textos[$k]
        if ($t -is [string]) { $r[$k] = $abre + $t + $cierra; continue }
        $f = @{}; foreach ($x in $t.formas.Keys) { $f[$x] = $abre + $t.formas[$x] + $cierra }; $r[$k] = @{ variable = $t.variable; formas = $f }
    }
    , $r
}
# Teclas, en orden: un nombre (Abajo, Espacio...), una letra o una clave ui.tecla.*. Un bloque hace algo por
# fuera y no cuenta como tecla. La pantalla es enorme para que no se corte ningún texto, salvo que se pida otra
$Nombres = 'Arriba', 'Abajo', 'Derecha', 'Izquierda', 'RePag', 'AvPag', 'Inicio', 'Fin', 'Espacio', 'Enter', 'Esc', 'Otra', 'Tamano'
function New-PantallaPrueba($Teclas, $Textos, [int]$Ancho = 3000, [int]$Alto = 200) {
    $p = @{ Salida = New-Object Collections.ArrayList; Cuadros = New-Object Collections.ArrayList; Cola = New-Object Collections.Queue (, [object[]]@($Teclas)); Medida = @{ Ancho = $Ancho; Alto = $Alto }; Abierta = 0; Pausas = 0 }
    $nombres = $Nombres
    $p.EsConsola = { $true }; $p.Pausa = { $p.Pausas++ }.GetNewClosure(); $p.Vaciar = { }; $p.HayTecla = { $false }
    $p.Abrir = { $p.Abierta++ }.GetNewClosure(); $p.Cerrar = { $p.Abierta-- }.GetNewClosure()
    $p.Escribir = { param($texto, $color) [void]$p.Salida.Add($texto) }.GetNewClosure()
    $p.Tamano = { $p.Medida }.GetNewClosure()
    $p.Dibujar = { param($lineas) $l = @($lineas | ForEach-Object { [string]$_.t }); [void]$p.Cuadros.Add($l); foreach ($x in $l) { if (-not $p.Salida.Contains($x)) { [void]$p.Salida.Add($x) } } }.GetNewClosure()
    $p.LeerTecla = {
        while ($p.Cola.Count) {
            $x = $p.Cola.Dequeue()
            if ($x -is [scriptblock]) { [void](& $x); continue }
            if ($nombres -ccontains $x) { return @{ nombre = $x; letra = '' } }
            if ($Textos.ContainsKey([string]$x)) { $x = $Textos[[string]$x] }
            return @{ nombre = 'Letra'; letra = [string]$x }
        }
    }.GetNewClosure()
    $p.Cancelo = { $false }
    $p
}
# Las filas de la lista principal con todo visible, y las opciones en el orden en que aparecen
function Get-FilasCatalogo($C) {
    $m = @{}; foreach ($a in $C.Atomos) { $m[$a.id] = $null }
    foreach ($t in (New-Arbol $C.Temas $C.Caracteristicas $C.PorId $m @{}).Temas) { $t.nodos }
}
function Get-Opciones($C) { foreach ($n in Get-FilasCatalogo $C) { if ($n.clase -cne 'conjunto') { foreach ($x in $n.partes) { $x } } } }
# Las teclas que marcan cada nodo, desde la lista plegada, y la dejan plegada: una opción o "clase:id"
function Get-Marcar($Ids, $C = $catalogo) {
    $filas = @(Get-FilasCatalogo $C)
    foreach ($x in $Ids) {
        $i = 0; while ($i -lt $filas.Count -and "$($filas[$i].clase):$($filas[$i].id)" -cne $x -and ($filas[$i].clase -ceq 'conjunto' -or $filas[$i].partes -cnotcontains $x)) { $i++ }
        if ($i -eq $filas.Count) { throw $x }
        'Inicio'; for ($n = 0; $n -lt $i; $n++) { 'Abajo' }
        if ($filas[$i].clase -ceq 'opcion' -or $x.Contains(':')) { 'Espacio'; continue }
        'Derecha'; for ($n = 0; $n -le [array]::IndexOf($filas[$i].partes, $x); $n++) { 'Abajo' }; 'Espacio'; 'Izquierda'; 'Izquierda'
    }
}
# Un catálogo de prueba: una opción suelta, un conjunto (la tercera opción de los dos primeros grupos) y los grupos que se
# pidan. En cada grupo, la primera y la segunda se excluyen, la tercera tiene riesgo medio y la última es irreversible
function New-CatalogoGrupos([int]$Grupos = 2, [int]$PorGrupo = 4) {
    $c = $catalogo.Clone(); $c.PorId = @{}; $c.Textos = New-Object 'Collections.Generic.Dictionary[string,object]' $catalogo.Textos
    $base = [OptimizerRebuild.Json]::Compacto($catalogo.PorId['reg-5b2f19fafab8081a']); $atomos = New-Object Collections.ArrayList; $car = New-Object Collections.ArrayList
    $temas = @(@{ id = 'tema'; orden = [long]1 }); $c.Textos['tema.tema.titulo'] = 'Tema'
    $nueva = {
        param($id, $tema)
        $a = [OptimizerRebuild.Json]::Leer($base); $a.id = 'reg-' + $atomos.Count.ToString('x16'); $a.objetivo.ruta = "Software\Prueba\$tema"; $a.objetivo.nombre = $id
        [void]$atomos.Add($a); $c.PorId[$a.id] = $a; [void]$car.Add(@{ id = $id; tema = $tema; aplicacion = 'todos_o_ninguno'; atomos = @($a.id) })
        $c.Textos["atomo.$($a.id).titulo"] = "Cambio $id"; $c.Textos["caracteristica.$id.titulo"] = "Opción $id"; $c.Textos["caracteristica.$id.descripcion"] = "Descripción de $id."
        $a
    }
    [void](& $nueva 'suelta' 'tema')
    for ($g = 1; $g -le $Grupos; $g++) {
        $temas += @{ id = "g$g"; orden = [long](10 + $g); padre = 'tema' }; $c.Textos["tema.g$g.titulo"] = "Grupo $g"; $c.Textos["tema.g$g.descripcion"] = "Descripción del grupo $g."
        $de = @(for ($n = 1; $n -le $PorGrupo; $n++) { & $nueva "g$g.$($n.ToString('d2'))" "g$g" })
        $de[0].relaciones.conflictos = @($de[1].id); $de[1].relaciones.conflictos = @($de[0].id)
        $de[2].efectos.riesgo = 'medio'; $c.Textos["atomo.$($de[2].id).riesgo"] = "riesgo de g$g"
        $x = $de[-1]; $x.reversion.reversibilidad = 'irreversible'; $x.reversion.motivo = 'efecto_fuera_del_equipo'; $x.reversion.estrategia = 'ninguna'
    }
    [void]$car.Add(@{ id = 'junto'; tema = 'tema'; aplicacion = 'todos_o_ninguno'; atomos = @($c.PorId.Keys | Where-Object { $i = [Convert]::ToInt32($_.Substring(4), 16); $i -eq 3 -or $i -eq 3 + $PorGrupo }) })
    $c.Textos['caracteristica.junto.titulo'] = 'Conjunto'; $c.Textos['caracteristica.junto.descripcion'] = 'Descripción del conjunto.'
    $c.Temas = $temas; $c.Atomos = $atomos.ToArray(); $c.Caracteristicas = $car.ToArray(); $c
}
$orden = @(Get-Opciones $catalogo)
# Solo lo que tienen los átomos del catálogo: sus claves, con un valor distinto del que escribe
function New-RegistroCatalogo {
    $r = New-Object OptimizerRebuild.RegistroSimulado; $r.Sembrar("HKU\$Sid\Software"); $n = 0
    foreach ($a in $catalogo.Atomos) { $n++; if ($n % 2) { $r.SembrarValor("HKU\$Sid\$($a.objetivo.ruta)", $a.objetivo.nombre, 4, '07000000') } }
    $r
}
function Invoke-Consola($Teclas, $Sistema, $Catalogo1 = $catalogo, $Sesion) {
    $c = $Catalogo1.Clone(); $c.Textos = Get-Marcado $Catalogo1.Textos
    if (-not $Sesion) { $Sesion = Open-Sesion $Sistema }
    $p = New-PantallaPrueba $Teclas $c.Textos; $app = New-App $c $Sistema $Sesion $p
    [void](Start-Consola $app)
    @{ app = $app; texto = ($p.Salida -join "`n"); quedan = $p.Cola.Count }
}
# Lo que queda después de sacar, de adentro hacia afuera, todo lo que salió de una clave
function Get-Suelto([string]$Texto) {
    do { $antes = $Texto; $Texto = [regex]::Replace($Texto, "$abre[^$abre$cierra]*$cierra", '') } while ($Texto -cne $antes)
    $Texto.Trim()
}
function Test-Muestra([string]$Texto, [string]$Clave) {
    $formas = @($catalogo.Textos[$Clave]); if ($formas[0] -isnot [string]) { $formas = @($formas[0].formas.Values) }
    foreach ($t in $formas) {
        # La pantalla corta en renglones: se compara con cualquier espacio
        $faltan = @([regex]::Split($t, '\{[a-z_]+\}') | Where-Object { $_.Trim() } | Where-Object { $Texto -notmatch ([regex]::Escape($_.Trim()) -replace '(\\ )+', '\s+') })
        if (-not $faltan.Count) { return $true }
    }
    $false
}
$colores = 'apariencia.oscuro-aplicaciones', 'apariencia.oscuro-windows', 'apariencia.sin-transparencias'
$todas = @(Get-Marcar $orden)
$aplicar = 'ui.tecla.aplicar', 'ui.tecla.confirmar', 'Enter'
# El respaldo más nuevo y todos sus cambios ya vienen marcados
$revertir = 'ui.tecla.revertir', 'Enter', 'Enter', 'ui.tecla.confirmar', 'Enter'
