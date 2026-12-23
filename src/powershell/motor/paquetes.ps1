# SPDX-License-Identifier: GPL-3.0-or-later
# Tipos appx, caracteristica_opcional, capacidad y comando: capturar, detectar, cambiar y reponer (ADR 0021).
# $Equipo es también un OptimizerRebuild.IPaquetes: el de Windows o uno en memoria.

# Lo pendiente de reinicio cuenta como el estado al que va (H-19)
function Get-SinPendiente([string]$Como) { $Como -replace '_pendiente$', '' }
function Get-SidApp($Objetivo) { if ($Objetivo.ambito -ceq 'imagen') { return $null }; [string]$Objetivo.sid }
# El objetivo de una aplicación para la cuenta, con la del usuario destino. En el respaldo va el del átomo tal cual, como en
# servicio (el esquema no lo define todavía para estos tipos)
function Get-ObjetivoCuenta($Sistema, $Objetivo) {
    if ($Objetivo.ambito -cne 'usuario' -or -not $Sistema.UsuarioDestino) { return $Objetivo }
    $o = [OptimizerRebuild.Json]::Copiar($Objetivo); $o.sid = $Sistema.UsuarioDestino.sid; $o
}

# Lo que se leyó de aplicaciones, características y capacidades deja de valer (el equipo guarda cada lista hasta que escribe)
function Clear-LecturasPaquetes($Equipo) { if ($Equipo -is [OptimizerRebuild.IPaquetes]) { $Equipo.Olvidar() } }
# Al aplicar y al revertir se relee solo el paquete en cuestión, sin las listas enteras ni lo guardado
function Set-LecturaDirecta($Equipo, [bool]$Si) { if ($Equipo -is [OptimizerRebuild.IPaquetes]) { $Equipo.Olvidar(); $Equipo.Directo($Si) } }

# Lo que se lee del equipo. @{ existia = $false } si no está, o $null si no se pudo leer. Un comando trae además
# aplicado (de la consulta), que no se guarda: Get-PrevioPaquete lo saca
function Get-CapturaPaquete($Equipo, [string]$Tipo, $Objetivo, $Deseado) {
    switch -CaseSensitive ($Tipo) {
        'appx' {
            # La imagen va sin cuenta: PowerShell pasa $null a un string de .NET como "", que el equipo toma por cuenta desconocida
            $sid = Get-SidApp $Objetivo; if ($null -eq $sid) { $sid = [NullString]::Value }
            $p = $Equipo.App($Objetivo.nombre, $sid)
            if ($p.Estado -lt 0) { return $null }
            # Ni instalada ni aprovisionada: está como la deja quitarla, aplicado (ADR 0022)
            if (-not $p.Estado) { return @{ instalado = $false; aprovisionado = $false } }
            # El nombre completo no se guarda: cambia con cada versión y se vuelve a buscar al escribir (pedido de A)
            return @{ instalado = $p.Instalado; aprovisionado = $p.Aprovisionado }
        }
        'caracteristica_opcional' { $o = $Equipo.Caracteristica($Objetivo.nombre) }
        'capacidad' { $o = $Equipo.Capacidad($Objetivo.nombre) }
        'comando' { return Get-CapturaComando $Equipo $Objetivo $Deseado }
        default { throw $Tipo }
    }
    if ($o.Estado -lt 0) { return $null }
    if (-not $o.Estado) { return @{ existia = $false } }
    @{ estado = (Get-SinPendiente $o.Como) }
}
# Consulta: 0 aplicado, 1 no aplicado, otro no se sabe. Captura: un renglón, el valor inicial (ADR 0021). $Deseado: el átomo o
# su entrada, que con estrategia codigo guarda una copia de la detección
function Get-CapturaComando($Equipo, $Objetivo, $Deseado) {
    $d = $Deseado.deteccion; if (-not $d) { return @{ aplicado = $false } }
    $id = Get-IdComando $Deseado
    $c = @{ aplicado = $false }
    if ($d.consulta) {
        $s = $Equipo.Comando($id, $d.consulta.interprete, $d.consulta.codigo, 'consulta', $null)
        if ($s.Agotado -or (0, 1 -notcontains $s.Codigo)) { return $null }
        $c.aplicado = $s.Codigo -eq 0
    }
    if ($d.captura) {
        $s = $Equipo.Comando($id, $d.captura.interprete, $d.captura.codigo, 'captura', $null)
        if ($s.Agotado -or $s.Codigo) { return $null }
        # Una sola línea: sin ninguna o con más, no se sabe qué guardar (nunca se guarda un valor vacío)
        $l = @($s.Texto -split "`r?`n" | Where-Object { $_ -ne '' })
        if ($l.Count -ne 1) { return $null }
        $c.valor_inicial = [string]$l[0]
    }
    $c
}
# El átomo de un comando, si se le pasa el átomo o su entrada
function Get-IdComando($De) { if ($De.id_atomo) { return [string]$De.id_atomo }; [string]$De.id }
# El estado_previo que se guarda: sin lo que solo sirve para detectar
function Get-PrevioPaquete($Captura) { $p = @{}; foreach ($k in $Captura.Keys) { if ('aplicado', 'existia' -cnotcontains $k) { $p[$k] = $Captura[$k] } }; $p }

