# Ensayo 5: la carpeta de respaldos en %ProgramData% (ADR 0007). Solo ASCII.
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\comun.psm1" -Force
Assert-Laboratorio
$ps = [Diagnostics.Process]::GetCurrentProcess().MainModule.FileName  # el mismo motor: 5.1 o 7
$dir = 'C:\OptLab\e5'; [void](New-Item -ItemType Directory $dir -Force)
& icacls.exe $dir /grant '*S-1-5-32-545:(OI)(CI)M' | Out-Null
$sddl = 'O:BAG:SYD:P(A;OICI;FA;;;SY)(A;OICI;FA;;;BA)'
$comun = New-CuentaLab -Nombre 'OptLabComun5'
# Un administrador sin elevar no se puede probar: la VM trae UAC apagado y todo administrador corre elevado

# PowerShell 7 no tiene [IO.Directory]::GetAccessControl ni SetAccessControl. Leer con el constructor anda en los dos.
# Va como texto porque tambien lo usan los scripts que corren con la otra cuenta.
$permisos = @'
function Get-Permisos([string]$p) { New-Object Security.AccessControl.DirectorySecurity($p, 'Owner, Group, Access') }
function Set-Permisos([string]$p, $s) {
    if ($PSVersionTable.PSVersion.Major -ge 7) { [IO.FileSystemAclExtensions]::SetAccessControl([IO.DirectoryInfo]$p, $s) } else { [IO.Directory]::SetAccessControl($p, $s) }
}
# Solo es "no pudo" si lo rechazo Windows. Un metodo que no existe es un error de la prueba, no un rechazo
function Get-Motivo($e) { if ($e.Exception -is [Management.Automation.MethodInvocationException] -or "$($e.Exception.Message)" -ceq 'x') { 'no pudo' } else { "ERROR DE LA PRUEBA: $($e.FullyQualifiedErrorId)" } }
'@
. ([scriptblock]::Create($permisos))

# La carpeta sale de la API y no de la variable de entorno
$real = [Environment]::GetFolderPath('CommonApplicationData')
$env:ProgramData = 'C:\Users\Public'; $env:ALLUSERSPROFILE = 'C:\Users\Public'
Add-Caso 'cambiar la variable ProgramData no cambia la carpeta' $real ([Environment]::GetFolderPath('CommonApplicationData'))
$app = "$real\OptimizerRebuild"; $raiz = "$app\respaldos"

# Lo que mira el contrato en cada carpeta
function Get-Carpeta([string]$ruta) {
    if (-not (Test-Path -LiteralPath $ruta)) { return $null }
    $a = [IO.File]::GetAttributes($ruta)
    if (-not ($a -band [IO.FileAttributes]::Directory)) { return @{ es_carpeta = $false } }
    $s = Get-Permisos $ruta
    # Escribir, agregar, borrar, cambiar permisos o dueno, y los permisos genericos de escribir y todo
    $escribir = 0x2 -bor 0x4 -bor 0x10 -bor 0x40 -bor 0x100 -bor 0x10000 -bor 0x40000 -bor 0x80000 -bor 0x40000000 -bor 0x10000000
    $quienes = @($s.GetAccessRules($true, $true, [Security.Principal.SecurityIdentifier]) |
            Where-Object { $_.AccessControlType -eq 'Allow' -and ([int]$_.FileSystemRights -band $escribir) } | ForEach-Object { $_.IdentityReference.Value } | Sort-Object -Unique)
    @{ es_carpeta = $true; es_enlace = [bool]($a -band [IO.FileAttributes]::ReparsePoint); acl_protegida = $s.AreAccessRulesProtected
        propietario = $s.GetOwner([Security.Principal.SecurityIdentifier]).Value; escriben = $quienes
    }
}
function Get-Veredicto($c) {
    if ($null -eq $c) { return 'crear' }
    $fuera = @($c.escriben | Where-Object { $_ -notin 'S-1-5-18', 'S-1-5-32-544' }).Count
    if ($c.es_carpeta -and -not $c.es_enlace -and $c.acl_protegida -and $c.propietario -in 'S-1-5-18', 'S-1-5-32-544' -and -not $fuera) { 'usar' } else { 'rechazar' }
}
function Remove-App { if (Test-Path -LiteralPath $app) { if ([IO.File]::GetAttributes($app) -band [IO.FileAttributes]::ReparsePoint) { [IO.Directory]::Delete($app) } else { Remove-Item -LiteralPath $app -Recurse -Force } } }

