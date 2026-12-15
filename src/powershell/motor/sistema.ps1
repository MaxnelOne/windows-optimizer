# SPDX-License-Identifier: GPL-3.0-or-later
# El equipo, detrás de una capa reemplazable. $Sistema es una tabla con:
#   Registro, Disco          IRegistro e IDisco: los de Windows o los de memoria
#   Afuera                   la lectura de otro proceso con la que se confirma cada cambio (lectura.ps1)
#   Raiz                     carpeta de los respaldos
#   Ahora, NuevoId           reloj e identificadores
#   Entorno                  edición, build, arquitectura y quién administra (ADR 0006)
#   ProcesoSid               cuenta del proceso
#   UsuarioDestino           @{ sid; nombre } de quien abrió el programa, o $null si no se sabe
#   Motor, Catalogo          lo que se copia en cada respaldo
#   Esquemas                 los del contrato
#   Simulado                 $true si no se cambia nada del equipo
#   Dudoso                   en simulación, lo que difiere entre las dos lecturas al abrir, o $null

$script:Motor = @{ implementacion = 'powershell'; version = '0.1.0' }
$script:CurrentVersion = 'SOFTWARE\Microsoft\Windows NT\CurrentVersion'

# Solo lee. Familias: la tabla del catálogo
function Get-Entorno($Familias) {
    $base = [Microsoft.Win32.RegistryKey]::OpenBaseKey('LocalMachine', 'Registry64')
    try {
        $k = $base.OpenSubKey($script:CurrentVersion)
        $e = @{ edition_id = [string]$k.GetValue('EditionID'); build = [long]$k.GetValue('CurrentBuildNumber'); ubr = [long]$k.GetValue('UBR', 0)
            instalacion = [string]$k.GetValue('InstallationType'); arquitectura = [OptimizerRebuild.Equipo]::Arquitectura()
            administracion = @{ dominio = [OptimizerRebuild.Equipo]::EnDominio(); mdm = [OptimizerRebuild.Equipo]::EnMdm() } }
        $k.Dispose()
    }
    finally { $base.Dispose() }
    $f = $Familias[[OptimizerRebuild.Texto]::Minusculas($e.edition_id)]
    if ($f) { $e.familia = $f }
    $e
}
function Get-SidProceso { $i = [Security.Principal.WindowsIdentity]::GetCurrent(); try { $i.User.Value } finally { $i.Dispose() } }
function Test-Administrador {
    $i = [Security.Principal.WindowsIdentity]::GetCurrent()
    try { (New-Object Security.Principal.WindowsPrincipal $i).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator) } finally { $i.Dispose() }
}
# Quien abrió el programa (ADR 0005): el SID que pasó el lanzador o, si falta, el de la sesión de Windows.
# Tiene que ser una cuenta con perfil en el equipo. $null: no se sabe
function Get-UsuarioDestino([string]$Sid) {
    if (-not $Sid) {
        $u = [OptimizerRebuild.Equipo]::UsuarioDeSesion(); if (-not $u) { return $null }
        try { $Sid = (New-Object Security.Principal.NTAccount $u).Translate([Security.Principal.SecurityIdentifier]).Value } catch { return $null }
    }
    if ($Sid -cnotmatch '^S-1-[0-9]+(-[0-9]+)+$') { return $null }
    $base = [Microsoft.Win32.RegistryKey]::OpenBaseKey('LocalMachine', 'Registry64')
    try { $k = $base.OpenSubKey("$script:CurrentVersion\ProfileList\$Sid"); if (-not $k) { return $null }; $k.Dispose() } finally { $base.Dispose() }
    $nombre = $Sid
    try { $nombre = (New-Object Security.Principal.SecurityIdentifier $Sid).Translate([Security.Principal.NTAccount]).Value } catch { $null = $_ }
    @{ sid = $Sid; nombre = $nombre }
}

