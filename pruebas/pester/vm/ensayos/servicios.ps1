# Ensayo: cambiar el tipo de inicio de los servicios (T-016). ESCRIBE: fuera de la VM el control termina el proceso.
#   powershell -NoProfile -ExecutionPolicy Bypass -File pruebas\laboratorio\laboratorio.ps1 -Script pruebas\pester\vm\ensayos\servicios.ps1 -Incluir pruebas\pester\vm\ensayos -TiempoLimite 1500
param([int]$Espera = 180)
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\comun.psm1" -Force
Import-Module "$PSScriptRoot\..\..\..\laboratorio\vm\cuentas.psm1" -Force
$raiz = 'SYSTEM\CurrentControlSet\Services'; $sc = "$env:SystemRoot\System32\sc.exe"
function Get-Foto([string]$N) { @(Get-FotoClave "$raiz\$N") }
function Get-Reg([string]$N) { $k = [Microsoft.Win32.Registry]::LocalMachine.OpenSubKey("$raiz\$N"); try { "$($k.GetValue('Start'))/$($k.GetValue('DelayedAutostart', '-'))" } finally { $k.Dispose() } }
function Get-Vista([string]$N) { $v = [Scm]::Ver($N); "$($v[1])/$($v[2])" }
function Set-Reg([string]$N, [string]$Valor, [int]$D) { $k = [Microsoft.Win32.Registry]::LocalMachine.OpenSubKey("$raiz\$N", $true); try { $k.SetValue($Valor, $D, 'DWord') } finally { $k.Dispose() } }
# El sufijo de las copias por usuario cambia en cada corrida
function Get-SinSufijo([string]$T) { $T -replace '_[0-9a-f]{4,8}(?=$|\\| )', '_*' }

'== 1. Un servicio propio: de cada tipo de inicio a cada otro, por la API'
& $sc create EnsayoA binPath= "$env:SystemRoot\System32\cmd.exe" start= demand | Out-Null; & $sc create EnsayoB binPath= "$env:SystemRoot\System32\cmd.exe" start= demand depend= EnsayoA | Out-Null
$tipos = [ordered]@{ automatico = 2, 0; automatico_retrasado = 2, 1; manual = 3, 0; deshabilitado = 4, 0 }
# Como lo haría el motor: el inicio y, si es automático, el retraso
function Set-Inicio([string]$N, $T) { $e = [Scm]::Inicio($N, $T[0]); if (-not $e -and $T[0] -eq 2) { $e = [Scm]::Retraso($N, [bool]$T[1]) }; $e }
$pasos = [ordered]@{}; $vuelve = 0; $total = 0; $quedo = @()
foreach ($de in $tipos.Keys) {
    foreach ($a in $tipos.Keys) {
        if ($de -ceq $a) { continue }
        # Siempre desde cero, sin restos del caso anterior
        & $sc delete EnsayoA | Out-Null; & $sc create EnsayoA binPath= "$env:SystemRoot\System32\cmd.exe" start= demand | Out-Null
        [void](Set-Inicio 'EnsayoA' $tipos[$de]); $antes = Get-Foto 'EnsayoA'; $r0 = Get-Reg 'EnsayoA'
        $e1 = Set-Inicio 'EnsayoA' $tipos[$a]; $r1 = Get-Reg 'EnsayoA'; $v1 = Get-Vista 'EnsayoA'
        $e2 = Set-Inicio 'EnsayoA' $tipos[$de]; $despues = Get-Foto 'EnsayoA'; $total++
        $dif = @(Get-Cambios $antes $despues); if (-not $dif.Count) { $vuelve++ } else { $quedo += "$de>$($a): $($dif -join ' ; ')" }
        $pasos["$de > $a"] = "registro $r0 -> $r1 -> $(Get-Reg 'EnsayoA'); API ve $v1; errores $e1 $e2"
    }
}
Add-Dato 'pasos (Start/DelayedAutostart)' $pasos
Add-Dato 'no vuelven identicos' $quedo
Add-Dato 'vuelven identicos' "$vuelve de $total"
[void][Scm]::Inicio('EnsayoA', 3); Add-Dato 'pedir retraso en uno manual: error' ([Scm]::Retraso('EnsayoA', $true)); Add-Dato 'y deja' (Get-Reg 'EnsayoA'); Add-Dato 'quitar el retraso en uno manual: error' ([Scm]::Retraso('EnsayoA', $false)); Add-Dato 'y deja ' (Get-Reg 'EnsayoA')