function Test-CumplePaquete([string]$Accion, $Actual) {
    switch -CaseSensitive ($Accion) {
        'desinstalar' { return -not $Actual.instalado }
        'desaprovisionar' { return -not $Actual.aprovisionado }
        'deshabilitar' { return 'deshabilitada', 'deshabilitada_sin_carga' -ccontains $Actual.estado }
        'habilitar' { return $Actual.estado -ceq 'habilitada' }
        'quitar' { return $Actual.estado -ceq 'no_presente' }
        'ejecutar' { return [bool]$Actual.aplicado }
    }
    throw $Accion
}
# Se revierte desde lo que hay en el equipo: el átomo dice reversible, y su entrada, la estrategia
function Test-ReversiblePaquete($Deseado) { $Deseado.reversion.reversibilidad -ceq 'reversible' -or ($Deseado.estrategia -and $Deseado.estrategia -cne 'ninguna') }
# Por qué no se puede hacer aunque esté: si no habría de dónde volver o de dónde sacar los archivos (ADR 0021)
function Get-NoAplicaPaquete([string]$Accion, $Deseado, $Actual) {
    if ($Accion -ceq 'desinstalar' -and (Test-ReversiblePaquete $Deseado) -and -not $Actual.aprovisionado) { return 'FUENTE_NO_DISPONIBLE' }
    if ($Accion -ceq 'habilitar' -and $Actual.estado -ceq 'deshabilitada_sin_carga') { return 'FUENTE_NO_DISPONIBLE' }
}
function Test-MismoPaquete($A, $B) {
    if ($B.ContainsKey('valor_inicial') -or $A.ContainsKey('valor_inicial')) { return $A.valor_inicial -ceq $B.valor_inicial }
    $A.instalado -eq $B.instalado -and $A.aprovisionado -eq $B.aprovisionado -and $A.estado -ceq $B.estado
}

