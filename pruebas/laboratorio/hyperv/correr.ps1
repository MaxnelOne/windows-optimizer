<#
.SYNOPSIS
Corre un script en la VM de Hyper-V del laboratorio, desde el punto limpio, y trae su resultado.

.DESCRIPTION
La misma idea que pruebas\laboratorio\laboratorio.ps1, pero con Windows 11 Pro en Hyper-V: vuelve al punto
de control "limpio", copia lo pedido por PowerShell Direct, corre el script con las mismas variables que
en Sandbox, trae los resultados a pruebas\laboratorio\resultados\ y deja la VM apagada.
Si el script termina con 3010 (el codigo de Windows para "hace falta reiniciar") y quedan -Reinicios, la VM
se reinicia y el script corre otra vez con OPTLAB_FASE uno mas. No pide administrador en la PC: alcanza con
"Administradores de Hyper-V". Ver pruebas\laboratorio\hyperv\README.md.

La consola de cada fase se copia al equipo mientras corre (resultados\<corrida>\salida\consola*.txt).
Antes de cada fase se frena el mantenimiento automatico de Windows (MSchedExe Stop: no cambia su configuracion),
para que no deje en cola la tarea de la prueba.

Codigos de salida: 0 bien - 1 el script termino con error - 2 se agoto el tiempo, paso -Silencio sin salida
nueva (o la salida crecio de mas) - 3 no hay VM libre (o memoria para prenderla) - 4 error del laboratorio - 5 la VM no se pudo apagar

.EXAMPLE
powershell -NoProfile -ExecutionPolicy Bypass -File pruebas\laboratorio\hyperv\correr.ps1 -Script pruebas\laboratorio\hyperv\pruebas\humo.ps1
#>
param(
    # .ps1 a correr, dentro del repo
    [Parameter(Mandatory, Position = 0)][string]$Script,
    # Otras rutas del repo que el script necesita. Se copian con su misma ruta relativa
    [string[]]$Incluir = @(),
    # Argumentos para el script, tal cual. Sin % ni caracteres de cmd (& | < > ^)
    [string]$Argumentos = '',
    # Segundos para todo despues de restaurar: copia, fases, reinicios y resultados
    [ValidateRange(30, 172800)][int]$TiempoLimite = 900,
    # administrador: cuenta local elevada, con su HKU\<SID> cargado. sistema: LocalSystem. interactivo: la
    # misma cuenta local, pero iniciada en el escritorio (inicio automatico y un reinicio antes de la fase 1),
    # para lo que pide una sesion de verdad, como la Tienda
    [ValidateSet('administrador', 'sistema', 'interactivo')][string]$Cuenta = 'administrador',
    # Con red solo si la prueba lo necesita: conecta el adaptador al conmutador
    [switch]$ConRed,
    [string]$Conmutador = 'Default Switch',
    # Cuantas veces puede pedir reiniciar el script (saliendo con 3010) o reiniciar la VM el mismo
    [ValidateRange(0, 20)][int]$Reinicios = 0,
    # Corre el script con el PowerShell 7 portable de pruebas\laboratorio\paquetes
    [switch]$PowerShell7,
    # Segundos que espera a que se libere una VM (y la memoria para prenderla) antes de rendirse con 3
    [ValidateRange(0, 86400)][int]$Esperar = 0,
    # Una VM en particular; sin esto, la primera libre de las anotadas en -Datos
    [string]$Maquina = '',
    # Lo que dejo crear-vm.ps1: nombre de la VM, cuenta y clave. Fuera del repo
    [string]$Datos = 'D:\VMs\OptLab-W11\laboratorio.json',
    # Minutos sin salida nueva (consola ni archivos) antes de cortar la fase; 0 = sin limite. Acepta decimales.
    # 20 por defecto: la pausa callada mas larga de una corrida normal guardada fue de 528 s (8,8 min: el paso
    # "aplica los 25" de pruebas\pester\vm\paquetes-real.ps1, que no imprime nada mientras aplica); el doble,
    # redondeado. Una prueba con esperas mas largas imprime avance o pasa un valor mayor
    [ValidateRange(0, 2880)][double]$Silencio = 20
)
$ErrorActionPreference = 'Stop'
$reloj = [Diagnostics.Stopwatch]::StartNew()
$lab = [IO.Path]::GetFullPath([IO.Path]::Combine($PSScriptRoot, '..'))
$repo = [IO.Path]::GetFullPath([IO.Path]::Combine($lab, '..', '..'))
$resultados = [IO.Path]::Combine($lab, 'resultados')
$topeSalida = 512MB
$utf8 = New-Object Text.UTF8Encoding($false)
[void][IO.Directory]::CreateDirectory($resultados)

