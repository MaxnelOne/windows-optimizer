# Prueba de correr.ps1: imprime, se calla y falla, en menos de un minuto. Solo ASCII.
# Con -Silencio 0.25 la corrida se corta por silencio (estado cortado); con el valor por defecto, termina con 1.
Import-Module "$PSScriptRoot\..\..\vm\control.psm1" -Force
Assert-Laboratorio
1..3 | ForEach-Object { "linea $_ de la prueba de silencio"; Start-Sleep -Seconds 4 }
'ahora me callo'
Start-Sleep -Seconds 40
'fallo a proposito'
exit 1
