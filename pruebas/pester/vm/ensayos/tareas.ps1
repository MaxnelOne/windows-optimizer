# Ensayo: habilitar y deshabilitar tareas programadas (T-016). ESCRIBE: fuera de la VM el control termina el proceso.
#   powershell -NoProfile -ExecutionPolicy Bypass -File pruebas\laboratorio\laboratorio.ps1 -Script pruebas\pester\vm\ensayos\tareas.ps1 -Incluir pruebas\pester\vm\ensayos -TiempoLimite 1500
param([int]$Espera = 180)
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\comun.psm1" -Force
$cache = 'SOFTWARE\Microsoft\Windows NT\CurrentVersion\Schedule\TaskCache'; $archivos = "$env:SystemRoot\System32\Tasks"
$prog = New-Object -ComObject Schedule.Service; $prog.Connect()
# Todas, también las ocultas. Las OptLab son las del laboratorio
function Get-Todas([string]$Carpeta) { $c = $prog.GetFolder($Carpeta); foreach ($t in $c.GetTasks(1)) { if ($t.Name -notlike 'OptLab*') { $t } }; foreach ($s in $c.GetFolders(0)) { Get-Todas $s.Path } }
function Get-Tarea([string]$Ruta) { $prog.GetFolder('\').GetTask($Ruta) }
function Get-Codigo($E) { $x = $E.Exception; while ($x.InnerException) { $x = $x.InnerException }; '0x{0:x8}' -f $x.HResult }
function Set-Habilitada([string]$Ruta, [bool]$Si) { try { (Get-Tarea $Ruta).Enabled = $Si; '' } catch { Get-Codigo $_ } }
function Get-Guid([string]$Ruta) { $k = [Microsoft.Win32.Registry]::LocalMachine.OpenSubKey("$cache\Tree$Ruta"); if ($k) { $k.GetValue('Id'); $k.Dispose() } }
# Todo lo que Windows guarda de una tarea: el XML que da la API, el archivo y las dos claves
function Get-Foto([string]$Ruta) {
    foreach ($l in (Get-Tarea $Ruta).Xml.Split("`n")) { "xml $($l.TrimEnd())" }
    try { $b = [IO.File]::ReadAllBytes("$archivos$Ruta"); $sha = [Security.Cryptography.SHA256]::Create(); "archivo $($b.Length) $([BitConverter]::ToString($sha.ComputeHash($b)))"; "archivo permisos $((Get-Acl -LiteralPath "$archivos$Ruta").Sddl)" } catch { 'archivo ilegible' }
    Get-FotoClave "$cache\Tree$Ruta"; $g = Get-Guid $Ruta; if ($g) { Get-FotoClave "$cache\Tasks\$g"; foreach ($x in 'Boot', 'Logon', 'Plain', 'Maintenance') { if ([Microsoft.Win32.Registry]::LocalMachine.OpenSubKey("$cache\$x\$g")) { "lista $x" } } }
}
# Qué cosa cambió, sin sus datos: así se cuentan iguales las de todas las tareas
function Get-Resumen($Cambios) { @($Cambios | Where-Object { $_ } | ForEach-Object { if ($_ -match '\| (\w+) = ') { "$($_[0]) valor $($matches[1])" } elseif ($_ -match '^. xml (.*)$') { "$($_[0]) xml $($matches[1].Trim())" } elseif ($_ -match '^. (archivo permisos|archivo|lista \w+)') { "$($_[0]) $($matches[1])" } elseif ($_ -match 'permisos') { "$($_[0]) permisos de la clave" } else { "$($_[0]) otra" } } | Sort-Object -Unique) }

'== 1. Las que hay'
$todas = @(Get-Todas '\' | ForEach-Object { $s = ''; try { $s = $_.GetSecurityDescriptor(7) } catch { $s = 'ilegible' }; [pscustomobject]@{ r = $_.Path; si = [bool]$_.Enabled; estado = $_.State; sd = $s; def = ($_.Xml -match '<Settings>[\s\S]*<Enabled>') } } | Sort-Object r)
$dueno = @{}; foreach ($t in $todas) { $d = 'ilegible'; if ($t.sd -match '^O:(S-1-5-80-\d+|[A-Z]{2}|S-[\d-]+)') { $d = $matches[1]; if ($d -like 'S-1-5-80*') { $d = 'servicio (TrustedInstaller u otro)' } }; $dueno[$d] = 1 + $dueno[$d] }
Add-Dato 'cuantas' ([ordered]@{ total = $todas.Count; habilitadas = @($todas | Where-Object { $_.si }).Count; el_xml_dice_enabled = @($todas | Where-Object { $_.def }).Count })
$o = [ordered]@{}; foreach ($k in @($dueno.Keys | Sort-Object)) { $o[$k] = $dueno[$k] }; Add-Dato 'por dueno' $o
$g = Get-Guid $todas[0].r; Add-Dato 'un administrador puede escribir en TaskCache Tree / Tasks' "$(Test-ClaveEscribible "$cache\Tree$($todas[0].r)") / $(Test-ClaveEscribible "$cache\Tasks\$g")"

'== 2. Una propia: que cambia, y si escribir lo mismo cambia algo'
$a = New-ScheduledTaskAction -Execute "$env:SystemRoot\System32\cmd.exe" -Argument '/c ping -n 30 127.0.0.1'; [void](Register-ScheduledTask -TaskName 'Ensayo' -Action $a -Principal (New-ScheduledTaskPrincipal -UserId 'SYSTEM')); $r = '\Ensayo'
$f0 = Get-Foto $r; [void](Set-Habilitada $r $true); Add-Dato 'habilitar una habilitada cambia' (Get-Resumen (Get-Cambios $f0 (Get-Foto $r)))
$f0 = Get-Foto $r; [void](Set-Habilitada $r $false); Add-Dato 'deshabilitarla cambia' (Get-Resumen (Get-Cambios $f0 (Get-Foto $r))); $f1 = Get-Foto $r
[void](Set-Habilitada $r $false); Add-Dato 'deshabilitar una deshabilitada cambia' (Get-Resumen (Get-Cambios $f1 (Get-Foto $r)))
$no = ''; try { [void](Get-Tarea $r).Run($null) } catch { $no = Get-Codigo $_ }; Add-Dato 'ejecutar una deshabilitada da' $no
[void](Set-Habilitada $r $true); Add-Dato 'despues de volver queda distinto' (Get-Resumen (Get-Cambios $f0 (Get-Foto $r)))
[void](Get-Tarea $r).Run($null); Start-Sleep 3; [void](Set-Habilitada $r $false); Start-Sleep 2; Add-Dato 'deshabilitada mientras corre: estado de la tarea, y si el proceso sigue' "$((Get-Tarea $r).State), $(@(Get-Process ping -ErrorAction SilentlyContinue).Count)"
Add-Dato 'una que no existe da' (Set-Habilitada '\NoExisteEnsayo' $false); Add-Dato 'una carpeta que no existe da' (Set-Habilitada '\NoExiste\Ensayo' $false)
Unregister-ScheduledTask -TaskName 'Ensayo' -Confirm:$false

'== 3. Cada una: al reves y vuelta'
$niega = @(); $malos = @(); $ida = @{}; $vuelta = @{}; $puede = @(); $resto = @()
foreach ($t in $todas) {
    $antes = Get-Foto $t.r; $e = Set-Habilitada $t.r (-not $t.si)
    if ($e) { $d = '?'; if ($t.sd -match '^O:([^G]+)G:') { $d = $matches[1] }; $niega += "$($t.r) $e $(if ($t.si) { 'habilitada' } else { 'deshabilitada' })"; if (@(Get-Cambios $antes (Get-Foto $t.r)).Count) { $resto += $t.r }; continue }
    $puede += $t; foreach ($x in @(Get-Resumen (Get-Cambios $antes (Get-Foto $t.r)))) { $ida[$x] = 1 + $ida[$x] }
    if ((Get-Tarea $t.r).Enabled -eq $t.si) { $malos += "$($t.r) no cambio" }
    $e = Set-Habilitada $t.r $t.si; if ($e -or (Get-Tarea $t.r).Enabled -ne $t.si) { $malos += "$($t.r) no volvio $e" }
    foreach ($x in @(Get-Resumen (Get-Cambios $antes (Get-Foto $t.r)))) { $vuelta[$x] = 1 + $vuelta[$x] }
}
foreach ($x in @('que cambia al ir (en cuantas tareas)', $ida), @('que queda distinto al volver (en cuantas tareas)', $vuelta)) { $o = [ordered]@{}; foreach ($k in @($x[1].Keys | Sort-Object)) { $o[$k] = $x[1][$k] }; Add-Dato $x[0] $o }
Add-Dato 'se dejan' "$($puede.Count) de $($todas.Count)"; Add-Dato 'se niegan' $niega
Add-Caso 'las que se dejan cambian y vuelven' '' ($malos -join ' | '); Add-Caso 'un cambio negado no deja nada' '' ($resto -join ' | ')

"== 4. Todas al reves durante $Espera s: algo las vuelve a poner?"
# Las deshabilitadas no se habilitan: podrian correr
Add-Dato 'cambiaron solas desde el censo' @($todas | Where-Object { [bool](Get-Tarea $_.r).Enabled -ne $_.si } | ForEach-Object { "$($_.r) $($_.si) -> $(-not $_.si)" })
$hab = @($puede | Where-Object { $_.si }); foreach ($t in $hab) { [void](Set-Habilitada $t.r $false) }
Start-Sleep $Espera
Add-Dato 'volvieron solas' @($hab | Where-Object { try { (Get-Tarea $_.r).Enabled } catch { $true } } | ForEach-Object { $_.r })
$ahora = @(Get-Todas '\' | ForEach-Object { $_.Path }); Add-Dato 'aparecieron o desaparecieron' @(Get-Cambios @($todas | ForEach-Object { $_.r }) $ahora)
foreach ($t in $hab) { [void](Set-Habilitada $t.r $true) }
Add-Caso 'al revertir todo, cada una queda como al principio' '' (@($todas | Where-Object { try { [bool](Get-Tarea $_.r).Enabled -ne $_.si } catch { $true } } | ForEach-Object { "$($_.r) $($_.si) -> $(-not $_.si)" }) -join ' | ')
Save-Ensayo 3
