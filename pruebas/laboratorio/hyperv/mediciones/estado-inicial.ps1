<#
.SYNOPSIS
Lee, sin cambiar nada, como viene en este Windows cada atomo del catalogo, para una cuenta.

.DESCRIPTION
Formato acordado con A (estado-inicial.json, "optlab-estado-inicial 1"):
- registro: id, vista, existe_clave, existe_valor, tipo (REG_*), dato (misma forma que "valor" en los atomos),
  igual_al_atomo; si el dato no se puede escribir asi, dato null y crudo {tipo: n, datos: hex}. Lo de la cuenta se lee
  de HKU\<SID>; si su perfil no esta cargado, existe_clave, existe_valor e igual_al_atomo quedan null.
- servicio: id, existe, inicio; si es por usuario: id, plantilla {existe, inicio}, instancias (cuantas hay).
- tarea_programada: id, existe, habilitada.
- appx: id, instalado_en_la_cuenta, aprovisionado, listado_con_allusers.
- caracteristica_opcional y capacidad: id, estado (tal cual DISM). comando: id, sin leer nada.
Claves ordenadas por punto de codigo, sangria 2, UTF-8 sin BOM, LF y salto final, solo enteros, sin horas ni SID:
igual que canonico.archivo. Con -Simulado lee un JSON en lugar del sistema (pruebas sin VM). PowerShell 5.1 y 7
(appx, caracteristicas y capacidades reales piden 5.1, como el laboratorio). Solo ASCII.

