# Copilot de la Tienda (T-017): instalarla con winget, ver qué ofrece el motor, quitarla, ver si vuelve sin red y con red, y
# V-11 (RemoveMicrosoftCopilotApp en Pro). ESCRIBE EN WINDOWS, INSTALA Y ACEPTA LOS TÉRMINOS DE LA TIENDA: solo en una máquina
# virtual descartable, con -EnLaVM y con red (en el laboratorio, -ConRed). Apaga y prende el adaptador de red.
#   powershell -NoProfile -ExecutionPolicy Bypass -File copilot.ps1 -EnLaVM -Paquete <src\powershell> -Catalogo <catalogo> -Salida C:\prueba\copilot.json
param([Parameter(Mandatory)][string]$Paquete, [Parameter(Mandatory)][string]$Catalogo, [Parameter(Mandatory)][string]$Salida, [switch]$EnLaVM, [int]$MinutosV11 = 15)
$ErrorActionPreference = 'Stop'
$cs = Get-CimInstance Win32_ComputerSystem
if (-not $EnLaVM -or "$($cs.Manufacturer) $($cs.Model)" -notmatch 'Virtual|VMware|QEMU|VirtualBox|Xen') { [Console]::Error.WriteLine("Solo en una máquina virtual, con -EnLaVM. Esta es: $($cs.Manufacturer) $($cs.Model)"); exit 2 }
$Paquete = (Resolve-Path $Paquete).Path; $Catalogo = (Resolve-Path $Catalogo).Path
$Salida = [IO.Path]::GetFullPath($Salida); $carpeta = [IO.Path]::GetDirectoryName($Salida); [void][IO.Directory]::CreateDirectory($carpeta)
$registro = "$carpeta\registro.txt"; [IO.File]::WriteAllText($registro, '')
$r = [ordered]@{}
function Write-Avance([string]$Texto) { [IO.File]::AppendAllText($registro, "$Texto`n"); $Texto }
function Save-Resultado { [IO.File]::WriteAllText($Salida, (ConvertTo-Json -InputObject $r -Depth 6)) }
function Set-Paso([string]$Nombre, $Valor) { $r[$Nombre] = $Valor; Write-Avance "== $Nombre"; Write-Avance (ConvertTo-Json -InputObject $Valor -Depth 5); Save-Resultado }
trap { Write-Avance "ERROR: $($_.Exception.Message)`n$($_.ScriptStackTrace)"; $r.error = "$($_.Exception.Message) | $($_.ScriptStackTrace)"; Save-Resultado; exit 1 }
$sid = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
$cv = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'; $r.equipo = "$($cv.EditionID) $($cv.CurrentBuild).$($cv.UBR)"
$idTienda = '9NHT9RB2F4HD' # Microsoft Copilot en la Tienda

function Get-Copilot { @(Get-AppxPackage -User $sid | Where-Object { $_.Name -like '*Copilot*' } | ForEach-Object { "$($_.Name) $($_.Version) $($_.Status) $($_.SignatureKind)" }) }
function Get-CopilotImagen { @(Get-AppxProvisionedPackage -Online | Where-Object { $_.DisplayName -like '*Copilot*' } | ForEach-Object { "$($_.DisplayName) $($_.Version)" }) }
function Test-Red { [bool](Test-Connection -ComputerName 'storeedgefd.dsx.mp.microsoft.com' -Count 1 -Quiet -ErrorAction SilentlyContinue) -or [bool](Resolve-DnsName 'www.microsoft.com' -ErrorAction SilentlyContinue) }
function Set-Red([bool]$Prendida) {
    foreach ($a in @(Get-NetAdapter -Physical -ErrorAction SilentlyContinue)) { if ($Prendida) { Enable-NetAdapter -Name $a.Name -Confirm:$false } else { Disable-NetAdapter -Name $a.Name -Confirm:$false } }
    $w = [Diagnostics.Stopwatch]::StartNew(); while ($w.Elapsed.TotalSeconds -lt 60 -and (Test-Red) -ne $Prendida) { Start-Sleep 3 }
}
# winget es de App Installer, una aplicación de la imagen: una cuenta que nunca entró al escritorio no la tiene registrada
function Get-Winget {
    $w = "$env:LOCALAPPDATA\Microsoft\WindowsApps\winget.exe"; if (Test-Path $w) { return $w }
    $p = @(Get-AppxProvisionedPackage -Online | Where-Object { $_.DisplayName -ceq 'Microsoft.DesktopAppInstaller' })[0]
    if ($p) {
        $m = [Environment]::ExpandEnvironmentVariables([string]$p.InstallLocation); if ($m -notmatch '\.xml$') { $m = Join-Path $m 'AppxManifest.xml' }
        Add-AppxPackage -Register -DisableDevelopmentMode -Path $m
    }
    $d = @(Get-AppxPackage -User $sid -Name Microsoft.DesktopAppInstaller)[0]
    if (Test-Path $w) { return $w }
    if ($d) { $x = Join-Path $d.InstallLocation 'winget.exe'; if (Test-Path $x) { return $x } }
    $null
}
function Invoke-Winget([string[]]$Argumentos) {
    $w = Get-Winget; if (-not $w) { return [ordered]@{ codigo = -1; salida = 'no hay winget' } }
    $o = & $w @Argumentos 2>&1 | ForEach-Object { "$_" } | Where-Object { $_ -match '\S' -and $_ -notmatch '^[\s\-\\|/]+$' }
    [ordered]@{ codigo = $LASTEXITCODE; salida = (@($o) | Select-Object -Last 15) -join "`n" }
}
$instalar = @('install', '--id', $idTienda, '--source', 'msstore', '--accept-source-agreements', '--accept-package-agreements', '--silent', '--disable-interactivity')
# Lo que ofrece el motor para los átomos de Copilot
function Get-VistaMotor {
    Import-Module "$Paquete\OptimizerRebuild.psm1" -DisableNameChecking -Force
    $cat = Open-Catalogo $Catalogo; $s = New-Sistema $cat $sid; $app = New-App $cat $s (Open-Sesion $s) @{}
    @($cat.Atomos | Where-Object { $_.objetivo.nombre -like '*Copilot*' -or $_.id -like '*copilot*' } | ForEach-Object { "$($_.id) $($_.tipo)/$($_.accion) $($_.objetivo.nombre) $($_.reversion.reversibilidad) deteccion=$($app.Detecciones[$_.id]) motivo=$($app.Motivos[$_.id])" })
}

