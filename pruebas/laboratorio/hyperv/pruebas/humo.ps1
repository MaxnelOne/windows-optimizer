# Prueba de humo de la VM de Hyper-V: la version y edicion, las apps aprovisionadas, las caracteristicas,
# la hibernacion y lo que pide el modo super administrador. Solo lee, salvo la escritura de la entrada.
# Solo ASCII.
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\..\..\vm\control.psm1" -Force
Assert-Laboratorio

Add-Type -Namespace OptLab -Name Energia -MemberDefinition @'
[DllImport("powrprof.dll", SetLastError = true)]
[return: MarshalAs(UnmanagedType.U1)]
public static extern bool GetPwrCapabilities(byte[] capacidades);
'@
$yo = [Security.Principal.WindowsIdentity]::GetCurrent()
$so = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
$r = [ordered]@{}
$r.build = [int]$so.CurrentBuild
$r.edicion = $so.EditionID
$r.idioma = (Get-UICulture).Name
$r.cuenta = $yo.Name -replace '^.*\\', ''
$r.elevado = ([Security.Principal.WindowsPrincipal]$yo).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
$r.privilegio_depuracion = [bool]((& whoami.exe /priv) -match '^SeDebugPrivilege\s')

$apps = @(Get-AppxProvisionedPackage -Online)
$r.apps_aprovisionadas = $apps.Count
$caract = @(Get-WindowsOptionalFeature -Online)
$r.caracteristicas = $caract.Count
$r.caracteristicas_activas = @($caract | Where-Object State -eq 'Enabled').Count
$r.capacidades = @(Get-WindowsCapability -Online).Count

# SYSTEM_POWER_CAPABILITIES empieza con BOOLEAN de un byte: S4 en el 6, HiberFilePresent en el 8
$b = New-Object byte[] 256
if (-not [OptLab.Energia]::GetPwrCapabilities($b)) { throw 'GetPwrCapabilities fallo' }
$r.hibernacion_s4 = [bool]$b[6]
$r.archivo_hibernacion = [bool]$b[8]
$r.hiberfil_existe = [IO.File]::Exists('C:\hiberfil.sys')
& powercfg.exe /a | Out-File -Encoding utf8 "$env:OPTLAB_SALIDA\powercfg-a.txt"

$r.tpm = (Get-Tpm).TpmPresent
$r.arranque_seguro = Confirm-SecureBootUEFI
$r.activado = [bool](Get-CimInstance SoftwareLicensingProduct -Filter "PartialProductKey IS NOT NULL AND ApplicationID='55c92734-d682-4d71-983e-d6ec3f16059f'" |
        Where-Object LicenseStatus -eq 1)
$r.adaptadores_conectados = @(Get-NetAdapter | Where-Object Status -eq 'Up').Count
$r.entrada_solo_lectura = $false
try { [IO.File]::WriteAllText("$env:OPTLAB_ENTRADA\x.txt", 'x') } catch { $r.entrada_solo_lectura = $true }
[IO.File]::WriteAllText("$env:OPTLAB_SALIDA\resultado.json", ($r | ConvertTo-Json))
$apps | Sort-Object DisplayName | ForEach-Object DisplayName | Out-File -Encoding utf8 "$env:OPTLAB_SALIDA\apps.txt"
$r | Format-List | Out-String

$mal = @()
if ($r.build -ne 26300) { $mal += "build $($r.build)" }
if ($r.edicion -cne 'Professional') { $mal += "edicion $($r.edicion)" }
if ($r.apps_aprovisionadas -lt 1) { $mal += 'sin apps aprovisionadas' }
if ($r.caracteristicas -lt 1) { $mal += 'Get-WindowsOptionalFeature no devolvio nada' }
if (-not $r.elevado) { $mal += 'no corre elevado' }
if (-not $r.entrada_solo_lectura) { $mal += 'la entrada se puede escribir' }
if (-not $r.hibernacion_s4) { 'NOTA: Hyper-V no ofrece hibernacion (S4) en esta VM' }
if ($mal) { "MAL: $($mal -join '; ')"; exit 1 }
'humo OK'
exit 0
