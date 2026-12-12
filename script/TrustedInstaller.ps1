<#
.SYNOPSIS
    Módulo opcional: aplica los cambios que Windows protege, usando el acceso de
    TrustedInstaller (el nivel más alto del sistema, por encima del administrador).

.DESCRIPTION
    Privacidad.ps1 carga este archivo SOLO si está al lado suyo. Cuando un cambio
    falla porque Windows lo protege ("ni el administrador puede cambiarlo"), el
    programa principal llama a Invoke-ReintentoTrustedInstaller.

    Este módulo:
      1. Muestra en pantalla qué cambios necesitan ese acceso y PIDE CONFIRMACIÓN.
         Sin un "sí" explícito no hace nada.
      2. Arranca el servicio TrustedInstaller de Windows, le pide prestado su token
         y lanza un PowerShell hijo con ese acceso que aplica SOLO esos cambios.
      3. No toca los permisos de ninguna clave ni tarea: quedan tan protegidas como
         antes. Revertir usa el mismo camino.

    Es un archivo aparte y opcional a propósito: si no está, el programa principal
    sigue funcionando igual y esos cambios quedan sin aplicar, con un aviso.
#>

Set-StrictMode -Version 2

# Mensaje que usa el programa principal para reconocer un cambio protegido por Windows.
$script:TI_MSG_PROTEGIDO = 'protegido por Windows (ni el administrador puede cambiarlo)'

function Test-TrustedInstallerDisponible {
    # Hace falta ser administrador y que exista el servicio TrustedInstaller.
    if (-not $script:EsAdmin) { return $false }
    return [bool](Get-Service -Name TrustedInstaller -ErrorAction SilentlyContinue)
}

# ----------------------------------------------------------------------
# Traducir una acción (activar o revertir) a operaciones concretas de registro/tarea.
# Las operaciones son simples y auditables: poner/borrar un valor, crear/borrar una
# clave, importar un .reg, o habilitar/deshabilitar una tarea.
# ----------------------------------------------------------------------
# TrustedInstaller corre con OTRO perfil de usuario, así que su HKCU no es el del usuario.
# Por eso solo tiene sentido para cosas del equipo (HKLM/HKU, servicios y tareas), nunca HKCU.
function Test-AlcanceTI($a) {
    switch ($a.t) {
        'reg'      { return ($a.ruta -notmatch '^HKCU\\') }
        'clave'    { return ($a.ruta -notmatch '^HKCU\\') }
        'servicio' { return $true }
        'tarea'    { return $true }
        default    { return $false }
    }
}

