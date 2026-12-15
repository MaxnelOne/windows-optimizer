# Ensayo 3: copia fiel de una clave con RegSaveKeyExW y RegRestoreKeyW. Solo ASCII.
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\comun.psm1" -Force
Assert-Laboratorio
$dir = 'C:\OptLab\e3'; [void](New-Item -ItemType Directory $dir -Force)

[void][Lab]::Privilegio('SeBackupPrivilege', $false)
Add-Dato 'guardar sin activar el privilegio' "error $([Lab]::Guardar('HKLM\SOFTWARE\Classes\.txt', "$dir\sin.hiv", 2))"
foreach ($p in 'SeBackupPrivilege', 'SeRestorePrivilege', 'SeSecurityPrivilege') { Add-Caso "un administrador puede activar $p" $true ([Lab]::Privilegio($p, $true)) }

# Arbol con todo lo que el contrato nombra
function New-Arbol([string]$k, [int]$niveles) {
    [void][Lab]::BorrarArbol($k)
    [void][Lab]::CrearClave($k, 'ClaseRaiz', 0)
    [void][Lab]::EscribirValor($k, '', 1, (ConvertFrom-Hex '410062006300'), 255)
    [void][Lab]::EscribirValor($k, 'raro', 9, (ConvertFrom-Hex '0100ff'), 255)
    [void][Lab]::EscribirValor($k, 'maximo', [uint32]::MaxValue, (New-Object byte[] 0), 255)
    [void][Lab]::EscribirValor($k, 'grande', 3, (New-Object byte[] 200000), 255)
    foreach ($s in 'Heredada\Nieta', 'SoloSystem\Adentro', 'Auditada', 'ConNegacion', "$([char]0xF1)$([char]0x4E2D)") { [void][Lab]::CrearClave("$k\$s", $null, 0) }
    [void][Lab]::CrearClave("$k\Clase", 'Una clase', 0)
    [void][Lab]::EscribirValor("$k\SoloSystem\Adentro", 'x', 7, (ConvertFrom-Hex '61000000'), 255)
    # De a 25 niveles: cada ruta tiene un largo maximo
    $h = "$k\Hondo"; for ($i = 1; $i -lt $niveles; $i++) { $h += '\n' }
    [void][Lab]::CrearClave($h, $null, 0); $e = [Lab]::EscribirValor($h, 'fondo', 4, [byte[]](7, 0, 0, 0), 255)
    # Permisos propios, de abajo hacia arriba
    if ($e) { throw "no se pudo crear el nivel ${niveles}: $e" }
    $e += [Lab]::PonerSddl("$k\ConNegacion", 'D:(D;CI;KW;;;BU)(A;CI;KA;;;BA)(A;CI;KA;;;SY)')
    $e += [Lab]::PonerSddl("$k\Auditada", 'S:(AU;CISAFA;KW;;;WD)')
    $e += [Lab]::PonerSddl("$k\SoloSystem\Adentro", 'O:SYG:SYD:P(A;CI;KA;;;SY)')
    $e += [Lab]::PonerSddl("$k\SoloSystem", 'O:SYG:SYD:P(A;CI;KA;;;SY)')
    if ($e) { throw "no se pudo armar el arbol de $niveles niveles: $e" }
}
# Guarda, borra, crea la clave vacia, repone y compara
function Test-Ida([string]$k, [string]$archivo, [uint32]$formato) {
    if ([IO.File]::Exists($archivo)) { [IO.File]::Delete($archivo) }
    $antes = [Lab]::Foto($k, $true)
    $g = [Lab]::Guardar($k, $archivo, $formato)
    if ($g) { return "no se pudo guardar: error $g" }
    $b = [Lab]::BorrarArbol($k); $quedo = [Lab]::Existe($k)
    $c = [Lab]::CrearClave($k, $null, 0); $r = [Lab]::Reponer($k, $archivo, 0)
    if ($b -or $quedo -or $c -or $r) { return "errores: borrar $b, crear $c, reponer $r" }
    Compare-Foto $antes ([Lab]::Foto($k, $true))
}
$lugares = [ordered]@{ 'HKLM\SOFTWARE' = 'HKLM\SOFTWARE\OptLab3'; 'HKU\<SID>' = "HKU\$yo\Software\OptLab3"; 'HKLM\SYSTEM' = 'HKLM\SYSTEM\CurrentControlSet\Services\OptLab3' }
foreach ($l in $lugares.Keys) {
    $k = $lugares[$l]; New-Arbol $k 30
    Add-Dato "$l, lineas de la foto" @([Lab]::Foto($k, $true) -split "`n").Count
    Add-Caso "$l, arbol con permisos, tipos raros y 30 niveles" 'identica' (Test-Ida $k "$dir\a.hiv" 2)
}
$k = $lugares['HKLM\SOFTWARE']
Add-Medida 'bytes de la copia' (Get-Item "$dir\a.hiv").Length

