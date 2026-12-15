# Ensayo 8 (X-01): el privilegio de copia de seguridad, deja leer lo que Windows niega? SOLO LEE. Solo ASCII.
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\comun.psm1" -Force
Assert-Laboratorio
# Primero como lee hoy un administrador elevado: con el privilegio apagado
[void][Lab]::Privilegio('SeBackupPrivilege', $false); [void][Lab]::Privilegio('SeRestorePrivilege', $false); [void][Lab]::Privilegio('SeSecurityPrivilege', $false)
$negadas = @(); $total = 0
foreach ($r in 'HKLM\SOFTWARE', 'HKLM\SYSTEM', 'HKLM\SAM', 'HKLM\SECURITY', 'HKLM\HARDWARE', 'HKU') {
    if ($r -eq 'HKU') { foreach ($s in 'S-1-5-18', 'S-1-5-19', 'S-1-5-20', $yo) { $negadas += [Lab]::Negadas("HKU\$s"); $total += [Lab]::Recorridas } }
    else { $negadas += [Lab]::Negadas($r); $total += [Lab]::Recorridas }
}
Add-Medida 'claves recorridas' $total; Add-Medida 'claves negadas a un administrador elevado' $negadas.Count
Add-Caso 'hay claves que un administrador no puede leer' $true ($negadas.Count -gt 0)

$h = [IntPtr]::Zero
Add-Dato 'abrir con intencion de respaldo y el privilegio apagado' "error $([Lab]::Abrir($negadas[0], 12, 0x20019, [ref]$h))"
[void][Lab]::Privilegio('SeBackupPrivilege', $true)
$abiertas = 0; $claves = 0; $valores = 0; $errores = 0; $no = @()
foreach ($k in $negadas) { $x = [Lab]::LeerConRespaldo($k); if ($x[3]) { $no += "$($k.Replace($yo, '<SID>')): error $($x[3])" } else { $abiertas++; $claves += $x[0]; $valores += $x[1]; $errores += $x[2] } }
Add-Caso 'con el privilegio se abren todas las negadas' @() $no
Add-Caso 'adentro no quedan claves ni valores sin leer' 0 $errores
Add-Medida 'negadas que se abrieron' $abiertas; Add-Medida 'claves leidas adentro' $claves; Add-Medida 'valores leidos adentro' $valores
Add-Medida 'negadas, por rama' (@($negadas | Group-Object { ($_ -split '\\')[0..3] -join '\' } | Sort-Object Count -Descending | Select-Object -First 25 | ForEach-Object { "$($_.Count) $($_.Name)" }) | ForEach-Object { $_.Replace($yo, '<SID>') })
$def = @($negadas | Where-Object { $_ -match 'Windows Defender|WinDefend|WdFilter|WdNis|WdBoot|Sense' })
Add-Dato 'negadas que son de Defender' @($def | Sort-Object)
Add-Dato 'ramas de Defender que existen en la VM' @('HKLM\SOFTWARE\Microsoft\Windows Defender', 'HKLM\SYSTEM\CurrentControlSet\Services\WinDefend', 'HKLM\SYSTEM\CurrentControlSet\Services\WdFilter' | ForEach-Object { "$_`: $([Lab]::Existe($_))" })
Add-Dato 'Defender en la VM' "servicio $((Get-Service WinDefend).Status), inicio $((Get-Service WinDefend).StartType); controlador WdFilter cargado: $([bool](Get-CimInstance Win32_SystemDriver -Filter "Name='WdFilter' AND State='Running'"))"
Save-Ensayo '8-privilegio-de-copia' 3
