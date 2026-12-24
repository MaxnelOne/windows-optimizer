# SPDX-License-Identifier: GPL-3.0-or-later
# La consola. $App es una tabla con Catalogo, Sistema, Sesion, Pantalla, Eleccion (ids de características),
# Opciones, Avisos (los de la próxima vez que se vea la lista), Salir y lo que calcula Update-Estado.
# Lo irreversible está siempre a la vista, con un aviso resaltado (P-46): el filtro corre con mostrar_irreversibles.
# Desde la 0.5 (ADR 0024) cada opción con valores es un ajuste: se ve su estado y se elige un valor. En la elección, 'c' es
# el valor de la opción c (sus átomos) y 'c=v' el valor v de su ajuste; lo demás va aparte, como acciones.

function New-App($Catalogo, $Sistema, $Sesion, $Pantalla) {
    $a = @{ Catalogo = $Catalogo; Sistema = $Sistema; Sesion = $Sesion; Pantalla = $Pantalla; Eleccion = @(); Avisos = @(); Opciones = @{ mostrar_irreversibles = $true }; Salir = $false }
    Update-Estado $a
    $a
}

# ---------- estado ----------
# Vuelve a leer el equipo: qué está aplicado, qué se oculta y qué se deshizo por fuera (RF-10)
function Update-Estado($App) {
    $s = $App.Sistema; $sid = ''; if ($s.UsuarioDestino) { $sid = $s.UsuarioDestino.sid }
    $e = $s.Entorno.Clone(); $e.motor_acciones = $script:AccionesMotor; $e.usuario_destino = $sid; $e.proceso = $s.ProcesoSid
    $entradas = @(); $r = @($App.Sesion.Respaldos); for ($i = $r.Count - 1; $i -ge 0; $i--) { $entradas += $r[$i].Doc.entradas }
    Clear-LecturasPaquetes $s.Equipo
    $App.Detecciones = @{}; $App.Lecturas = @{}; $App.Deshechos = @{}; $ultimos = Get-UltimosCambios $entradas; if (-not $App.Entiende) { $App.Entiende = @{} }
    foreach ($a in $App.Catalogo.Atomos) {
        $App.Detecciones[$a.id] = 'desconocido'
        if (-not (Test-Soportado $a) -or (Test-SinUsuario $a $sid)) { continue }
        # Lo leído se guarda para mostrarlo en el detalle. Sin lectura: no se pudo
        $o = Get-ObjetivoResuelto $a $sid; $l = Get-Lectura $s $a $o; $App.Detecciones[$a.id] = $l.deteccion
        if (-not $l.codigo -or $l.deteccion -ceq 'sin_copia_local') { $App.Lecturas[$a.id] = $l.captura }
        if (Test-Deshecho $a.id $o $ultimos $App.Detecciones[$a.id]) { $App.Deshechos[$a.id] = $true }
    }
    $App.Motivos = Get-Motivos $App.Catalogo.Esquemas $App.Catalogo.Atomos $e $App.Opciones $App.Detecciones $App.Entiende
    $App.Visibles = @($App.Catalogo.Caracteristicas | Where-Object { Test-CaracteristicaVisible $_ $App.Motivos })
    $App.PorCaracteristica = @{}; foreach ($c in $App.Catalogo.Caracteristicas) { $App.PorCaracteristica[$c.id] = $c }
    # Los ajustes con dos valores visibles o más; con menos, la opción se ve como acción (ADR 0024 §3)
    $App.Ajustes = @{}
    if ($App.Catalogo.Ajustes) {
        foreach ($k in $App.Catalogo.Ajustes.Keys) {
            $aj = $App.Catalogo.Ajustes[$k]; $r = Get-EstadoAjuste $aj $App.Detecciones $App.Motivos $App.Lecturas; if ($r.estado -ceq 'sin_ajuste') { continue }
            $vis = @(foreach ($v in $aj.valores) { foreach ($x in $v.atomos) { if ($App.Motivos.ContainsKey($x) -and -not $App.Motivos[$x]) { $v; break } } })
            $App.Ajustes[$k] = @{ ajuste = $aj; estado = $r.estado; valor = $r.valor; valores = $vis; opcion = (Get-ValorOpcion $App $k) }
        }
    }
    $App.Arbol = New-Arbol $App.Catalogo.Temas $App.Catalogo.Caracteristicas $App.Catalogo.PorId $App.Motivos $App.Detecciones; $App.Filas = @{}
    $App.Eleccion = @($App.Eleccion | Where-Object { $App.Arbol.Ven.Contains((Split-Token $_)[0]) })
}
function Get-AtomosVisibles($App, $Caracteristica) { foreach ($x in $Caracteristica.atomos) { if ($App.Motivos.ContainsKey($x) -and -not $App.Motivos[$x]) { $App.Catalogo.PorId[$x] } } }
# aplicado, no_aplicado, parcial o desconocido
function Get-EstadoCaracteristica($App, $Caracteristica) {
    $d = @{}; foreach ($x in $Caracteristica.atomos) { if ($App.Motivos.ContainsKey($x) -and -not $App.Motivos[$x]) { $d[[string]$App.Detecciones[$x]] = 1 } }
    if ($d.ContainsKey('desconocido')) { 'desconocido' } elseif ($d.Count -eq 1) { @($d.Keys)[0] } else { 'parcial' }
}
# Un valor elegido entra al plan como una característica de paso, con el tema y el orden de su opción
function Get-PlanDe($App, $Ids) {
    $car = @($App.Catalogo.Caracteristicas)
    foreach ($x in $Ids) { $p = Split-Token $x; if ($p[1]) { $c = $App.PorCaracteristica[$p[0]]; $car += @{ id = $x; tema = $c.tema; orden = $c.orden; aplicacion = $c.aplicacion; recomendacion = $c.recomendacion; atomos = @((Get-Valor $App $p[0] $p[1]).atomos) } } }
    Get-Plan $Ids $App.Catalogo.Temas $car $App.Catalogo.PorId $App.Motivos
}

