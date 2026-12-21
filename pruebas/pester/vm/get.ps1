# get.ps1 dentro de la VM del laboratorio, como lo usa una persona: lo lee con "| iex", baja el .zip publicado, aplica una
# opción, la revierte y no deja nada. ESCRIBE EN EL REGISTRO: fuera de la VM el control termina el proceso. Necesita red:
#   powershell -NoProfile -ExecutionPolicy Bypass -File pruebas\laboratorio\laboratorio.ps1 -ConRed -Script pruebas\pester\vm\get.ps1 -Incluir get.ps1,src\powershell,catalogo,pruebas\pester
# En la VM no hay UAC: la consola ya es de administrador y el programa corre en ella; la ventana elevada se prueba aparte.
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\..\..\laboratorio\vm\control.psm1" -Force
Assert-Laboratorio
Import-Module "$PSScriptRoot\..\..\laboratorio\vm\cuentas.psm1" -Force
Import-Module "$PSScriptRoot\..\teclado.psm1"
Import-Module "$env:OPTLAB_REPO\src\powershell\OptimizerRebuild.psm1" -DisableNameChecking
. "$PSScriptRoot\..\recorrido.ps1"
$casos = @(); function Add-Caso([string]$Nombre, [bool]$Bien, [string]$Nota = '') { $script:casos += [ordered]@{ caso = $Nombre; bien = $Bien }; "$(if ($Bien) { 'bien' } else { 'MAL ' }) $Nombre $Nota" }

