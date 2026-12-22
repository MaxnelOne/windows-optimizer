# Mediciones V-6 a V-11 del ADR 0021 (T-017). ESCRIBE EN WINDOWS: solo corre en una máquina virtual descartable y con -EnLaVM.
# Necesita Windows 11 completo (Pro para V-11), con las aplicaciones de la imagen y DISM: Windows Sandbox no sirve (sin
# aplicaciones aprovisionadas, DISM falla con 0x800f0831 y no hay hibernación). Sin red, salvo la segunda pasada de V-9.
#   powershell -NoProfile -ExecutionPolicy Bypass -File mediciones-0.3.ps1 -EnLaVM -Datos C:\prueba\repo -Salida C:\prueba\mediciones.json
# -Datos: una carpeta con catalogo\ y fuentes\decisiones\ del repo. V-11 deja la directiva puesta unos minutos y la saca al final.
# -Omitir: las que no se miden, separadas por comas (V-10 en Hyper-V, que no tiene hibernación). El JSON se reescribe después de
# cada medida, y el avance queda en registro.txt al lado, por si se corta.
param([Parameter(Mandatory)][string]$Datos, [Parameter(Mandatory)][string]$Salida, [switch]$EnLaVM, [ValidateSet('todo', 'V-6', 'V-7', 'V-8', 'V-8R', 'V-9', 'V-10', 'V-11')][string]$Parte = 'todo', [string]$Omitir = '')
$ErrorActionPreference = 'Stop'
$cs = Get-CimInstance Win32_ComputerSystem
if (-not $EnLaVM -or "$($cs.Manufacturer) $($cs.Model)" -notmatch 'Virtual|VMware|QEMU|VirtualBox|Xen') { [Console]::Error.WriteLine("Solo en una máquina virtual, con -EnLaVM. Esta es: $($cs.Manufacturer) $($cs.Model)"); exit 2 }
$Datos = (Resolve-Path $Datos).Path; $Salida = [IO.Path]::GetFullPath($Salida); [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($Salida))
$r = [ordered]@{ equipo = ''; red = [bool](Get-NetAdapter -ErrorAction SilentlyContinue | Where-Object { $_.Status -ceq 'Up' }) }
$cv = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'; $r.equipo = "$($cv.EditionID) $($cv.CurrentBuild).$($cv.UBR) $($cv.DisplayVersion)"
$sid = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
$registro = Join-Path ([IO.Path]::GetDirectoryName($Salida)) 'registro.txt'; if ($env:OPTLAB_FASE -ne '2') { [IO.File]::WriteAllText($registro, '') }
function Write-Avance([string]$Texto) { [IO.File]::AppendAllText($registro, "$Texto`n"); $Texto }
$omitidas = @($Omitir -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ })
function Invoke-Medida([string]$Nombre, [scriptblock]$Hacer) {
    if ($Parte -cne 'todo' -and $Parte -cne $Nombre) { return }
    if ($omitidas -ccontains $Nombre) { $r[$Nombre] = 'omitida'; return }
    Write-Avance "== $Nombre"; $w = [Diagnostics.Stopwatch]::StartNew()
    try { $r[$Nombre] = & $Hacer } catch { $r[$Nombre] = "FALLA: $($_.Exception.Message) | $($_.ScriptStackTrace)" }
    Write-Avance "   $([int]$w.Elapsed.TotalSeconds) s"; Write-Avance ($r[$Nombre] | ConvertTo-Json -Depth 4)
    [IO.File]::WriteAllText($Salida, (ConvertTo-Json -InputObject $r -Depth 5))
}
$decisiones = Get-Content "$Datos\fuentes\decisiones\aplicaciones.json" -Raw -Encoding UTF8 | ConvertFrom-Json
$clase = @{}; foreach ($g in $decisiones.reinstalar) { foreach ($n in $g.nombres) { $clase[$n] = $g.valor } }
function Get-Mia([string]$N) { @(Get-AppxPackage -User $sid | Where-Object { $_.Name -ceq $N })[0] }
function Get-Imagen([string]$N) { @(Get-AppxProvisionedPackage -Online | Where-Object { $_.DisplayName -ceq $N })[0] }
# Como lo hace el motor (M-02 de T-017-parte-2): InstallLocation puede ser la carpeta o el manifiesto, y traer variables sin expandir
function Get-Manifiesto($P) { $m = [Environment]::ExpandEnvironmentVariables([string]$P.InstallLocation); if ($m -notmatch '\.xml$') { $m = Join-Path $m 'AppxManifest.xml' }; $m }
function Register-Imagen([string]$N) { $p = Get-Imagen $N; if (-not $p) { throw 'no está aprovisionada' }; Add-AppxPackage -Register -DisableDevelopmentMode -Path (Get-Manifiesto $p) }

