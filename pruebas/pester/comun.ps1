# Lo que comparten las pruebas del motor: cargar el módulo, armar un equipo en memoria y correr los
# vectores del contrato. Nada de acá escribe en el registro ni en el sistema.
$ErrorActionPreference = 'Stop'
$script:Repo = [IO.Path]::GetFullPath([IO.Path]::Combine($PSScriptRoot, '..', '..'))
Import-Module ([IO.Path]::Combine($Repo, 'src', 'powershell', 'OptimizerRebuild.psm1')) -Force -DisableNameChecking
$script:Esquemas = Open-Esquemas "$Repo\catalogo\esquema"
$script:Estricto = New-Object Text.UTF8Encoding($false, $true)
$script:Sid = 'S-1-5-21-1111111111-2222222222-3333333333-1001'
$script:SidProceso = 'S-1-5-21-1111111111-2222222222-3333333333-500'
$script:RaizPrueba = 'X:\Datos\OptimizerRebuild\respaldos'

function Read-Json([string]$Ruta) { , [OptimizerRebuild.Json]::Leer([IO.File]::ReadAllText($Ruta, $Estricto)) }

# ---------- equipo en memoria ----------
function New-RegistroSimulado($Claves, $Fallas) {
    $r = New-Object OptimizerRebuild.RegistroSimulado
    foreach ($k in $Claves.Keys) {
        $r.Sembrar($k)
        foreach ($n in $Claves[$k].Keys) {
            $v = $Claves[$k][$n]; if ($v.ContainsKey('tipo_dato')) { $v = ConvertTo-Crudo $v.tipo_dato $v.valor }
            $r.SembrarValor($k, $n, $v.tipo, $v.datos)
        }
    }
    if ($Fallas) { foreach ($k in $Fallas.Keys) { $r.Fallar($k, $Fallas[$k]) } }
    $r
}
# equipo de los vectores: servicios y tareas (ADR 0019); aplicaciones, características, capacidades y comandos (ADR 0021)
function New-EquipoSimulado($De) {
    $e = New-Object OptimizerRebuild.EquipoSimulado; if ($De) { Set-Equipamiento $e $De }
    $e
}
# Pone lo que dice De sobre lo que hay: un campo que falta queda como estaba, y $null borra la cosa entera
function Set-Equipamiento($Equipo, $De) {
    foreach ($n in $De.servicios.Keys) {
        $x = $De.servicios[$n]; if ($null -eq $x) { $Equipo.Arrancar($n); continue }
        $s = $Equipo.Servicio($n); if ($x.ContainsKey('inicio')) { $s.Inicio = @{ automatico = 2; manual = 3; deshabilitado = 4 }[$x.inicio] }
        if ($x.ContainsKey('retrasado')) { $s.Retrasado = $x.retrasado }; if ($x.ContainsKey('en_ejecucion')) { $s.Corre = $x.en_ejecucion }; if ($x.clase) { $s.Clase = $x.clase }
        $Equipo.SembrarServicio($n, $s.Inicio, $s.Retrasado, $s.Corre, $s.Clase); if ($x.falla) { $Equipo.Fallar($n, $x.falla) }
    }
    foreach ($n in $De.tareas.Keys) {
        $x = $De.tareas[$n]; if ($null -eq $x) { $Equipo.Arrancar($n); continue }
        if ($x.ContainsKey('habilitada')) { $Equipo.SembrarTarea($n, $x.habilitada) }; if ($x.falla) { $Equipo.Fallar($n, $x.falla) }
    }
    foreach ($n in $De.apps.Keys) {
        $x = $De.apps[$n]; if ($null -eq $x) { $Equipo.ArrancarPaquete($n); continue }
        $a = $Equipo.Guardada($n); $v = @{ instalado = $false; aprovisionado = $false; otras_cuentas = $false; preparado = $false }
        if ($a) { $v = @{ instalado = $a.Instalado; aprovisionado = $a.Aprovisionado; otras_cuentas = $a.OtrasCuentas; preparado = $a.Preparado } }
        foreach ($k in @($v.Keys)) { if ($x.ContainsKey($k)) { $v[$k] = [bool]$x[$k] } }
        $Equipo.SembrarApp($n, $v.instalado, $v.aprovisionado, $v.otras_cuentas, $v.preparado); if ($x.falla) { $Equipo.Fallar($n, $x.falla) }
    }
    foreach ($k in 'caracteristicas', 'capacidades') {
        foreach ($n in $De[$k].Keys) {
            $x = $De[$k][$n]; if ($null -eq $x) { $Equipo.ArrancarPaquete($n); continue }
            if ($x.estado) { if ($k -ceq 'capacidades') { $Equipo.SembrarCapacidad($n, $x.estado) } else { $Equipo.SembrarCaracteristica($n, $x.estado) } }
            if ($x.hijas) { $Equipo.SembrarHijas($n, [string[]]@($x.hijas)) }
            if ($x.reinicio_para_encender -or $x.apagada_sin_reiniciar) { $Equipo.SembrarReinicio($n, [bool]$x.reinicio_para_encender, [bool]$x.apagada_sin_reiniciar) }
            if ($x.falla) { $Equipo.Fallar($n, $x.falla) }
        }
    }
    foreach ($n in $De.comandos.Keys) {
        $x = $De.comandos[$n]; if ($null -eq $x) { $Equipo.ArrancarPaquete($n); continue }
        $Equipo.SembrarComando($n, $(if ($x.ContainsKey('actual')) { [string]$x.actual } else { [NullString]::Value }), $(if ($x.ContainsKey('deja')) { [string]$x.deja } else { [NullString]::Value }))
        if ($x.falla) { $Equipo.Fallar($n, $x.falla) }
    }
}
$EquipoBase = { New-EquipoSimulado } # el que lleva un sistema de prueba si no se le da otro
$script:Serie = 0
function New-SistemaPrueba($Registro, [string]$UsuarioSid = $Sid, $Equipo) {
    $d = New-Object OptimizerRebuild.DiscoSimulado
    $d.SembrarCarpeta('X:', $null); $d.SembrarCarpeta('X:\Datos', $null)
    # Un solo contador de pasos: el corte puede caer en el registro o en el disco
    if (-not $Equipo) { $Equipo = & $EquipoBase }
    $Registro.Pasos = $d.Pasos; $Equipo.Pasos = $d.Pasos; $destino = $null; if ($UsuarioSid) { $destino = @{ sid = $UsuarioSid; nombre = 'EQUIPO\usuario' } }
    $script:Serie = 0
    @{ Registro = $Registro; Equipo = $Equipo; Afuera = (New-LecturaDe $Registro); Disco = $d; Raiz = $RaizPrueba; Esquemas = $Esquemas; Simulado = $true
        Ahora = { $script:Serie++; ([DateTime]'2026-12-15T12:00:00Z').ToUniversalTime().AddSeconds($script:Serie) }
        NuevoId = { $script:Serie++; '00000000-0000-4000-8000-{0:d12}' -f $script:Serie }
        Entorno = @{ edition_id = 'Professional'; familia = 'Pro'; build = 26100; ubr = 2605; arquitectura = 'x64'; instalacion = 'Client'; administracion = @{ dominio = $false; mdm = $false } }
        ProcesoSid = $SidProceso; UsuarioDestino = $destino
        Motor = @{ implementacion = 'powershell'; version = '0.1.0' }; Catalogo = @{ version_esquema = '1.0.0'; version_catalogo = '0.1.0'; sha256 = 'a' * 64 } }
}
# La lectura de otro proceso (ADR 0016): lo que se escriba desde ahora en una clave 'privada' no lo ve, y una
# 'sin_independiente' no la puede comparar
function New-LecturaConFallas($Registro, $Fallas) {
    if (-not $Fallas) { return New-LecturaDe $Registro }
    $f = @{}; foreach ($k in $Fallas.Keys) { $f[$k.ToLowerInvariant()] = $Fallas[$k] }
    $bien = New-LecturaDe $Registro; $windows = New-LecturaDe $Registro.Copiar()
    $cual = { param($o, $ruta) switch ($f["$($o.colmena)\$ruta".ToLowerInvariant()]) { 'privada' { $windows } 'sin_independiente' { @{ Valores = { @{ codigo = 5 } }; Dato = { @{ codigo = 5 } } } } default { $bien } } }.GetNewClosure()
    @{ Valores = { param($o, $ruta) & (& $cual $o $ruta).Valores $o $ruta }.GetNewClosure()
        Dato = { param($o, $tipo) $r = $o.ruta; if ($o.sid) { $r = "$($o.sid)\$r" }; & (& $cual $o $r).Dato $o $tipo }.GetNewClosure() }
}
function Get-Volcado($Claves) { (New-RegistroSimulado $Claves).Volcado() }
function Get-VolcadoEquipo($De) { (New-EquipoSimulado $De).Volcado() }
function Set-PorFuera($Registro, $Cambios, $Equipo) {
    foreach ($x in @($Cambios)) {
        if (-not $x) { continue }
        if ($x.equipo) { Set-Equipamiento $Equipo $x.equipo; continue }
        if ($x.borrar) { $Registro.Arrancar($x.ruta); continue }
        $Registro.Sembrar($x.ruta)
        if ($x.ContainsKey('nombre')) { $c = ConvertTo-Crudo $x.valor.tipo_dato $x.valor.valor; $Registro.SembrarValor($x.ruta, $x.nombre, $c.tipo, $c.datos) }
    }
}
# El respaldo tal como quedó en el disco simulado, sin pasar por el motor
function Get-RespaldoEnDisco($Sistema) {
    foreach ($f in $Sistema.Disco.Contenido()) { if ($f.EndsWith('\respaldo.json')) { [OptimizerRebuild.Json]::Leer($Estricto.GetString($Sistema.Disco.Ver($f))) } }
}

