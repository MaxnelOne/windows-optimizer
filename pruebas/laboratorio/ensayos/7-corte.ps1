# Ensayo 7: matar el proceso en cada paso y comprobar que siempre se puede volver al estado inicial.
# Solo ASCII. Sin parametros es el ensayo; con -Hijo es el proceso que se mata.
param([string]$Hijo, [string]$Dir, [string]$Paso)
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\mini.psm1" -Force
Import-Module "$PSScriptRoot\comun.psm1"
Assert-Laboratorio
$e7 = 'C:\OptLab\e7'; $base = 'HKLM\SOFTWARE\OptLab7'; $mutex = 'Global\OptLabSesion7'

if ($Hijo) {
    # Al llegar al paso avisa y se queda quieto, para que lo maten justo ahi. "nombre@2" = la segunda vez
    $global:cual, $v = $Paso -split '@'; $global:falta = 1; if ($v) { $global:falta = [int]$v }
    function global:Send-Aviso([string]$t) { [IO.File]::WriteAllText("$e7\aviso.tmp", $t); [IO.File]::Move("$e7\aviso.tmp", "$e7\aviso.txt") }
    Set-AlPaso { param($n) if ($n -ceq $global:cual) { $global:falta--; if (-not $global:falta) { [IO.File]::WriteAllText('C:\OptLab\e7\aviso.tmp', 'en el paso'); [IO.File]::Move('C:\OptLab\e7\aviso.tmp', 'C:\OptLab\e7\aviso.txt'); Start-Sleep 600 } } }
    switch ($Hijo) {
        'aplicar' { $plan = Import-Clixml "$e7\plan.xml"; $null = Invoke-Aplicar $Dir $plan }
        'revertir' { $null = Invoke-Revertir $Dir }
        'guardar' { Send-Aviso 'listo'; for ($i = 0; ; $i++) { Save-Json $Dir ([ordered]@{ n = $i; relleno = ("$i," * 20000); fin = $i }) } }
        'mutex' { $m = New-Object Threading.Mutex($false, $mutex); [void]$m.WaitOne(0); Send-Aviso 'listo'; Start-Sleep 600 }
    }
    Send-Aviso 'termino sin llegar al paso'; exit 0
}

[void][IO.Directory]::CreateDirectory($e7)
$ps = [Diagnostics.Process]::GetCurrentProcess().MainModule.FileName  # el mismo motor: 5.1 o 7
# Lanza el hijo, espera su aviso y lo mata. Devuelve lo que aviso.
function Stop-EnPaso([string]$que, [string]$dir, [string]$paso, [int]$msExtra = 0) {
    [IO.File]::Delete("$e7\aviso.txt")
    $p = Start-Process $ps -PassThru -WindowStyle Hidden -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`" -Hijo $que -Dir $dir -Paso `"$paso`""
    while (-not [IO.File]::Exists("$e7\aviso.txt")) { if ($p.HasExited) { return 'el hijo se cayo' }; Start-Sleep -Milliseconds 30 }
    if ($msExtra) { Start-Sleep -Milliseconds $msExtra }
    if (-not $p.HasExited) { $p.Kill() }; $p.WaitForExit()
    [IO.File]::ReadAllText("$e7\aviso.txt")
}
# --- Aplicar, cortado en cada paso
$pasos = @('carpeta-creada', 'reserva-a-medias', 'reserva-lista', 'temporal-a-medias', 'temporal-escrito', 'temporal-volcado', 'temporal-comparado', 'reemplazado', 'respaldo-listo')
foreach ($n in 1, 2, 4) {
    # El primer guardado es el de la fase 1: el que anota la entrada n es el n + 1
    $pasos += "antes-de-escribir-$n", "clave-creada-$n", "escrito-$n", "temporal-a-medias@$($n + 1)", "temporal-volcado@$($n + 1)", "anotado-$n"
}
$pasos += 'temporal-volcado@6', 'completo', 'reserva-borrada'
$quedo = [ordered]@{}
foreach ($paso in $pasos) {
    $dir = "$e7\sesion"; if ([IO.Directory]::Exists($dir)) { [IO.Directory]::Delete($dir, $true) }
    $plan = New-Plan 4; $inicio = [Lab]::Foto($base, $true); $plan | Export-Clixml "$e7\plan.xml"
    $av = Stop-EnPaso 'aplicar' $dir $paso
    $r = Invoke-Recuperar $dir; $quedo[$paso] = "$($r.quedo); $($r.hizo); $($r.estado)"
    # Antes del primer cambio de nombre: si el temporal esta entero se recupera; si no, se borra la carpeta
    $espera = 'se usa; revertido'
    if ($paso -in 'carpeta-creada', 'reserva-a-medias', 'reserva-lista', 'temporal-a-medias') { $espera = 'se borra la carpeta; sin respaldo' }
    if ($paso -in 'temporal-escrito', 'temporal-volcado', 'temporal-comparado') { $espera = 'se recupera el temporal; revertido' }
    $rev = 'sin respaldo'; if ($r.estado) { $rev = Invoke-Revertir $dir }
    Add-Caso "aplicar cortado en $paso" "en el paso; $espera; identica" "$av; $($r.hizo); $rev; $(Compare-Foto $inicio ([Lab]::Foto($base, $true)))"
}
Add-Dato 'que queda en la carpeta despues de cada corte al aplicar' $quedo