'== 2. Por el registro: lo ve el administrador de servicios?'
[void][Scm]::Inicio('EnsayoA', 3); Set-Reg 'EnsayoA' 'Start' 4; Start-Sleep 5
Add-Dato 'registro en 4, la API ve' (Get-Vista 'EnsayoA'); Add-Dato 'arrancarlo da (1058 = deshabilitado)' ([Scm]::Arrancar('EnsayoA'))
[void][Scm]::Inicio('EnsayoA', 4); Add-Dato 'por la API en 4, arrancarlo da' ([Scm]::Arrancar('EnsayoA')); Add-Dato 'arrancar a su dependiente da (1068 = falla la dependencia)' ([Scm]::Arrancar('EnsayoB'))
Set-Reg 'EnsayoA' 'Start' 3; Add-Dato 'registro de vuelta en 3, la API ve' (Get-Vista 'EnsayoA'); Add-Dato 'y arrancarlo da' ([Scm]::Arrancar('EnsayoA')); [void][Scm]::Inicio('EnsayoA', 3); Add-Dato 'la API lo pone en 3 y ve' "$(Get-Vista 'EnsayoA'), registro $(Get-Reg 'EnsayoA')"
Add-Dato 'un servicio que no existe da' ([Scm]::Inicio('NoExisteEnsayo', 4))
& $sc delete EnsayoB | Out-Null; & $sc delete EnsayoA | Out-Null

'== 3. Todos los servicios: que puede un administrador comun'
$todos = @([Microsoft.Win32.Registry]::LocalMachine.OpenSubKey($raiz).GetSubKeyNames() | Sort-Object | ForEach-Object { $v = [Scm]::Ver($_); if ($v[0] -ge 0) { [pscustomobject]@{ n = $_; tipo = $v[0]; inicio = $v[1]; retraso = $v[2]; proteccion = $v[3]; abre = [Scm]::Acceso($_); api = $(if ($v[0] -band 0x30) { [Scm]::Inicio($_, $v[1]) } else { [Scm]::Acceso($_) }); reg = (Test-ClaveEscribible "$raiz\$_"); estado = [Scm]::Estado($_); disparadores = (Test-Path "HKLM:\$raiz\$_\TriggerInfo") } } })
# api: el error de pedirle a la API el inicio que ya tiene. Abrirlo (abre) no alcanza: un protegido se abre y despues niega el cambio
# Win32 (0x10 o 0x20); el resto son controladores. 0x40: por usuario. 0x80: una copia
$win = @($todos | Where-Object { $_.tipo -band 0x30 }); $ctl = @($todos | Where-Object { -not ($_.tipo -band 0x30) })
$plantillas = @($win | Where-Object { $_.tipo -band 0x40 -and -not ($_.tipo -band 0x80) }); $copias = @($win | Where-Object { $_.tipo -band 0x80 })
Add-Dato 'cuantos' ([ordered]@{ servicios = $win.Count; plantillas = $plantillas.Count; copias = $copias.Count; controladores = $ctl.Count; con_disparadores = @($win | Where-Object { $_.disparadores }).Count; con_retraso = @($win | Where-Object { $_.retraso -eq 1 }).Count })
Add-Dato 'servicios segun API / registro' ([ordered]@{ ambos = @($win | Where-Object { -not $_.api -and $_.reg -ceq 'si' }).Count; solo_api = @($win | Where-Object { -not $_.api -and $_.reg -cne 'si' } | ForEach-Object { Get-SinSufijo $_.n }); solo_registro = @($win | Where-Object { $_.api -and $_.reg -ceq 'si' } | ForEach-Object { "$(Get-SinSufijo $_.n) ($($_.api))" }); ninguno = @($win | Where-Object { $_.api -and $_.reg -cne 'si' } | ForEach-Object { "$(Get-SinSufijo $_.n) ($($_.api))" }) })
Add-Dato 'controladores que la API niega' @($ctl | Where-Object { $_.api } | ForEach-Object { "$($_.n) ($($_.api))" })
Add-Dato 'protegidos (nivel), abrirlos y cambiarlos' @($win | Where-Object { $_.proteccion -gt 0 } | ForEach-Object { "$($_.n) nivel $($_.proteccion): $($_.abre) y $($_.api), registro $($_.reg)" })