# ---------- ajustes ----------
function Split-Token([string]$T) { $i = $T.IndexOf('='); if ($i -lt 0) { , @($T, '') } else { , @($T.Substring(0, $i), $T.Substring($i + 1)) } }
function Get-Valor($App, [string]$Id, [string]$Valor) { foreach ($v in $App.Catalogo.Ajustes[$Id].valores) { if ($v.id -ceq $Valor) { return $v } } }
# El valor cuyos átomos son los de la opción (R-AJU-OPCION)
function Get-ValorOpcion($App, [string]$Id) {
    $o = @($App.PorCaracteristica[$Id].atomos)
    foreach ($v in $App.Catalogo.Ajustes[$Id].valores) { $a = @($v.atomos); if ($a.Count -eq $o.Count -and -not @($a | Where-Object { $o -cnotcontains $_ }).Count) { return $v.id } }
}
# La etiqueta del valor en el catálogo (ajuste.<opción>.valor.<id>, que concuerda con el título); en un interruptor sin ella,
# la de su estado en ui.json
function Get-EtiquetaValor($App, [string]$Id, $Valor) {
    $t = $App.Catalogo.Textos; $k = "ajuste.$Id.valor.$($Valor.id)"
    if ($Valor.estado -and -not (Test-Texto $t $k)) { return Get-Texto $t "ui.ajuste.$($Valor.estado)" }
    Get-Texto $t $k
}
# El nombre de la función para un ajuste (U-1); el de la opción para lo demás
function Get-TituloOpcion($App, [string]$Id) { $t = $App.Catalogo.Textos; if ($App.Ajustes[$Id] -and (Test-Texto $t "ajuste.$Id.titulo")) { Get-Texto $t "ajuste.$Id.titulo" } else { Get-Texto $t "caracteristica.$Id.titulo" } }
# Lo que dice la columna Ahora de un ajuste
function Get-AhoraAjuste($App, [string]$Id) {
    $t = $App.Catalogo.Textos; $aj = $App.Ajustes[$Id]
    if ($aj.estado -ceq 'actual') { $v = Get-Valor $App $Id $aj.valor; $x = Get-EtiquetaValor $App $Id $v; if ($v.como_viene_windows) { $x = Get-Texto $t 'ui.formato.como_viene_windows' @{ valor = $x } }; return $x }
    if ($aj.estado -ceq 'a_medias') { return Get-Texto $t 'ui.formato.a_medias' @{ valor = (Get-EtiquetaValor $App $Id (Get-Valor $App $Id $aj.valor)) } }
    Get-Texto $t "ui.ajuste.$($aj.estado)"
}
# Lo que dice la columna Al aplicar: el valor elegido, Hacer para una acción marcada, o nada
# La elección como mapa opción -> token, rehecho una sola vez por cada elección distinta (se usa por cada renglón)
function Get-MapaEleccion($Eleccion) {
    if (-not [object]::ReferenceEquals($script:DestinoDe, $Eleccion)) { $script:DestinoDe = $Eleccion; $script:DestinoMapa = New-Object Collections.Hashtable ([StringComparer]::Ordinal); foreach ($x in $Eleccion) { $script:DestinoMapa[(Split-Token $x)[0]] = $x } }
    $script:DestinoMapa
}
# La alerta de un ajuste en la lista es la de su opción, que es uno solo de sus valores: se ve si ese valor es el elegido, o
# el que tiene ahora cuando no se eligió ninguno. Lo que no se deshace o borra datos se ve siempre (P-46)
function Get-AlertaFila($App, $Fila, $Eleccion) {
    if (-not $Fila.ajuste -or -not $Fila.alerta -or $Fila.peligro -or $Fila.gravedad -ge [array]::IndexOf($script:Alertas, 'efecto_no_vuelve')) { return [string]$Fila.alerta }
    $aj = $App.Ajustes[$Fila.opcion]; $x = (Get-MapaEleccion $Eleccion)[$Fila.opcion]
    if ($null -ne $x) { $v = (Split-Token $x)[1]; if (-not $v) { $v = $aj.opcion } } elseif ($aj.estado -ceq 'actual') { $v = $aj.valor } else { return '' }
    if ($v -ceq $aj.opcion) { return [string]$Fila.alerta }
    ''
}
function Get-Destino($App, $Fila, $Eleccion) {
    if ($Fila.nodo) { return '' }
    $t = $App.Catalogo.Textos; $id = $Fila.opcion
    # Se llama por cada renglón: la elección se pasa a un mapa una sola vez por cada elección distinta
    [void](Get-MapaEleccion $Eleccion)
    foreach ($x in @($script:DestinoMapa[$id])) {
        if ($null -eq $x) { continue }; $p = Split-Token $x
        if (-not $Fila.ajuste) { return Get-Texto $t 'ui.formato.destino' @{ valor = (Get-Texto $t 'ui.ajuste.hacer') } }
        $v = $p[1]; if (-not $v) { $v = $App.Ajustes[$id].opcion }
        return Get-Texto $t 'ui.formato.destino' @{ valor = (Get-EtiquetaValor $App $id (Get-Valor $App $id $v)) }
    }
    ''
}
# Switch-Eleccion deja solo las opciones; los valores elegidos de otras opciones siguen
function Switch-Con($App, $Eleccion, [string]$Clase, [string]$Id) {
    $valores = @($Eleccion | Where-Object { $_.Contains('=') }); $r = Switch-Eleccion $App @($Eleccion | Where-Object { -not $_.Contains('=') }) $Clase $Id
    $r.Eleccion = @($r.Eleccion) + @($valores | Where-Object { $r.Eleccion -cnotcontains (Split-Token $_)[0] })
    # Una opción recién marcada suelta los valores elegidos que chocan con ella (M-01)
    if ($Clase -ceq 'opcion' -and $r.Eleccion -ccontains $Id) { $s = Remove-Choques $App @($r.Eleccion) $Id $true; $r.Eleccion = $s.Eleccion; $r.Avisos = @($r.Avisos) + @($s.Avisos) }
    $r
}
# Los átomos de un token de la elección: los del valor (c=v) o los de la opción (c)
function Get-AtomosToken($App, [string]$Token) {
    $p = Split-Token $Token; if ($p[1]) { return @((Get-Valor $App $p[0] $p[1]).atomos) }
    @($App.PorCaracteristica[$p[0]].atomos)
}
# Cómo se nombra un token en un aviso: la opción, o el ajuste con su valor
function Get-NombreToken($App, [string]$Token) {
    $p = Split-Token $Token; if (-not $p[1]) { return Get-Texto $App.Catalogo.Textos "caracteristica.$($p[0]).titulo" }
    Get-Texto $App.Catalogo.Textos 'ui.formato.ajuste_valor' @{ titulo = (Get-TituloOpcion $App $p[0]); valor = (Get-EtiquetaValor $App $p[0] (Get-Valor $App $p[0] $p[1])) }
}
# Saca de la elección lo que choca (relaciones.conflictos, en cualquiera de los dos sentidos) con el token Nuevo, que ya
# está en ella, y lo avisa. SoloValores: solo mira los valores elegidos (entre opciones ya lo resuelve el árbol)
function Remove-Choques($App, $Eleccion, [string]$Nuevo, [bool]$SoloValores = $false) {
    $mios = New-Conjunto @(Get-AtomosToken $App $Nuevo); $contra = New-Conjunto @(foreach ($a in $mios) { $App.Catalogo.PorId[$a].relaciones.conflictos })
    $cabeza = (Split-Token $Nuevo)[0]; $quedan = @(); $avisos = @()
    foreach ($x in $Eleccion) {
        $h = (Split-Token $x)[0]
        if ($h -ceq $cabeza -or ($SoloValores -and -not $x.Contains('='))) { $quedan += $x; continue }
        $choca = $false; foreach ($b in Get-AtomosToken $App $x) { if ($contra.Contains($b) -or @($App.Catalogo.PorId[$b].relaciones.conflictos | Where-Object { $mios.Contains($_) }).Count) { $choca = $true; break } }
        if ($choca) { $avisos += @{ clave = 'ui.aviso.choque'; datos = @{ nueva = (Get-NombreToken $App $Nuevo); anterior = (Get-NombreToken $App $x) } } } else { $quedan += $x }
    }
    @{ Eleccion = $quedan; Avisos = $avisos }
}
# Elige un valor de un ajuste. Sin: la elección sin esa opción. El de la opción se marca como siempre, con sus exclusiones
function Set-Valor($App, $Sin, [string]$Id, [string]$Valor) {
    if ($Valor -ceq $App.Ajustes[$Id].opcion) { return Switch-Con $App $Sin 'opcion' $Id }
    # Un valor suelta lo elegido que choca con él: una acción u otro valor (M-01)
    Remove-Choques $App (@($Sin) + @("$Id=$Valor")) "$Id=$Valor"
}
# Espacio. En un ajuste: si ya hay un valor elegido, se saca; si no, el otro valor (en un interruptor), o el de la opción
function Switch-Fila($App, $Eleccion, $Fila) {
    if ($Fila.nodo) { return Switch-Con $App $Eleccion $Fila.nodo.clase $Fila.nodo.id }
    $id = $Fila.opcion; $aj = $App.Ajustes[$id]
    if (-not $aj) { return Switch-Con $App $Eleccion 'opcion' $id }
    $sin = @($Eleccion | Where-Object { (Split-Token $_)[0] -cne $id })
    if ($sin.Count -ne @($Eleccion).Count) { return @{ Eleccion = $sin; Avisos = @() } }
    $v = $aj.opcion; if ($aj.estado -ceq 'actual' -and $aj.valor -ceq $v) { $v = @($aj.valores | Where-Object { $_.id -cne $aj.opcion })[0].id }
    Set-Valor $App $sin $id $v
}
# Los valores de un ajuste, para abrirlos debajo de su fila (ADR 0024): cada uno con sus notas (actual · como viene Windows)
function New-FilasValor($App, $Fila) {
    $t = $App.Catalogo.Textos; $aj = $App.Ajustes[$Fila.ajuste]; $sangria = 0; if ($Fila.padre) { $sangria = 2 }
    foreach ($v in $aj.valores) {
        $actual = $aj.estado -ceq 'actual' -and $v.id -ceq $aj.valor
        $notas = @(); if ($actual) { $notas += Get-Texto $t 'ui.ajuste.actual' }; if ($v.como_viene_windows) { $notas += Get-Texto $t 'ui.ajuste.como_viene_windows' }
        @{ id = "$($Fila.id)=$($v.id)"; titulo = (Get-EtiquetaValor $App $Fila.ajuste $v); estado = [string]::Join(' · ', [string[]]$notas); alerta = ''; valor = $v.id; opcion = $Fila.ajuste; valor_de = $Fila.id; actual = $actual; sangria = $sangria }
    }
}
# Lo más largo que dice Al aplicar con esa elección: el largo de cada elegida se calcula una vez; con cientos de elegidas
# solo cuentan las que pasan del lugar de siempre
function Get-AnchoDestino($App, $Eleccion) {
    if ([object]::ReferenceEquals($script:AnchoDe, $Eleccion)) { return $script:Ancho }
    if (-not [object]::ReferenceEquals($script:AnchoApp, $App)) { $script:AnchoApp = $App; $script:AnchoToken = New-Object 'Collections.Generic.Dictionary[string,int]' ([StringComparer]::Ordinal) }
    $t = $App.Catalogo.Textos; $n = 0; $largos = $script:AnchoToken
    foreach ($x in $Eleccion) {
        $k = 0
        if (-not $largos.TryGetValue($x, [ref]$k)) {
            $p = Split-Token $x; $aj = $App.Ajustes[$p[0]]
            $valor = Get-Texto $t 'ui.ajuste.hacer'; if ($aj) { $v = $p[1]; if (-not $v) { $v = $aj.opcion }; $valor = Get-EtiquetaValor $App $p[0] (Get-Valor $App $p[0] $v) }
            $k = (Get-Texto $t 'ui.formato.destino' @{ valor = $valor }).Length; $largos[$x] = $k
        }
        if ($k -gt $n) { $n = $k }
    }
    $script:AnchoDe = $Eleccion; $script:Ancho = $n; $n
}
# El valor elegido de un ajuste: el del token c=v, o el de la opción con el token c
function Get-ValorElegido($App, $Eleccion, [string]$Id) {
    foreach ($x in $Eleccion) { $p = Split-Token $x; if ($p[0] -ceq $Id) { if ($p[1]) { return $p[1] }; return $App.Ajustes[$Id].opcion } }
}
# Espacio sobre un valor abierto: lo elige, o lo saca si ya estaba elegido. El que ya tiene no se elige: no hay nada que cambiar
function Set-ValorDe($App, $Eleccion, $Fila) {
    $id = $Fila.opcion; $aj = $App.Ajustes[$id]; $sin = @($Eleccion | Where-Object { (Split-Token $_)[0] -cne $id })
    if ((Get-ValorElegido $App $Eleccion $id) -ceq $Fila.valor) { return @{ Eleccion = $sin; Avisos = @() } }
    if ($aj.estado -ceq 'actual' -and $Fila.valor -ceq $aj.valor) { return @{ Eleccion = $sin; Avisos = @(@{ clave = 'ui.aviso.valor_actual'; datos = @{} }) } }
    Set-Valor $App $sin $id $Fila.valor
}