Set-Paso 'inicio' ([ordered]@{ red = (Test-Red); cuenta = Get-Copilot; imagen = Get-CopilotImagen; winget = [string](Get-Winget) })
if (-not $r.inicio.red) { throw 'hace falta red para instalar desde la Tienda (en el laboratorio, -ConRed)' }
Set-Paso 'winget_version' (Invoke-Winget @('--version'))
Set-Paso 'buscar' (Invoke-Winget @('search', 'Copilot', '--source', 'msstore', '--accept-source-agreements', '--disable-interactivity'))
$i = Invoke-Winget $instalar; $i.cuenta = Get-Copilot; $i.imagen = Get-CopilotImagen; Set-Paso 'instalar' $i
if (-not $i.cuenta.Count) { throw 'Copilot no quedó instalada' }
Set-Paso 'motor_instalada' (Get-VistaMotor)

# Quitarla y ver si vuelve sin red: sin copia en la imagen, registrar no tiene de dónde
$n = @(Get-AppxPackage -User $sid | Where-Object { $_.Name -like '*Copilot*' })[0]
# Lo que hace falta después, leído antes: quitado el paquete, sus propiedades vienen vacías
$nombre = [string]$n.Name; $completo = [string]$n.PackageFullName; $lugar = [string]$n.InstallLocation
Remove-AppxPackage -Package $completo -User $sid
$q = [ordered]@{ nombre = $nombre; lugar = $lugar; quitada = -not (Get-Copilot).Count }
Set-Red $false; $q.red = Test-Red
$q.carpeta_queda = [bool]$lugar -and (Test-Path -LiteralPath $lugar)
try { if (-not $q.carpeta_queda) { throw 'la carpeta del paquete ya no está' }; Add-AppxPackage -Register -DisableDevelopmentMode -Path (Join-Path $lugar 'AppxManifest.xml'); $q.registrar_sin_red = 'bien' } catch { $q.registrar_sin_red = "0x$('{0:X8}' -f $_.Exception.HResult) $($_.Exception.Message)" }
$q.cuenta_tras_registrar = Get-Copilot
if (-not $q.cuenta_tras_registrar.Count) { $w = Invoke-Winget $instalar; $q.winget_sin_red = $w; $q.cuenta_tras_winget_sin_red = Get-Copilot }
Set-Paso 'quitar_y_volver_sin_red' $q
Set-Paso 'motor_quitada_sin_red' (Get-VistaMotor)
Set-Red $true
$v = [ordered]@{ red = (Test-Red) }
if (-not (Get-Copilot).Count) { $v.winget = Invoke-Winget $instalar }
$v.cuenta = Get-Copilot; Set-Paso 'volver_con_red' $v

# V-11: la directiva con Copilot instalada y nunca abierta. Windows la quita en una pasada propia; se mira un rato
$k = 'HKLM:\Software\Policies\Microsoft\Windows\WindowsAI'
$x = [ordered]@{ edicion = $cv.EditionID; antes = Get-Copilot }
[void](New-Item $k -Force); New-ItemProperty $k -Name RemoveMicrosoftCopilotApp -Value 1 -PropertyType DWord -Force | Out-Null
$x.gpupdate = @(& "$env:SystemRoot\System32\gpupdate.exe" /target:computer /force 2>&1 | ForEach-Object { "$_" } | Where-Object { $_ -match '\S' }) -join ' '
$w = [Diagnostics.Stopwatch]::StartNew(); while ($w.Elapsed.TotalMinutes -lt $MinutosV11 -and (Get-Copilot).Count) { Start-Sleep 20 }
$x.despues = Get-Copilot; $x.minutos = [math]::Round($w.Elapsed.TotalMinutes, 1)
$x.tareas = @(Get-ScheduledTask -ErrorAction SilentlyContinue | Where-Object { $_.TaskName -match 'Copilot' -or $_.TaskPath -match 'WindowsAI|Copilot' } | ForEach-Object { "$($_.TaskPath)$($_.TaskName) $($_.State)" })
Remove-ItemProperty $k -Name RemoveMicrosoftCopilotApp
Set-Paso 'V-11' $x
Save-Resultado; Write-Avance 'FIN'; exit 0
