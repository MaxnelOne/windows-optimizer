# Diagnóstico: mide cuánto tarda en leer el estado de cada opción (solo lectura).
$src = Get-Content -Raw -Encoding UTF8 (Join-Path $PSScriptRoot '..\Privacidad.ps1')
# Cargar solo las funciones, sin ejecutar el bloque de inicio.
$corte = $src.IndexOf('# Vuelve a abrir el script con permisos de administrador')
$Datos = (Resolve-Path (Join-Path $PSScriptRoot '..\privacidad.json')).Path
$Respaldo = Join-Path $env:TEMP 'medir-respaldo.json'
$codigo = $src.Substring(0, $corte) -replace '(?s)^.*?\nSet-StrictMode', 'Set-StrictMode'
. ([scriptblock]::Create($codigo))
$opciones = Import-Opciones
$i = 0
foreach ($o in $opciones) {
    $i++
    $t = [Diagnostics.Stopwatch]::StartNew()
    Write-Host ("{0,3} {1,-60} " -f $i, $o.Id) -NoNewline
    Update-Estado $o
    Write-Host ("{0,6} ms" -f $t.ElapsedMilliseconds)
}