'== 4. Cada servicio que se deja: a otro tipo y vuelta. Tiene que quedar identico'
# CExecSvc es el agente de la VM. Los tipos se toman de lo que habia
$puede = @($win | Where-Object { -not $_.api -and $_.n -cne 'CExecSvc' -and -not ($_.tipo -band 0xC0) }); $malos = @(); $errores = @(); $movidos = @{}; $parados = @(); $ida = @{}
foreach ($s in $puede) {
    $antes = Get-Foto $s.n; $a = 4; if ($s.inicio -eq 4) { $a = 3 }
    $e = [Scm]::Inicio($s.n, $a); if ($e) { $errores += "$($s.n) ida $e"; continue }
    foreach ($c in Get-Cambios $antes (Get-Foto $s.n)) { $x = $c.Replace("$raiz\$($s.n)", '<s>'); $ida[$x] = 1 + $ida[$x] }
    if ([Scm]::Estado($s.n) -ne $s.estado) { $parados += $s.n }
    $e = [Scm]::Inicio($s.n, $s.inicio); if ($e) { $errores += "$($s.n) vuelta $e" }
    $dif = @(Get-Cambios $antes (Get-Foto $s.n)); if ($dif.Count) { $malos += "$($s.n): $($dif -join ' ; ')" }
}
$cuales = [ordered]@{}; foreach ($k in @($ida.Keys | Sort-Object)) { $cuales[$k] = $ida[$k] }
Add-Dato 'que cambia en el registro al ir' $cuales; Add-Dato 'cuantos se probaron' $puede.Count
Add-Caso 'cambiar y volver no da errores' '' ($errores -join ' | '); Add-Caso 'todos vuelven identicos, clave entera y permisos' '' ($malos -join ' | '); Add-Dato 'cambiaron de estado solos en el momento' $parados

'== 5. Los que la API niega: el registro tambien? Intento de verdad, y nada queda a medias'
$niega = @($win | Where-Object { $_.api }); $intento = @(); $resto = @()
foreach ($s in $niega) {
    $antes = Get-Foto $s.n; $e = [Scm]::Inicio($s.n, 4); $r = 'no'; try { Set-Reg $s.n 'Start' $s.inicio; $r = 'si' } catch { }
    if ($s.proteccion -gt 0 -or $e) { $intento += "$(Get-SinSufijo $s.n): API $e, registro $r" }; if (@(Get-Cambios $antes (Get-Foto $s.n)).Count) { $resto += $s.n }
}
Add-Dato 'negados' $intento; Add-Caso 'un cambio negado no deja nada' '' ($resto -join ', ')

