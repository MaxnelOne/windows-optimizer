# Prueba automática de Privacidad.ps1 dentro de Windows Sandbox.
# La ejecuta Prueba.wsb al iniciar el Sandbox. Deja los resultados en C:\Resultados
# (carpeta compartida con el equipo real) y nunca corre fuera del Sandbox.

$ErrorActionPreference = 'Continue'
$script = 'C:\Prueba\Privacidad.ps1'
$res = 'C:\Resultados'
New-Item -ItemType Directory -Force -Path $res | Out-Null
Start-Transcript -Path (Join-Path $res 'transcripcion.txt') -Force | Out-Null

if ($env:USERNAME -ne 'WDAGUtilityAccount') {
    Write-Host 'Esta prueba solo corre dentro de Windows Sandbox.' -ForegroundColor Red
    Stop-Transcript | Out-Null
    return
}

$respaldo = Join-Path $res 'respaldo.json'
function Invoke-Paso([string]$titulo, [string[]]$argumentos) {
    Write-Host "== $titulo" -ForegroundColor Cyan
    $sw = [Diagnostics.Stopwatch]::StartNew()
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $script -Respaldo $respaldo @argumentos 2>&1 |
        Out-File -FilePath (Join-Path $res ("salida_" + ($titulo -replace '\W', '_') + '.txt')) -Encoding UTF8
    Write-Host ("   {0:n0} s" -f $sw.Elapsed.TotalSeconds)
}

Invoke-Paso '1 estado inicial'        @('-Exportar', "$res\1_antes.csv")
Invoke-Paso '2 activar todo'          @('-Activar', '*', '-Forzar')
Invoke-Paso '3 estado activado'       @('-Exportar', "$res\2_activado.csv")
Invoke-Paso '4 desactivar todo'       @('-Desactivar', '*', '-Forzar')
Invoke-Paso '5 estado revertido'      @('-Exportar', "$res\3_revertido.csv")
Invoke-Paso '6 activar irreversibles' @('-Activar', '*', '-IncluirIrreversibles', '-Forzar')
Invoke-Paso '7 estado final'          @('-Exportar', "$res\4_final.csv")

# ---- PASADA B: Windows 10 simulado (build 19045) ----
# Verifica, con -Listar (una fila por opción) y un respaldo propio, que las opciones exclusivas
# de Windows 11 queden deshabilitadas y NO se apliquen, y que el resto aplique y revierta.
$resp10 = Join-Path $res 'respaldo_w10.json'
$log10 = Join-Path $res 'salida_win10.txt'
function Run10([string[]]$a) {
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $script -Respaldo $resp10 -BuildSimulado 19045 @a 2>&1 | Out-File -FilePath $log10 -Append -Encoding UTF8
}
function List10([string]$csv) {
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "& '$script' -Respaldo '$resp10' -BuildSimulado 19045 -Listar | Export-Csv -NoTypeInformation -Encoding UTF8 '$csv'" 2>&1 | Out-File -FilePath $log10 -Append -Encoding UTF8
}
Write-Host '== PASADA B: Windows 10 simulado (build 19045)' -ForegroundColor Magenta
List10 "$res\w10_antes.csv"
Run10 @('-Activar', '*', '-Forzar')
List10 "$res\w10_activado.csv"
Run10 @('-Desactivar', '*', '-Forzar')
List10 "$res\w10_revertido.csv"

# ---- resumen ----
$antes = Import-Csv "$res\1_antes.csv"
$act   = Import-Csv "$res\2_activado.csv"
$rev   = Import-Csv "$res\3_revertido.csv"
$fin   = Import-Csv "$res\4_final.csv"
$r = New-Object System.Collections.Generic.List[string]
$r.Add("Prueba de Privacidad.ps1 en Windows Sandbox - $(Get-Date -Format 'yyyy-MM-dd HH:mm')")
$r.Add("Windows: $((Get-CimInstance Win32_OperatingSystem).Caption) $((Get-CimInstance Win32_OperatingSystem).BuildNumber)")
$r.Add('')
foreach ($par in @(@('Antes', $antes), @('Activado', $act), @('Revertido', $rev), @('Final (con irreversibles)', $fin))) {
    $g = $par[1]
    $op = $g | Group-Object Id | ForEach-Object { $_.Group[0].EstadoOpcion } | Group-Object | ForEach-Object { "$($_.Name)=$($_.Count)" }
    $r.Add(('{0,-26} acciones cumplen {1,4} de {2}   ajustes: {3}' -f $par[0], @($g | Where-Object Cumple -eq 'True').Count, $g.Count, ($op -join ' ')))
}
$r.Add('')

