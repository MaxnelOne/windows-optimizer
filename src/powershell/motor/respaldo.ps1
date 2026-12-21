# SPDX-License-Identifier: GPL-3.0-or-later
# Respaldos: raíz, espacio, guardar con reserva, validar y qué hacer al abrir (ADR 0007).
#
# Un respaldo abierto es @{ Carpeta; Doc; Bytes }. $Sistema: ver sistema.ps1.

$script:Margen = 16MB
$script:PorEntrada = 8192

function Get-Momento($Sistema) { (& $Sistema.Ahora).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ss.fffZ', [Globalization.CultureInfo]::InvariantCulture) }
function Get-Detalle($ErrorPs) {
    $x = $ErrorPs.Exception
    while ($x.InnerException) { $x = $x.InnerException }
    $m = [string]$x.Message
    if ($m.Length -gt 1000) { $m = $m.Substring(0, 1000) }
    if ($m) { $m } else { $x.GetType().Name }
}

# ---------- espacio ----------
# Bytes libres que hacen falta para revertir. ClavesCreadas: por entrada, la suma de los largos de las
# rutas que puede llevar en claves_restantes.
function Get-Maximo([long]$Tamano, [long[]]$ClavesCreadas) { $n = $Tamano; foreach ($c in $ClavesCreadas) { $n += $script:PorEntrada + 6 * $c }; $n }
function Get-EspacioRevertir([long]$Maximo) { 3 * $Maximo + $script:Margen }
# Para aplicar y además poder revertir todo después (D-15). Otros: bytes de los respaldos con claves_restantes
function Get-EspacioAplicar([long]$Tamano, [long[]]$ClavesCreadas, [long]$Otros) {
    $escrito = $Tamano + $script:PorEntrada * @($ClavesCreadas).Count
    $escrito + $script:Margen + (Get-EspacioRevertir (Get-Maximo ($escrito + $Otros) $ClavesCreadas))
}
function Get-LargoClaves($Entrada) { $n = 0; foreach ($k in Get-ClavesFaltantes $Entrada.objetivo_resuelto $Entrada.estado_previo) { $n += $k.Length }; $n }

# ---------- raíz ----------
# crear, usar o rechazar. Carpeta: un InfoCarpeta, o $null si no existe
function Test-Raiz($Carpeta) {
    if ($null -eq $Carpeta) { return 'crear' }
    $confiables = 'S-1-5-18', 'S-1-5-32-544'
    if (-not $Carpeta.EsCarpeta -or $Carpeta.EsEnlace -or -not $Carpeta.AclProtegida -or $confiables -cnotcontains $Carpeta.Propietario) { return 'rechazar' }
    foreach ($s in $Carpeta.Escriben) { if ($confiables -cnotcontains $s) { return 'rechazar' } }
    'usar'
}
# @{ estado; ruta }: si es rechazar, ruta es la que lo impide
function Get-EstadoRaiz($Sistema) {
    foreach ($r in [IO.Path]::GetDirectoryName($Sistema.Raiz), $Sistema.Raiz) {
        try { $e = Test-Raiz $Sistema.Disco.Carpeta($r) } catch { $e = 'rechazar' }
        if ($e -cne 'usar') { return @{ estado = $e; ruta = $r } }
    }
    @{ estado = 'usar'; ruta = $Sistema.Raiz }
}
# Crea lo que falte y lo vuelve a comprobar. Nunca repara ni borra algo que ya estaba (D-16)
function Initialize-Raiz($Sistema) {
    for ($i = 0; $i -lt 2; $i++) {
        $e = Get-EstadoRaiz $Sistema
        if ($e.estado -cne 'crear') { return $e }
        try { $Sistema.Disco.CrearCarpetaProtegida($e.ruta) } catch { return @{ estado = 'rechazar'; ruta = $e.ruta } }
    }
    Get-EstadoRaiz $Sistema
}

# ---------- guardar ----------
# Temporal, volcado, relectura y cambio de nombre. Si algo falla, lanza y queda el archivo anterior
function Save-Respaldo($Sistema, $Respaldo) {
    $final = $Respaldo.Carpeta + '\respaldo.json'; $tmp = "$final.tmp"
    $b = $script:Utf8.GetBytes([OptimizerRebuild.Json]::Archivo($Respaldo.Doc))
    try {
        $Sistema.Disco.Escribir($tmp, $b)
        if ([OptimizerRebuild.Texto]::Sha256($Sistema.Disco.Leer($tmp)) -cne [OptimizerRebuild.Texto]::Sha256($b)) { throw (New-Object IO.IOException $tmp) }
        $Sistema.Disco.Reemplazar($tmp, $final)
    }
    catch { $e = $_; try { $Sistema.Disco.Borrar($tmp) } catch { $null = $_ }; throw $e }
    $Respaldo.Bytes = $b.Length
}
# @{ como = bien | no; detalle }
function Save-SiSePuede($Sistema, $Respaldo) {
    try { Save-Respaldo $Sistema $Respaldo; @{ como = 'bien' } } catch { @{ como = 'no'; detalle = (Get-Detalle $_) } }
}
# Borra lo del programa y la carpeta, si queda vacía. Nunca borra algo ajeno
function Remove-CarpetaRespaldo($Sistema, [string]$Carpeta) {
    foreach ($n in 'respaldo.json.tmp', 'reserva.bin', 'respaldo.json') { try { $Sistema.Disco.Borrar("$Carpeta\$n") } catch { $null = $_ } }
    try { $Sistema.Disco.BorrarCarpetaVacia($Carpeta) } catch { $null = $_ }
}

# ---------- leer ----------
# Lo que el esquema no puede decir (reglas R-RSP-* de REGLAS.md). Devuelve las reglas que no se cumplen
function Get-ErroresRespaldo($Doc) {
    $sid = $null; if ($Doc.usuario_destino) { $sid = $Doc.usuario_destino.sid }
    $m = { param($s) [OptimizerRebuild.Texto]::Minusculas($s) }
    $i = 0
    foreach ($e in $Doc.entradas) {
        $i++
        if ($e.secuencia -ne $i) { 'R-RSP-SECUENCIA' }
        if ($Doc.estado -ceq 'completo' -and $e.resultado -ceq 'pendiente') { 'R-RSP-COMPLETO' }
        $intentos = @(); if ($e.reversiones) { $intentos = @($e.reversiones) }
        if ($intentos.Count -and ('omitido', 'ya_estaba_aplicado' -ccontains $e.resultado -or $e.estrategia -ceq 'ninguna')) { 'R-RSP-REVERSIONES' }
        for ($j = 0; $j -lt $intentos.Count - 1; $j++) { if ($intentos[$j].resultado -ceq 'revertido') { 'R-RSP-REVERSIONES' } }
        if ($e.tipo -cne 'registro' -or -not $e.objetivo_resuelto) { continue }
        $o = $e.objetivo_resuelto; $p = $e.estado_previo; $ruta = & $m $o.ruta
        if ($o.destino -ceq 'usuario' -and $o.sid -cne $sid) { 'R-RSP-HKU-SID' }
        if ($o.destino -ceq 'maquina' -and $o.colmena -ceq 'HKU' -and $ruta -cnotmatch '^(\.default|s-1-5-19|s-1-5-20)(\\|$)') { 'R-REG-HKU' }
        if (-not $p) { continue }
        $restantes = @($intentos | ForEach-Object { $_.claves_restantes } | Where-Object { $_ } | ForEach-Object { & $m $_ })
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
        if ($e.resultado -ceq 'ya_estaba_aplicado' -and $e.accion -cne 'eliminar_clave' -and -not (Test-Cumple $e.accion $e $p)) { 'R-RSP-YA-ESTABA' }
    }
}
# Cómo está un archivo a partir de sus bytes: @{ como = entero | cortado | ilegible; doc }
function Read-Documento($Esquemas, [byte[]]$Bytes) {
    try { $doc = [OptimizerRebuild.Json]::Leer($script:Utf8.GetString($Bytes)) }
    catch {
        $x = $_.Exception; while ($x.InnerException) { $x = $x.InnerException }
        # UTF-8 cortado al medio de un carácter también es un archivo cortado
        if ($x -is [OptimizerRebuild.JsonIncompleto] -or $x -is [Text.DecoderFallbackException]) { return @{ como = 'cortado' } }
        return @{ como = 'ilegible' }
    }
    if ($doc -isnot [Collections.IDictionary] -or $doc.version_esquema -isnot [string] -or -not (Test-VersionAdmitida $doc.version_esquema)) { return @{ como = 'ilegible' } }
    if ($Esquemas.Validar('respaldo.schema.json', $doc).Length -or @(Get-ErroresRespaldo $doc).Count) { return @{ como = 'ilegible' } }
    @{ como = 'entero'; doc = $doc }
}
# Lo mismo con un archivo de la lista de su carpeta
function Read-Archivo($Sistema, [string]$Ruta) {
    try {
        if ($Sistema.Disco.EsEnlace($Ruta)) { return @{ como = 'ilegible' } }
        $b = $Sistema.Disco.Leer($Ruta)
    }
    catch { return @{ como = 'ilegible' } }
    $r = Read-Documento $Sistema.Esquemas $b; $r.bytes = $b.Length
    $r
}

# Qué hacer con una carpeta: @{ accion; borra }. Respaldo y Temporal: falta, entero, cortado o ilegible.
# Estado: el del respaldo o, si falta, el del temporal.
function Get-AccionCarpeta([bool]$Listable, [string]$Respaldo, [string]$Temporal, [string]$Estado, [bool]$Reserva, [bool]$Otros) {
    $saltear = @{ accion = 'saltear'; borra = @() }
    if (-not $Listable) { return $saltear }
    $r = @(); if ($Reserva) { $r = @('reserva.bin') }
    if ($Respaldo -ceq 'entero') {
        $t = @(); if ($Temporal -cne 'falta') { $t = @('respaldo.json.tmp') }
        $a = 'usar'; if ($Estado -ceq 'en_curso') { $a = 'cerrar' }
        return @{ accion = $a; borra = $t + $r }
    }
    if ($Respaldo -cne 'falta') { return $saltear }
    if ($Temporal -ceq 'entero') {
        $a = 'recuperar_y_usar'; if ($Estado -ceq 'en_curso') { $a = 'recuperar_y_cerrar' }
        return @{ accion = $a; borra = $r }
    }
    if ($Otros -or $Temporal -ceq 'ilegible') { return $saltear }
    @{ accion = 'borrar_carpeta'; borra = @() }
}

# ---------- abrir ----------
# Cierre de una sesión cortada (ADR 0011). Entradas: pares (resultado guardado, detección actual)
function Get-Cierre($Entradas) {
    foreach ($e in $Entradas) {
        if ($e[0] -cne 'pendiente') { $e[0] } elseif ($e[1] -ceq 'aplicado') { 'aplicado' } else { 'fallido' }
    }
}
function Close-Interrumpida($Sistema, $Respaldo) {
    foreach ($e in $Respaldo.Doc.entradas) {
        if ($e.resultado -cne 'pendiente') { continue }
        $d = 'desconocido'
        if (@($script:AccionesMotor[$e.tipo]) -ccontains $e.accion) { $d = Get-Deteccion $Sistema.Registro $e $e.objetivo_resuelto }
        $e['resultado'] = Get-Cierre (, @('pendiente', $d))
        if ($e.resultado -ceq 'fallido') { $e['error'] = @{ codigo = 'SESION_INTERRUMPIDA' } }
        $e['momento_utc'] = Get-Momento $Sistema
    }
    $Respaldo.Doc['estado'] = 'incompleto'
    $g = Save-SiSePuede $Sistema $Respaldo
    if ($g.como -cne 'bien') {
        # Sin lugar: se usa el de la reserva, que para eso está
        try { $Sistema.Disco.Borrar($Respaldo.Carpeta + '\reserva.bin') } catch { $null = $_ }
        $g = Save-SiSePuede $Sistema $Respaldo
    }
    $g
}

# Recorre la raíz con el bloqueo ya tomado. Devuelve la sesión:
#   Respaldos   los que se pueden usar, del más nuevo al más viejo
#   Avisos      @{ clave; datos } de lo que se salteó
#   Bloqueo     $null, o @{ clave; datos }: no se puede aplicar ni revertir hasta resolverlo
#   Cerrados    los que habían quedado a medias
function Open-Sesion($Sistema) {
    $s = @{ Respaldos = @(); Avisos = @(); Bloqueo = $null; Cerrados = @() }
    $raiz = Get-EstadoRaiz $Sistema
    if ($raiz.estado -ceq 'rechazar') { $s.Bloqueo = @{ clave = 'ui.bloqueo.carpeta'; datos = @{ ruta = $raiz.ruta } } }
    if ($raiz.estado -cne 'usar') { return $s }
    try { $carpetas = $Sistema.Disco.Subcarpetas($Sistema.Raiz) }
    catch { $s.Bloqueo = @{ clave = 'error.respaldo_no_disponible'; datos = @{ detalle = (Get-Detalle $_) } }; return $s }

    foreach ($n in $carpetas) {
        $dir = $Sistema.Raiz + '\' + $n; $hay = @(); $listable = $true
        try {
            # La carpeta de un respaldo se llama como su id; otra cosa no es del programa
            if ($n -cnotmatch '^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$' -or $Sistema.Disco.EsEnlace($dir)) {
                $s.Avisos += @{ clave = 'ui.respaldo.ajeno'; datos = @{ ruta = $dir } }; continue
            }
            $hay = @($Sistema.Disco.Listar($dir))
        }
        catch { $listable = $false }
        $leidos = @{}
        foreach ($f in 'respaldo.json', 'respaldo.json.tmp') {
            $leidos[$f] = @{ como = 'falta' }
            if ($hay -contains $f) {
                $leidos[$f] = Read-Archivo $Sistema "$dir\$f"
                if ($leidos[$f].como -ceq 'entero' -and $leidos[$f].doc.id -cne $n) { $leidos[$f] = @{ como = 'ilegible' } }
            }
        }
        $f = 'respaldo.json'; if ($leidos[$f].como -ceq 'falta') { $f = 'respaldo.json.tmp' }
        $estado = ''; if ($leidos[$f].doc) { $estado = $leidos[$f].doc.estado }
        $otros = @($hay | Where-Object { 'respaldo.json', 'respaldo.json.tmp', 'reserva.bin' -notcontains $_ }).Count -gt 0
        $que = Get-AccionCarpeta $listable $leidos['respaldo.json'].como $leidos['respaldo.json.tmp'].como $estado ($hay -contains 'reserva.bin') $otros

        if ($que.accion -ceq 'borrar_carpeta') { Remove-CarpetaRespaldo $Sistema $dir; continue }
        if ($que.accion -ceq 'saltear') {
            $ajeno = $listable -and $leidos['respaldo.json'].como -ceq 'falta' -and $leidos['respaldo.json.tmp'].como -cne 'ilegible'
            $clave = 'ui.respaldo.ilegible'; if ($ajeno) { $clave = 'ui.respaldo.ajeno' }
            $s.Avisos += @{ clave = $clave; datos = @{ ruta = $dir } }; continue
        }
        $r = @{ Carpeta = $dir; Doc = $leidos[$f].doc; Bytes = $leidos[$f].bytes }
        try {
            if ($que.accion -clike 'recuperar*') { $Sistema.Disco.Reemplazar("$dir\respaldo.json.tmp", "$dir\respaldo.json") }
            if ($que.borra -ccontains 'respaldo.json.tmp') { $Sistema.Disco.Borrar("$dir\respaldo.json.tmp") }
            if ($que.accion -clike '*cerrar') {
                $g = Close-Interrumpida $Sistema $r
                if ($g.como -cne 'bien') { $s.Bloqueo = @{ clave = 'error.respaldo_no_disponible'; datos = @{ detalle = $g.detalle } }; continue }
                $s.Cerrados += $r
            }
        }
        catch { $s.Bloqueo = @{ clave = 'error.respaldo_no_disponible'; datos = @{ detalle = (Get-Detalle $_) } }; continue }
        # Que no se pueda borrar la reserva no impide usar el respaldo: se vuelve a intentar la próxima vez
        if ($que.borra -ccontains 'reserva.bin') { try { $Sistema.Disco.Borrar("$dir\reserva.bin") } catch { $null = $_ } }
        $s.Respaldos += $r
    }
    $s.Respaldos = @(Sort-Respaldos $s.Respaldos)
    $s
}
# Del más nuevo al más viejo; a igual momento, por id
function Sort-Respaldos($Respaldos) {
    @($Respaldos) | Where-Object { $_ } | Sort-Object -Descending -Property @(
        @{ Expression = { [DateTime]::Parse($_.Doc.creado_utc, [Globalization.CultureInfo]::InvariantCulture, [Globalization.DateTimeStyles]::RoundtripKind).Ticks } }, @{ Expression = { $_.Doc.id } })
}
function Get-UltimoIntento($Entrada) { if ($Entrada.reversiones) { @($Entrada.reversiones)[-1] } }
function Test-ConRestantes($Respaldo) {
    foreach ($e in $Respaldo.Doc.entradas) { $i = Get-UltimoIntento $e; if ($i -and $i.claves_restantes) { return $true } }
    $false
}

# RF-10: ¿algo de afuera deshizo el átomo? Entradas: las de todos los respaldos, de la más vieja a la más nueva
function Get-ClaveObjetivo($Objetivo) { [OptimizerRebuild.Texto]::Minusculas([OptimizerRebuild.Json]::Compacto($Objetivo)) }
# Objetivo -> la última entrada que lo cambió
function Get-UltimosCambios($Entradas) {
    $u = @{}; foreach ($e in $Entradas) { if ($e.objetivo_resuelto -and 'ya_estaba_aplicado', 'omitido' -cnotcontains $e.resultado) { $u[(Get-ClaveObjetivo $e.objetivo_resuelto)] = $e } }
    $u
}
function Test-Deshecho([string]$IdAtomo, $Objetivo, $Ultimos, [string]$Deteccion) {
    if ($Deteccion -cne 'no_aplicado' -or -not $Ultimos.Count) { return $false }
    $u = $Ultimos[(Get-ClaveObjetivo $Objetivo)]
    if (-not $u -or $u.resultado -cne 'aplicado' -or $u.id_atomo -cne $IdAtomo) { return $false }
    $i = Get-UltimoIntento $u
    -not ($i -and $i.resultado -ceq 'revertido')
}