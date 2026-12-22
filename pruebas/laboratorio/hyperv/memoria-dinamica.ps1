<#
.SYNOPSIS
Pasa una VM del laboratorio a memoria dinamica y rehace su punto "limpio", para que entren dos a la vez.

.DESCRIPTION
El punto limpio guarda la memoria de la VM con su configuracion: para cambiar la memoria hay que rehacerlo.
Vuelve al disco del punto limpio sin su memoria guardada, pone memoria dinamica, arranca Windows, espera la calma y toma el
punto nuevo. El punto viejo no se borra: queda con el nombre "estatica" y el nuevo cuelga de el. Borrarlo
combinaria los discos, y en OptLab-W11 eso romperia las copias que usan su disco base.
Toma el bloqueo de la VM como correr.ps1: si hay una corrida en ella, sale con 3 sin tocar nada.

Codigos de salida: 0 bien - 3 la VM esta en uso - 4 error

.EXAMPLE
powershell -NoProfile -ExecutionPolicy Bypass -File pruebas\laboratorio\hyperv\memoria-dinamica.ps1 -Maquina OptLab-W11-2
#>
param(
    [Parameter(Mandatory)][string]$Maquina,
    [string]$Datos = 'D:\VMs\OptLab-W11\laboratorio.json',
    [long]$Inicio = 3GB,
    [long]$Minimo = 2GB,
    [long]$Maximo = 4GB,
    [ValidateRange(0, 60)][int]$Calma = 3
)
$ErrorActionPreference = 'Stop'
$reloj = [Diagnostics.Stopwatch]::StartNew()
function Write-Paso([string]$t) { '{0,7:0.0} min  {1}' -f $reloj.Elapsed.TotalMinutes, $t }
$codigo = 4; $mutex = $null; $tomado = $false
try {
    $d = [IO.File]::ReadAllText($Datos) | ConvertFrom-Json
    $vms = @($d.vm); if ($d.PSObject.Properties['vms']) { $vms = @($d.vms) }
    if ($vms -cnotcontains $Maquina) { throw "la VM $Maquina no es del laboratorio" }
    $vm = Get-VM -Name $Maquina
    if ($vm.Notes -cne "OptLab-HyperV $($d.marca)") { throw "la VM $Maquina no es la del laboratorio (sus notas no coinciden)" }
    $mutex = New-Object Threading.Mutex($false, "Local\OptLab-HyperV-$Maquina")
    try { $tomado = $mutex.WaitOne(0) } catch [Threading.AbandonedMutexException] { $tomado = $true }
    if (-not $tomado) { $codigo = 3; throw "la VM $Maquina esta en uso" }
    $punto = Get-VMSnapshot -VM $vm -Name $d.punto
    if ($vm.DynamicMemoryEnabled -and (Get-VMSnapshot -VM $vm -Name 'estatica' -ErrorAction SilentlyContinue)) { $codigo = 0; throw "la VM $Maquina ya tiene memoria dinamica" }
    $cred = New-Object pscredential("$($d.equipo)\$($d.usuario)", (ConvertTo-SecureString $d.clave -AsPlainText -Force))

    # Se vuelve al disco del punto limpio sin su memoria (prenderla pediria la memoria fija de antes, que
    # puede no haber): Windows arranca de cero, como despues de un corte de luz, y el punto nuevo sale de ahi
    if ($vm.State -ne 'Off') { Stop-VM -VM $vm -TurnOff -Force }
    Restore-VMSnapshot -VMSnapshot $punto -Confirm:$false
    Remove-VMSavedState -VMName $Maquina
    Write-Paso 'de vuelta al disco del punto limpio, sin su memoria'

    Set-VMMemory -VMName $Maquina -DynamicMemoryEnabled $true -StartupBytes $Inicio -MinimumBytes $Minimo -MaximumBytes $Maximo
    Rename-VMSnapshot -VMSnapshot $punto -NewName 'estatica'
    Start-VM -VM $vm
    $t = [Diagnostics.Stopwatch]::StartNew()
    while ($true) {
        try { [void](Invoke-Command -VMName $Maquina -Credential $cred -ErrorAction Stop -ScriptBlock { 1 }); break }
        catch { if ($t.Elapsed.TotalMinutes -gt 10) { throw 'la VM no arranco con memoria dinamica' }; Start-Sleep -Seconds 5 }
    }
    Write-Paso ('memoria dinamica: inicio {0} MB, minimo {1} MB, maximo {2} MB. Calma de {3} min' -f ($Inicio / 1MB), ($Minimo / 1MB), ($Maximo / 1MB), $Calma)
    Start-Sleep -Seconds ($Calma * 60)
    Checkpoint-VM -VM $vm -SnapshotName $d.punto
    $asignada = [long]((Get-VM -Name $Maquina).MemoryAssigned / 1MB)
    Stop-VM -VM $vm -TurnOff -Force
    Write-Paso "punto `"$($d.punto)`" nuevo, con $asignada MB asignados; VM apagada"
    $codigo = 0
}
catch { "$(if ($codigo -eq 0) { 'NADA QUE HACER' } else { 'ERROR' }): $($_.Exception.Message)" }
finally { if ($tomado) { $mutex.ReleaseMutex() } }
'{0:0.0} min en total' -f $reloj.Elapsed.TotalMinutes
exit $codigo