# Todo lo que tiene que cumplir cualquier respaldo que escriba el motor: el esquema, las reglas R-RSP-* y
# los 5 casos imposibles del punto 1 de la revisión T-004. Devuelve lo que está mal
function Get-MalEnRespaldo($Doc) {
    foreach ($e in $Esquemas.Validar('respaldo.schema.json', $Doc)) { "$($e.Regla) $($e.RutaTexto)" }
    Get-ErroresRespaldo $Doc
    foreach ($e in $Doc.entradas) {
        $c = ''; if ($e.error) { $c = $e.error.codigo }
        if ($Doc.estado -ceq 'completo' -and 'CANCELADO', 'RESPALDO_NO_DISPONIBLE' -ccontains $c) { "completo con $c" }
        if ($e.resultado -ceq 'fallido' -and $c -ceq 'CANCELADO') { 'fallido con CANCELADO' }
        if ($Doc.estado -ceq 'incompleto' -and $e.resultado -ceq 'pendiente') { 'incompleto con pendiente' }
        if ($Doc.estado -ceq 'en_curso' -and $e.reversiones) { 'en_curso con reversiones' }
    }
}
# Cada versión guardada del respaldo se revisa entera: esquema, reglas del documento y reglas de cada entrada. Las de
# cada entrada (Tipos.*.Errores) dependen solo de la entrada y del SID, y entre una versión y la siguiente casi todas las
# entradas quedan iguales: se recuerdan por SID y entrada (JSON compacto) y solo se calculan las que cambiaron. Con
# Completa, o con OPTIMIZER_REVISION_COMPLETA (correr.ps1 -RevisionCompleta, en la tanda final), se calculan todas
$RevisionCompleta = [bool]$env:OPTIMIZER_REVISION_COMPLETA
function Get-MalEnGuardados($Sistema, [bool]$Completa = $RevisionCompleta) {
    if ($Completa) { foreach ($b in $Sistema.Disco.Guardados) { Get-MalEnRespaldo ([OptimizerRebuild.Json]::Leer($Estricto.GetString($b))) }; return }
    $m = Get-Module OptimizerRebuild
    $originales = & $m {
        param($memo)
        $o = @{}
        foreach ($t in @($script:Tipos.Keys)) {
            $x = $script:Tipos[$t].Errores; $o[$t] = $x; if ($x -isnot [scriptblock]) { continue }
            $script:Tipos[$t].Errores = {
                param($Entrada, $Sid)
                $k = "$Sid`n" + [OptimizerRebuild.Json]::Compacto($Entrada)
                if (-not $memo.ContainsKey($k)) { $memo[$k] = @(& $x $Entrada $Sid) }
                $memo[$k]
            }.GetNewClosure()
        }
        $o
    } (New-Object Collections.Hashtable ([StringComparer]::Ordinal))
    try { foreach ($b in $Sistema.Disco.Guardados) { Get-MalEnRespaldo ([OptimizerRebuild.Json]::Leer($Estricto.GetString($b))) } }
    finally { & $m { param($o) foreach ($t in $o.Keys) { $script:Tipos[$t].Errores = $o[$t] } } $originales }
}