# --- Revertir, cortado en cada paso y despues repetido
$pasos = @('reserva-a-medias', 'reserva-lista'); foreach ($n in 4, 2, 1) { $pasos += "rev-antes-$n", "rev-valor-$n", "rev-claves-$n", "rev-anotado-$n" }; $pasos += 'temporal-a-medias', 'temporal-volcado@2'
$quedo = [ordered]@{}
foreach ($paso in $pasos) {
    $dir = "$e7\sesion"; if ([IO.Directory]::Exists($dir)) { [IO.Directory]::Delete($dir, $true) }
    $plan = New-Plan 4; $inicio = [Lab]::Foto($base, $true); [void](Invoke-Aplicar $dir $plan)
    $av = Stop-EnPaso 'revertir' $dir $paso
    $r = Invoke-Recuperar $dir; $quedo[$paso] = "$($r.quedo); $($r.hizo); $($r.estado)"
    $rev = Invoke-Revertir $dir
    Add-Caso "revertir cortado en $paso, y repetido" 'en el paso; revertido; identica' "$av; $rev; $(Compare-Foto $inicio ([Lab]::Foto($base, $true)))"
}
Add-Dato 'que queda en la carpeta despues de cada corte al revertir' $quedo

# --- Falta respaldo.json y quedo el temporal: un corte de luz que perdio el cambio de nombre. Se arma a mano
# el estado del disco, porque matar el proceso no lo produce.
function Get-Archivos([string]$d) { if (-not [IO.Directory]::Exists($d)) { return 'sin carpeta' }; (@(Get-ChildItem -LiteralPath $d -Force | Sort-Object Name | ForEach-Object { "$($_.Name)=$($_.Length)" }) -join ' ') }
$armados = @(
    # nombre, paso del corte, que se arma, que se espera que haga, estado que tenia
    @('temporal entero, en_curso, con 2 cambios hechos', 'anotado-2', 'sin-nombre', 'se recupera el temporal', 'en_curso'),
    @('temporal entero, en_curso, con un cambio sin anotar', 'escrito-2', 'sin-nombre', 'se recupera el temporal', 'en_curso'),
    @('temporal entero, completo, con la reserva', 'completo', 'sin-nombre', 'se recupera el temporal', 'completo'),
    @('temporal entero, completo, sin la reserva', 'reserva-borrada', 'sin-nombre', 'se recupera el temporal', 'completo'),
    @('temporal entero y un archivo ajeno', 'anotado-2', 'sin-nombre ajeno', 'se recupera el temporal', 'en_curso'),
    @('temporal que otro programa tiene bloqueado', 'anotado-2', 'sin-nombre bloqueado', 'se saltea', ''),
    @('temporal sin permiso de lectura', 'anotado-2', 'sin-nombre sin-permiso', 'se saltea', ''),
    @('temporal de una version mas nueva', 'anotado-2', 'sin-nombre version', 'se saltea', ''),
    @('respaldo.json danado y temporal entero', 'anotado-2', 'danado', 'se saltea', ''),
    @('respaldo.json bloqueado', 'anotado-2', 'bloqueado', 'se saltea', ''),
    @('temporal cortado, sin cambios', 'temporal-a-medias', '', 'se borra la carpeta', ''),
    @('temporal de 0 bytes, sin cambios', 'temporal-a-medias', 'vacio', 'se borra la carpeta', ''),
    @('temporal lleno de ceros, sin cambios', 'temporal-a-medias', 'ceros', 'se borra la carpeta', ''),
    @('temporal con el texto null', 'anotado-2', 'sin-nombre texto:null', 'se saltea', ''),
    @('temporal con una lista vacia', 'anotado-2', 'sin-nombre texto:[]', 'se saltea', ''),
    @('temporal con un objeto vacio', 'anotado-2', 'sin-nombre texto:{}', 'se saltea', ''),
    @('respaldo.json con el texto null', 'anotado-2', 'texto:null', 'se saltea', ''),
    @('carpeta que no se puede listar, con respaldo', 'anotado-2', 'sin-lista', 'se saltea', ''),
    @('carpeta que no se puede listar, con el temporal cortado', 'temporal-a-medias', 'sin-lista', 'se saltea', ''),
    @('temporal cortado y un archivo ajeno', 'temporal-a-medias', 'ajeno', 'se saltea', '')
)
foreach ($x in $armados) {
    $dir = "$e7\sesion"; if ([IO.Directory]::Exists($dir)) { [IO.Directory]::Delete($dir, $true) }
    $plan = New-Plan 4; $inicio = [Lab]::Foto($base, $true); $plan | Export-Clixml "$e7\plan.xml"
    $av = Stop-EnPaso 'aplicar' $dir $x[1]; $que = $x[2] -split ' '
    $final = "$dir\respaldo.json"; $tmp = "$final.tmp"; $f = $null; $acl = $null
    if ($que -contains 'sin-nombre') { [IO.File]::Delete($tmp); [IO.File]::Move($final, $tmp) }
    if ($que -contains 'ajeno') { [IO.File]::WriteAllText("$dir\ajeno.txt", 'x') }
    if ($que -contains 'version') { [IO.File]::WriteAllText($tmp, ([IO.File]::ReadAllText($tmp) -replace '("version":\s*)1', '${1}2')) }
    if ($que -contains 'danado') { [IO.File]::Copy($final, $tmp, $true); $t = [IO.File]::ReadAllText($final); [IO.File]::WriteAllText($final, $t.Substring(0, [int]($t.Length / 2))) }
    if ($que -contains 'vacio') { [IO.File]::WriteAllBytes($tmp, (New-Object byte[] 0)) }
    if ($que -contains 'ceros') { [IO.File]::WriteAllBytes($tmp, (New-Object byte[] 4096)) }
    $hay = $(if ($que -contains 'sin-nombre') { $tmp } else { $final })
    foreach ($q in $que) { if ($q -like 'texto:*') { [IO.File]::WriteAllText($hay, $q.Substring(6)) } }
    $antes = Get-Archivos $dir; $reg = [Lab]::Foto($base, $true)
    if ($que -contains 'bloqueado') { $f = New-Object IO.FileStream($hay, 'Open', 'Read', 'None') }
    if ($que -contains 'sin-permiso') { & icacls.exe $hay /deny '*S-1-1-0:(RD)' | Out-Null }
    if ($que -contains 'sin-lista') {
        # Sin el privilegio de copia de seguridad, que comun.psm1 activa y podria dejar listar igual
        & icacls.exe $dir /deny '*S-1-1-0:(RD)' | Out-Null; [void][Lab]::Privilegio('SeBackupPrivilege', $false)
        try { [void][IO.Directory]::GetFileSystemEntries($dir); $av += ' PERO SE PUDO LISTAR' } catch { }
    }
    $r = Invoke-Recuperar $dir
    if ($que -contains 'sin-lista') { [void][Lab]::Privilegio('SeBackupPrivilege', $true); & icacls.exe $dir /remove:d '*S-1-1-0' | Out-Null }
    if ($f) { $f.Dispose() }; if ($que -contains 'sin-permiso') { & icacls.exe $hay /remove:d '*S-1-1-0' | Out-Null }
    $toco = $(if ($reg -ceq [Lab]::Foto($base, $true)) { 'abrir no toca el registro' } else { 'ABRIR TOCO EL REGISTRO' })
    $espera = "en el paso; $($x[3]); $($x[4]); abrir no toca el registro"; $dio = "$av; $($r.hizo); $($r.estado); $toco"
    switch ($x[3]) {
        'se saltea' { $espera += '; no borra ni cambia nada'; $dio += $(if ($antes -ceq (Get-Archivos $dir)) { '; no borra ni cambia nada' } else { "; CAMBIO: $(Get-Archivos $dir)" }) }
        'se borra la carpeta' { $espera += '; sin carpeta; identica'; $dio += "; $(Get-Archivos $dir); $(Compare-Foto $inicio $reg)" }
        default {
            $espera += "; con cambios hechos True; revertido; identica"
            $dio += "; con cambios hechos $($inicio -cne $reg); $(Invoke-Revertir $dir); $(Compare-Foto $inicio ([Lab]::Foto($base, $true)))"
            if ($que -contains 'ajeno') { $espera += '; el ajeno sigue True'; $dio += "; el ajeno sigue $([IO.File]::Exists("$dir\ajeno.txt"))" }
        }
    }
    Add-Caso "al abrir: $($x[0])" $espera $dio
    # Lo que se salteo por bloqueo o permiso no se perdio: cuando se puede leer, se recupera
    if ($x[1] -eq 'anotado-2' -and @($que | Where-Object { $_ -in 'bloqueado', 'sin-permiso', 'sin-lista' })) {
        $r = Invoke-Recuperar $dir
        Add-Caso "al abrir otra vez, ya legible: $($x[0])" 'en_curso; revertido; identica' "$($r.estado); $(Invoke-Revertir $dir); $(Compare-Foto $inicio ([Lab]::Foto($base, $true)))"
    }
}