# V-6: cada aplicación que el catálogo ofrece como reversible, quitada de la cuenta y vuelta a registrar sin red
Invoke-Medida 'V-6' {
    $atomos = (Get-Content "$Datos\catalogo\atomos\appx.json" -Raw -Encoding UTF8 | ConvertFrom-Json).atomos
    foreach ($a in @($atomos | Where-Object { $_.accion -ceq 'desinstalar' -and $_.reversion.reversibilidad -ceq 'reversible' })) {
        $n = $a.objetivo.nombre; $p = Get-Imagen $n
        # M-02: cómo viene InstallLocation y si el manifiesto armado como el motor existe
        $x = [ordered]@{ app = $n; clase = $clase[$n]; mia = [bool](Get-Mia $n); imagen = [bool]$p; install_location = $(if ($p) { [string]$p.InstallLocation }); manifiesto_existe = $(if ($p) { Test-Path -LiteralPath (Get-Manifiesto $p) }); vuelve = $null; error = '' }
        # Una cuenta que nunca entró al escritorio no la tiene: primero se registra desde la imagen
        if (-not $x.mia -and $x.imagen) { try { Register-Imagen $n; $x.registrada_antes = [bool](Get-Mia $n); $x.mia = $x.registrada_antes } catch { $x.error = "registrar antes: $($_.Exception.Message)" } }
        if ($x.mia -and $x.imagen) {
            try { Get-Mia $n | Remove-AppxPackage -User $sid; $x.quitada = -not (Get-Mia $n); Register-Imagen $n; $m = Get-Mia $n; $x.vuelve = [bool]$m; if ($m) { $x.estado = [string]$m.Status } }
            catch { $x.error = $_.Exception.Message }
        }
        [pscustomobject]$x
    }
}
# V-7: sin aprovisionamiento, ¿vuelve sin red? (que la Tienda la ofrezca se mira a mano, con red). Una de cada clase
Invoke-Medida 'V-7' {
    foreach ($c in 'windows', 'imagen') {
        $n = @($clase.Keys | Where-Object { $clase[$_] -ceq $c -and (Get-Imagen $_) -and (Get-Mia $_) } | Sort-Object)[0]; if (-not $n) { "$($c): ninguna en la imagen"; continue }
        $x = [ordered]@{ clase = $c; app = $n }
        try { Get-Mia $n | Remove-AppxPackage -User $sid; Get-Imagen $n | ForEach-Object { [void](Remove-AppxProvisionedPackage -Online -PackageName $_.PackageName) }; $x.aprovisionada = [bool](Get-Imagen $n)
            try { Register-Imagen $n; $x.vuelve = [bool](Get-Mia $n) } catch { $x.vuelve = $false; $x.error = $_.Exception.Message } }
        catch { $x.error = $_.Exception.Message }
        [pscustomobject]$x
    }
}
# V-8: las características del catálogo, apagadas y encendidas sin red, sin reiniciar en el medio
Invoke-Medida 'V-8' {
    $atomos = (Get-Content "$Datos\catalogo\atomos\caracteristica_opcional.json" -Raw -Encoding UTF8 | ConvertFrom-Json).atomos
    foreach ($n in @($atomos | ForEach-Object { $_.objetivo.nombre } | Sort-Object -Unique)) {
        $f = Get-WindowsOptionalFeature -Online -FeatureName $n -ErrorAction SilentlyContinue; $x = [ordered]@{ caracteristica = $n; antes = $(if ($f) { [string]$f.State } else { 'no existe' }) }
        if ($f) {
            try { $o = Disable-WindowsOptionalFeature -Online -FeatureName $n -NoRestart; $x.apagada = [string](Get-WindowsOptionalFeature -Online -FeatureName $n).State; $x.pide_reinicio = [bool]$o.RestartNeeded
                $o = Enable-WindowsOptionalFeature -Online -FeatureName $n -NoRestart -LimitAccess; $x.encendida = [string](Get-WindowsOptionalFeature -Online -FeatureName $n).State }
            catch { $x.error = $_.Exception.Message }
            # Vuelve a como estaba
            if ($x.antes -match '^Disabled') { try { [void](Disable-WindowsOptionalFeature -Online -FeatureName $n -NoRestart) } catch { } }
        }
        [pscustomobject]$x
    }
}
# V-8R (solo con -Parte V-8R y -Reinicios 1 en el laboratorio): las que el catálogo deshabilita, apagadas, un reinicio, y
# encendidas sin red. Dice si volver a encenderlas necesita el reinicio en el medio (Enable da 0x80070032 con el pendiente)
if ($Parte -ceq 'V-8R') {
    $estado = Join-Path ([IO.Path]::GetDirectoryName($Salida)) 'v8r-fase1.json'
    if ($env:OPTLAB_FASE -ne '2') {
        $atomos = (Get-Content "$Datos\catalogo\atomos\caracteristica_opcional.json" -Raw -Encoding UTF8 | ConvertFrom-Json).atomos
        $f1 = @(foreach ($n in @($atomos | Where-Object { $_.accion -ceq 'deshabilitar' } | ForEach-Object { $_.objetivo.nombre } | Sort-Object -Unique)) {
            $f = Get-WindowsOptionalFeature -Online -FeatureName $n -ErrorAction SilentlyContinue
            if (-not $f -or [string]$f.State -cne 'Enabled') { continue }
            $x = [ordered]@{ caracteristica = $n }
            try { $o = Disable-WindowsOptionalFeature -Online -FeatureName $n -NoRestart; $x.pide_reinicio = [bool]$o.RestartNeeded; $x.tras_apagar = [string](Get-WindowsOptionalFeature -Online -FeatureName $n).State } catch { $x.error_apagar = $_.Exception.Message }
            try { [void](Enable-WindowsOptionalFeature -Online -FeatureName $n -NoRestart -LimitAccess); $x.encender_sin_reiniciar = 'bien' } catch { $x.encender_sin_reiniciar = "0x$('{0:X8}' -f $_.Exception.HResult) $($_.Exception.Message)" }
            # Para la segunda fase queda apagada otra vez si se llegó a encender
            if ($x.encender_sin_reiniciar -ceq 'bien') { try { [void](Disable-WindowsOptionalFeature -Online -FeatureName $n -NoRestart) } catch { } }
            [void](Write-Avance ($x | ConvertTo-Json -Compress)); [pscustomobject]$x
        })
        [IO.File]::WriteAllText($estado, (ConvertTo-Json -InputObject @($f1) -Depth 3)); exit 3010
    }
    # En 5.1 ConvertFrom-Json da la lista como un solo objeto: ForEach-Object la desarma
    $f1 = @(Get-Content $estado -Raw -Encoding UTF8 | ConvertFrom-Json | ForEach-Object { $_ })
    $r['V-8R'] = @(foreach ($x in $f1) {
        $n = $x.caracteristica; $y = [ordered]@{ caracteristica = $n; fase1 = $x; tras_reiniciar = [string](Get-WindowsOptionalFeature -Online -FeatureName $n).State }
        try { $o = Enable-WindowsOptionalFeature -Online -FeatureName $n -NoRestart -LimitAccess; $y.encender = 'bien'; $y.pide_reinicio = [bool]$o.RestartNeeded; $y.despues = [string](Get-WindowsOptionalFeature -Online -FeatureName $n).State }
        catch { $y.encender = "0x$('{0:X8}' -f $_.Exception.HResult) $($_.Exception.Message)" }
        [void](Write-Avance ($y | ConvertTo-Json -Compress -Depth 3)); [pscustomobject]$y
    })
    [IO.File]::WriteAllText($Salida, (ConvertTo-Json -InputObject $r -Depth 5)); exit 0
}
# V-9: quitar App.StepsRecorder y volver a agregarla. Sin red tiene que fallar; con -ConRed, ver si vuelve
Invoke-Medida 'V-9' {
    $n = @(Get-WindowsCapability -Online | Where-Object { $_.Name -like 'App.StepsRecorder~*' })[0]; if (-not $n) { return 'no existe' }
    $x = [ordered]@{ capacidad = $n.Name; antes = [string]$n.State }
    try { [void](Remove-WindowsCapability -Online -Name $n.Name); $x.quitada = [string](Get-WindowsCapability -Online -Name $n.Name).State } catch { $x.error_quitar = $_.Exception.Message }
    try { [void](Add-WindowsCapability -Online -Name $n.Name -LimitAccess); $x.agregada_sin_bajar = [string](Get-WindowsCapability -Online -Name $n.Name).State } catch { $x.error_agregar_sin_bajar = $_.Exception.Message }
    if ($r.red) { try { [void](Add-WindowsCapability -Online -Name $n.Name); $x.agregada_con_red = [string](Get-WindowsCapability -Online -Name $n.Name).State } catch { $x.error_agregar_con_red = $_.Exception.Message } }
    [pscustomobject]$x
}
# V-10: la hibernación. El reinicio en el medio se hace a mano: el laboratorio no reinicia
Invoke-Medida 'V-10' {
    $leer = { (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Power' -ErrorAction SilentlyContinue).HibernateEnabled }
    $x = [ordered]@{ antes = & $leer; disponible = @(& "$env:SystemRoot\System32\powercfg.exe" /a) -join ' ' }
    & "$env:SystemRoot\System32\powercfg.exe" /hibernate off; $x.off_codigo = $LASTEXITCODE; $x.despues_off = & $leer
    & "$env:SystemRoot\System32\powercfg.exe" /hibernate on; $x.on_codigo = $LASTEXITCODE; $x.despues_on = & $leer
    $x.hiberfil = Test-Path "$env:SystemDrive\hiberfil.sys" -ErrorAction SilentlyContinue
    if ($x.antes -eq 0) { & "$env:SystemRoot\System32\powercfg.exe" /hibernate off }
    [pscustomobject]$x
}
# V-11: RemoveMicrosoftCopilotApp con la aplicación instalada. Windows la quita en su próxima pasada: se mira hasta 10 minutos
Invoke-Medida 'V-11' {
    $x = [ordered]@{ edicion = $cv.EditionID; copilot_antes = [bool](Get-Mia 'Microsoft.Copilot') }
    $k = 'HKLM:\Software\Policies\Microsoft\Windows\WindowsAI'; [void](New-Item $k -Force); New-ItemProperty $k -Name RemoveMicrosoftCopilotApp -Value 1 -PropertyType DWord -Force | Out-Null
    & "$env:SystemRoot\System32\gpupdate.exe" /target:computer /force | Out-Null
    $w = [Diagnostics.Stopwatch]::StartNew(); while ($w.Elapsed.TotalMinutes -lt 10 -and (Get-Mia 'Microsoft.Copilot')) { Start-Sleep 15 }
    $x.copilot_despues = [bool](Get-Mia 'Microsoft.Copilot'); $x.minutos = [math]::Round($w.Elapsed.TotalMinutes, 1)
    Remove-ItemProperty $k -Name RemoveMicrosoftCopilotApp
    [pscustomobject]$x
}
[IO.File]::WriteAllText($Salida, (ConvertTo-Json -InputObject $r -Depth 5))
exit 0
