# Ensayo: el grupo «Apagar Windows Update» con los átomos reales del catálogo, aplicado y revertido por el motor, con
# reinicios (T-016, V-1, V-3, V-5, M-02, P-39). ESCRIBE: fuera de la VM el control termina el proceso. Solo en el laboratorio de
# Hyper-V, que reinicia. Necesita red: busca actualizaciones y baja definiciones de Defender; no instala actualizaciones.
#   powershell -NoProfile -ExecutionPolicy Bypass -File pruebas\laboratorio\hyperv\correr.ps1 -ConRed -Reinicios 2 -Esperar 14400 -TiempoLimite 7200 -Script pruebas\pester\vm\ensayos\actualizaciones-reinicio.ps1 -Incluir src\powershell,catalogo,pruebas\pester\vm\ensayos
# Fase 1: busca tal como viene; aplica solo «Bloquear la conexión» (WUServer y los demás en " ") y busca; aplica el resto del grupo.
# Fase 2, después de reiniciar: ¿sigue todo aplicado?, ¿se puede buscar?, ¿algo lo vuelve a prender en $Espera s?, ¿Defender baja
# definiciones con FallbackOrder = MMPC y Windows Update apagado? Después revierte todo.
# Fase 3, después de reiniciar: ¿vuelve a buscar?, ¿queda todo como al principio?
param([int]$Espera = 600)
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\comun.psm1" -Force
Import-Module "$env:OPTLAB_REPO\src\powershell\OptimizerRebuild.psm1" -DisableNameChecking
$fase = [int]$env:OPTLAB_FASE; if (-not $fase) { $fase = 1 }
$guardado = 'C:\OptLab\ensayo-actualizaciones.json'; $utf8 = New-Object Text.UTF8Encoding $false
$raiz = 'SYSTEM\CurrentControlSet\Services'; $servicios = 'wuauserv', 'UsoSvc', 'WaaSMedicSvc', 'BITS'
$catalogo = Open-Catalogo "$env:OPTLAB_REPO\catalogo"
$grupo = @($catalogo.Caracteristicas | Where-Object { $_.tema -ceq 'apagar-actualizaciones' })
$conexion = @(($grupo | Where-Object { $_.id -ceq 'apagar-actualizaciones.conexion' }).atomos | ForEach-Object { $catalogo.PorId[$_] })
$todos = @($grupo | ForEach-Object { $_.atomos } | ForEach-Object { $catalogo.PorId[$_] })
$resto = @($todos | Where-Object { $conexion -notcontains $_ })

