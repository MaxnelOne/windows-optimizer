# Prueba simulada (en el equipo, sin VM) del freno de correr.ps1 cuando la tarea de la prueba queda en cola. Solo ASCII.
# Saca el bloque $frenoEnCola de correr.ps1 tal cual y lo llama con estados simulados y un MSchedExe falso que
# anota con que argumento lo llamaron. Windows no deja provocar el estado Queued a pedido.
$ErrorActionPreference = 'Stop'
$correr = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\correr.ps1'))
$ast = [Management.Automation.Language.Parser]::ParseFile($correr, [ref]$null, [ref]$null)
$asig = $ast.FindAll({ param($n) $n -is [Management.Automation.Language.AssignmentStatementAst] -and $n.Left.Extent.Text -eq '$frenoEnCola' }, $true) | Select-Object -First 1
if (-not $asig) { 'FALLA: no esta $frenoEnCola en correr.ps1'; exit 1 }
$freno = [scriptblock]::Create($asig.Right.Extent.Text.Trim().TrimStart('{').TrimEnd('}'))
$tmp = Join-Path ([IO.Path]::GetTempPath()) ('freno-' + [guid]::NewGuid().ToString('n').Substring(0, 8)); [void](New-Item $tmp -ItemType Directory)
$falso = Join-Path $tmp 'MSchedExe.cmd'; $marca = Join-Path $tmp 'llamado.txt'
[IO.File]::WriteAllText($falso, "@echo %1>>`"$marca`"`r`n", [Text.Encoding]::ASCII)
$fallas = 0
function Test-Caso($nombre, $estado, $ruta, $esperaFreno) {
    if (Test-Path $marca) { Remove-Item $marca }
    $r = & $freno $estado $ruta
    $llamado = if (Test-Path $marca) { (Get-Content $marca) -join ',' } else { '' }
    $ok = ($r -eq $esperaFreno) -and ($llamado -eq $(if ($esperaFreno) { 'Stop' } else { '' }))
    "{0,-5} {1}: devolvio {2}, MSchedExe llamado con '{3}'" -f $(if ($ok) { 'OK' } else { 'FALLA' }), $nombre, $r, $llamado
    if (-not $ok) { $script:fallas++ }
}
try {
    Test-Caso 'en cola' 'Queued' $falso $true
    Test-Caso 'corriendo' 'Running' $falso $false
    Test-Caso 'lista' 'Ready' $falso $false
    Test-Caso 'sin estado (cuenta administrador)' $null $falso $false
    Test-Caso 'en cola sin MSchedExe' 'Queued' (Join-Path $tmp 'no-existe.exe') $false
    # Y sigue: dos vueltas seguidas en cola frenan las dos veces, sin trabarse
    Test-Caso 'en cola, segunda vuelta' 'Queued' $falso $true
}
finally { Remove-Item $tmp -Recurse -Force }
if ($fallas) { "RESULTADO: FALLA ($fallas)"; exit 1 } else { 'RESULTADO: OK'; exit 0 }
