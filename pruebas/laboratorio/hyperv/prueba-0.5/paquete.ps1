<#
.SYNOPSIS
El .zip exacto que se va a publicar, abierto como lo abre una persona en la VM limpia. Solo ASCII.

.DESCRIPTION
Corre elevado en el escritorio de optlab (-Cuenta interactivo), pero abre el programa con una tarea sin elevar: asi pide
permiso Windows. Quien contesta el pedido es con-permiso.ps1, desde la PC, con el teclado de la VM; aca se espera.
1. Huella, Optimizador.cmd: pide administrador, dice su version y no avisa que la lectura no es la de Windows. Con -Simular,
   tampoco. 2. Tres ajustes: ida, vuelta y revertir los dos respaldos, por teclado; el registro se lee con .NET.
3. get.ps1 con -Desde y el .zip lo abre y no deja nada; con un .zip alterado, lo rechaza sin pedir permiso.
#>
param([Parameter(Mandatory)][string]$Zip, [Parameter(Mandatory)][string]$Huella, [Parameter(Mandatory)][string]$Version, [Parameter(Mandatory)][string]$Get, [Parameter(Mandatory)][string]$Pester)
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\..\..\vm\control.psm1" -Force
Assert-Laboratorio
$reloj = [Diagnostics.Stopwatch]::StartNew(); $sal = $env:OPTLAB_SALIDA; $utf8 = New-Object Text.UTF8Encoding $false
$ps = "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"; $casos = New-Object Collections.ArrayList
function Write-Linea([string]$t) { $l = '{0} [{1,4}s] {2}' -f (Get-Date).ToString('HH:mm:ss'), [int]$reloj.Elapsed.TotalSeconds, $t; [Console]::Out.WriteLine($l); [Console]::Out.Flush() }
function Add-Caso([string]$Que, [bool]$Bien, [string]$Nota = '') { [void]$casos.Add([ordered]@{ caso = $Que; bien = $Bien; nota = $Nota }); Write-Linea "$(if ($Bien) { 'bien' } else { 'MAL ' }) $Que$(if ($Nota) { " -- $Nota" })" }
function Stop-Prueba {
    $mal = @($casos | Where-Object { -not $_.bien }).Count
    [IO.File]::WriteAllText("$sal\resultado.json", (ConvertTo-Json ([ordered]@{ estado = $(if ($mal) { 'falla' } else { 'ok' }); huella = $Huella; bien = $casos.Count - $mal; mal = $mal; segundos = [int]$reloj.Elapsed.TotalSeconds; casos = $casos }) -Depth 4), $utf8)
    Write-Linea "RESULTADO: $($casos.Count - $mal) bien, $mal mal"; if ($mal) { exit 1 } else { exit 0 }
}
trap { Add-Caso 'el guion llega al final' $false "$($_.Exception.Message) $($_.ScriptStackTrace)"; Stop-Prueba }

