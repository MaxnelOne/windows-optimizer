# SPDX-License-Identifier: GPL-3.0-or-later
# La consola. $App es una tabla con Catalogo, Sistema, Sesion, Pantalla, Eleccion (ids de características),
# Opciones, Salir y lo que calcula Update-Estado.

function New-App($Catalogo, $Sistema, $Sesion, $Pantalla) {
    $a = @{ Catalogo = $Catalogo; Sistema = $Sistema; Sesion = $Sesion; Pantalla = $Pantalla; Eleccion = @(); Opciones = @{ mostrar_irreversibles = $false }; Salir = $false }
    Update-Estado $a
    $a
}

# ---------- estado ----------
# Vuelve a leer el equipo: qué está aplicado, qué se oculta y qué se deshizo por fuera (RF-10)
function Update-Estado($App) {
    $s = $App.Sistema; $sid = ''; if ($s.UsuarioDestino) { $sid = $s.UsuarioDestino.sid }
    $e = $s.Entorno.Clone(); $e.motor_acciones = $script:AccionesMotor; $e.usuario_destino = $sid; $e.proceso = $s.ProcesoSid
    $entradas = @(); $r = @($App.Sesion.Respaldos); for ($i = $r.Count - 1; $i -ge 0; $i--) { $entradas += $r[$i].Doc.entradas }
    $App.Detecciones = @{}; $App.Deshechos = @{}
    foreach ($a in $App.Catalogo.Atomos) {
        $App.Detecciones[$a.id] = 'desconocido'
        if (@($script:AccionesMotor[$a.tipo]) -cnotcontains $a.accion -or ($a.objetivo.colmena -ceq 'HKCU' -and -not $sid)) { continue }
        $o = Resolve-Objetivo $a $sid
        $App.Detecciones[$a.id] = Get-Deteccion $s.Registro $a $o
        if (Test-Deshecho $a.id $o $entradas $App.Detecciones[$a.id]) { $App.Deshechos[$a.id] = $true }
    }
    $App.Motivos = Get-Motivos $App.Catalogo.Esquemas $App.Catalogo.Atomos $e $App.Opciones $App.Detecciones
    $App.Visibles = @($App.Catalogo.Caracteristicas | Where-Object { Test-CaracteristicaVisible $_ $App.Motivos })
    $ids = @($App.Visibles | ForEach-Object { $_.id })
    $App.Eleccion = @($App.Eleccion | Where-Object { $ids -ccontains $_ })
}
function Get-AtomosVisibles($App, $Caracteristica) { foreach ($x in $Caracteristica.atomos) { if ($App.Motivos.ContainsKey($x) -and -not $App.Motivos[$x]) { $App.Catalogo.PorId[$x] } } }
# aplicado, no_aplicado, parcial o desconocido
function Get-EstadoCaracteristica($App, $Caracteristica) {
    $d = @(Get-AtomosVisibles $App $Caracteristica | ForEach-Object { $App.Detecciones[$_.id] } | Select-Object -Unique)
    if ($d -ccontains 'desconocido') { 'desconocido' } elseif ($d.Count -eq 1) { $d[0] } else { 'parcial' }
}
function Get-PlanDe($App, $Ids) { Get-Plan $Ids $App.Catalogo.Temas $App.Catalogo.Caracteristicas $App.Catalogo.PorId $App.Motivos }

# Marca o desmarca. Devuelve las que se desmarcaron porque chocan con la que se acaba de elegir
function Switch-Eleccion($App, [string]$Id) {
    if ($App.Eleccion -ccontains $Id) { $App.Eleccion = @($App.Eleccion | Where-Object { $_ -cne $Id }); return }
    $quedan = @()
    foreach ($x in $App.Eleccion) { if ((Get-PlanDe $App @($x, $Id)).conflictos) { $x } else { $quedan += $x } }
    $App.Eleccion = $quedan + @($Id)
}

