# get.ps1 dentro de la VM del laboratorio, como lo usa una persona: lo lee con "| iex", baja el .zip publicado, aplica una
# opción, la revierte y no deja nada. ESCRIBE EN EL REGISTRO: fuera de la VM el control termina el proceso. Necesita red:
#   powershell -NoProfile -ExecutionPolicy Bypass -File pruebas\laboratorio\laboratorio.ps1 -ConRed -Script pruebas\pester\vm\get.ps1 -Incluir get.ps1,src\powershell,catalogo,pruebas\pester
# En la VM no hay UAC: la consola ya es de administrador y el programa corre en ella; la ventana elevada se prueba aparte.
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\..\..\laboratorio\vm\control.psm1" -Force
Assert-Laboratorio
Import-Module "$PSScriptRoot\..\teclado.psm1"
Import-Module "$env:OPTLAB_REPO\src\powershell\OptimizerRebuild.psm1" -DisableNameChecking
. "$PSScriptRoot\..\recorrido.ps1"
$casos = @(); function Add-Caso([string]$Nombre, [bool]$Bien, [string]$Nota = '') { $script:casos += [ordered]@{ caso = $Nombre; bien = $Bien }; "$(if ($Bien) { 'bien' } else { 'MAL ' }) $Nombre $Nota" }

# La primera opción de usuario con un solo cambio y sin aplicar. Los cambios de usuario van a esta misma cuenta
$sid = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
$catalogo = Open-Catalogo "$env:OPTLAB_REPO\catalogo"; $sim = ConvertTo-Simulado (New-Sistema $catalogo $sid) $catalogo.Atomos; $app = New-App $catalogo $sim (Open-Sesion $sim) @{}
$id = @($app.Arbol.Visibles | Where-Object { $c = $app.PorCaracteristica[$_]; $a = $catalogo.PorId[$c.atomos[0]]; $c.atomos.Count -eq 1 -and $a.objetivo.colmena -ceq 'HKCU' -and $app.Detecciones[$a.id] -ceq 'no_aplicado' })[0]
$a = $catalogo.PorId[$app.PorCaracteristica[$id].atomos[0]]; "opción $id, $($a.objetivo.ruta)\$($a.objetivo.nombre)"
function Get-Valor { $k = [Microsoft.Win32.Registry]::Users.OpenSubKey("$sid\$($a.objetivo.ruta)"); if (-not $k) { return 'sin clave' }; $v = $k.GetValue($a.objetivo.nombre); if ($null -eq $v) { 'sin valor' } else { "$($k.GetValueKind($a.objetivo.nombre)) $v" }; $k.Dispose() }
function Get-Restos { @(@(Get-ChildItem ([IO.Path]::GetTempPath()) -Directory -Filter 'OptimizerRebuild-*') + @(Get-ChildItem "$env:SystemRoot\Temp" -Directory -Filter 'OptimizerRebuild-*')).Count }
# Igual que "irm ... | iex", con el texto del repo. Al final dice si quedó algo suelto en la consola
$get = "$env:OPTLAB_REPO\get.ps1"; $fin = "'FUGAS:' + @(Get-Variable huella, carpeta, zip, cmd -ErrorAction SilentlyContinue).Count + ' ' + `$ErrorActionPreference + ' ' + `$ProgressPreference"
$iex = "[IO.File]::ReadAllText('$get') | Invoke-Expression; $fin"; $principal = 'espera Esc: salir'
$restos0 = Get-Restos; $antes = Get-Valor; $teclas = @(Get-Recorrido $app $id); $hasta = [array]::IndexOf($teclas, 'Espacio')
$x = Invoke-Teclas $iex (@('ventana 120 60', $principal) + @(ConvertTo-Pasos $teclas[0..($hasta - 1)]) + @('tecla Espacio', 'espera (1 en Sí)', 'letra a', 'espera Lo que se va a hacer', 'letra s', 'espera Para deshacer estos cambios', 'tecla Enter', $principal, 'tecla Esc', 'espera FUGAS:', 'foto fin')) 600
$luego = Get-Valor
Add-Caso 'con | iex baja, comprueba, abre y aplica la opción' ($luego -ceq "$(@{ REG_DWORD = 'DWord'; REG_SZ = 'String' }[$a.tipo_dato]) $($a.valor)" -and $luego -cne $antes) "$($x.fin) | $antes -> $luego"
Add-Caso 'no deja variables ni preferencias en la consola' ("$($x.fotos.fin)" -match 'FUGAS:0 Continue Continue') "$(("$($x.fotos.fin)" -split "`n" | Where-Object { $_ -match 'FUGAS' }) -join ' ')"
$x = Invoke-Teclas $iex @('ventana 120 60', $principal, 'letra r', 'espera Elegí qué respaldos', 'tecla Enter', 'espera Elegí qué cambios', 'tecla Enter', 'espera Lo que se va a revertir', 'letra s', 'espera Resultado', 'tecla Enter', $principal, 'tecla Esc', 'espera FUGAS:') 600
$final = Get-Valor; Add-Caso 'con | iex la revierte' ($final -ceq $antes) "$($x.fin) | $luego -> $final"
$x = Invoke-Teclas "& ([scriptblock]::Create([IO.File]::ReadAllText('$get'))) -Simular; $fin" @('ventana 120 60', $principal, 'foto sim', 'tecla Esc', 'espera FUGAS:') 600
Add-Caso 'con -Simular abre en simulación y no cambia nada' ("$($x.fotos.sim)" -match 'Simulación' -and (Get-Valor) -ceq $antes) "$($x.fin)"
Add-Caso 'no deja carpetas temporales' ((Get-Restos) -eq $restos0) "antes $restos0, después $(Get-Restos)"
$mal = @($casos | Where-Object { -not $_.bien }).Count; $como = $(if ($mal -or $casos.Count -ne 5) { 'FALLA' } else { 'OK' })
[IO.File]::WriteAllText("$env:OPTLAB_SALIDA\resultado.json", (ConvertTo-Json -InputObject ([ordered]@{ resultado = $como; powershell = "$($PSVersionTable.PSVersion)"; opcion = $id; casos = $casos }) -Depth 4))
"RESULTADO: $como, $($casos.Count - $mal)/$($casos.Count)"
if ($como -ceq 'OK') { exit 0 } else { exit 1 }