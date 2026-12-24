# SPDX-License-Identifier: GPL-3.0-or-later
# El detalle completo de una opción (RF-20): qué cambia, qué pasa al revertir y de qué fuentes sale. Todo sale del
# catálogo y de lo que ya leyó Update-Estado: acá no se lee el registro.

# id de proyecto -> dirección de su repositorio. Solo se muestra: si el archivo falta o está mal, quedan los ids
function Open-Proyectos([string]$Catalogo) {
    $r = @{}
    try { foreach ($p in [OptimizerRebuild.Json]::Leer([IO.File]::ReadAllText([IO.Path]::Combine($Catalogo, 'datos\proyectos.json'))).proyectos) { $r[$p.id] = [string]$p.repositorio } } catch { $null = $_ }
    $r
}

# Las fuentes de unos cambios, sin repetir: @{ Microsoft; Proyectos; Propias }. Microsoft: @{ documento; identificador;
# referencia; respalda; cambios }, con los números de los cambios que respalda. Proyectos: @{ id; archivos }, y cada
# archivo con sus líneas. Propias: archivos de este programa
function Get-Fuentes($Atomos) {
    $ms = New-Object Collections.ArrayList; $porClave = @{}; $n = 0
    $proyectos = New-Object 'Collections.Generic.SortedDictionary[string,object]' ([StringComparer]::Ordinal)
    $propias = New-Object 'Collections.Generic.SortedDictionary[string,object]' ([StringComparer]::Ordinal)
    foreach ($a in $Atomos) {
        $n++
        foreach ($f in $a.procedencia) {
            if ($f.clase_fuente -ceq 'microsoft') {
                $k = [string]::Join("`n", [string[]]@($f.respalda, $f.documento, $f.identificador, $f.referencia))
                if (-not $porClave.ContainsKey($k)) { $porClave[$k] = @{ documento = $f.documento; identificador = $f.identificador; referencia = $f.referencia; respalda = $f.respalda; cambios = @() }; [void]$ms.Add($porClave[$k]) }
                if ($porClave[$k].cambios -notcontains $n) { $porClave[$k].cambios += $n }
            }
            elseif ($f.clase_fuente -ceq 'proyecto') {
                if (-not $proyectos.ContainsKey($f.proyecto)) { $proyectos[$f.proyecto] = New-Object 'Collections.Generic.SortedDictionary[string,object]' ([StringComparer]::Ordinal) }
                $archivos = $proyectos[$f.proyecto]
                if (-not $archivos.ContainsKey($f.archivo)) { $archivos[$f.archivo] = @{} }
                $archivos[$f.archivo]["$($f.linea.desde)-$($f.linea.hasta)"] = $f.linea
            }
            else { $propias[$f.archivo] = 1 }
        }
    }
    @{ Microsoft = $ms.ToArray(); Proyectos = $proyectos; Propias = $propias }
}

# El renglón corto del panel de abajo. Con fin, queda siempre a la vista. Fuentes: documentos de Microsoft y proyectos
function Get-ResumenOpcion($App, $Atomos) {
    $t = $App.Catalogo.Textos; $f = Get-Fuentes $Atomos
    $l = New-Linea $App 'ui.opcion.resumen' @{ cambios = (Get-Texto $t 'ui.opcion.cambios' @{ n = @($Atomos).Count }); fuentes = (Get-Texto $t 'ui.opcion.fuentes' @{ n = $f.Microsoft.Count + $f.Proyectos.Count + $f.Propias.Count }); tecla = (Get-Texto $t 'ui.tecla.detalle') } 'Cyan'
    $l.fin = $true; $l
}

