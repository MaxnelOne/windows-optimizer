# Quitar una aplicación de la cuenta y para las cuentas nuevas en el mismo plan, cuando solo la tiene la cuenta de la persona
# (ADR 0022). En la VM de datos-0.4 otra cuenta tenía la aplicación y el -AllUsers la seguía viendo; acá se saca de las otras
# cuentas antes de empezar. ESCRIBE EN WINDOWS: solo en una máquina virtual, con -EnLaVM. Sin red: lo desaprovisionado no vuelve.
#   Motor v0.3.0 con una aplicación: ¿la segunda da MODIFICADO_ANTES y queda aprovisionada? ¿Aplicar de nuevo la saca?
#   Motor 0.4 con otra: las dos aplicadas sin reversión, y la confirmación y el respaldo las muestran como que no se deshacen.
# Cada motor corre en su propio proceso: los dos módulos definen los mismos tipos de .NET.
#   correr.ps1 -Script pruebas\pester\vm\ensayos\una-cuenta.ps1 -Incluir 'src\powershell,catalogo,pruebas\pester\vm\ensayos\v030'
#     -Argumentos '-EnLaVM -Motor04 C:\OptLab\entrada\repo\src\powershell -Catalogo04 C:\OptLab\entrada\repo\catalogo
#       -Motor03 C:\OptLab\entrada\repo\pruebas\pester\vm\ensayos\v030\src\powershell -Catalogo03 C:\OptLab\entrada\repo\pruebas\pester\vm\ensayos\v030\catalogo
#       -Salida C:\OptLab\salida\una-cuenta.json'
# v030 es `git archive 759729c src/powershell catalogo` (el zip publicado de la 0.3.0), sin commitear.
param([string]$Motor03, [string]$Catalogo03, [string]$Motor04, [string]$Catalogo04, [Parameter(Mandatory)][string]$Salida, [switch]$EnLaVM,
    [string[]]$Apps = @('Microsoft.BingNews', 'Microsoft.BingWeather', 'Microsoft.GetHelp', 'Microsoft.WindowsFeedbackHub'),
    # Uso interno: un proceso por motor
    [switch]$Hijo, [string]$Motor, [string]$Catalogo, [string]$App, [string]$Version)
$ErrorActionPreference = 'Stop'
$cs = Get-CimInstance Win32_ComputerSystem
if (-not $EnLaVM -or "$($cs.Manufacturer) $($cs.Model)" -notmatch 'Virtual|VMware|QEMU|VirtualBox|Xen') { [Console]::Error.WriteLine("Solo en una máquina virtual, con -EnLaVM. Esta es: $($cs.Manufacturer) $($cs.Model)"); exit 2 }
$Salida = [IO.Path]::GetFullPath($Salida); $dir = [IO.Path]::GetDirectoryName($Salida); [void][IO.Directory]::CreateDirectory($dir)
$sid = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value

# Cómo está la aplicación para Windows, sin el motor: en qué cuentas está instalada y si está en la imagen
function Get-EstadoApp([string]$N) {
    $p = @(Get-AppxPackage -AllUsers -Name $N)
    $cuentas = @(foreach ($x in $p) { foreach ($u in @($x.PackageUserInformation)) { if ("$($u.InstallState)" -ceq 'Installed') { $u.UserSecurityId.Sid } } }) | Sort-Object -Unique
    $prov = @(Get-AppxProvisionedPackage -Online | Where-Object { $_.DisplayName -ceq $N })
    [ordered]@{ listada_allusers = [bool]$p.Count; cuentas = @($cuentas); mia = $cuentas -ccontains $sid; otras = @($cuentas | Where-Object { $_ -cne $sid }); aprovisionada = [bool]$prov.Count }
}
function Get-Linea($E) { "allusers=$($E.listada_allusers) mia=$($E.mia) otras=$(@($E.otras).Count) aprovisionada=$($E.aprovisionada)" }

