# SPDX-License-Identifier: GPL-3.0-or-later
# Tipo registro: codificar, capturar, detectar, cambiar y reponer (ADR 0004, 0005 y 0007).
# $Registro es un OptimizerRebuild.IRegistro: el de Windows o uno en memoria.

$script:NumeroTipo = @{ REG_NONE = 0; REG_SZ = 1; REG_EXPAND_SZ = 2; REG_BINARY = 3; REG_DWORD = 4; REG_MULTI_SZ = 7; REG_QWORD = 11 }
$script:Utf16 = New-Object Text.UnicodeEncoding($false, $false, $true) # falla con UTF-16 inválido

# tipo_dato y valor -> @{ tipo; datos }: número de tipo y bytes en hexadecimal
function ConvertTo-Crudo([string]$TipoDato, $Valor) {
    $datos = switch -CaseSensitive ($TipoDato) {
        { 'REG_SZ', 'REG_EXPAND_SZ' -ccontains $_ } { [OptimizerRebuild.Texto]::Hex($script:Utf16.GetBytes([string]$Valor + "`0")); break }
        'REG_MULTI_SZ' { [OptimizerRebuild.Texto]::Hex($script:Utf16.GetBytes((@($Valor | ForEach-Object { "$_`0" }) -join '') + "`0")); break }
        'REG_DWORD' { [OptimizerRebuild.Texto]::Hex([BitConverter]::GetBytes([uint32]$Valor)); break }
        'REG_QWORD' { [OptimizerRebuild.Texto]::Hex([BitConverter]::GetBytes([uint64]::Parse($Valor, [Globalization.CultureInfo]::InvariantCulture))); break }
        default { [string]$Valor }
    }
    @{ tipo = [long]$script:NumeroTipo[$TipoDato]; datos = $datos }
}
# @{ tipo_dato; valor } si codificarlo da exactamente ese crudo; @{} si no tiene forma legible
function ConvertFrom-Crudo($Crudo) {
    $tipo = $null
    foreach ($k in $script:NumeroTipo.Keys) { if ($script:NumeroTipo[$k] -eq $Crudo.tipo) { $tipo = $k } }
    if (-not $tipo) { return @{} }
    $b = [OptimizerRebuild.Texto]::Bytes($Crudo.datos)
    switch -CaseSensitive ($tipo) {
        'REG_DWORD' { if ($b.Length -ne 4) { return @{} }; $v = [long][BitConverter]::ToUInt32($b, 0); break }
        'REG_QWORD' { if ($b.Length -ne 8) { return @{} }; $v = [BitConverter]::ToUInt64($b, 0).ToString([Globalization.CultureInfo]::InvariantCulture); break }
        { 'REG_SZ', 'REG_EXPAND_SZ', 'REG_MULTI_SZ' -ccontains $_ } {
            try { $t = $script:Utf16.GetString($b) } catch { return @{} }
            if ($tipo -cne 'REG_MULTI_SZ') { $v = $t.TrimEnd("`0") }
            elseif ($t.Length -le 1) { $v = @() }
            else { $v = @($t.Substring(0, [Math]::Max(0, $t.Length - 2)).Split([char]0)) }
            # Una lista con un texto vacío y un texto con un nulo adentro darían otra cosa al leerlos
            foreach ($x in @($v)) { if (($v -is [array] -and -not $x.Length) -or $x.IndexOf([char]0) -ge 0) { return @{} } }
            # Vale solo si vuelve a dar los mismos bytes: así no hace falta una regla por cada malformado
            if ((ConvertTo-Crudo $tipo $v).datos -cne $Crudo.datos) { return @{} }
            break
        }
        default { $v = $Crudo.datos }
    }
    @{ tipo_dato = $tipo; valor = $v }
}