$id = [guid]::NewGuid().ToString()
$nombre = '{0}-hyperv-{1}-{2}' -f [DateTime]::Now.ToString('yyyyMMdd-HHmmss'), [IO.Path]::GetFileNameWithoutExtension($Script), $id.Substring(0, 4)
$carpeta = [IO.Path]::Combine($resultados, $nombre)
$entrada = [IO.Path]::Combine($carpeta, 'entrada'); $salida = [IO.Path]::Combine($carpeta, 'salida')
$informe = [ordered]@{
    laboratorio = 'hyperv'; estado = 'error_laboratorio'; codigo_script = $null; mensaje = $null; script = $Script; cuenta = $Cuenta
    red = [bool]$ConRed; reinicios = 0; segundos_en_cola = 0; frenos_en_cola = 0; silencio_minutos = $Silencio; fases = @(); powershell = $null; windows = $null; vm = $null; vm_apagada = $null
    segundos = 0; segundos_restaurar = $null; segundos_script = $null; carpeta = $carpeta; resultado_sha256 = $null
}
$codigo = 4; $vmNombre = $null; $mutex = $null; $tomado = $false; $arranque = $null; $arranqueTomado = $false; $sesion = $null; $trabajoSesion = $null; $borrarSalida = $false

# Copia una ruta del repo a la entrada, con su misma ruta relativa. No sigue enlaces.
function Copy-DelRepo([string]$ruta) {
    $o = [IO.Path]::GetFullPath([IO.Path]::Combine($repo, $ruta))
    if (-not $o.StartsWith($repo.TrimEnd('\') + '\', [StringComparison]::OrdinalIgnoreCase)) { throw "fuera del repo: $ruta" }
    $rel = $o.Substring($repo.TrimEnd('\').Length + 1)
    if ($rel -match '^(\.git|\.claude)(\\|$)' -or $resultados.StartsWith($o, [StringComparison]::OrdinalIgnoreCase)) { throw "no se copia a la VM: $rel" }
    $d = [IO.Path]::Combine($entrada, 'repo', $rel)
    if ([IO.File]::Exists($o)) {
        [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($d)); [IO.File]::Copy($o, $d, $true)
    }
    elseif ([IO.Directory]::Exists($o)) {
        & "$env:SystemRoot\System32\robocopy.exe" $o $d /E /XJ /XD .git __pycache__ /NFL /NDL /NJH /NJS /NP | Out-Null
        if ($LASTEXITCODE -ge 8) { throw "no se pudo copiar $rel (robocopy $LASTEXITCODE)" }
    }
    else { throw "no existe: $ruta" }
    $rel
}
function Restante { [int]($TiempoLimite - $script:relojScript.Elapsed.TotalSeconds) }
# Abre una sesion de PowerShell Direct; reintenta mientras la VM arranca. Nulo si se acabo el plazo.
function Open-Sesion([int]$segundos) {
    $r = [Diagnostics.Stopwatch]::StartNew()
    while ($r.Elapsed.TotalSeconds -lt $segundos) {
        try { return New-PSSession -VMName $vmNombre -Credential $cred -ErrorAction Stop } catch { Start-Sleep -Seconds 2 }
    }
    $null
}
function Get-Arranque([object]$s) {
    Invoke-Command -Session $s -ScriptBlock { ([Management.ManagementDateTimeConverter]::ToDmtfDateTime((Get-CimInstance Win32_OperatingSystem).LastBootUpTime)) }
}
# Espera a que la VM vuelva de un reinicio: otra hora de arranque y PowerShell Direct respondiendo
function Wait-Reinicio([string]$antes) {
    while ((Restante) -gt 0) {
        $s = Open-Sesion ([Math]::Min(30, [Math]::Max(1, (Restante))))
        if ($s) {
            try { if ((Get-Arranque $s) -ne $antes) { return $s } } catch { }
            Remove-PSSession $s
        }
        Start-Sleep -Seconds 3
    }
    $null
}

try {
    if ($Argumentos -match '[&|<>^%\r\n]') { throw 'Argumentos tiene caracteres que cmd interpreta' }
    if (-not [IO.File]::Exists($Datos)) { throw "no existe $Datos. Crea la VM con hyperv\crear-vm.ps1" }
    $d = [IO.File]::ReadAllText($Datos) | ConvertFrom-Json
    if ($d.formato -cne 'optlab-hyperv 1') { throw "formato desconocido en $Datos" }
    $cred = New-Object pscredential("$($d.equipo)\$($d.usuario)", (ConvertTo-SecureString $d.clave -AsPlainText -Force))

    # Toma la primera VM libre: cada una tiene su propio bloqueo, y una corrida usa una sola. Ademas tiene que
    # haber memoria para prenderla: con 16 GB en la PC, dos VM de 4 GB a la vez no siempre entran.
    $candidatas = @($d.vm); if ($d.PSObject.Properties['vms']) { $candidatas = @($d.vms) }
    if ($Maquina) { $candidatas = @($candidatas | Where-Object { $_ -ceq $Maquina }); if (-not $candidatas) { throw "la VM $Maquina no es del laboratorio" } }
    # Un bloqueo comun desde mirar la memoria hasta prender la VM: si no, dos corridas ven la misma memoria libre
    $arranque = New-Object Threading.Mutex($false, 'Local\OptLab-HyperV-Arranque')
    $espera = [Diagnostics.Stopwatch]::StartNew(); $falta = $null
    while ($true) {
        try { $arranqueTomado = $arranque.WaitOne(180000) } catch [Threading.AbandonedMutexException] { $arranqueTomado = $true }
        if (-not $arranqueTomado) { throw 'otra corrida tardo mas de 180 s en prender su VM' }
        $falta = 'Todas las VM del laboratorio estan en uso'
        foreach ($n in $candidatas) {
            $m = New-Object Threading.Mutex($false, "Local\OptLab-HyperV-$n")
            $libre = $false
            try { $libre = $m.WaitOne(0) } catch [Threading.AbandonedMutexException] { $libre = $true }
            if (-not $libre) { $m.Dispose(); continue }
            # Con memoria dinamica la VM vuelve con lo que tenia en el punto limpio, cerca del minimo
            $v = Get-VM -Name $n
            $necesita = [long]($v.MemoryStartup / 1MB) + 512
            if ($v.DynamicMemoryEnabled) { $necesita = [long]($v.MemoryMinimum / 1MB) + 512 }
            $hay = [long](Get-CimInstance Win32_PerfFormattedData_PerfOS_Memory).AvailableMBytes
            if ($v.State -eq 'Off' -and $hay -lt $necesita) {
                $falta = "No hay memoria para prender otra VM: hacen falta $necesita MB y hay $hay MB libres"
                $m.ReleaseMutex(); $m.Dispose(); continue
            }
            $mutex = $m; $tomado = $true; $vmNombre = $n; break
        }
        if ($tomado) { break }
        $arranque.ReleaseMutex(); $arranqueTomado = $false
        if ($espera.Elapsed.TotalSeconds -ge $Esperar) { break }
        Start-Sleep -Seconds 15
    }
    if (-not $tomado) { $informe.estado = 'ocupado'; $codigo = 3; $informe.mensaje = "$falta ($($candidatas -join ', '))."; return }
    $informe.vm = $vmNombre
    $vm = Get-VM -Name $vmNombre
    if ($vm.Notes -cne "OptLab-HyperV $($d.marca)") { throw "la VM $vmNombre no es la del laboratorio (sus notas no coinciden)" }
    if (-not (Get-VMSnapshot -VM $vm -Name $d.punto -ErrorAction SilentlyContinue)) { throw "la VM no tiene el punto de control $($d.punto)" }

    # La entrada, armada en la PC antes de tocar la VM
    [void][IO.Directory]::CreateDirectory($salida); [void][IO.Directory]::CreateDirectory($entrada)
    $relScript = Copy-DelRepo $Script
    if ($relScript -notmatch '^[\w .\-\\]+\.ps1$') { throw "el script tiene que ser un .ps1 de nombre simple: $relScript" }
    [void](Copy-DelRepo 'pruebas\laboratorio\vm')
    foreach ($i in @($Incluir -split ',' | Where-Object { $_.Trim() } | ForEach-Object { $_.Trim() })) { [void](Copy-DelRepo $i) }
    $paquete = $null
    if ($PowerShell7) {
        $z = @(Get-ChildItem -LiteralPath ([IO.Path]::Combine($lab, 'paquetes')) -Filter 'PowerShell-7*-win-x64.zip')
        if ($z.Count -ne 1) { throw 'falta el paquete portable de PowerShell 7 (ver paquetes\LEEME.md)' }
        $paquete = $z[0].Name
        $hash = (Get-FileHash -LiteralPath $z[0].FullName -Algorithm SHA256).Hash.ToLowerInvariant()
        $esperado = ([IO.File]::ReadAllText([IO.Path]::Combine($lab, 'paquetes.json')) | ConvertFrom-Json).sha256.$paquete
        if (-not $esperado -or $esperado -cne $hash) { throw "$paquete no tiene el SHA-256 anotado en paquetes.json (tiene $hash)" }
        [void][IO.Directory]::CreateDirectory([IO.Path]::Combine($entrada, 'paquetes'))
        [IO.File]::Copy($z[0].FullName, [IO.Path]::Combine($entrada, 'paquetes', $paquete))
    }
    $trabajo = [ordered]@{ script = $relScript; argumentos = $Argumentos; cuenta = $Cuenta; paquete_pwsh7 = $paquete }
    [IO.File]::WriteAllText([IO.Path]::Combine($entrada, 'trabajo.json'), ($trabajo | ConvertTo-Json), $utf8)
    . ([IO.Path]::Combine($lab, 'vm', 'senales.ps1'))
    $k = [Microsoft.Win32.RegistryKey]::OpenBaseKey('LocalMachine', 'Registry64').OpenSubKey('SOFTWARE\Microsoft\Cryptography')
    $huella = Get-HuellaEquipo $k.GetValue('MachineGuid')
    if (-not $huella) { throw 'no se pudo leer la identidad de esta PC' }
    $vence = [DateTime]::UtcNow.AddSeconds($TiempoLimite + 3600).Ticks
    [IO.File]::WriteAllLines([IO.Path]::Combine($entrada, 'sesion.txt'),
        [string[]]@('laboratorio-optimizer-rebuild 1', $id, [DateTime]::UtcNow.AddHours(-1).Ticks, $vence, $huella), $utf8)

    # Al punto limpio. Tiene la memoria guardada: restaurar es reanudar, sin arrancar Windows
    $r = [Diagnostics.Stopwatch]::StartNew()
    if ($vm.State -ne 'Off') { Stop-VM -VM $vm -TurnOff -Force }
    try {
        # Sin memoria, Hyper-V falla con 0x800705AA aunque el contador diga que alcanzaba: con -Esperar se
        # apaga la VM a medio prender y se reintenta hasta que se acabe la espera
        while ($true) {
            try {
                Restore-VMSnapshot -VMSnapshot (Get-VMSnapshot -VM $vm -Name $d.punto) -Confirm:$false
                Start-VM -VM $vm
                break
            }
            catch {
                $texto = "$($_.Exception.Message) $($_.Exception.InnerException) $_"
                if ($texto -notmatch '800705AA') { throw }
                for ($i = 0; $i -lt 30 -and (Get-VM -Name $vmNombre).State -ne 'Off'; $i++) {
                    try { Stop-VM -VM $vm -TurnOff -Force -ErrorAction Stop } catch { Start-Sleep -Seconds 2 }
                }
                if ($espera.Elapsed.TotalSeconds -ge $Esperar) {
                    $informe.estado = 'ocupado'; $codigo = 3
                    $informe.mensaje = "No hay memoria para prender $vmNombre (0x800705AA). Usa -Esperar para que espere."; return
                }
                Start-Sleep -Seconds 30
            }
        }
    }
    finally { if ($arranqueTomado) { $arranque.ReleaseMutex(); $arranqueTomado = $false } }
    if ($ConRed) { Connect-VMNetworkAdapter -VMName $vmNombre -SwitchName $Conmutador }
    else { Disconnect-VMNetworkAdapter -VMName $vmNombre }
    $sesion = Open-Sesion 180
    if (-not $sesion) { throw 'la VM restaurada no respondio por PowerShell Direct en 180 s' }
    $informe.segundos_restaurar = [Math]::Round($r.Elapsed.TotalSeconds, 1)
    $script:relojScript = [Diagnostics.Stopwatch]::StartNew()

    # La entrada queda de solo lectura para todos, como en Sandbox
    Invoke-Command -Session $sesion -ScriptBlock {
        if ([IO.Directory]::Exists('C:\OptLab')) { [IO.Directory]::Delete('C:\OptLab', $true) }
        [void][IO.Directory]::CreateDirectory('C:\OptLab\salida')
        # El reloj quedo en la hora del punto limpio: se pone en hora con el del anfitrion
        w32tm.exe /resync /force | Out-Null
    }
    Copy-Item -ToSession $sesion -LiteralPath $entrada -Destination 'C:\OptLab\entrada' -Recurse
    Invoke-Command -Session $sesion -ScriptBlock {
        # Solo lectura y ejecucion para SYSTEM, administradores y usuarios, sin herencia. Los hijos la heredan
        & icacls.exe 'C:\OptLab\entrada' /inheritance:r /grant:r '*S-1-5-18:(OI)(CI)RX' '*S-1-5-32-544:(OI)(CI)RX' '*S-1-5-32-545:(OI)(CI)RX' /Q | Out-Null
        if ($LASTEXITCODE) { throw "icacls $LASTEXITCODE" }
    }

    # Lo que no cambia entre fases: el motor y la version de Windows
    $exe = Invoke-Command -Session $sesion -ArgumentList $paquete -ScriptBlock {
        param($paquete)
        [void][IO.Directory]::CreateDirectory('C:\OptLab\local')
        $exe = "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"
        if ($paquete) {
            Expand-Archive -LiteralPath "C:\OptLab\entrada\paquetes\$paquete" -DestinationPath 'C:\OptLab\local\pwsh7'
            $exe = 'C:\OptLab\local\pwsh7\pwsh.exe'
        }
        $exe
    }
    $informe.powershell = "$(Invoke-Command -Session $sesion -ArgumentList $exe -ScriptBlock { param($e) & $e -NoProfile -Command '$PSVersionTable.PSVersion.ToString()' })"
    $informe.windows = "$(Invoke-Command -Session $sesion -ScriptBlock {
        $so = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'; "$($so.EditionID) $($so.CurrentBuild).$($so.UBR)"
    })"

    # Cada fase: un .cmd con las variables y el script. administrador: corre en una sesion de PowerShell
    # Direct de la cuenta local, elevada y con su HKU\<SID> cargado. sistema: en una tarea de LocalSystem.
    # (En esta VM las tareas de una cuenta de usuario quedan en cola para siempre, con clave o sin ella:
    # por eso no se usa vm\arranque.ps1, que las necesita.)
    # interactivo: Windows inicia sesion solo con la cuenta local y se reinicia para que lo haga. La clave
    # queda en el registro de la VM (es de prueba, y la VM vuelve al punto limpio en la proxima corrida)
    $escritorio = {
        param($usuario)
        $t = [Diagnostics.Stopwatch]::StartNew()
        while ($t.Elapsed.TotalSeconds -lt 300) {
            if (@(Get-Process explorer -IncludeUserName -ErrorAction SilentlyContinue | Where-Object { $_.UserName -like "*\$usuario" }).Count) { return $true }
            Start-Sleep -Seconds 3
        }
        $false
    }
    if ($Cuenta -eq 'interactivo') {
        $boot0 = Get-Arranque $sesion
        Invoke-Command -Session $sesion -ArgumentList $d.usuario, $d.clave, $d.equipo -ScriptBlock {
            param($u, $c, $e)
            $k = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon'
            Set-ItemProperty $k -Name AutoAdminLogon -Value '1'
            Set-ItemProperty $k -Name DefaultUserName -Value $u
            Set-ItemProperty $k -Name DefaultDomainName -Value $e
            Set-ItemProperty $k -Name DefaultPassword -Value $c
            # Sin la animacion del primer inicio de sesion
            Set-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System' -Name EnableFirstLogonAnimation -Value 0 -Type DWord
            & shutdown.exe /r /t 0 /d p:0:0
        } -ErrorAction SilentlyContinue
        Remove-PSSession $sesion -ErrorAction SilentlyContinue
        $sesion = Wait-Reinicio $boot0
        if (-not $sesion) { throw 'la VM no volvio del reinicio para iniciar sesion' }
    }
    $fase = 1; $trabajoSesion = $null; $job = $null
    # Si la tarea de la prueba esta en cola, frena el mantenimiento automatico y avisa que lo hizo. Va como texto
    # a la VM; pruebas\freno-en-cola.ps1 la prueba con estados simulados
    $frenoEnCola = {
        param([string]$estado, [string]$msched)
        if ($estado -ne 'Queued' -or -not (Test-Path -LiteralPath $msched)) { return $false }
        & $msched Stop 2>$null | Out-Null
        $true
    }
    $vigilarSalida = { (Get-ChildItem -LiteralPath 'C:\OptLab\salida' -Recurse -File -Force -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum }
    while ($true) {
        $t0 = [Diagnostics.Stopwatch]::StartNew()
        $boot = Get-Arranque $sesion
        if ($Cuenta -eq 'interactivo' -and -not (Invoke-Command -Session $sesion -ScriptBlock $escritorio -ArgumentList $d.usuario)) {
            throw "la cuenta $($d.usuario) no inicio sesion en el escritorio en 300 s (fase $fase)"
        }
        $consola = 'consola.txt'; if ($fase -gt 1) { $consola = "consola-fase$fase.txt" }
        $lineas = @('@echo off', 'chcp 65001 >nul',
            'set OPTLAB_ENTRADA=C:\OptLab\entrada', 'set OPTLAB_SALIDA=C:\OptLab\salida', 'set OPTLAB_REPO=C:\OptLab\entrada\repo', "set OPTLAB_FASE=$fase",
            'cd /d C:\OptLab\local',
            "`"$exe`" -NoProfile -NonInteractive -ExecutionPolicy Bypass -File `"C:\OptLab\entrada\repo\$relScript`" $Argumentos >`"C:\OptLab\salida\$consola`" 2>&1",
            'exit /b %errorlevel%')
        $mant = Invoke-Command -Session $sesion -ArgumentList ($lineas -join "`r`n"), $Cuenta, $d.usuario -ScriptBlock {
            param($cmd, $cuenta, $usuario)
            [IO.File]::WriteAllText('C:\OptLab\local\correr.cmd', $cmd + "`r`n", [Text.Encoding]::ASCII)
            # Si el mantenimiento automatico esta corriendo, se frena: con el, la tarea de la prueba puede quedar en cola
            # El mantenimiento lanza tareas por todo el programador: se cuentan las que corren antes y despues de frenarlo
            $corriendo = { @(Get-ScheduledTask -ErrorAction SilentlyContinue | Where-Object { $_.State -eq 'Running' -and $_.TaskName -ne 'OptLab-Prueba' }).Count }
            $msched = "$env:SystemRoot\System32\MSchedExe.exe"
            $mant = [ordered]@{ tareas_antes = (& $corriendo); codigo = $null; tareas_despues = $null }
            if (Test-Path $msched) { & $msched Stop 2>$null | Out-Null; $mant.codigo = $LASTEXITCODE }
            Start-Sleep -Seconds 3
            $mant.tareas_despues = (& $corriendo)
            if ($cuenta -ne 'administrador') {
                $a = New-ScheduledTaskAction -Execute "$env:SystemRoot\System32\cmd.exe" -Argument '/d /c C:\OptLab\local\correr.cmd'
                $p = New-ScheduledTaskPrincipal -UserId 'S-1-5-18' -LogonType ServiceAccount -RunLevel Highest
                # En la sesion del escritorio que ya esta abierta: no pide clave ni crea otra sesion
                if ($cuenta -eq 'interactivo') { $p = New-ScheduledTaskPrincipal -UserId "$env:COMPUTERNAME\$usuario" -LogonType Interactive -RunLevel Highest }
                $c = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit ([TimeSpan]::Zero)
                Unregister-ScheduledTask -TaskName 'OptLab-Prueba' -Confirm:$false -ErrorAction SilentlyContinue
                [void](Register-ScheduledTask -TaskName 'OptLab-Prueba' -Action $a -Principal $p -Settings $c)
                Start-ScheduledTask -TaskName 'OptLab-Prueba'
            }
            $mant
        }
        if ($Cuenta -eq 'administrador') {
            $trabajoSesion = Open-Sesion 60
            if (-not $trabajoSesion) { throw 'no se pudo abrir la sesion de la prueba' }
            $job = Invoke-Command -Session $trabajoSesion -AsJob -ScriptBlock { & "$env:SystemRoot\System32\cmd.exe" /d /c C:\OptLab\local\correr.cmd; "codigo=$LASTEXITCODE" }
        }
        # Espera a que termine la fase; si las sesiones se cortan, es que la VM se reinicio
        $fin = $null; $motivo = $null; $reiniciada = $false; $errores = 0
        # Consola en vivo: lo nuevo desde $pos se agrega a la copia local. Silencio: desde el ultimo cambio
        $pos = 0L; $ultimoTamano = -1L; $quieto = [Diagnostics.Stopwatch]::StartNew(); $enCola = $null
        $consolaLocal = [IO.Path]::Combine($salida, $consola)
        [void][IO.Directory]::CreateDirectory($salida); [IO.File]::WriteAllBytes($consolaLocal, [byte[]]@())
        while ($null -eq $fin) {
            if ((Restante) -le 0) { $motivo = 'tiempo'; break }
            Start-Sleep -Seconds 2
            $cortada = $false
            try {
                $e = Invoke-Command -Session $sesion -ArgumentList $vigilarSalida, $Cuenta, $consola, $pos, "$frenoEnCola" -ErrorAction Stop -ScriptBlock {
                    param($vig, $cuenta, $consola, $pos, $freno)
                    $cod = $null; $estado = $null; $frenado = $false
                    if ($cuenta -ne 'administrador') {
                        $i = Get-ScheduledTaskInfo -TaskName 'OptLab-Prueba'
                        $estado = "$((Get-ScheduledTask -TaskName 'OptLab-Prueba').State)"
                        if ($estado -ne 'Running' -and $i.LastTaskResult -notin 267009, 267011, 267045) {
                            $cod = [BitConverter]::ToInt32([BitConverter]::GetBytes([uint32]$i.LastTaskResult), 0)
                        }
                        # En cola: se vuelve a frenar el mantenimiento automatico
                        $frenado = & ([scriptblock]::Create($freno)) $estado "$env:SystemRoot\System32\MSchedExe.exe"
                    }
                    $nuevo = [byte[]]@()
                    $f = "C:\OptLab\salida\$consola"
                    if ([IO.File]::Exists($f)) {
                        $s = New-Object IO.FileStream($f, 'Open', 'Read', 'ReadWrite, Delete')
                        try { if ($s.Length -gt $pos) { $s.Position = $pos; $n = [int][Math]::Min($s.Length - $pos, 1MB); $nuevo = New-Object byte[] $n; $n = $s.Read($nuevo, 0, $n); if ($n -lt $nuevo.Length) { $nuevo = $nuevo[0..($n - 1)] } } }
                        finally { $s.Dispose() }
                    }
                    @{ codigo = $cod; estado = $estado; frenado = [bool]$frenado; nuevo = $nuevo; tamano = [long](& ([scriptblock]::Create($vig))); arranque = [Management.ManagementDateTimeConverter]::ToDmtfDateTime((Get-CimInstance Win32_OperatingSystem).LastBootUpTime) }
                }
                $errores = 0
                $nuevo = [byte[]]@($e.nuevo)
                if ($nuevo.Length) {
                    $fs = New-Object IO.FileStream($consolaLocal, 'Append', 'Write', 'Read'); try { $fs.Write($nuevo, 0, $nuevo.Length) } finally { $fs.Dispose() }
                    $pos += $nuevo.Length
                }
                if ($e.tamano -ne $ultimoTamano) { $ultimoTamano = $e.tamano; $quieto.Restart() }
                if ($e.frenado) { $informe.frenos_en_cola++ }
                if ($e.estado -eq 'Queued') { if (-not $enCola) { $enCola = [Diagnostics.Stopwatch]::StartNew() } } elseif ($enCola) { $informe.segundos_en_cola += [Math]::Round($enCola.Elapsed.TotalSeconds, 1); $enCola = $null }
                if ($e.arranque -ne $boot) { $cortada = $true }
                elseif ($Silencio -gt 0 -and $quieto.Elapsed.TotalMinutes -ge $Silencio) { $motivo = 'silencio'; break }
                elseif ($e.tamano -gt $topeSalida) { $motivo = 'tamano'; break }
                elseif ($Cuenta -ne 'administrador') { if ($null -ne $e.codigo) { $fin = [int]$e.codigo } }
                elseif ($job.State -eq 'Completed') {
                    $o = @(Receive-Job $job) | Where-Object { "$_" -match '^codigo=-?\d+$' } | Select-Object -Last 1
                    if (-not $o) { throw "la sesion de la prueba no devolvio el codigo de salida en la fase $fase" }
                    $fin = [int]("$o".Substring(7))
                }
                elseif ($job.State -in 'Failed', 'Stopped', 'Disconnected') {
                    # La sesion de la prueba se corto: si la VM se esta apagando, la proxima vuelta lo ve
                    Start-Sleep -Seconds 5
                    $null = Invoke-Command -Session $sesion -ErrorAction Stop -ScriptBlock { 1 }
                    $razon = "$($job.ChildJobs[0].JobStateInfo.Reason)"
                    throw "la sesion de la prueba fallo en la fase ${fase}: $razon"
                }
            }
            catch [Management.Automation.Remoting.PSRemotingTransportException] { $cortada = $true }
            catch {
                # Mientras Windows se apaga, WMI y el programador fallan un rato antes de que se corte la sesion:
                # los errores sueltos se toleran; si la sesion sigue abierta y fallan cinco seguidos, es de verdad
                if ("$_" -like 'la sesion de la prueba*') { throw }
                if ((Get-PSSession -Id $sesion.Id -ErrorAction SilentlyContinue).State -ne 'Opened') { $cortada = $true }
                elseif (++$errores -ge 5) { throw }
            }
            if ($cortada) {
                # La VM se reinicio sola (lo hizo el script, o Windows): se espera a que vuelva
                Remove-PSSession $sesion -ErrorAction SilentlyContinue
                if ($trabajoSesion) { Remove-PSSession $trabajoSesion -ErrorAction SilentlyContinue; $trabajoSesion = $null }
                $sesion = Wait-Reinicio $boot
                if (-not $sesion) { $motivo = 'tiempo'; break }
                $reiniciada = $true; break
            }
        }
        if ($trabajoSesion) { Remove-PSSession $trabajoSesion -ErrorAction SilentlyContinue; $trabajoSesion = $null }
        $registro = [ordered]@{ fase = $fase; codigo = $fin; reinicio = $null; segundos = 0; mantenimiento = [ordered]@{ tareas_antes = $mant.tareas_antes; codigo = $mant.codigo; tareas_despues = $mant.tareas_despues } }
        if ($motivo) {
            $registro.segundos = [Math]::Round($t0.Elapsed.TotalSeconds, 1); $informe.fases += $registro
            $informe.estado = 'cortado'; $codigo = 2; $borrarSalida = $motivo -eq 'tamano'
            $informe.mensaje = switch ($motivo) {
                'tiempo' { "Se agoto el tiempo limite de $TiempoLimite s en la fase $fase" }
                'silencio' { "La fase $fase paso $Silencio min sin salida nueva (consola ni archivos): se corto" }
                default { "La salida paso los $($topeSalida / 1MB) MB" }
            }
            Write-Warning $informe.mensaje
            break
        }
        if ($reiniciada) {
            $registro.reinicio = 'la VM'; $registro.segundos = [Math]::Round($t0.Elapsed.TotalSeconds, 1); $informe.fases += $registro
            if ($informe.reinicios -ge $Reinicios) { throw "la VM se reinicio en la fase $fase y no se admitian mas reinicios (-Reinicios $Reinicios)" }
            $informe.reinicios++; $fase++; continue
        }
        $informe.codigo_script = $fin
        if ($fin -eq 3010 -and $informe.reinicios -lt $Reinicios) {
            # El script pidio reiniciar: reinicio ordenado, para que Windows termine lo pendiente
            $registro.reinicio = 'pedido'
            Invoke-Command -Session $sesion -ScriptBlock { & shutdown.exe /r /t 0 /d p:0:0 } -ErrorAction SilentlyContinue
            Remove-PSSession $sesion -ErrorAction SilentlyContinue
            $sesion = Wait-Reinicio $boot
            $registro.segundos = [Math]::Round($t0.Elapsed.TotalSeconds, 1); $informe.fases += $registro
            if (-not $sesion) { $informe.estado = 'cortado'; $codigo = 2; $informe.mensaje = "La VM no volvio del reinicio de la fase $fase a tiempo"; break }
            $informe.reinicios++; $fase++; continue
        }
        $registro.segundos = [Math]::Round($t0.Elapsed.TotalSeconds, 1); $informe.fases += $registro
        if ($fin -eq 0) { $informe.estado = 'ok'; $codigo = 0 } else { $informe.estado = 'script_fallo'; $codigo = 1 }
        break
    }
    $informe.segundos_script = [Math]::Round($script:relojScript.Elapsed.TotalSeconds, 1)

    # Los resultados, salvo que hayan crecido de mas
    if ($sesion -and -not $borrarSalida) {
        # Si se corto, primero se para la prueba: si no, su consola queda abierta y no se puede copiar
        if ($codigo -eq 2) { Invoke-Command -Session $sesion -ErrorAction SilentlyContinue -ScriptBlock { Stop-ScheduledTask -TaskName 'OptLab-Prueba' -ErrorAction SilentlyContinue; Get-Process cmd, powershell, pwsh -ErrorAction SilentlyContinue | Where-Object { $_.Path -and $_.Id -ne $PID } | Stop-Process -Force -ErrorAction SilentlyContinue } }
        # Se trae a una carpeta aparte y se pasa encima solo si llego entera: una copia fallida no borra la consola en vivo
        $traida = $salida + '.vm'
        try {
            $m = Invoke-Command -Session $sesion -ArgumentList $vigilarSalida -ScriptBlock { param($vig) [long](& ([scriptblock]::Create($vig))) }
            if ($m -le $topeSalida) {
                [void][IO.Directory]::CreateDirectory($traida)
                Copy-Item -FromSession $sesion -Path 'C:\OptLab\salida\*' -Destination $traida -Recurse -Force
                Get-ChildItem -LiteralPath $traida -Force | Copy-Item -Destination $salida -Recurse -Force
            }
        }
        catch { if ($codigo -eq 0) { throw "no se pudieron traer los resultados: $($_.Exception.Message)" } }
        finally { if ([IO.Directory]::Exists($traida)) { [IO.Directory]::Delete($traida, $true) } }
    }
    $res = [IO.Path]::Combine($salida, 'resultado.json')
    if ([IO.File]::Exists($res)) { $informe.resultado_sha256 = (Get-FileHash -LiteralPath $res -Algorithm SHA256).Hash.ToLowerInvariant() }
}
catch { $informe.mensaje = "$($_.Exception.Message)"; $codigo = 4; $informe.estado = 'error_laboratorio' }
finally {
    if ($trabajoSesion) { Remove-PSSession $trabajoSesion -ErrorAction SilentlyContinue }
    if ($sesion) { Remove-PSSession $sesion -ErrorAction SilentlyContinue }
    if ($tomado -and $vmNombre) {
        $apagada = $false
        try {
            $v = Get-VM -Name $vmNombre
            if ($v.State -ne 'Off') { Stop-VM -VM $v -TurnOff -Force }
            Disconnect-VMNetworkAdapter -VMName $vmNombre
            $apagada = (Get-VM -Name $vmNombre).State -eq 'Off'
        }
        catch { }
        $informe.vm_apagada = $apagada
        if (-not $apagada) { $informe.estado = 'vm_prendida'; $codigo = 5; $informe.mensaje = "No se pudo apagar la VM $vmNombre. $($informe.mensaje)" }
    }
    if ($arranqueTomado) { $arranque.ReleaseMutex() }
    if ($tomado) { $mutex.ReleaseMutex() }
    if ([IO.Directory]::Exists($entrada)) { try { [IO.Directory]::Delete($entrada, $true) } catch { } }
    if ($borrarSalida) { try { [IO.Directory]::Delete($salida, $true) } catch { } }
    $informe.segundos = [Math]::Round($reloj.Elapsed.TotalSeconds, 1)
    $json = $informe | ConvertTo-Json -Depth 4
    if ([IO.Directory]::Exists($carpeta)) { [IO.File]::WriteAllText([IO.Path]::Combine($carpeta, 'laboratorio.json'), $json, $utf8) }
    $json
    exit $codigo
}