New-Arbol $k 30; [void][Lab]::PonerSddl($k, 'O:SYG:SYD:P(A;CI;KA;;;SY)(A;CI;KR;;;BA)')
Add-Caso 'la clave que se borra tiene permisos y dueno propios' 'identica' (Test-Ida $k "$dir\b.hiv" 2)
New-Arbol $k 30
Add-Caso 'formato 1 (estandar) en vez de 2 (nuevo)' 'identica' (Test-Ida $k "$dir\c.hiv" 1)
foreach ($n in 100, 400) { New-Arbol $k $n; Add-Caso "$n niveles" 'identica' (Test-Ida $k "$dir\n$n.hiv" 2) }

foreach ($n in 32, 33) {
    $r = 'HKLM\SOFTWARE\OptLab3\Hondo' + ('\n' * ($n - 3)); $h = [IntPtr]::Zero; $e = [Lab]::AbrirDeUnaVez($r, 0, 0x20019, [ref]$h); if (-not $e) { [void][Lab]::RegCloseKey($h) }
    Add-Dato "abrir de una vez una ruta de $n niveles" "error $e"
}

# La copia como archivo
New-Arbol $k 30; foreach ($f in 'd1', 'd2') { [void][Lab]::Guardar($k, "$dir\$f.hiv", 2) }
Add-Dato 'dos copias seguidas son iguales byte a byte' ((Get-FileHash "$dir\d1.hiv").Hash -eq (Get-FileHash "$dir\d2.hiv").Hash)
Add-Dato 'guardar sobre un archivo que ya existe' "error $([Lab]::Guardar($k, "$dir\d1.hiv", 2))"
$b = [IO.File]::ReadAllBytes("$dir\d1.hiv")
$corta = New-Object byte[] 10000; [Array]::Copy($b, $corta, 10000); [IO.File]::WriteAllBytes("$dir\corta.hiv", $corta)
$antes = [Lab]::Foto($k, $true); $e = [Lab]::Reponer($k, "$dir\corta.hiv", 0)
Add-Dato 'reponer una copia cortada' "error $e; la clave $(if ([Lab]::Foto($k, $true) -ceq $antes) { 'no cambio' } else { 'CAMBIO' })"
# Un byte cambiado en el medio de los datos
$b[$b.Length - 100000] = $b[$b.Length - 100000] -bxor 1; [IO.File]::WriteAllBytes("$dir\tocada.hiv", $b)
New-Arbol $k 30; $antes = [Lab]::Foto($k, $true); $e = [Lab]::Reponer($k, "$dir\tocada.hiv", 0)
Add-Dato 'reponer una copia con un byte cambiado' "error $e; $(if ([Lab]::Foto($k, $true) -ceq $antes) { 'contenido identico' } else { 'contenido distinto, sin aviso' })"

New-Arbol $k 30; [void][Lab]::CrearClave("$k\Volatil", $null, 1)
$r = Test-Ida $k "$dir\v.hiv" 2
Add-Dato 'subclave volatil' $(if ($r -like 'distinta: - CLAVE `[Volatil`]*' -and $r -notlike '* ; *') { 'no se guarda y no vuelve; el resto vuelve identico' } else { $r })