function Get-Codigo($E) { $x = $E.Exception; while ($x.InnerException) { $x = $x.InnerException }; '0x{0:x8}' -f $x.HResult }
function Get-Reg([string]$N) { $k = [Microsoft.Win32.Registry]::LocalMachine.OpenSubKey("$raiz\$N"); if (-not $k) { return 'no existe' }; try { "$($k.GetValue('Start'))" } finally { $k.Dispose() } }
function Get-Servicios { @($servicios | ForEach-Object { "$_ $(Get-Reg $_) $(if ([Scm]::Estado($_) -eq 4) { 'corre' } else { 'parado' })" }) -join ', ' }
# Una búsqueda de verdad por la API de Windows Update, en otro proceso y con tope
function Find-Actualizaciones {
    $j = Start-Job { try { $s = (New-Object -ComObject Microsoft.Update.Session).CreateUpdateSearcher(); $s.Online = $true; $r = $s.Search('IsInstalled=0'); "encuentra: resultado $($r.ResultCode), $($r.Updates.Count) pendientes" } catch { $x = $_.Exception; while ($x.InnerException) { $x = $x.InnerException }; 'falla 0x{0:x8}' -f $x.HResult } }
    try { if (Wait-Job $j -Timeout 420) { [string](Receive-Job $j) } else { 'sin respuesta en 420 s' } } finally { Remove-Job $j -Force }
}
function Restart-Cliente { foreach ($s in 'wuauserv', 'UsoSvc') { try { Stop-Service $s -Force -ErrorAction Stop -WarningAction SilentlyContinue } catch { $null = $_ } }; Start-Sleep 3; foreach ($s in 'wuauserv', 'UsoSvc') { [void][Scm]::Arrancar($s) } }
# Lo que haría Windows solo: la búsqueda del orquestador y el servicio que repara
function Invoke-Empujon { $uso = "$env:SystemRoot\System32\UsoClient.exe"; if (Test-Path $uso) { & $uso StartScan 2>&1 | Out-Null }; [void][Scm]::Arrancar('WaaSMedicSvc') }
# Quién cambió el tipo de inicio de un servicio (evento 7040 del sistema)
function Get-Quien([DateTime]$Desde) { try { @(Get-WinEvent -FilterHashtable @{ LogName = 'System'; Id = 7040; StartTime = $Desde } -ErrorAction Stop | ForEach-Object { "$($_.Properties[0].Value): $($_.Properties[1].Value) a $($_.Properties[2].Value)" }) } catch { @() } }
# Cada objetivo del grupo tal como lo guarda Windows, sin el motor
function Get-Foto {
    foreach ($a in $todos) {
        $o = $a.objetivo
        if ($a.tipo -ceq 'registro') { $k = [Microsoft.Win32.Registry]::LocalMachine.OpenSubKey($o.ruta); $v = 'sin clave'; if ($k) { try { $v = 'sin valor'; if ($k.GetValueNames() -contains $o.nombre) { $v = "$($k.GetValueKind($o.nombre)) '$($k.GetValue($o.nombre))'" } } finally { $k.Dispose() } }; "$($o.ruta)\$($o.nombre) = $v" }
        elseif ($a.tipo -ceq 'servicio') { "servicio $($o.nombre) = $(Get-Reg $o.nombre)" }
        else { $t = Get-ScheduledTask -TaskPath $o.carpeta -TaskName $o.nombre -ErrorAction SilentlyContinue; "tarea $($o.carpeta)$($o.nombre) = $(if ($t) { $t.Settings.Enabled } else { 'no existe' })" }
    }
}
function Get-Defender { try { $m = Get-MpComputerStatus; "versión $($m.AntivirusSignatureVersion), del $($m.AntivirusSignatureLastUpdated.ToString('s'))" } catch { "ilegible $(Get-Codigo $_)" } }
# Lo que hace Defender por su cuenta con sus fuentes de directiva, en otro proceso y con tope
function Update-Defender {
    $j = Start-Job { try { Update-MpSignature -ErrorAction Stop; 'sin error' } catch { $x = $_.Exception; while ($x.InnerException) { $x = $x.InnerException }; "error 0x{0:x8} $($x.Message)" -f $x.HResult } }
    try { if (Wait-Job $j -Timeout 600) { [string](Receive-Job $j) } else { 'sin respuesta en 600 s' } } finally { Remove-Job $j -Force }
}
function Get-Hizo($Doc) { @($Doc.entradas | ForEach-Object { "$($catalogo.PorId[$_.id_atomo].objetivo.nombre) $($_.resultado) $($_.error.codigo)".Trim() }) }
function Get-Deteccion { $s = New-Sistema $catalogo $null; $app = New-App $catalogo $s (Open-Sesion $s) @{}; @($todos | ForEach-Object { "$($_.objetivo.nombre) $($app.Detecciones[$_.id])" }) }
# Lo de cada fase se guarda en el disco, que sobrevive al reinicio
function Save-Fase([int]$Codigo) {
    $m = Get-Module comun; $c, $d = & $m { , $casos; , $datos }
    [IO.File]::WriteAllText($guardado, (ConvertTo-Json -InputObject ([ordered]@{ casos = @($c); datos = $d }) -Depth 8), $utf8); "fin de la fase $fase"; exit $Codigo
}
if ($fase -gt 1) { $g = [IO.File]::ReadAllText($guardado) | ConvertFrom-Json; foreach ($c in $g.casos) { [void](Add-Caso $c.caso $c.esperado $c.obtenido) }; foreach ($p in $g.datos.PSObject.Properties) { [void](Add-Dato $p.Name $p.Value) } }