Codigos de salida: 0 bien - 1 error
#>
param(
    [Parameter(Mandatory)][string]$Catalogo,
    [Parameter(Mandatory)][ValidateSet('local_admin', 'local_estandar')][string]$Cuenta,
    # Nombre del punto de control del que salio la VM
    [Parameter(Mandatory)][string]$Punto,
    # SID de la cuenta: su HKCU (HKU\<SID>) y sus apps
    [Parameter(Mandatory)][string]$Sid,
    [Parameter(Mandatory)][string]$Salida,
    # JSON con un sistema simulado (ver pruebas-estado\): no toca el sistema real
    [string]$Simulado = '',
    # Archivo con un id por renglon: lee solo esos atomos (los demas no se tocan ni se listan)
    [string]$SoloIds = ''
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version 2

function Get-Prop($o, [string]$n) { if ($null -ne $o -and $o.PSObject.Properties[$n]) { $o.PSObject.Properties[$n].Value } else { $null } }
function Get-Nombres($o) { if ($null -eq $o) { @() } else { @($o.PSObject.Properties | ForEach-Object { $_.Name }) } }

$script:sim = $null
if ($Simulado) { $script:sim = [IO.File]::ReadAllText($Simulado, [Text.Encoding]::UTF8) | ConvertFrom-Json }
else {
    Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class OptLabRegCrudo {
    [DllImport("advapi32.dll", CharSet = CharSet.Unicode)] static extern int RegOpenKeyEx(UIntPtr hKey, string sub, int opt, int sam, out UIntPtr res);
    [DllImport("advapi32.dll", CharSet = CharSet.Unicode)] static extern int RegQueryValueEx(UIntPtr hKey, string name, IntPtr reserved, out int type, byte[] data, ref int size);
    [DllImport("advapi32.dll")] static extern int RegCloseKey(UIntPtr h);
    // 0 no existe la clave, 1 existe la clave y no el valor, 2 existe el valor. Lee el tipo y los bytes tal cual.
    public static int Leer(bool maquina, string sub, string nombre, out int tipo, out byte[] datos) {
        tipo = -1; datos = null;
        UIntPtr raiz = new UIntPtr(maquina ? 0x80000002u : 0x80000003u), k;
        int e = RegOpenKeyEx(raiz, sub, 0, 0x20019 | 0x0100, out k);
        if (e == 2 || e == 3) return 0;
        if (e != 0) throw new System.ComponentModel.Win32Exception(e);
        try {
            int t, n = 0;
            e = RegQueryValueEx(k, nombre, IntPtr.Zero, out t, null, ref n);
            if (e == 2) return 1;
            for (int i = 0; i < 5; i++) {
                if (e != 0 && e != 234) throw new System.ComponentModel.Win32Exception(e);
                byte[] b = new byte[n];
                e = RegQueryValueEx(k, nombre, IntPtr.Zero, out t, b, ref n);
                if (e == 0) { Array.Resize(ref b, n); tipo = t; datos = b; return 2; }
            }
            throw new System.ComponentModel.Win32Exception(e);
        } finally { RegCloseKey(k); }
    }
}
'@
}

# ---------- registro ----------
$nombresTipo = @{ 0 = 'REG_NONE'; 1 = 'REG_SZ'; 2 = 'REG_EXPAND_SZ'; 3 = 'REG_BINARY'; 4 = 'REG_DWORD'; 5 = 'REG_DWORD_BIG_ENDIAN'; 6 = 'REG_LINK'
    7 = 'REG_MULTI_SZ'; 8 = 'REG_RESOURCE_LIST'; 9 = 'REG_FULL_RESOURCE_DESCRIPTOR'; 10 = 'REG_RESOURCE_REQUIREMENTS_LIST'; 11 = 'REG_QWORD' }
function ConvertTo-Hex([byte[]]$b) { if ($null -eq $b -or $b.Length -eq 0) { return '' }; -join ($b | ForEach-Object { $_.ToString('x2') }) }
# Con la coma: un arreglo vacio no se pierde al salir de la funcion
function ConvertFrom-Hex([string]$h) { if ($h.Length % 2) { throw "hex impar: $h" }; return , [byte[]]@(for ($i = 0; $i -lt $h.Length; $i += 2) { [Convert]::ToByte($h.Substring($i, 2), 16) }) }

# Pasa el tipo y los bytes a la forma de "valor" de los atomos; $null si no se puede.
function Convert-Dato([int]$Tipo, [byte[]]$B) {
    if ($null -eq $B) { $B = [byte[]]@() }
    switch ($Tipo) {
        4 { if ($B.Length -eq 4) { return [int64][BitConverter]::ToUInt32($B, 0) } }
        11 { if ($B.Length -eq 8) { return [BitConverter]::ToUInt64($B, 0).ToString([Globalization.CultureInfo]::InvariantCulture) } }
        { $_ -eq 0 -or $_ -eq 3 } { return (ConvertTo-Hex $B) }
        { $_ -eq 1 -or $_ -eq 2 } {
            if ($B.Length % 2) { return $null }
            $t = [Text.Encoding]::Unicode.GetString($B).TrimEnd([char]0)
            if ($t.IndexOf([char]0) -ge 0) { return $null }
            return $t
        }
        7 {
            if ($B.Length % 2) { return $null }
            $t = [Text.Encoding]::Unicode.GetString($B)
            $l = New-Object System.Collections.ArrayList
            foreach ($x in $t.Split([char]0)) { [void]$l.Add($x) }
            while ($l.Count -and $l[$l.Count - 1] -eq '') { $l.RemoveAt($l.Count - 1) }
            return , @($l.ToArray())
        }
    }
    return $null
}

$script:perfil = $null
function Test-Perfil {
    if ($null -eq $script:perfil) {
        $script:perfil = if ($script:sim) { -not ($false -eq (Get-Prop $script:sim 'perfil_cargado')) }
        else { $null -ne [Microsoft.Win32.RegistryKey]::OpenBaseKey('Users', 'Registry64').OpenSubKey($Sid, $false) }
    }
    $script:perfil
}

function Read-Registro($o) {
    if ($o.colmena -eq 'HKCU' -and -not (Test-Perfil)) { return @{ estado = -1 } }
    if ($script:sim) {
        $clave = Get-Prop $script:sim.registro "$($o.colmena)\$($o.ruta)"
        if ($null -eq $clave) { return @{ estado = 0 } }
        $v = Get-Prop $clave $o.nombre
        if ($null -eq $v) { return @{ estado = 1 } }
        return @{ estado = 2; tipo = [int]$v.tipo; datos = (ConvertFrom-Hex $v.datos) }
    }
    $t = 0; $d = $null
    $sub = if ($o.colmena -eq 'HKLM') { $o.ruta } else { "$Sid\$($o.ruta)" }
    $e = [OptLabRegCrudo]::Leer(($o.colmena -eq 'HKLM'), $sub, $o.nombre, [ref]$t, [ref]$d)
    @{ estado = $e; tipo = $t; datos = $d }
}

# ---------- servicios y tareas ----------
function Read-Servicio([string]$Nombre) {
    if ($script:sim) {
        $s = Get-Prop $script:sim.servicios $Nombre
        if ($null -eq $s) { return $null }
        return @{ start = Get-Prop $s 'start'; delayed = Get-Prop $s 'delayed' }
    }
    $k = [Microsoft.Win32.RegistryKey]::OpenBaseKey('LocalMachine', 'Registry64').OpenSubKey("SYSTEM\CurrentControlSet\Services\$Nombre", $false)
    if ($null -eq $k) { return $null }
    try { return @{ start = $k.GetValue('Start', $null); delayed = $k.GetValue('DelayedAutostart', $null) } }
    finally { $k.Close() }
}
function Get-Inicio($s) {
    if ($null -eq $s -or $null -eq $s.start) { return $null }
    switch ([int]$s.start) {
        0 { 'arranque' } 1 { 'sistema' } 3 { 'manual' } 4 { 'deshabilitado' }
        2 { if ($s.delayed -eq 1) { 'automatico_retrasado' } else { 'automatico' } }
        default { throw "inicio de servicio no previsto: $($s.start)" }
    }
}
$script:servicios = $null
function Get-Instancias([string]$Nombre) {
    if ($null -eq $script:servicios) {
        $script:servicios = if ($script:sim) { Get-Nombres $script:sim.servicios }
        else { [Microsoft.Win32.RegistryKey]::OpenBaseKey('LocalMachine', 'Registry64').OpenSubKey('SYSTEM\CurrentControlSet\Services', $false).GetSubKeyNames() }
    }
    $p = '^' + [regex]::Escape($Nombre) + '_[0-9a-fA-F]+$'
    @($script:servicios | Where-Object { $_ -match $p })
}
$script:planificador = $null
function Read-Tarea([string]$Carpeta, [string]$Nombre) {
    if ($script:sim) { $t = Get-Prop $script:sim.tareas "$Carpeta$Nombre"; if ($null -eq $t) { return $null }; return [bool]$t.habilitada }
    if (-not $script:planificador) { $script:planificador = New-Object -ComObject Schedule.Service; $script:planificador.Connect() }
    $ruta = $Carpeta.TrimEnd('\'); if (-not $ruta) { $ruta = '\' }
    try { $f = $script:planificador.GetFolder($ruta) } catch { return $null }
    try { return [bool]$f.GetTask($Nombre).Enabled } catch { return $null }
}

# ---------- paquetes: se leen una sola vez ----------
$script:paq = $null
function Get-Paquetes {
    if ($script:paq) { return $script:paq }
    $p = @{}
    if ($script:sim) {
        $a = Get-Prop $script:sim 'appx'
        $p.cuenta = @(Get-Prop $a 'cuenta'); $p.aprovisionadas = @(Get-Prop $a 'aprovisionadas'); $p.allusers = @(Get-Prop $a 'allusers')
        $p.caracteristicas = @{}; foreach ($n in Get-Nombres (Get-Prop $script:sim 'caracteristicas')) { $p.caracteristicas[$n] = $script:sim.caracteristicas.$n }
        $p.capacidades = @{}; foreach ($n in Get-Nombres (Get-Prop $script:sim 'capacidades')) { $p.capacidades[$n] = $script:sim.capacidades.$n }
    }
    else {
        # Lo de la cuenta sale del estado por usuario que da -AllUsers: -User <SID> no devuelve nada si la cuenta no
        # inicio sesion en el escritorio (pasa por PowerShell Direct)
        $todas = @(Get-AppxPackage -AllUsers)
        $p.allusers = @($todas | ForEach-Object { $_.Name })
        $p.cuenta = @($todas | Where-Object { @($_.PackageUserInformation | Where-Object { $_.UserSecurityId.Sid -eq $Sid -and "$($_.InstallState)" -eq 'Installed' }).Count } | ForEach-Object { $_.Name })
        $p.aprovisionadas = @(Get-AppxProvisionedPackage -Online | ForEach-Object { $_.DisplayName })
        $p.caracteristicas = @{}; foreach ($f in Get-WindowsOptionalFeature -Online) { $p.caracteristicas[$f.FeatureName] = "$($f.State)" }
        $p.capacidades = @{}; foreach ($c in Get-WindowsCapability -Online) { $p.capacidades[$c.Name] = "$($c.State)" }
    }
    $script:paq = $p; $p
}
function Find-Clave($Tabla, [string]$Nombre) { foreach ($k in $Tabla.Keys) { if ($k -ceq $Nombre) { return $Tabla[$k] } }; foreach ($k in $Tabla.Keys) { if ($k -eq $Nombre) { return $Tabla[$k] } }; $null }

# ---------- un atomo ----------
function Get-EstadoAtomo($a) {
    $o = $a.objetivo
    $e = [ordered]@{ id = $a.id }
    switch ($a.tipo) {
        'registro' {
            if ($o.vista -ne 'nativa') { throw "vista no prevista en $($a.id): $($o.vista)" }
            $e.vista = $o.vista
            $r = Read-Registro $o
            if ($r.estado -eq -1) { $e.existe_clave = $null; $e.existe_valor = $null; $e.tipo = $null; $e.dato = $null; $e.igual_al_atomo = $null }
            else {
                $e.existe_clave = $r.estado -ge 1; $e.existe_valor = $r.estado -eq 2
                $e.tipo = $null; $e.dato = $null
                if ($r.estado -eq 2) {
                    $e.tipo = $nombresTipo[[int]$r.tipo]
                    $e.dato = Convert-Dato $r.tipo $r.datos
                    if ($null -eq $e.dato) { $e.crudo = [ordered]@{ tipo = [int64]$r.tipo; datos = (ConvertTo-Hex $r.datos) } }
                }
                $e.igual_al_atomo = if ($a.accion -ne 'establecer_valor') { $null }
                else { $r.estado -eq 2 -and $null -ne $e.dato -and $e.tipo -ceq $a.tipo_dato -and (ConvertTo-JsonEstable $e.dato) -ceq (ConvertTo-JsonEstable $a.valor) }
            }
        }
        'servicio' {
            $s = Read-Servicio $o.nombre
            if ($o.por_usuario) { $e.plantilla = [ordered]@{ existe = ($null -ne $s); inicio = (Get-Inicio $s) }; $e.instancias = [int64]@(Get-Instancias $o.nombre).Count }
            else { $e.existe = $null -ne $s; $e.inicio = Get-Inicio $s }
        }
        'tarea_programada' { $h = Read-Tarea $o.carpeta $o.nombre; $e.existe = $null -ne $h; $e.habilitada = $h }
        'appx' {
            $p = Get-Paquetes
            $e.instalado_en_la_cuenta = $p.cuenta -ccontains $o.nombre
            $e.aprovisionado = $p.aprovisionadas -ccontains $o.nombre
            $e.listado_con_allusers = $p.allusers -ccontains $o.nombre
        }
        'caracteristica_opcional' { $e.estado = Find-Clave (Get-Paquetes).caracteristicas $o.nombre }
        'capacidad' { $e.estado = Find-Clave (Get-Paquetes).capacidades $o.nombre }
        'comando' { }
        default { throw "tipo de atomo no previsto: $($a.tipo)" }
    }
    $e
}

# ---------- JSON como canonico.archivo: claves por punto de codigo, sangria 2 ----------
function ConvertTo-TextoJson([string]$s) {
    $sb = New-Object Text.StringBuilder; [void]$sb.Append('"')
    foreach ($ch in $s.ToCharArray()) {
        $c = [int]$ch
        switch ($c) {
            34 { [void]$sb.Append('\"') } 92 { [void]$sb.Append('\\') } 10 { [void]$sb.Append('\n') } 13 { [void]$sb.Append('\r') }
            9 { [void]$sb.Append('\t') } 8 { [void]$sb.Append('\b') } 12 { [void]$sb.Append('\f') }
            default { if ($c -lt 32) { [void]$sb.Append(('\u{0:x4}' -f $c)) } else { [void]$sb.Append($ch) } }
        }
    }
    [void]$sb.Append('"'); $sb.ToString()
}
function ConvertTo-JsonEstable($v, [int]$n = 0) {
    $sp = '  ' * ($n + 1); $sp0 = '  ' * $n
    if ($null -eq $v) { return 'null' }
    if ($v -is [bool]) { return $(if ($v) { 'true' } else { 'false' }) }
    if ($v -is [int] -or $v -is [long] -or $v -is [uint32] -or $v -is [int16] -or $v -is [byte]) { return ([int64]$v).ToString([Globalization.CultureInfo]::InvariantCulture) }
    if ($v -is [string] -or $v -is [char]) { return ConvertTo-TextoJson ([string]$v) }
    if ($v -is [Management.Automation.PSCustomObject]) { $d = @{}; foreach ($q in $v.PSObject.Properties) { $d[$q.Name] = $q.Value }; $v = $d }
    if ($v -is [Collections.IDictionary]) {
        if ($v.Count -eq 0) { return '{}' }
        $ks = [string[]]@($v.Keys); [Array]::Sort($ks, [StringComparer]::Ordinal)
        $p = foreach ($k in $ks) { $sp + (ConvertTo-TextoJson $k) + ': ' + (ConvertTo-JsonEstable $v[$k] ($n + 1)) }
        return "{`n" + ($p -join ",`n") + "`n$sp0}"
    }
    if ($v -is [Collections.IEnumerable]) {
        $l = @($v); if ($l.Count -eq 0) { return '[]' }
        $p = foreach ($x in $l) { $sp + (ConvertTo-JsonEstable $x ($n + 1)) }
        return "[`n" + ($p -join ",`n") + "`n$sp0]"
    }
    throw "tipo no previsto en el JSON (solo enteros): $($v.GetType().FullName)"
}

# ---------- principal ----------
$manifiesto = [IO.File]::ReadAllText([IO.Path]::Combine($Catalogo, 'manifiesto.json'), [Text.Encoding]::UTF8) | ConvertFrom-Json
$porId = @{}
# Desde el contrato 1.5 los valores de los ajustes traen atomos propios en ajustes\*.json
$archivos = @(Get-ChildItem ([IO.Path]::Combine($Catalogo, 'atomos')) -Filter *.json)
$dirAjustes = [IO.Path]::Combine($Catalogo, 'ajustes'); if ([IO.Directory]::Exists($dirAjustes)) { $archivos += @(Get-ChildItem $dirAjustes -Filter *.json) }
foreach ($f in $archivos) {
    $d = [IO.File]::ReadAllText($f.FullName, [Text.Encoding]::UTF8) | ConvertFrom-Json
    if (-not $d.PSObject.Properties['atomos']) { continue }
    foreach ($a in $d.atomos) {
        if ($porId.ContainsKey($a.id)) { throw "id repetido: $($a.id)" }; $porId[$a.id] = $a
    }
}
if ($SoloIds) {
    $pedidos = @([IO.File]::ReadAllLines($SoloIds) | ForEach-Object { $_.Trim() } | Where-Object { $_ })
    $faltan = @($pedidos | Where-Object { -not $porId.ContainsKey($_) }); if ($faltan.Count) { throw "ids que no estan en el catalogo: $($faltan -join ', ')" }
    $solo = @{}; foreach ($i in $pedidos) { $solo[$i] = $porId[$i] }; $porId = $solo
}
$ids = [string[]]@($porId.Keys); [Array]::Sort($ids, [StringComparer]::Ordinal)
$windows = if ($script:sim) { $script:sim.windows } else {
    $cv = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
    [ordered]@{ build = [int64]$cv.CurrentBuildNumber; ubr = [int64]$cv.UBR; edition_id = "$($cv.EditionID)"
        arquitectura = "$env:PROCESSOR_ARCHITECTURE".ToLowerInvariant(); idioma = [Globalization.CultureInfo]::InstalledUICulture.Name }
}
$doc = [ordered]@{
    formato = 'optlab-estado-inicial 1'
    catalogo = [ordered]@{ version = $manifiesto.version_catalogo; sha256_manifiesto = $manifiesto.sha256 }
    windows = $windows; cuenta = $Cuenta; punto = $Punto
    atomos = @($ids | ForEach-Object { Get-EstadoAtomo $porId[$_] })
}
[IO.File]::WriteAllText($Salida, (ConvertTo-JsonEstable $doc) + "`n", (New-Object Text.UTF8Encoding($false)))
$t = @{}; foreach ($i in $ids) { $t[$porId[$i].tipo] = 1 + [int]$t[$porId[$i].tipo] }
"$Cuenta, atomos $($ids.Count): " + ((@($t.Keys) | Sort-Object | ForEach-Object { "$_ $($t[$_])" }) -join ', ') + "; perfil cargado: $(Test-Perfil)"
exit 0