# ---------- vectores ----------
# Cada tema devuelve @(obtenido, esperado). Son las mismas comparaciones que hace vectores.py
function Select-Campos($De, $Campos) { $r = @{}; foreach ($k in $Campos) { if ($De.ContainsKey($k)) { $r[$k] = $De[$k] } }; $r }
# El vector no dice el detalle técnico de un error
function Get-SinDetalle($Error1) { @{ codigo = $Error1.codigo } }
function Get-Intento($Entrada) {
    $i = Get-UltimoIntento $Entrada; if (-not $i) { return $null }
    $r = Select-Campos $i @('resultado', 'claves_restantes'); if ($i.error) { $r.error = Get-SinDetalle $i.error }
    $r
}
function Get-EntradaVector($Entrada, [bool]$ConPrevio = $true) {
    $r = Select-Campos $Entrada @('resultado'); if ($Entrada.error) { $r.error = Get-SinDetalle $Entrada.error }
    if ($ConPrevio -and $Entrada.ContainsKey('estado_previo')) { $r.estado_previo = $Entrada.estado_previo }
    $r
}
# Tabla y no variable: cada clausura tiene su propio ámbito $script:
$script:Marca = @{ en = $null }
# falla_respaldo de los vectores, llevado al disco simulado
function Get-AlAvanzar($Sistema, $Caso) {
    $marca = $script:Marca; $porFuera = ${function:Set-PorFuera} # una clausura no ve las funciones de la prueba
    {
        param($evento, $datos)
        if ($evento -ceq 'preparado') { & $porFuera $Sistema.Registro $Caso.cambios_entre_fases $Sistema.Equipo }
        if ($evento -ceq 'entrada') {
            $marca.en = $datos.posicion
            if ($Caso.falla_respaldo -is [Collections.IDictionary] -and $Caso.falla_respaldo.en -eq $datos.posicion) {
                $Sistema.Disco.SinLugar = $(if ($Caso.falla_respaldo.reserva) { 1 } else { 2 })
            }
        }
    }.GetNewClosure()
}

