# get.ps1 dentro de la VM del laboratorio, con el programa ya abierto (revisión T-016, B-03). Desde una cuenta común, get.ps1
# pide permiso; acá no hay UAC que lo dé, así que vuelve enseguida. Con el bloqueo de la sesión tomado no tiene que borrar lo
# temporal (la ventana nueva lo copiaría y diría que ya está abierto); sin él, sí. Get: el get.ps1 a probar, dentro del repo.
# Necesita red:
#   powershell -NoProfile -ExecutionPolicy Bypass -File pruebas\laboratorio\laboratorio.ps1 -ConRed -Script pruebas\pester\vm\get-abierto.ps1 -Incluir get.ps1,pruebas\pester [-Argumentos "-Get otra\ruta.ps1"]
param([string]$Get = 'get.ps1')
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\..\..\laboratorio\vm\control.psm1" -Force
Assert-Laboratorio
Import-Module "$PSScriptRoot\..\..\laboratorio\vm\cuentas.psm1" -Force
$casos = @(); function Add-Caso([string]$Nombre, [bool]$Bien, [string]$Nota = '') { $script:casos += [ordered]@{ caso = $Nombre; bien = $Bien }; "$(if ($Bien) { 'bien' } else { 'MAL ' }) $Nombre $Nota" }

$get = Join-Path $env:OPTLAB_REPO $Get; "get.ps1: $((Get-FileHash $get).Hash)"
$fin = "'FUGAS:' + @(Get-Variable Simular, Desde, huella, carpeta, zip, cmd, version, nombre, protocolo, borrar -ErrorAction SilentlyContinue).Count + ' ' + `$ErrorActionPreference + ' ' + `$ProgressPreference"
$comun = New-CuentaLab 'comun'; $d = "$env:PUBLIC\get-abierto"; [void][IO.Directory]::CreateDirectory($d)
Copy-Item $get "$d\get.ps1"; Copy-Item "$PSScriptRoot\..\teclado.ps1" $d; $utf8 = New-Object Text.UTF8Encoding $false
[IO.File]::WriteAllText("$d\programa.txt", "[IO.File]::ReadAllText('$d\get.ps1') | Invoke-Expression; $fin", $utf8)
[IO.File]::WriteAllLines("$d\pasos.txt", [string[]]@('ventana 120 40', 'limite 420', 'espera permiso de administrador', 'espera FUGAS:', 'foto fin'), $utf8)
[void](& "$env:SystemRoot\System32\icacls.exe" $d /grant '*S-1-5-32-545:(OI)(CI)M' 2>&1)
function Get-Suyos { @(Get-ChildItem 'C:\Users' -Directory -Filter 'comun*' | ForEach-Object { Get-ChildItem "$($_.FullName)\AppData\Local\Temp" -Directory -Filter 'OptimizerRebuild-*' -ErrorAction SilentlyContinue }) }
function Stop-Abiertos { Get-CimInstance Win32_Process -Filter "Name='powershell.exe' or Name='pwsh.exe'" | Where-Object { $_.CommandLine -match 'Optimizador|OptimizerRebuild|teclado' -and $_.ProcessId -ne $PID } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue } }
# Corre get.ps1 en la cuenta común. Devuelve las carpetas temporales que dejó y lo último que se vio
function Invoke-Comun {
    Get-Suyos | ForEach-Object { Remove-Item -LiteralPath $_.FullName -Recurse -Force }; Remove-Item "$d\foto-*.txt" -ErrorAction SilentlyContinue
    $w = [Diagnostics.Stopwatch]::StartNew(); $t = Start-ComoCuenta $comun "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe" "-NoProfile -ExecutionPolicy Bypass -File `"$d\teclado.ps1`" -Salida `"$d`""
    $cod = $null; try { $cod = Wait-ComoCuenta $t 600 } catch { $cod = "$_" }
    Stop-Abiertos
    $p = ''; if (Test-Path "$d\foto-fin.txt") { $p = @([IO.File]::ReadAllText("$d\foto-fin.txt") -split "`n" | Where-Object { $_.Trim() }) -join ' / ' }
    @{ suyos = @(Get-Suyos).Count; pantalla = $p; nota = "código $cod en $([int]$w.Elapsed.TotalSeconds) s" }
}

# Con el programa abierto: el bloqueo lo toma la sesión de administrador, como la ventana del programa
$m = New-Object Threading.Mutex($true, 'Global\OptimizerRebuild-Sesion')
try { $x = Invoke-Comun } finally { $m.ReleaseMutex(); $m.Dispose() }
"con el programa abierto: $($x.nota); carpetas $($x.suyos); $($x.pantalla)"
Add-Caso 'con el programa abierto no borra lo temporal y vuelve a la consola' ($x.suyos -eq 1 -and $x.pantalla -match 'FUGAS:0') "carpetas $($x.suyos)"
$x = Invoke-Comun
"sin el programa abierto: $($x.nota); carpetas $($x.suyos); $($x.pantalla)"
Add-Caso 'sin el programa abierto lo borra y vuelve a la consola' ($x.suyos -eq 0 -and $x.pantalla -match 'FUGAS:0') "carpetas $($x.suyos)"

Get-Suyos | ForEach-Object { Remove-Item -LiteralPath $_.FullName -Recurse -Force }
$mal = @($casos | Where-Object { -not $_.bien }).Count; $como = $(if ($mal -or $casos.Count -ne 2) { 'FALLA' } else { 'OK' })
[IO.File]::WriteAllText("$env:OPTLAB_SALIDA\resultado.json", (ConvertTo-Json -InputObject ([ordered]@{ resultado = $como; powershell = "$($PSVersionTable.PSVersion)"; casos = $casos }) -Depth 5), $utf8)
"RESULTADO: $como, $($casos.Count - $mal)/$($casos.Count)"
