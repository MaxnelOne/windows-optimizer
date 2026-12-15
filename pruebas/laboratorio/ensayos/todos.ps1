# Corre los ensayos, cada uno en su proceso, y junta sus resultados. Se lanza con laboratorio.ps1. Solo ASCII.
#   -Cuales 1,3   solo esos
param([string]$Cuales = '1,2,3,4,5,6,7,8')
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\..\vm\control.psm1" -Force
Assert-Laboratorio
$ps = "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"
$r = [ordered]@{ ensayos = @() }; $mal = 0
foreach ($n in $Cuales -split ',') {
    $a = @(Get-ChildItem "$PSScriptRoot\$n-*.ps1")[0]; $nombre = $a.BaseName
    $t = [Diagnostics.Stopwatch]::StartNew(); $ErrorActionPreference = 'Continue'
    & $ps -NoProfile -NonInteractive -ExecutionPolicy Bypass -File $a.FullName 2>&1 | ForEach-Object { "$_" }
    $codigo = $LASTEXITCODE; $ErrorActionPreference = 'Stop'
    "  ($codigo, $([Math]::Round($t.Elapsed.TotalSeconds, 1)) s)"
    $j = "$env:OPTLAB_SALIDA\$nombre.json"
    if ($codigo -or -not [IO.File]::Exists($j)) { $mal++; $r.ensayos += [ordered]@{ ensayo = $nombre; error = 'no termino' } }
    else { $r.ensayos += ([IO.File]::ReadAllText($j) | ConvertFrom-Json) }
}
[IO.File]::WriteAllText("$env:OPTLAB_SALIDA\resultado.json", (ConvertTo-Json -InputObject $r -Depth 10))
exit $mal
