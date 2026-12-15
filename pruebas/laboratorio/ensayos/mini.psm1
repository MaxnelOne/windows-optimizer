# Lo minimo de las dos fases del ADR 0007, para los ensayos 6 y 7: respaldar todo, cambiar, anotar,
# revertir y recuperarse de un corte. NO es el motor ni escribe el formato del contrato. Solo ASCII.
#
# En cada paso llama a $script:AlPaso con el nombre del paso: ahi el ensayo llena el disco o mata el proceso.
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\comun.psm1" -Force
Assert-Laboratorio
$script:AlPaso = { }
$script:Base = 'HKLM\SOFTWARE\OptLab7'
$utf8 = New-Object Text.UTF8Encoding($false)
function Set-AlPaso([scriptblock]$b) { $script:AlPaso = $b }
function Invoke-Paso([string]$n) { & $script:AlPaso $n }

# Estado inicial: valores comunes, raros, ausentes y claves que no existen. Devuelve el plan.
function New-Plan([int]$n = 4) {
    Assert-Laboratorio
    $b = $script:Base
    [void][Lab]::BorrarArbol($b); [void][Lab]::CrearClave("$b\Existe", $null, 0)
    $plan = @()
    for ($i = 0; $i -lt $n; $i++) {
        switch ($i % 4) {
            0 { [void][Lab]::EscribirValor("$b\Existe", "v$i", 4, [byte[]](1, 0, 0, 0), 255); $k = "$b\Existe" }
            1 { $k = "$b\Nueva\Honda" }
            2 { [void][Lab]::EscribirValor("$b\Existe", "v$i", 1, [byte[]](0x41, 0, 0x42, 0), 255); $k = "$b\Existe" }
            3 { $k = "$b\Nueva\Honda" }
        }
        $plan += @{ ruta = $k; nombre = "v$i"; datos = '07000000' }
    }
    $plan
}
# -Comparar: relee el temporal antes de darle el nombre final, como pide la fase 1.
function Save-Json([string]$dir, $r, [switch]$Comparar) {
    $t = "$dir\respaldo.json.tmp"; $b = $utf8.GetBytes((ConvertTo-Json -InputObject $r -Depth 6))
    $f = New-Object IO.FileStream($t, 'Create', 'Write', 'None')
    try {
        $mitad = [int]($b.Length / 2); $f.Write($b, 0, $mitad); $f.Flush($false); Invoke-Paso 'temporal-a-medias'
        $f.Write($b, $mitad, $b.Length - $mitad); $f.Flush($false); Invoke-Paso 'temporal-escrito'
        $f.Flush($true)
    }
    catch { $f.Dispose(); try { [IO.File]::Delete($t) } catch { }; throw }
    finally { $f.Dispose() }
    Invoke-Paso 'temporal-volcado'
    if ($Comparar) {
        if ([Convert]::ToBase64String([IO.File]::ReadAllBytes($t)) -cne [Convert]::ToBase64String($b)) { throw 'lo releido no coincide' }
        Invoke-Paso 'temporal-comparado'
    }
    $e = [Lab]::Reemplazar($t, "$dir\respaldo.json"); if ($e) { throw (New-Object ComponentModel.Win32Exception($e)) }
    Invoke-Paso 'reemplazado'
}
function Read-Json([string]$dir) { $utf8.GetString([IO.File]::ReadAllBytes("$dir\respaldo.json")) | ConvertFrom-Json }
function New-Reserva([string]$dir, [long]$bytes) {
    $g = [Security.Cryptography.RandomNumberGenerator]::Create(); $b = New-Object byte[] $bytes; $g.GetBytes($b)
    $f = New-Object IO.FileStream("$dir\reserva.bin", 'Create', 'Write', 'None')
    try { $m = [int]($bytes / 2); $f.Write($b, 0, $m); $f.Flush($true); Invoke-Paso 'reserva-a-medias'; $f.Write($b, $m, $bytes - $m); $f.Flush($true) } finally { $f.Dispose() }
    Invoke-Paso 'reserva-lista'
}
# Las cuentas del ADR 0007. $largos: por cada entrada, la suma de los largos de las rutas que puede crear.
function Get-Bytes($r) { $utf8.GetByteCount((ConvertTo-Json -InputObject $r -Depth 6)) }
function Get-Largos($r) {
    foreach ($e in $r.entradas) { $s = 0; $k = $e.ruta; while ($k.Length -gt $e.ancestro.Length) { $s += $k.Length; $k = $k.Substring(0, $k.LastIndexOf('\')) }; $s }
}
function Get-Maximo([long]$bytes, [int[]]$largos) { $s = 0; foreach ($l in $largos) { $s += 8192 + 6 * $l }; $bytes + $s }
function Get-Necesario([long]$maximo) { 3 * $maximo + 16MB }
# D-15: lo de aplicar y, con el respaldo ya escrito, lo de revertir todo
function Get-NecesarioAplicar([long]$bytes, [int[]]$largos) {
    $escrito = $bytes + 8192 * $largos.Count
    $escrito + 16MB + (Get-Necesario (Get-Maximo $escrito $largos))
}

function Get-Previo($p) {
    $e = [ordered]@{ ruta = $p.ruta; nombre = $p.nombre; nuevo = $p.datos; clave_existia = [Lab]::Existe($p.ruta); ancestro = $null; valor_existia = $false; tipo = 0; datos = ''; resultado = 'pendiente'; reversion = '' }
    $a = $p.ruta; while (-not [Lab]::Existe($a)) { $a = $a.Substring(0, $a.LastIndexOf('\')) }; $e.ancestro = $a
    $v = [Lab]::LeerValor($p.ruta, $p.nombre); if (-not $v.Error) { $e.valor_existia = $true; $e.tipo = $v.Tipo; $e.datos = ConvertTo-Hex $v.Datos }
    $e
}
# Guarda; si no hay lugar, gasta la reserva. Devuelve si se pudo, y si hubo que gastarla.
function Save-ConReserva([string]$dir, $r) {
    try { Save-Json $dir $r; return 'bien' } catch { }
    if (-not [IO.File]::Exists("$dir\reserva.bin")) { return 'no' }
    [IO.File]::Delete("$dir\reserva.bin"); Invoke-Paso 'reserva-gastada'
    try { Save-Json $dir $r; 'con la reserva' } catch { 'no' }
}

# Aplica el plan. Devuelve { resultado, necesario }
function Invoke-Aplicar([string]$dir, $plan) {
    Assert-Laboratorio
    $r = [ordered]@{ version = 1; estado = 'en_curso'; entradas = @($plan | ForEach-Object { Get-Previo $_ }) }
    $largos = @(Get-Largos $r); $bytes = Get-Bytes $r; $max = $bytes + 8192 * $largos.Count; $nec = Get-NecesarioAplicar $bytes $largos
    if ([Lab]::Libre([IO.Path]::GetDirectoryName($dir)) -lt $nec) { return @{ resultado = 'no empezo: falta lugar'; necesario = $nec; maximo = $max } }
    try {
        [void][IO.Directory]::CreateDirectory($dir); Invoke-Paso 'carpeta-creada'
        New-Reserva $dir $max
        Save-Json $dir $r -Comparar
    }
    catch { if ([IO.Directory]::Exists($dir)) { [IO.Directory]::Delete($dir, $true) }; return @{ resultado = 'no empezo: no se pudo respaldar'; necesario = $nec } }
    Invoke-Paso 'respaldo-listo'
    $n = 0
    foreach ($e in $r.entradas) {
        $n++; Invoke-Paso "antes-de-escribir-$n"
        [void][Lab]::CrearClave($e.ruta, $null, 0); Invoke-Paso "clave-creada-$n"
        $x = [Lab]::EscribirValor($e.ruta, $e.nombre, 4, (ConvertFrom-Hex $e.nuevo), 255); Invoke-Paso "escrito-$n"
        $e.resultado = 'aplicado'; if ($x) { $e.resultado = 'fallido' }
        $g = Save-ConReserva $dir $r
        if ($g -ne 'bien') {
            if ($g -eq 'con la reserva') {
                $r.entradas | Where-Object { $_.resultado -eq 'pendiente' } | ForEach-Object { $_.resultado = 'omitido' }; $r.estado = 'incompleto'
                try { Save-Json $dir $r } catch { $g = 'no' }
            }
            return @{ resultado = "se freno en la entrada $n, guardado: $g"; necesario = $nec }
        }
        Invoke-Paso "anotado-$n"
    }
    $r.estado = 'completo'; $null = Save-ConReserva $dir $r; Invoke-Paso 'completo'
    [IO.File]::Delete("$dir\reserva.bin"); Invoke-Paso 'reserva-borrada'
    @{ resultado = 'completo'; necesario = $nec; maximo = $max }
}
# Como esta un archivo: falta, entero, cortado o ilegible. Cortado = se leyo y el JSON no esta completo.
# Ilegible = no se pudo leer, o es un JSON completo que no cumple el formato o es de otra version.
function Get-Archivo([string]$f) {
    # File.Exists dice que no tambien cuando no tiene permiso: se mira la lista de la carpeta
    if (@([IO.Directory]::GetFileSystemEntries([IO.Path]::GetDirectoryName($f))) -notcontains $f) { return @{ como = 'falta' } }
    try { $b = [IO.File]::ReadAllBytes($f) } catch { return @{ como = 'ilegible' } }
    # ConvertFrom-Json da $null con un archivo vacio, con el texto null y, en PowerShell 7, tambien con []. Por eso lo
    # vacio se mira antes: un $null despues de convertir es un JSON completo que no es un respaldo
    $t = $utf8.GetString($b); if (-not $t.Trim(" `t`r`n`0".ToCharArray())) { return @{ como = 'cortado' } }
    try { $r = $t | ConvertFrom-Json } catch { return @{ como = 'cortado' } }
    if ($null -eq $r) { return @{ como = 'ilegible' } }
    if ($r.version -ne 1 -or $r.estado -notin 'en_curso', 'completo', 'incompleto' -or -not $r.entradas) { return @{ como = 'ilegible' } }
    @{ como = 'entero'; r = $r }
}
# Al abrir despues de un corte (ADR 0007, "Que se hace al abrir"). No escribe en el registro.
# Devuelve que habia en la carpeta, que se hizo y el estado que tenia el respaldo.
function Invoke-Recuperar([string]$dir) {
    Assert-Laboratorio
    if (-not [IO.Directory]::Exists($dir)) { return @{ quedo = 'nada'; hizo = 'nada'; estado = '' } }
    try { $hay = @([IO.Directory]::GetFileSystemEntries($dir) | ForEach-Object { [IO.Path]::GetFileName($_) } | Sort-Object) }
    catch { return @{ quedo = 'no se puede listar'; hizo = 'se saltea'; estado = '' } }
    $quedo = $hay -join ' + '; if (-not $quedo) { $quedo = 'carpeta vacia' }
    $final = "$dir\respaldo.json"; $tmp = "$final.tmp"; $hizo = 'se usa'
    $a = Get-Archivo $final
    if ($a.como -eq 'falta') {
        $a = Get-Archivo $tmp
        if ($a.como -eq 'ilegible') { return @{ quedo = $quedo; hizo = 'se saltea'; estado = '' } }
        if ($a.como -ne 'entero') {
            if (@($hay | Where-Object { $_ -notin 'reserva.bin', 'respaldo.json.tmp' })) { return @{ quedo = $quedo; hizo = 'se saltea'; estado = '' } }
            foreach ($f in $hay) { [IO.File]::Delete("$dir\$f") }; [IO.Directory]::Delete($dir)
            return @{ quedo = $quedo; hizo = 'se borra la carpeta'; estado = '' }
        }
        $e = [Lab]::Reemplazar($tmp, $final); if ($e) { throw (New-Object ComponentModel.Win32Exception($e)) }
        $hizo = 'se recupera el temporal'
    }
    # Un respaldo.json danado no es un corte: el reemplazo lo deja siempre entero
    elseif ($a.como -ne 'entero') { return @{ quedo = $quedo; hizo = 'se saltea'; estado = '' } }
    $r = $a.r; [IO.File]::Delete($tmp); $estado = $r.estado
    if ($estado -eq 'en_curso') {
        foreach ($e in $r.entradas) { if ($e.resultado -eq 'pendiente') { $v = [Lab]::LeerValor($e.ruta, $e.nombre); $e.resultado = 'fallido'; if ((Format-Valor $v) -ceq "4:$($e.nuevo)") { $e.resultado = 'aplicado' } } }
        $r.estado = 'incompleto'; Save-Json $dir $r
    }
    [IO.File]::Delete("$dir\reserva.bin")
    @{ quedo = $quedo; hizo = $hizo; estado = $estado }
}
# Revierte en orden inverso, anotando cada intento. Se puede repetir.
function Invoke-Revertir([string]$dir) {
    Assert-Laboratorio
    $r = Read-Json $dir
    $max = Get-Maximo (Get-Bytes $r) @(Get-Largos $r)
    if ([Lab]::Libre([IO.Path]::GetDirectoryName($dir)) -lt (Get-Necesario $max)) { return 'no empezo: falta lugar' }
    New-Reserva $dir $max
    $es = @($r.entradas)
    for ($i = $es.Count - 1; $i -ge 0; $i--) {
        $e = $es[$i]; $n = $i + 1
        if ($e.resultado -notin 'aplicado', 'fallido' -or $e.reversion -eq 'revertido') { continue }
        Invoke-Paso "rev-antes-$n"
        if ($e.valor_existia) { $x = [Lab]::EscribirValor($e.ruta, $e.nombre, [uint32]$e.tipo, (ConvertFrom-Hex $e.datos), 255) }
        else { $x = [Lab]::BorrarValor($e.ruta, $e.nombre); if ($x -eq 2) { $x = 0 } }
        if ($x) { throw "no se pudo reponer ${n}: $x" }
        Invoke-Paso "rev-valor-$n"
        # De abajo hacia arriba, solo las claves que creamos y estan vacias
        $k = $e.ruta
        while ($k.Length -gt $e.ancestro.Length) { if ([Lab]::Existe($k)) { if (-not [Lab]::Vacia($k)) { break }; [void][Lab]::BorrarSinSeguir($k) }; $k = $k.Substring(0, $k.LastIndexOf('\')) }
        Invoke-Paso "rev-claves-$n"
        $e.reversion = 'revertido'
        if ((Save-ConReserva $dir $r) -eq 'no') { return "se freno en la entrada $n" }
        Invoke-Paso "rev-anotado-$n"
    }
    [IO.File]::Delete("$dir\reserva.bin"); 'revertido'
}
Export-ModuleMember -Function Set-AlPaso, New-Plan, Save-Json, Read-Json, Invoke-Aplicar, Invoke-Recuperar, Invoke-Revertir, Get-Necesario, Get-NecesarioAplicar