# Escribe lo que pide la acción. $null si Windows lo aceptó, o el error
function Set-Paquete($Equipo, [string]$Tipo, [string]$Accion, $Objetivo, $Entrada) {
    switch -CaseSensitive ("$Tipo/$Accion") {
        'appx/desinstalar' { $f = 'Remove-AppxPackage'; $e = $Equipo.QuitarApp($Objetivo.nombre, (Get-SidApp $Objetivo)) }
        'appx/desaprovisionar' { $f = 'Remove-AppxProvisionedPackage'; $e = $Equipo.Desaprovisionar($Objetivo.nombre) }
        'caracteristica_opcional/deshabilitar' { $f = 'Disable-WindowsOptionalFeature'; $e = $Equipo.PonerCaracteristica($Objetivo.nombre, $false) }
        'caracteristica_opcional/habilitar' { $f = 'Enable-WindowsOptionalFeature'; $e = $Equipo.PonerCaracteristica($Objetivo.nombre, $true) }
        'capacidad/quitar' { $f = 'Remove-WindowsCapability'; $e = $Equipo.QuitarCapacidad($Objetivo.nombre) }
        'comando/ejecutar' { return Get-ErrorComando ($Equipo.Comando($Entrada.id_atomo, $Objetivo.interprete, $Entrada.valor, 'aplicar', $null)) }
        default { throw "$Tipo/$Accion" }
    }
    if ($e) { New-ErrorEquipo $f $e }
}
function Get-ErrorComando($Salida) {
    if ($Salida.Agotado) { return @{ codigo = 'TIEMPO_AGOTADO' } }
    if ($Salida.Codigo) { return @{ codigo = 'COMANDO_FALLIDO'; mensaje = "codigo_salida=$($Salida.Codigo)" } }
}

# Segunda fase, para una entrada pendiente: releer, comparar, escribir y confirmar. La misma forma que Invoke-Cambio
function Invoke-CambioPaquete($Sistema, $Entrada, $Atomo) {
    Set-LecturaDirecta $Sistema.Equipo $true
    try { Invoke-CambioPaqueteDirecto $Sistema $Entrada $Atomo } finally { Set-LecturaDirecta $Sistema.Equipo $false }
}
function Invoke-CambioPaqueteDirecto($Sistema, $Entrada, $Atomo) {
    # Un comando reversible detecta con la copia de su entrada; uno irreversible no la tiene y usa el átomo de esta sesión
    if ($Entrada.deteccion) { $Atomo = $Entrada }
    $o = Get-ObjetivoCuenta $Sistema $Entrada.objetivo_resuelto; $accion = $Entrada.accion; $tipo = $Entrada.tipo
    $actual = Get-CapturaPaquete $Sistema.Equipo $tipo $o $Atomo
    if ($null -eq $actual) { return @{ resultado = 'omitido'; error = @{ codigo = 'CAPTURA_IMPOSIBLE' } } }
    if ($actual.existia -eq $false) { return @{ resultado = 'omitido'; error = @{ codigo = 'OBJETIVO_INEXISTENTE' } } }
    $no = Get-NoAplicaPaquete $accion $Entrada $actual; if ($no) { return @{ resultado = 'omitido'; error = @{ codigo = $no } } }
    # Una aplicación sin vuelta solo mira lo que toca: en el mismo plan, quitarla de la cuenta cambia lo otro (ADR 0022)
    $igual = Test-MismoPaquete $actual $Entrada.estado_previo
    if ($tipo -ceq 'appx' -and $Entrada.estrategia -ceq 'ninguna') { $k = 'aprovisionado'; if ($accion -ceq 'desinstalar') { $k = 'instalado' }; $igual = $actual[$k] -eq $Entrada.estado_previo[$k] }
    if (-not $igual) { return @{ resultado = 'omitido'; error = @{ codigo = 'MODIFICADO_ANTES' } } }
    $e = Set-Paquete $Sistema.Equipo $tipo $accion $o $Entrada
    # Encender lo que se apagó sin reiniciar: DISM da 0x80070032 y no se tocó nada (ADR 0022, B-02 de R)
    if ($e -and $tipo -ceq 'caracteristica_opcional' -and $accion -ceq 'habilitar' -and $e.mensaje -match '=50$') { return @{ resultado = 'omitido'; error = @{ codigo = 'REINICIO_PENDIENTE' } } }
    if ($e) { return @{ resultado = (Get-ResultadoError $e); error = $e } }
    # Un comando sin consulta no tiene cómo confirmarse: alcanza con que saliera con 0
    if ($tipo -ceq 'comando' -and -not ($Atomo.deteccion -and $Atomo.deteccion.consulta)) { return @{ resultado = 'aplicado' } }
    $despues = Get-CapturaPaquete $Sistema.Equipo $tipo $o $Atomo
    if ($null -eq $despues) { return @{ resultado = 'fallido'; error = @{ codigo = 'ACCESO_DENEGADO' } } }
    if ($despues.existia -eq $false -and $accion -cne 'desinstalar' -and $accion -cne 'desaprovisionar') { return @{ resultado = 'fallido'; error = @{ codigo = 'PROTEGIDO' } } }
    if ($despues.existia -ne $false -and -not (Test-CumplePaquete $accion $despues)) { return @{ resultado = 'fallido'; error = @{ codigo = 'PROTEGIDO' } } }
    @{ resultado = 'aplicado' }
}

