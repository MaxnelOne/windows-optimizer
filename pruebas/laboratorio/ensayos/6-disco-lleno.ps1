# Ensayo 6: escribir, volcar, reemplazar y reservar con el disco casi lleno (P-17, D-10). Solo ASCII.
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\mini.psm1" -Force
Import-Module "$PSScriptRoot\comun.psm1"
Assert-Laboratorio
$dp = "$env:SystemRoot\System32\diskpart.exe"
[void][IO.Directory]::CreateDirectory('C:\OptLab\e6')
[IO.File]::WriteAllLines('C:\OptLab\e6\crear.txt', [string[]]@('create vdisk file=C:\OptLab\e6\chico.vhdx maximum=128 type=fixed', 'attach vdisk', 'create partition primary', 'format fs=ntfs quick label=OPTLAB', 'assign letter=V'))
$s = & $dp /s 'C:\OptLab\e6\crear.txt' | Out-String
$r = [Diagnostics.Stopwatch]::StartNew(); while (-not (Test-Path 'V:\') -and $r.Elapsed.TotalSeconds -lt 20) { Start-Sleep -Milliseconds 250 }
if (-not (Test-Path 'V:\')) { throw "la VM no deja montar un volumen virtual: $s" }
Add-Dato 'volumen' "virtual de 128 MiB, $((New-Object IO.DriveInfo 'V').DriveFormat), dentro de la VM"

$base = 'HKLM\SOFTWARE\OptLab7'
# Deja exactamente esos bytes libres (redondeado a 4 KiB), con un archivo de relleno
function Set-Libre([long]$libre) {
    if ([IO.File]::Exists('V:\relleno.bin')) { [IO.File]::Delete('V:\relleno.bin') }
    $f = New-Object IO.FileStream('V:\relleno.bin', 'Create')
    try {
        $f.SetLength([Math]::Max(0, [Math]::Floor(([Lab]::Libre('V:\') - $libre) / 4096) * 4096))
        for ($i = 0; $i -lt 6; $i++) { $d = [Lab]::Libre('V:\') - $libre; if ([Math]::Abs($d) -lt 4096) { break }; $f.SetLength($f.Length + [Math]::Floor($d / 4096) * 4096) }
    }
    finally { $f.Dispose() }
}
# Ocupa hasta el ultimo byte, como otro programa
function Set-Lleno {
    $f = New-Object IO.FileStream("V:\otro-$([guid]::NewGuid().ToString('N')).bin", 'Create'); $t = 8MB
    try { while ($t -ge 512) { try { $f.SetLength($f.Length + $t) } catch { $t = [Math]::Floor($t / 2) } } } finally { $f.Dispose() }
    # Los archivos muy chicos entran en la tabla del volumen: se llena tambien eso
    for ($i = 0; $i -lt 2000; $i++) { try { [IO.File]::WriteAllBytes("V:\chico-$i.bin", (New-Object byte[] 600)) } catch { break } }
}
function Clear-Volumen { Get-ChildItem 'V:\' -Force | Where-Object Name -NotIn 'System Volume Information', '$RECYCLE.BIN' | Remove-Item -Recurse -Force }

# 1. Con lugar de sobra, para saber cuanto hace falta
Clear-Volumen; $plan = New-Plan 20; $inicio = [Lab]::Foto($base, $true)
$a = Invoke-Aplicar 'V:\s1' $plan; $nec = $a.necesario
Add-Caso 'con lugar: aplica' 'completo' $a.resultado
Add-Caso 'con lugar: cambio algo' $false ([Lab]::Foto($base, $true) -ceq $inicio)
Add-Caso 'con lugar: revierte' 'revertido' (Invoke-Revertir 'V:\s1')
Add-Caso 'el registro quedo como al principio' 'identica' (Compare-Foto $inicio ([Lab]::Foto($base, $true)))
Add-Dato 'bytes que pide la cuenta del ADR para 20 cambios' $nec

# 2. Con los bytes justos de D-15 se aplica y enseguida se revierte, sin liberar nada. Se mide el minimo libre
Add-Caso 'la cuenta de D-15 da lo mismo que el vector aplicar-alcanza-justo' 33710920 (Get-NecesarioAplicar 10000 @(100, 0))
Clear-Volumen; $plan = New-Plan 20; Set-Libre ($nec + 8192)
$alEmpezar = [Lab]::Libre('V:\')
$global:minimoLibre = [long]::MaxValue
$medir = { param($n) $l = [Lab]::Libre('V:\'); if ($l -lt $global:minimoLibre) { $global:minimoLibre = $l } }
Set-AlPaso $medir
$a = Invoke-Aplicar 'V:\s2' $plan; $minAplicar = $global:minimoLibre
Add-Caso 'con los bytes justos: aplica' 'completo' $a.resultado
$quedan = [Lab]::Libre('V:\'); $global:minimoLibre = [long]::MaxValue
Add-Caso 'con los bytes justos: revierte enseguida, sin liberar nada' 'revertido, identica' "$(Invoke-Revertir 'V:\s2'), $(Compare-Foto $inicio ([Lab]::Foto($base, $true)))"
Set-AlPaso { }
Add-Medida 'libres al empezar' $alEmpezar; Add-Medida 'minimo libre al aplicar' $minAplicar
Add-Medida 'libres antes de revertir' $quedan; Add-Medida 'minimo libre al revertir' $global:minimoLibre
Add-Caso 'los 16 MiB de margen quedan enteros, al aplicar y al revertir' 'True True' "$($minAplicar -ge 16MB) $($global:minimoLibre -ge 16MB)"
# La cuenta de antes de D-15: con esos bytes se aplicaba y despues no se podia revertir
$vieja = Get-Necesario $a.maximo
Clear-Volumen; $plan = New-Plan 20; Set-Libre ($vieja + 8192)
Add-Caso 'con los bytes de la cuenta anterior a D-15: no aplica' 'no empezo: falta lugar; identica' "$((Invoke-Aplicar 'V:\s2' $plan).resultado); $(Compare-Foto $inicio ([Lab]::Foto($base, $true)))"
Add-Dato 'bytes que pedia la cuenta anterior a D-15' $vieja

# 3. Falta un poco: no empieza y no toca nada
Clear-Volumen; $plan = New-Plan 20; Set-Libre ($nec - 8192); $antes = (Get-ChildItem 'V:\' -Force | ForEach-Object Name) -join '|'
$a = Invoke-Aplicar 'V:\s3' $plan
Add-Caso 'faltan 8 KiB: no aplica' 'no empezo: falta lugar' $a.resultado
Add-Caso 'faltan 8 KiB: ni el registro ni el disco cambian' 'identica True' "$(Compare-Foto $inicio ([Lab]::Foto($base, $true))) $($antes -ceq ((Get-ChildItem 'V:\' -Force | ForEach-Object Name) -join '|'))"

# 4. Otro programa llena el disco en cada momento de la fase 1: no se aplica nada
foreach ($paso in 'carpeta-creada', 'reserva-a-medias', 'reserva-lista', 'temporal-a-medias') {
    Clear-Volumen; $plan = New-Plan 20; $global:paso = $paso; $global:hecho = $false
    Set-AlPaso { param($n) if ($n -eq $global:paso -and -not $global:hecho) { $global:hecho = $true; Set-Lleno } }
    $a = Invoke-Aplicar 'V:\s4' $plan; Set-AlPaso { }
    Add-Caso "se llena en fase 1 ($paso)" 'no empezo: no se pudo respaldar; identica; carpeta borrada True' "$($a.resultado); $(Compare-Foto $inicio ([Lab]::Foto($base, $true))); carpeta borrada $(-not (Test-Path 'V:\s4'))"
}

# 5. Se llena en la fase 2: se frena, anota con la reserva, y sin lugar tampoco se revierte (D-10)
Clear-Volumen; $plan = New-Plan 20; $global:hecho = $false
Set-AlPaso { param($n) if ($n -eq 'antes-de-escribir-10') { Set-Lleno } }
$a = Invoke-Aplicar 'V:\s5' $plan; Set-AlPaso { }
Add-Caso 'se llena en la entrada 10: se frena y anota usando la reserva' 'se freno en la entrada 10, guardado: con la reserva' $a.resultado
$j = Read-Json 'V:\s5'
Add-Caso 'el respaldo quedo al dia' 'incompleto, aplicado 10, omitido 10' "$($j.estado), aplicado $(@($j.entradas | Where-Object resultado -eq 'aplicado').Count), omitido $(@($j.entradas | Where-Object resultado -eq 'omitido').Count)"
Set-Lleno; $f = [Lab]::Foto($base, $true)
Add-Caso 'con el disco lleno, la reversion no empieza' 'no empezo: falta lugar; identica' "$(Invoke-Revertir 'V:\s5'); $(Compare-Foto $f ([Lab]::Foto($base, $true)))"
Get-ChildItem 'V:\*.bin' | Remove-Item -Force
Add-Caso 'con lugar otra vez, revierte todo' 'revertido; identica' "$(Invoke-Revertir 'V:\s5'); $(Compare-Foto $inicio ([Lab]::Foto($base, $true)))"

# 6. Otro programa ocupa tambien lo que libera la reserva: queda el respaldo anterior, entero
Clear-Volumen; $plan = New-Plan 20
Set-AlPaso { param($n) if ($n -in 'antes-de-escribir-10', 'reserva-gastada') { Set-Lleno } }
$a = Invoke-Aplicar 'V:\s6' $plan; Set-AlPaso { }; $j = Read-Json 'V:\s6'
Add-Caso 'ni con la reserva: se frena y el respaldo anterior sigue entero' 'se freno en la entrada 10, guardado: no; en_curso; aplicado 9' "$($a.resultado); $($j.estado); aplicado $(@($j.entradas | Where-Object resultado -eq 'aplicado').Count)"
Get-ChildItem 'V:\*.bin' | Remove-Item -Force
$rec = Invoke-Recuperar 'V:\s6'
Add-Caso 'al volver a abrir se recupera y revierte' 'en_curso; revertido; identica' "$($rec.estado); $(Invoke-Revertir 'V:\s6'); $(Compare-Foto $inicio ([Lab]::Foto($base, $true)))"

# 7. La reserva: con que bytes aparta lugar de verdad, en una carpeta comprimida
Clear-Volumen; [void][IO.Directory]::CreateDirectory('V:\comp'); & compact.exe /c 'V:\comp' | Out-Null
$ceros = New-Object byte[] 1MB; $azar = New-Object byte[] 1MB; (New-Object Random 7).NextBytes($azar)
foreach ($x in @(@('ceros', $ceros), @('azar', $azar))) { $f = New-Object IO.FileStream("V:\comp\$($x[0]).bin", 'Create'); $f.Write($x[1], 0, 1MB); $f.Flush($true); $f.Dispose() }
Add-Dato 'carpeta comprimida: 1 MiB de ceros ocupa' ([Lab]::Ocupado('V:\comp\ceros.bin'))
Add-Caso 'carpeta comprimida: 1 MiB al azar ocupa 1 MiB' 1048576 ([Lab]::Ocupado('V:\comp\azar.bin'))

# 8. El lugar de la reserva queda disponible enseguida
$bien = 0
for ($i = 0; $i -lt 20; $i++) {
    Clear-Volumen; [IO.File]::WriteAllBytes('V:\reserva.bin', $azar); Set-Lleno
    [IO.File]::Delete('V:\reserva.bin')
    try { $f = New-Object IO.FileStream('V:\nuevo.bin', 'Create'); try { $f.Write($azar, 0, 1MB - 8192); $f.Flush($true) } finally { $f.Dispose() }; $bien++ } catch { }
}
Add-Caso 'borrar la reserva y escribir lo mismo (menos 8 KiB) enseguida, 20 veces' 20 $bien

[void][Lab]::BorrarArbol($base)
[IO.File]::WriteAllLines('C:\OptLab\e6\sacar.txt', [string[]]@('select vdisk file=C:\OptLab\e6\chico.vhdx', 'detach vdisk')); & $dp /s 'C:\OptLab\e6\sacar.txt' | Out-Null
Save-Ensayo '6-disco-lleno' 23
