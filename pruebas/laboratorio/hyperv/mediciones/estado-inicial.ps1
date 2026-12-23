<#
.SYNOPSIS
Lee, sin cambiar nada, como viene en este Windows cada atomo de registro, servicio y tarea del catalogo.

.DESCRIPTION
Para cada atomo dice si existe, su tipo y dato (registro), su inicio (servicio) o si esta habilitada (tarea), y si
ya coincide con lo que el atomo pondria. Lo de la cuenta (HKCU) se lee de HKU\<SID> de la cuenta, nunca de la HKCU
del proceso (ADR 0005). Escribe JSON UTF-8 sin BOM, LF, ordenado por id, sin horas ni SID: el mismo Windows da
los mismos bytes. Sirve igual en Windows 10, 11 y Server; con -Simulado lee un JSON en lugar del sistema (pruebas
sin VM). Corre en PowerShell 5.1 y 7. Solo ASCII.

En el laboratorio: correr.ps1 -Script pruebas\laboratorio\hyperv\mediciones\estado-inicial.ps1
 -Incluir catalogo,pruebas\laboratorio\hyperv\mediciones -Argumentos "-Catalogo C:\OptLab\entrada\repo\catalogo"

Codigos de salida: 0 bien - 1 error
#>
param(
    [Parameter(Mandatory)][string]$Catalogo,
    # Archivo de salida; por defecto <OPTLAB_SALIDA>\estado-inicial.json
    [string]$Salida = '',
    # SID de la cuenta cuyo HKCU se lee; por defecto la cuenta que corre el guion
    [string]$Sid = '',
    # JSON con un sistema simulado (ver pruebas\estado-inicial\): no toca el sistema real
    [string]$Simulado = ''
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version 2

# ---------- acceso al sistema: real o simulado ----------
$script:sim = $null
if ($Simulado) { $script:sim = [IO.File]::ReadAllText($Simulado, [Text.Encoding]::UTF8) | ConvertFrom-Json }
else {
    Import-Module "$PSScriptRoot\..\..\vm\control.psm1" -Force
    Assert-Laboratorio
}
if (-not $Sid) { $Sid = if ($script:sim) { 'S-1-5-21-0-0-0-1001' } else { [Security.Principal.WindowsIdentity]::GetCurrent().User.Value } }

function Get-Prop($o, [string]$n) { if ($null -ne $o -and $o.PSObject.Properties[$n]) { $o.PSObject.Properties[$n].Value } else { $null } }

$nombresTipo = @{ 'String' = 'REG_SZ'; 'ExpandString' = 'REG_EXPAND_SZ'; 'DWord' = 'REG_DWORD'; 'QWord' = 'REG_QWORD'; 'MultiString' = 'REG_MULTI_SZ'; 'Binary' = 'REG_BINARY'; 'None' = 'REG_NONE' }

# Devuelve @{ existe_clave; existe_valor; tipo; dato }. Colmena HKLM o HKCU (la de la cuenta $Sid).
function Read-Registro([string]$Colmena, [string]$Ruta, [string]$Nombre) {
    $r = [ordered]@{ existe_clave = $false; existe_valor = $false; tipo_dato = $null; dato = $null }
    if ($script:sim) {
        $clave = Get-Prop $script:sim.registro "$Colmena\$Ruta"
        if ($null -eq $clave) { return $r }
        $r.existe_clave = $true
        $v = Get-Prop $clave $Nombre
        if ($null -ne $v) { $r.existe_valor = $true; $r.tipo_dato = $v.tipo; $r.dato = $v.dato }
        return $r
    }
    $base = if ($Colmena -eq 'HKLM') { [Microsoft.Win32.RegistryKey]::OpenBaseKey('LocalMachine', 'Registry64') } else { [Microsoft.Win32.RegistryKey]::OpenBaseKey('Users', 'Registry64') }
    $sub = if ($Colmena -eq 'HKLM') { $Ruta } else { "$Sid\$Ruta" }
    $k = $base.OpenSubKey($sub, $false)
    if ($null -eq $k) { return $r }
    try {
        $r.existe_clave = $true
        if (@($k.GetValueNames()) -contains $Nombre) {
            $r.existe_valor = $true
            $tipo = "$($k.GetValueKind($Nombre))"
            $r.tipo_dato = $nombresTipo[$tipo]
            $d = $k.GetValue($Nombre, $null, 'DoNotExpandEnvironmentNames')
            $r.dato = switch ($tipo) {
                'DWord' { if ([int64]$d -lt 0) { [int64]$d + 4294967296 } else { [int64]$d } }
                'QWord' { [int64]$d }
                'MultiString' { , @($d) }
                'Binary' { -join (@($d) | ForEach-Object { $_.ToString('x2') }) }
                'None' { -join (@($d) | ForEach-Object { $_.ToString('x2') }) }
                default { [string]$d }
            }
        }
    }
    finally { $k.Close() }
    return $r
}

# Devuelve $null si no existe, o @{ start; delayed } del servicio. Con -Instancias, los nombres <nombre>_<hex>.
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
function Get-InstanciasServicio([string]$Nombre) {
    $patron = '^' + [regex]::Escape($Nombre) + '_[0-9a-fA-F]+$'
    $todos = if ($script:sim) { @($script:sim.servicios.PSObject.Properties | ForEach-Object { $_.Name }) }
    else { [Microsoft.Win32.RegistryKey]::OpenBaseKey('LocalMachine', 'Registry64').OpenSubKey('SYSTEM\CurrentControlSet\Services', $false).GetSubKeyNames() }
    @($todos | Where-Object { $_ -match $patron } | Sort-Object)
}

# Devuelve $null si no existe, o $true / $false (habilitada).
$script:planificador = $null
function Read-Tarea([string]$Carpeta, [string]$Nombre) {
    if ($script:sim) {
        $t = Get-Prop $script:sim.tareas "$Carpeta$Nombre"
        if ($null -eq $t) { return $null }
        return [bool]$t.habilitada
    }
    if (-not $script:planificador) { $script:planificador = New-Object -ComObject Schedule.Service; $script:planificador.Connect() }
    $ruta = $Carpeta.TrimEnd('\'); if (-not $ruta) { $ruta = '\' }
    try { $f = $script:planificador.GetFolder($ruta) } catch { return $null }
    try { return [bool]$f.GetTask($Nombre).Enabled } catch { return $null }
}

function Get-Windows {
    if ($script:sim) { return $script:sim.windows }
    $cv = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
    [ordered]@{ build = [int64]$cv.CurrentBuildNumber; ubr = [int64]$cv.UBR; edition_id = "$($cv.EditionID)"; installation_type = "$($cv.InstallationType)"
        arquitectura = "$env:PROCESSOR_ARCHITECTURE".ToLowerInvariant(); idioma = [Globalization.CultureInfo]::InstalledUICulture.Name }
}

# ---------- lectura de los atomos ----------
function Get-Inicio($s) {
    if ($null -eq $s -or $null -eq $s.start) { return $null }
    switch ([int]$s.start) {
        0 { 'arranque' } 1 { 'sistema' } 3 { 'manual' } 4 { 'deshabilitado' }
        2 { if ($s.delayed -eq 1) { 'automatico_retrasado' } else { 'automatico' } }
        default { "otro_$($s.start)" }
    }
}

function Get-EstadoAtomo($a) {
    $o = $a.objetivo
    $e = [ordered]@{ id = $a.id; tipo = $a.tipo }
    switch ($a.tipo) {
        'registro' {
            $e.alcance = if ($o.colmena -eq 'HKCU') { 'cuenta' } else { 'equipo' }
            if ($o.vista -ne 'nativa') { throw "vista no prevista en $($a.id): $($o.vista)" }
            $v = Read-Registro $o.colmena $o.ruta $o.nombre
            foreach ($k in $v.Keys) { $e[$k] = $v[$k] }
            $e.igual_al_atomo = ($a.accion -eq 'establecer_valor' -and $v.existe_valor -and $v.tipo_dato -eq $a.tipo_dato -and "$($v.dato)" -ceq "$($a.valor)")
        }
        'servicio' {
            $e.alcance = 'equipo'
            $s = Read-Servicio $o.nombre
            $e.existe = $null -ne $s
            $e.inicio = Get-Inicio $s
            if ($o.por_usuario) {
                $inst = @(Get-InstanciasServicio $o.nombre)
                $e.instancias = $inst.Count
                $e.inicio_instancias = @($inst | ForEach-Object { Get-Inicio (Read-Servicio $_) } | Sort-Object -Unique)
            }
            $e.igual_al_atomo = ($e.inicio -eq $a.valor)
        }
        'tarea_programada' {
            $e.alcance = 'equipo'
            $h = Read-Tarea $o.carpeta $o.nombre
            $e.existe = $null -ne $h
            $e.habilitada = $h
            $e.igual_al_atomo = ($a.accion -eq 'deshabilitar' -and $h -eq $false)
        }
    }
    $e
}

# ---------- JSON propio: mismo texto en PowerShell 5.1 y 7 ----------
function ConvertTo-JsonEstable($v, [int]$n = 0) {
    $sp = '  ' * ($n + 1); $sp0 = '  ' * $n
    if ($null -eq $v) { return 'null' }
    if ($v -is [bool]) { return $(if ($v) { 'true' } else { 'false' }) }
    if ($v -is [int] -or $v -is [long] -or $v -is [uint32]) { return [string][int64]$v }
    if ($v -is [string] -or $v -is [char]) {
        $sb = New-Object Text.StringBuilder; [void]$sb.Append('"')
        foreach ($ch in ([string]$v).ToCharArray()) {
            $c = [int]$ch
            if ($ch -eq '"') { [void]$sb.Append('\"') } elseif ($ch -eq '\') { [void]$sb.Append('\\') }
            elseif ($c -eq 10) { [void]$sb.Append('\n') } elseif ($c -eq 13) { [void]$sb.Append('\r') } elseif ($c -eq 9) { [void]$sb.Append('\t') }
            elseif ($c -lt 32) { [void]$sb.Append(('\u{0:x4}' -f $c)) } else { [void]$sb.Append($ch) }
        }
        [void]$sb.Append('"'); return $sb.ToString()
    }
    if ($v -is [Collections.IDictionary]) {
        if ($v.Count -eq 0) { return '{}' }
        $p = foreach ($k in $v.Keys) { $sp + (ConvertTo-JsonEstable ([string]$k)) + ': ' + (ConvertTo-JsonEstable $v[$k] ($n + 1)) }
        return "{`n" + ($p -join ",`n") + "`n$sp0}"
    }
    if ($v -is [Management.Automation.PSCustomObject]) {
        $d = [ordered]@{}; foreach ($q in $v.PSObject.Properties) { $d[$q.Name] = $q.Value }; return ConvertTo-JsonEstable $d $n
    }
    if ($v -is [Collections.IEnumerable]) {
        $l = @($v); if ($l.Count -eq 0) { return '[]' }
        $p = foreach ($x in $l) { $sp + (ConvertTo-JsonEstable $x ($n + 1)) }
        return "[`n" + ($p -join ",`n") + "`n$sp0]"
    }
    if ($v -is [double] -or $v -is [decimal]) { throw "no se admiten decimales en el JSON: $v" }
    throw "tipo no previsto en el JSON: $($v.GetType().FullName)"
}

# ---------- principal ----------
$manifiesto = [IO.File]::ReadAllText([IO.Path]::Combine($Catalogo, 'manifiesto.json'), [Text.Encoding]::UTF8) | ConvertFrom-Json
$atomos = foreach ($t in 'registro', 'servicio', 'tarea_programada') {
    $f = [IO.Path]::Combine($Catalogo, 'atomos', "$t.json")
    if (Test-Path $f) { ([IO.File]::ReadAllText($f, [Text.Encoding]::UTF8) | ConvertFrom-Json).atomos }
}
# Orden ordinal por id: no depende del idioma del sistema
$porId = @{}
foreach ($a in $atomos) { if ($porId.ContainsKey($a.id)) { throw "id repetido: $($a.id)" }; $porId[$a.id] = $a }
$claves = [string[]]@($porId.Keys)
[Array]::Sort($claves, [StringComparer]::Ordinal)
$atomos = @($claves | ForEach-Object { $porId[$_] })
$yo = if ($script:sim) { Get-Prop $script:sim 'cuenta' } else {
    if (([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) { 'local_admin' } else { 'local_estandar' }
}
$doc = [ordered]@{
    formato = 'optlab-estado-inicial 1'
    catalogo = [ordered]@{ version = $manifiesto.version_catalogo; sha256_manifiesto = $manifiesto.sha256 }
    windows = Get-Windows
    cuenta = $yo
    atomos = @($atomos | ForEach-Object { Get-EstadoAtomo $_ })
}
$texto = (ConvertTo-JsonEstable $doc) + "`n"
if (-not $Salida) { $Salida = [IO.Path]::Combine($env:OPTLAB_SALIDA, 'estado-inicial.json') }
[IO.File]::WriteAllText($Salida, $texto, (New-Object Text.UTF8Encoding($false)))
$c = @($doc.atomos)
"atomos $($c.Count): registro $(@($c | Where-Object tipo -eq 'registro').Count), servicio $(@($c | Where-Object tipo -eq 'servicio').Count), tarea $(@($c | Where-Object tipo -eq 'tarea_programada').Count); ya iguales al atomo $(@($c | Where-Object igual_al_atomo).Count)"
exit 0
