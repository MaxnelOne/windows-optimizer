# SPDX-License-Identifier: GPL-3.0-or-later
# La lectura independiente (ADR 0016): lo que ve otro proceso, que no comparte la copia privada del registro que
# Windows les da a algunas aplicaciones. Es una tabla con dos bloques reemplazables:
#   Valores {param($objetivo, $ruta)}    @{ codigo; nombres; tipos }: 0 la clave está, 2 no está, otro es un error
#   Dato    {param($objetivo, $tipo)}    @{ codigo; texto }: los datos con la forma de ConvertTo-Visible
#
# StdRegProv no muestra todo. No se comparan los datos, solo que exista y su tipo, si:
#   - el tipo no es uno de los seis que lee (REG_NONE y los desconocidos);
#   - un REG_DWORD o REG_QWORD no mide lo que debe: devuelve bytes de más;
#   - un REG_EXPAND_SZ tiene %: lo devuelve ya reemplazado, con las variables de otra cuenta;
#   - un REG_MULTI_SZ está mal formado.
# De un texto muestra hasta el primer cero. Medido en Windows 11 26100.

$script:ColmenaWmi = @{ HKCR = 2147483648; HKLM = 2147483650; HKU = 2147483651; HKCC = 2147483653 }
$script:MetodoWmi = @{ 1 = 'GetStringValue'; 2 = 'GetExpandedStringValue'; 3 = 'GetBinaryValue'; 4 = 'GetDWORDValue'; 7 = 'GetMultiStringValue'; 11 = 'GetQWORDValue' }

# Lo que la otra lectura muestra de un crudo, o $null si no lo muestra
function ConvertTo-Visible($Crudo) {
    if (1, 2 -contains $Crudo.tipo) {
        $b = [OptimizerRebuild.Texto]::Bytes($Crudo.datos)
        # Una unidad por vez: un texto mal formado también se tiene que poder comparar
        $s = New-Object Text.StringBuilder
        for ($i = 0; $i + 1 -lt $b.Length; $i += 2) { $c = [char][BitConverter]::ToUInt16($b, $i); if ($c -eq [char]0) { break }; [void]$s.Append($c) }
        $s = $s.ToString()
        if ($Crudo.tipo -eq 2 -and $s.Contains('%')) { return $null }
        return $s
    }
    if (3, 4, 7, 11 -notcontains $Crudo.tipo) { return $null }
    $l = ConvertFrom-Crudo $Crudo; if (-not $l.Count) { return $null }
    if ($Crudo.tipo -eq 7) { return [string]::Join("`0", [string[]]@($l.valor)) }
    [Convert]::ToString($l.valor, [Globalization.CultureInfo]::InvariantCulture)
}

