# Estado inicial de los atomos en la VM, para las dos cuentas (local_admin y local_estandar), desde el punto limpio.
# Correr con correr.ps1 -Cuenta administrador -Reinicios 1 (la cuenta optlab, elevada, por PowerShell Direct). Solo ASCII.
# Fase 1: lee la cuenta de administrador (optlab ya inicio sesion en la instalacion), crea una cuenta estandar local
#   con clave al azar que solo queda en la VM, deja el inicio automatico con ella y pide reinicio (3010).
# Fase 2: espera a que se cargue el perfil de la cuenta estandar y a que sus apps dejen de cambiar, y la lee.
# Lo unico que se toca antes de la segunda lectura: la cuenta nueva y los valores de inicio automatico de Winlogon
# (AutoAdminLogon, DefaultUserName, DefaultDomainName, DefaultPassword), que no son atomos del catalogo.
param(
    [Parameter(Mandatory)][string]$Catalogo,
    [string]$Punto = 'limpio',
    # Segundos sin cambios en la lista de apps de la cuenta estandar antes de leerla
    [int]$Calma = 120,
    # Minutos como mucho esperando el perfil y las apps
    [int]$Espera = 20
)
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\..\..\vm\control.psm1" -Force
Assert-Laboratorio
$fase = [int]$env:OPTLAB_FASE
$local = 'C:\OptLab\local'
$guion = Join-Path $PSScriptRoot 'estado-inicial.ps1'
$nombreEst = 'optlab-est'
$winlogon = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon'

function Read-Estado([string]$Cuenta, [string]$Sid) {
    & "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -File $guion -Catalogo $Catalogo -Cuenta $Cuenta -Punto $Punto -Sid $Sid -Salida (Join-Path $env:OPTLAB_SALIDA "estado-inicial-$Cuenta.json")
    if ($LASTEXITCODE -ne 0) { throw "estado-inicial.ps1 fallo para $Cuenta ($LASTEXITCODE)" }
}

if ($fase -le 1) {
    $sid = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
    Read-Estado 'local_admin' $sid
    $alfabeto = 'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789'
    $b = New-Object byte[] 24; [Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($b)
    $clave = 'Est-' + (-join ($b | ForEach-Object { $alfabeto[$_ % $alfabeto.Length] }))
    $u = New-LocalUser -Name $nombreEst -Password (ConvertTo-SecureString $clave -AsPlainText -Force) -PasswordNeverExpires -AccountNeverExpires -Description 'Cuenta estandar del laboratorio'
    $usuarios = (New-Object Security.Principal.SecurityIdentifier('S-1-5-32-545')).Translate([Security.Principal.NTAccount]).Value -replace '^.*\\', ''
    if (-not (Get-LocalGroupMember -Group $usuarios -Member $nombreEst -ErrorAction SilentlyContinue)) { Add-LocalGroupMember -Group $usuarios -Member $nombreEst }
    Set-ItemProperty $winlogon -Name AutoAdminLogon -Value '1' -Type String
    Set-ItemProperty $winlogon -Name DefaultUserName -Value $nombreEst -Type String
    Set-ItemProperty $winlogon -Name DefaultDomainName -Value $env:COMPUTERNAME -Type String
    Set-ItemProperty $winlogon -Name DefaultPassword -Value $clave -Type String
    [IO.File]::WriteAllText("$local\estado-est.txt", $u.SID.Value)
    "local_admin leida; cuenta $nombreEst creada ($($u.SID.Value)); reinicio para su primer inicio de sesion"
    exit 3010
}

$sidEst = [IO.File]::ReadAllText("$local\estado-est.txt").Trim()
$reloj = [Diagnostics.Stopwatch]::StartNew()
$info = [ordered]@{ cuenta = $nombreEst }
while (-not (Test-Path "Registry::HKEY_USERS\$sidEst")) {
    if ($reloj.Elapsed.TotalMinutes -gt $Espera) { throw "el perfil de $nombreEst no se cargo en $Espera min" }
    if ([int]$reloj.Elapsed.TotalSeconds % 60 -lt 5) { "esperando el perfil de ${nombreEst}: $([int]$reloj.Elapsed.TotalSeconds) s" }
    Start-Sleep 5
}
$info.segundos_hasta_perfil = [int]$reloj.Elapsed.TotalSeconds
$antes = ''; $estable = [Diagnostics.Stopwatch]::StartNew()
while ($true) {
    $ahora = (@(Get-AppxPackage -User $sidEst | ForEach-Object { $_.PackageFullName }) | Sort-Object) -join ';'
    if ($ahora -ne $antes) { $antes = $ahora; $estable.Restart() }
    if ($estable.Elapsed.TotalSeconds -ge $Calma) { break }
    if ($reloj.Elapsed.TotalMinutes -gt $Espera) { $info.apps_sin_estabilizar = $true; break }
    # Avance cada minuto, para que correr.ps1 no lo tome por colgado (-Silencio)
    if ([int]$reloj.Elapsed.TotalSeconds % 60 -lt 10) { "esperando que se calmen sus apps: $([int]$reloj.Elapsed.TotalSeconds) s, $(@($ahora -split ';' | Where-Object { $_ }).Count) apps, quietas hace $([int]$estable.Elapsed.TotalSeconds) s" }
    Start-Sleep 10
}
$info.segundos_hasta_leer = [int]$reloj.Elapsed.TotalSeconds
$info.apps_de_la_cuenta = @($antes -split ';' | Where-Object { $_ }).Count
$info.explorer_de_la_cuenta = @(Get-CimInstance Win32_Process -Filter "Name='explorer.exe'" | Where-Object { (Invoke-CimMethod -InputObject $_ -MethodName GetOwnerSid).Sid -eq $sidEst }).Count -gt 0
Read-Estado 'local_estandar' $sidEst
[IO.File]::WriteAllText((Join-Path $env:OPTLAB_SALIDA 'estado-inicial-lab.json'), ($info | ConvertTo-Json))
$info | Format-List | Out-String
exit 0
