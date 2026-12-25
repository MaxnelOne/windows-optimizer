# Prueba de correr.ps1 (T-030): una falla puesta al principio y salida cada 5 s durante un minuto. Solo ASCII.
# La falla tiene que verse en la consola del equipo a los pocos segundos, no al final; el script termina con 1.
Import-Module "$PSScriptRoot\..\..\vm\control.psm1" -Force
Assert-Laboratorio
$t = [Diagnostics.Stopwatch]::StartNew()
Start-Sleep -Seconds 2
[Console]::Error.WriteLine("FALLA TEMPRANA a proposito, a los $([int]$t.Elapsed.TotalSeconds) s")
for ($i = 1; $i -le 12; $i++) { Start-Sleep -Seconds 5; "linea $i a los $([int]$t.Elapsed.TotalSeconds) s" }
exit 1
