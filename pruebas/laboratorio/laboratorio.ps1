<#
.SYNOPSIS
Corre un script en una VM descartable de Windows Sandbox y trae su resultado.

.DESCRIPTION
Crea la VM, copia lo necesario, corre el script, trae los resultados y destruye la VM. En la PC solo
escribe en pruebas\laboratorio\resultados\. Ver pruebas\laboratorio\README.md.

Codigos de salida: 0 bien · 1 el script termino con error · 2 se agoto el tiempo (o la salida crecio de
mas) · 3 ya hay un Windows Sandbox abierto · 4 error del laboratorio · 5 la VM no se pudo cerrar

.EXAMPLE
powershell -NoProfile -ExecutionPolicy Bypass -File pruebas\laboratorio\laboratorio.ps1 -Script pruebas\laboratorio\pruebas\humo.ps1
#>
[CmdletBinding(DefaultParameterSetName = 'Correr')]
param(
    # .ps1 a correr, dentro del repo
    [Parameter(Mandatory, Position = 0, ParameterSetName = 'Correr')][string]$Script,
    # Otras rutas del repo que el script necesita. Se copian con su misma ruta relativa
    [Parameter(ParameterSetName = 'Correr')][string[]]$Incluir = @(),
    # Argumentos para el script, tal cual. Sin % ni caracteres de cmd (& | < > ^)
    [Parameter(ParameterSetName = 'Correr')][string]$Argumentos = '',
    # Segundos para todo: arranque, script y resultados
    [Parameter(ParameterSetName = 'Correr')][ValidateRange(30, 7200)][int]$TiempoLimite = 600,
    # administrador: cuenta local elevada, con su HKU\<SID> cargado. sistema: LocalSystem
    [Parameter(ParameterSetName = 'Correr')][ValidateSet('administrador', 'sistema')][string]$Cuenta = 'administrador',
    # Con red solo si la prueba lo necesita
    [Parameter(ParameterSetName = 'Correr')][switch]$ConRed,
    # Corre el script con el PowerShell 7 portable de pruebas\laboratorio\paquetes
    [Parameter(ParameterSetName = 'Correr')][switch]$PowerShell7,
    [Parameter(ParameterSetName = 'Correr')][ValidateRange(2048, 8192)][int]$MemoriaMB = 3072,
    # Cierra las VM de este laboratorio que hayan quedado abiertas (solo esas) y sale
    [Parameter(Mandatory, ParameterSetName = 'Limpiar')][switch]$Limpiar
)
$ErrorActionPreference = 'Stop'
$reloj = [Diagnostics.Stopwatch]::StartNew()
$lab = $PSScriptRoot
$repo = [IO.Path]::GetFullPath([IO.Path]::Combine($lab, '..', '..'))
$resultados = [IO.Path]::Combine($lab, 'resultados')
$topeSalida = 512MB
$utf8 = New-Object Text.UTF8Encoding($false)
[void][IO.Directory]::CreateDirectory($resultados)

