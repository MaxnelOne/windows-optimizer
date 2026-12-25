# Prueba de correr.ps1 (T-030): el freno del mantenimiento automatico. Solo ASCII.
# Arranca el mantenimiento a proposito, lo frena con la misma orden que correr.ps1 (MSchedExe Stop), mide cuanto
# tarda en quedar quieto y comprueba que su configuracion queda igual (no queda nada cambiado).
# Activo = tareas que empezaron a correr despues de arrancarlo (las que lanza el mantenimiento).
Import-Module "$PSScriptRoot\..\..\vm\control.psm1" -Force
Assert-Laboratorio
$ErrorActionPreference = 'Stop'
$m = "$env:SystemRoot\System32\MSchedExe.exe"
$clave = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Schedule\Maintenance'
function Get-Config { $o = Get-ItemProperty $clave -ErrorAction SilentlyContinue; if (-not $o) { return '(sin valores)' }; ($o.PSObject.Properties | Where-Object Name -notlike 'PS*' | Sort-Object Name | ForEach-Object { "$($_.Name)=$(if ($_.Value -is [byte[]]) { [BitConverter]::ToString($_.Value) } else { $_.Value })" }) -join '; ' }
function Get-Corriendo { @(Get-ScheduledTask | Where-Object { $_.State -eq 'Running' -and $_.TaskName -ne 'OptLab-Prueba' } | ForEach-Object { $_.TaskPath + $_.TaskName }) }
$antes = Get-Config; "config antes: $antes"
$base = Get-Corriendo; "corriendo al empezar: $($base -join ', ')"
foreach ($n in 'Regular Maintenance', 'Maintenance Configurator', 'Idle Maintenance') {
    $t = Get-ScheduledTask -TaskPath '\Microsoft\Windows\TaskScheduler\' -TaskName $n -ErrorAction SilentlyContinue
    if ($t) { "tarea ${n}: $($t.State); accion: $(($t.Actions | ForEach-Object { "$($_.Execute) $($_.Arguments)" }) -join ' | ')" }
}
$o = & $m Start 2>&1; "MSchedExe Start: codigo $LASTEXITCODE $o"
$t = [Diagnostics.Stopwatch]::StartNew(); $nuevas = @()
while ($t.Elapsed.TotalSeconds -lt 45) { $nuevas = @(Get-Corriendo | Where-Object { $_ -notin $base }); if ($nuevas.Count) { break }; Start-Sleep -Milliseconds 500 }
"activo a los {0:N1} s: {1}" -f $t.Elapsed.TotalSeconds, ($nuevas -join ', ')
if (-not $nuevas.Count) { 'SIN PROBAR: el mantenimiento no lanzo tareas en 45 s (nada que frenar)' }
$t.Restart(); $o = & $m Stop 2>&1; "MSchedExe Stop: codigo $LASTEXITCODE $o"
$resto = @()
while ($t.Elapsed.TotalSeconds -lt 60) { $resto = @(Get-Corriendo | Where-Object { $_ -in $nuevas }); if (-not $resto.Count) { break }; Start-Sleep -Milliseconds 500 }
"quieto a los {0:N1} s; siguen: {1}" -f $t.Elapsed.TotalSeconds, ($resto -join ', ')
$despues = Get-Config; "config despues: $despues"
$ok = $nuevas.Count -and -not $resto.Count -and ($antes -ceq $despues)
"RESULTADO: $(if ($ok) { 'OK' } else { 'FALLA' })"
if ($ok) { exit 0 } else { exit 1 }
