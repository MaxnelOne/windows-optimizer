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
$Nombres = 'Arriba', 'Abajo', 'RePag', 'AvPag', 'Inicio', 'Fin', 'Espacio', 'Enter', 'Esc', 'Otra', 'Tamano'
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
# Las características, en el orden de la lista
$orden = @($catalogo.Temas | Sort-Object { [long]$_.orden }, { $_.id } | ForEach-Object { $t = $_.id; $catalogo.Caracteristicas | Where-Object { $_.tema -ceq $t } } | ForEach-Object { $_.id })
# Las teclas que van a cada una y la marcan
function Get-Marcar($Ids) { foreach ($x in $Ids) { $i = [array]::IndexOf($orden, $x); if ($i -lt 0) { throw $x }; 'Inicio'; for ($n = 0; $n -lt $i; $n++) { 'Abajo' }; 'Espacio' } }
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
$todas = @(Get-Marcar $orden[0]) + @($orden | Select-Object -Skip 1 | ForEach-Object { 'Abajo'; 'Espacio' })
$aplicar = 'ui.tecla.aplicar', 'ui.tecla.confirmar', 'Enter'
# El respaldo más nuevo y todos sus cambios ya vienen marcados
$revertir = 'ui.tecla.revertir', 'Enter', 'Enter', 'ui.tecla.confirmar', 'Enter'
