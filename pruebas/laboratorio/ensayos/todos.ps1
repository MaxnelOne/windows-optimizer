# Corre los ensayos, cada uno en su proceso, y junta sus resultados. Se lanza con laboratorio.ps1. Solo ASCII.
#   -Cuales 1,3      solo esos
#   -Carpeta ruta    otros ensayos, dentro del repo; lo usa pruebas\fallos-provocados.ps1
# Termina con la cantidad de ensayos que no estan bien: 0 solo si todos terminaron, con todos sus casos y sin fallas.
param([string]$Cuales = '1,2,3,4,5,6,7,8', [string]$Carpeta)
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\..\vm\control.psm1" -Force
Assert-Laboratorio
$donde = $PSScriptRoot; if ($Carpeta) { $donde = Join-Path $env:OPTLAB_REPO $Carpeta }
$ps = [Diagnostics.Process]::GetCurrentProcess().MainModule.FileName  # el mismo motor: 5.1 o 7
$r = [ordered]@{ resultado = ''; mal = @(); ensayos = @() }
"Motor: PowerShell $($PSVersionTable.PSVersion)"
foreach ($n in $Cuales -split ',') {
    $a = @(Get-ChildItem "$donde\$($n.Trim())-*.ps1")
    if ($a.Count -ne 1) { $r.mal += "${n}: hay $($a.Count) ensayos con ese numero"; continue }
    $nombre = $a[0].BaseName; $j = "$env:OPTLAB_SALIDA\$nombre.json"; [IO.File]::Delete($j)
    $t = [Diagnostics.Stopwatch]::StartNew(); $ErrorActionPreference = 'Continue'
    & $ps -NoProfile -NonInteractive -ExecutionPolicy Bypass -File $a[0].FullName 2>&1 | ForEach-Object { "$_" }
    $codigo = $LASTEXITCODE; $ErrorActionPreference = 'Stop'
    "  ($codigo, $([Math]::Round($t.Elapsed.TotalSeconds, 1)) s)"
    $e = $null; try { $e = [IO.File]::ReadAllText($j) | ConvertFrom-Json } catch { }
    if (-not $e) { $r.mal += "${nombre}: no termino (codigo $codigo)"; continue }
    $r.ensayos += $e
    # Los casos se cuentan de nuevo aca: no alcanza con lo que diga el ensayo de si mismo
    $casos = @($e.detalle).Count; $bien = @($e.detalle | Where-Object { $_.bien -eq $true }).Count
    if ($casos -ne $e.esperados -or -not $casos) { $r.mal += "${nombre}: corrieron $casos casos de $($e.esperados)" }
    elseif ($bien -ne $casos) { $r.mal += "${nombre}: $bien/$casos casos bien" }
    elseif ($codigo) { $r.mal += "${nombre}: termino con codigo $codigo" }
}
$r.resultado = $(if ($r.mal.Count -or -not $r.ensayos.Count) { 'FALLA' } else { 'OK' })
[IO.File]::WriteAllText("$env:OPTLAB_SALIDA\resultado.json", (ConvertTo-Json -InputObject $r -Depth 10))
$r.mal | ForEach-Object { "MAL $_" }
"RESULTADO: $($r.resultado)"
if ($r.resultado -eq 'OK') { exit 0 } else { exit [Math]::Max(1, $r.mal.Count) }