# Corre wsb.exe con un tope de tiempo. Devuelve codigo (nulo si no termino) y salida.
function Invoke-Wsb([string[]]$a, [int]$ms, [scriptblock]$vigilar) {
    $p = New-Object Diagnostics.Process
    $p.StartInfo.FileName = [IO.Path]::Combine($env:LOCALAPPDATA, 'Microsoft\WindowsApps\wsb.exe')
    $p.StartInfo.Arguments = ($a | ForEach-Object { if ($_ -match '[\s"]') { '"' + ($_ -replace '"', '\"') + '"' } else { $_ } }) -join ' '
    $p.StartInfo.UseShellExecute = $false; $p.StartInfo.CreateNoWindow = $true
    $p.StartInfo.RedirectStandardOutput = $true; $p.StartInfo.RedirectStandardError = $true
    [void]$p.Start()
    $o = $p.StandardOutput.ReadToEndAsync(); $e = $p.StandardError.ReadToEndAsync()
    $r = [Diagnostics.Stopwatch]::StartNew(); $motivo = $null
    while (-not $p.WaitForExit(250)) {
        if ($r.ElapsedMilliseconds -ge $ms) { $motivo = 'tiempo' } elseif ($vigilar) { $motivo = & $vigilar }
        if ($motivo) { try { $p.Kill() } catch { }; break }
    }
    if ($motivo) { return @{ codigo = $null; motivo = $motivo; texto = '' } }
    @{ codigo = $p.ExitCode; motivo = $null; texto = ($o.Result + $e.Result).Trim() }
}
function Get-VmAbiertas {
    # El servicio de Sandbox se apaga solo un rato despues de cerrar una VM, y un pedido justo en ese
    # momento puede quedar colgado: se reintenta.
    for ($i = 0; $i -lt 4; $i++) {
        $r = Invoke-Wsb @('list', '--raw') 15000
        if ($r.codigo -eq 0) { break }
        Start-Sleep -Seconds 1
    }
    if ($r.codigo -ne 0) { throw "wsb list fallo: $($r.motivo) $($r.texto)" }
    @(($r.texto | ConvertFrom-Json).WindowsSandboxEnvironments | Where-Object { $_ } | ForEach-Object { "$($_.Id)" })
}
# Cierra una VM nuestra y confirma que ya no esta
function Stop-Vm([string]$id) {
    for ($i = 0; $i -lt 5; $i++) {
        if ((Get-VmAbiertas) -notcontains $id) { return $true }
        [void](Invoke-Wsb @('stop', '--raw', '--id', $id) 60000)
        Start-Sleep -Milliseconds 500
    }
    (Get-VmAbiertas) -notcontains $id
}

if ($Limpiar) {
    $nuestras = @(Get-ChildItem -LiteralPath $resultados -Directory | ForEach-Object { [IO.Path]::Combine($_.FullName, 'vm.id') } |
            Where-Object { [IO.File]::Exists($_) } | ForEach-Object { [IO.File]::ReadAllText($_) })
    $abiertas = @(Get-VmAbiertas); $quedan = 0
    foreach ($id in $abiertas) {
        if ($nuestras -notcontains $id) { "ajena, no se toca: $id"; continue }
        if (Stop-Vm $id) { "cerrada: $id" } else { $quedan++; "NO se pudo cerrar: $id" }
    }
    "VM abiertas: $($abiertas.Count) al empezar, $(@(Get-VmAbiertas).Count) al terminar"
    if ($quedan) { exit 5 } else { exit 0 }
}