function Get-OpsConcretasTI($a, [string]$dir) {
    $ops = New-Object System.Collections.Generic.List[hashtable]
    $orig = $null
    $clave = Get-ClaveAccion $a
    if ($script:Backup.ContainsKey($clave)) { $orig = $script:Backup[$clave] }

    switch ($a.t) {
        'reg' {
            if ($dir -eq 'activar') {
                if ($null -eq $a.on) { $ops.Add(@{ k = 'regdel'; ruta = $a.ruta; nombre = $a.nombre }) }
                else { $ops.Add(@{ k = 'regset'; ruta = $a.ruta; nombre = $a.nombre; tipo = $a.tipo; valor = $a.on }) }
            } else {
                if ($orig -and $orig.existe) { $ops.Add(@{ k = 'regset'; ruta = $a.ruta; nombre = $a.nombre; tipo = $orig.tipo; valor = $orig.valor }) }
                elseif ($orig) { $ops.Add(@{ k = 'regdel'; ruta = $a.ruta; nombre = $a.nombre }) }
                elseif ($a.off -ne '?' -and $null -ne $a.off) { $ops.Add(@{ k = 'regset'; ruta = $a.ruta; nombre = $a.nombre; tipo = $a.tipo; valor = $a.off }) }
                else { $ops.Add(@{ k = 'regdel'; ruta = $a.ruta; nombre = $a.nombre }) }
            }
        }
        'servicio' {
            # Un servicio se cambia por su valor Start en el registro.
            foreach ($n in @(Get-ServiciosCoinciden $a.nombre)) {
                $ruta = "$SvcRaiz\$n"
                if ($dir -eq 'activar') { $ops.Add(@{ k = 'regset'; ruta = $ruta; nombre = 'Start'; tipo = 'DWord'; valor = $a.on }) }
                else {
                    $valor = 3
                    if ($orig -and $orig.start -is [hashtable] -and $orig.start.ContainsKey($n) -and $null -ne $orig.start[$n]) { $valor = [int]$orig.start[$n] }
                    elseif ($a.off -ne '?' -and $null -ne $a.off) { $valor = [int]$a.off }
                    $ops.Add(@{ k = 'regset'; ruta = $ruta; nombre = 'Start'; tipo = 'DWord'; valor = $valor })
                }
            }
        }
        'clave' {
            if ($dir -eq 'activar') {
                if ($a.on -eq 'existe') { $ops.Add(@{ k = 'keyadd'; ruta = $a.ruta }) }
                else { $ops.Add(@{ k = 'keydel'; ruta = $a.ruta }) }
            } else {
                if ($orig -and $orig.archivo -and (Test-Path $orig.archivo)) { $ops.Add(@{ k = 'keyimport'; archivo = $orig.archivo }) }
                elseif ($orig -and -not $orig.existe -and $a.on -eq 'existe') { $ops.Add(@{ k = 'keydel'; ruta = $a.ruta }) }
                elseif ($a.on -eq 'existe' -and -not $orig) { $ops.Add(@{ k = 'keydel'; ruta = $a.ruta }) }
            }
        }
        'tarea' {
            foreach ($t in @(Get-TareasCoinciden $a.ruta)) {
                $full = ($t.TaskPath + $t.TaskName)
                if ($dir -eq 'activar') { $ops.Add(@{ k = 'taskdisable'; tarea = $full }) }
                else {
                    $habilitar = $true
                    $k2 = $t.TaskPath + $t.TaskName
                    if ($orig -and $orig.habilitada -and $orig.habilitada.ContainsKey($k2)) { $habilitar = [bool]$orig.habilitada[$k2] }
                    if ($habilitar) { $ops.Add(@{ k = 'taskenable'; tarea = $full }) }
                }
            }
        }
    }
    return , ($ops.ToArray())
}

# ----------------------------------------------------------------------
# Lanzar un PowerShell con el token de TrustedInstaller.
# ----------------------------------------------------------------------
function Initialize-TipoTI {
    if ('PrivWin.TI' -as [type]) { return }
    Add-Type -Namespace PrivWin -Name TI -MemberDefinition @'
[StructLayout(LayoutKind.Sequential)] public struct LUID { public uint Lo; public int Hi; }
[StructLayout(LayoutKind.Sequential)] public struct TOKPRIV { public uint Count; public LUID Luid; public uint Attr; }
[StructLayout(LayoutKind.Sequential, CharSet=CharSet.Unicode)] public struct STARTUPINFO {
    public int cb; public string reserved; public string desktop; public string title;
    public int x, y, xsize, ysize, xcount, ycount, fill, flags;
    public short show, r2; public System.IntPtr r3, stdin, stdout, stderr; }
[StructLayout(LayoutKind.Sequential)] public struct PROCINFO { public System.IntPtr proc, thread; public int pid, tid; }

[DllImport("kernel32.dll")] public static extern System.IntPtr GetCurrentProcess();
[DllImport("kernel32.dll", SetLastError=true)] public static extern System.IntPtr OpenProcess(uint acc, bool inh, int pid);
[DllImport("kernel32.dll", SetLastError=true)] public static extern bool CloseHandle(System.IntPtr h);
[DllImport("kernel32.dll", SetLastError=true)] public static extern uint WaitForSingleObject(System.IntPtr h, uint ms);
[DllImport("kernel32.dll", SetLastError=true)] public static extern bool GetExitCodeProcess(System.IntPtr h, out uint code);
[DllImport("advapi32.dll", SetLastError=true)] public static extern bool OpenProcessToken(System.IntPtr p, uint acc, out System.IntPtr tok);
[DllImport("advapi32.dll", SetLastError=true)] public static extern bool DuplicateTokenEx(System.IntPtr tok, uint acc, System.IntPtr attr, int imp, int type, out System.IntPtr newtok);
[DllImport("advapi32.dll", SetLastError=true, CharSet=CharSet.Unicode)] public static extern bool LookupPrivilegeValue(string host, string name, out LUID luid);
[DllImport("advapi32.dll", SetLastError=true)] public static extern bool AdjustTokenPrivileges(System.IntPtr tok, bool dis, ref TOKPRIV news, int len, System.IntPtr prev, System.IntPtr ret);
[DllImport("advapi32.dll", SetLastError=true, CharSet=CharSet.Unicode)] public static extern bool CreateProcessWithTokenW(System.IntPtr tok, uint logon, string app, string cmd, uint flags, System.IntPtr env, string dir, ref STARTUPINFO si, out PROCINFO pi);
[DllImport("advapi32.dll", SetLastError=true)] public static extern bool ImpersonateLoggedOnUser(System.IntPtr tok);
[DllImport("advapi32.dll", SetLastError=true)] public static extern bool RevertToSelf();
'@ -ErrorAction Stop
}