if ($Hijo) {
    $r = [ordered]@{ version = $Version; app = $App }
    try {
        Import-Module "$Motor\OptimizerRebuild.psm1" -DisableNameChecking
        $cat = Open-Catalogo $Catalogo
        $ids = @(@('desinstalar', 'desaprovisionar') | ForEach-Object { $acc = $_; @($cat.Atomos | Where-Object { $_.tipo -ceq 'appx' -and $_.accion -ceq $acc -and $_.objetivo.nombre -ceq $App })[0].id })
        $r.atomos = $ids
        $ops = @($cat.Caracteristicas | Where-Object { $_.atomos -ccontains $ids[0] -or $_.atomos -ccontains $ids[1] } | ForEach-Object { $_.id })
        # La confirmación como la ve la persona, en una pantalla alta que guarda cada cuadro
        $cuadros = New-Object Collections.ArrayList
        $p = @{ EsConsola = { $true }; Pausa = {}; Vaciar = {}; HayTecla = { $false }; Abrir = {}; Cerrar = {}; Escribir = {}; Tamano = { @{ Ancho = 110; Alto = 300 } }
            Dibujar = { param($l) [void]$cuadros.Add(@($l | ForEach-Object { ([string]$_.t).Trim() })) }.GetNewClosure(); LeerTecla = { @{ nombre = 'Esc'; letra = '' } }; Cancelo = { $false } }
        $s = New-Sistema $cat $sid; $vista = New-App $cat $s (Open-Sesion $s) $p
        if ($vista.Detecciones) { $r.detecciones = @($ids | ForEach-Object { "$_ $($vista.Detecciones[$_]) $($vista.Motivos[$_])".Trim() }) }
        $vista.Eleccion = $ops; Show-Plan $vista; $c = @($cuadros[0] | Where-Object { $_ }); $r.confirmacion = $c
        $t = $cat.Textos; $i = [array]::IndexOf($c, $t['ui.peligro.irreversible'])
        $r.seccion = @(if ($i -ge 0) { for ($j = $i + 1; $j -lt $c.Count -and $c[$j] -match '^·'; $j++) { $c[$j] } })
        $r.no_se_deshace = @($c | Where-Object { $_ -ceq $t['ui.opcion.irreversible'] }).Count
        # Aplicar como la consola: lo confirmado como que no se deshace va en confirmados (el motor 0.3 no lo mira)
        $plan = Get-PlanDe $vista $ops; $r.orden = @($plan.orden)
        $aplicar = {
            $s = New-Sistema $cat $sid; $x = Invoke-Aplicar $s (Open-Sesion $s) @($plan.orden | ForEach-Object { $cat.PorId[$_] }) {} { $false } @{ mostrar_irreversibles = $true; confirmados = @($plan.orden) }
            [ordered]@{ version_respaldo = $x.respaldo.Doc.version_esquema; entradas = @($x.respaldo.Doc.entradas | ForEach-Object { "$($_.id_atomo) $($_.resultado) $($_.estrategia) $($_.error.codigo)".Trim() }); queda = (Get-Linea (Get-EstadoApp $App)) }
        }
        $r.aplicar = & $aplicar
        # Si quedó en la imagen, otra vez el mismo plan
        if ((Get-EstadoApp $App).aprovisionada) { $r.aplicar_de_nuevo = & $aplicar }
    }
    catch { $r.error = "$($_.Exception.Message) | $($_.ScriptStackTrace)" }
    [IO.File]::WriteAllText($Salida, (ConvertTo-Json -InputObject $r -Depth 6)); exit 0
}

$registro = Join-Path $dir 'registro.txt'; [IO.File]::WriteAllText($registro, '')
function Write-Avance([string]$Texto) { [IO.File]::AppendAllText($registro, "$Texto`n"); $Texto }
$r = [ordered]@{ resultado = ''; cuenta = $sid; casos = @() }
function Add-Caso([string]$Nombre, [bool]$Bien, [string]$Nota = '') { $r.casos += [ordered]@{ caso = $Nombre; bien = $Bien; nota = $Nota }; Write-Avance "$(if ($Bien) { 'bien' } else { 'MAL ' }) $Nombre $Nota" }
function Save-Resultado { [IO.File]::WriteAllText($Salida, (ConvertTo-Json -InputObject $r -Depth 7)) }