# --- Cortes al azar mientras reemplaza el archivo sin parar
$enteros = 0; $azar = New-Object Random 11; $conTmp = 0; $dir = "$e7\azar"; [void][IO.Directory]::CreateDirectory($dir)
for ($i = 0; $i -lt 25; $i++) {
    [void](Stop-EnPaso 'guardar' $dir 'ninguno' ($azar.Next(20, 400)))
    try { $j = Read-Json $dir; if ($j.n -eq $j.fin -and $j.relleno -ceq ("$($j.n)," * 20000)) { $enteros++ } } catch { }
    if ([IO.File]::Exists("$dir\respaldo.json.tmp")) { $conTmp++ }
}
Add-Caso '25 cortes al azar durante reemplazos continuos: respaldos enteros' 25 $enteros
Add-Medida 'de esos, dejaron un temporal' $conTmp

# --- El mutex despues de un corte
[void](Stop-EnPaso 'mutex' 'x' 'ninguno')
$nuevo = $false; $m = New-Object Threading.Mutex($false, $mutex, [ref]$nuevo)
$como = 'se toma sin aviso de abandono'; try { if (-not $m.WaitOne(0)) { $como = 'ocupado' } } catch { $como = 'se toma con aviso de abandono' }
Add-Dato 'mutex, si quien lo tenia muere y nadie mas lo tenia abierto' "$como (se creo de nuevo: $nuevo)"
$m.ReleaseMutex()
[void](Stop-EnPaso 'mutex' 'x' 'ninguno')
$como = 'se toma sin aviso de abandono'; try { if (-not $m.WaitOne(0)) { $como = 'ocupado' } } catch { $como = 'se toma con aviso de abandono' }
Add-Dato 'mutex, si otro programa tambien lo tenia abierto' $como
$m.Dispose()
# Una cuenta comun crea el mutex antes que el programa
$comun = New-CuentaLab -Nombre 'OptLabComun7'; $d = 'C:\OptLab\e7c'; [void][IO.Directory]::CreateDirectory($d); & icacls.exe $d /grant '*S-1-5-32-545:(OI)(CI)M' | Out-Null
[IO.File]::WriteAllText("$d\m.ps1", "`$m = New-Object Threading.Mutex(`$true, 'Global\OptLabOcupado'); [IO.File]::WriteAllText('$d\listo.txt', 'x'); while (-not [IO.File]::Exists('$d\fin.txt')) { Start-Sleep -Milliseconds 100 }")
$t = Start-ComoCuenta $comun $ps "-NoProfile -ExecutionPolicy Bypass -File $d\m.ps1"
while (-not [IO.File]::Exists("$d\listo.txt")) { Start-Sleep -Milliseconds 100 }
try { $m = New-Object Threading.Mutex($false, 'Global\OptLabOcupado'); $como = $(if ($m.WaitOne(0)) { 'lo toma' } else { 'ocupado' }) } catch { $como = "acceso denegado ($($_.Exception.InnerException.GetType().Name))" }
Add-Dato 'mutex creado antes por una cuenta comun: el administrador elevado' $como
[IO.File]::WriteAllText("$d\fin.txt", 'x'); [void](Wait-ComoCuenta $t 60)

Add-Dato 'corte de luz real' 'NO PROBADO: en Sandbox no se puede, porque la VM se destruye'
[void][Lab]::BorrarArbol($base)
Save-Ensayo '7-corte' 71
