# Prueba sin VM de estado-inicial.ps1 con sistemas simulados. Solo ASCII.
# 1) Cada caso de pruebas-estado\ da exactamente su esperado, dos veces, en PowerShell 5.1 y en 7 si esta.
# 2) La salida ya esta en la forma canonica del catalogo (herramientas/contrato/canonico.py, si hay Python).
# 3) Con -Catalogo (el real), lee todos los atomos contra un sistema vacio sin fallar y con la misma salida.
param([string]$Catalogo = '')
$ErrorActionPreference = 'Stop'
$aqui = $PSScriptRoot; $guion = Join-Path $aqui 'estado-inicial.ps1'; $caso = Join-Path $aqui 'pruebas-estado'
$raiz = [IO.Path]::GetFullPath((Join-Path $aqui '..\..\..\..'))
$tmp = Join-Path ([IO.Path]::GetTempPath()) ('estado-' + [guid]::NewGuid().ToString('n').Substring(0, 8))
[void](New-Item $tmp -ItemType Directory)
$motores = @("$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe")
$p7 = Get-Command pwsh -ErrorAction SilentlyContinue; if ($p7) { $motores += $p7.Source }
$py = Get-Command python -ErrorAction SilentlyContinue
$fallas = 0
function Invoke-Guion($m, $cat, $sim, $sal) {
    & $m -NoProfile -ExecutionPolicy Bypass -File $guion -Catalogo $cat -Simulado $sim -Cuenta local_admin -Punto limpio -Sid 'S-1-5-21-1' -Salida $sal
}
function Test-Canonico([string]$f) {
    if (-not $py) { return $true }
    # Sin comillas dobles: PowerShell 5.1 las pierde al pasarle el argumento a un programa
    $c = 'import sys,json;sys.path.insert(0,''herramientas'');from contrato import canonico;b=open(sys.argv[1],''rb'').read();sys.exit(0 if canonico.archivo(json.loads(b.decode(''utf-8''))).encode(''utf-8'')==b else 1)'
    Push-Location $raiz; try { & $py.Source -I -X utf8 -c $c $f; $LASTEXITCODE -eq 0 } finally { Pop-Location }
}
try {
    $i = 0
    foreach ($par in @(@('sistema.json', 'esperado.json'), @('sistema-sin-perfil.json', 'esperado-sin-perfil.json'))) {
        $esperado = [Convert]::ToBase64String([IO.File]::ReadAllBytes((Join-Path $caso $par[1])))
        foreach ($m in $motores) {
            foreach ($vuelta in 1, 2) {
                $i++; $sal = Join-Path $tmp "caso-$i.json"
                Invoke-Guion $m (Join-Path $caso 'catalogo') (Join-Path $caso $par[0]) $sal | Out-Null
                $ok = ($LASTEXITCODE -eq 0) -and (Test-Path $sal) -and ([Convert]::ToBase64String([IO.File]::ReadAllBytes($sal)) -ceq $esperado)
                "{0,-5} {1}, {2}, vuelta {3}" -f $(if ($ok) { 'OK' } else { 'FALLA' }), $par[0], [IO.Path]::GetFileName($m), $vuelta
                if (-not $ok) { $fallas++ }
            }
        }
        $ok = Test-Canonico (Join-Path $caso $par[1])
        "{0,-5} {1} en forma canonica{2}" -f $(if ($ok) { 'OK' } else { 'FALLA' }), $par[1], $(if ($py) { '' } else { ' (sin Python: no se comprobo)' })
        if (-not $ok) { $fallas++ }
    }
    if ($Catalogo) {
        foreach ($m in $motores) {
            $i++; $sal = Join-Path $tmp "real-$i.json"
            $texto = Invoke-Guion $m $Catalogo (Join-Path $caso 'sistema-vacio.json') $sal
            $ok = $LASTEXITCODE -eq 0 -and (Test-Path $sal) -and (Test-Canonico $sal)
            "{0,-5} catalogo real, {1}: {2}" -f $(if ($ok) { 'OK' } else { 'FALLA' }), [IO.Path]::GetFileName($m), ($texto -join ' ')
            if (-not $ok) { $fallas++ }
        }
        $r = @(Get-ChildItem $tmp -Filter 'real-*.json' | ForEach-Object { [Convert]::ToBase64String([IO.File]::ReadAllBytes($_.FullName)) } | Sort-Object -Unique)
        if ($r.Count -ne 1) { 'FALLA catalogo real: la salida cambia entre motores'; $fallas++ } else { 'OK    catalogo real: misma salida en todos los motores' }
    }
}
finally { Remove-Item $tmp -Recurse -Force }
if ($fallas) { "RESULTADO: FALLA ($fallas)"; exit 1 } else { 'RESULTADO: OK'; exit 0 }