# ---------- temas y opciones ----------
function Write-Opcion($App, [int]$Numero, $Caracteristica) {
    $t = $App.Catalogo.Textos; $id = "caracteristica.$($Caracteristica.id)"; $atomos = @(Get-AtomosVisibles $App $Caracteristica)
    $marca = 'ui.marca.no'; $color = 'White'; if ($App.Eleccion -ccontains $Caracteristica.id) { $marca = 'ui.marca.si'; $color = 'Green' }
    $estado = 'ui.estado.' + (Get-EstadoCaracteristica $App $Caracteristica)
    Write-Texto $App 'ui.opcion.linea' @{ n = $Numero; marca = (Get-Texto $t $marca); titulo = (Get-Texto $t "$id.titulo"); estado = (Get-Texto $t $estado) } $color
    Write-Texto $App "$id.descripcion" @{} '' 7
    foreach ($a in $atomos) {
        if (Test-Texto $t "atomo.$($a.id).riesgo") {
            $c = 'Yellow'; if ($a.efectos.riesgo -ceq 'alto') { $c = 'Red' }
            Write-Texto $App "ui.riesgo.$($a.efectos.riesgo)" @{ texto = (Get-Texto $t "atomo.$($a.id).riesgo") } $c 7
        }
        if (Test-Texto $t "atomo.$($a.id).advertencia") { Write-Texto $App 'ui.opcion.advertencia' @{ texto = (Get-Texto $t "atomo.$($a.id).advertencia") } 'Yellow' 7 }
    }
    $alcance = 'usuario'; if (@($atomos | Where-Object { $_.alcance -cne 'usuario' }).Count) { $alcance = 'sistema' }
    $despues = Get-Requiere @($atomos | ForEach-Object { , @('aplicado', $_.efectos.requiere) })
    Write-Texto $App 'ui.opcion.detalle' @{ alcance = (Get-Texto $t "ui.alcance.$alcance"); despues = (Get-Texto $t "ui.despues.$despues") } 'DarkGray' 7
    $niveles = @($atomos | ForEach-Object { $_.requisitos.ediciones.evidencia.nivel; $_.requisitos.build.evidencia.nivel; $_.requisitos.arquitecturas.evidencia.nivel })
    if ($niveles -ccontains 'desconocido') { Write-Texto $App 'ui.opcion.sin_verificar' @{} 'DarkGray' 7 }
    $reversion = @($atomos | ForEach-Object { $_.reversion.reversibilidad })
    if ($reversion -ccontains 'irreversible') { Write-Texto $App 'ui.opcion.irreversible' @{} 'Red' 7 }
    if ($reversion -ccontains 'desconocida') { Write-Texto $App 'ui.opcion.reversion_desconocida' @{} 'Yellow' 7 }
    if (@($atomos | Where-Object { $App.Deshechos[$_.id] }).Count) { Write-Texto $App 'ui.opcion.deshecha' @{} 'Yellow' 7 }
    # RF-09: las directivas que la organización puede pisar
    $adm = $App.Sistema.Entorno.administracion
    $pisan = @($atomos | ForEach-Object { $_.efectos.directiva.pisable_por })
    if (($adm.dominio -and $pisan -ccontains 'gpo_dominio') -or ($adm.mdm -and $pisan -ccontains 'mdm')) { Write-Texto $App 'ui.opcion.pisable' @{} 'Yellow' 7 }
}
function Show-Tema($App, $Tema) {
    $t = $App.Catalogo.Textos; $volver = Get-Texto $t 'ui.tecla.volver'; $avisos = @()
    while (-not $App.Salir) {
        $lista = @($App.Visibles | Where-Object { $_.tema -ceq $Tema.id }); $n = 0
        Write-Vacia $App; Write-Texto $App 'ui.titulo.tema' @{ titulo = (Get-Texto $t "tema.$($Tema.id).titulo") } 'Cyan'
        foreach ($c in $lista) { $n++; Write-Opcion $App $n $c }
        Write-Vacia $App
        # Debajo de la lista: arriba quedarían fuera de la pantalla
        foreach ($x in $avisos) { Write-Texto $App $x.clave $x.datos 'Yellow' }
        $avisos = @()
        $r = Read-Respuesta $App 'ui.pregunta.opciones' @{ volver = $volver }
        if (-not $r -or (Test-Tecla $App $r 'ui.tecla.volver')) { return }
        $numeros = ConvertTo-Numeros $r $lista.Count
        if ($null -eq $numeros) { $avisos += @{ clave = 'ui.aviso.no_entendido'; datos = @{ respuesta = $r } }; continue }
        foreach ($i in $numeros) {
            $nueva = $lista[$i - 1]
            foreach ($x in Switch-Eleccion $App $nueva.id) {
                $avisos += @{ clave = 'ui.aviso.choque'; datos = @{ nueva = (Get-Texto $t "caracteristica.$($nueva.id).titulo"); anterior = (Get-Texto $t "caracteristica.$x.titulo") } }
            }
        }
    }
}
# RF-03: lo que no se puede usar acá, en gris y con el motivo
function Show-Ocultas($App) {
    $t = $App.Catalogo.Textos; $ids = @($App.Visibles | ForEach-Object { $_.id })
    Write-Vacia $App; Write-Texto $App 'ui.titulo.ocultas' @{} 'Cyan'
    foreach ($c in $App.Catalogo.Caracteristicas) {
        if ($ids -ccontains $c.id) { continue }
        $m = 'MOTOR'; foreach ($x in $c.atomos) { if ($App.Motivos[$x]) { $m = $App.Motivos[$x]; break } }
        Write-Texto $App 'ui.formato.oculta' @{ titulo = (Get-Texto $t "caracteristica.$($c.id).titulo"); motivo = (Get-Texto $t "ui.filtro.$($m.ToLowerInvariant())") } 'DarkGray' 2
    }
}