# El texto, con los números de los cambios a los que se refiere si la opción tiene varios
function Add-Cambios($App, [string]$Texto, $Cambios, [int]$Total) {
    if ($Total -lt 2) { return $Texto }
    Get-Texto $App.Catalogo.Textos 'ui.detalle.de_cambios' @{ texto = $Texto; cambios = [string]::Join(', ', [string[]]@($Cambios)) }
}
# Un valor con su tipo. De uno que no se entiende, Format-Valor ya lo dice
function Format-ValorTipo($App, $De, [bool]$Existe) {
    $v = Format-Valor $App $De $Existe
    if ($Existe -and $De.tipo_dato) { Get-Texto $App.Catalogo.Textos 'ui.valor.con_tipo' @{ valor = $v; tipo = $De.tipo_dato } } else { $v }
}
# De: el título de la opción. Si el único cambio se llama igual, no se repite
function Get-DetalleCambio($App, $Atomo, [int]$N, [int]$Total, [string]$De) {
    $t = $App.Catalogo.Textos; $s = 2; $o = $Atomo.objetivo; $hay = $App.Lecturas[$Atomo.id]; $ilegible = Get-Texto $t 'ui.valor.ilegible'
    $titulo = Format-Titulo $App $Atomo.id
    if ($Total -eq 1 -and $titulo -ceq $De) { $s = 0 }
    else { if ($Total -gt 1) { $titulo = Get-Texto $t 'ui.plan.linea' @{ n = $N; titulo = $titulo } }; New-Linea $App 'ui.detalle.cambio' @{ titulo = $titulo } '' $s }
    # Las acciones de los tipos de la 0.3 se repiten entre tipos (deshabilitar): su texto va por tipo
    $ka = "ui.accion.$($Atomo.accion)"; if ('appx', 'caracteristica_opcional', 'capacidad', 'comando' -ccontains $Atomo.tipo) { $ka = "ui.accion.$($Atomo.tipo).$($Atomo.accion)" }
    New-Linea $App 'ui.detalle.accion' @{ accion = (Get-Texto $t $ka) } '' ($s + 2)
    if ($o.colmena) { New-Linea $App 'ui.detalle.clave' @{ clave = (Format-Objetivo $App @{ colmena = $o.colmena; ruta = $o.ruta }) } '' ($s + 2) }
    if (-not $o.colmena) {
        if ('servicio', 'tarea_programada' -cnotcontains $Atomo.tipo) { New-Linea $App 'ui.detalle.objetivo' @{ objetivo = (Format-Objetivo $App $o $Atomo.tipo) } '' ($s + 2) }
        elseif (Test-EsTarea $o) { New-Linea $App 'ui.detalle.tarea' @{ ruta = $o.carpeta + $o.nombre } '' ($s + 2) } else { New-Linea $App 'ui.detalle.servicio' @{ nombre = $o.nombre } '' ($s + 2) }
        if ($o.por_usuario) { New-Linea $App 'ui.detalle.por_usuario' @{} '' ($s + 2) }
        elseif ($hay.en_ejecucion -and $Atomo.valor -ceq 'deshabilitado') { New-Linea $App 'ui.detalle.sigue' @{} '' ($s + 2) }
        $ahora = $ilegible; if ($hay) { $ahora = Format-Equipo $App $hay } elseif ($App.Detecciones[$Atomo.id] -ceq 'no_aplicable') { $ahora = Get-Texto $t 'ui.valor.no_existe' }
        $queda = Format-Equipo $App $Atomo
    }
    elseif ($Atomo.accion -ceq 'crear_clave') {
        $ahora = $ilegible; if ($hay) { $ahora = Get-Texto $t 'ui.valor.no_existe'; if ($hay.clave_existia) { $ahora = Get-Texto $t 'ui.valor.clave_existe' } }
        $queda = Get-Texto $t 'ui.valor.clave_existe'
    }
    else {
        $nombre = $o.nombre; if (-not $nombre) { $nombre = Get-Texto $t 'ui.valor.predeterminado' }
        New-Linea $App 'ui.detalle.nombre' @{ nombre = $nombre } '' ($s + 2)
        $ahora = $ilegible; if ($hay) { $ahora = Format-ValorTipo $App $hay $hay.valor_existia }
        $queda = Format-ValorTipo $App $Atomo ($Atomo.accion -ceq 'establecer_valor')
    }
    $c = ''; if (-not $hay) { $c = 'Yellow' }
    New-Linea $App 'ui.detalle.ahora' @{ valor = $ahora } $c ($s + 2)
    New-Linea $App 'ui.detalle.queda' @{ valor = $queda } 'Green' ($s + 2)
    if ($App.Detecciones[$Atomo.id] -ceq 'aplicado') { New-Linea $App 'ui.plan.ya_estaba' @{} 'DarkGray' ($s + 2) }
    $m = 'MOTOR'; if ($App.Motivos.ContainsKey($Atomo.id)) { $m = $App.Motivos[$Atomo.id] }
    if ($m) { New-Linea $App 'ui.plan.no_se_aplica' @{ motivo = (Get-Texto $t "ui.filtro.$($m.ToLowerInvariant())") } 'Yellow' ($s + 2) }
}
function Get-DetalleReversion($App, $Atomos) {
    $t = $App.Catalogo.Textos; $total = @($Atomos).Count; $clave = @{ reversible = 'ui.detalle.vuelve'; irreversible = 'ui.opcion.irreversible' }; $color = @{ reversible = ''; irreversible = 'Red' }
    $grupos = New-Object Collections.Specialized.OrderedDictionary; $n = 0
    foreach ($a in $Atomos) { $n++; $r = $a.reversion.reversibilidad; if (-not $clave[$r]) { $r = 'desconocida' } elseif ($r -ceq 'reversible' -and $a.accion -ceq 'crear_clave') { $r = 'clave' } elseif ($r -ceq 'reversible' -and -not $a.objetivo.colmena) { $r = 'estado' }; if (-not $grupos.Contains($r)) { $grupos[$r] = @() }; $grupos[$r] += $n }
    $clave.clave = 'ui.revertir.clave'; $clave.estado = 'ui.detalle.vuelve_estado'; $color.estado = ''; $clave.desconocida = 'ui.opcion.reversion_desconocida'; $color.clave = ''; $color.desconocida = 'Yellow'
    foreach ($r in $grupos.Keys) {
        $texto = Get-Texto $t $clave[$r]; if ($grupos.Count -gt 1) { $texto = Add-Cambios $App $texto $grupos[$r] $total }
        New-Linea $App 'ui.detalle.texto' @{ texto = $texto } $color[$r] 2
    }
}
function Get-DetalleFuentes($App, $Atomos) {
    $t = $App.Catalogo.Textos; $f = Get-Fuentes $Atomos; $total = @($Atomos).Count; $con = @()
    foreach ($como in 'cambio', 'relacionado') {
        # Lo que no se conoce no se da por exacto
        $de = @($f.Microsoft | Where-Object { ($_.respalda -ceq 'cambio') -eq ($como -ceq 'cambio') }); if (-not $de.Count) { continue }
        New-Linea $App "ui.fuente.$como" @{} 'Green' 2
        foreach ($x in $de) {
            $con += $x.cambios; $k = "ui.documento.$($x.documento)"; $doc = $x.documento; if (Test-Texto $t $k) { $doc = Get-Texto $t $k }
            New-Linea $App 'ui.detalle.texto' @{ texto = (Add-Cambios $App (Get-Texto $t 'ui.fuente.documento' @{ documento = $doc; identificador = $x.identificador }) $x.cambios $total) } '' 4
            New-Linea $App 'ui.detalle.texto' @{ texto = $x.referencia } 'DarkGray' 6
        }
    }
    $sin = @(1..$total | Where-Object { $con -notcontains $_ })
    if ($sin.Count) { $texto = Get-Texto $t 'ui.fuente.sin_microsoft'; if ($con.Count) { $texto = Add-Cambios $App $texto $sin $total }; New-Linea $App 'ui.detalle.texto' @{ texto = $texto } 'Yellow' 2 }
    if ($f.Proyectos.Count) { New-Linea $App 'ui.fuente.proyectos' @{} '' 2 }
    foreach ($id in $f.Proyectos.Keys) {
        $de = ''; if ($App.Catalogo.Proyectos) { $de = $App.Catalogo.Proyectos[$id] }
        if ($de) { New-Linea $App 'ui.fuente.proyecto' @{ nombre = $de.TrimEnd('/').Split('/')[-1]; repositorio = $de } '' 4 } else { New-Linea $App 'ui.detalle.texto' @{ texto = $id } '' 4 }
        foreach ($a in $f.Proyectos[$id].Keys) {
            $lineas = @($f.Proyectos[$id][$a].Values | Sort-Object { [long]$_.desde }, { [long]$_.hasta } | ForEach-Object { if ($_.desde -eq $_.hasta) { "$($_.desde)" } else { Get-Texto $t 'ui.fuente.rango' @{ desde = $_.desde.ToString(); hasta = $_.hasta.ToString() } } })
            $cuantas = 2; if ($lineas.Count -eq 1 -and -not $lineas[0].Contains(' ')) { $cuantas = 1 }
            New-Linea $App 'ui.fuente.archivo' @{ n = $cuantas; archivo = $a; lineas = [string]::Join(', ', [string[]]$lineas) } 'DarkGray' 6
        }
    }
    if ($f.Propias.Count) { New-Linea $App 'ui.fuente.propias' @{} '' 2; foreach ($a in $f.Propias.Keys) { New-Linea $App 'ui.detalle.texto' @{ texto = $a } 'DarkGray' 4 } }
}