# Otro programa con la clave abierta
$ps = [Diagnostics.Process]::GetCurrentProcess().MainModule.FileName  # el mismo motor: 5.1 o 7
function Start-Otro([string]$clave) {
    if ([IO.File]::Exists("$dir\abierta.txt")) { [IO.File]::Delete("$dir\abierta.txt") }
    $c = "`$k = [Microsoft.Win32.Registry]::LocalMachine.OpenSubKey('$($clave.Substring(5))', `$true); [IO.File]::WriteAllText('$dir\abierta.tmp', `"`$(`$null -ne `$k)`"); [IO.File]::Move('$dir\abierta.tmp', '$dir\abierta.txt'); Start-Sleep 600"
    $p = Start-Process $ps -PassThru -WindowStyle Hidden -ArgumentList '-NoProfile', '-EncodedCommand', ([Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($c)))
    while (-not [IO.File]::Exists("$dir\abierta.txt")) { Start-Sleep -Milliseconds 100 }
    if ([IO.File]::ReadAllText("$dir\abierta.txt") -ne 'True') { throw 'el otro programa no pudo abrir la clave' }
    $p
}
foreach ($x in @(@('la clave', $k), @('una subclave', "$k\Heredada"))) {
    New-Arbol $k 30; $p = Start-Otro $x[1]
    Add-Caso "otro programa tiene abierta $($x[0]) al borrar y reponer" 'identica' (Test-Ida $k "$dir\o.hiv" 2)
    Stop-Process -Id $p.Id -Force; $p.WaitForExit()
}
# Abierta cuando la clave ya se recreo: es lo que puede frenar a RegRestoreKeyW. 8 = REG_FORCE_RESTORE
foreach ($m in 0, 8) {
    New-Arbol $k 30; if ([IO.File]::Exists("$dir\r.hiv")) { [IO.File]::Delete("$dir\r.hiv") }
    $antes = [Lab]::Foto($k, $true); [void][Lab]::Guardar($k, "$dir\r.hiv", 2)
    foreach ($x in @(@('la clave', $k), @('una subclave', "$k\Heredada"))) {
        $p = Start-Otro $x[1]; $e = [Lab]::Reponer($k, "$dir\r.hiv", $m); Stop-Process -Id $p.Id -Force; $p.WaitForExit()
        Add-Dato "reponer encima (modo $m) con $($x[0]) abierta por otro" "error $e; $(Compare-Foto $antes ([Lab]::Foto($k, $true)))"
    }
}

# Un enlace adentro del arbol: que pasa al copiar, y al borrar con las funciones de cada biblioteca
$destino = 'HKLM\SOFTWARE\OptLab3Destino'
function New-ArbolConEnlace {
    [void][Lab]::BorrarArbol($k); [void][Lab]::BorrarArbol($destino)
    [void][Lab]::CrearClave("$destino\Hija", $null, 0); [void][Lab]::EscribirValor($destino, 'ajeno', 4, [byte[]](1, 0, 0, 0), 255)
    [void][Lab]::CrearClave("$k\Normal", $null, 0)
    $e = [Lab]::CrearEnlace("$k\Enlace", [Text.Encoding]::Unicode.GetBytes('\REGISTRY\MACHINE\SOFTWARE\OptLab3Destino'), $false)
    if ($e) { throw "no se creo el enlace: $e" }
    [Lab]::Foto($destino, $true)
}
$d = New-ArbolConEnlace
Add-Caso 'arbol con un enlace adentro' 'identica' (Test-Ida $k "$dir\e.hiv" 2)
Add-Caso 'el destino del enlace no cambio' $true ([Lab]::Foto($destino, $true) -ceq $d)
Add-Caso 'el enlace repuesto funciona' '4:01000000' (Format-Valor ([Lab]::LeerValor("$k\Enlace", 'ajeno')))
$borradores = [ordered]@{
    'RegDeleteTreeW'          = { [void][Lab]::BorrarArbolWindows($k) }
    '.NET DeleteSubKeyTree'   = { [Microsoft.Win32.Registry]::LocalMachine.DeleteSubKeyTree('SOFTWARE\OptLab3') }
    'Remove-Item -Recurse'    = { Remove-Item 'HKLM:\SOFTWARE\OptLab3' -Recurse -Force }
    'reg delete'              = { $ErrorActionPreference = 'Continue'; & "$env:SystemRoot\System32\reg.exe" delete 'HKLM\SOFTWARE\OptLab3' /f 2>&1 | Out-Null; if ($LASTEXITCODE) { throw 'x' } }
}
foreach ($b in $borradores.Keys) {
    $d = New-ArbolConEnlace; $err = 'sin error'; try { & $borradores[$b] } catch { $err = 'con error' }
    Add-Dato "borrar con $b un arbol que tiene un enlace" "$err; la clave $(if ([Lab]::Existe($k)) { 'sigue' } else { 'se borro' }); el destino $(if ([Lab]::Foto($destino, $true) -ceq $d) { 'no cambio' } else { 'PERDIO DATOS' })"
}
$todos = @($lugares.Values) + $destino
foreach ($x in $todos) { [void][Lab]::BorrarArbol($x) }
Add-Caso 'limpio al terminar' 0 @($todos | Where-Object { [Lab]::Existe($_) }).Count
Save-Ensayo '3-claves-enteras' 16