# ---------- aplicar ----------
function Write-Simulacion($App) { if ($App.Sistema.Simulado) { Write-Texto $App 'ui.simulacion.aviso' @{} 'Magenta' } }
# Corre un trabajo largo dejando cancelar
function Invoke-Cancelable($App, [scriptblock]$Trabajo) {
    Write-Texto $App 'ui.aviso.cancelar' @{} 'DarkGray'
    & $App.Pantalla.Trabajando $true
    try { & $Trabajo } finally { & $App.Pantalla.Trabajando $false }
}
function Show-Avance($App, $Datos) { Write-Texto $App 'ui.avance' @{ n = $Datos.posicion + 1; total = $Datos.total; titulo = (Format-Titulo $App $Datos.entrada.id_atomo) } 'DarkGray' 2 }

function Show-Plan($App) {
    if ($App.Sesion.Bloqueo) { Write-Aviso $App $App.Sesion.Bloqueo 'Red'; return }
    if (-not $App.Eleccion.Count) { Write-Texto $App 'ui.aviso.nada_elegido' @{} 'Yellow'; return }
    $p = Get-PlanDe $App $App.Eleccion
    if ($p.conflictos) {
        foreach ($c in $p.conflictos) { Write-Texto $App 'ui.plan.conflicto' @{ uno = (Format-Titulo $App $c[0]); otro = (Format-Titulo $App $c[1]) } 'Red' }
        return
    }
    $atomos = @($p.orden | ForEach-Object { $App.Catalogo.PorId[$_] })
    $previa = @(New-Entradas $App.Sistema $atomos); $cambian = @($previa | Where-Object { $_.resultado -ceq 'pendiente' })
    Write-Vacia $App; Write-Texto $App 'ui.titulo.plan' @{} 'Cyan'
    if ($App.Sistema.UsuarioDestino) { Write-Texto $App 'ui.plan.usuario' @{ usuario = $App.Sistema.UsuarioDestino.nombre } }
    for ($i = 0; $i -lt $previa.Count; $i++) {
        $e = $previa[$i]; $a = $atomos[$i]
        Write-Texto $App 'ui.plan.linea' @{ n = $i + 1; titulo = (Format-Titulo $App $e.id_atomo) } 'White'
        if ($p.arrastrados -ccontains $e.id_atomo) {
            $por = @($atomos | Where-Object { $_.relaciones.depende_de -ccontains $e.id_atomo })[0]
            Write-Texto $App 'ui.plan.arrastrado' @{ titulo = (Format-Titulo $App $por.id) } 'Yellow' 4
        }
        if ($e.objetivo_resuelto) { Write-Texto $App 'ui.plan.objetivo' @{ objetivo = (Format-Objetivo $e.objetivo_resuelto) } 'DarkGray' 4 }
        if ($e.resultado -ceq 'ya_estaba_aplicado') { Write-Texto $App 'ui.plan.ya_estaba' @{} 'DarkGray' 4; continue }
        if ($e.resultado -ceq 'omitido') { Write-Texto $App 'ui.plan.no_se_aplica' @{ motivo = (Format-Error $App $e.error $e) } 'Yellow' 4; continue }
        $q = $e.estado_previo
        switch -CaseSensitive ($a.accion) {
            'establecer_valor' { Write-Texto $App 'ui.plan.cambio' @{ antes = (Format-Valor $App $q $q.valor_existia); despues = (Format-Valor $App $a $true) } '' 4 }
            'eliminar_valor' { Write-Texto $App 'ui.plan.borra' @{ antes = (Format-Valor $App $q $true) } '' 4 }
            'crear_clave' { Write-Texto $App 'ui.plan.crea' @{} '' 4 }
        }
    }
    Write-Vacia $App
    if (-not $cambian.Count) { Write-Texto $App 'ui.plan.nada' @{} 'Yellow'; return }
    Write-Texto $App "ui.requiere.$(Get-Requiere @($cambian | ForEach-Object { , @('aplicado', $_.requiere) }))"
    Write-Simulacion $App
    if (-not (Read-SiNo $App 'ui.pregunta.aplicar' @{ n = $cambian.Count })) { Write-Texto $App 'ui.aviso.nada_cambiado'; return }

    $avanza = { param($evento, $datos) if ($evento -ceq 'entrada') { Show-Avance $App $datos } }
    $r = Invoke-Cancelable $App { Invoke-Aplicar $App.Sistema $App.Sesion $atomos $avanza $App.Pantalla.Cancelo }
    Write-Vacia $App
    if ($r.causa -ceq 'bloqueo') { Write-Aviso $App $r.datos 'Red'; return }
    if ($r.causa) { Write-Texto $App 'ui.aviso.nada_cambiado'; return }
    $App.Eleccion = @(); Update-Estado $App
    Show-Resultado $App $r
}
function Show-Resultado($App, $R) {
    $entradas = $R.respaldo.Doc.entradas
    Write-Texto $App 'ui.titulo.resultado' @{} 'Cyan'
    foreach ($k in 'aplicado', 'ya_estaba_aplicado', 'fallido', 'omitido') {
        $n = @($entradas | Where-Object { $_.resultado -ceq $k }).Count; if (-not $n) { continue }
        $c = ''; if ($k -ceq 'aplicado') { $c = 'Green' } elseif ($k -ceq 'fallido') { $c = 'Red' }
        Write-Texto $App "ui.resultado.$k" @{ n = $n } $c
    }
    foreach ($e in $entradas) { if ($e.error) { Write-Texto $App 'ui.resultado.problema' @{ titulo = (Format-Titulo $App $e.id_atomo); motivo = (Format-Error $App $e.error $e) } 'Yellow' 2 } }
    if ($R.cancelado) { Write-Texto $App 'ui.resultado.cancelado' @{} 'Yellow' }
    if ($R.frenado) { Write-Texto $App 'ui.resultado.frenado' @{ detalle = $R.frenado } 'Red' }
    if (-not $R.guardado) { Write-Texto $App 'ui.resultado.sin_guardar' @{} 'Red' }
    Write-Texto $App "ui.requiere.$(Get-Requiere @($entradas | ForEach-Object { , @($_.resultado, $_.requiere) }))"
    if (@($entradas | Where-Object { Test-Revertible $_ }).Count) { Write-Texto $App 'ui.resultado.como_revertir' @{ tecla = (Get-Texto $App.Catalogo.Textos 'ui.tecla.revertir') } }
    Write-Simulacion $App
}