# Marca o desmarca un nodo del árbol: @{ Eleccion; Avisos }. Las que se excluyen con la que se acaba de marcar se
# desmarcan; las de un grupo que se excluyen entre sí no se eligen por la persona. Las dos cosas se avisan
function Switch-Eleccion($App, $Eleccion, [string]$Clase, [string]$Id) {
    $t = $App.Catalogo.Textos; $avisos = @()
    $sueltas = @(); if ($Clase -cne 'opcion') { $sueltas = @($App.Arbol.Nodos["$($Clase):$Id"].partes | Where-Object { Get-PeligroOpcion $App $_ }) }
    $r = Switch-Nodo $App.Arbol $Clase $Id $Eleccion $sueltas
    foreach ($x in $r.Desmarcadas) { $avisos += @{ clave = 'ui.aviso.choque'; datos = @{ nueva = (Get-Texto $t "caracteristica.$Id.titulo"); anterior = (Get-Texto $t "caracteristica.$x.titulo") } } }
    if ($r.Elegir.Count) { $avisos += @{ clave = 'ui.aviso.elegir'; datos = @{ opciones = [string]::Join(' | ', [string[]]@($r.Elegir | ForEach-Object { Get-Texto $t "caracteristica.$_.titulo" })) } } }
    # Salvo al desmarcar el grupo, se dice cuáles faltan marcar a mano: también si son todas y no se marcó nada
    $quedan = @($sueltas | Where-Object { $r.Marcadas -cnotcontains $_ }).Count; $partes = $App.Arbol.Nodos["$($Clase):$Id"].partes
    $antes = @($Eleccion | Where-Object { $partes -ccontains $_ }).Count; $despues = @($r.Marcadas | Where-Object { $partes -ccontains $_ }).Count
    if ($quedan -and -not ($antes -and -not $despues)) { $avisos += @{ clave = 'ui.aviso.sueltas'; datos = @{ n = $quedan } } }
    @{ Eleccion = @($r.Marcadas); Avisos = $avisos }
}