function New-Sistema($Catalogo, [string]$UsuarioDestinoSid) {
    $m = $Catalogo.Manifiesto
    @{ Registro = New-Object OptimizerRebuild.RegistroWindows; Afuera = New-LecturaWindows; Disco = New-Object OptimizerRebuild.DiscoWindows
        Raiz = [OptimizerRebuild.Equipo]::ProgramData() + '\OptimizerRebuild\respaldos'
        Ahora = { [DateTime]::UtcNow }; NuevoId = { [guid]::NewGuid().ToString() }
        Entorno = Get-Entorno $Catalogo.Familias; ProcesoSid = Get-SidProceso; UsuarioDestino = Get-UsuarioDestino $UsuarioDestinoSid
        Motor = $script:Motor; Esquemas = $Catalogo.Esquemas; Simulado = $false
        Catalogo = @{ version_esquema = $m.version_esquema; version_catalogo = $m.version_catalogo; sha256 = $m.sha256 } }
}

# La simulación: el registro de verdad se lee una vez y todo lo demás pasa en memoria. No hay forma de que
# escriba, porque después de esta copia nada del programa tiene el registro ni el disco de Windows.
function ConvertTo-Simulado($Sistema, $Atomos) {
    $real = $Sistema.Registro; $mem = New-Object OptimizerRebuild.RegistroSimulado
    $sid = ''; if ($Sistema.UsuarioDestino) { $sid = $Sistema.UsuarioDestino.sid }
    foreach ($a in $Atomos) {
        if (@($script:AccionesMotor[$a.tipo]) -cnotcontains $a.accion -or ($a.objetivo.colmena -ceq 'HKCU' -and -not $sid)) { continue }
        $o = Resolve-Objetivo $a $sid; $base = Get-RaizRegistro $o; $ruta = $base + '\' + $o.ruta
        if (Test-SinColmena $real $o) { continue }
        $mem.Sembrar($base)
        $c = Get-Captura $real $a.accion $o
        if ($null -eq $c) { $mem.Fallar($ruta, 'ilegible'); continue }
        if ($c.clave_existia) { $mem.Sembrar($ruta) } elseif ($c.ancestro_existente) { $mem.Sembrar($base + '\' + $c.ancestro_existente) }
        if ($c.valor_existia) { $mem.SembrarValor($ruta, $o.nombre, $c.crudo.tipo, $c.crudo.datos) }
    }
    $disco = New-Object OptimizerRebuild.DiscoSimulado
    $disco.SembrarCarpeta([IO.Path]::GetDirectoryName([IO.Path]::GetDirectoryName($Sistema.Raiz)), $null)
    $s = $Sistema.Clone(); $s.Registro = $mem; $s.Disco = $disco; $s.Simulado = $true
    $s.Afuera = New-LecturaDe $mem; $s.Dudoso = Get-LecturaInicial $Sistema $Atomos
    $s
}

# Una sola sesión por equipo, la misma para los dos motores. @{ estado = tomado | ocupado | denegado; mutex }
function Enter-Bloqueo([string]$Nombre = 'Global\OptimizerRebuild-Sesion') {
    try { $m = New-Object Threading.Mutex($false, $Nombre) } catch { return @{ estado = 'denegado' } }
    try { $tomado = $m.WaitOne(0) }
    catch {
        $x = $_.Exception; while ($x.InnerException) { $x = $x.InnerException }
        if ($x -isnot [Threading.AbandonedMutexException]) { $m.Dispose(); return @{ estado = 'denegado' } }
        $tomado = $true # el que lo tenía murió: ahora es nuestro
    }
    if ($tomado) { return @{ estado = 'tomado'; mutex = $m } }
    $m.Dispose(); @{ estado = 'ocupado' }
}
function Exit-Bloqueo($Bloqueo) { if ($Bloqueo.mutex) { $Bloqueo.mutex.ReleaseMutex(); $Bloqueo.mutex.Dispose() } }