# ---------- abrir sin elevar ----------
function Start-SinElevar([string]$Orden) {
    $cmd = 'C:\OptLab\local\abrir.cmd'; [IO.File]::WriteAllText($cmd, "@echo off`r`n$Orden`r`n", [Text.Encoding]::ASCII)
    $a = New-ScheduledTaskAction -Execute "$env:SystemRoot\System32\cmd.exe" -Argument "/d /c $cmd"
    $p = New-ScheduledTaskPrincipal -UserId "$env:COMPUTERNAME\$env:USERNAME" -LogonType Interactive -RunLevel Limited
    Unregister-ScheduledTask -TaskName 'OptLab-SinElevar' -Confirm:$false -ErrorAction SilentlyContinue
    [void](Register-ScheduledTask -TaskName 'OptLab-SinElevar' -Action $a -Principal $p -Settings (New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries))
    Start-ScheduledTask -TaskName 'OptLab-SinElevar'
}
function Get-Programa([string]$Patron) { @(Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" | Where-Object { $_.CommandLine -match $Patron })[0] }
$elevada = 'UsuarioDestinoSid.*BorrarAlCargar'
function Wait-Hasta([scriptblock]$Que, [int]$Segundos) { $w = [Diagnostics.Stopwatch]::StartNew(); while ($w.Elapsed.TotalSeconds -lt $Segundos) { $r = & $Que; if ($r) { return $r }; Start-Sleep -Milliseconds 500 }; $null }
# Espera el pedido de permiso de Windows y la ventana elevada; devuelve su proceso
function Wait-Permiso([string]$Que) {
    $c = Wait-Hasta { Get-Process consent -ErrorAction SilentlyContinue } 90
    Add-Caso "$Que : Windows pide permiso de administrador" ([bool]$c)
    if ($c) { Write-Linea "PIDE-PERMISO $($Que -replace '\W', '-')" }
    $p = Wait-Hasta { Get-Programa $elevada } 12
    if (-not $p -and (Get-Process consent -ErrorAction SilentlyContinue)) { Write-Linea "SIGUE-EL-PEDIDO $($Que -replace '\W', '-')" }
    if (-not $p) { $p = Wait-Hasta { Get-Programa $elevada } 110 }
    if (-not $p) { throw "$Que : no se abrio la ventana de administrador" }
    Write-Linea 'PERMISO-DADO'; [int]$p.ProcessId
}
function Invoke-Pasos([int]$Id, [string[]]$Pasos, [string]$Nombre) {
    $d = "$sal\$Nombre"; [void][IO.Directory]::CreateDirectory($d); [IO.File]::WriteAllLines("$d\pasos.txt", $Pasos, $utf8)
    $h = Start-Process $ps "-NoProfile -ExecutionPolicy Bypass -File `"$PSScriptRoot\conducir.ps1`" -Proceso $Id -Teclado `"$Pester\teclado.ps1`" -Carpeta `"$d`"" -WindowStyle Hidden -PassThru
    if (-not $h.WaitForExit(900000)) { $h.Kill(); throw "$Nombre : el teclado no termino" }
    $r = @{ fin = 'no empezo'; fotos = @{} }; if (Test-Path "$d\fin.txt") { $r.fin = [IO.File]::ReadAllText("$d\fin.txt") }
    foreach ($f in Get-ChildItem $d -Filter 'foto-*.txt') { $r.fotos[$f.BaseName.Substring(5)] = [IO.File]::ReadAllText($f.FullName) }
    $r
}
# Lo que sigue depende de esto: con una falla no se toca nada mas
function Stop-SiMal { if (@($casos | Where-Object { -not $_.bien }).Count) { Stop-Prueba } }
function Test-Dice([string]$Pantalla, [string]$Texto) { ($Pantalla -replace '\s', '').Contains(($Texto -replace '\s', '')) }

# ---------- 1. huella y abrir ----------
$h = (Get-FileHash $Zip -Algorithm SHA256).Hash; Add-Caso 'la huella del .zip es la pedida' ($h -ceq $Huella) $h
if ($h -cne $Huella) { Stop-Prueba }
$carpeta = "$env:USERPROFILE\Downloads\paquete"; Expand-Archive -LiteralPath $Zip -DestinationPath $carpeta
$prog = (Get-ChildItem $carpeta -Directory | Select-Object -First 1).FullName
Import-Module "$prog\OptimizerRebuild.psm1" -DisableNameChecking
. "$Pester\recorrido.ps1"
$sid = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value; $cat = Open-Catalogo "$prog\catalogo"; $txt = $cat.Textos
function T([string]$k) { [string]$txt[$k] }
$titulo = (T 'ui.titulo.programa').Replace('{version}', $Version); $inicio = "una $(T 'ui.titulo.avisos')|$(T 'ui.pie.salir')"; $principal = "espera $(T 'ui.pie.salir')"
$malas = @{}; foreach ($k in 'ui.bloqueo.lectura_distinta', 'ui.bloqueo.lectura_imposible', 'ui.simulacion.dudosa') { $malas[$k] = (T $k).Substring(0, 45) }
function Test-Lectura([string]$Que, $R) {
    $todo = "$($R.fotos.inicio) $($R.fotos.principal)"; $dice = @($malas.Keys | Where-Object { Test-Dice $todo $malas[$_] })
    Add-Caso "$Que : abre y dice $titulo" ($R.fin -ceq 'ok' -and (Test-Dice $R.fotos.principal $titulo)) $(if ($R.fin -cne 'ok') { $R.fin })
    Add-Caso "$Que : no avisa que los estados puedan no ser los de Windows" (-not $dice.Count) ($dice -join ', ')
    if (Test-Dice $todo (T 'ui.titulo.avisos')) { Write-Linea "  aviso al empezar: $(($R.fotos.inicio -replace '\s+', ' ').Trim())" }
}
Start-SinElevar "call `"$prog\Optimizador.cmd`" -Simular"
$p = Wait-Hasta { Get-Programa 'Optimizador\.ps1.*-Simular' } 60; if (-not $p) { throw 'no se abrio con -Simular' }
$r = Invoke-Pasos $p.ProcessId @($inicio, 'foto principal', 'tecla Esc') 'simular'; Test-Lectura 'con -Simular' $r
Add-Caso 'con -Simular : no pide permiso' (-not (Get-Process consent -ErrorAction SilentlyContinue))
[void](Wait-Hasta { -not (Get-Programa 'Optimizador\.ps1.*-Simular') } 30)

# ---------- 2. tres ajustes, por teclado ----------
$ida = [ordered]@{ 'apariencia.oscuro-aplicaciones' = 'activada'; 'barra.busqueda-oculta' = 'oculta'; 'actualizaciones.sin-compartir' = 'desactivada' }
$vuelta = [ordered]@{ 'apariencia.oscuro-aplicaciones' = 'desactivada'; 'barra.busqueda-oculta' = 'cuadro'; 'actualizaciones.sin-compartir' = 'activada' }
function Get-Atomos($Valores) { foreach ($i in $Valores.Keys) { foreach ($v in $cat.Ajustes[$i].valores) { if ($v.id -ceq $Valores[$i]) { foreach ($x in $v.atomos) { $cat.PorId[$x] } } } } }
# Con .NET y no con el motor
function Read-Registro {
    $o = [ordered]@{}
    foreach ($a in @(Get-Atomos $ida)) {
        $b = $a.objetivo; $k = if ($b.colmena -ceq 'HKCU') { [Microsoft.Win32.Registry]::Users.OpenSubKey("$sid\$($b.ruta)") } else { [Microsoft.Win32.Registry]::LocalMachine.OpenSubKey($b.ruta) }
        $o[$b.nombre] = if (-not $k) { 'sin clave' } else { $v = $k.GetValue($b.nombre); if ($null -eq $v) { 'sin valor' } else { "$v" }; $k.Dispose() }
    }
    $o
}
function Test-Escrito($Valores, $Leido) { @(foreach ($a in @(Get-Atomos $Valores)) { $v = $Leido[$a.objetivo.nombre]; $ok = if ($a.accion -ceq 'establecer_valor') { $v -ceq "$($a.valor)" } else { 'sin clave', 'sin valor' -ccontains $v }; if (-not $ok) { "$($a.objetivo.nombre) tiene $v" } }) }
function Show-Registro($R) { @($R.Keys | ForEach-Object { "$_=$($R[$_])" }) -join ' ' }
# Los pasos para elegir esos valores, buscando cada fila por su titulo en la pantalla: contar filas sobre una copia simulada
# no sirve, la lista del equipo puede tener otras (corrida 20261224-203913)
function Get-AppSimulada { $s = ConvertTo-Simulado (New-Sistema $cat $sid) $cat.Atomos; New-App $cat $s (Open-Sesion $s) @{} }
function Get-Pasos($App, $Valores) {
    $filas = @((New-VistaPrincipal $App).Filas)
    foreach ($id in $Valores.Keys) {
        'tecla Inicio'; $f = @($filas | Where-Object { $_.opcion -ceq $id -and $_.valores })[0]; $g = $null
        if (-not $f) { $g = @($filas | Where-Object { @($_.partes | Where-Object { $_.opcion -ceq $id }).Count })[0]; if (-not $g) { throw "sin fila: $id" }; "busca $($g.titulo)"; 'tecla Derecha' }
        "busca $(Get-TituloOpcion $App $id)"; 'tecla Enter'; "valor $(Get-EtiquetaValor $App $id (Get-Valor $App $id $Valores[$id]))"; 'tecla Espacio'; "foto valor-$($id -replace '\W', '-')"; 'tecla Enter'
        if ($g) { 'tecla Izquierda 2' }
    }
}
# Los titulos de los cambios que tiene que mostrar el plan
function Get-TitulosPlan($App, $Valores) { @(Get-Atomos $Valores | ForEach-Object { Format-Titulo $App $_.id }) -join '|' }
function Get-Aplicar($App, $Valores) { @('foto elegido', "letra $(T 'ui.tecla.aplicar')", "espera $(T 'ui.titulo.plan')", 'foto plan', "plan $(Get-TitulosPlan $App $Valores)", "letra $(T 'ui.tecla.confirmar')", "espera $(T 'ui.titulo.resultado')", 'foto resultado', 'tecla Enter', $principal) }
# Despues de revertir, el programa vuelve a la lista de respaldos si quedan otros, y si no, a la principal
$quedan = @("espera $(T 'ui.titulo.respaldos')", 'foto quedan', 'tecla Esc', $principal)
$revertir = @("letra $(T 'ui.tecla.revertir')", "espera $(T 'ui.titulo.respaldos')", 'foto respaldos', 'tecla Enter', "espera $(T 'ui.titulo.cambios')", 'tecla Enter', "espera $(T 'ui.titulo.revertir')", "letra $(T 'ui.tecla.confirmar')", "espera $(T 'ui.titulo.resultado')", 'foto resultado', 'tecla Enter')
$r0 = Read-Registro; Write-Linea "al empezar: $(Show-Registro $r0)"; $app = Get-AppSimulada
# Las filas de la copia simulada y las del equipo leido directo, para comparar con las que se ven (abrir\filas.txt)
$real = New-App $cat (New-Sistema $cat $sid) $app.Sesion @{}
foreach ($x in @(@('simulada', $app), @('directa', $real))) { [IO.File]::WriteAllLines("$sal\filas-$($x[0]).txt", [string[]]@((New-VistaPrincipal $x[1]).Filas | Where-Object { $_.id } | ForEach-Object { $_.titulo }), $utf8) }
$pasos1 = @(Get-Pasos $app $ida) + @(Get-Aplicar $app $ida); $pasos2 = @(Get-Pasos $app $vuelta) + @(Get-Aplicar $app $vuelta)
Start-SinElevar "call `"$prog\Optimizador.cmd`""; $id = Wait-Permiso 'Optimizador.cmd'
$r = Invoke-Pasos $id @($inicio, 'foto principal') 'abrir'; Test-Lectura 'Optimizador.cmd' $r; Stop-SiMal
$r = Invoke-Pasos $id $pasos1 'ida'; $r1 = Read-Registro; $no = @(Test-Escrito $ida $r1)
Add-Caso 'aplica un interruptor, un desplegable y uno de todo el equipo' ($r.fin -ceq 'ok' -and -not $no.Count) "$(Show-Registro $r1) $($no -join ', ') $(if ($r.fin -cne 'ok') { $r.fin })"
Stop-SiMal
$r = Invoke-Pasos $id $pasos2 'vuelta'; $r2 = Read-Registro; $no = @(Test-Escrito $vuelta $r2)
Add-Caso 'los vuelve a como viene Windows' ($r.fin -ceq 'ok' -and -not $no.Count) "$(Show-Registro $r2) $($no -join ', ') $(if ($r.fin -cne 'ok') { $r.fin })"
Stop-SiMal
$r = Invoke-Pasos $id ($revertir + $quedan) 'revertir-vuelta'; $r3 = Read-Registro
Add-Caso 'revertir el ultimo respaldo deja lo de la ida' ($r.fin -ceq 'ok' -and (Show-Registro $r3) -ceq (Show-Registro $r1)) "$(Show-Registro $r3) $(if ($r.fin -cne 'ok') { $r.fin })"
Stop-SiMal
$r = Invoke-Pasos $id ($revertir + $principal) 'revertir-ida'; $r4 = Read-Registro
Add-Caso 'revertir el primero deja lo del principio, claves incluidas' ($r.fin -ceq 'ok' -and (Show-Registro $r4) -ceq (Show-Registro $r0)) "$(Show-Registro $r4) $(if ($r.fin -cne 'ok') { $r.fin })"
Stop-SiMal
$r = Invoke-Pasos $id @('tecla Esc') 'salir'; Add-Caso 'Esc lo cierra' ([bool](Wait-Hasta { -not (Get-Programa $elevada) } 30))
function Get-Restos { @(Get-ChildItem "$env:LOCALAPPDATA\Temp", "$env:SystemRoot\Temp" -Directory -Filter 'OptimizerRebuild-*' -ErrorAction SilentlyContinue).Count }
Add-Caso 'no deja la copia temporal' ([bool](Wait-Hasta { (Get-Restos) -eq 0 } 20)) "$(Get-Restos)"

# ---------- 3. get.ps1 ----------
Copy-Item $Get "$carpeta\get.ps1"; Copy-Item $Zip "$carpeta\bueno.zip"; Copy-Item $Zip "$carpeta\alterado.zip"
$b = [IO.File]::ReadAllBytes("$carpeta\alterado.zip"); $b[[int]($b.Length / 2)] = $b[[int]($b.Length / 2)] -bxor 1; [IO.File]::WriteAllBytes("$carpeta\alterado.zip", $b)
$orden = "`"$ps`" -NoProfile -ExecutionPolicy Bypass -Command `"& ([scriptblock]::Create([IO.File]::ReadAllText('$carpeta\get.ps1'))) -Desde '$carpeta\{0}.zip'`""
Start-SinElevar (($orden -f 'alterado') + " > `"$carpeta\alterado.txt`" 2>&1`r`necho termino> `"$carpeta\alterado.fin`"")
$pidio = $false; $ya = Wait-Hasta { if (Get-Process consent -ErrorAction SilentlyContinue) { $script:pidio = $true }; Test-Path "$carpeta\alterado.fin" } 90
$t = if (Test-Path "$carpeta\alterado.txt") { [IO.File]::ReadAllText("$carpeta\alterado.txt", [Text.Encoding]::GetEncoding(850)) } else { '' }; $hm = (Get-FileHash "$carpeta\alterado.zip").Hash
Add-Caso 'get.ps1 rechaza un .zip alterado (un bit) y no abre nada' ($ya -and -not $pidio -and (Test-Dice $t $hm) -and (Test-Dice $t $Huella) -and -not (Get-Programa $elevada)) ($t -replace '\s+', ' ').Trim()
Start-SinElevar ($orden -f 'bueno'); $id = Wait-Permiso 'get.ps1'
$r = Invoke-Pasos $id @($inicio, 'foto principal', 'tecla Esc') 'get'; Test-Lectura 'get.ps1' $r
[void](Wait-Hasta { -not (Get-Programa $elevada) } 30); Add-Caso 'get.ps1 no deja carpetas temporales' ([bool](Wait-Hasta { (Get-Restos) -eq 0 } 60)) "$(Get-Restos)"
Stop-Prueba