# ---------- lista principal ----------# Uno que no se conoce vale como alto (ADR 0008)
function Get-Riesgo($Atomo) { $r = $Atomo.efectos.riesgo; if ('bajo', 'medio' -ccontains $r) { $r } else { 'alto' } }
filter Add-Gravedad([int]$N) { $_.n = $N; $_ }
# irreversible, borra_datos, efecto_no_vuelve o nada (P-46). Los dos últimos se revierten, pero algo no vuelve: lo que la
# persona guardó, o lo que el ajuste hizo mientras estuvo puesto (reversion.no_vuelve, ADR 0022)
function Get-Peligro($App, $Atomo) {
    if ($Atomo.reversion.reversibilidad -ceq 'irreversible' -or $App.Detecciones[$Atomo.id] -ceq 'sin_copia_local') { return 'irreversible' }
    if ($Atomo.reversion.reversibilidad -ceq 'reversible') {
        if ($Atomo.reversion.no_vuelve -ceq 'datos') { return 'borra_datos' }
        if ($Atomo.reversion.no_vuelve -ceq 'efecto') { return 'efecto_no_vuelve' }
    }
    ''
}
# Si una opción tiene algo que no se deshace o que borra datos, entre lo que se ve
function Get-PeligroOpcion($App, [string]$Id) { [bool]@(Get-AtomosVisibles $App $App.PorCaracteristica[$Id] | Where-Object { Get-Peligro $App $_ }).Count }
# Arriba de todo, aparte: lo que no se puede deshacer y lo que borra datos, con sus títulos (P-46). Fijos: ids que no se
# pueden deshacer según lo que se acaba de leer, aunque la lista diga otra cosa
function Get-SeccionPeligro($App, $Atomos, $Fijos = @()) {
    foreach ($k in 'irreversible', 'borra_datos', 'efecto_no_vuelve') {
        $estos = @($Atomos | Where-Object { $p = Get-Peligro $App $_; if ($Fijos -ccontains $_.id) { $p = 'irreversible' }; $p -ceq $k }); if (-not $estos.Count) { continue }
        New-Linea $App "ui.peligro.$k" @{} 'Red'
        $ya = @{}; foreach ($a in $estos) { $x = Format-Titulo $App $a.id; if (-not $ya[$x]) { $ya[$x] = 1; New-Linea $App 'ui.formato.elemento' @{ titulo = $x } 'Red' 2 } }
        @{ t = ''; s = 0 }
    }
}
# Lo que hay que tener a la vista al confirmar un cambio: si se puede deshacer, el riesgo y la advertencia. Fijo: al leer de
# nuevo quedó sin vuelta (estrategia ninguna), aunque el átomo sea reversible
function Get-AvisosCambio($App, $Atomo, [bool]$Fijo = $false) {
    $t = $App.Catalogo.Textos; $k = "atomo.$($Atomo.id)"
    $irr = [array]::IndexOf($script:Alertas, 'irreversible')
    if ($Atomo.reversion.reversibilidad -ceq 'irreversible') { New-Linea $App 'ui.opcion.irreversible' @{} 'Red' 4 | Add-Gravedad $irr }
    # En este equipo no tiene de dónde volver: vuelve solo desde la Tienda (ADR 0021)
    elseif ($App.Detecciones[$Atomo.id] -ceq 'sin_copia_local') { New-Linea $App 'ui.aviso.sin_copia_local' @{ titulo = (Format-Titulo $App $Atomo.id) } 'Red' 4 | Add-Gravedad $irr }
    elseif ($Fijo) { New-Linea $App 'ui.opcion.irreversible' @{} 'Red' 4 | Add-Gravedad $irr }
    if ($Atomo.reversion.reversibilidad -ceq 'desconocida') { New-Linea $App 'ui.opcion.reversion_desconocida' @{} 'Yellow' 4 | Add-Gravedad ([array]::IndexOf($script:Alertas, 'reversion_desconocida')) }
    if (Test-Texto $t "$k.riesgo") {
        $r = Get-Riesgo $Atomo; $c = 'Yellow'; if ($r -ceq 'alto') { $c = 'Red' }; $n = [array]::IndexOf($script:Alertas, "riesgo_$r"); $p = Get-Peligro $App $Atomo; if ($p -and $p -cne 'irreversible') { $c = 'Red'; $n = [array]::IndexOf($script:Alertas, $p) }
        New-Linea $App "ui.riesgo.$r" @{ texto = (Get-Texto $t "$k.riesgo") } $c 4 | Add-Gravedad $n
    }
    if (Test-Texto $t "$k.advertencia") { New-Linea $App 'ui.opcion.advertencia' @{ texto = (Get-Texto $t "$k.advertencia") } 'Yellow' 4 | Add-Gravedad 1 }
}
# De lo menos a lo más grave
$script:Alertas = '', 'advertencia', 'riesgo_bajo', 'riesgo_medio', 'riesgo_alto', 'efecto_no_vuelve', 'borra_datos', 'reversion_desconocida', 'irreversible'
$script:ColorAlerta = @{ riesgo_bajo = 'Yellow'; riesgo_medio = 'Yellow'; riesgo_alto = 'Red'; efecto_no_vuelve = 'Red'; borra_datos = 'Red'; reversion_desconocida = 'Yellow'; irreversible = 'Red' }
# Lo que no se deshace o borra datos lleva una marca delante, no solo el color: en la consola clásica se ve igual, y
# queda aunque la columna se recorte (P-46)
function Get-TextoAlerta($App, [string]$Alerta) {
    $x = Get-Texto $App.Catalogo.Textos "ui.alerta.$Alerta"
    if ('irreversible', 'borra_datos', 'efecto_no_vuelve' -ccontains $Alerta) { $x = (Get-Texto $App.Catalogo.Textos 'ui.marca.peligro') + ' ' + $x }
    $x
}
# La alerta más grave de unos átomos, como posición en la lista de arriba
function Get-Gravedad($App, $Atomos) {
    $t = $App.Catalogo.Textos; $max = 0
    foreach ($a in $Atomos) {
        $n = 0; $k = "atomo.$($a.id)"
        $p = Get-Peligro $App $a
        if ($p -ceq 'irreversible') { $n = [array]::IndexOf($script:Alertas, 'irreversible') } elseif ($a.reversion.reversibilidad -ceq 'desconocida') { $n = [array]::IndexOf($script:Alertas, 'reversion_desconocida') } elseif ($p) { $n = [array]::IndexOf($script:Alertas, $p) }
        elseif (Test-Texto $t "$k.riesgo") { $n = [array]::IndexOf($script:Alertas, "riesgo_$(Get-Riesgo $a)") }
        elseif (Test-Texto $t "$k.advertencia") { $n = 1 }
        if ($n -gt $max) { $max = $n }
    }
    $max
}
# La fila de una opción. Padre: el id de la fila del grupo, si está adentro de uno
function New-FilaOpcion($App, [string]$Id, [string]$Padre) {
    $t = $App.Catalogo.Textos; $f = $App.Filas[$Id]
    if (-not $f) {
        $atomos = @(Get-AtomosVisibles $App $App.PorCaracteristica[$Id]); $estado = Get-EstadoCaracteristica $App $App.PorCaracteristica[$Id]
        $actual = @{ aplicado = 'aplicada'; parcial = 'parte' }[$estado]
        foreach ($a in $atomos) { if ($App.Deshechos[$a.id]) { $estado = 'deshecha' } }
        $n = Get-Gravedad $App $atomos; $alerta = $script:Alertas[$n]
        $f = @{ id = "opcion:$Id"; opcion = $Id; titulo = (Get-TituloOpcion $App $Id); alerta = ''; estado = (Get-Texto $t "ui.estado.$estado"); color = $script:ColorAlerta[$alerta]; gravedad = $n; actual = [string]$actual; peligro = (Get-PeligroOpcion $App $Id) }
        # Un ajuste dice su valor y no si está aplicado; con más de dos valores, lleva la marca del desplegable
        if ($App.Ajustes[$Id]) {
            $f.ajuste = $Id; $f.estado = Get-AhoraAjuste $App $Id; $f.actual = ''
            if ($App.Ajustes[$Id].valores.Count -gt 2) { $f.marca = ' ' + (Get-Texto $t 'ui.marca.desplegable') }
        }
        if ($alerta) { $f.alerta = Get-TextoAlerta $App $alerta }
        $App.Filas[$Id] = $f
    }
    if ($Padre) { $f = $f.Clone(); $f.id = "$Padre/$Id"; $f.padre = $Padre }
    if ($f.ajuste) { $f.valores = @(New-FilasValor $App $f) }
    $f
}
function Get-ClaveNodo($Nodo) { if ($Nodo.clase -ceq 'grupo') { "tema.$($Nodo.id)" } else { "caracteristica.$($Nodo.id)" } }
# La fila de un grupo o un conjunto, con las de sus partes
function New-FilaNodo($App, $Nodo) {
    if ($Nodo.clase -ceq 'opcion') { return New-FilaOpcion $App $Nodo.id }
    $t = $App.Catalogo.Textos; $id = "$($Nodo.clase):$($Nodo.id)"; $partes = @(foreach ($x in $Nodo.partes) { New-FilaOpcion $App $x $id })
    $max = 0; foreach ($p in $partes) { if ($p.gravedad -gt $max) { $max = $p.gravedad } }
    $alerta = $script:Alertas[$max]; $texto = ''; if ($alerta) { $texto = Get-TextoAlerta $App $alerta }
    # Aplicado entero si todas sus partes lo están; en parte si alguna lo está, aunque sea en parte
    $hechas = 0; $alguna = $false; $peligro = $false
    foreach ($p in $partes) { if ($p.actual -ceq 'aplicada') { $hechas++ }; if ($p.actual) { $alguna = $true }; if ($p.peligro) { $peligro = $true } }
    $actual = ''; if ($partes.Count -and $hechas -eq $partes.Count) { $actual = 'aplicada' } elseif ($alguna) { $actual = 'parte' }
    @{ actual = $actual; id = $id; nodo = $Nodo; partes = $partes; titulo = (Get-Texto $t "$(Get-ClaveNodo $Nodo).titulo"); alerta = $texto; color = $script:ColorAlerta[$alerta]; estado = (Get-Cuenta $App $Nodo $Nodo.partes.Count); peligro = $peligro }
}
# El panel de una fila. Los avisos van primero: si no alcanza el lugar, lo que se corta es lo demás
function Get-DetalleFila($App, $Fila) {
    # Un valor abierto: su nombre entero y después lo de su ajuste
    if ($Fila.valor_de) { @{ t = $Fila.titulo; c = 'Cyan'; s = 0 }; return Get-DetalleOpcion $App (New-FilaOpcion $App $Fila.opcion) }
    if ($Fila.nodo) { Get-DetalleNodo $App $Fila } else { Get-DetalleOpcion $App $Fila }
}
function Get-DetalleNodo($App, $Fila) {
    $t = $App.Catalogo.Textos; $n = $Fila.nodo; $mias = New-Conjunto $n.partes; $k = "$(Get-ClaveNodo $n).descripcion"
    @{ t = $Fila.titulo; c = 'Cyan'; s = 0 }
    if ($Fila.alerta) { New-Linea $App 'ui.grupo.alerta' @{ alerta = $Fila.alerta } $Fila.color }
    if ($Fila.peligro) { New-Linea $App 'ui.grupo.sueltas' @{} 'Red' }
    foreach ($x in $n.partes) { if ($mias.Overlaps([string[]]$App.Arbol.Excluye[$x])) { New-Linea $App 'ui.grupo.excluyentes' @{} 'Yellow'; break } }
    if (Test-Texto $t $k) { New-Linea $App $k }
    if ($n.clase -ceq 'conjunto') { New-Linea $App 'ui.grupo.conjunto' @{} 'DarkGray' }
    foreach ($p in $Fila.partes) { New-Linea $App 'ui.formato.elemento' @{ titulo = $p.titulo } 'DarkGray' }
}
function Get-DetalleOpcion($App, $Fila) {
    $t = $App.Catalogo.Textos; $atomos = @(Get-AtomosVisibles $App $App.PorCaracteristica[$Fila.opcion])
    @{ t = $Fila.titulo; c = 'Cyan'; s = 0 }
    # Los valores del ajuste, en su orden
    if ($Fila.ajuste) { $aj = $App.Ajustes[$Fila.opcion]; foreach ($v in $aj.valores) { $x = Get-EtiquetaValor $App $Fila.opcion $v; if ($aj.estado -ceq 'actual' -and $v.id -ceq $aj.valor) { $x += ' · ' + (Get-Texto $t 'ui.ajuste.actual') }; if ($v.como_viene_windows) { $x += ' · ' + (Get-Texto $t 'ui.ajuste.como_viene_windows') }; New-Linea $App 'ui.formato.elemento' @{ titulo = $x } 'DarkGray' } }
    # En un ajuste, la descripción, los avisos y el riesgo son del valor que tiene los átomos de la opción: van debajo de
    # «Con <valor>:», para que no parezcan del otro
    $con = Get-ValorDescrito $App $Fila.opcion
    if ($con) {
        # Los avisos (riesgo, advertencia, lo que no se deshace) dicen también el valor; lo demás va sangrado debajo
        $x = @(Get-DetalleDeValor $App $Fila $atomos); $x[0]
        foreach ($l in @($x | Select-Object -Skip 1)) {
            if ($l.fin) { $l } elseif ('Red', 'Yellow' -ccontains $l.c -and -not [int]$l.s) { $l.t = Get-Texto $t 'ui.detalle.con_valor' @{ valor = $con; texto = $l.t }; $l } else { $l.s = [int]$l.s + 2; $l }
        }
        return
    }
    Get-DetalleDeValor $App $Fila $atomos
}
# La etiqueta del valor que describe la opción de un ajuste (el de sus átomos); nada si no es un ajuste
function Get-ValorDescrito($App, [string]$Id) {
    $aj = $App.Ajustes[$Id]; if (-not $aj) { return }
    Get-EtiquetaValor $App $Id (Get-Valor $App $Id $aj.opcion)
}
# Las líneas del panel que siguen al título. En un ajuste, la primera es la descripción con su valor y las demás van debajo
function Get-DetalleDeValor($App, $Fila, $atomos) {
    $t = $App.Catalogo.Textos; $avisos = @(); $con = Get-ValorDescrito $App $Fila.opcion
    if ($con) { New-Linea $App 'ui.detalle.con_valor' @{ valor = $con; texto = (Get-Texto $t "caracteristica.$($Fila.opcion).descripcion") } }
    Get-SeccionPeligro $App $atomos
    # Lo más grave primero, sin repetir
    foreach ($n in ($script:Alertas.Count - 1)..1) { foreach ($a in $atomos) { foreach ($l in Get-AvisosCambio $App $a) { if ($l.n -eq $n) { $l.s = 0; $avisos += $l } } } }
    $ya = @{}; foreach ($l in $avisos) { if (-not $ya[$l.t]) { $ya[$l.t] = 1; $l } }
    if (@($atomos | Where-Object { $App.Deshechos[$_.id] }).Count) { New-Linea $App 'ui.opcion.deshecha' @{} 'Yellow' }
    if (-not $Fila.ajuste -and (Get-EstadoCaracteristica $App $App.PorCaracteristica[$Fila.opcion]) -ceq 'aplicado') { New-Linea $App 'ui.opcion.ya_aplicada' @{} 'DarkGray' }
    # RF-09: las directivas que la organización puede pisar
    $adm = $App.Sistema.Entorno.administracion; $pisan = @($atomos | ForEach-Object { $_.efectos.directiva.pisable_por })
    if (($adm.dominio -and $pisan -ccontains 'gpo_dominio') -or ($adm.mdm -and $pisan -ccontains 'mdm')) { New-Linea $App 'ui.opcion.pisable' @{} 'Yellow' }
    if (-not $con) { New-Linea $App "caracteristica.$($Fila.opcion).descripcion" }
    $alcance = 'usuario'; if (@($atomos | Where-Object { $_.alcance -cne 'usuario' }).Count) { $alcance = 'sistema' }
    $despues = Get-Requiere @($atomos | ForEach-Object { , @('aplicado', $_.efectos.requiere) })
    New-Linea $App 'ui.opcion.detalle' @{ alcance = (Get-Texto $t "ui.alcance.$alcance"); despues = (Get-Texto $t "ui.despues.$despues") } 'DarkGray'
    $niveles = @($atomos | ForEach-Object { $_.requisitos.ediciones.evidencia.nivel; $_.requisitos.build.evidencia.nivel; $_.requisitos.arquitecturas.evidencia.nivel })
    if ($niveles -ccontains 'desconocido') { New-Linea $App 'ui.opcion.sin_verificar' @{} 'DarkGray' }
    Get-ResumenOpcion $App @(foreach ($x in $App.PorCaracteristica[$Fila.opcion].atomos) { $App.Catalogo.PorId[$x] })
}
function New-VistaPrincipal($App) {
    $t = $App.Catalogo.Textos; $s = $App.Sistema; $e = $s.Entorno; $filas = New-Object Collections.Generic.List[object]
    foreach ($x in $App.Arbol.Temas) {
        $k = "tema.$($x.id).descripcion"; $titulo = Get-Texto $t "tema.$($x.id).titulo"
        if (Test-Texto $t $k) { $titulo = Get-Texto $t 'ui.formato.tema' @{ titulo = $titulo; descripcion = (Get-Texto $t $k) } }
        # Primero los ajustes y los grupos (que se despliegan y pueden tener de los dos), y después las acciones sueltas; el
        # título de las acciones va si hay de las dos (ADR 0024 §5). Lo irreversible de un grupo se ve también en las acciones,
        # sin desplegar nada (P-46), como una opción de un conjunto se ve en los dos lugares
        $filas.Add(@{ titulo = $titulo }); $acciones = New-Object Collections.Generic.List[object]; $grupos = @(); $ya = @{}
        foreach ($n in $x.nodos) { if ($n.clase -ceq 'opcion' -and -not $App.Ajustes[$n.id]) { $acciones.Add((New-FilaNodo $App $n)); $ya[$n.id] = 1 } else { $f = New-FilaNodo $App $n; $grupos += $f; $filas.Add($f) } }
        foreach ($f in $grupos) { foreach ($p in @($f.partes)) { if ($p -and $p.peligro -and -not $ya[$p.opcion]) { $ya[$p.opcion] = 1; $acciones.Add((New-FilaOpcion $App $p.opcion)) } } }
        if ($acciones.Count -and $grupos.Count) { $filas.Add(@{ titulo = (Get-Texto $t 'ui.seccion.acciones') }) }
        foreach ($f in $acciones) { $filas.Add($f) }
    }
    $equipo = @{ edicion = $e.edition_id; build = $e.build; ubr = $e.ubr; arquitectura = $e.arquitectura; usuario = $s.UsuarioDestino.nombre }
    $cabecera = @(New-Cabecera $App 'ui.titulo.programa' @{ version = $s.Motor.version })
    if ($s.Simulado -and $s.Dudoso) { $cabecera += New-Linea $App 'ui.simulacion.dudosa' @{} 'Yellow' }
    if ($s.UsuarioDestino) { $cabecera += New-Linea $App 'ui.inicio.equipo' $equipo 'DarkGray' } else { $cabecera += New-Linea $App 'ui.inicio.equipo_sin_usuario' $equipo 'DarkGray' }
    $v = @{ Actual = $false; Cabecera = $cabecera; Valores = $true; PieValores = @((New-Pie 'ui.pie.mover'), (New-Pie 'ui.pie.elegir_valor'))
        Elegido = { param($App, $Fila, $Eleccion) (Get-ValorElegido $App $Eleccion $Fila.opcion) -ceq $Fila.valor }; ElegirValor = { param($App, $Eleccion, $Fila) Set-ValorDe $App $Eleccion $Fila }
        AlertaDe = { param($App, $Fila, $Eleccion) Get-AlertaFila $App $Fila $Eleccion }
        AnchoDestino = { param($App, $Eleccion) Get-AnchoDestino $App $Eleccion }; Destino = { param($App, $Fila, $Eleccion) Get-Destino $App $Fila $Eleccion }; Columnas = @{ titulo = (Get-Texto $t 'ui.columna.ajuste'); estado = (Get-Texto $t 'ui.columna.ahora'); destino = (Get-Texto $t 'ui.columna.al_aplicar') }; Filas = $filas.ToArray(); Arbol = $App.Arbol; Detalle = @{}; DetalleDe = { param($App, $Fila) Get-DetalleFila $App $Fila }; Completo = { param($App, $Fila) Get-DetalleCompleto $App $Fila }
        Marcar = { param($App, $Eleccion, $Fila) Switch-Fila $App $Eleccion $Fila }
        Acciones = @{ 'ui.tecla.aplicar' = 'aplicar'; 'ui.tecla.revertir' = 'revertir'; 'ui.tecla.detalle' = 'detalle' }
        Pie = @((New-Pie 'ui.pie.mover'), (New-Pie 'ui.pie.desplegar'), (New-Pie 'ui.pie.cambiar'), (New-Pie 'ui.pie.valores'), (New-Pie 'ui.pie.aplicar' @{ tecla = (Get-Texto $t 'ui.tecla.aplicar') }), (New-Pie 'ui.pie.leyenda_ajustes')
            (New-Pie 'ui.pie.detalle' @{ tecla = (Get-Texto $t 'ui.tecla.detalle') }), (New-Pie 'ui.pie.revertir' @{ tecla = (Get-Texto $t 'ui.tecla.revertir') })) }
    $ocultas = @($App.Catalogo.Caracteristicas).Count - $App.Visibles.Count
    if ($ocultas) { $v.Acciones['ui.tecla.ocultas'] = 'ocultas'; $v.Pie += New-Pie 'ui.pie.ocultas' @{ tecla = (Get-Texto $t 'ui.tecla.ocultas'); cantidad = $ocultas } }
    $v.Pie += New-Pie 'ui.pie.salir'
    $v
}# RF-03: lo que no se puede usar acá, con el motivo
function Show-Ocultas($App) {
    $t = $App.Catalogo.Textos; $ids = @($App.Visibles | ForEach-Object { $_.id }); $l = @()
    foreach ($c in $App.Catalogo.Caracteristicas) {
        if ($ids -ccontains $c.id) { continue }
        $m = 'MOTOR'; foreach ($x in $c.atomos) { if ($App.Motivos[$x]) { $m = $App.Motivos[$x]; break } }
        $l += New-Linea $App 'ui.formato.oculta' @{ titulo = (Get-Texto $t "caracteristica.$($c.id).titulo"); motivo = (Get-Texto $t "ui.filtro.$($m.ToLowerInvariant())") } 'DarkGray'
    }
    [void](Show-Pagina $App 'ui.titulo.ocultas' $l)
}