# ---------- revertir ----------
# Los elementos elegidos de una lista, o nada si la persona vuelve o no se entiende
function Read-Eleccion($App, [string]$Clave, $Lista) {
    $t = $App.Catalogo.Textos
    $r = Read-Respuesta $App $Clave @{ todos = (Get-Texto $t 'ui.tecla.todos'); volver = (Get-Texto $t 'ui.tecla.volver') }
    if (-not $r -or (Test-Tecla $App $r 'ui.tecla.volver')) { return }
    if (Test-Tecla $App $r 'ui.tecla.todos') { return $Lista }
    $n = ConvertTo-Numeros $r @($Lista).Count
    if ($null -eq $n) { Write-Texto $App 'ui.aviso.no_entendido' @{ respuesta = $r } 'Yellow'; return }
    foreach ($i in $n) { @($Lista)[$i - 1] }
}
function Show-Respaldos($App) {
    if ($App.Sesion.Bloqueo) { Write-Aviso $App $App.Sesion.Bloqueo 'Red'; return }
    $lista = @($App.Sesion.Respaldos | Where-Object { @($_.Doc.entradas | Where-Object { Test-Revertible $_ }).Count })
    Write-Vacia $App
    if ($App.Sistema.Simulado) { Write-Texto $App 'ui.simulacion.respaldos' @{} 'Magenta' }
    if (-not $lista.Count) { Write-Texto $App 'ui.aviso.nada_para_revertir'; return }
    Write-Texto $App 'ui.titulo.respaldos' @{} 'Cyan'
    $n = 0
    foreach ($r in $lista) {
        $n++; $u = Get-Texto $App.Catalogo.Textos 'ui.formato.sin_usuario'; if ($r.Doc.usuario_destino) { $u = $r.Doc.usuario_destino.sid; if ($r.Doc.usuario_destino.nombre) { $u = $r.Doc.usuario_destino.nombre } }
        Write-Texto $App 'ui.respaldo.linea' @{ n = $n; fecha = (Format-Fecha $r.Doc.creado_utc); usuario = $u; cambios = @($r.Doc.entradas | Where-Object { Test-Revertible $_ }).Count } 'White'
    }
    $elegidos = @(Read-Eleccion $App 'ui.pregunta.respaldo' $lista)
    if ($elegidos.Count) { Show-Reversion $App $elegidos }
}
function Show-Reversion($App, $Elegidos) {
    $orden = @(Get-OrdenReversion $Elegidos @($Elegidos | ForEach-Object { @{ id = $_.Doc.id } })); $n = 0
    Write-Vacia $App
    foreach ($x in $orden) {
        $n++; $e = $x.entrada; $p = $e.estado_previo
        Write-Texto $App 'ui.plan.linea' @{ n = $n; titulo = (Format-Titulo $App $e.id_atomo) } 'White'
        if (@($script:AccionesMotor[$e.tipo]) -cnotcontains $e.accion) { Write-Texto $App 'error.no_soportado_en_motor' @{} 'Yellow' 4; continue }
        Write-Texto $App 'ui.plan.objetivo' @{ objetivo = (Format-Objetivo $e.objetivo_resuelto) } 'DarkGray' 4
        if ($p.ContainsKey('valor_existia')) { Write-Texto $App 'ui.revertir.vuelve' @{ valor = (Format-Valor $App $p $p.valor_existia) } '' 4 } else { Write-Texto $App 'ui.revertir.clave' @{} '' 4 }
    }
    $orden = @(Read-Eleccion $App 'ui.pregunta.cuales' $orden); if (-not $orden.Count) { return }
    # Al revertir no se arrastran dependencias: se avisa si algo aplicado se queda sin la suya (ADR 0011)
    $ids = @($orden | ForEach-Object { $_.entrada.id_atomo })
    foreach ($a in $App.Catalogo.Atomos) {
        if ($ids -ccontains $a.id -or $App.Detecciones[$a.id] -cne 'aplicado') { continue }
        foreach ($d in $a.relaciones.depende_de) { if ($ids -ccontains $d) { Write-Texto $App 'ui.revertir.dependencia' @{ titulo = (Format-Titulo $App $a.id); dependencia = (Format-Titulo $App $d) } 'Yellow' } }
    }
    Write-Simulacion $App
    if (-not (Read-SiNo $App 'ui.pregunta.revertir' @{ n = $orden.Count })) { Write-Texto $App 'ui.aviso.nada_cambiado'; return }
    $intentos = @(Invoke-ReversionVisible $App $orden $false)
    $pisar = @($intentos | Where-Object { $_.intento.error -and $_.intento.error.codigo -ceq 'MODIFICADO_DESPUES' })
    if (-not $pisar.Count -or $App.Sesion.Bloqueo) { return }
    Write-Texto $App 'ui.revertir.modificados' @{ n = $pisar.Count } 'Yellow'
    if (Read-SiNo $App 'ui.pregunta.pisar') { [void](Invoke-ReversionVisible $App $pisar $true) }
}
# Revierte, muestra el resultado y devuelve los intentos
function Invoke-ReversionVisible($App, $Orden, [bool]$Confirma) {
    $sel = @{}; foreach ($x in $Orden) { $id = $x.respaldo.Doc.id; $sel[$id] = @($sel[$id] | Where-Object { $_ }) + @($x.entrada.secuencia) }
    $seleccion = @($sel.Keys | ForEach-Object { @{ id = $_; secuencias = $sel[$_] } })
    $avanza = { param($evento, $datos) Show-Avance $App $datos }
    $r = Invoke-Cancelable $App { Invoke-Revertir $App.Sistema $App.Sesion $seleccion $Confirma $avanza $App.Pantalla.Cancelo }
    Write-Vacia $App
    if ($r.causa -ceq 'bloqueo') { Write-Aviso $App $r.datos 'Red'; return }
    if ($r.causa) { Write-Texto $App 'ui.aviso.nada_para_revertir'; return }
    Update-Estado $App
    Write-Texto $App 'ui.titulo.resultado' @{} 'Cyan'
    $bien = @($r.intentos | Where-Object { $_.intento.resultado -ceq 'revertido' })
    if ($bien.Count) { Write-Texto $App 'ui.resultado.revertido' @{ n = $bien.Count } 'Green' }
    foreach ($x in $r.intentos) { if ($x.intento.error) { Write-Texto $App 'ui.resultado.problema' @{ titulo = (Format-Titulo $App $x.entrada.id_atomo); motivo = (Format-Error $App $x.intento.error $x.entrada) } 'Yellow' 2 } }
    $faltan = @($Orden).Count - $r.intentos.Count
    if ($faltan -gt 0) { Write-Texto $App 'ui.resultado.sin_revertir' @{ n = $faltan } 'Yellow' }
    if ($r.frenado) { Write-Texto $App 'ui.resultado.reversion_frenada' @{ detalle = $r.frenado } 'Red' }
    if ($App.Sesion.Bloqueo) { Write-Aviso $App $App.Sesion.Bloqueo 'Red' }
    if ($bien.Count) { Write-Texto $App "ui.requiere.$(Get-Requiere @($bien | ForEach-Object { , @('aplicado', $_.entrada.requiere) }))" }
    Write-Simulacion $App
    $r.intentos
}

