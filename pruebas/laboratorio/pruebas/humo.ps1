# Prueba de humo del laboratorio: la cuenta, el aislamiento y una escritura con su reversion. Solo ASCII.
#   -ProbarFalla   cuenta tambien la red interna del equipo, para comprobar que un adaptador hace fallar la prueba
param([switch]$ProbarFalla)
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\..\vm\control.psm1" -Force
Assert-Laboratorio

$yo = [Security.Principal.WindowsIdentity]::GetCurrent()
$r = [ordered]@{}
$r.powershell = "$($PSVersionTable.PSVersion.Major)"
$r.cuenta = $yo.Name -replace '^.*\\', '' -replace '\$$', '' -replace "^$env:COMPUTERNAME$", 'SYSTEM'
$r.elevado = ([Security.Principal.WindowsPrincipal]$yo).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
$r.colmena_propia_cargada = (Test-Path "Registry::HKEY_USERS\$($yo.User.Value)\Software")
# Conectados o no: sin -ConRed no tiene que haber ninguno. .NET en PowerShell 7 lista ademas 4 ocultos de Windows sin
# equipo detras ("Not Present" en Get-NetAdapter): sin MAC, sin IP y sin estado. Esos no cuentan.
$r.adaptadores_de_red = @([Net.NetworkInformation.NetworkInterface]::GetAllNetworkInterfaces() | Where-Object {
        ($ProbarFalla -or $_.NetworkInterfaceType -ne 'Loopback') -and
        ("$($_.GetPhysicalAddress())" -or $_.OperationalStatus -notin 'Unknown', 'NotPresent' -or $_.GetIPProperties().UnicastAddresses.Count) }).Count
$r.entrada_solo_lectura = $false
try { [IO.File]::WriteAllText("$env:OPTLAB_ENTRADA\x.txt", 'x') } catch { $r.entrada_solo_lectura = $true }
$r.unidades = @([IO.DriveInfo]::GetDrives() | Where-Object IsReady | ForEach-Object Name) -join ' '

$k = "Registry::HKEY_USERS\$($yo.User.Value)\Software\OptLab"
[void](New-Item $k -Force); Set-ItemProperty $k -Name a -Value 1
$r.escribe = (Get-ItemProperty $k).a -eq 1
Remove-Item $k -Recurse
$r.revierte = -not (Test-Path $k)
$r.pester = "$((Get-Module -ListAvailable Pester | Select-Object -First 1).Version)"
[IO.File]::WriteAllText("$env:OPTLAB_SALIDA\resultado.json", ($r | ConvertTo-Json))
"humo terminado con cuenta $($r.cuenta)"
if ($r.adaptadores_de_red) { "MAL hay $($r.adaptadores_de_red) adaptadores de red" }
if (-not $r.adaptadores_de_red -and $r.entrada_solo_lectura -and $r.elevado -and $r.escribe -and $r.revierte) { exit 0 } else { exit 1 }