# La consola de la VM ya es de administrador: el programa no sabe quién lo abrió, lo dice al empezar y no ofrece cambios de
# una sola cuenta. Se usa la primera opción de equipo con un solo cambio y sin aplicar
$sid = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
$catalogo = Open-Catalogo "$env:OPTLAB_REPO\catalogo"; $sim = ConvertTo-Simulado (New-Sistema $catalogo $null) $catalogo.Atomos; $app = New-App $catalogo $sim (Open-Sesion $sim) @{}
$id = @($app.Arbol.Visibles | Where-Object { $c = $app.PorCaracteristica[$_]; $a = $catalogo.PorId[$c.atomos[0]]; $c.atomos.Count -eq 1 -and $a.objetivo.colmena -ceq 'HKLM' -and $app.Detecciones[$a.id] -ceq 'no_aplicado' })[0]
$a = $catalogo.PorId[$app.PorCaracteristica[$id].atomos[0]]; "opción $id, $($a.objetivo.ruta)\$($a.objetivo.nombre)"
function Get-Valor { $k = [Microsoft.Win32.Registry]::LocalMachine.OpenSubKey($a.objetivo.ruta); if (-not $k) { return 'sin clave' }; $v = $k.GetValue($a.objetivo.nombre); if ($null -eq $v) { 'sin valor' } else { "$($k.GetValueKind($a.objetivo.nombre)) $v" }; $k.Dispose() }
function Get-Restos { @(@(Get-ChildItem ([IO.Path]::GetTempPath()) -Directory -Filter 'OptimizerRebuild-*') + @(Get-ChildItem "$env:SystemRoot\Temp" -Directory -Filter 'OptimizerRebuild-*')).Count }
# Igual que "irm ... | iex", con el texto del repo. Al final dice si quedó algo suelto en la consola
$get = "$env:OPTLAB_REPO\get.ps1"; $fin = "'FUGAS:' + @(Get-Variable Simular, Desde, huella, carpeta, zip, cmd -ErrorAction SilentlyContinue).Count + ' ' + `$ErrorActionPreference + ' ' + `$ProgressPreference"
$iex = "[IO.File]::ReadAllText('$get') | Invoke-Expression; $fin"; $principal = 'espera Esc: salir'; $aviso = 'espera Antes de empezar', 'tecla Enter'
# Lo que quede abierto si una prueba se corta no tiene que mezclarse con la siguiente
function Stop-Abiertos { Get-CimInstance Win32_Process -Filter "Name='powershell.exe' or Name='pwsh.exe'" | Where-Object { $_.CommandLine -match 'Optimizador|OptimizerRebuild|teclado' -and $_.ProcessId -ne $PID } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue } }
$restos0 = Get-Restos; $antes = Get-Valor; $teclas = @(Get-Recorrido $app $id); $hasta = [array]::IndexOf($teclas, 'Espacio')
$x = Invoke-Teclas $iex (@('ventana 120 60', 'espera Esta consola es de administrador', 'foto admin') + $aviso + @($principal) + @(ConvertTo-Pasos $teclas[0..($hasta - 1)]) + @('tecla Espacio', 'espera (1 en Sí)', 'letra a', 'espera Lo que se va a hacer', 'letra s', 'espera Para deshacer estos cambios', 'tecla Enter', $principal, 'tecla Esc', 'espera FUGAS:', 'foto fin')) 600
Stop-Abiertos; $luego = Get-Valor
Add-Caso 'con | iex baja, comprueba, abre y aplica la opción' ($luego -ceq "$(@{ REG_DWORD = 'DWord'; REG_SZ = 'String' }[$a.tipo_dato]) $($a.valor)" -and $luego -cne $antes) "$($x.fin) | $antes -> $luego"
Add-Caso 'en una consola de administrador avisa antes de abrir' (("$($x.fotos.admin)" -replace '\s', '').Contains(('Esta consola es de administrador: las opciones de tu cuenta no se van a mostrar. Para verlas, pegá el comando en una PowerShell común.' -replace '\s', '')))
Add-Caso 'no deja variables ni preferencias en la consola' ("$($x.fotos.fin)" -match 'FUGAS:0 Continue Continue') "$(("$($x.fotos.fin)" -split "`n" | Where-Object { $_ -match 'FUGAS' }) -join ' ')"
$x = Invoke-Teclas $iex (@('ventana 120 60') + $aviso + @($principal, 'letra r', 'espera Elegí qué respaldos', 'tecla Enter', 'espera Elegí qué cambios', 'tecla Enter', 'espera Lo que se va a revertir', 'letra s', 'espera Resultado', 'tecla Enter', $principal, 'tecla Esc', 'espera FUGAS:')) 600
Stop-Abiertos; $final = Get-Valor; Add-Caso 'con | iex la revierte' ($final -ceq $antes) "$($x.fin) | $luego -> $final"
$x = Invoke-Teclas "& ([scriptblock]::Create([IO.File]::ReadAllText('$get'))) -Simular; $fin" (@('ventana 120 60', $principal, 'foto sim', 'tecla Esc', 'espera FUGAS:')) 600; Stop-Abiertos
Add-Caso 'con -Simular abre en simulación y no cambia nada' ("$($x.fotos.sim)" -match 'Simulación' -and (Get-Valor) -ceq $antes) "$($x.fin)"
# Antes del caso de la cuenta común: ahí la prueba cierra de golpe la ventana que abre el pedido, y esa deja su copia
Add-Caso 'no deja carpetas temporales' ((Get-Restos) -eq $restos0) "antes $restos0, después $(Get-Restos)"
# Desde una cuenta común hay que pedir permiso, y acá no hay UAC que lo dé: lo que vea la persona tiene que decir que no
# siguió, y get.ps1 tiene que volver a la consola sin dejar su carpeta
$comun = New-CuentaLab 'comun'; $d = "$env:PUBLIC\get-comun"; [void][IO.Directory]::CreateDirectory($d)
Copy-Item $get, "$PSScriptRoot\..\teclado.ps1" $d; $utf8 = New-Object Text.UTF8Encoding $false
[IO.File]::WriteAllText("$d\programa.txt", "[IO.File]::ReadAllText('$d\get.ps1') | Invoke-Expression; $fin", $utf8)
[IO.File]::WriteAllLines("$d\pasos.txt", [string[]]@('ventana 120 40', 'limite 420', 'espera permiso de administrador', 'foto pedido', 'espera FUGAS:', 'foto fin'), $utf8)
$icacls = & "$env:SystemRoot\System32\icacls.exe" $d /grant '*S-1-5-32-545:(OI)(CI)M' 2>&1
$w2 = [Diagnostics.Stopwatch]::StartNew(); $tarea = Start-ComoCuenta $comun "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe" "-NoProfile -ExecutionPolicy Bypass -File `"$d\teclado.ps1`" -Salida `"$d`""
$cod = $null; try { $cod = Wait-ComoCuenta $tarea 600 } catch { $cod = "$_" }
# Lo que haya abierto el pedido en esa cuenta: cuál ventana y con qué
$otras = @(Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" | Where-Object { $_.CommandLine -match 'OptimizerRebuild|Optimizador' } | ForEach-Object { $o = Invoke-CimMethod -InputObject $_ -MethodName GetOwner; "$($o.User) $($_.CommandLine.Substring(0, [Math]::Min(120, $_.CommandLine.Length)))" }); Stop-Abiertos
$pantalla = ''; foreach ($n in 'pedido', 'fin') { if (Test-Path "$d\foto-$n.txt") { $pantalla += "[$n] " + (@([IO.File]::ReadAllText("$d\foto-$n.txt") -split "`n" | Where-Object { $_.Trim() }) -join ' / ') + ' ' } }
$suyos = @(Get-ChildItem 'C:\Users' -Directory -Filter 'comun*' | ForEach-Object { Get-ChildItem "$($_.FullName)\AppData\Local\Temp" -Directory -Filter 'OptimizerRebuild-*' -ErrorAction SilentlyContinue }).Count
"cuenta común: código $cod en $([int]$w2.Elapsed.TotalSeconds) s; $pantalla"; "ventanas que abrió el pedido: $(if ($otras) { $otras -join ' | ' } else { 'ninguna' })"
Add-Caso 'desde una cuenta común pide permiso, vuelve a la consola y no deja su carpeta' ($pantalla -match 'FUGAS:0' -and $suyos -eq 0) "carpetas $suyos, $([int]$w2.Elapsed.TotalSeconds) s"
$mal = @($casos | Where-Object { -not $_.bien }).Count; $como = $(if ($mal -or $casos.Count -ne 7) { 'FALLA' } else { 'OK' })
[IO.File]::WriteAllText("$env:OPTLAB_SALIDA\resultado.json", (ConvertTo-Json -InputObject ([ordered]@{ resultado = $como; powershell = "$($PSVersionTable.PSVersion)"; opcion = $id; casos = $casos }) -Depth 4))
"RESULTADO: $como, $($casos.Count - $mal)/$($casos.Count)"
if ($como -ceq 'OK') { exit 0 } else { exit 1 }