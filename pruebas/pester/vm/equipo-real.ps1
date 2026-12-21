# Servicios y tareas de verdad, con lo que falla: aplicar, lo que ve la persona, y revertir. ESCRIBE EN SERVICIOS Y TAREAS:
# fuera de la VM el control termina el proceso. Desde la raíz del repo:
#   powershell -NoProfile -ExecutionPolicy Bypass -File pruebas\laboratorio\laboratorio.ps1 -Script pruebas\pester\vm\equipo-real.ps1 -Incluir src\powershell,catalogo,pruebas\pester
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\..\..\laboratorio\vm\control.psm1" -Force
Assert-Laboratorio
Import-Module "$env:OPTLAB_REPO\src\powershell\OptimizerRebuild.psm1" -DisableNameChecking
$r = [ordered]@{ resultado = ''; powershell = "$($PSVersionTable.PSVersion.Major).$($PSVersionTable.PSVersion.Minor)"; casos = @() }
function Add-Caso([string]$Nombre, [bool]$Bien, [string]$Nota = '') { $r.casos += [ordered]@{ caso = $Nombre; bien = $Bien }; "$(if ($Bien) { 'bien' } else { 'MAL ' }) $Nombre $Nota" }

# Uno propio de cada clase, y los que Windows niega o no tiene
& "$env:SystemRoot\System32\sc.exe" create EnsayoOpt binPath= "$env:SystemRoot\System32\cmd.exe /c exit" start= demand | Out-Null
[void](Register-ScheduledTask -TaskName 'EnsayoOpt' -Action (New-ScheduledTaskAction -Execute "$env:SystemRoot\System32\cmd.exe" -Argument '/c exit') -Principal (New-ScheduledTaskPrincipal -UserId 'SYSTEM'))
$catalogo = Open-Catalogo "$env:OPTLAB_REPO\catalogo"
$servicio = @($catalogo.Atomos | Where-Object { $_.tipo -ceq 'servicio' })[0]; $tarea = @($catalogo.Atomos | Where-Object { $_.tipo -ceq 'tarea_programada' })[0]
$c = $catalogo.Clone(); $c.Textos = New-Object 'Collections.Generic.Dictionary[string,object]' $catalogo.Textos; $c.PorId = @{}; $c.Atomos = @(); $n = 0
function Add-Atomo($Base, $Objetivo, [string]$Valor, [string]$Titulo, [string]$Espera) {
    $a = [OptimizerRebuild.Json]::Copiar($Base); $a.objetivo = $Objetivo; if ($Valor) { $a.valor = $Valor }; $a.relaciones.depende_de = @(); $a.relaciones.conflictos = @()
    $script:n++; $a.id = '{0}-{1:x16}' -f $a.id.Substring(0, 3), $script:n; $c.Atomos += $a; $c.PorId[$a.id] = $a; $c.Textos["atomo.$($a.id).titulo"] = $Titulo
    @{ a = $a; espera = $Espera }
}
$casos = @(
    (Add-Atomo $servicio @{ nombre = 'EnsayoOpt'; por_usuario = $false } 'automatico_retrasado' 'Servicio propio a automático retrasado' 'aplicado'),
    (Add-Atomo $servicio @{ nombre = 'CDPUserSvc'; por_usuario = $true } 'deshabilitado' 'Plantilla por usuario deshabilitada' 'aplicado'),
    (Add-Atomo $servicio @{ nombre = 'DoSvc'; por_usuario = $false } 'deshabilitado' 'DoSvc, que Windows no deja cambiar' 'fallido ACCESO_DENEGADO'),
    (Add-Atomo $servicio @{ nombre = 'NoExisteOpt'; por_usuario = $false } 'deshabilitado' 'Servicio que no existe' 'omitido OBJETIVO_INEXISTENTE'),
    (Add-Atomo $servicio @{ nombre = 'Tcpip'; por_usuario = $false } 'deshabilitado' 'Un controlador, que no es un servicio' 'omitido OBJETIVO_INEXISTENTE'),
    (Add-Atomo $tarea @{ carpeta = '\'; nombre = 'EnsayoOpt' } '' 'Tarea propia deshabilitada' 'aplicado'),
    (Add-Atomo $tarea @{ carpeta = '\Microsoft\Windows\WindowsUpdate\'; nombre = 'Refresh Group Policy Cache' } '' 'Tarea que Windows no deja cambiar' 'fallido ACCESO_DENEGADO'),
    (Add-Atomo $tarea @{ carpeta = '\NoExisteOpt\'; nombre = 'Tarea' } '' 'Tarea que no existe' 'omitido OBJETIVO_INEXISTENTE'))

# Todo lo que Windows guarda de ellos, sin el motor: la clave entera del servicio y el XML de la tarea
function Get-Foto {
    $l = foreach ($x in $casos) {
        $o = $x.a.objetivo
        if ($o.carpeta) { $k = Get-ScheduledTask -TaskPath $o.carpeta -TaskName $o.nombre -ErrorAction SilentlyContinue; "$($o.carpeta)$($o.nombre): $(if ($k) { (Export-ScheduledTask -TaskPath $o.carpeta -TaskName $o.nombre) -replace '\s+', ' ' } else { 'no está' })" }
        else { $f = "$env:TEMP\servicio.reg"; & "$env:SystemRoot\System32\cmd.exe" /c "reg.exe export `"HKLM\SYSTEM\CurrentControlSet\Services\$($o.nombre)`" `"$f`" /y >nul 2>&1"; "$($o.nombre): $(if ($LASTEXITCODE) { 'no está' } else { [IO.File]::ReadAllText($f) })" }
    }
    # Ir a automático retrasado crea DelayedAutostart, y al volver queda en 0: para Windows es lo mismo que no tenerlo
    # (medido en los ensayos), y la API no lo puede borrar
    [string]::Join("`n", @($l)) -replace '(?m)^"DelayedAutostart"=dword:00000000\r?\n', ''
}
$antes = Get-Foto; $s = New-Sistema $c $null; $app = New-App $c $s (Open-Sesion $s) @{}
"== Lo que el programa detecta"; foreach ($x in $casos) { "$($x.a.objetivo.carpeta)$($x.a.objetivo.nombre): $($app.Detecciones[$x.a.id]) $($app.Motivos[$x.a.id])" }
$res = Invoke-Aplicar $s $app.Sesion @($casos | ForEach-Object { $_.a })
"== Lo que ve la persona al aplicar"; foreach ($l in @(Get-Resultado $app $res)) { "  $($l.t)" }
$mal = @(foreach ($x in $casos) { $e = @($res.respaldo.Doc.entradas | Where-Object { $_.id_atomo -ceq $x.a.id })[0]; $h = "$($e.resultado) $($e.error.codigo)".Trim(); if ($h -cne $x.espera) { "$($x.a.objetivo.nombre): $h y se esperaba $($x.espera)" } })
Add-Caso 'cada uno termina como se espera' (-not $mal.Count) ($mal -join ' | ')
$svc = Get-CimInstance Win32_Service -Filter "Name='EnsayoOpt'"; $retraso = [Microsoft.Win32.Registry]::GetValue('HKEY_LOCAL_MACHINE\SYSTEM\CurrentControlSet\Services\EnsayoOpt', 'DelayedAutostart', $null)
Add-Caso 'Windows ve el servicio en automático retrasado y la tarea deshabilitada' ($svc.StartMode -ceq 'Auto' -and $retraso -eq 1 -and -not (Get-ScheduledTask -TaskName 'EnsayoOpt').Settings.Enabled) "$($svc.StartMode) $retraso"
Add-Caso 'lo que falló no cambió nada' (@(Compare-Object (Get-Foto).Split("`n") $antes.Split("`n") | Where-Object { $_.InputObject -match '^(DoSvc|Refresh Group|Tcpip)' }).Count -eq 0)
$rev = Invoke-Revertir $s $app.Sesion @(@{ id = $res.respaldo.Doc.id })
"== Al revertir"; foreach ($i in $rev.intentos) { "  $($i.entrada.objetivo_resuelto.nombre) $($i.intento.resultado) $($i.intento.error.codigo)" }
$ahora = Get-Foto; Add-Caso 'revertir deja todo idéntico, salvo DelayedAutostart en 0' ($ahora -ceq $antes) "$(@(Compare-Object $antes.Split("`n") $ahora.Split("`n") | Select-Object -First 4 | ForEach-Object { "$($_.SideIndicator) $($_.InputObject)" }) -join ' | ')"
& "$env:SystemRoot\System32\sc.exe" delete EnsayoOpt | Out-Null; Unregister-ScheduledTask -TaskName 'EnsayoOpt' -Confirm:$false
$m = @($r.casos | Where-Object { -not $_.bien }).Count; $r.resultado = $(if ($m) { 'FALLA' } else { 'OK' })
[IO.File]::WriteAllText("$env:OPTLAB_SALIDA\resultado.json", (ConvertTo-Json -InputObject $r -Depth 4))
"RESULTADO: $($r.resultado), $($r.casos.Count - $m)/$($r.casos.Count)"; if ($m) { exit 1 } else { exit 0 }