function Enable-PrivilegioTI([string]$nombre) {
    $TOKEN_ADJUST = 0x0028   # ADJUST_PRIVILEGES | QUERY
    $h = [IntPtr]::Zero
    if (-not [PrivWin.TI]::OpenProcessToken([PrivWin.TI]::GetCurrentProcess(), $TOKEN_ADJUST, [ref]$h)) { return $false }
    try {
        $luid = New-Object PrivWin.TI+LUID
        if (-not [PrivWin.TI]::LookupPrivilegeValue($null, $nombre, [ref]$luid)) { return $false }
        $tp = New-Object PrivWin.TI+TOKPRIV
        $tp.Count = 1; $tp.Luid = $luid; $tp.Attr = 0x2    # SE_PRIVILEGE_ENABLED
        return [PrivWin.TI]::AdjustTokenPrivileges($h, $false, [ref]$tp, 0, [IntPtr]::Zero, [IntPtr]::Zero)
    } finally { [void][PrivWin.TI]::CloseHandle($h) }
}

# Ejecuta "powershell.exe -File $script" como TrustedInstaller. Devuelve el código de salida.
function Invoke-PowerShellComoTI([string]$scriptHijo) {
    Initialize-TipoTI
    $okDebug = Enable-PrivilegioTI 'SeDebugPrivilege'
    $okImp = Enable-PrivilegioTI 'SeImpersonatePrivilege'
    Write-Log "  TrustedInstaller: SeDebug=$okDebug SeImpersonate=$okImp"

    $PROCESS_QUERY_INFORMATION = 0x0400
    $TOKEN_DUP_QUERY = 0x000A           # TOKEN_DUPLICATE | TOKEN_QUERY
    $TOKEN_TI = 0x018B                  # DUPLICATE|QUERY|ASSIGN_PRIMARY|ADJUST_DEFAULT|ADJUST_SESSIONID
    $MAX = 0x02000000                   # MAXIMUM_ALLOWED

    # Paso 1: hacerse pasar por SYSTEM. Con permiso de administrador NO se puede abrir
    # el token de TrustedInstaller (error 5); como SYSTEM, sí. Se toma prestado el token
    # de winlogon.exe (que corre como SYSTEM) solo para este hilo.
    $wl = (Get-Process -Name winlogon -ErrorAction Stop | Select-Object -First 1).Id
    $hWl = [PrivWin.TI]::OpenProcess($PROCESS_QUERY_INFORMATION, $false, [int]$wl)
    if ($hWl -eq [IntPtr]::Zero) { throw "No se pudo abrir winlogon (error $([Runtime.InteropServices.Marshal]::GetLastWin32Error()))." }
    $hWlTok = [IntPtr]::Zero; $hSysImp = [IntPtr]::Zero
    $hProc = [IntPtr]::Zero; $hTok = [IntPtr]::Zero; $hDup = [IntPtr]::Zero
    try {
        if (-not [PrivWin.TI]::OpenProcessToken($hWl, $TOKEN_DUP_QUERY, [ref]$hWlTok)) { throw "No se pudo abrir el token de winlogon (error $([Runtime.InteropServices.Marshal]::GetLastWin32Error()))." }
        if (-not [PrivWin.TI]::DuplicateTokenEx($hWlTok, $MAX, [IntPtr]::Zero, 2, 2, [ref]$hSysImp)) { throw 'No se pudo duplicar el token de SYSTEM.' }  # SecurityImpersonation, TokenImpersonation

        # Arrancar el servicio TrustedInstaller y ubicar su proceso.
        $svc = Get-Service -Name TrustedInstaller -ErrorAction Stop
        if ($svc.Status -ne 'Running') { Start-Service TrustedInstaller }
        $pid2 = (Get-CimInstance Win32_Service -Filter "Name='TrustedInstaller'" -ErrorAction Stop).ProcessId
        if (-not $pid2) { throw 'No se pudo arrancar el servicio TrustedInstaller.' }

        # Paso 2: ya como SYSTEM, abrir y duplicar el token de TrustedInstaller.
        if (-not [PrivWin.TI]::ImpersonateLoggedOnUser($hSysImp)) { throw "No se pudo impersonar a SYSTEM (error $([Runtime.InteropServices.Marshal]::GetLastWin32Error()))." }
        try {
            $hProc = [PrivWin.TI]::OpenProcess($PROCESS_QUERY_INFORMATION, $false, [int]$pid2)
            if ($hProc -eq [IntPtr]::Zero) { throw "No se pudo abrir el proceso TrustedInstaller (pid $pid2, error $([Runtime.InteropServices.Marshal]::GetLastWin32Error()))." }
            if (-not [PrivWin.TI]::OpenProcessToken($hProc, $TOKEN_TI, [ref]$hTok)) { throw "No se pudo abrir el token de TrustedInstaller (error $([Runtime.InteropServices.Marshal]::GetLastWin32Error()))." }
            if (-not [PrivWin.TI]::DuplicateTokenEx($hTok, $MAX, [IntPtr]::Zero, 2, 1, [ref]$hDup)) { throw 'No se pudo duplicar el token de TrustedInstaller.' }  # TokenPrimary
        } finally { [void][PrivWin.TI]::RevertToSelf() }

        # Paso 3: ya de vuelta como administrador (que tiene SeImpersonate), lanzar el proceso con el token de TI.
        $si = New-Object PrivWin.TI+STARTUPINFO
        $si.cb = [Runtime.InteropServices.Marshal]::SizeOf($si)
        $si.desktop = 'winsta0\default'
        $pi = New-Object PrivWin.TI+PROCINFO
        $exe = Join-Path $env:windir 'System32\WindowsPowerShell\v1.0\powershell.exe'
        $dir = Join-Path $env:windir 'System32'
        $cmd = "`"$exe`" -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$scriptHijo`""
        $LOGON_WITH_PROFILE = 1; $CREATE_NO_WINDOW = 0x08000000
        if (-not [PrivWin.TI]::CreateProcessWithTokenW($hDup, $LOGON_WITH_PROFILE, $exe, $cmd, $CREATE_NO_WINDOW, [IntPtr]::Zero, $dir, [ref]$si, [ref]$pi)) {
            $code = [Runtime.InteropServices.Marshal]::GetLastWin32Error()
            throw "No se pudo lanzar el proceso como TrustedInstaller (error $code)."
        }
        [void][PrivWin.TI]::WaitForSingleObject($pi.proc, 120000)
        $exit = 0
        [void][PrivWin.TI]::GetExitCodeProcess($pi.proc, [ref]$exit)
        [void][PrivWin.TI]::CloseHandle($pi.proc); [void][PrivWin.TI]::CloseHandle($pi.thread)
        return [int]$exit
    } finally {
        [void][PrivWin.TI]::RevertToSelf()
        foreach ($h in @($hTok, $hDup, $hProc, $hWlTok, $hSysImp, $hWl)) { if ($h -ne [IntPtr]::Zero) { [void][PrivWin.TI]::CloseHandle($h) } }
    }
}