function Test-VectorCodificacion($c, $at, $doc) {
    $l = ConvertFrom-Crudo $c.crudo; $o = $null
    if ($l.Count) { $o = $l; $v = ConvertTo-Crudo $l.tipo_dato $l.valor; if (-not [OptimizerRebuild.Json]::Iguales($v, $c.crudo)) { $o = 'no vuelve al mismo crudo' } }
    $o, $c.espera
}
function Test-VectorDeteccion($c, $at, $doc) {
    $a = $at[$c.atomo]; (Get-Lectura @{ Registro = (New-RegistroSimulado $c.registro $c.fallas); Equipo = (New-EquipoSimulado $c.equipo) } $a (Get-ObjetivoResuelto $a $c.usuario_destino)).deteccion, $c.espera
}
function Test-VectorIdaYVuelta($c, $at, $doc) {
    $reg = New-RegistroSimulado $c.registro $c.fallas; $eq = New-EquipoSimulado $c.equipo; $s = New-SistemaPrueba $reg $c.usuario_destino $eq; $sesion = Open-Sesion $s
    [void](Invoke-Aplicar $s $sesion @($at[$c.atomo]))
    $e = @(Get-RespaldoEnDisco $s)[0].entradas[0]
    $obtenido = Get-EntradaVector $e $c.espera.ContainsKey('estado_previo'); $obtenido.registro_aplicado = $reg.Volcado(); $obtenido.equipo_aplicado = $eq.Volcado()
    $esperado = Select-Campos $c.espera @('resultado', 'error', 'estado_previo', 'reversion')
    foreach ($k in 'registro_aplicado', 'registro_final') { $esperado[$k] = Get-Volcado $(if ($c.espera.ContainsKey($k)) { $c.espera[$k] } else { $c.registro }) }
    foreach ($k in 'equipo_aplicado', 'equipo_final') { $esperado[$k] = Get-VolcadoEquipo $(if ($c.espera.ContainsKey($k)) { $c.espera[$k] } else { $c.equipo }) }
    Set-PorFuera $reg $c.cambios_externos $eq
    [void](Invoke-Revertir $s $sesion @(@{ id = $sesion.Respaldos[0].Doc.id }) ([bool]$c.confirma))
    $i = Get-Intento @(Get-RespaldoEnDisco $s)[0].entradas[0]; if ($i) { $obtenido.reversion = $i }
    $obtenido.registro_final = $reg.Volcado(); $obtenido.equipo_final = $eq.Volcado(); $obtenido.mal = @(Get-MalEnGuardados $s); $esperado.mal = @()
    $obtenido, $esperado
}
function Test-VectorReversionVarias($c, $at, $doc) {
    $reg = New-RegistroSimulado $c.registro; $s = New-SistemaPrueba $reg $c.usuario_destino; $sesion = Open-Sesion $s
    [void](Invoke-Aplicar $s $sesion @($c.aplica | ForEach-Object { $at[$_] }))
    $s.Afuera = New-LecturaConFallas $reg $c.fallas_al_revertir; $porFuera = ${function:Set-PorFuera}
    $orden = @($c.revierte); $id = $sesion.Respaldos[0].Doc.id; $intentos = @(); $sigue = $true; $marca = $script:Marca; $marca.en = $null
    if ($c.falla_respaldo -is [string]) { $s.Disco.Bloquear("$RaizPrueba\$id\respaldo.json", 'leer') }
    # El motor revierte siempre de la última a la primera: un orden que sube son varias reversiones seguidas
    while ($orden.Count -and $sigue) {
        $n = 1; while ($n -lt $orden.Count -and $orden[$n] -lt $orden[$n - 1]) { $n++ }
        $tramo = @($orden[0..($n - 1)]); $orden = @($orden | Select-Object -Skip $n)
        $avanza = {
            param($evento, $datos)
            $marca.en = $datos.entrada.secuencia - 1
            if ($c.cambios_antes_de -and $c.cambios_antes_de.en -eq $marca.en) { & $porFuera $s.Registro $c.cambios_antes_de.cambios }
            if ($c.falla_respaldo -is [Collections.IDictionary] -and $c.falla_respaldo.en -eq $marca.en) { $s.Disco.SinLugar = $(if ($c.falla_respaldo.reserva) { 1 } else { 2 }) }
        }.GetNewClosure()
        $cancela = { $c.ContainsKey('cancela') -and $c.cancela -eq $marca.en }.GetNewClosure()
        $r = Invoke-Revertir $s $sesion @(@{ id = $id; secuencias = @($tramo | ForEach-Object { $_ + 1 }) }) $false $avanza $cancela
        $sigue = -not $r.causa -and -not $r.frenado -and -not $r.sin_confirmar -and -not $r.cancelado
    }
    $s.Disco.Bloquear("$RaizPrueba\$id\respaldo.json", $null)
    $entradas = @(Get-RespaldoEnDisco $s)[0].entradas
    foreach ($p in $c.revierte) { $i = Get-Intento $entradas[$p]; if ($i) { $intentos += $i } }
    @{ intentos = $intentos; registro = $reg.Volcado(); mal = @(Get-MalEnGuardados $s) },
    @{ intentos = $c.espera; registro = (Get-Volcado $(if ($c.ContainsKey('registro_final')) { $c.registro_final } else { $c.registro })); mal = @() }
}
function Test-VectorSesion($c, $at, $doc) {
    $reg = New-RegistroSimulado $c.registro $c.fallas; $eq = New-EquipoSimulado $c.equipo; $s = New-SistemaPrueba $reg $c.usuario_destino $eq; $sesion = Open-Sesion $s
    $s.Afuera = New-LecturaConFallas $reg $c.fallas
    if ($c.falla_respaldo -is [string]) { $s.Disco.SinLugar = 1 }
    $marca = $script:Marca; $marca.en = 'preparar'
    $cancela = { $c.ContainsKey('cancela') -and $c.cancela -ceq $marca.en }.GetNewClosure()
    $op = @{}; if ($c.opciones) { $op = $c.opciones }
    [void](Invoke-Aplicar $s $sesion @($c.aplica | ForEach-Object { $at[$_] }) (Get-AlAvanzar $s $c) $cancela $op)
    $d = @(Get-RespaldoEnDisco $s); $estado = $null; $entradas = @()
    if ($d.Count) { $estado = $d[0].estado; $entradas = @($d[0].entradas) }
    $obtenido = @{ estado = $estado; entradas = @($entradas | ForEach-Object { Get-EntradaVector $_ }); registro_aplicado = $reg.Volcado(); equipo_aplicado = $eq.Volcado() }
    $esperado = @{}; foreach ($k in $c.espera.Keys) { $esperado[$k] = $c.espera[$k] }
    # Los átomos que el respaldo guardó sin reversión, por su nombre en el vector y en orden (ADR 0022)
    if ($c.espera.ContainsKey('irreversibles')) {
        $nom = @{}; foreach ($n in $at.Keys) { $nom[$at[$n].id] = $n }
        $obtenido.irreversibles = @([OptimizerRebuild.Texto]::Ordenar([string[]]@($entradas | Where-Object { $_.estrategia -ceq 'ninguna' } | ForEach-Object { $nom[$_.id_atomo] })))
    }
    foreach ($k in 'registro_aplicado', 'registro_final') { $esperado[$k] = Get-Volcado $(if ($c.espera.ContainsKey($k)) { $c.espera[$k] } else { $c.registro }) }
    foreach ($k in 'equipo_aplicado', 'equipo_final') { $esperado[$k] = Get-VolcadoEquipo $(if ($c.espera.ContainsKey($k)) { $c.espera[$k] } else { $c.equipo }) }
    # Se vuelve a abrir, haya habido corte o no
    $s.Disco.SinLugar = 0; $sesion = Open-Sesion $s
    if ($estado -ceq 'en_curso') { $obtenido.al_reabrir = @(@(Get-RespaldoEnDisco $s)[0].entradas | ForEach-Object { $_.resultado }) }
    $obtenido.intentos = @()
    if ($d.Count) {
        [void](Invoke-Revertir $s $sesion @(@{ id = $d[0].id }))
        $entradas = @(@(Get-RespaldoEnDisco $s)[0].entradas); [array]::Reverse($entradas)
        foreach ($e in $entradas) { $obtenido.intentos += , (Get-Intento $e) }
    }
    $obtenido.registro_final = $reg.Volcado(); $obtenido.equipo_final = $eq.Volcado(); $obtenido.mal = @(Get-MalEnGuardados $s); $esperado.mal = @()
    $obtenido.reserva = @($s.Disco.Contenido() | Where-Object { $_ -notmatch '(\\|respaldo\.json)$' }); $esperado.reserva = @()
    $obtenido, $esperado
}
function Test-VectorEspacio($c, $at, $doc) {
    if ($c.operacion -ceq 'aplicar') { $n = Get-EspacioAplicar $c.tamano ([long[]]$c.claves_creadas) ([long]$c.otros) }
    else { $n = Get-EspacioRevertir (Get-Maximo $c.tamano ([long[]]$c.claves_creadas)) }
    @{ necesario = $n; alcanza = $c.libre -ge $n }, $c.espera
}
function Test-VectorReversionEntrada($c, $at, $doc) {
    $reg = New-RegistroSimulado $c.registro $c.fallas
    $r = Invoke-ReversionEntrada @{ Esquemas = $Esquemas; Registro = $reg; Afuera = (New-LecturaDe $reg) } $c.motor_acciones $c.entrada ([bool]$c.confirma)
    if ($r -and $r.error) { $r.error = Get-SinDetalle $r.error }
    @($r, $reg.Volcado()), @($c.espera, (Get-Volcado $(if ($c.ContainsKey('registro_final')) { $c.registro_final } else { $c.registro })))
}
function Test-VectorDeshecho($c, $at, $doc) {
    $entradas = foreach ($e in $c.entradas) {
        $u = $c.usuario_destino; if ($e.usuario_destino) { $u = $e.usuario_destino }
        $x = @{ id_atomo = $at[$e.atomo].id; objetivo_resuelto = (Resolve-Objetivo $at[$e.atomo] $u); resultado = $e.resultado }
        if ($e.reversiones) { $x.reversiones = @($e.reversiones | ForEach-Object { @{ resultado = $_ } }) }
        $x
    }
    (Test-Deshecho $at[$c.atomo].id (Resolve-Objetivo $at[$c.atomo] $c.usuario_destino) (Get-UltimosCambios $entradas) $c.deteccion), $c.espera
}
function Test-VectorApertura($c, $at, $doc) {
    if (-not $c.ContainsKey('manifiesto')) { return $(if (Test-VersionAdmitida $c.respaldo_version_esquema) { 'usar' } else { 'rechazar' }), $c.espera }
    $b = @{}; foreach ($k in $c.contenido.Keys) { $b[$k] = $Estricto.GetBytes($c.contenido[$k]) }
    (Test-Catalogo $c.manifiesto $b), $c.espera
}
# Un respaldo que escribió una versión anterior (P-57): se deja en el disco, se abre como al arrancar y se revierte entero
function Test-VectorRespaldoAnterior($c, $at, $doc) {
    $texto = [OptimizerRebuild.Json]::Archivo($c.respaldo); $apertura = (Read-Documento $Esquemas $Estricto.GetBytes($texto)).como
    $reg = New-RegistroSimulado $c.registro; $eq = New-EquipoSimulado $c.equipo; $s = New-SistemaPrueba $reg $null $eq; [void](Initialize-Raiz $s)
    $dir = "$RaizPrueba\$($c.respaldo.id)"; $s.Disco.SembrarCarpeta($dir, $null); $s.Disco.SembrarArchivo("$dir\respaldo.json", $Estricto.GetBytes($texto))
    $sesion = Open-Sesion $s; [void](Invoke-Revertir $s $sesion @(@{ id = $c.respaldo.id }))
    $entradas = @(@(Get-RespaldoEnDisco $s)[0].entradas); [array]::Reverse($entradas)
    $o = @{ apertura = $apertura; intentos = @($entradas | ForEach-Object { , (Get-Intento $_) }); registro_final = $reg.Volcado() }
    $e = @{ apertura = $c.espera.apertura; intentos = $c.espera.intentos; registro_final = (Get-Volcado $c.espera.registro_final) }
    if ($c.espera.ContainsKey('equipo_final')) { $o.equipo_final = $eq.Volcado(); $e.equipo_final = Get-VolcadoEquipo $c.espera.equipo_final }
    $o, $e
}
function Test-VectorAjuste($c, $at, $doc) {
    $vis = @($c.detecciones.Keys); if ($c.ContainsKey('visibles')) { $vis = @($c.visibles) }
    (Get-EstadoValores $c.ajuste $c.detecciones $vis ([bool]$c.ausente)), $c.espera
}
function Test-VectorRequiere($c, $at, $doc) { (Get-Requiere $c.entradas), $c.espera }
function Test-VectorInterrupcion($c, $at, $doc) { @(Get-Cierre $c.entradas), $c.espera }
function Test-VectorFiltro($c, $at, $doc) {
    $det = @{}; foreach ($n in $c.detecciones.Keys) { $det[$at[$n].id] = $c.detecciones[$n] }
    $m = Get-Motivos $Esquemas @($at.Values) $c.entorno $c.opciones $det
    $o = @{}; foreach ($n in $c.espera.Keys) { $o[$n] = $m[$at[$n].id] }
    $o, $c.espera
}
function Test-VectorPlan($c, $at, $doc) {
    $nombre = @{}; $porId = @{}; foreach ($n in $at.Keys) { $nombre[$at[$n].id] = $n; $porId[$at[$n].id] = $at[$n] }
    $car = foreach ($x in $doc.agrupacion.caracteristicas) { @{ id = $x.id; tema = $x.tema; aplicacion = $x.aplicacion; atomos = @($x.atomos | ForEach-Object { $at[$_].id }) } }
    $p = Get-Plan $c.seleccion $doc.agrupacion.temas $car $porId (Get-Motivos $Esquemas @($at.Values) $c.entorno @{} @{})
    if ($p.conflictos) { return @{ conflictos = @($p.conflictos | ForEach-Object { , [OptimizerRebuild.Texto]::Ordenar(@($_ | ForEach-Object { $nombre[$_] })) }) }, $c.espera }
    $o = @{ orden = @($p.orden | ForEach-Object { $nombre[$_] }); arrastrados = @([OptimizerRebuild.Texto]::Ordenar([string[]]@($p.arrastrados | ForEach-Object { $nombre[$_] }))) }
    if ($c.ContainsKey('resultados')) {
        # Lo que hace la fase 2 con las dependencias, sin escribir nada
        $o.resultados = @{}; $hechas = @{}
        foreach ($x in $p.orden) {
            $r = 'aplicado'; if ($c.resultados.ContainsKey($nombre[$x])) { $r = $c.resultados[$nombre[$x]] }
            if (Test-DependenciaCortada $porId[$x] $hechas) { $r = 'omitido' }
            $hechas[$x] = @{ resultado = $r }; $o.resultados[$nombre[$x]] = $r
        }
    }
    $o, $c.espera
}
function Test-VectorVista($c, $at, $doc) {
    $s = New-SistemaPrueba (New-RegistroSimulado $c.registro $c.fallas) $c.usuario_destino
    $otro = $c.registro; if ($c.ContainsKey('registro_independiente')) { $otro = $c.registro_independiente }
    $s.Afuera = New-LecturaDe (New-RegistroSimulado $otro $c.fallas_independiente)
    $n = @{}; foreach ($k in $at.Keys) { $n[$at[$k].id] = $k }
    $r = Compare-Vista $s @($at.Values); $accion = 'seguir'; if ($r.duda) { $accion = 'bloquear'; if ($c.simulacion) { $accion = 'avisar' } }
    @{ accion = $accion; difieren = @([OptimizerRebuild.Texto]::Ordenar([string[]]@($r.difieren | ForEach-Object { $n[$_] }))); sin_comparar = @([OptimizerRebuild.Texto]::Ordenar([string[]]@($r.sin_comparar | ForEach-Object { $n[$_] }))) }, $c.espera
}
function Test-VectorArbol($c, $at, $doc) {
    $nombre = @{}; $porId = @{}; $det = @{}; foreach ($n in $at.Keys) { $nombre[$at[$n].id] = $n; $porId[$at[$n].id] = $at[$n] }
    if ($c.detecciones) { foreach ($n in $c.detecciones.Keys) { $det[$at[$n].id] = $c.detecciones[$n] } }
    $op = @{}; if ($c.opciones) { $op = $c.opciones }
    $car = foreach ($x in $doc.agrupacion.caracteristicas) { @{ id = $x.id; tema = $x.tema; orden = $x.orden; aplicacion = $x.aplicacion; atomos = @($x.atomos | ForEach-Object { $at[$_].id }) } }
    $mot = Get-Motivos $Esquemas @($at.Values) $c.entorno $op $det; $a = New-Arbol $doc.agrupacion.temas $car $porId $mot $det
    if ($c.ContainsKey('toca')) {
        $r = Switch-Nodo $a $c.toca.clase $c.toca.id $c.marcadas; $p = Get-Plan $r.Marcadas $doc.agrupacion.temas $car $porId $mot
        return @{ marcadas = @($r.Marcadas); desmarcadas = @($r.Desmarcadas); elegir = @($r.Elegir); plan = @($p.orden | ForEach-Object { $nombre[$_] }) }, $c.espera
    }
    $m = New-Conjunto @($c.marcadas | Where-Object { $a.Ven.Contains($_) })
    $o = @($a.Temas | ForEach-Object { @{ id = $_.id; ocultas = $_.ocultas; nodos = @($_.nodos | ForEach-Object {
                        $x = @{ clase = $_.clase; id = $_.id; estado = (Get-EstadoNodo $a $_ $m) }
                        if ($_.clase -cne 'opcion') { $x.visibles = $_.partes.Count; $x.aplicadas = $_.aplicadas; $x.ocultas = $_.ocultas; $x.partes = @($_.partes) }
                        $x }) } })
    $o, $c.espera
}
function Test-VectorRaiz($c, $at, $doc) {
    $i = $null
    if ($c.ContainsKey('carpeta')) {
        $i = New-Object OptimizerRebuild.InfoCarpeta -Property @{ EsCarpeta = $true; EsEnlace = $c.carpeta.es_enlace; AclProtegida = $c.carpeta.acl_protegida; Propietario = $c.carpeta.propietario; Escriben = [string[]]$c.carpeta.escriben }
    }
    (Test-Raiz $i), $c.espera
}
function Test-VectorCarpeta($c, $at, $doc) {
    $x = $c.carpeta; $como = @{}; $estado = [string]$x.estado
    foreach ($k in 'temporal', 'respaldo') {
        $como[$k] = 'falta'; if (-not $x.ContainsKey($k)) { continue }
        $como[$k] = $x[$k]
        if ($x[$k] -isnot [string]) { $d = Read-Documento $Esquemas $Estricto.GetBytes($x[$k].texto); $como[$k] = $d.como; if ($d.doc) { $estado = $d.doc.estado } }
    }
    (Get-AccionCarpeta (-not ($x.ContainsKey('listable') -and -not $x.listable)) $como.respaldo $como.temporal $estado ([bool]$x.reserva) ([bool]$x.otros)), $c.espera
}