# La de Windows. Se conecta la primera vez que hace falta, y otra vez si se cortó
function New-LecturaWindows {
    $h = @{ clases = @{}; pedidos = @{}; espera = (New-Object System.Management.InvokeMethodOptions $null, ([TimeSpan]::FromSeconds(10))); colmenas = $script:ColmenaWmi; metodos = $script:MetodoWmi }
    $llamar = {
        param($objetivo, $metodo, $ruta, $nombre)
        $bits = 64; if ($objetivo.vista -ceq '32') { $bits = 32 }
        for ($intento = 0; ; $intento++) {
            try {
                if (-not $h.clases[$bits]) {
                    $o = New-Object System.Management.ConnectionOptions; $o.Timeout = [TimeSpan]::FromSeconds(10)
                    $o.Context.Add('__ProviderArchitecture', $bits); $o.Context.Add('__RequiredArchitecture', $true)
                    $s = New-Object System.Management.ManagementScope '\\.\root\default', $o; $s.Connect()
                    $h.clases[$bits] = New-Object System.Management.ManagementClass $s, (New-Object System.Management.ManagementPath 'StdRegProv'), $null
                }
                # Pedir los parámetros cuesta tanto como la llamada: se piden una vez y se vuelven a llenar enteros
                $p = $h.pedidos["$metodo $bits"]; if (-not $p) { $p = $h.clases[$bits].GetMethodParameters($metodo); $h.pedidos["$metodo $bits"] = $p }
                $p['hDefKey'] = [uint32]$h.colmenas[$objetivo.colmena]; $p['sSubKeyName'] = $ruta
                if ($null -ne $nombre) { $p['sValueName'] = $nombre }
                return $h.clases[$bits].InvokeMethod($metodo, $p, $h.espera)
            }
            catch { $h.clases.Remove($bits); $h.pedidos.Clear(); if ($intento) { throw } }
        }
    }.GetNewClosure()
    @{ Valores = {
            param($objetivo, $ruta)
            $r = & $llamar $objetivo 'EnumValues' $ruta $null
            @{ codigo = [long]$r['ReturnValue']; nombres = @($r['sNames'] | Where-Object { $null -ne $_ }); tipos = @($r['Types'] | Where-Object { $null -ne $_ }) }
        }.GetNewClosure()
        Dato = {
            param($objetivo, $tipo)
            $ruta = $objetivo.ruta; if ($objetivo.sid) { $ruta = $objetivo.sid + '\' + $ruta }
            $r = & $llamar $objetivo $h.metodos[[int]$tipo] $ruta $objetivo.nombre
            if ($r['ReturnValue'] -ne 0) { return @{ codigo = [long]$r['ReturnValue'] } }
            $d = switch ([int]$tipo) {
                3 { -join @($r['uValue'] | ForEach-Object { $_.ToString('x2') }) }
                7 { [string]::Join("`0", [string[]]@($r['sValue'])) }
                { 4, 11 -contains $_ } { $r['uValue'].ToString([Globalization.CultureInfo]::InvariantCulture) }
                default { [string]$r['sValue'] }
            }
            @{ codigo = 0; texto = $d }
        }.GetNewClosure() }
}
# La misma forma, leída de un registro en memoria
function New-LecturaDe($Registro) {
    $raiz = ${function:Get-RaizRegistro}; $visible = ${function:ConvertTo-Visible}
    @{ Valores = {
            param($objetivo, $ruta)
            $k = (& $raiz @{ colmena = $objetivo.colmena; vista = $objetivo.vista }) + '\' + $ruta; $e = $Registro.Clave($k)
            if ($e.Estado -lt 0) { return @{ codigo = $e.Codigo } }
            if (-not $e.Estado) { return @{ codigo = 2 } }
            $r = @{ codigo = 0; nombres = @(); tipos = @() }
            if ($objetivo.ContainsKey('nombre')) { $v = $Registro.Valor($k, $objetivo.nombre); if ($v.Estado -eq 1) { $r.nombres = @($objetivo.nombre); $r.tipos = @($v.Tipo) } }
            $r
        }.GetNewClosure()
        Dato = {
            param($objetivo, $tipo)
            $v = $Registro.Valor((& $raiz $objetivo) + '\' + $objetivo.ruta, $objetivo.nombre)
            if ($v.Estado -ne 1) { return @{ codigo = 2 } }
            @{ codigo = 0; texto = (& $visible @{ tipo = $v.Tipo; datos = $v.Datos }) }
        }.GetNewClosure() }
}

function New-Duda([string]$Como, [string]$Detalle) {
    $t = "Lectura independiente (StdRegProv): $Detalle"; if ($t.Length -gt 1000) { $t = $t.Substring(0, 1000) }
    @{ como = $Como; detalle = $t }
}
# $true o $false: si la clave está. Excepción si no se pudo saber
function Test-ClaveAfuera($Codigo) { if ($Codigo -eq 0) { $true } elseif (2, 3 -contains $Codigo) { $false } else { throw "EnumValues=$Codigo" } }

# Compara lo capturado por el motor con lo que ve el otro proceso. $null si coinciden; si no,
# @{ como = difiere | imposible; detalle }. Un error nunca cuenta como "no existe"
function Test-Afuera($Afuera, $Objetivo, $Captura) {
    $ruta = $Objetivo.ruta; if ($Objetivo.sid) { $ruta = $Objetivo.sid + '\' + $ruta }
    $donde = (Get-RaizRegistro $Objetivo) + '\' + $Objetivo.ruta; if ($Objetivo.nombre) { $donde += '\' + $Objetivo.nombre }
    try {
        $v = & $Afuera.Valores $Objetivo $ruta; $hay = Test-ClaveAfuera $v.codigo
        if ($hay -ne $Captura.clave_existia) { return New-Duda 'difiere' $donde }
        if (-not $Captura.ContainsKey('valor_existia')) { return }
        $i = -1; if ($hay) { for ($n = 0; $n -lt $v.nombres.Count; $n++) { if ([string]::Equals($v.nombres[$n], $Objetivo.nombre, 'OrdinalIgnoreCase')) { $i = $n } } }
        if (($i -ge 0) -ne $Captura.valor_existia) { return New-Duda 'difiere' $donde }
        if ($i -lt 0) { return }
        # WMI da el tipo con signo
        if (([long]$v.tipos[$i] -band 0xFFFFFFFFL) -ne $Captura.crudo.tipo) { return New-Duda 'difiere' $donde }
        $mio = ConvertTo-Visible $Captura.crudo; if ($null -eq $mio) { return }
        $d = & $Afuera.Dato $Objetivo $Captura.crudo.tipo
        if ($d.codigo -ne 0) { throw "$($script:MetodoWmi[[int]$Captura.crudo.tipo])=$($d.codigo)" }
        if (-not [string]::Equals($d.texto, $mio, 'Ordinal')) { return New-Duda 'difiere' $donde }
    }
    catch { New-Duda 'imposible' (Get-Detalle $_) }
}
# Las claves que el motor ya no ve tampoco están para el otro proceso. Rutas: las que se quiso borrar; Quedan: las que siguen
function Test-ClavesAfuera($Afuera, $Objetivo, $Rutas, $Quedan) {
    foreach ($k in $Rutas) {
        if ($Quedan -ccontains $k) { continue }
        $ruta = $k; if ($Objetivo.sid) { $ruta = $Objetivo.sid + '\' + $k }
        try { if (Test-ClaveAfuera (& $Afuera.Valores $Objetivo $ruta).codigo) { return New-Duda 'difiere' ((Get-RaizRegistro $Objetivo) + '\' + $k) } }
        catch { return New-Duda 'imposible' (Get-Detalle $_) }
    }
}
function New-SinConfirmar($Duda) {
    $c = 'ACCESO_DENEGADO'; if ($Duda.como -ceq 'difiere') { $c = 'PROTEGIDO' }
    @{ resultado = 'fallido'; error = @{ codigo = $c; mensaje = $Duda.detalle }; sin_confirmar = $Duda }
}

# Al abrir: compara los objetivos del catálogo. @{ difieren; sin_comparar; duda }: ids, y la primera duda o $null. Uno que
# el motor no puede leer no cuenta: solo esa opción queda sin poder aplicarse
function Compare-Vista($Sistema, $Atomos) {
    $sid = ''; if ($Sistema.UsuarioDestino) { $sid = $Sistema.UsuarioDestino.sid }
    $r = @{ difieren = @(); sin_comparar = @(); duda = $null }
    foreach ($a in $Atomos) {
        if (@($script:AccionesMotor[$a.tipo]) -cnotcontains $a.accion -or ($a.objetivo.colmena -ceq 'HKCU' -and -not $sid)) { continue }
        $o = Resolve-Objetivo $a $sid; if (Test-SinColmena $Sistema.Registro $o) { continue }
        # Dos veces: algo pudo cambiar el valor justo entre una lectura y la otra
        for ($n = 0; $n -lt 2; $n++) {
            $mal = $null; $c = Get-Captura $Sistema.Registro $a.accion $o
            if ($null -eq $c) { break }
            $mal = Test-Afuera $Sistema.Afuera $o $c; if (-not $mal) { break }
        }
        if (-not $mal) { continue }
        if ($mal.como -ceq 'difiere') { $r.difieren += $a.id } else { $r.sin_comparar += $a.id }
        if (-not $r.duda -or ($r.duda.como -cne 'difiere' -and $mal.como -ceq 'difiere')) { $r.duda = $mal }
        # Si WMI no anda, no se espera por cada uno
        if ($r.sin_comparar.Count -ge 3) { break }
    }
    $r
}
function Get-LecturaInicial($Sistema, $Atomos) { (Compare-Vista $Sistema $Atomos).duda }
# Lo que impide aplicar y revertir hasta volver a abrir el programa
function Get-BloqueoLectura($Duda) {
    $k = 'ui.bloqueo.lectura_imposible'; if ($Duda.como -ceq 'difiere') { $k = 'ui.bloqueo.lectura_distinta' }
    @{ clave = $k; datos = @{ detalle = $Duda.detalle } }
}
