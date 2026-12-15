# SPDX-License-Identifier: GPL-3.0-or-later
# Lo que se ve y lo que se lee. Todo texto sale de una clave: estas funciones no aceptan texto suelto.
#
# $App.Pantalla es reemplazable:
#   Ancho                              columnas
#   Escribir {param($texto, $color)}   una línea
#   Leer                               lo que escribió la persona, o $null si ya no hay más entrada
#   Cancelo                            $true si pidió cancelar mientras se trabaja
#   Trabajando {param($si)}            empieza o termina un trabajo que se puede cancelar

function New-Pantalla {
    $redirigida = [Console]::IsInputRedirected; $ancho = 100
    try { if (-not [Console]::IsOutputRedirected) { $ancho = [Math]::Max(40, [Math]::Min(120, [Console]::WindowWidth - 1)) } } catch { $null = $_ }
    @{ Ancho = $ancho
        Escribir = { param($texto, $color) if ($color) { Write-Host $texto -ForegroundColor $color } else { Write-Host $texto } }
        Leer = { [Console]::In.ReadLine() }
        # Esc o Ctrl+C, solo mientras se aplica o se revierte
        Cancelo = {
            if ($redirigida) { return $false }
            while ([Console]::KeyAvailable) {
                $t = [Console]::ReadKey($true)
                if ($t.Key -eq 'Escape' -or ($t.Key -eq 'C' -and $t.Modifiers -band [ConsoleModifiers]::Control)) { return $true }
            }
            $false
        }.GetNewClosure()
        Trabajando = { param($si) if (-not $redirigida) { try { [Console]::TreatControlCAsInput = $si } catch { $null = $_ } } }.GetNewClosure() }
}

# Corta en palabras. Lo que no entra en una línea (una ruta larga) se deja entero
function Split-Linea([string]$Texto, [int]$Ancho) {
    $linea = ''
    foreach ($p in $Texto.Split(' ')) {
        if ($linea -and $linea.Length + 1 + $p.Length -gt $Ancho) { $linea; $linea = $p } elseif ($linea) { $linea += ' ' + $p } else { $linea = $p }
    }
    $linea
}
function Write-Texto($App, [string]$Clave, $Datos = @{}, [string]$Color, [int]$Sangria = 0) {
    $t = Get-Texto $App.Catalogo.Textos $Clave $Datos
    foreach ($l in Split-Linea $t ($App.Pantalla.Ancho - $Sangria)) { & $App.Pantalla.Escribir ((' ' * $Sangria) + $l) $Color }
}
function Write-Vacia($App) { & $App.Pantalla.Escribir '' $null }
# Lo que escribió, sin espacios alrededor. $null: no hay más entrada, y hay que salir
function Read-Respuesta($App, [string]$Clave, $Datos = @{}) {
    Write-Texto $App $Clave $Datos 'Cyan'
    $r = & $App.Pantalla.Leer
    if ($null -eq $r) { $App.Salir = $true; return $null }
    $r.Trim()
}
function Test-Tecla($App, [string]$Respuesta, [string]$Clave) { [string]::Equals($Respuesta, (Get-Texto $App.Catalogo.Textos $Clave), 'OrdinalIgnoreCase') }
function Read-SiNo($App, [string]$Clave, $Datos = @{}) {
    $d = @{ si = (Get-Texto $App.Catalogo.Textos 'ui.tecla.si') }; foreach ($k in $Datos.Keys) { $d[$k] = $Datos[$k] }
    $r = Read-Respuesta $App $Clave $d
    [bool]$r -and (Test-Tecla $App $r 'ui.tecla.si')
}
# Números entre 1 y Maximo separados por espacios o comas, o $null si hay otra cosa
function ConvertTo-Numeros([string]$Respuesta, [int]$Maximo) {
    $n = @()
    foreach ($p in $Respuesta.Split([char[]]' ,', [StringSplitOptions]::RemoveEmptyEntries)) {
        $x = 0; if (-not [int]::TryParse($p, [ref]$x) -or $x -lt 1 -or $x -gt $Maximo) { return $null }
        if ($n -notcontains $x) { $n += $x }
    }
    if ($n.Count) { , $n }
}

# ---------- datos que se muestran ----------
function Format-Tamano($App, [long]$Bytes) { Get-Texto $App.Catalogo.Textos 'ui.formato.mb' @{ n = [Math]::Ceiling($Bytes / 1MB).ToString('N0', [Globalization.CultureInfo]::CurrentCulture) } }
function Format-Fecha([string]$Utc) {
    [DateTime]::Parse($Utc, [Globalization.CultureInfo]::InvariantCulture, [Globalization.DateTimeStyles]::RoundtripKind).ToLocalTime().ToString('g', [Globalization.CultureInfo]::CurrentCulture)
}
function Format-Objetivo($Objetivo) {
    $c = $Objetivo.colmena; if ($Objetivo.destino -ceq 'usuario') { $c = 'HKCU' }
    $t = $c + '\' + $Objetivo.ruta; if ($Objetivo.nombre) { $t += '\' + $Objetivo.nombre }
    $t
}
# Un valor del registro: el de un estado previo o el que escribe un átomo
function Format-Valor($App, $De, [bool]$Existe) {
    if (-not $Existe) { return Get-Texto $App.Catalogo.Textos 'ui.valor.no_existe' }
    if (-not $De.ContainsKey('valor')) { return Get-Texto $App.Catalogo.Textos 'ui.valor.otro' @{ tipo = $De.crudo.tipo; n = $De.crudo.datos.Length / 2 } }
    $v = $De.valor
    if ($v -is [array]) { $v = [string]::Join(' | ', $v) }
    if ([string]$v -ceq '') { return Get-Texto $App.Catalogo.Textos 'ui.valor.vacio' }
    [Convert]::ToString($v, [Globalization.CultureInfo]::InvariantCulture)
}
function Format-Titulo($App, [string]$IdAtomo) {
    $k = "atomo.$IdAtomo.titulo"
    if (Test-Texto $App.Catalogo.Textos $k) { Get-Texto $App.Catalogo.Textos $k } else { Get-Texto $App.Catalogo.Textos 'ui.formato.sin_titulo' @{ id = $IdAtomo } }
}
# El texto de un error de una entrada, con sus datos
function Format-Error($App, $Problema, $Entrada) {
    $mio = $App.Sistema.UsuarioDestino; $u = ''; if ($mio) { $u = $mio.nombre }
    $o = $Entrada.objetivo_resuelto; if ($o -and $o.sid -and (-not $mio -or $o.sid -cne $mio.sid)) { $u = $o.sid }
    $detalle = $Problema.codigo; if ($Problema.mensaje) { $detalle = $Problema.mensaje }
    $objetivo = $Entrada.id_atomo; if ($o) { $objetivo = Format-Objetivo $o }
    Get-Texto $App.Catalogo.Textos ('error.' + $Problema.codigo.ToLowerInvariant()) @{ objetivo = $objetivo; usuario = $u; detalle = $detalle }
}
# Un bloqueo o un aviso del motor. Los tamaños llegan en bytes
function Write-Aviso($App, $Aviso, [string]$Color = 'Yellow') {
    $d = @{}; foreach ($k in $Aviso.datos.Keys) { $d[$k] = $Aviso.datos[$k]; if ('libre', 'necesario' -ccontains $k) { $d[$k] = Format-Tamano $App $d[$k] } }
    Write-Texto $App $Aviso.clave $d $Color
}