$script:Temas = @{ codificacion = 'Test-VectorCodificacion'; deteccion = 'Test-VectorDeteccion'; ida_y_vuelta = 'Test-VectorIdaYVuelta'; reversion_varias = 'Test-VectorReversionVarias'
    sesion = 'Test-VectorSesion'; espacio = 'Test-VectorEspacio'; reversion_entrada = 'Test-VectorReversionEntrada'; deshecho = 'Test-VectorDeshecho'; apertura = 'Test-VectorApertura'
    vista = 'Test-VectorVista'; arbol = 'Test-VectorArbol'; ajuste = 'Test-VectorAjuste'; respaldo_anterior = 'Test-VectorRespaldoAnterior'; requiere = 'Test-VectorRequiere'; interrupcion = 'Test-VectorInterrupcion'; filtro = 'Test-VectorFiltro'; plan = 'Test-VectorPlan'; raiz = 'Test-VectorRaiz'; carpeta = 'Test-VectorCarpeta' }

# Corre un archivo entero: @{ total; mal = textos }
# Con Caso, solo ese caso del archivo
function Invoke-Vectores([string]$Ruta, [string]$Caso) {
    $doc = Read-Json $Ruta; $at = @{}; if ($doc.atomos) { $at = $doc.atomos }
    $r = @{ total = 0; mal = @() }
    foreach ($c in $doc.casos) {
        if ($Caso -and $c.caso -cne $Caso) { continue }
        $r.total++
        try { $par = & $Temas[$doc.tema] $c $at $doc; $o = [OptimizerRebuild.Json]::Compacto($par[0]); $e = [OptimizerRebuild.Json]::Compacto($par[1]) }
        catch { $o = "error: $_ $($_.ScriptStackTrace)"; $e = '' }
        if (-not [OptimizerRebuild.Texto]::Iguales($o, $e)) { $r.mal += "$($c.caso)`n   dio     $o`n   espera  $e" }
    }
    $r
}
