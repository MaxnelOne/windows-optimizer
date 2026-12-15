# Corre Pester dentro de la VM. Se lanza con laboratorio.ps1 (ver README). Solo ASCII.
# Usa el Pester mas nuevo que encuentre. Windows trae el 3.4.0, que escribe "Should Be", sin guion.
param([Parameter(Mandatory)][string]$Ruta)
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\control.psm1" -Force
Assert-Laboratorio

$m = Get-Module -ListAvailable Pester | Sort-Object Version -Descending | Select-Object -First 1
if (-not $m) { throw 'no hay Pester en la VM' }
Import-Module $m.Path
$donde = Join-Path $env:OPTLAB_REPO $Ruta
if (-not (Test-Path -LiteralPath $donde)) { throw "no se copio $Ruta a la VM (falta en -Incluir)" }
if ($m.Version.Major -lt 5) { $p = Invoke-Pester -Script $donde -PassThru; $casos = $p.TestResult }
else { $p = Invoke-Pester -Path $donde -PassThru -Output Detailed; $casos = $p.Tests }
$r = [ordered]@{
    pester     = "$($m.Version)"
    powershell = "$($PSVersionTable.PSVersion.Major).$($PSVersionTable.PSVersion.Minor)"
    total      = $p.TotalCount; bien = $p.PassedCount; mal = $p.FailedCount; salteadas = $p.SkippedCount
    fallas     = @($casos | Where-Object { "$($_.Result)" -eq 'Failed' } | ForEach-Object { "$($_.Describe) $($_.Context) $($_.ExpandedPath) $($_.Name): $($_.FailureMessage)$($_.ErrorRecord)".Trim() })
}
[IO.File]::WriteAllText("$env:OPTLAB_SALIDA\resultado.json", ($r | ConvertTo-Json -Depth 4))
# Cero pruebas encontradas no es un exito
if ($p.FailedCount -or -not $p.PassedCount) { exit 1 } else { exit 0 }
