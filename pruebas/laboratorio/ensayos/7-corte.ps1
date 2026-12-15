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
$ps = "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"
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
$pasos = @('carpeta-creada', 'reserva-a-medias', 'reserva-lista', 'temporal-a-medias', 'temporal-escrito', 'temporal-volcado', 'reemplazado', 'respaldo-listo')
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
    $r = Invoke-Recuperar $dir; $quedo[$paso] = "$($r.quedo); respaldo: $($r.respaldo)"
    $rev = 'sin respaldo'; if ($r.respaldo -notin 'no habia', 'ILEGIBLE') { $rev = Invoke-Revertir $dir }
    Add-Caso "aplicar cortado en $paso" 'en el paso; identica' "$av; $(Compare-Foto $inicio ([Lab]::Foto($base, $true)))$(if ($r.respaldo -eq 'ILEGIBLE') { ' RESPALDO ILEGIBLE' })"
}
Add-Dato 'que queda en la carpeta despues de cada corte al aplicar' $quedo

# --- Revertir, cortado en cada paso y despues repetido
$pasos = @('reserva-a-medias', 'reserva-lista'); foreach ($n in 4, 2, 1) { $pasos += "rev-antes-$n", "rev-valor-$n", "rev-claves-$n", "rev-anotado-$n" }; $pasos += 'temporal-a-medias', 'temporal-volcado@2'
$quedo = [ordered]@{}
foreach ($paso in $pasos) {
    $dir = "$e7\sesion"; if ([IO.Directory]::Exists($dir)) { [IO.Directory]::Delete($dir, $true) }
    $plan = New-Plan 4; $inicio = [Lab]::Foto($base, $true); [void](Invoke-Aplicar $dir $plan)
    $av = Stop-EnPaso 'revertir' $dir $paso
    $r = Invoke-Recuperar $dir; $quedo[$paso] = "$($r.quedo); respaldo: $($r.respaldo)"
    $rev = Invoke-Revertir $dir
    Add-Caso "revertir cortado en $paso, y repetido" 'en el paso; revertido; identica' "$av; $rev; $(Compare-Foto $inicio ([Lab]::Foto($base, $true)))"
}
Add-Dato 'que queda en la carpeta despues de cada corte al revertir' $quedo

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
Save-Ensayo '7-corte'