# ---------- inicio ----------
function Show-Inicio($App) {
    $s = $App.Sistema; $e = $s.Entorno; $t = $App.Catalogo.Textos
    Write-Texto $App 'ui.titulo.programa' @{ version = $s.Motor.version } 'Cyan'
    Write-Texto $App 'ui.inicio.equipo' @{ edicion = $e.edition_id; build = $e.build; ubr = $e.ubr; arquitectura = $e.arquitectura } 'DarkGray'
    Write-Simulacion $App
    if ($s.UsuarioDestino) { Write-Texto $App 'ui.inicio.usuario' @{ usuario = $s.UsuarioDestino.nombre } 'DarkGray' } else { Write-Texto $App 'ui.inicio.sin_usuario' @{} 'Yellow' }
    if ($e.administracion.dominio -or $e.administracion.mdm) { Write-Texto $App 'ui.inicio.administrado' @{} 'Yellow' }
    foreach ($a in $App.Sesion.Avisos) { Write-Aviso $App $a }
    foreach ($r in $App.Sesion.Cerrados) {
        Write-Texto $App 'ui.inicio.interrumpida' @{ fecha = (Format-Fecha $r.Doc.creado_utc); tecla = (Get-Texto $t 'ui.tecla.revertir') } 'Yellow'
        foreach ($x in $r.Doc.entradas) {
            if (-not (Test-Revertible $x)) { continue }
            $m = Get-Texto $t 'ui.estado.aplicado'; if ($x.error) { $m = Format-Error $App $x.error $x }
            Write-Texto $App 'ui.resultado.problema' @{ titulo = (Format-Titulo $App $x.id_atomo); motivo = $m } '' 2
        }
    }
    if ($App.Sesion.Bloqueo) { Write-Aviso $App $App.Sesion.Bloqueo 'Red' }
    if ($App.Deshechos.Count) { Write-Texto $App 'ui.inicio.deshechos' @{ n = $App.Deshechos.Count } 'Yellow' }
}
function Start-Consola($App) {
    $t = $App.Catalogo.Textos
    $hayIrreversibles = @($App.Catalogo.Atomos | Where-Object { $_.reversion.reversibilidad -ceq 'irreversible' }).Count -gt 0
    Show-Inicio $App
    while (-not $App.Salir) {
        $con = @($App.Visibles | ForEach-Object { $_.tema })
        $temas = @($App.Catalogo.Temas | Where-Object { $con -ccontains $_.id } | Sort-Object { [long]$_.orden }, { $_.id })
        Write-Vacia $App; $n = 0
        foreach ($x in $temas) {
            $n++; $suyas = @($App.Visibles | Where-Object { $_.tema -ceq $x.id })
            Write-Texto $App 'ui.menu.tema' @{ n = $n; titulo = (Get-Texto $t "tema.$($x.id).titulo"); elegidas = @($suyas | Where-Object { $App.Eleccion -ccontains $_.id }).Count; total = $suyas.Count }
            if (Test-Texto $t "tema.$($x.id).descripcion") { Write-Texto $App "tema.$($x.id).descripcion" @{} 'DarkGray' 4 }
        }
        Write-Texto $App 'ui.menu.aplicar' @{ tecla = (Get-Texto $t 'ui.tecla.aplicar'); n = $App.Eleccion.Count }
        Write-Texto $App 'ui.menu.revertir' @{ tecla = (Get-Texto $t 'ui.tecla.revertir') }
        $ocultas = @($App.Catalogo.Caracteristicas).Count - $App.Visibles.Count
        if ($ocultas) { Write-Texto $App 'ui.menu.ocultas' @{ tecla = (Get-Texto $t 'ui.tecla.ocultas'); n = $ocultas } }
        if ($hayIrreversibles) {
            $k = 'ui.menu.mostrar_irreversibles'; if ($App.Opciones.mostrar_irreversibles) { $k = 'ui.menu.ocultar_irreversibles' }
            Write-Texto $App $k @{ tecla = (Get-Texto $t 'ui.tecla.irreversibles') }
        }
        Write-Texto $App 'ui.menu.salir' @{ tecla = (Get-Texto $t 'ui.tecla.salir') }
        $r = Read-Respuesta $App 'ui.pregunta.menu'
        if ($null -eq $r -or (Test-Tecla $App $r 'ui.tecla.salir')) { return }
        if ($r -ceq '') { continue }
        $i = ConvertTo-Numeros $r $temas.Count
        if ($null -ne $i) { foreach ($x in $i) { Show-Tema $App $temas[$x - 1] } }
        elseif (Test-Tecla $App $r 'ui.tecla.aplicar') { Show-Plan $App }
        elseif (Test-Tecla $App $r 'ui.tecla.revertir') { Show-Respaldos $App }
        elseif ($ocultas -and (Test-Tecla $App $r 'ui.tecla.ocultas')) { Show-Ocultas $App }
        elseif ($hayIrreversibles -and (Test-Tecla $App $r 'ui.tecla.irreversibles')) { $App.Opciones.mostrar_irreversibles = -not $App.Opciones.mostrar_irreversibles; Update-Estado $App }
        else { Write-Texto $App 'ui.aviso.no_entendido' @{ respuesta = $r } 'Yellow' }
    }
}

