# SPDX-License-Identifier: GPL-3.0-or-later
# Aplicar un plan y revertir respaldos (ADR 0007 y 0011).
#
# AlAvanzar recibe (evento, datos): 'preparado' cuando el respaldo ya está en el disco y todavía no se
# cambió nada; 'entrada' con la posición, antes de cada una. Cancelar devuelve $true si la persona canceló.

# Reemplaza la entrada por un omitido: no se intentó escribir, así que no hay nada que revertir
function Set-Omitida($Entrada, [string]$Codigo, [string]$Mensaje) {
    $Entrada['resultado'] = 'omitido'; $Entrada['error'] = @{ codigo = $Codigo }; [void]$Entrada.Remove('estado_previo')
    if ($Mensaje) { $Entrada.error['mensaje'] = $Mensaje }
}
function Test-DependenciaCortada($Atomo, $Hechas) {
    foreach ($d in $Atomo.relaciones.depende_de) { if ($Hechas[$d] -and 'fallido', 'omitido' -ccontains $Hechas[$d].resultado) { return $true } }
    $false
}
# Fase 1: las entradas de todo el plan con su estado previo. No cambia nada
# Opciones: las de la persona; mostrar_irreversibles deja quitar sin reversión una aplicación sin copia local (ADR 0021)
function New-Entradas($Sistema, $Atomos, $Opciones = @{}) {
    # Quitar una aplicación de la cuenta queda sin vuelta solo si en el mismo plan sacarla de la imagen quedó pendiente:
    # una primera preparación lo dice (ADR 0022, B-01 de T-018-parte-3)
    $sinImagen = @{}
    if (-not $Opciones.primera -and @($Atomos | Where-Object { $_.tipo -ceq 'appx' -and $_.accion -ceq 'desaprovisionar' }).Count -and @($Atomos | Where-Object { $_.tipo -ceq 'appx' -and $_.accion -ceq 'desinstalar' }).Count) {
        $op = @{ primera = $true }; foreach ($k in @($Opciones.Keys)) { if ($k -cne 'primera') { $op[$k] = $Opciones[$k] } }
        foreach ($x in @(New-Entradas $Sistema $Atomos $op)) { if ($x.tipo -ceq 'appx' -and $x.accion -ceq 'desaprovisionar' -and $x.resultado -ceq 'pendiente') { $sinImagen[$x.objetivo_resuelto.nombre] = 1 } }
    }
    $hechas = @{}; $n = 0; $sid = ''; if ($Sistema.UsuarioDestino) { $sid = $Sistema.UsuarioDestino.sid }
    Clear-LecturasPaquetes $Sistema.Equipo
    foreach ($a in $Atomos) {
        $n++
        $requiere = $a.efectos.requiere
        if ('nada', 'reiniciar_explorer', 'cerrar_sesion', 'reiniciar' -cnotcontains $requiere) { $requiere = 'reiniciar' }
        $e = @{ secuencia = $n; id_atomo = $a.id; tipo = $a.tipo; accion = $a.accion; requiere = $requiere
            estrategia = $a.reversion.estrategia; momento_utc = (Get-Momento $Sistema); resultado = 'pendiente' }
        foreach ($k in 'valor', 'tipo_dato') { if ($a.ContainsKey($k)) { $e[$k] = $a[$k] } }
        # Con código, la entrada lleva lo que hace falta para revertir sin el catálogo: el código y la detección (ADR 0021)
        if ($a.reversion.estrategia -ceq 'codigo') {
            $e.codigo_reversion = [OptimizerRebuild.Json]::Copiar($a.reversion.codigo); $e.deteccion = @{}
            foreach ($k in 'consulta', 'captura') { if ($a.deteccion.$k) { $e.deteccion[$k] = [OptimizerRebuild.Json]::Copiar($a.deteccion.$k) } }
        }
        if (-not $Sistema.Atomos) { $Sistema.Atomos = @{} }; $Sistema.Atomos[$a.id] = $a
        $hechas[$a.id] = $e
        if (-not (Test-Soportado $a)) { Set-Omitida $e 'NO_SOPORTADO_EN_MOTOR'; $e; continue }
        if (Test-SinUsuario $a $sid) { Set-Omitida $e 'USUARIO_DESTINO_DESCONOCIDO'; $e; continue }
        $e.objetivo_resuelto = Get-ObjetivoResuelto $a $sid
        # La dependencia gana a cualquier otro motivo
        if (Test-DependenciaCortada $a $hechas) { Set-Omitida $e 'DEPENDENCIA_FALLIDA'; $e; continue }
        $p = Get-Lectura $Sistema $a $e.objetivo_resuelto
        if ($p.deteccion -ceq 'sin_copia_local' -and $Opciones.mostrar_irreversibles) {
            # Opciones.confirmados: lo que la persona confirmó sabiendo que no vuelve. Si la copia se fue después, no se aplica
            if ($Opciones.ContainsKey('confirmados') -and @($Opciones.confirmados) -cnotcontains $a.id) { Set-Omitida $e 'MODIFICADO_ANTES'; $e; continue }
            $e.estrategia = 'ninguna'
        }
        elseif ($p.codigo) { Set-Omitida $e $p.codigo; $e; continue }
        # Quitarla de la cuenta y de la imagen en el mismo plan: la de la cuenta se queda sin la copia de la que vuelve (ADR 0022)
        if ($a.tipo -ceq 'appx' -and $a.accion -ceq 'desinstalar' -and $e.estrategia -cne 'ninguna' -and $p.captura.instalado -and $sinImagen[$a.objetivo.nombre]) {
            if (-not $Opciones.mostrar_irreversibles) { Set-Omitida $e 'FUENTE_NO_DISPONIBLE'; $e; continue }
            if ($Opciones.ContainsKey('confirmados') -and @($Opciones.confirmados) -cnotcontains $a.id) { Set-Omitida $e 'MODIFICADO_ANTES'; $e; continue }
            $e.estrategia = 'ninguna'
        }
        $e.estado_previo = $p.captura; $t = $script:Tipos[$a.tipo]; if ($t.Previo) { $e.estado_previo = & $t.Previo $p.captura }
        if ($p.deteccion -ceq 'aplicado') { $e.resultado = 'ya_estaba_aplicado' }
        $e
    }
}
function New-Respaldo($Sistema, $Entradas) {
    $id = [string](& $Sistema.NuevoId); $en = $Sistema.Entorno
    # Servicios y tareas son del contrato 1.2.0; uno que solo tiene registro lo sigue leyendo un motor 1.0.0
    $version = '1.0.0'; if (@($Entradas | Where-Object { $_.tipo -cne 'registro' }).Count) { $version = '1.2.0' }
    # Aplicaciones, características, capacidades y comandos: con el contrato que las escribe, 1.4.0 (ADR 0022). Un motor 1.3
    # lo lee igual: solo rechaza otra MAYOR
    if (@($Entradas | Where-Object { 'appx', 'caracteristica_opcional', 'capacidad', 'comando' -ccontains $_.tipo }).Count) { $version = '1.4.0' }
    $d = @{ formato = 'respaldo'; version_esquema = $version; id = $id; creado_utc = (Get-Momento $Sistema); estado = 'en_curso'
        motor = $Sistema.Motor; proceso = @{ sid = $Sistema.ProcesoSid }; catalogo = $Sistema.Catalogo; entradas = @($Entradas)
        entorno = @{ edition_id = $en.edition_id; build = $en.build; ubr = $en.ubr; arquitectura = $en.arquitectura; instalacion = $en.instalacion; administracion = $en.administracion } }
    if ($en.familia) { $d.entorno.familia = $en.familia }
    if ($Sistema.UsuarioDestino) { $d.usuario_destino = $Sistema.UsuarioDestino }
    # Copiado: de acá en más tiene la misma forma que uno leído del disco
    @{ Carpeta = $Sistema.Raiz + '\' + $id; Doc = [OptimizerRebuild.Json]::Copiar($d); Bytes = 0 }
}

# Devuelve @{ causa; datos; respaldo; frenado; sin_confirmar }. frenado: no se pudo guardar; sin_confirmar: un
# cambio no llegó a Windows o no se pudo comprobar (ADR 0016). causa: $null si se aplicó; si no, por qué no se tocó nada:
#   vacio, bloqueo (datos: @{ clave; datos }), o cancelado
function Invoke-Aplicar($Sistema, $Sesion, $Atomos, [scriptblock]$AlAvanzar = {}, [scriptblock]$Cancelar = { $false }, $Opciones = @{}) {
    $atomos = @($Atomos)
    if (-not $atomos.Count) { return @{ causa = 'vacio' } }
    if ($Sesion.Bloqueo) { return @{ causa = 'bloqueo'; datos = $Sesion.Bloqueo } }
    $r = New-Respaldo $Sistema (New-Entradas $Sistema $atomos $Opciones)
    $entradas = $r.Doc.entradas
    $noDisponible = { param($detalle) @{ causa = 'bloqueo'; datos = @{ clave = 'error.respaldo_no_disponible'; datos = @{ detalle = $detalle } } } }
    if ($Sistema.Esquemas.Validar('respaldo.schema.json', $r.Doc).Length) { return & $noDisponible 'R-RSP-ESTRUCTURA' }

    # Espacio, reserva y respaldo: si algo falla no se aplica nada y se borra lo escrito
    $raiz = Initialize-Raiz $Sistema
    if ($raiz.estado -cne 'usar') { return @{ causa = 'bloqueo'; datos = @{ clave = 'ui.bloqueo.carpeta'; datos = @{ ruta = $raiz.ruta } } } }
    $pendientes = @($entradas | Where-Object { $_.resultado -ceq 'pendiente' })
    $tamano = $script:Utf8.GetByteCount([OptimizerRebuild.Json]::Archivo($r.Doc))
    $otros = 0; foreach ($x in $Sesion.Respaldos) { if (Test-ConRestantes $x) { $otros += $x.Bytes } }
    $largos = [long[]]@($pendientes | ForEach-Object { Get-LargoClaves $_ })
    $necesario = Get-EspacioAplicar $tamano $largos $otros
    try {
        $libre = $Sistema.Disco.Libre($Sistema.Raiz)
        if ($libre -lt $necesario) {
            return @{ causa = 'bloqueo'; datos = @{ clave = 'ui.bloqueo.espacio'; datos = @{ unidad = [IO.Path]::GetPathRoot($Sistema.Raiz); libre = $libre; necesario = $necesario } } }
        }
        $Sistema.Disco.CrearCarpeta($r.Carpeta)
        $Sistema.Disco.Reservar($r.Carpeta + '\reserva.bin', (Get-Maximo $tamano ([long[]]@($largos | ForEach-Object { 0 }))))
        Save-Respaldo $Sistema $r
    }
    catch { $d = Get-Detalle $_; Remove-CarpetaRespaldo $Sistema $r.Carpeta; return & $noDisponible $d }
    & $AlAvanzar 'preparado' @{ total = $entradas.Count }
    if (& $Cancelar) { Remove-CarpetaRespaldo $Sistema $r.Carpeta; return @{ causa = 'cancelado' } }
    $Sesion.Respaldos = @($r) + @($Sesion.Respaldos)

    # Fase 2
    $creadas = New-Object 'Collections.Generic.HashSet[string]' ([StringComparer]::Ordinal)
    $hechas = @{}; $freno = $null; $cancelado = $false; $dudoso = $null
    for ($i = 0; $i -lt $entradas.Count; $i++) {
        $e = $entradas[$i]; $hechas[$atomos[$i].id] = $e
        & $AlAvanzar 'entrada' @{ posicion = $i; entrada = $e; total = $entradas.Count }
        if ($e.resultado -ceq 'pendiente') {
            if (Test-DependenciaCortada $atomos[$i] $hechas) { Set-Omitida $e 'DEPENDENCIA_FALLIDA' }
            else {
                $h = & $script:Tipos[$e.tipo].Cambiar $Sistema $e $creadas; $dudoso = $h.sin_confirmar
                if ($h.resultado -ceq 'omitido') { Set-Omitida $e $h.error.codigo }
                else { $e['resultado'] = $h.resultado; if ($h.error) { $e['error'] = $h.error } }
            }
            $e['momento_utc'] = Get-Momento $Sistema
            $g = Save-SiSePuede $Sistema $r
            if ($g.como -cne 'bien') { $freno = $g.detalle; break }
            if ($dudoso) { break }
        }
        if (& $Cancelar) { $cancelado = $true; break }
    }
    $codigo = 'CANCELADO'; $mensaje = ''; if ($freno) { $codigo = 'RESPALDO_NO_DISPONIBLE' } elseif ($dudoso) { $codigo = 'ERROR_INTERNO'; $mensaje = $dudoso.detalle }
    if ($freno -or $cancelado -or $dudoso) {
        foreach ($e in $entradas) { if ($e.resultado -ceq 'pendiente') { Set-Omitida $e $codigo $mensaje; $e['momento_utc'] = Get-Momento $Sistema } }
        $r.Doc['estado'] = 'incompleto'
    }
    else { $r.Doc['estado'] = 'completo' }
    $reserva = $r.Carpeta + '\reserva.bin'
    if (-not $freno) { $g = Save-SiSePuede $Sistema $r; if ($g.como -cne 'bien') { $freno = $g.detalle; $r.Doc['estado'] = 'incompleto' } }
    # Con la reserva borrada hay lugar para guardar una última vez. Si igual no se puede, queda en_curso en
    # el disco, con todos los estados previos, y se cierra al volver a abrir
    try { $Sistema.Disco.Borrar($reserva) } catch { $null = $_ }
    if ($freno) {
        $g = Save-SiSePuede $Sistema $r
        if ($g.como -cne 'bien') { $Sesion.Bloqueo = @{ clave = 'error.respaldo_no_disponible'; datos = @{ detalle = $g.detalle } } }
    }
    @{ causa = $null; respaldo = $r; frenado = $freno; cancelado = $cancelado; guardado = $g.como -ceq 'bien'; sin_confirmar = $dudoso }
}

# ---------- revertir ----------
function Test-Revertible($Entrada) {
    if ('pendiente', 'aplicado', 'fallido' -cnotcontains $Entrada.resultado -or $Entrada.estrategia -ceq 'ninguna') { return $false }
    $i = Get-UltimoIntento $Entrada
    -not ($i -and $i.resultado -ceq 'revertido')
}
# Un intento sobre una entrada que pudo escribir otro motor. $null si la entrada no se revierte
function Invoke-ReversionEntrada($Sistema, $Acciones, $Entrada, [bool]$Confirma) {
    if (@($Acciones[$Entrada.tipo]) -cnotcontains $Entrada.accion -or $Sistema.Esquemas.Validar('respaldo.schema.json#/$defs/entrada', $Entrada).Length) {
        return @{ resultado = 'omitido'; error = @{ codigo = 'NO_SOPORTADO_EN_MOTOR' } }
    }
    if (-not (Test-Revertible $Entrada)) { return $null }
    & $script:Tipos[$Entrada.tipo].Reponer $Sistema $Entrada $Confirma
}
# Solo registro: es el único tipo que deja claves_restantes. Vuelve a intentar las claves que quedaron de reversiones anteriores. Devuelve los respaldos que cambiaron. Si un
# borrado no llegó a Windows la lista queda como estaba, y se anota en Salida.sin_confirmar. Con Restantes (posiciones de
# las entradas que pueden tener claves, de Invoke-Revertir) recorre solo esas, en el mismo orden; sin él, todas
function Update-Restantes($Sistema, $Respaldos, $Menos, $Salida) {
    foreach ($r in $Respaldos) {
        $cambio = $false
        $lista = $r.Doc.entradas; if ($null -ne $r.Restantes) { $lista = @(foreach ($j in $r.Restantes) { $r.Doc.entradas[$j] }) }
        foreach ($e in $lista) {
            $i = Get-UltimoIntento $e
            if (-not $i -or -not $i.claves_restantes -or [object]::ReferenceEquals($e, $Menos)) { continue }
            # Sin la colmena cargada no se sabe si siguen estando: la lista no se toca
            if (Test-SinColmena $Sistema.Registro $e.objetivo_resuelto) { continue }
            $quedan = @(Clear-ClavesVacias $Sistema.Registro (Get-RaizRegistro $e.objetivo_resuelto) $i.claves_restantes)
            if ($quedan.Count -eq $i.claves_restantes.Count) { continue }
            $mal = Test-ClavesAfuera $Sistema.Afuera $e.objetivo_resuelto $i.claves_restantes $quedan
            if ($mal) { $Salida.sin_confirmar = $mal; continue }
            $cambio = $true
            if ($quedan.Count) { $i['claves_restantes'] = [object[]]$quedan } else { [void]$i.Remove('claves_restantes') }
        }
        if ($cambio) { $r }
    }
}
# Lo que se va a revertir, en orden: el respaldo más nuevo primero y, adentro, la secuencia al revés.
# Seleccion: @{ id; secuencias }; sin secuencias, el respaldo entero
function Get-OrdenReversion($Respaldos, $Seleccion) {
    foreach ($r in Sort-Respaldos $Respaldos) {
        $s = @($Seleccion | Where-Object { $_.id -ceq $r.Doc.id }); if (-not $s.Count) { continue }
        for ($i = $r.Doc.entradas.Count - 1; $i -ge 0; $i--) {
            $e = $r.Doc.entradas[$i]
            if ($s[0].secuencias -and @($s[0].secuencias) -notcontains $e.secuencia) { continue }
            if (Test-Revertible $e) { @{ respaldo = $r; entrada = $e } }
        }
    }
}
# Devuelve @{ causa; datos; intentos = @(@{ respaldo; entrada; intento }); frenado; cancelado; sin_confirmar; avisos }.
# Confirma: revertir también lo que alguien cambió después. avisos: respaldos que dejaron de poder leerse.
function Invoke-Revertir($Sistema, $Sesion, $Seleccion, [bool]$Confirma = $false, [scriptblock]$AlAvanzar = {}, [scriptblock]$Cancelar = { $false }) {
    if ($Sesion.Bloqueo) { return @{ causa = 'bloqueo'; datos = $Sesion.Bloqueo } }
    $raiz = Get-EstadoRaiz $Sistema
    if ($raiz.estado -ceq 'rechazar') { return @{ causa = 'bloqueo'; datos = @{ clave = 'ui.bloqueo.carpeta'; datos = @{ ruta = $raiz.ruta } } } }

    # Se vuelven a leer enteros. Solo frena que no se pueda leer uno de los que se van a revertir
    $leidos = @(); $avisos = @()
    foreach ($r in $Sesion.Respaldos) {
        $f = $r.Carpeta + '\respaldo.json'; $x = Read-Archivo $Sistema $f
        $elegido = @($Seleccion | Where-Object { $_.id -ceq $r.Doc.id }).Count -gt 0
        if ($x.como -ceq 'entero' -and $x.doc.estado -cne 'en_curso') { $leidos += @{ Carpeta = $r.Carpeta; Doc = $x.doc; Bytes = $x.bytes } }
        elseif ($elegido) { return @{ causa = 'bloqueo'; datos = @{ clave = 'ui.respaldo.ilegible'; datos = @{ ruta = $r.Carpeta } } } }
        # Uno ilegible no se borra ni se repara (ADR 0007): queda afuera, para no pisarlo con la copia en memoria
        else { $avisos += @{ clave = 'ui.respaldo.ilegible'; datos = @{ ruta = $r.Carpeta } } }
    }
    $orden = @(Get-OrdenReversion $leidos $Seleccion)
    # Las entradas que todavía tienen claves por borrar: con 333 entradas, recorrerlas todas en cada paso era lo que más
    # tardaba al revertir
    foreach ($r in $leidos) {
        $r.Restantes = New-Object 'Collections.Generic.SortedSet[int]'
        for ($j = 0; $j -lt $r.Doc.entradas.Count; $j++) { $u = Get-UltimoIntento $r.Doc.entradas[$j]; if ($u -and $u.claves_restantes) { [void]$r.Restantes.Add($j) } }
    }
    if (-not $orden.Count) { return @{ causa = 'vacio' } }

    # Espacio de todos los que se van a actualizar, y una sola reserva en la carpeta del primero
    $maximo = 0
    foreach ($r in $leidos) {
        $suyas = @($orden | Where-Object { [object]::ReferenceEquals($_.respaldo, $r) })
        if ($suyas.Count -or (Test-ConRestantes $r)) { $maximo += Get-Maximo $r.Bytes ([long[]]@($suyas | ForEach-Object { Get-LargoClaves $_.entrada })) }
    }
    $necesario = Get-EspacioRevertir $maximo; $reserva = $orden[0].respaldo.Carpeta + '\reserva.bin'
    try {
        $libre = $Sistema.Disco.Libre($Sistema.Raiz)
        if ($libre -lt $necesario) {
            return @{ causa = 'bloqueo'; datos = @{ clave = 'ui.bloqueo.espacio_revertir'; datos = @{ unidad = [IO.Path]::GetPathRoot($Sistema.Raiz); libre = $libre; necesario = $necesario } } }
        }
        $Sistema.Disco.Reservar($reserva, $maximo)
    }
    catch {
        $d = Get-Detalle $_; try { $Sistema.Disco.Borrar($reserva) } catch { $null = $_ }
        return @{ causa = 'bloqueo'; datos = @{ clave = 'error.respaldo_no_disponible'; datos = @{ detalle = $d } } }
    }
    $Sesion.Respaldos = $leidos
    $salida = @{ causa = $null; intentos = @(); frenado = $null; cancelado = $false; sin_confirmar = $null; avisos = $avisos }
    for ($n = 0; $n -lt $orden.Count; $n++) {
        $e = $orden[$n].entrada; $r = $orden[$n].respaldo
        & $AlAvanzar 'entrada' @{ posicion = $n; entrada = $e; total = $orden.Count }
        $i = Invoke-ReversionEntrada $Sistema $script:AccionesMotor $e $Confirma
        if ($i.sin_confirmar) { $salida.sin_confirmar = $i.sin_confirmar; $i.Remove('sin_confirmar') }
        $i.momento_utc = Get-Momento $Sistema; $i.motor = $Sistema.Motor; $i.proceso = @{ sid = $Sistema.ProcesoSid }
        $e['reversiones'] = [object[]](@($e.reversiones | Where-Object { $_ }) + @([OptimizerRebuild.Json]::Copiar($i)))
        if ($i.claves_restantes) { [void]$r.Restantes.Add([int]$e.secuencia - 1) }
        $cambiados = @($r)
        if (-not $salida.sin_confirmar) { $cambiados += @(Update-Restantes $Sistema $leidos $e $salida | Where-Object { -not [object]::ReferenceEquals($_, $r) }) }
        $falto = $null
        foreach ($c in $cambiados) {
            $g = Save-SiSePuede $Sistema $c
            if ($g.como -ceq 'bien') { continue }
            if (-not $salida.frenado) { $salida.frenado = $g.detalle; try { $Sistema.Disco.Borrar($reserva) } catch { $null = $_ }; $g = Save-SiSePuede $Sistema $c }
            if ($g.como -cne 'bien') { $falto = $g.detalle }
        }
        $salida.intentos += @{ respaldo = $r; entrada = $e; intento = $i; guardado = -not $falto }
        if ($salida.frenado -or $salida.sin_confirmar) { break }
        if (& $Cancelar) { $salida.cancelado = $true; break }
    }
    try { $Sistema.Disco.Borrar($reserva) } catch { $null = $_ }
    # Lo que no se pudo anotar no cuenta: se vuelve a lo que dice el disco, y se puede repetir
    if ($salida.frenado) { $otra = Open-Sesion $Sistema; foreach ($k in 'Respaldos', 'Avisos', 'Bloqueo') { $Sesion[$k] = $otra[$k] } }
    $salida
}