if ($fase -eq 1) {
    "== 1. Tal como viene, y con «Bloquear la conexión» sola"
    Add-Dato 'átomos del grupo' $todos.Count
    Add-Dato 'foto de partida' @(Get-Foto); Add-Dato 'servicios de partida' (Get-Servicios); Add-Dato 'defender de partida' (Get-Defender)
    $b = Find-Actualizaciones; Add-Dato 'búsqueda de partida' $b
    Add-Caso 'la VM puede buscar actualizaciones (si no, lo de abajo no prueba nada)' 'True' ($b -like 'encuentra*')
    Add-Dato 'defender antes de aplicar' (Get-Defender)
    $s = New-Sistema $catalogo $null; $r = Invoke-Aplicar $s (Open-Sesion $s) $conexion; Add-Dato 'aplicar la conexión' @(Get-Hizo $r.respaldo.Doc)
    Restart-Cliente; $b = Find-Actualizaciones; Add-Dato 'búsqueda con la conexión sola' $b
    Add-Caso 'con la conexión sola, con " " en WUServer, no se puede buscar' 'True' ($b -like 'falla*')
    $s = New-Sistema $catalogo $null; $r = Invoke-Aplicar $s (Open-Sesion $s) $resto; Add-Dato 'aplicar el resto' @(Get-Hizo $r.respaldo.Doc)
    Add-Caso 'el motor aplica todo el grupo' '' (@(Get-Deteccion | Where-Object { $_ -notlike '* aplicado' }) -join ', ')
    Add-Dato 'foto con todo aplicado' @(Get-Foto)
    Save-Fase 3010
}
if ($fase -eq 2) {
    "== 2. Después de reiniciar, $Espera s"
    Add-Caso 'después de reiniciar sigue todo aplicado' '' (@(Get-Deteccion | Where-Object { $_ -notlike '* aplicado' }) -join ', ')
    $desde = Get-Date; Add-Dato 'servicios después de reiniciar' (Get-Servicios)
    $b = Find-Actualizaciones; Add-Dato 'búsqueda después de reiniciar' $b
    Add-Caso 'después de reiniciar no se puede buscar' 'True' ($b -notlike 'encuentra*')
    Invoke-Empujon; $visto = @()
    for ($n = 0; $n -lt $Espera; $n += 15) { Start-Sleep 15; foreach ($x in 'wuauserv', 'UsoSvc') { $r = Get-Reg $x; if ($r -cne '4') { $visto += "$x pasó a $r" } } }
    Add-Dato 'servicios al final de la espera' (Get-Servicios); Add-Dato 'quién cambió el inicio' @(Get-Quien $desde)
    Add-Caso "en $Espera s, con WaaSMedicSvc empujado, nada volvió a prender wuauserv ni UsoSvc" '' (@($visto | Sort-Object -Unique) -join ', ')
    "== Defender con FallbackOrder = MMPC y Windows Update apagado"
    $d0 = Get-Defender; $u = Update-Defender; $d1 = Get-Defender
    Add-Dato 'defender con mmpc' ([ordered]@{ antes = $d0; update_mpsignature = $u; despues = $d1; cambio = ($d0 -cne $d1) })
    "== Revertir todo"
    $s = New-Sistema $catalogo $null; $se = Open-Sesion $s
    $r = Invoke-Revertir $s $se @($se.Respaldos | ForEach-Object { @{ id = $_.Doc.id } })
    $hizo = @($r.intentos | ForEach-Object { "$($_.intento.resultado) $($_.intento.error.codigo)".Trim() }); Add-Dato 'revertir' $hizo
    Add-Caso 'el motor revierte todo' '' (@($hizo | Where-Object { $_ -cne 'revertido' }) -join ', ')
    Add-Dato 'foto revertida, sin reiniciar' @(Get-Foto)
    Save-Fase 3010
}
"== 3. Revertido y después de reiniciar"
$b = ''; for ($n = 1; $n -le 4; $n++) { $b = Find-Actualizaciones; if ($b -like 'encuentra*') { break }; Start-Sleep 120; Restart-Cliente }
Add-Dato 'búsqueda después de revertir y reiniciar' "$b (intento $n)"; Add-Dato 'servicios al final' (Get-Servicios)
Add-Caso 'después de revertir y reiniciar vuelve a buscar' 'True' ($b -like 'encuentra*')
$g = [IO.File]::ReadAllText($guardado) | ConvertFrom-Json; $antes = @($g.datos.'foto de partida'); $ahora = @(Get-Foto)
Add-Caso 'queda todo como al principio' '' (@(for ($i = 0; $i -lt $ahora.Count; $i++) { if ($ahora[$i] -cne $antes[$i]) { "$($antes[$i]) -> $($ahora[$i])" } }) -join ' ; ')
Add-Dato 'defender al final' (Get-Defender)
Save-Ensayo 9
