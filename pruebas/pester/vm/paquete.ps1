# El paquete, dentro de la VM del laboratorio: se descomprime, se abre como lo abre la ventana elevada, se aplica una opción
# y se revierte. ESCRIBE EN EL REGISTRO: fuera de la VM el control termina el proceso. Antes, python -I build\paquete.py:
#   powershell -NoProfile -ExecutionPolicy Bypass -File pruebas\laboratorio\laboratorio.ps1 -Script pruebas\pester\vm\paquete.ps1 -Incluir build\salida,pruebas\pester
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\..\..\laboratorio\vm\control.psm1" -Force
Assert-Laboratorio
Import-Module "$PSScriptRoot\..\..\laboratorio\vm\cuentas.psm1" -Force
Import-Module "$PSScriptRoot\..\teclado.psm1"
$casos = @(); function Add-Caso([string]$Nombre, [bool]$Bien, [string]$Nota = '') { $script:casos += [ordered]@{ caso = $Nombre; bien = $Bien }; "$(if ($Bien) { 'bien' } else { 'MAL ' }) $Nombre $Nota" }

$zip = @(Get-ChildItem "$env:OPTLAB_REPO\build\salida" -Filter *.zip)[0].FullName; $huella = (Get-FileHash $zip).Hash.ToLower(); "paquete $huella"
$tmp = "$env:TEMP\paquete"; Add-Type -AssemblyName System.IO.Compression.FileSystem; [IO.Compression.ZipFile]::ExtractToDirectory($zip, $tmp); $prog = @(Get-ChildItem $tmp -Directory)[0].FullName
Import-Module "$prog\OptimizerRebuild.psm1" -DisableNameChecking
. "$PSScriptRoot\..\recorrido.ps1"
$persona = New-CuentaLab 'persona'; $tarea = Start-ComoCuenta $persona "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe" '-NoProfile -Command Start-Sleep 3600'; $sid = $persona.Sid
$w = [Diagnostics.Stopwatch]::StartNew()
while (-not (Get-UsuarioDestino $sid) -or -not (Test-Path "Registry::HKEY_USERS\$sid\Software\Microsoft\Windows\CurrentVersion")) { if ($w.Elapsed.TotalSeconds -gt 120) { throw 'no se cargó la cuenta' }; Start-Sleep 1 }

# La primera opción de usuario con un solo cambio, sin aplicar y con un proyecto entre sus fuentes
$catalogo = Open-Catalogo "$prog\catalogo"; $sim = ConvertTo-Simulado (New-Sistema $catalogo $sid) $catalogo.Atomos; $app = New-App $catalogo $sim (Open-Sesion $sim) @{}
$id = @($app.Arbol.Visibles | Where-Object { $c = $app.PorCaracteristica[$_]; $a = $catalogo.PorId[$c.atomos[0]]; $c.atomos.Count -eq 1 -and $a.objetivo.colmena -ceq 'HKCU' -and $app.Detecciones[$a.id] -ceq 'no_aplicado' -and @($a.procedencia | Where-Object { $_.clase_fuente -ceq 'proyecto' }).Count })[0]
$a = $catalogo.PorId[$app.PorCaracteristica[$id].atomos[0]]; $repo = (Open-Proyectos "$prog\catalogo")[@($a.procedencia | Where-Object { $_.clase_fuente -ceq 'proyecto' })[0].proyecto]
"opción $id, $($a.objetivo.ruta)\$($a.objetivo.nombre)"
# Leído con .NET y no con el motor: si existen la clave y el valor, y cuánto vale
function Get-Valor { $k = [Microsoft.Win32.Registry]::Users.OpenSubKey("$sid\$($a.objetivo.ruta)"); if (-not $k) { return 'sin clave' }; $v = $k.GetValue($a.objetivo.nombre); if ($null -eq $v) { 'sin valor' } else { "$($k.GetValueKind($a.objetivo.nombre)) $v" }; $k.Dispose() }

$ps51 = "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"; [IO.File]::WriteAllText("$tmp\orden.txt", (Get-OrdenElevada $prog "$prog\catalogo" $sid 'AVISO-DE-CAMBIO'))
$abre = "& '$ps51' -NoProfile -ExecutionPolicy Bypass -Command ([IO.File]::ReadAllText('$tmp\orden.txt'))"; $principal = 'espera Esc: salir'
$antes = Get-Valor; $teclas = @(Get-Recorrido $app $id); $hasta = [array]::IndexOf($teclas, 'Espacio')
$x = Invoke-Teclas $abre (@('ventana 120 60', $principal) + @(ConvertTo-Pasos $teclas[0..($hasta - 1)]) + @('letra d', 'espera Si respondés Sí', 'foto detalle', 'tecla Esc', $principal, 'tecla Espacio', 'espera (1 en Sí)', 'letra a', 'espera Lo que se va a hacer', 'letra s', 'espera Para deshacer estos cambios', 'tecla Enter', $principal, 'tecla Esc'))
$luego = Get-Valor
Add-Caso 'abre, muestra el detalle con la dirección del proyecto y sale bien' ($x.codigo -eq 0 -and "$($x.fotos.detalle)".Contains($repo)) "$($x.fin) $repo"
Add-Caso 'aplica la opción' ($luego -ceq "$(@{ REG_DWORD = 'DWord'; REG_SZ = 'String' }[$a.tipo_dato]) $($a.valor)" -and $luego -cne $antes) "$antes -> $luego"
$x = Invoke-Teclas $abre @('ventana 120 60', $principal, 'letra r', 'espera Elegí qué respaldos', 'tecla Enter', 'espera Elegí qué cambios', 'tecla Enter', 'espera Lo que se va a revertir', 'letra s', 'espera Resultado', 'tecla Enter', $principal, 'tecla Esc')
$final = Get-Valor; Add-Caso 'la revierte' ($x.codigo -eq 0 -and $final -ceq $antes) "$($x.fin) $luego -> $final"
$quedan = @(Get-ChildItem "$env:SystemRoot\Temp" -Directory -Filter 'OptimizerRebuild-*').Count; Add-Caso 'no deja la copia' ($quedan -eq 0) "$quedan"
Stop-ScheduledTask -TaskName $tarea
$mal = @($casos | Where-Object { -not $_.bien }).Count; $como = $(if ($mal -or $casos.Count -ne 4) { 'FALLA' } else { 'OK' })
[IO.File]::WriteAllText("$env:OPTLAB_SALIDA\resultado.json", (ConvertTo-Json -InputObject ([ordered]@{ resultado = $como; paquete = $huella; opcion = $id; casos = $casos }) -Depth 4))
"RESULTADO: $como, $($casos.Count - $mal)/$($casos.Count)"
if ($como -ceq 'OK') { exit 0 } else { exit 1 }