# Un intento de revertir: la misma forma que Invoke-Reposicion. Solo para lo reversible: appx/desinstalar, las
# características y los comandos con código
# Todo sale de la entrada: revertir no necesita el catálogo (ADR 0007)
function Invoke-ReposicionPaquete($Sistema, $Entrada, [bool]$Confirma) {
    Set-LecturaDirecta $Sistema.Equipo $true
    try { Invoke-ReposicionPaqueteDirecta $Sistema $Entrada $Confirma } finally { Set-LecturaDirecta $Sistema.Equipo $false }
}
function Invoke-ReposicionPaqueteDirecta($Sistema, $Entrada, [bool]$Confirma) {
    $o = Get-ObjetivoCuenta $Sistema $Entrada.objetivo_resuelto; $previo = $Entrada.estado_previo; $tipo = $Entrada.tipo; $equipo = $Sistema.Equipo
    if ($tipo -ceq 'comando') { return Invoke-ReposicionComando $equipo $Entrada $Confirma }
    $actual = Get-CapturaPaquete $equipo $tipo $o $Entrada
    if ($null -eq $actual) { return @{ resultado = 'fallido'; error = @{ codigo = 'ACCESO_DENEGADO' } } }
    # Una aplicación quitada y desaprovisionada ya no está en el equipo: no hay de dónde registrarla
    if ($tipo -ceq 'appx' -and ($actual.existia -eq $false -or -not $actual.aprovisionado)) {
        if ($actual.existia -ne $false -and (Test-MismoPaquete $actual $previo)) { return @{ resultado = 'revertido' } }
        return @{ resultado = 'omitido'; error = @{ codigo = 'FUENTE_NO_DISPONIBLE' } }
    }
    if ($actual.existia -eq $false) { return @{ resultado = 'omitido'; error = @{ codigo = 'OBJETIVO_INEXISTENTE' } } }
    if (Test-MismoPaquete $actual $previo) { return @{ resultado = 'revertido' } }
    # Habilitar sin los archivos pediría bajarlos
    if ($tipo -ceq 'caracteristica_opcional' -and $previo.estado -ceq 'habilitada' -and $actual.estado -ceq 'deshabilitada_sin_carga') { return @{ resultado = 'omitido'; error = @{ codigo = 'FUENTE_NO_DISPONIBLE' } } }
    if (-not $Confirma -and -not (Test-CumplePaquete $Entrada.accion $actual)) { return @{ resultado = 'omitido'; error = @{ codigo = 'MODIFICADO_DESPUES' } } }
    if ($tipo -ceq 'appx') { $f = 'Add-AppxPackage'; $e = $equipo.RegistrarApp($o.nombre, (Get-SidApp $o)) }
    else {
        $f = 'Enable-WindowsOptionalFeature'; if ($previo.estado -cne 'habilitada') { $f = 'Disable-WindowsOptionalFeature' }; $e = $equipo.PonerCaracteristica($o.nombre, $previo.estado -ceq 'habilitada')
        # Apagada sin reiniciar, DISM no la vuelve a encender (0x80070032): queda para revertir después del reinicio (ADR 0021, V-8R)
        if ($e -eq 50 -and $previo.estado -ceq 'habilitada') { return @{ resultado = 'omitido'; error = @{ codigo = 'REINICIO_PENDIENTE' } } }
    }
    if ($e) { $x = New-ErrorEquipo $f $e; return @{ resultado = (Get-ResultadoError $x); error = $x } }
    $despues = Get-CapturaPaquete $equipo $tipo $o $Entrada
    if ($null -eq $despues) { return @{ resultado = 'fallido'; error = @{ codigo = 'ACCESO_DENEGADO' } } }
    if ($despues.existia -eq $false -or -not (Test-MismoPaquete $despues $previo)) { return @{ resultado = 'fallido'; error = @{ codigo = 'PROTEGIDO' } } }
    @{ resultado = 'revertido' }
}
# El código de reversión recibe el valor inicial en OPTIMIZER_VALOR_INICIAL. Si no está como lo dejó el comando ni como
# estaba, alguien lo cambió: se repone solo si se confirma (ADR 0021)
function Invoke-ReposicionComando($Equipo, $Entrada, [bool]$Confirma) {
    $o = $Entrada.objetivo_resuelto; $inicial = $Entrada.estado_previo.valor_inicial
    $actual = Get-CapturaComando $Equipo $o $Entrada
    if ($null -eq $actual) { return @{ resultado = 'fallido'; error = @{ codigo = 'CAPTURA_IMPOSIBLE' } } }
    if ($actual.valor_inicial -ceq $inicial) { return @{ resultado = 'revertido' } }
    if (-not $Confirma -and -not $actual.aplicado) { return @{ resultado = 'omitido'; error = @{ codigo = 'MODIFICADO_DESPUES' } } }
    $r = $Entrada.codigo_reversion
    $e = Get-ErrorComando ($Equipo.Comando($Entrada.id_atomo, $r.interprete, $r.codigo, 'revertir', $inicial)); if ($e) { return @{ resultado = 'fallido'; error = $e } }
    $despues = Get-CapturaComando $Equipo $o $Entrada
    if ($null -eq $despues) { return @{ resultado = 'fallido'; error = @{ codigo = 'CAPTURA_IMPOSIBLE' } } }
    if ($despues.valor_inicial -cne $inicial) { return @{ resultado = 'fallido'; error = @{ codigo = 'PROTEGIDO' } } }
    @{ resultado = 'revertido' }
}

