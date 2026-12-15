# Ensayo 2: escribir en HKU\<SID> de otra persona desde un proceso elevado (RF-05). Solo ASCII.
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\comun.psm1" -Force
Assert-Laboratorio
$ps = [Diagnostics.Process]::GetCurrentProcess().MainModule.FileName  # el mismo motor: 5.1 o 7
$dir = 'C:\OptLab\e2'; [void](New-Item -ItemType Directory $dir -Force)
& icacls.exe $dir /grant '*S-1-5-32-545:(OI)(CI)M' | Out-Null

# "Persona": cuenta estandar que abrio el programa. Nosotros: administrador elevado, otra cuenta.
$persona = New-CuentaLab -Nombre 'OptLabPersona'
$sid = $persona.Sid
function Test-Colmena { [Lab]::Existe("HKU\$sid") }
Add-Caso 'la colmena de la persona no esta cargada antes de que inicie sesion' $false (Test-Colmena)
Add-Dato 'abrir HKU\<SID> sin la colmena cargada' "error $([Lab]::EscribirValor("HKU\$sid\Software", 'OptLab', 4, [byte[]](1, 0, 0, 0), 255))"
Add-Dato 'crear HKU\<SID>\Software\OptLab sin la colmena cargada' "error $([Lab]::CrearClave("HKU\$sid\Software\OptLab", $null, 0))"
Add-Caso 'y no queda un HKU\<SID> falso' $false (Test-Colmena)
[IO.File]::WriteAllText("$dir\vivo.ps1", "[IO.File]::WriteAllText('$dir\listo.txt', 'x'); while (-not [IO.File]::Exists('$dir\fin.txt')) { Start-Sleep -Milliseconds 200 }")
$vivo = Start-ComoCuenta $persona $ps "-NoProfile -ExecutionPolicy Bypass -File $dir\vivo.ps1"
$r = [Diagnostics.Stopwatch]::StartNew()
while (-not [IO.File]::Exists("$dir\listo.txt") -and $r.Elapsed.TotalSeconds -lt 120) { Start-Sleep -Milliseconds 200 }
Add-Caso 'con su sesion abierta, la colmena esta cargada' $true (Test-Colmena)
Add-Caso 'su SID tiene entrada en ProfileList' $true (Test-Path "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\ProfileList\$sid")

$rutas = 'Software\OptLab', 'Software\Policies\OptLab', 'Software\Microsoft\Windows\CurrentVersion\Policies\OptLab'
$padres = 'Software', 'Software\Policies', 'Software\Microsoft\Windows\CurrentVersion\Policies'

# Lo que ve y lo que puede la persona, desde su propio proceso
[IO.File]::WriteAllText("$dir\ve.ps1", @"
`$r = [ordered]@{}
foreach (`$k in '$($rutas -join "', '")') {
    `$c = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey(`$k)
    if (`$c) { `$r[`$k] = "`$(`$c.GetValue('a'))" } else { `$r[`$k] = 'no existe' }
    try { `$w = [Microsoft.Win32.Registry]::CurrentUser.CreateSubKey(`$k); `$w.SetValue('suyo', 1); `$w.DeleteValue('suyo'); `$r["puede escribir `$k"] = `$true }
    catch { `$r["puede escribir `$k"] = `$false }
}
[IO.File]::WriteAllText(`$args[0], (`$r | ConvertTo-Json -Compress))
"@)
function Get-LoQueVe([string]$n) {
    [void](Wait-ComoCuenta (Start-ComoCuenta $persona $ps "-NoProfile -ExecutionPolicy Bypass -File $dir\ve.ps1 $dir\$n.json") 120)
    [IO.File]::ReadAllText("$dir\$n.json") | ConvertFrom-Json
}
# Permisos y subclaves de las claves madre: lo unico que el cambio podria dejar distinto
function Get-Padres {
    ($padres | ForEach-Object {
        $k = "HKU\$sid\$_"
        if ([Lab]::Existe($k)) {
            $sub = (Get-Item "Registry::HKEY_USERS\$sid\$_").GetSubKeyNames() | Sort-Object
            "$_=$($sub -join ',') $(ConvertTo-Hex ([Lab]::LeerPermisos($k, $false)))"
        }
        else { "$_=no existe" }
    }) -join "`n"
}
$antes = Get-Padres
$habia = @($padres | Where-Object { [Lab]::Existe("HKU\$sid\$_") })
Add-Dato 'claves madre que ya existian en el perfil nuevo' $habia
foreach ($x in $rutas) {
    $e = [Lab]::CrearClave("HKU\$sid\$x", $null, 0)
    if (-not $e) { $e = [Lab]::EscribirValor("HKU\$sid\$x", 'a', 1, [Text.Encoding]::Unicode.GetBytes("puesto`0"), 255) }
    Add-Caso "el administrador escribe en $x de la persona" 0 $e
}
$ve = Get-LoQueVe 've1'
foreach ($x in $rutas) {
    Add-Caso "la persona ve el cambio en su HKCU\$x" 'puesto' $ve.$x
    Add-Dato "la persona puede modificar $x" $ve."puede escribir $x"
}
Add-Caso 'nada quedo en la colmena del administrador' 0 @($rutas | Where-Object { [Lab]::Existe("HKU\$yo\$_") }).Count

# Reversion: se borran las claves creadas
foreach ($x in $rutas) { [void][Lab]::BorrarArbol("HKU\$sid\$x") }
foreach ($p in $padres) { if ($habia -notcontains $p) { [void][Lab]::BorrarClave("HKU\$sid\$p") } }
Add-Caso 'despues de revertir, la colmena de la persona queda como estaba' $true ($antes -ceq (Get-Padres))

$l = [Lab]::LeerEnlace("HKU\$sid\Software\Classes")
Add-Dato 'destino del enlace HKU\<SID>\Software\Classes' $(if ($l.Error) { "no es un enlace ($($l.Error))" } else { [Text.Encoding]::Unicode.GetString($l.Datos).Replace($sid, '<SID>') })
Add-Dato 'WTSQuerySessionInformation en una sesion sin escritorio' $(if ([Lab]::UsuarioDeSesion()) { 'da un usuario' } else { 'vacio: el usuario destino queda desconocido' })

# Al cerrar la sesion, cuando se descarga? No hay que contar con que sea enseguida.
[IO.File]::WriteAllText("$dir\fin.txt", 'x'); [void](Wait-ComoCuenta $vivo 120)
[GC]::Collect(); [GC]::WaitForPendingFinalizers(); Start-Sleep 20
$fugaz = New-CuentaLab -Nombre 'OptLabFugaz'; [void](Wait-ComoCuenta (Start-ComoCuenta $fugaz "$env:SystemRoot\System32\cmd.exe" '/d /c exit 0') 60); Start-Sleep 20
Add-Medida 'colmena cargada 20 s despues de cerrar la sesion' (Test-Colmena)
Add-Medida 'lo mismo con una cuenta que este ensayo no toco' ([Lab]::Existe("HKU\$($fugaz.Sid)"))
Add-Dato 'UAC en la VM (EnableLUA)' (Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System').EnableLUA
Save-Ensayo '2-otra-cuenta' 12