'== 6. Por usuario: la plantilla y sus copias'
$pu = @()
foreach ($p in $plantillas) {
    $mias = @($copias | Where-Object { $_.n -like "$($p.n)_*" }); $antes = Get-Foto $p.n; $a = 4; if ($p.inicio -eq 4) { $a = 3 }
    $e = [Scm]::Inicio($p.n, $a); $luego = Get-Reg $p.n; $dif = @(Get-Cambios $antes (Get-Foto $p.n)); $x = @()
    foreach ($c in $mias) { $ac = Get-Foto $c.n; $ec = [Scm]::Inicio($c.n, $a); $x += "copia: al cambiar la plantilla quedo en $($c.inicio) -> $([Scm]::Ver($c.n)[1]), API $ec, registro $(Test-ClaveEscribible "$raiz\$($c.n)")"; if (-not $ec) { [void][Scm]::Inicio($c.n, $c.inicio) }; if (@(Get-Cambios $ac (Get-Foto $c.n)).Count) { $x += 'la copia NO vuelve identica' } }
    $por = 'API'; if ($e) { $por = 'registro'; Set-Reg $p.n 'Start' $a; $luego = "$(Get-Reg $p.n), la API ve $(Get-Vista $p.n)"; Set-Reg $p.n 'Start' $p.inicio } else { [void][Scm]::Inicio($p.n, $p.inicio) }
    $pu += "$($p.n): error $e, por $por $($p.inicio) -> $luego, vuelve $(-not @(Get-Cambios $antes (Get-Foto $p.n)).Count); $(@($x | Sort-Object -Unique) -join '; ')"
}
Add-Dato 'por usuario' $pu
# Lo mismo por el registro, que es como las cambia el motor (ADR 0019)
$mal = @(); foreach ($p in $plantillas) { $antes = Get-Foto $p.n; $a = 4; if ($p.inicio -eq 4) { $a = 3 }; try { Set-Reg $p.n 'Start' $a; if ((Get-Reg $p.n) -notlike "$a/*") { $mal += "$($p.n) no quedo" }; Set-Reg $p.n 'Start' $p.inicio } catch { $mal += "$($p.n) no se deja" }; if (@(Get-Cambios $antes (Get-Foto $p.n)).Count) { $mal += "$($p.n) no vuelve" } }
Add-Caso 'las plantillas se cambian por el registro y vuelven identicas' '' ($mal -join ' | ')
# Una persona que entra con la plantilla deshabilitada: nace la copia?
$una = @($plantillas | Where-Object { $_.n -ceq 'CDPUserSvc' })[0]
if ($una) {
    $habia = @(Get-Service "$($una.n)_*" -ErrorAction SilentlyContinue | ForEach-Object { $_.Name })
    if ([Scm]::Inicio($una.n, 4)) { Set-Reg $una.n 'Start' 4 }
    $t = Start-ComoCuenta (New-CuentaLab 'ensayo1') "$env:SystemRoot\System32\cmd.exe" '/c ping -n 20 127.0.0.1'; Start-Sleep 12
    $nuevas = @(Get-Service "$($una.n)_*" -ErrorAction SilentlyContinue | Where-Object { $habia -cnotcontains $_.Name } | ForEach-Object { "inicio $([Scm]::Ver($_.Name)[1])" })
    Add-Dato 'copias nuevas al entrar otra cuenta (sesion por lotes), con la plantilla en 4' $nuevas
    if ([Scm]::Inicio($una.n, $una.inicio)) { Set-Reg $una.n 'Start' $una.inicio }; [void](Wait-ComoCuenta $t 60)
}

"== 7. Todos deshabilitados durante $Espera s: algo los vuelve a poner?"
$inicial = @{}; foreach ($s in $puede) { $inicial[$s.n] = Get-Reg $s.n; $a = 4; if ($s.inicio -eq 4) { $a = 3 }; [void][Scm]::Inicio($s.n, $a); $movidos[$s.n] = Get-Reg $s.n }
$corrian = @($puede | Where-Object { $_.estado -eq 4 } | ForEach-Object { $_.n }); $siguen = @($corrian | Where-Object { [Scm]::Estado($_) -eq 4 }).Count
Add-Dato 'corrian y siguen corriendo al deshabilitarlos' "$siguen de $($corrian.Count)"
Start-Sleep $Espera; $solos = @($puede | Where-Object { (Get-Reg $_.n) -cne $movidos[$_.n] } | ForEach-Object { "$($_.n) $($inicial[$_.n]) -> $($movidos[$_.n]) -> $(Get-Reg $_.n)" })
Add-Dato 'cambiaron solos' $solos
$mal = @(); foreach ($s in $puede) { $e = [Scm]::Inicio($s.n, $s.inicio); $x = Get-Reg $s.n; if ($e -or $x -cne $inicial[$s.n]) { $mal += "$($s.n) $e $x" } }
Add-Caso 'al revertir todo, cada inicio queda como al principio' '' ($mal -join ' | ')
Start-Sleep 20; Add-Dato '20 s despues de revertir cambiaron solos' @($puede | Where-Object { (Get-Reg $_.n) -cne $inicial[$_.n] } | ForEach-Object { "$($_.n) $($inicial[$_.n]) -> $(Get-Reg $_.n)" })
Save-Ensayo 5