# ---------- trabajar ----------
# Muestra por dónde va. Esc cancela: lo mira el motor después de cada cambio
function Show-Avance($App, $Datos) {
    $l = New-Linea $App 'ui.avance' @{ n = $Datos.posicion + 1; total = $Datos.total; titulo = (Format-Titulo $App $Datos.entrada.id_atomo) }
    $w = & $App.Pantalla.Tamano
    & $App.Pantalla.Dibujar (Get-Cuadro $App @{ Cabecera = @(New-Cabecera $App 'ui.titulo.trabajando'); Lineas = @($l); Pie = @(New-Pie 'ui.pie.cancelar') } (New-Estado) $w.Ancho $w.Alto).Lineas
}
function Get-LineaRequiere($App, $Pares) { New-Linea $App "ui.requiere.$(Get-Requiere $Pares)" }

# ---------- aplicar ----------
function Show-Plan($App) {
    if ($App.Sesion.Bloqueo) { [void](Show-Pagina $App 'ui.titulo.plan' @(Get-LineaAviso $App $App.Sesion.Bloqueo 'Red')); return }
    $p = Get-PlanDe $App $App.Eleccion
    if ($p.conflictos) {
        [void](Show-Pagina $App 'ui.titulo.plan' @($p.conflictos | ForEach-Object { New-Linea $App 'ui.plan.conflicto' @{ uno = (Format-Titulo $App $_[0]); otro = (Format-Titulo $App $_[1]) } 'Red' }))
        return
    }
    $atomos = @($p.orden | ForEach-Object { $App.Catalogo.PorId[$_] })
    $previa = @(New-Entradas $App.Sistema $atomos $App.Opciones); $cambian = @($previa | Where-Object { $_.resultado -ceq 'pendiente' }); $l = @()
    # Lo que no se deshace o borra datos va primero, aparte, y pide escribir la confirmación (P-46)
    # La lista puede ser vieja: lo que al leer de nuevo quedó sin vuelta (estrategia ninguna) cuenta como irreversible
    $fijos = @(for ($i = 0; $i -lt $atomos.Count; $i++) { if ($previa[$i].resultado -ceq 'pendiente' -and $previa[$i].estrategia -ceq 'ninguna') { $atomos[$i].id } })
    $graves = @(for ($i = 0; $i -lt $atomos.Count; $i++) { if ($previa[$i].resultado -ceq 'pendiente' -and ((Get-Peligro $App $atomos[$i]) -or $fijos -ccontains $atomos[$i].id)) { $atomos[$i] } })
    $l += @(Get-SeccionPeligro $App $graves $fijos)
    if ($App.Sistema.UsuarioDestino) { $l += New-Linea $App 'ui.plan.usuario' @{ usuario = $App.Sistema.UsuarioDestino.nombre } }
    if ($cambian.Count) { $l += Get-LineaRequiere $App @($cambian | ForEach-Object { , @('aplicado', $_.requiere) }) } else { $l += New-Linea $App 'ui.plan.nada' @{} 'Yellow' }
    # Agrupado como en la lista: un título cada vez que cambia el grupo
    $temas = @{}; $de = @{}; $dichos = @{}
    foreach ($x in @($App.Eleccion) + $App.Arbol.Visibles) { $p = Split-Token $x; $c = $App.PorCaracteristica[$p[0]]; $ats = $c.atomos; if ($p[1]) { $ats = (Get-Valor $App $p[0] $p[1]).atomos }; foreach ($y in $ats) { if (-not $temas[$y]) { $temas[$y] = $c.tema; $de[$y] = $p[0] } } }
    # Una que se agregó por dependencia va con la que la necesita
    foreach ($a in $atomos) { foreach ($d in $a.relaciones.depende_de) { if (-not $temas[$d]) { $temas[$d] = $temas[$a.id] } } }
    # Cada grupo una sola vez, en el orden en que aparece. Esto es solo cómo se ve: se aplica en el orden del plan
    $por = [ordered]@{}; for ($i = 0; $i -lt $atomos.Count; $i++) { $g = [string]$temas[$atomos[$i].id]; if (-not $por.Contains($g)) { $por[$g] = @() }; $por[$g] += $i }
    $ver = @($por.Values | ForEach-Object { $_ }); $numero = 0
    $con = 0; foreach ($a in $atomos) { if ((Get-Gravedad $App $a) -gt 1 -or $fijos -ccontains $a.id) { $con++ } }
    if ($con) { $l += New-Linea $App 'ui.plan.con_riesgo' @{ n = $con } 'Yellow' }
    $grupo = $null
    foreach ($i in $ver) {
        $numero++; $e = $previa[$i]; $a = $atomos[$i]
        if ($temas[$a.id] -and $temas[$a.id] -cne $grupo) {
            $grupo = $temas[$a.id]; $n = $por[$grupo].Count
            if ($numero -gt 1) { $l += @{ t = ''; s = 0 } }
            $l += New-Linea $App 'ui.plan.grupo' @{ titulo = (Get-Texto $App.Catalogo.Textos "tema.$grupo.titulo"); n = $n } 'White'
        }
        $l += New-Linea $App 'ui.plan.linea' @{ n = $numero; titulo = (Format-Titulo $App $e.id_atomo) } 'Cyan'
        if ($p.arrastrados -ccontains $e.id_atomo) {
            $por = @($atomos | Where-Object { $_.relaciones.depende_de -ccontains $e.id_atomo })[0]
            $l += New-Linea $App 'ui.plan.arrastrado' @{ titulo = (Format-Titulo $App $por.id) } 'Yellow' 4
        }
        if ($e.objetivo_resuelto) { $l += New-Linea $App 'ui.plan.objetivo' @{ objetivo = (Format-Objetivo $App $e.objetivo_resuelto $e.tipo) } 'DarkGray' 4 }
        if ($e.resultado -ceq 'ya_estaba_aplicado') { $l += New-Linea $App 'ui.plan.ya_estaba' @{} 'DarkGray' 4; continue }
        if ($e.resultado -ceq 'omitido') { $l += New-Linea $App 'ui.plan.no_se_aplica' @{ motivo = (Format-Error $App $e.error $e) } 'Yellow' 4; continue }
        $q = $e.estado_previo
        switch -CaseSensitive ($a.accion) {
            'establecer_valor' { $l += New-Linea $App 'ui.plan.cambio' @{ antes = (Format-Valor $App $q $q.valor_existia); despues = (Format-Valor $App $a $true) } '' 4 }
            'eliminar_valor' { $l += New-Linea $App 'ui.plan.borra' @{ antes = (Format-Valor $App $q $true) } '' 4 }
            'crear_clave' { $l += New-Linea $App 'ui.plan.crea' @{} '' 4 }
            default { $l += New-Linea $App 'ui.plan.cambio' @{ antes = (Format-Equipo $App $q); despues = (Format-Equipo $App $a) } '' 4 }
        }
        # Los cambios de una misma opción suelen compartir el aviso: va una vez por opción
        foreach ($x in Get-AvisosCambio $App $a ($fijos -ccontains $a.id)) { $o = $de[$a.id]; if (-not $o) { $o = $a.id }; $k = "$o|$($x.t)"; if (-not $dichos[$k]) { $dichos[$k] = 1; $l += $x } }
    }
    if (-not $cambian.Count) { [void](Show-Pagina $App 'ui.titulo.plan' $l); return }
    $pregunta = New-Pie 'ui.pregunta.aplicar' @{ n = $cambian.Count }; if ($graves.Count) { $pregunta = New-Pie 'ui.pregunta.aplicar_peligro' @{ n = $cambian.Count }; $pregunta.palabra = $true }
    if (-not (Show-Pagina $App 'ui.titulo.plan' $l $pregunta)) { $App.Avisos = @(@{ clave = 'ui.aviso.nada_cambiado'; datos = @{} }); return }

    $avanza = { param($evento, $datos) if ($evento -ceq 'entrada') { Show-Avance $App $datos } }
    # Lo que se confirmó como irreversible; otro que quede sin vuelta mientras se leía la confirmación no se aplica (B-01 de T-018-parte-1)
    $op = $App.Opciones.Clone(); $op.confirmados = @($graves | ForEach-Object { $_.id })
    $r = Invoke-Aplicar $App.Sistema $App.Sesion $atomos $avanza $App.Pantalla.Cancelo $op
    if ($r.causa -ceq 'bloqueo') { [void](Show-Pagina $App 'ui.titulo.resultado' @(Get-LineaAviso $App $r.datos 'Red')); return }
    if ($r.causa) { $App.Avisos = @(@{ clave = 'ui.aviso.nada_cambiado'; datos = @{} }); return }
    if ($r.sin_confirmar -and -not $App.Sesion.Bloqueo) { $App.Sesion.Bloqueo = Get-BloqueoLectura $r.sin_confirmar }
    $App.Eleccion = @(); Update-Estado $App
    [void](Show-Pagina $App 'ui.titulo.resultado' @(Get-Resultado $App $r))
}
function Get-Resultado($App, $R) {
    $entradas = $R.respaldo.Doc.entradas
    foreach ($k in 'aplicado', 'ya_estaba_aplicado', 'fallido', 'omitido') {
        $n = @($entradas | Where-Object { $_.resultado -ceq $k }).Count; if (-not $n) { continue }
        $c = ''; if ($k -ceq 'aplicado') { $c = 'Green' } elseif ($k -ceq 'fallido') { $c = 'Red' }
        New-Linea $App "ui.resultado.$k" @{ n = $n } $c
    }
    foreach ($e in $entradas) { if ($e.estrategia -ceq 'ninguna' -and $e.resultado -ceq 'aplicado') { New-Linea $App 'ui.resultado.irreversible' @{ titulo = (Format-Titulo $App $e.id_atomo) } 'Yellow' 2 } }
    foreach ($e in $entradas) { if ($e.error) { New-Linea $App 'ui.resultado.problema' @{ titulo = (Format-Titulo $App $e.id_atomo); motivo = (Format-Error $App $e.error $e) } 'Yellow' 2 } }
    if ($R.cancelado) { New-Linea $App 'ui.resultado.cancelado' @{} 'Yellow' }
    if ($R.frenado) { New-Linea $App 'ui.resultado.frenado' @{ detalle = $R.frenado } 'Red' }
    if ($R.sin_confirmar) { New-Linea $App 'ui.resultado.sin_confirmar' @{} 'Red'; Get-LineaAviso $App $App.Sesion.Bloqueo 'Red' }
    if (-not $R.guardado) { New-Linea $App 'ui.resultado.sin_guardar' @{} 'Red' }
    Get-LineaRequiere $App @($entradas | ForEach-Object { , @($_.resultado, $_.requiere) })
    if (-not $App.Sesion.Bloqueo -and @($entradas | Where-Object { Test-Revertible $_ }).Count) { New-Linea $App 'ui.resultado.como_revertir' @{ tecla = (Get-Texto $App.Catalogo.Textos 'ui.tecla.revertir') } }
}

