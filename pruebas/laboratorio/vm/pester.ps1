# Corre Pester dentro de la VM. Se lanza con laboratorio.ps1 (ver README). Solo ASCII.
# Usa el Pester mas nuevo que encuentre. Windows trae el 3.4.0, que escribe "Should Be", sin guion.
#   -Ruta        carpeta o archivo, dentro del repo
#   -Permitidas  archivo del repo con las pruebas que pueden no correr: una por linea, "Describe > Context > It"
# Termina con 0 solo si cada archivo cargo y tiene pruebas, y todas pasaron salvo las permitidas.
param([Parameter(Mandatory)][string]$Ruta, [string]$Permitidas)
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\control.psm1" -Force
Assert-Laboratorio

$termino = $false
try {
    $m = Get-Module -ListAvailable Pester | Sort-Object Version -Descending | Select-Object -First 1
    if (-not $m) { throw 'no hay Pester en la VM' }
    Import-Module $m.Path
    $donde = Join-Path $env:OPTLAB_REPO $Ruta
    if (-not (Test-Path -LiteralPath $donde)) { throw "no se copio $Ruta a la VM (falta en -Incluir)" }
    $lista = @(); if ($Permitidas) { $lista = @([IO.File]::ReadAllLines((Join-Path $env:OPTLAB_REPO $Permitidas)) | ForEach-Object { $_.Trim() } | Where-Object { $_ -and $_[0] -ne '#' }) }
    $r = [ordered]@{ pester = "$($m.Version)"; powershell = "$($PSVersionTable.PSVersion.Major).$($PSVersionTable.PSVersion.Minor)"; resultado = ''; total = 0; bien = 0; permitidas = @(); fallas = @() }
    # De a un archivo: asi se nota el que no cargo o no tiene ninguna prueba
    $archivos = @(Get-ChildItem -LiteralPath $donde -Recurse -File -Filter '*.Tests.ps1' | Sort-Object FullName)
    foreach ($a in $archivos) {
        $corto = $a.FullName.Substring($env:OPTLAB_REPO.Length + 1); $p = $null
        try {
            if ($m.Version.Major -lt 5) { $p = Invoke-Pester -Script $a.FullName -PassThru; $casos = @($p.TestResult) }
            else { $p = Invoke-Pester -Path $a.FullName -PassThru -Output Detailed; $casos = @($p.Tests) }
        }
        catch { $r.fallas += "${corto}: no se pudo correr: $_"; continue }
        if (-not $p -or -not $casos.Count) { $r.fallas += "${corto}: ninguna prueba"; continue }
        # Un "exit" dentro de una prueba corta el archivo y Pester no lo informa: se compara con los It escritos
        $arbol = [Management.Automation.Language.Parser]::ParseFile($a.FullName, [ref]$null, [ref]$null)
        $escritos = @($arbol.FindAll({ param($x) $x -is [Management.Automation.Language.CommandAst] -and $x.GetCommandName() -eq 'It' }, $true)).Count
        if ($casos.Count -lt $escritos) { $r.fallas += "${corto}: corrieron $($casos.Count) pruebas de $escritos escritas" }
        foreach ($x in 'FailedContainersCount', 'FailedBlocksCount') { if ($p.$x) { $r.fallas += "${corto}: $x = $($p.$x)" } }
        foreach ($c in $casos) {
            $r.total++; $que = "$($c.Result)"
            $nombre = $(if ($c.Path) { $c.Path -join ' > ' } else { @($c.Describe, $c.Context, $c.Name | Where-Object { $_ }) -join ' > ' })
            if ($que -eq 'Passed') { $r.bien++ }
            elseif ($que -ne 'Failed' -and $lista -ccontains $nombre) { $r.permitidas += "${que}: $nombre" }
            else { $r.fallas += "${corto}: ${que}: ${nombre}: $($c.FailureMessage)$($c.ErrorRecord)" }
        }
    }
    if (-not $r.bien) { $r.fallas += 'no paso ninguna prueba' }
    $r.resultado = $(if ($r.fallas.Count) { 'FALLA' } else { 'OK' })
    [IO.File]::WriteAllText("$env:OPTLAB_SALIDA\resultado.json", (ConvertTo-Json -InputObject $r -Depth 4))
    $r.fallas | ForEach-Object { "MAL $_" }
    "RESULTADO: $($r.resultado), $($r.bien)/$($r.total)"
    $termino = $true
}
# Un "exit 0" dentro de una prueba cortaria todo y pareceria un exito
finally { if (-not $termino) { [Console]::Out.WriteLine('RESULTADO: FALLA, no termino'); [Console]::Out.Flush(); [Environment]::Exit(1) } }
if ($r.resultado -eq 'OK') { exit 0 } else { exit 1 }