Add-Caso 'al principio no existe' 'crear' (Get-Veredicto (Get-Carpeta $app))
Add-Caso 'se crean las dos carpetas con los permisos del ADR' '0 0' "$([Lab]::CrearCarpeta($app, $sddl)) $([Lab]::CrearCarpeta($raiz, $sddl))"
foreach ($c in $app, $raiz) { Add-Caso "$($c.Substring($real.Length + 1)) pasa la comprobacion" 'usar' (Get-Veredicto (Get-Carpeta $c)) }
Add-Caso 'los permisos quedaron tal cual' $sddl ((Get-Permisos $raiz).GetSecurityDescriptorSddlForm('Owner, Group, Access'))
Add-Caso 'crearla cuando ya existe avisa y no la toca' 183 ([Lab]::CrearCarpeta($app, $sddl))
[IO.File]::WriteAllText("$raiz\respaldo.json", '{}')
Add-Dato 'permisos de un archivo creado adentro' ((New-Object Security.AccessControl.FileSecurity("$raiz\respaldo.json", 'Owner, Access')).GetSecurityDescriptorSddlForm('Owner, Access').Replace($yo, '<SID>'))

# Que puede hacer otra cuenta. Cada intento dice "pudo" o "no pudo"
[IO.File]::WriteAllText("$dir\intentos.ps1", @"
param(`$sale)
$permisos
`$ErrorActionPreference = 'Stop'; `$r = [ordered]@{}
function Try-It(`$n, `$b) { try { & `$b; `$r[`$n] = 'pudo' } catch { `$r[`$n] = Get-Motivo `$_ } }
Try-It 'listar' { [void][IO.Directory]::GetFileSystemEntries('$raiz') }
Try-It 'leer un respaldo' { [void][IO.File]::ReadAllText('$raiz\respaldo.json') }
Try-It 'escribir un respaldo' { [IO.File]::WriteAllText('$raiz\respaldo.json', 'x') }
Try-It 'crear un archivo' { [IO.File]::WriteAllText('$raiz\otro.json', 'x') }
Try-It 'borrar un respaldo' { `$a = [IO.File]::GetAttributes('$raiz\respaldo.json'); [IO.File]::Delete('$raiz\respaldo.json') }
Try-It 'renombrar respaldos' { [IO.Directory]::Move('$raiz', '$app\x') }
Try-It 'renombrar OptimizerRebuild' { [IO.Directory]::Move('$app', '$real\x') }
Try-It 'cambiar los permisos' { `$s = Get-Permisos '$app'; `$s.AddAccessRule((New-Object Security.AccessControl.FileSystemAccessRule('Everyone', 'FullControl', 'Allow'))); Set-Permisos '$app' `$s }
[IO.File]::WriteAllText(`$sale, (`$r | ConvertTo-Json))
"@)
function Invoke-Como($cuenta, [string]$script, [string]$arg) {
    [void](Wait-ComoCuenta (Start-ComoCuenta $cuenta $ps "-NoProfile -ExecutionPolicy Bypass -File $script $arg") 120)
}
$foto = (Get-ChildItem $app -Recurse | ForEach-Object FullName) -join '|'
foreach ($q in @(, @('cuenta comun', $comun))) {
    $sale = "$dir\$($q[1].Nombre).json"; Invoke-Como $q[1] "$dir\intentos.ps1" $sale
    $i = [IO.File]::ReadAllText($sale) | ConvertFrom-Json
    Add-Caso "$($q[0]): intentos que pudo, sobre $(@($i.PSObject.Properties).Count)" @() @($i.PSObject.Properties | Where-Object { $_.Value -ne 'no pudo' } | ForEach-Object Name)
}
Add-Caso 'despues de los intentos no cambio nada' $foto ((Get-ChildItem $app -Recurse | ForEach-Object FullName) -join '|')

# Los casos de raiz-respaldos.json, con carpetas reales
$v = ([IO.File]::ReadAllText("$env:OPTLAB_REPO\pruebas\vectores\contrato\raiz-respaldos.json") | ConvertFrom-Json).casos
foreach ($c in $v) {
    $p = "$dir\v-$($c.caso)"
    if ($c.carpeta) {
        $dueno = $c.carpeta.propietario; if ($dueno -like 'S-1-5-21-*') { $dueno = $comun.Sid }
        $aces = ''; foreach ($s in $c.carpeta.escriben) { $aces += "(A;OICI;FA;;;$s)" }
        $prot = ''; if ($c.carpeta.acl_protegida) { $prot = 'P' }
        $e = [Lab]::CrearCarpeta($p, "O:${dueno}G:SYD:$prot$aces")
        if ($c.carpeta.es_enlace) { [IO.Directory]::Delete($p); [void](New-Item -ItemType Directory "$p-real"); & cmd.exe /d /c mklink /J $p "$p-real" | Out-Null; $s = New-Object Security.AccessControl.DirectorySecurity; $s.SetSecurityDescriptorSddlForm("O:${dueno}G:SYD:$prot$aces"); Set-Permisos $p $s }
        if (-not $c.carpeta.acl_protegida) { [IO.Directory]::Delete($p); [void][Lab]::CrearCarpeta("$dir\madre", $sddl); $p = "$dir\madre\hija"; [void][IO.Directory]::CreateDirectory($p) }
        if ($e) { throw "no se pudo crear el caso $($c.caso): $e" }
    }
    Add-Caso "vector $($c.caso)" $c.espera (Get-Veredicto (Get-Carpeta $p))
}

# Un usuario comun se adelanta
Remove-App
[IO.File]::WriteAllText("$dir\adelantarse.ps1", @"
param(`$modo)
$permisos
`$ErrorActionPreference = 'Stop'; `$r = 'pudo'
try {
    switch (`$modo) {
        'carpeta' { [void][IO.Directory]::CreateDirectory('$raiz') }
        'imitada' { [void][IO.Directory]::CreateDirectory('$app'); & icacls.exe '$app' /inheritance:r /grant '*S-1-5-18:(OI)(CI)F' '*S-1-5-32-544:(OI)(CI)F' | Out-Null; if (`$LASTEXITCODE) { throw 'x' } }
        'dueno' { [void][IO.Directory]::CreateDirectory('$app'); `$s = Get-Permisos '$app'; `$s.SetOwner([Security.Principal.SecurityIdentifier]'S-1-5-32-544'); Set-Permisos '$app' `$s }
        'enlace' { [void][IO.Directory]::CreateDirectory('$dir\trampa'); & cmd.exe /d /c mklink /J '$app' '$dir\trampa' | Out-Null; if (`$LASTEXITCODE) { throw 'x' } }
        'archivo' { [IO.File]::WriteAllText('$app', 'x') }
    }
} catch { `$r = Get-Motivo `$_ }
[IO.File]::WriteAllText("$dir\a-`$modo.txt", `$r)
"@)
$nombres = [ordered]@{ carpeta = 'crea la carpeta'; imitada = 'la crea con los mismos permisos, pero es el dueno'; dueno = 'la crea e intenta poner de dueno a Administradores'; enlace = 'pone un enlace a otra carpeta'; archivo = 'pone un archivo con ese nombre' }
foreach ($m in $nombres.Keys) {
    Remove-App
    Invoke-Como $comun "$dir\adelantarse.ps1" $m
    $que = [IO.File]::ReadAllText("$dir\a-$m.txt"); if ($que -like 'ERROR*') { throw "${m}: $que" }
    Add-Dato "un usuario comun $($nombres[$m])" $que
    Add-Caso "y el motor, cuando $($nombres[$m])," 'rechazar' (Get-Veredicto (Get-Carpeta $app))
}
Remove-App
Add-Caso 'limpio al terminar' $false (Test-Path -LiteralPath $app)
Save-Ensayo '5-carpeta-respaldos' 22