# Deja en la copia en memoria lo que se leyó del equipo (simulación). Un comando se guarda por id del átomo, como en los vectores
function Set-PaqueteSembrado($Equipo, [string]$Tipo, $Objetivo, $Captura, $Atomo) {
    $n = $Objetivo.nombre; if ($Tipo -ceq 'comando') { $n = $Atomo.id }
    if (-not $Captura) { $Equipo.Fallar($n, 'ilegible'); return }
    if ($Captura.existia -eq $false) { return }
    switch -CaseSensitive ($Tipo) {
        'appx' {
            # Lo leído para la imagen es lo que se lista para todas (-AllUsers): va como otra cuenta y no pisa lo de la cuenta
            $g = $Equipo.Guardada($n)
            if ($Objetivo.ambito -ceq 'imagen') { $Equipo.SembrarApp($n, ($g -and $g.Instalado), $Captura.aprovisionado, ($Captura.instalado -and -not ($g -and $g.Instalado)), $false) }
            else { $Equipo.SembrarApp($n, $Captura.instalado, $Captura.aprovisionado, ($g -and $g.OtrasCuentas), ($g -and $g.Preparado)) }
        }
        'caracteristica_opcional' { $Equipo.SembrarCaracteristica($n, $Captura.estado) }
        'capacidad' { $Equipo.SembrarCapacidad($n, $Captura.estado) }
        # Lo que deja el comando no se sabe sin correrlo: aplicado, la captura; si no, algo distinto
        'comando' { $deja = [string]$Captura.valor_inicial; if (-not $Captura.aplicado) { $deja = "$deja (aplicado)" }; $Equipo.SembrarComando($n, [string]$Captura.valor_inicial, $deja) }
    }
}