# La página entera. Van todos los cambios de la opción, también los que no se pueden aplicar en este equipo
function Get-Cabeza($App, [string]$Clave, [string]$Con) {
    if (-not $Con) { return New-Linea $App $Clave @{} 'Cyan' }
    New-Linea $App 'ui.detalle.con_valor' @{ valor = $Con; texto = (Get-Texto $App.Catalogo.Textos $Clave) } 'Cyan'
}
function Get-DetalleCompleto($App, $Fila) {
    if ($Fila.nodo) { return Get-DetalleFila $App $Fila }
    # Parado en un valor abierto: el detalle de su ajuste
    if ($Fila.valor_de) { $Fila = New-FilaOpcion $App $Fila.opcion }
    $atomos = @(foreach ($x in $App.PorCaracteristica[$Fila.opcion].atomos) { $App.Catalogo.PorId[$x] }); $n = 0; $vacia = @{ t = ''; s = 0 }
    Get-DetalleOpcion $App $Fila | Where-Object { -not $_.fin }
    # En un ajuste, lo que cambia y lo que vuelve es del valor descrito, y lo dice (como el panel)
    $con = Get-ValorDescrito $App $Fila.opcion
    $vacia; Get-Cabeza $App 'ui.detalle.cambia' $con
    foreach ($a in $atomos) { $n++; Get-DetalleCambio $App $a $n $atomos.Count (Get-Texto $App.Catalogo.Textos "caracteristica.$($Fila.opcion).titulo") }
    $vacia; New-Linea $App 'ui.detalle.si_no' @{} 'Cyan'; New-Linea $App 'ui.detalle.no' @{} '' 2
    $vacia; Get-Cabeza $App 'ui.detalle.revertir' $con; Get-DetalleReversion $App $atomos
    $vacia; New-Linea $App 'ui.detalle.fuentes' @{} 'Cyan'; Get-DetalleFuentes $App $atomos
}
