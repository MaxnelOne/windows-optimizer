# Ensayo: apagar Windows Update y volver atrás (T-016, P-39). ESCRIBE: fuera de la VM el control termina el proceso. Necesita red: solo busca, no instala nada.
#   powershell -NoProfile -ExecutionPolicy Bypass -File pruebas\laboratorio\laboratorio.ps1 -ConRed -Script pruebas\pester\vm\ensayos\actualizaciones.ps1 -Incluir pruebas\pester\vm\ensayos -TiempoLimite 5400
param([int]$Espera = 300)
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\comun.psm1" -Force
$raiz = 'SYSTEM\CurrentControlSet\Services'; $pol = 'SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'
$servicios = 'wuauserv', 'UsoSvc', 'WaaSMedicSvc', 'DoSvc', 'BITS'; $carpetas = 'UpdateOrchestrator', 'WindowsUpdate', 'WaaSMedic'
$prog = New-Object -ComObject Schedule.Service; $prog.Connect()
function Get-Codigo($E) { $x = $E.Exception; while ($x.InnerException) { $x = $x.InnerException }; '0x{0:x8}' -f $x.HResult }
function Get-Reg([string]$N) { $k = [Microsoft.Win32.Registry]::LocalMachine.OpenSubKey("$raiz\$N"); if (-not $k) { return 'no existe' }; try { "$($k.GetValue('Start'))/$($k.GetValue('DelayedAutostart', '-'))" } finally { $k.Dispose() } }
function Set-Reg([string]$Ruta, [string]$Valor, $D, [string]$Tipo = 'DWord') { $k = [Microsoft.Win32.Registry]::LocalMachine.CreateSubKey($Ruta); try { $k.SetValue($Valor, $D, $Tipo) } finally { $k.Dispose() } }
function Get-Tareas { foreach ($c in $carpetas) { try { $f = $prog.GetFolder("\Microsoft\Windows\$c") } catch { continue }; foreach ($t in $f.GetTasks(1)) { $t } } }
function Get-Tarea([string]$Ruta) { $prog.GetFolder('\').GetTask($Ruta) }
function Set-Habilitada([string]$Ruta, [bool]$Si) { try { (Get-Tarea $Ruta).Enabled = $Si; '' } catch { Get-Codigo $_ } }
function Get-Estado { [ordered]@{ servicios = (@($servicios | ForEach-Object { "$_ $(Get-Reg $_) $(if ([Scm]::Estado($_) -eq 4) { 'corre' } else { 'parado' })" }) -join ', '); tareas_habilitadas = @(Get-Tareas | Where-Object { $_.Enabled } | ForEach-Object { $_.Path }).Count } }
function Get-FotoTodo { foreach ($s in $servicios) { Get-FotoClave "$raiz\$s" }; Get-FotoClave $pol; foreach ($t in Get-Tareas) { "tarea $($t.Path) $($t.Enabled)" } }
# Una búsqueda de verdad por la API de Windows Update, en otro proceso y con tope
function Find-Actualizaciones {
    $j = Start-Job { try { $s = (New-Object -ComObject Microsoft.Update.Session).CreateUpdateSearcher(); $s.Online = $true; $r = $s.Search('IsInstalled=0'); "encuentra: resultado $($r.ResultCode), $($r.Updates.Count) pendientes" } catch { $x = $_.Exception; while ($x.InnerException) { $x = $x.InnerException }; 'falla 0x{0:x8}' -f $x.HResult } }
    try { if (Wait-Job $j -Timeout 420) { [string](Receive-Job $j) } else { 'sin respuesta en 420 s' } } finally { Remove-Job $j -Force }
}
# Lo que el cliente anotó por su cuenta desde un momento: identificadores de evento y cuántos
function Get-Eventos([DateTime]$Desde) { $o = [ordered]@{}; try { Get-WinEvent -FilterHashtable @{ LogName = 'Microsoft-Windows-WindowsUpdateClient/Operational'; StartTime = $Desde } -ErrorAction Stop | Group-Object Id | Sort-Object Name | ForEach-Object { $o["evento $($_.Name)"] = $_.Count } } catch { $null = $_ }; $o }
function Restart-Cliente { foreach ($s in 'wuauserv', 'UsoSvc') { try { Stop-Service $s -Force -ErrorAction Stop -WarningAction SilentlyContinue } catch { $null = $_ } }; Start-Sleep 3; foreach ($s in 'wuauserv', 'UsoSvc', 'WaaSMedicSvc') { "$s $([Scm]::Arrancar($s))" } }
# Lo que haría Windows solo: la búsqueda del orquestador y el servicio que repara
function Invoke-Empujon { $uso = "$env:SystemRoot\System32\UsoClient.exe"; if (Test-Path $uso) { & $uso StartScan | Out-Null }; [void][Scm]::Arrancar('WaaSMedicSvc'); foreach ($t in Get-Tareas) { if ($t.Enabled) { try { [void]$t.Run($null) } catch { $null = $_ } } } }
function Clear-Politicas { [Microsoft.Win32.Registry]::LocalMachine.DeleteSubKeyTree($pol, $false) }

# Quién cambió el tipo de inicio de un servicio (evento 7040 del sistema)
function Get-Quien([DateTime]$Desde) { try { @(Get-WinEvent -FilterHashtable @{ LogName = 'System'; Id = 7040; StartTime = $Desde } -ErrorAction Stop | ForEach-Object { $u = [string]$_.UserId; "$($_.Properties[3].Value): $($_.Properties[1].Value) a $($_.Properties[2].Value), cuenta $u" } | Select-Object -First 30) } catch { 'sin eventos' } }
# Sin las directivas, qué hace falta para que vuelva a buscar: de lo más simple a lo más fuerte. Para en lo primero que alcanza
function Get-Vuelta {
    $copia = 'SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\UpdatePolicy\GPCache'
    [void](Restart-Cliente); $b = Find-Actualizaciones; "reiniciar los servicios: $b"; if ($b -like 'encuentra*') { return }
    "copia de las directivas: $(@(Get-FotoClave $copia | Where-Object { $_ -match 'WUServer|UseWUServer|DoNotConnect' }) -join ' ; ')"
    & "$env:SystemRoot\System32\gpupdate.exe" /target:computer /force /wait:60 | Out-Null; [void](Restart-Cliente); $b = Find-Actualizaciones; "gpupdate: $b"; if ($b -like 'encuentra*') { return }
    foreach ($n in 'Refresh Group Policy Cache', 'Scheduled Start') { try { [void](Get-Tarea "\Microsoft\Windows\WindowsUpdate\$n").Run($null) } catch { "tarea $($n): $(Get-Codigo $_)" } }; Start-Sleep 30; $b = Find-Actualizaciones; "las tareas de WindowsUpdate: $b"; if ($b -like 'encuentra*') { return }
    for ($n = 1; $n -le 5; $n++) { Start-Sleep 120; $b = Find-Actualizaciones; if ($b -like 'encuentra*') { break } }; "esperar $(2 * [Math]::Min($n, 5)) minutos: $b"
}
'== 1. Lo que trae la VM'
Add-Dato 'servicios' @($servicios | ForEach-Object { "$_ $(Get-Reg $_) protegido $([Scm]::Ver($_)[3])" })
Add-Dato 'tareas' @(Get-Tareas | ForEach-Object { "$($_.Path) $(if ($_.Enabled) { 'habilitada' } else { 'deshabilitada' })" })
$habiaPol = @(Get-FotoClave $pol); Add-Dato 'directivas que ya habia' $habiaPol
Add-Dato 'busqueda tal como viene' (Find-Actualizaciones)
# La Sandbox trae Windows Update apagado: se le sacan sus directivas y se prende UsoSvc. WaaSMedicSvc sigue deshabilitado, asi que
# aca no se puede saber si Windows lo volveria a prender solo
Clear-Politicas; Add-Dato 'prender UsoSvc' ([Scm]::Inicio('UsoSvc', 2)); Add-Dato 'prender WaaSMedicSvc' ([Scm]::Inicio('WaaSMedicSvc', 3)); Add-Dato 'arrancar' @(Restart-Cliente)
$base = Find-Actualizaciones; Add-Dato 'busqueda de partida' $base; $sirve = $base -like 'encuentra*'
Add-Caso 'la VM puede buscar actualizaciones (si no, lo de abajo no prueba nada)' 'True' $sirve
if (-not $sirve) { 'Ni asi busca: no se sigue'; Save-Ensayo 6 }

'== 2. Que se deja cambiar: ida y vuelta de cada cosa'
$s2 = @(); $malos = @(); $siServ = @()
foreach ($s in $servicios) {
    $antes = Get-FotoClave "$raiz\$s"; $ini = [Scm]::Ver($s)[1]; $e = [Scm]::Inicio($s, 4); $por = Get-Reg $s; if (-not $e) { $siServ += @{ n = $s; i = $ini }; [void][Scm]::Inicio($s, $ini) }
    $r = 'si'; try { Set-Reg "$raiz\$s" 'Start' 4; $r = "si, queda $(Get-Reg $s)"; Set-Reg "$raiz\$s" 'Start' $ini } catch { $r = 'no' }
    $s2 += "$($s): API error $e (queda $por), registro $r"; if (@(Get-Cambios $antes (Get-FotoClave "$raiz\$s")).Count) { $malos += $s }
}
Add-Dato 'cada servicio' $s2
$todasT = @(Get-Tareas | ForEach-Object { [pscustomobject]@{ r = $_.Path; si = [bool]$_.Enabled } }); $siT = @(); $noT = @()
foreach ($t in $todasT) { $e = Set-Habilitada $t.r (-not $t.si); if ($e) { $noT += "$($t.r) $e"; continue }; $siT += $t; $e = Set-Habilitada $t.r $t.si; if ($e) { $malos += "$($t.r) $e" } }
Add-Dato 'tareas que se dejan' @($siT | ForEach-Object { $_.r }); Add-Dato 'tareas que se niegan' $noT
$p = 'si'; try { Set-Reg "$pol\AU" 'NoAutoUpdate' 1; Clear-Politicas } catch { $p = Get-Codigo $_ }; Add-Dato 'directivas: se dejan escribir y borrar' $p
Add-Caso 'cada cosa vuelve identica' '' ($malos -join ', ')
$foto = Get-FotoTodo; $partida = Get-Estado; Add-Dato 'estado de partida' $partida

"== 3. Solo los servicios que se dejan, $Espera s"
foreach ($s in $siServ) { [void][Scm]::Inicio($s.n, 4) }; foreach ($s in $siServ) { try { Stop-Service $s.n -Force -ErrorAction Stop -WarningAction SilentlyContinue } catch { $null = $_ } }
$puesto = Get-Estado; $desde = Get-Date; $b = Find-Actualizaciones; Invoke-Empujon; $visto = @()
for ($n = 0; $n -lt $Espera; $n += 15) { Start-Sleep 15; foreach ($s in $siServ) { $r = Get-Reg $s.n; if ($r -cnotlike '4/*') { $visto += "$($s.n) paso a $r" } } }
Add-Dato 'solo servicios' ([ordered]@{ recien_puesto = $puesto; busqueda_pedida = $b; volvieron_solos = @($visto | Sort-Object -Unique); al_final = (Get-Estado); eventos = (Get-Eventos $desde); quien_cambio_el_inicio = (Get-Quien $desde); busqueda_al_final = (Find-Actualizaciones) })
foreach ($s in $siServ) { [void][Scm]::Inicio($s.n, $s.i) }; [void](Restart-Cliente); Add-Dato 'servicios de vuelta, vuelve a buscar' (Find-Actualizaciones)

'== 4. Solo las directivas'
$variantes = [ordered]@{
    'AU NoAutoUpdate=1' = { Set-Reg "$pol\AU" 'NoAutoUpdate' 1 }
    'DisableWindowsUpdateAccess=1' = { Set-Reg $pol 'DisableWindowsUpdateAccess' 1 }
    'servidor propio en 127.0.0.1 y DoNotConnect...=1' = { Set-Reg $pol 'WUServer' 'http://127.0.0.1:8530' 'String'; Set-Reg $pol 'WUStatusServer' 'http://127.0.0.1:8530' 'String'; Set-Reg $pol 'DoNotConnectToWindowsUpdateInternetLocations' 1; Set-Reg "$pol\AU" 'UseWUServer' 1 }
}
foreach ($k in $variantes.Keys) {
    & $variantes[$k]; $antesP = Get-FotoClave $pol; [void](Restart-Cliente); $desde = Get-Date
    $b = Find-Actualizaciones; Invoke-Empujon; Start-Sleep 90
    Add-Dato "con $k" ([ordered]@{ busqueda_pedida = $b; eventos = (Get-Eventos $desde); directiva_sigue = -not @(Get-Cambios $antesP (Get-FotoClave $pol)).Count; estado = (Get-Estado) })
    Clear-Politicas
}
Add-Dato 'sin directivas' (Get-Vuelta)

"== 5. Todo junto: servicios, tareas y directivas, $Espera s"
foreach ($s in $siServ) { [void][Scm]::Inicio($s.n, 4) }; foreach ($t in $siT) { if ($t.si) { [void](Set-Habilitada $t.r $false) } }; foreach ($k in $variantes.Keys) { & $variantes[$k] }
foreach ($s in $siServ) { try { Stop-Service $s.n -Force -ErrorAction Stop -WarningAction SilentlyContinue } catch { $null = $_ } }
$puesto = Get-Estado; $antesP = Get-FotoClave $pol; $desde = Get-Date; $b = Find-Actualizaciones; Invoke-Empujon; $visto = @()
for ($n = 0; $n -lt $Espera; $n += 15) { Start-Sleep 15; foreach ($s in $siServ) { $r = Get-Reg $s.n; if ($r -cnotlike '4/*') { $visto += "$($s.n) paso a $r" } }; foreach ($t in $siT) { if ($t.si -and (Get-Tarea $t.r).Enabled) { $visto += "$($t.r) se habilito" } } }
$ultima = Find-Actualizaciones
Add-Dato 'todo junto' ([ordered]@{ recien_puesto = $puesto; busqueda_pedida = $b; volvieron_solos = @($visto | Sort-Object -Unique); al_final = (Get-Estado); directivas_siguen = -not @(Get-Cambios $antesP (Get-FotoClave $pol)).Count; eventos = (Get-Eventos $desde); quien_cambio_el_inicio = (Get-Quien $desde); busqueda_al_final = $ultima })
Add-Caso 'con todo puesto no se puede buscar' 'True' ($ultima -like 'falla*')
Add-Caso 'con todo puesto nada volvio solo' '' (@($visto | Sort-Object -Unique) -join ', ')

'== 6. Revertir todo'
foreach ($s in $siServ) { [void][Scm]::Inicio($s.n, $s.i) }; foreach ($t in $siT) { [void](Set-Habilitada $t.r $t.si) }; Clear-Politicas
$dif = @(Get-Cambios $foto (Get-FotoTodo)); Add-Caso 'queda identico: servicios, directivas y tareas' '' ($dif -join ' ; ')
$b = @(Get-Vuelta); Add-Dato 'busqueda despues de revertir' $b; Add-Caso 'vuelve a buscar' 'True' ($b[-1] -like '*encuentra*')
Save-Ensayo 6