# ---------- revertir ----------
# Una lista donde se marca y se sigue con Enter. Devuelve los ids marcados, o nada si la persona vuelve
function Read-Marcados($App, [string]$Titulo, $Filas, $Estado) {
    $t = $App.Catalogo.Textos; $d = @{}; foreach ($f in $Filas) { if ($f.id) { $d[$f.id] = $f.detalle } }
    $v = @{ Cabecera = @(New-Cabecera $App $Titulo); Filas = @($Filas); Detalle = $d; Enter = 'seguir'; Todos = $true; Acciones = @{ 'ui.tecla.detalle' = 'detalle' }
        Pie = @((New-Pie 'ui.pie.mover'), (New-Pie 'ui.pie.marcar'), (New-Pie 'ui.pie.todos' @{ tecla = (Get-Texto $t 'ui.tecla.todos') }), (New-Pie 'ui.pie.detalle' @{ tecla = (Get-Texto $t 'ui.tecla.detalle') }), (New-Pie 'ui.pie.revertir_marcados'), (New-Pie 'ui.pie.volver')) }
    while ($true) {
        $n = Show-Vista $App $v $Estado; foreach ($k in $n.Keys) { $Estado[$k] = $n[$k] }
        if ($Estado.Accion -cne 'seguir') { return }
        if ($Estado.Eleccion.Count) { return $Estado.Eleccion }
        $Estado.Avisos = @(@{ clave = 'ui.aviso.nada_marcado'; datos = @{} })
    }
}
function Show-Respaldos($App) {
    if ($App.Sesion.Bloqueo) { [void](Show-Pagina $App 'ui.titulo.respaldos' @(Get-LineaAviso $App $App.Sesion.Bloqueo 'Red')); return }
    $t = $App.Catalogo.Textos; $estado = New-Estado
    while (-not $App.Salir) {
        $filas = @(foreach ($r in $App.Sesion.Respaldos) {
                $cambios = @($r.Doc.entradas | Where-Object { Test-Revertible $_ })
                $fijos = @($r.Doc.entradas | Where-Object { $_.estrategia -ceq 'ninguna' -and $_.resultado -ceq 'aplicado' }); if (-not $cambios.Count -and -not $fijos.Count) { continue }
                $u = Get-Texto $t 'ui.formato.sin_usuario'; if ($r.Doc.usuario_destino) { $u = $r.Doc.usuario_destino.sid; if ($r.Doc.usuario_destino.nombre) { $u = $r.Doc.usuario_destino.nombre } }
                # Lo que no se puede deshacer se ve igual, aunque no haya nada para marcar
                if (-not $cambios.Count) { @{ titulo = (Get-Texto $t 'ui.respaldo.solo_irreversible' @{ fecha = (Format-Fecha $r.Doc.creado_utc); cambios = [string]::Join(' | ', [string[]]@($fijos | ForEach-Object { Format-Titulo $App $_.id_atomo })) }) }; continue }
                @{ id = $r.Doc.id; titulo = (Get-Texto $t 'ui.respaldo.linea' @{ fecha = (Format-Fecha $r.Doc.creado_utc); usuario = $u }); estado = (Get-Texto $t 'ui.respaldo.cambios' @{ n = $cambios.Count })
                    detalle = @($fijos | ForEach-Object { New-Linea $App 'ui.resultado.irreversible' @{ titulo = (Format-Titulo $App $_.id_atomo) } 'Yellow' }) + @($cambios | ForEach-Object { New-Linea $App 'ui.formato.elemento' @{ titulo = (Format-Titulo $App $_.id_atomo) } }) }
            })
        if (-not $filas.Count) {
            $l = @(New-Linea $App 'ui.aviso.nada_para_revertir'); if ($App.Sistema.Simulado) { $l += New-Linea $App 'ui.simulacion.respaldos' @{} 'Magenta' }
            # Después de revertir lo último no hace falta decirlo
            if ($null -eq $estado.Cursor) { [void](Show-Pagina $App 'ui.titulo.respaldos' $l) }
            return
        }
        # Tampoco si solo queda lo que no se puede deshacer, que ya se vio
        if ($null -ne $estado.Cursor -and -not @($filas | Where-Object { $_.id }).Count) { return }
        # El más nuevo viene marcado: casi siempre es el que se busca
        if ($null -eq $estado.Cursor) { $estado.Eleccion = @($filas | ForEach-Object { $_.id } | Where-Object { $_ } | Select-Object -First 1) }
        $ids = @($filas | ForEach-Object { $_.id }); $estado.Eleccion = @($estado.Eleccion | Where-Object { $ids -ccontains $_ })
        $elegidos = @(Read-Marcados $App 'ui.titulo.respaldos' $filas $estado); if (-not $elegidos.Count) { return }
        Show-Reversion $App @($App.Sesion.Respaldos | Where-Object { $elegidos -ccontains $_.Doc.id })
    }
}
function Show-Reversion($App, $Elegidos) {
    $t = $App.Catalogo.Textos; $orden = @(Get-OrdenReversion $Elegidos @($Elegidos | ForEach-Object { @{ id = $_.Doc.id } }))
    $porId = @{}; $filas = @(foreach ($x in $orden) {
            $e = $x.entrada; $p = $e.estado_previo; $id = "$($x.respaldo.Doc.id) $($e.secuencia)"; $porId[$id] = $x
            $f = @{ id = $id; titulo = (Format-Titulo $App $e.id_atomo); estado = ''; detalle = @(New-Linea $App 'ui.respaldo.del' @{ fecha = (Format-Fecha $x.respaldo.Doc.creado_utc) } 'DarkGray') }
            if (-not (Test-Soportado $e)) { $f.detalle += New-Linea $App 'error.no_soportado_en_motor' @{} 'Yellow'; $f; continue }
            $f.detalle += New-Linea $App 'ui.plan.objetivo' @{ objetivo = (Format-Objetivo $App $e.objetivo_resuelto $e.tipo) } 'DarkGray'
            $antes = Format-Previo $App $p; if ($null -ne $antes) { $f.detalle += New-Linea $App 'ui.revertir.vuelve' @{ valor = $antes } } else { $f.detalle += New-Linea $App 'ui.revertir.clave' }
            $f
        })
    $estado = New-Estado @($filas | ForEach-Object { $_.id })
    while (-not $App.Salir) {
        $ids = @(Read-Marcados $App 'ui.titulo.cambios' $filas $estado); if (-not $ids.Count) { return }
        $marcadas = @($filas | Where-Object { $ids -ccontains $_.id } | ForEach-Object { $porId[$_.id] })
        $l = @(); $atomos = @($marcadas | ForEach-Object { $_.entrada.id_atomo })
        # Al revertir no se arrastran dependencias: se avisa si algo aplicado se queda sin la suya (ADR 0011)
        foreach ($a in $App.Catalogo.Atomos) {
            if ($atomos -ccontains $a.id -or $App.Detecciones[$a.id] -cne 'aplicado') { continue }
            foreach ($d in $a.relaciones.depende_de) { if ($atomos -ccontains $d) { $l += New-Linea $App 'ui.revertir.dependencia' @{ titulo = (Format-Titulo $App $a.id); dependencia = (Format-Titulo $App $d) } 'Yellow' } }
        }
        foreach ($x in $marcadas) { $l += New-Linea $App 'ui.formato.elemento' @{ titulo = (Format-Titulo $App $x.entrada.id_atomo) } }
        if (-not (Show-Pagina $App 'ui.titulo.revertir' $l (New-Pie 'ui.pregunta.revertir' @{ n = $marcadas.Count }))) { $estado.Avisos = @(@{ clave = 'ui.aviso.nada_cambiado'; datos = @{} }); continue }

        $intentos = @(Invoke-ReversionVisible $App $marcadas $false)
        $pisar = @($intentos | Where-Object { $_.intento.error -and $_.intento.error.codigo -ceq 'MODIFICADO_DESPUES' })
        if ($pisar.Count -and -not $App.Sesion.Bloqueo -and -not $App.Salir) {
            $l = @(New-Linea $App 'ui.revertir.modificados' @{ n = $pisar.Count } 'Yellow') + @($pisar | ForEach-Object { Get-LineasPisar $App $_.entrada })
            if (Show-Pagina $App 'ui.titulo.revertir' $l (New-Pie 'ui.pregunta.pisar')) { [void](Invoke-ReversionVisible $App $pisar $true) }
        }
        return
    }
}
# Un valor que cambió otro después: cuál se pierde y cuál vuelve
function Get-LineasPisar($App, $Entrada) {
    New-Linea $App 'ui.formato.elemento' @{ titulo = (Format-Titulo $App $Entrada.id_atomo) }
    $p = $Entrada.estado_previo; $a = (Get-Lectura $App.Sistema $Entrada $Entrada.objetivo_resuelto).captura
    if (-not $a) { return }
    $ahora = Format-Previo $App $a; if ($null -ne $ahora) { New-Linea $App 'ui.plan.cambio' @{ antes = $ahora; despues = (Format-Previo $App $p) } '' 4 }
}
# Revierte, muestra el resultado y devuelve los intentos
function Invoke-ReversionVisible($App, $Orden, [bool]$Confirma) {
    $sel = @{}; foreach ($x in $Orden) { $id = $x.respaldo.Doc.id; $sel[$id] = @($sel[$id] | Where-Object { $_ }) + @($x.entrada.secuencia) }
    $seleccion = @($sel.Keys | ForEach-Object { @{ id = $_; secuencias = $sel[$_] } })
    $avanza = { param($evento, $datos) Show-Avance $App $datos }
    $r = Invoke-Revertir $App.Sistema $App.Sesion $seleccion $Confirma $avanza $App.Pantalla.Cancelo
    if ($r.causa -ceq 'bloqueo') { [void](Show-Pagina $App 'ui.titulo.resultado' @(Get-LineaAviso $App $r.datos 'Red')); return }
    if ($r.causa) { [void](Show-Pagina $App 'ui.titulo.resultado' @(New-Linea $App 'ui.aviso.nada_para_revertir')); return }
    if ($r.sin_confirmar -and -not $App.Sesion.Bloqueo) { $App.Sesion.Bloqueo = Get-BloqueoLectura $r.sin_confirmar }
    Update-Estado $App
    $l = @(); $bien = @($r.intentos | Where-Object { $_.intento.resultado -ceq 'revertido' })
    if ($bien.Count) { $l += New-Linea $App 'ui.resultado.revertido' @{ n = $bien.Count } 'Green' }
    foreach ($x in $r.intentos) { if ($x.intento.error) { $l += New-Linea $App 'ui.resultado.problema' @{ titulo = (Format-Titulo $App $x.entrada.id_atomo); motivo = (Format-Error $App $x.intento.error $x.entrada) } 'Yellow' 2 } }
    $faltan = @($Orden).Count - $r.intentos.Count
    if ($faltan -gt 0) { $l += New-Linea $App 'ui.resultado.sin_revertir' @{ n = $faltan } 'Yellow' }
    if ($r.frenado) { $l += New-Linea $App 'ui.resultado.reversion_frenada' @{ detalle = $r.frenado } 'Red' }
    if ($r.sin_confirmar) { $l += New-Linea $App 'ui.resultado.sin_confirmar' @{} 'Red' }
    if ($App.Sesion.Bloqueo) { $l += Get-LineaAviso $App $App.Sesion.Bloqueo 'Red' }
    foreach ($a in $r.avisos) { $l += Get-LineaAviso $App $a }
    if ($bien.Count) { $l += Get-LineaRequiere $App @($bien | ForEach-Object { , @('aplicado', $_.entrada.requiere) }) }
    [void](Show-Pagina $App 'ui.titulo.resultado' $l)
    $r.intentos
}