$id = [guid]::NewGuid().ToString()
$nombre = '{0}-{1}-{2}' -f [DateTime]::Now.ToString('yyyyMMdd-HHmmss'), [IO.Path]::GetFileNameWithoutExtension($Script), $id.Substring(0, 4)
$carpeta = [IO.Path]::Combine($resultados, $nombre)
$entrada = [IO.Path]::Combine($carpeta, 'entrada'); $salida = [IO.Path]::Combine($carpeta, 'salida')
$informe = [ordered]@{
    estado = 'error_laboratorio'; codigo_script = $null; mensaje = $null; script = $Script; cuenta = $Cuenta; red = [bool]$ConRed
    powershell = $null; windows = $null; vm_id = $id; vm_cerrada = $null; segundos = 0; segundos_arranque = $null
    carpeta = $carpeta; resultado_sha256 = $null
}
$codigo = 4; $creada = $false; $borrarSalida = $false; $mutex = $null; $tomado = $false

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
try {
    if ($Argumentos -match '[&|<>^%\r\n]') { throw 'Argumentos tiene caracteres que cmd interpreta' }
    $mutex = New-Object Threading.Mutex($false, 'Local\OptLab-Laboratorio')
    try { $tomado = $mutex.WaitOne(0) } catch [Threading.AbandonedMutexException] { $tomado = $true }
    $abiertas = @(Get-VmAbiertas)
    if (-not $tomado -or $abiertas.Count) {
        # Sandbox admite una sola instancia. La que esta abierta puede ser del usuario: no se toca.
        $informe.estado = 'ocupado'; $codigo = 3
        $informe.mensaje = 'Ya hay un Windows Sandbox abierto. Cerralo si es tuyo, o usa -Limpiar si quedo de una corrida del laboratorio.'
        return
    }

    # Todo se copia ANTES de arrancar: lo que se agrega a una carpeta ya montada puede no verse adentro
    [void][IO.Directory]::CreateDirectory($salida); [void][IO.Directory]::CreateDirectory($entrada)
    $relScript = Copy-DelRepo $Script
    if ($relScript -notmatch '^[\w .\-\\]+\.ps1$') { throw "el script tiene que ser un .ps1 de nombre simple: $relScript" }
    [void](Copy-DelRepo 'pruebas\laboratorio\vm')
    # Con powershell -File, 'a,b' llega como un solo texto
    foreach ($i in @($Incluir -split ',' | Where-Object { $_.Trim() } | ForEach-Object { $_.Trim() })) { [void](Copy-DelRepo $i) }
    $paquete = $null
    if ($PowerShell7) {
        $z = @(Get-ChildItem -LiteralPath ([IO.Path]::Combine($lab, 'paquetes')) -Filter 'PowerShell-7*-win-x64.zip')
        if ($z.Count -ne 1) { throw 'falta el paquete portable de PowerShell 7 (ver paquetes\LEEME.md)' }
        $paquete = $z[0].Name
        $hash = (Get-FileHash -LiteralPath $z[0].FullName -Algorithm SHA256).Hash.ToLowerInvariant()
        $lista = [IO.Path]::Combine($lab, 'paquetes.json')
        $esperado = ([IO.File]::ReadAllText($lista) | ConvertFrom-Json).sha256.$paquete
        if (-not $esperado -or $esperado -cne $hash) { throw "$paquete no tiene el SHA-256 anotado en paquetes.json (tiene $hash)" }
        [void][IO.Directory]::CreateDirectory([IO.Path]::Combine($entrada, 'paquetes'))
        [IO.File]::Copy($z[0].FullName, [IO.Path]::Combine($entrada, 'paquetes', $paquete))
    }
    $trabajo = [ordered]@{ script = $relScript; argumentos = $Argumentos; cuenta = $Cuenta; paquete_pwsh7 = $paquete }
    [IO.File]::WriteAllText([IO.Path]::Combine($entrada, 'trabajo.json'), ($trabajo | ConvertTo-Json), $utf8)

    # La sesion que exige el control: vale solo para esta corrida y nunca en esta PC
    . ([IO.Path]::Combine($lab, 'vm', 'senales.ps1'))
    $k = [Microsoft.Win32.RegistryKey]::OpenBaseKey('LocalMachine', 'Registry64').OpenSubKey('SOFTWARE\Microsoft\Cryptography')
    $huella = Get-HuellaEquipo $k.GetValue('MachineGuid')
    if (-not $huella) { throw 'no se pudo leer la identidad de esta PC' }
    $sesion = @('laboratorio-optimizer-rebuild 1', $id, [DateTime]::UtcNow.AddHours(-1).Ticks, [DateTime]::UtcNow.AddSeconds($TiempoLimite + 3600).Ticks, $huella)
    [IO.File]::WriteAllLines([IO.Path]::Combine($entrada, 'sesion.txt'), [string[]]$sesion, $utf8)

    function ConvertTo-Xml([string]$s) { [Security.SecurityElement]::Escape($s) }
    $red = 'Disable'; if ($ConRed) { $red = 'Enable' }
    $config = '<Configuration><VGpu>Disable</VGpu><Networking>' + $red + '</Networking>' +
        '<AudioInput>Disable</AudioInput><VideoInput>Disable</VideoInput><ProtectedClient>Enable</ProtectedClient>' +
        '<PrinterRedirection>Disable</PrinterRedirection><ClipboardRedirection>Disable</ClipboardRedirection>' +
        "<MemoryInMB>$MemoriaMB</MemoryInMB><MappedFolders>" +
        "<MappedFolder><HostFolder>$(ConvertTo-Xml $entrada)</HostFolder><SandboxFolder>C:\OptLab\entrada</SandboxFolder><ReadOnly>true</ReadOnly></MappedFolder>" +
        "<MappedFolder><HostFolder>$(ConvertTo-Xml $salida)</HostFolder><SandboxFolder>C:\OptLab\salida</SandboxFolder><ReadOnly>false</ReadOnly></MappedFolder>" +
        '</MappedFolders></Configuration>'

    # El id lo elegimos nosotros y queda anotado antes de crearla: asi siempre se puede cerrar la propia
    [IO.File]::WriteAllText([IO.Path]::Combine($carpeta, 'vm.id'), $id, $utf8)
    $creada = $true
    $r = Invoke-Wsb @('start', '--raw', '--id', $id, '--config', $config) 120000
    if ($r.codigo -ne 0) { throw "no arranco la VM: $($r.motivo) $($r.texto)" }
    if ((Get-VmAbiertas) -notcontains $id) { throw 'la VM arranco con otro id' }
    $informe.segundos_arranque = [Math]::Round($reloj.Elapsed.TotalSeconds, 1)

    $vigilar = {
        $m = (Get-ChildItem -LiteralPath $salida -Recurse -File -Force -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum
        if ($m -gt $topeSalida) { 'tamano' }
    }
    $restan = [int]($TiempoLimite * 1000 - $reloj.ElapsedMilliseconds)
    $ps = 'C:\Windows\System32\cmd.exe /d /c C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass' +
        ' -File C:\OptLab\entrada\repo\pruebas\laboratorio\vm\arranque.ps1 > C:\OptLab\salida\arranque.txt 2>&1'
    $r = Invoke-Wsb @('exec', '--raw', '--id', $id, '--run-as', 'System', '--command', $ps) ([Math]::Max($restan, 1000)) $vigilar
    if ($r.motivo) {
        $informe.estado = 'cortado'; $codigo = 2
        $borrarSalida = $r.motivo -eq 'tamano'
        $informe.mensaje = if ($r.motivo -eq 'tiempo') { "Se agoto el tiempo limite de $TiempoLimite s" } else { "La salida paso los $($topeSalida / 1MB) MB" }
        return
    }
    # Lo que vuelve de la VM son datos: se lee con tope de tamano y nunca se ejecuta
    $a = [IO.FileInfo][IO.Path]::Combine($salida, 'arranque.json')
    if (-not $a.Exists -or $a.Length -gt 64KB) { throw "la VM no dejo arranque.json. wsb: $($r.texto)" }
    $f = [IO.File]::ReadAllText($a.FullName) | ConvertFrom-Json
    $informe.powershell = $f.powershell; $informe.windows = $f.windows; $informe.codigo_script = $f.codigo_salida
    if ($f.error) { throw "dentro de la VM: $($f.error)" }
    if ($f.codigo_salida -eq 0) { $informe.estado = 'ok'; $codigo = 0 } else { $informe.estado = 'script_fallo'; $codigo = 1 }
    $res = [IO.Path]::Combine($salida, 'resultado.json')
    if ([IO.File]::Exists($res)) { $informe.resultado_sha256 = (Get-FileHash -LiteralPath $res -Algorithm SHA256).Hash.ToLowerInvariant() }
}
catch { $informe.mensaje = "$($_.Exception.Message)" }
finally {
    if ($creada) {
        $cerrada = $false
        try { $cerrada = Stop-Vm $id } catch { }
        $informe.vm_cerrada = $cerrada
        if (-not $cerrada) { $informe.estado = 'vm_abierta'; $codigo = 5; $informe.mensaje = "No se pudo cerrar la VM $id. $($informe.mensaje)" }
    }
    if ($tomado) { $mutex.ReleaseMutex() }
    if ([IO.Directory]::Exists($entrada)) { try { [IO.Directory]::Delete($entrada, $true) } catch { } }
    if ($borrarSalida) { try { [IO.Directory]::Delete($salida, $true) } catch { } }
    $informe.segundos = [Math]::Round($reloj.Elapsed.TotalSeconds, 1)
    $json = $informe | ConvertTo-Json
    if ([IO.Directory]::Exists($carpeta)) { [IO.File]::WriteAllText([IO.Path]::Combine($carpeta, 'laboratorio.json'), $json, $utf8) }
    $json
    exit $codigo
}
