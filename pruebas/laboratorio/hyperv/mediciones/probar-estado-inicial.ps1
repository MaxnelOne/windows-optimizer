# Prueba sin VM de estado-inicial.ps1 con un sistema simulado. Solo ASCII.
# 1) El caso chico de pruebas-estado\ da exactamente esperado.json, dos veces, en PowerShell 5.1 y en 7 si esta.
# 2) Con -Catalogo (el real), lee todos los atomos contra un sistema vacio sin fallar.
param([string]$Catalogo = '')
$ErrorActionPreference = 'Stop'
$aqui = $PSScriptRoot; $guion = Join-Path $aqui 'estado-inicial.ps1'; $caso = Join-Path $aqui 'pruebas-estado'
$tmp = Join-Path ([IO.Path]::GetTempPath()) ('estado-' + [guid]::NewGuid().ToString('n').Substring(0, 8))
[void](New-Item $tmp -ItemType Directory)
$motores = @("$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe")
$p7 = Get-Command pwsh -ErrorAction SilentlyContinue; if ($p7) { $motores += $p7.Source }
$esperado = [IO.File]::ReadAllBytes((Join-Path $caso 'esperado.json'))
$fallas = 0
try {
    $i = 0
    foreach ($m in $motores) {
        foreach ($vuelta in 1, 2) {
            $i++; $sal = Join-Path $tmp "caso-$i.json"
            & $m -NoProfile -ExecutionPolicy Bypass -File $guion -Catalogo (Join-Path $caso 'catalogo') -Simulado (Join-Path $caso 'sistema.json') -Salida $sal | Out-Null
            $ok = ($LASTEXITCODE -eq 0) -and (Test-Path $sal) -and ([Convert]::ToBase64String([IO.File]::ReadAllBytes($sal)) -ceq [Convert]::ToBase64String($esperado))
            "{0,-5} caso chico, {1}, vuelta {2}" -f $(if ($ok) { 'OK' } else { 'FALLA' }), [IO.Path]::GetFileName($m), $vuelta
            if (-not $ok) { $fallas++ }
        }
    }
    if ($Catalogo) {
        foreach ($m in $motores) {
            $i++; $sal = Join-Path $tmp "real-$i.json"
            $texto = & $m -NoProfile -ExecutionPolicy Bypass -File $guion -Catalogo $Catalogo -Simulado (Join-Path $caso 'sistema-vacio.json') -Salida $sal
            $ok = $LASTEXITCODE -eq 0 -and (Test-Path $sal)
            "{0,-5} catalogo real, {1}: {2}" -f $(if ($ok) { 'OK' } else { 'FALLA' }), [IO.Path]::GetFileName($m), ($texto -join ' ')
            if (-not $ok) { $fallas++ }
        }
        $r = @(Get-ChildItem $tmp -Filter 'real-*.json' | ForEach-Object { [Convert]::ToBase64String([IO.File]::ReadAllBytes($_.FullName)) } | Sort-Object -Unique)
        if ($r.Count -ne 1) { "FALLA catalogo real: la salida cambia entre motores"; $fallas++ } else { 'OK    catalogo real: misma salida en todos los motores' }
    }
}
finally { Remove-Item $tmp -Recurse -Force }
if ($fallas) { "RESULTADO: FALLA ($fallas)"; exit 1 } else { 'RESULTADO: OK'; exit 0 }