# ---------- inicio ----------
# Lo que hay que saber antes de empezar. Nada, si no hay nada fuera de lo común
function Get-AvisosInicio($App) {
    $t = $App.Catalogo.Textos; $adm = $App.Sistema.Entorno.administracion
    if ($App.Sesion.Bloqueo) { Get-LineaAviso $App $App.Sesion.Bloqueo 'Red' }
    if (-not $App.Sistema.UsuarioDestino) { New-Linea $App 'ui.inicio.sin_usuario' @{} 'Yellow' }
    foreach ($r in $App.Sesion.Cerrados) {
        New-Linea $App 'ui.inicio.interrumpida' @{ fecha = (Format-Fecha $r.Doc.creado_utc); tecla = (Get-Texto $t 'ui.tecla.revertir') } 'Yellow'
        foreach ($x in $r.Doc.entradas) {
            if (-not (Test-Revertible $x)) { continue }
            $m = Get-Texto $t 'ui.estado.aplicado'; if ($x.error) { $m = Format-Error $App $x.error $x }
            New-Linea $App 'ui.resultado.problema' @{ titulo = (Format-Titulo $App $x.id_atomo); motivo = $m } '' 2
        }
    }
    foreach ($a in $App.Sesion.Avisos) { Get-LineaAviso $App $a }
    if ($App.Deshechos.Count) { New-Linea $App 'ui.inicio.deshechos' @{ n = $App.Deshechos.Count } 'Yellow' }
    if ($adm.dominio -or $adm.mdm) { New-Linea $App 'ui.inicio.administrado' @{} 'Yellow' }
}
function Start-Consola($App) {
    $l = @(Get-AvisosInicio $App); if ($l.Count) { [void](Show-Pagina $App 'ui.titulo.avisos' $l) }
    $estado = New-Estado
    while (-not $App.Salir) {
        $estado = Show-Vista $App (New-VistaPrincipal $App) $estado
        $App.Eleccion = @($estado.Eleccion); $App.Avisos = @()
        if ($estado.Accion -ceq 'volver') { return }
        switch -CaseSensitive ($estado.Accion) {
            'aplicar' { if ($App.Eleccion.Count) { Show-Plan $App } else { $App.Avisos = @(@{ clave = 'ui.aviso.nada_elegido'; datos = @{} }) } }
            'revertir' { Show-Respaldos $App }
            'ocultas' { Show-Ocultas $App }
        }
        # Aplicar desmarca lo aplicado
        $estado.Eleccion = @($App.Eleccion); $estado.Avisos = @($App.Avisos)
    }
}