# Que la tenga solo esta cuenta: se saca de las otras y, si falta en esta, se registra desde la imagen
function Set-SoloEstaCuenta([string]$N) {
    foreach ($x in @(Get-AppxPackage -AllUsers -Name $N)) {
        foreach ($u in @($x.PackageUserInformation)) {
            if ("$($u.InstallState)" -ceq 'Installed' -and $u.UserSecurityId.Sid -cne $sid) { Remove-AppxPackage -Package $x.PackageFullName -User $u.UserSecurityId.Sid }
        }
    }
    if (-not (Get-AppxPackage -Name $N)) {
        $p = @(Get-AppxProvisionedPackage -Online | Where-Object { $_.DisplayName -ceq $N })[0]
        # Como el motor: InstallLocation puede ser la carpeta o un manifiesto (también el del paquete conjunto)
        if ($p) { $m = [Environment]::ExpandEnvironmentVariables([string]$p.InstallLocation); if ($m -notmatch '\.xml$') { $m = Join-Path $m 'AppxManifest.xml' }; Add-AppxPackage -Register -DisableDevelopmentMode -Path $m }
    }
    Get-EstadoApp $N
}

$ps = [Diagnostics.Process]::GetCurrentProcess().MainModule.FileName
$motores = @(@('0.3.0', $Motor03, $Catalogo03), @('0.4', $Motor04, $Catalogo04))
$libres = [Collections.Generic.List[string]]$Apps
foreach ($m in $motores) {
    # Una aplicación por motor: después de desaprovisionarla no vuelve sin red
    $n = $null; $e = $null
    while ($libres.Count -and -not $n) {
        $x = $libres[0]; $libres.RemoveAt(0)
        try { $e = Set-SoloEstaCuenta $x } catch { Write-Avance "  $x no se pudo preparar: $($_.Exception.Message)"; continue }
        if ($e.mia -and -not @($e.otras).Count -and $e.aprovisionada) { $n = $x } else { Write-Avance "  $x no sirve: $(Get-Linea $e)" }
    }
    if (-not $n) { Add-Caso "motor $($m[0]): hay una aplicación instalada solo en esta cuenta y en la imagen" $false; continue }
    Add-Caso "motor $($m[0]): $n queda instalada solo en esta cuenta y en la imagen" $true (Get-Linea $e)
    $out = Join-Path $dir "hijo-$($m[0]).json"
    & $ps -NoProfile -ExecutionPolicy Bypass -File $PSCommandPath -Hijo -EnLaVM -Motor $m[1] -Catalogo $m[2] -App $n -Version $m[0] -Salida $out | Out-Null
    $h = Get-Content $out -Raw -Encoding UTF8 | ConvertFrom-Json; $r[$m[0]] = $h
    Write-Avance (ConvertTo-Json -InputObject $h -Depth 5)
    if ($h.error) { Add-Caso "motor $($m[0]): corre" $false $h.error; continue }
    $ap = @($h.aplicar.entradas)
    if ($m[0] -ceq '0.3.0') {
        # Lo que se quiere saber, sin dar por bueno ni malo: cómo quedó
        Add-Caso "motor 0.3.0: aplicar las dos da: $($ap -join ', '); queda $($h.aplicar.queda)" $true
        if ($h.aplicar_de_nuevo) { Add-Caso "motor 0.3.0: aplicar de nuevo da: $(@($h.aplicar_de_nuevo.entradas) -join ', '); queda $($h.aplicar_de_nuevo.queda)" $true }
    }
    else {
        Add-Caso 'motor 0.4: la sección de arriba tiene las dos' (@($h.seccion).Count -eq 2) (@($h.seccion) -join ' | ')
        Add-Caso 'motor 0.4: en la lista de cambios, las dos dicen que no se deshacen' ($h.no_se_deshace -eq 2) "$($h.no_se_deshace)"
        Add-Caso 'motor 0.4: las dos aplicadas sin reversión' (($ap -join ',') -ceq "$($h.orden[0]) aplicado ninguna,$($h.orden[1]) aplicado ninguna") ($ap -join ', ')
        Add-Caso 'motor 0.4: no queda ni en la cuenta ni en la imagen' ($h.aplicar.queda -match 'mia=False otras=0 aprovisionada=False') $h.aplicar.queda
        Add-Caso 'motor 0.4: el respaldo es 1.4.0' ($h.aplicar.version_respaldo -ceq '1.4.0') $h.aplicar.version_respaldo
    }
    Save-Resultado
}
$r.resultado = if (@($r.casos | Where-Object { -not $_.bien }).Count) { 'MAL' } else { 'OK' }
Save-Resultado; Write-Avance $r.resultado
if ($r.resultado -ceq 'OK') { exit 0 } else { exit 1 }