# Acciones que no quedaron en "privado" después de activar
$noAct = @(for ($i = 0; $i -lt $act.Count; $i++) { if ($act[$i].Cumple -eq 'False') { $act[$i] } })
$r.Add("Acciones que NO quedaron en privado tras activar: $($noAct.Count)")
$noAct | Select-Object -First 60 | ForEach-Object { $r.Add("  $($_.Id) | $($_.Tipo) | $($_.Que) | actual=$($_.Actual) | privado=$($_.Privado)") }
$r.Add('')

# Acciones cuyo valor revertido difiere del inicial
$dif = @(for ($i = 0; $i -lt $antes.Count; $i++) {
    # Las limpiezas (tipo 'limpiar') no se aplican en la pasada normal y su "Actual" es un tamaño
    # vivo que varía entre lecturas: no cuentan como diferencia de reversión.
    if ($antes[$i].Tipo -ne 'limpiar' -and $antes[$i].Actual -ne $rev[$i].Actual) { [pscustomobject]@{ Id = $antes[$i].Id; Tipo = $antes[$i].Tipo; Que = $antes[$i].Que; Antes = $antes[$i].Actual; Revertido = $rev[$i].Actual } }
})
$r.Add("Acciones que al revertir NO volvieron al valor inicial: $($dif.Count)")
$dif | Select-Object -First 80 | ForEach-Object { $r.Add("  $($_.Id) | $($_.Tipo) | $($_.Que) | antes=$($_.Antes) | revertido=$($_.Revertido)") }
$r.Add('')

# ---- resumen de la pasada Windows 10 simulado (una fila por opción, -Listar) ----
$la = Import-Csv "$res\w10_antes.csv"; $lb = Import-Csv "$res\w10_activado.csv"; $lr = Import-Csv "$res\w10_revertido.csv"
$g11 = @($la | Where-Object { $_.Estado -eq 'Solo Win11' })
$g11ids = @($g11 | ForEach-Object { $_.Id })
# ¿alguna 'Solo Win11' dejó de estar deshabilitada tras activar todo? (no debería)
$apMal = @($lb | Where-Object { $g11ids -contains $_.Id -and $_.Estado -ne 'Solo Win11' })
# reversión por opción (excluyendo irreversibles, que no vuelven): estado antes vs revertido
$hRev = @{}; foreach ($x in $lr) { $hRev[$x.Id] = $x.Estado }
$difw = @($la | Where-Object { $_.Irreversible -ne 'True' -and $hRev[$_.Id] -ne $_.Estado })
$r.Add('WINDOWS 10 SIMULADO (build 19045):')
$r.Add("  total opciones listadas: $($la.Count)")
$r.Add("  opciones 'Solo Win11' (deshabilitadas): $($g11.Count)   (esperado 16)")
$r.Add("  de esas, habilitadas/aplicadas POR ERROR tras -Activar *: $($apMal.Count)   (debe ser 0)")
$r.Add("  opciones reversibles que NO volvieron a su estado inicial: $($difw.Count)   (debe ser 0)")
$difw | Select-Object -First 40 | ForEach-Object { $r.Add("  dif: $($_.Id) | antes=$($_.Estado) | revertido=$($hRev[$_.Id])") }
$r.Add('')

$avisos = Get-ChildItem $res -Filter 'salida_*' | ForEach-Object { Get-Content $_.FullName } | Where-Object { $_ -match 'ADVERTENCIA|WARNING|Exception|error' }
$r.Add("Avisos y errores en la salida: $(@($avisos).Count)")
$avisos | Select-Object -First 60 | ForEach-Object { $r.Add("  $_") }

$r | Set-Content -Path (Join-Path $res 'resumen.txt') -Encoding UTF8
'LISTO' | Set-Content -Path (Join-Path $res 'listo.txt')
Stop-Transcript | Out-Null

# Apagar el Sandbox al terminar (solo corre dentro del Sandbox; se comprobó arriba).
shutdown.exe /s /t 5