# ---------- arranque ----------
# Lo que el lanzador le pide al equipo, reemplazable en las pruebas
function New-Arranque([string]$Programa, [string]$Catalogo, $Textos) {
    $orden = ${function:Get-OrdenElevada}; $aviso = Get-Texto $Textos 'ui.elevacion.cambiado'
    @{ EsAdministrador = { Test-Administrador }; Sid = { Get-SidProceso }
        Sistema = { param($catalogo, $sid) New-Sistema $catalogo $sid }
        Bloqueo = { Enter-Bloqueo }
        # $true si se abrió la ventana elevada; $false si la persona dijo que no. Otro error, excepción
        Elevar = {
            param($sid)
            $i = New-Object Diagnostics.ProcessStartInfo
            # Siempre el de Windows, que la persona no puede cambiar: PowerShell 7 puede estar en una carpeta suya.
            # Sysnative es el de 64 bits visto desde uno de 32
            $de = 'System32'; if ([Environment]::Is64BitOperatingSystem -and -not [Environment]::Is64BitProcess) { $de = 'Sysnative' }
            $i.FileName = [IO.Path]::Combine([Environment]::GetFolderPath('Windows'), "$de\WindowsPowerShell\v1.0\powershell.exe")
            $i.Arguments = '-NoProfile -ExecutionPolicy Bypass -Command "' + (& $orden $Programa $Catalogo $sid $aviso) + '"'
            $i.Verb = 'runas'; $i.UseShellExecute = $true
            try { [void][Diagnostics.Process]::Start($i); $true }
            catch {
                $x = $_.Exception; while ($x.InnerException) { $x = $x.InnerException }
                if ($x -is [ComponentModel.Win32Exception] -and $x.NativeErrorCode -eq 1223) { return $false }
                throw $x
            }
        }.GetNewClosure() }
}
# No se puede empezar: lo dice y espera, para que la ventana no se cierre sola
function Stop-Arranque($App, [string]$Clave, $Datos = @{}) { Write-Texto $App $Clave $Datos 'Red'; Write-Texto $App 'ui.pregunta.cerrar'; & $App.Pantalla.Pausa }

# Código de salida: 0 bien, 1 no se pudo empezar o hubo un error
function Start-Optimizador($Catalogo, $Pantalla, $Arranque, [string]$UsuarioDestinoSid, [bool]$Simular) {
    $App = @{ Catalogo = $Catalogo; Pantalla = $Pantalla; Salir = $false }; $bloqueo = $null
    # Sin teclas ni dónde dibujar (entrada o salida redirigida, ISE) no hay nada que esperar
    if (-not (& $Pantalla.EsConsola)) { Write-Texto $App 'ui.bloqueo.sin_consola' @{} 'Red'; return 1 }
    try {
        if ($Simular) { $sistema = ConvertTo-Simulado (& $Arranque.Sistema $Catalogo (& $Arranque.Sid)) $Catalogo.Atomos }
        else {
            if (-not (& $Arranque.EsAdministrador)) {
                if ($UsuarioDestinoSid) { Stop-Arranque $App 'ui.elevacion.sin_permiso'; return 1 }
                Write-Texto $App 'ui.elevacion.pidiendo'
                if (& $Arranque.Elevar (& $Arranque.Sid)) { return 0 }
                Stop-Arranque $App 'ui.elevacion.rechazada'; return 1
            }
            $bloqueo = & $Arranque.Bloqueo
            if ($bloqueo.estado -ceq 'ocupado') { Stop-Arranque $App 'ui.bloqueo.otra_sesion'; return 1 }
            if ($bloqueo.estado -cne 'tomado') { Stop-Arranque $App 'ui.bloqueo.mutex' @{ bloqueo = 'Global\OptimizerRebuild-Sesion' }; return 1 }
            $sistema = & $Arranque.Sistema $Catalogo $UsuarioDestinoSid
        }
        $sesion = Open-Sesion $sistema
        if ($sistema.Entorno.instalacion -ceq 'Server Core') { $sesion.Bloqueo = @{ clave = 'ui.bloqueo.server_core'; datos = @{} } }
        # Un proceso que ve una copia privada del registro no puede aplicar ni revertir (ADR 0016)
        Write-Texto $App 'ui.inicio.leyendo'
        if (-not $Simular -and -not $sesion.Bloqueo) { $duda = Get-LecturaInicial $sistema $Catalogo.Atomos; if ($duda) { $sesion.Bloqueo = Get-BloqueoLectura $duda } }
        $App = New-App $Catalogo $sistema $sesion $Pantalla
        & $Pantalla.Abrir
        try { [void](Start-Consola $App) } finally { & $Pantalla.Cerrar }
        0
    }
    catch { Stop-Arranque $App 'error.error_interno' @{ detalle = (Get-Detalle $_) }; 1 }
    finally { if ($bloqueo) { Exit-Bloqueo $bloqueo } }
}