# ----------------------------------------------------------------------
# Genera el script hijo que corre como TrustedInstaller y aplica las operaciones.
# Las operaciones van como JSON; el hijo escribe un JSON con el resultado de cada una.
# ----------------------------------------------------------------------
function Write-ScriptHijoTI($ops, [string]$rutaOps, [string]$rutaResultado, [string]$rutaHijo) {
    $ops | ConvertTo-Json -Depth 6 | Set-Content -Path $rutaOps -Encoding UTF8
    $codigo = @'
$ErrorActionPreference = 'Stop'
$ops = Get-Content -Raw -Encoding UTF8 -Path "__OPS__" | ConvertFrom-Json
$res = @()
function Split-Ruta([string]$ruta) {
    $p = $ruta -split '\\', 2
    $hive = switch ($p[0].ToUpper()) {
        'HKLM' { [Microsoft.Win32.RegistryHive]::LocalMachine }
        'HKCU' { [Microsoft.Win32.RegistryHive]::CurrentUser }
        'HKU'  { [Microsoft.Win32.RegistryHive]::Users }
        'HKCR' { [Microsoft.Win32.RegistryHive]::ClassesRoot }
    }
    $base = [Microsoft.Win32.RegistryKey]::OpenBaseKey($hive, [Microsoft.Win32.RegistryView]::Registry64)
    return @{ Base = $base; Sub = $p[1].Trim('\') }
}
function Convert-Dato($valor, [string]$tipo) {
    switch ($tipo) {
        'DWord'        { return [BitConverter]::ToInt32([BitConverter]::GetBytes([uint32]([int64]$valor -band 0xFFFFFFFF)), 0) }
        'QWord'        { return [int64]$valor }
        'MultiString'  { return , ([string[]]@($valor)) }
        'Binary'       { return , [byte[]]@(([string]$valor -split '[\s,]+' | Where-Object { $_ } | ForEach-Object { [Convert]::ToByte($_, 16) })) }
        default        { return [string]$valor }
    }
}
foreach ($o in $ops) {
    try {
        switch ($o.k) {
            'regset' {
                $r = Split-Ruta $o.ruta; $k = $r.Base.CreateSubKey($r.Sub)
                $tipo = if ($o.tipo) { $o.tipo } else { 'String' }
                $nombre = if ($o.nombre) { [string]$o.nombre } else { '' }
                $k.SetValue($nombre, (Convert-Dato $o.valor $tipo), [Microsoft.Win32.RegistryValueKind]$tipo); $k.Close()
            }
            'regdel' {
                $r = Split-Ruta $o.ruta; $k = $r.Base.OpenSubKey($r.Sub, $true)
                if ($k) { $nombre = if ($o.nombre) { [string]$o.nombre } else { '' }; $k.DeleteValue($nombre, $false); $k.Close() }
            }
            'keyadd'  { $r = Split-Ruta $o.ruta; $r.Base.CreateSubKey($r.Sub).Close() }
            'keydel'  { $r = Split-Ruta $o.ruta; $r.Base.DeleteSubKeyTree($r.Sub, $false) }
            'keyimport' { cmd.exe /c "reg.exe import `"$($o.archivo)`" /reg:64 >nul 2>&1"; if ($LASTEXITCODE -ne 0) { throw "reg import devolvió $LASTEXITCODE" } }
            'taskdisable' { $t = $o.tarea; $p = Split-Path $t; $n = Split-Path $t -Leaf; schtasks.exe /Change /TN "$t" /Disable | Out-Null; if ($LASTEXITCODE -ne 0) { throw "schtasks devolvió $LASTEXITCODE" } }
            'taskenable'  { $t = $o.tarea; schtasks.exe /Change /TN "$t" /Enable | Out-Null; if ($LASTEXITCODE -ne 0) { throw "schtasks devolvió $LASTEXITCODE" } }
        }
        $res += @{ i = $o.i; ok = $true; err = '' }
    } catch {
        $res += @{ i = $o.i; ok = $false; err = $_.Exception.Message }
    }
}
$res | ConvertTo-Json -Depth 4 | Set-Content -Path "__RES__" -Encoding UTF8
'@
    $codigo = $codigo.Replace('__OPS__', $rutaOps).Replace('__RES__', $rutaResultado)
    Set-Content -Path $rutaHijo -Value $codigo -Encoding UTF8
}

# ----------------------------------------------------------------------
# Entrada que usa el programa principal.
#   $items: lista de @{ Op=<opción>; Accion=<acción>; Dir='activar'|'revertir' }
#   Devuelve lista de @{ Item=...; Ok=$bool; Error=... }.
# Pide confirmación antes de usar el acceso TrustedInstaller (salvo -Forzar).
# ----------------------------------------------------------------------
function Invoke-ReintentoTrustedInstaller($items, [switch]$Forzar) {
    $resultado = @()
    $items = @($items)
    if ($items.Count -eq 0) { return $resultado }

    if (-not (Test-TrustedInstallerDisponible)) {
        foreach ($it in $items) { $resultado += @{ Item = $it; Ok = $false; Error = 'TrustedInstaller no disponible.' } }
        return $resultado
    }

    # TrustedInstaller no sirve para HKCU (otro perfil) ni para apps/capacidades/archivos.
    $noElegibles = @($items | Where-Object { -not (Test-AlcanceTI $_.Accion) })
    $items = @($items | Where-Object { Test-AlcanceTI $_.Accion })
    foreach ($it in $noElegibles) { $resultado += @{ Item = $it; Ok = $false; Error = 'protegido por Windows (TrustedInstaller no aplica a HKCU ni a este tipo de cambio)' } }
    if ($items.Count -eq 0) { return $resultado }

    # --- Pedir acceso: mostrar qué se va a cambiar y con qué nivel. ---
    Write-Host ''
    Write-Host '  ================================================================' -ForegroundColor Yellow
    Write-Host "  $($items.Count) cambio(s) no se pudieron aplicar: Windows los protege" -ForegroundColor Yellow
    Write-Host '  y ni el administrador puede cambiarlos.' -ForegroundColor Yellow
    Write-Host ''
    Write-Host '  Se pueden aplicar con el acceso de TrustedInstaller, el nivel mas'
    Write-Host '  alto de Windows (por encima del administrador):'
    foreach ($it in $items) {
        $que = Get-ClaveAccion $it.Accion
        Write-Host ("    - [{0}] {1}" -f $it.Dir, $que) -ForegroundColor Gray
    }
    Write-Host ''
    Write-Host '  Esto arranca el servicio TrustedInstaller y ejecuta SOLO estos'
    Write-Host '  cambios con ese acceso. No cambia los permisos de ninguna clave'
    Write-Host '  ni tarea: quedan tan protegidas como antes.'
    Write-Host '  ================================================================' -ForegroundColor Yellow

    if ($Forzar) {
        Write-Host '  (-Forzar: se aplican sin preguntar)' -ForegroundColor DarkGray
    } else {
        $r = Read-Host '  Aplicar estos cambios con acceso TrustedInstaller? (S/N)'
        if ($r -notmatch '^[sS]') {
            foreach ($it in $items) { $resultado += @{ Item = $it; Ok = $false; Error = 'protegido por Windows (no se aplicó con TrustedInstaller: cancelado)' } }
            return $resultado
        }
    }

    # --- Traducir cada item a operaciones concretas. ---
    $ops = New-Object System.Collections.Generic.List[hashtable]
    for ($i = 0; $i -lt $items.Count; $i++) {
        $concretas = Get-OpsConcretasTI $items[$i].Accion $items[$i].Dir
        foreach ($op in $concretas) {
            $h = @{}; foreach ($clave in $op.Keys) { $h[$clave] = $op[$clave] }
            $h['i'] = $i
            $ops.Add($h)
        }
    }
    if ($ops.Count -eq 0) {
        foreach ($it in $items) { $resultado += @{ Item = $it; Ok = $false; Error = 'No se pudo traducir el cambio para TrustedInstaller.' } }
        return $resultado
    }

    $tmp = Join-Path $env:TEMP ('privwin_ti_' + [Guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $tmp -Force | Out-Null
    $rutaHijo = Join-Path $tmp 'hijo.ps1'
    $rutaOps = Join-Path $tmp 'ops.json'
    $rutaRes = Join-Path $tmp 'res.json'
    $okPorItem = @{}
    try {
        Write-ScriptHijoTI ($ops.ToArray()) $rutaOps $rutaRes $rutaHijo
        Write-Log "TrustedInstaller: aplicando $($ops.Count) operaciones de $($items.Count) cambios"
        $code = Invoke-PowerShellComoTI $rutaHijo
        if (-not (Test-Path $rutaRes)) { throw "El proceso TrustedInstaller no dejó resultado (código $code)." }
        $res = @(Get-Content -Raw -Encoding UTF8 $rutaRes | ConvertFrom-Json)
        # Un item queda OK si todas sus operaciones quedaron OK.
        foreach ($i in 0..($items.Count - 1)) { $okPorItem[$i] = $true }
        $errPorItem = @{}
        foreach ($r in $res) {
            if (-not $r.ok) { $okPorItem[[int]$r.i] = $false; $errPorItem[[int]$r.i] = $r.err }
        }
        for ($i = 0; $i -lt $items.Count; $i++) {
            if ($okPorItem[$i]) { $resultado += @{ Item = $items[$i]; Ok = $true; Error = '' } }
            else { $resultado += @{ Item = $items[$i]; Ok = $false; Error = "TrustedInstaller no pudo: $($errPorItem[$i])" } }
        }
    } catch {
        Write-Log "TrustedInstaller: error $($_.Exception.Message)"
        foreach ($it in $items) { $resultado += @{ Item = $it; Ok = $false; Error = "TrustedInstaller falló: $($_.Exception.Message)" } }
    } finally {
        Remove-Item -Recurse -Force $tmp -ErrorAction SilentlyContinue
    }
    return $resultado
}