# ---------- arranque ----------
# Lo que el lanzador le pide al equipo, reemplazable en las pruebas
function New-Arranque([string]$Lanzador) {
    @{ EsAdministrador = { Test-Administrador }; Sid = { Get-SidProceso }
        Sistema = { param($catalogo, $sid) New-Sistema $catalogo $sid }
        Bloqueo = { Enter-Bloqueo }
        # $true si se abrió la ventana elevada; $false si la persona dijo que no. Otro error, excepción
        Elevar = {
            param($sid)
            $i = New-Object Diagnostics.ProcessStartInfo
            # El PowerShell de 64 bits, aunque este sea el de 32
            $i.FileName = [Diagnostics.Process]::GetCurrentProcess().MainModule.FileName -replace '\\SysWOW64\\', '\System32\'
            $i.Arguments = "-NoProfile -ExecutionPolicy Bypass -File `"$Lanzador`" -UsuarioDestinoSid $sid"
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
function Stop-Arranque($App, [string]$Clave, $Datos = @{}) { Write-Texto $App $Clave $Datos 'Red'; [void](Read-Respuesta $App 'ui.pregunta.cerrar') }

# Código de salida: 0 bien, 1 no se pudo empezar o hubo un error
function Start-Optimizador($Catalogo, $Pantalla, $Arranque, [string]$UsuarioDestinoSid, [bool]$Simular) {
    $App = @{ Catalogo = $Catalogo; Pantalla = $Pantalla; Salir = $false }; $bloqueo = $null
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
        [void](Start-Consola (New-App $Catalogo $sistema $sesion $Pantalla))
        0
    }
    catch { Stop-Arranque $App 'error.error_interno' @{ detalle = (Get-Detalle $_) }; 1 }
    finally { if ($bloqueo) { Exit-Bloqueo $bloqueo } }
}