# Dónde se escribe de verdad. HKCU es siempre HKU\<SID> del usuario destino; alcance no interviene (ADR 0005)
function Resolve-Objetivo($Atomo, [string]$Sid) {
    $o = $Atomo.objetivo; $r = @{ ruta = $o.ruta; vista = $o.vista }
    if ($o.ContainsKey('nombre')) { $r.nombre = $o.nombre }
    if ($o.colmena -ceq 'HKCU') { $r.destino = 'usuario'; $r.colmena = 'HKU'; $r.sid = $Sid }
    else { $r.destino = 'maquina'; $r.colmena = $o.colmena }
    $r
}
function Get-RaizRegistro($Objetivo) {
    $r = $Objetivo.colmena
    if ($Objetivo.vista -ceq '32') { $r += '(32)' }
    if ($Objetivo.sid) { $r += '\' + $Objetivo.sid }
    $r
}
# La colmena de la persona no está cargada: en 1.0.0 nunca se carga
function Test-SinColmena($Registro, $Objetivo) { [bool]$Objetivo.sid -and $Registro.Clave((Get-RaizRegistro $Objetivo)).Estado -eq 0 }

# estado_previo, o $null si no se pudo leer
function Get-Captura($Registro, [string]$Accion, $Objetivo) {
    $base = Get-RaizRegistro $Objetivo; $ruta = $base + '\' + $Objetivo.ruta
    $k = $Registro.Clave($ruta)
    if ($k.Estado -lt 0) { return $null }
    $p = @{ clave_existia = $k.Estado -eq 1 }
    if (-not $p.clave_existia) {
        $partes = $Objetivo.ruta.Split('\'); $p.ancestro_existente = ''
        for ($n = $partes.Length - 1; $n -gt 0; $n--) {
            $corta = [string]::Join('\', $partes, 0, $n); $e = $Registro.Clave($base + '\' + $corta).Estado
            if ($e -lt 0) { return $null }
            if ($e) { $p.ancestro_existente = $corta; break }
        }
    }
    if ('establecer_valor', 'eliminar_valor' -ccontains $Accion) {
        $v = $Registro.Valor($ruta, $Objetivo.nombre)
        if ($v.Estado -lt 0) { return $null }
        $p.valor_existia = $v.Estado -eq 1
        if ($p.valor_existia) {
            $p.crudo = @{ tipo = $v.Tipo; datos = $v.Datos }
            $l = ConvertFrom-Crudo $p.crudo
            foreach ($c in $l.Keys) { $p[$c] = $l[$c] }
        }
    }
    $p
}
function Test-MismoCrudo($A, $B) {
    if ($null -eq $A -or $null -eq $B) { return $null -eq $A -and $null -eq $B }
    $A.tipo -eq $B.tipo -and $A.datos -ceq $B.datos
}
# $true si lo capturado es lo que deja la acción. Deseado: el átomo o su entrada
function Test-Cumple([string]$Accion, $Deseado, $Actual) {
    switch -CaseSensitive ($Accion) {
        'establecer_valor' { return $Actual.valor_existia -and (Test-MismoCrudo $Actual.crudo (ConvertTo-Crudo $Deseado.tipo_dato $Deseado.valor)) }
        'eliminar_valor' { return -not $Actual.valor_existia }
        'crear_clave' { return $Actual.clave_existia }
    }
    throw $Accion
}

# Claves de la ruta que no existían en esa captura, de la más profunda a la menos profunda
function Get-ClavesFaltantes($Objetivo, $Captura) {
    if ($Captura.clave_existia) { return }
    $partes = $Objetivo.ruta.Split('\'); $hay = 0
    if ($Captura.ancestro_existente) { $hay = $Captura.ancestro_existente.Split('\').Length }
    for ($n = $partes.Length; $n -gt $hay; $n--) { [string]::Join('\', $partes, 0, $n) }
}
function Get-FaltantesCompletas($Objetivo, $Captura) {
    $base = Get-RaizRegistro $Objetivo
    foreach ($k in Get-ClavesFaltantes $Objetivo $Captura) { [OptimizerRebuild.Texto]::Minusculas($base + '\' + $k) }
}
# $true si nada cambió desde la captura, salvo las claves que creó esta misma sesión
function Test-SigueIgual($Objetivo, $Previo, $Actual, $Creadas) {
    if ($Previo.valor_existia -ne $Actual.valor_existia -or -not (Test-MismoCrudo $Previo.crudo $Actual.crudo)) { return $false }
    $antes = @(Get-FaltantesCompletas $Objetivo $Previo); $ahora = @(Get-FaltantesCompletas $Objetivo $Actual)
    foreach ($k in $ahora) { if ($antes -cnotcontains $k) { return $false } }
    foreach ($k in $antes) { if ($ahora -cnotcontains $k -and -not $Creadas.Contains($k)) { return $false } }
    $true
}
function New-ErrorDeWindows([string]$Funcion, [int]$Codigo) {
    if ($Codigo -eq 5) { return @{ codigo = 'ACCESO_DENEGADO'; mensaje = "$Funcion=5" } }
    @{ codigo = 'ERROR_INTERNO'; mensaje = "$Funcion=$Codigo" }
}

# Segunda fase, para una entrada pendiente: releer, comparar, escribir y confirmar (ADR 0007).
# Devuelve @{ resultado; error?; sin_confirmar? }. Creadas: claves que creó la sesión, en minúscula; se actualiza.
# sin_confirmar: lo escrito no llegó a Windows o no se pudo comprobar, así que no hay que seguir (ADR 0016)
function Invoke-Cambio($Registro, $Entrada, $Creadas, $Afuera) {
    $o = $Entrada.objetivo_resuelto; $accion = $Entrada.accion
    if (Test-SinColmena $Registro $o) { return @{ resultado = 'omitido'; error = @{ codigo = 'COLMENA_NO_CARGADA' } } }
    $actual = Get-Captura $Registro $accion $o
    if ($null -eq $actual) { return @{ resultado = 'omitido'; error = @{ codigo = 'CAPTURA_IMPOSIBLE' } } }
    if (-not (Test-SigueIgual $o $Entrada.estado_previo $actual $Creadas)) { return @{ resultado = 'omitido'; error = @{ codigo = 'MODIFICADO_ANTES' } } }

    $ruta = (Get-RaizRegistro $o) + '\' + $o.ruta; $f = 'RegDeleteValueW'; $e = 0
    if ($accion -cne 'eliminar_valor' -and -not $actual.clave_existia) { $f = 'RegCreateKeyExW'; $e = $Registro.CrearClave($ruta) }
    if (-not $e -and $accion -ceq 'establecer_valor') {
        $c = ConvertTo-Crudo $Entrada.tipo_dato $Entrada.valor
        $f = 'RegSetValueExW'; $e = $Registro.Escribir($ruta, $o.nombre, $c.tipo, $c.datos)
    }
    if ($accion -ceq 'eliminar_valor') { $e = $Registro.QuitarValor($ruta, $o.nombre) }

    $despues = Get-Captura $Registro $accion $o
    # Si no se puede releer, cuentan como propias todas las que faltaban
    $quedan = @(); if ($despues) { $quedan = @(Get-FaltantesCompletas $o $despues) }
    foreach ($k in Get-FaltantesCompletas $o $actual) { if ($quedan -cnotcontains $k) { [void]$Creadas.Add($k) } }
    if ($e) { return @{ resultado = 'fallido'; error = (New-ErrorDeWindows $f $e) } }
    if ($null -eq $despues) { return @{ resultado = 'fallido'; error = @{ codigo = 'ACCESO_DENEGADO' } } }
    if (-not (Test-Cumple $accion $Entrada $despues)) { return @{ resultado = 'fallido'; error = @{ codigo = 'PROTEGIDO' } } }
    $mal = Test-Afuera $Afuera $o $despues
    if ($mal) { New-SinConfirmar $mal } else { @{ resultado = 'aplicado' } }
}

# Borra las claves vacías, de la más profunda a la menos profunda. Devuelve las que quedan
function Clear-ClavesVacias($Registro, [string]$Base, $Rutas) { foreach ($r in $Rutas) { if (-not $Registro.BorrarSiVacia($Base + '\' + $r)) { $r } } }

function Test-ComoAntes($Entrada, $Actual) {
    $p = $Entrada.estado_previo
    if ($Entrada.accion -ceq 'crear_clave') { return $Actual.clave_existia -eq $p.clave_existia }
    $Actual.valor_existia -eq $p.valor_existia -and (Test-MismoCrudo $Actual.crudo $p.crudo)
}
# Un intento de revertir: @{ resultado; error?; claves_restantes?; sin_confirmar? }. Repone crudo, nunca la forma legible.
function Invoke-Reposicion($Registro, $Entrada, [bool]$Confirma, $Afuera) {
    $o = $Entrada.objetivo_resuelto; $previo = $Entrada.estado_previo; $accion = $Entrada.accion
    if (Test-SinColmena $Registro $o) { return @{ resultado = 'omitido'; error = @{ codigo = 'COLMENA_NO_CARGADA' } } }
    $actual = Get-Captura $Registro $accion $o
    if ($null -eq $actual) { return @{ resultado = 'fallido'; error = @{ codigo = 'ACCESO_DENEGADO' } } }
    $base = Get-RaizRegistro $o; $ruta = $base + '\' + $o.ruta
    if (-not (Test-ComoAntes $Entrada $actual)) {
        if (-not $Confirma -and -not (Test-Cumple $accion $Entrada $actual)) { return @{ resultado = 'omitido'; error = @{ codigo = 'MODIFICADO_DESPUES' } } }
        $e = 0; $f = 'RegCreateKeyExW'
        if ($accion -cne 'crear_clave' -and $previo.valor_existia) {
            if (-not $actual.clave_existia) { $e = $Registro.CrearClave($ruta) }
            if (-not $e) { $f = 'RegSetValueExW'; $e = $Registro.Escribir($ruta, $o.nombre, $previo.crudo.tipo, $previo.crudo.datos) }
        }
        elseif ($accion -cne 'crear_clave') { $f = 'RegDeleteValueW'; $e = $Registro.QuitarValor($ruta, $o.nombre) }
        if ($e) { return @{ resultado = 'fallido'; error = (New-ErrorDeWindows $f $e) } }
        if ($accion -cne 'crear_clave') {
            $despues = Get-Captura $Registro $accion $o
            if ($null -eq $despues) { return @{ resultado = 'fallido'; error = @{ codigo = 'ACCESO_DENEGADO' } } }
            if (-not (Test-ComoAntes $Entrada $despues)) { return @{ resultado = 'fallido'; error = @{ codigo = 'PROTEGIDO' } } }
            $actual = $despues
        }
    }
    # También si ya estaba como antes: puede estarlo solo en lo que ve este proceso
    $mal = Test-Afuera $Afuera $o $actual; if ($mal) { return New-SinConfirmar $mal }
    $r = @{ resultado = 'revertido' }
    $faltantes = @(Get-ClavesFaltantes $o $previo); $quedan = @(Clear-ClavesVacias $Registro $base $faltantes)
    $mal = Test-ClavesAfuera $Afuera $o $faltantes $quedan; if ($mal) { return New-SinConfirmar $mal }
    if ($quedan.Count) { $r.claves_restantes = $quedan }
    $r
}

# Las reglas de una entrada de registro que el esquema no puede decir (R-RSP-* y R-REG-HKU)
function Get-ErroresRegistro($Entrada, [string]$Sid) {
    $m = { param($s) [OptimizerRebuild.Texto]::Minusculas($s) }
    $o = $Entrada.objetivo_resuelto; $p = $Entrada.estado_previo; $ruta = & $m $o.ruta
    if ($o.destino -ceq 'usuario' -and $o.sid -cne $Sid) { 'R-RSP-HKU-SID' }
    if ($o.destino -ceq 'maquina' -and $o.colmena -ceq 'HKU' -and $ruta -cnotmatch '^(\.default|s-1-5-19|s-1-5-20)(\\|$)') { 'R-REG-HKU' }
    if (-not $p) { return }
    $restantes = @($Entrada.reversiones | ForEach-Object { $_.claves_restantes } | Where-Object { $_ } | ForEach-Object { & $m $_ })
    if ($p.ContainsKey('ancestro_existente')) {
        $a = & $m $p.ancestro_existente
        if ($a -and -not $ruta.StartsWith("$a\", [StringComparison]::Ordinal)) { 'R-RSP-ANCESTRO' }
        foreach ($k in $restantes) {
            if (-not "$ruta\".StartsWith("$k\", [StringComparison]::Ordinal) -or ($a -and -not $k.StartsWith("$a\", [StringComparison]::Ordinal))) { 'R-RSP-ANCESTRO' }
        }
    }
    elseif ($restantes.Count) { 'R-RSP-ANCESTRO' }
    if ($p.crudo) {
        $hay = @{}; foreach ($k in 'tipo_dato', 'valor') { if ($p.ContainsKey($k)) { $hay[$k] = $p[$k] } }
        if (-not [OptimizerRebuild.Json]::Iguales($hay, (ConvertFrom-Crudo $p.crudo))) { 'R-RSP-CRUDO' }
    }
    if ($Entrada.resultado -ceq 'ya_estaba_aplicado' -and $Entrada.accion -cne 'eliminar_clave' -and -not (Test-Cumple $Entrada.accion $Entrada $p)) { 'R-RSP-YA-ESTABA' }
}
# Copia lo capturado a un registro en memoria. Sin captura, la clave queda ilegible ahí también
function Set-RegistroSembrado($Registro, $Objetivo, $Captura) {
    $base = Get-RaizRegistro $Objetivo; $ruta = $base + '\' + $Objetivo.ruta; $Registro.Sembrar($base)
    if ($null -eq $Captura) { $Registro.Fallar($ruta, 'ilegible'); return }
    if ($Captura.clave_existia) { $Registro.Sembrar($ruta) } elseif ($Captura.ancestro_existente) { $Registro.Sembrar($base + '\' + $Captura.ancestro_existente) }
    if ($Captura.valor_existia) { $Registro.SembrarValor($ruta, $Objetivo.nombre, $Captura.crudo.tipo, $Captura.crudo.datos) }
}
