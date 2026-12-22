<#
.SYNOPSIS
Agrega otra VM al laboratorio de Hyper-V, hecha sobre el mismo disco base, para correr dos pruebas a la vez.

.DESCRIPTION
La copia usa un disco diferencial cuyo padre es el disco base de la primera VM (D:\VMs\OptLab-W11\disco.vhdx).
Ese disco ya no cambia: desde que existe el punto "limpio", la primera VM escribe en su .avhdx. Para que
nadie lo combine por error (borrar el punto limpio lo haria y romperia las copias), queda de solo lectura.
La copia arranca, espera la calma, toma su propio punto "limpio" con la memoria y queda anotada en
laboratorio.json para que correr.ps1 la use. Misma cuenta y clave que la primera. No pide administrador.

Codigos de salida: 0 bien - 4 error - 6 ya existe

.EXAMPLE
powershell -NoProfile -ExecutionPolicy Bypass -File pruebas\laboratorio\hyperv\clonar-vm.ps1 -Nombre OptLab-W11-2
#>
param(
    [string]$Nombre = 'OptLab-W11-2',
    [string]$Datos = 'D:\VMs\OptLab-W11\laboratorio.json',
    # Espacio libre que tiene que quedar en el disco despues de crearla, en GB
    [int]$LibreMinimo = 8,
    [ValidateRange(0, 60)][int]$Calma = 3
)
$ErrorActionPreference = 'Stop'
$reloj = [Diagnostics.Stopwatch]::StartNew()
$utf8 = New-Object Text.UTF8Encoding($false)
function Write-Paso([string]$t) { '{0,7:0.0} min  {1}' -f $reloj.Elapsed.TotalMinutes, $t }

$codigo = 4
try {
    $d = [IO.File]::ReadAllText($Datos) | ConvertFrom-Json
    if ($d.formato -cne 'optlab-hyperv 1') { throw "formato desconocido en $Datos" }
    if ($Nombre -cnotmatch '^OptLab-[A-Za-z0-9-]+$') { throw 'el nombre tiene que empezar con OptLab- (lo pide el control del laboratorio)' }
    if (Get-VM -Name $Nombre -ErrorAction SilentlyContinue) { $codigo = 6; throw "ya existe la VM $Nombre" }
    $base = Get-VM -Name $d.vm
    if ($base.Notes -cne "OptLab-HyperV $($d.marca)") { throw "la VM $($d.vm) no es la del laboratorio" }
    if (-not (Get-VMSnapshot -VM $base -Name $d.punto -ErrorAction SilentlyContinue)) { throw "la VM $($d.vm) no tiene el punto $($d.punto): el disco base todavia cambia" }
    $padre = [IO.Path]::Combine([IO.Path]::GetDirectoryName($Datos), 'disco.vhdx')
    if (-not [IO.File]::Exists($padre)) { throw "no existe el disco base $padre" }

    # Lo que va a ocupar: el diferencial empieza chico; la memoria guardada del punto limpio, 4 GB
    $carpeta = [IO.Path]::Combine([IO.Path]::GetDirectoryName([IO.Path]::GetDirectoryName($Datos)), $Nombre)
    if ([IO.Directory]::Exists($carpeta)) { $codigo = 6; throw "ya existe la carpeta $carpeta" }
    $libre = (New-Object IO.DriveInfo([IO.Path]::GetPathRoot($carpeta))).AvailableFreeSpace
    if ($libre - 6GB -lt $LibreMinimo * 1GB) { throw ("quedarian menos de {0} GB libres (hay {1:0.0} GB)" -f $LibreMinimo, ($libre / 1GB)) }

    [IO.File]::SetAttributes($padre, [IO.File]::GetAttributes($padre) -bor [IO.FileAttributes]::ReadOnly)
    [void][IO.Directory]::CreateDirectory($carpeta)
    $vhd = [IO.Path]::Combine($carpeta, 'disco.vhdx')
    [void](New-VHD -Path $vhd -ParentPath $padre -Differencing)
    $vm = New-VM -Name $Nombre -Generation 2 -MemoryStartupBytes 3GB -VHDPath $vhd -Path $carpeta
    Set-VMMemory -VM $vm -DynamicMemoryEnabled $true -StartupBytes 3GB -MinimumBytes 2GB -MaximumBytes 4GB
    Set-VM -VM $vm -ProcessorCount 4 -CheckpointType Standard -AutomaticCheckpointsEnabled $false `
        -AutomaticStartAction Nothing -AutomaticStopAction TurnOff -Notes "OptLab-HyperV $($d.marca)"
    Set-VMFirmware -VM $vm -EnableSecureBoot On -SecureBootTemplate MicrosoftWindows -FirstBootDevice (Get-VMHardDiskDrive -VM $vm)
    Set-VMKeyProtector -VM $vm -NewLocalKeyProtector
    Enable-VMTPM -VM $vm
    Write-Paso "VM creada: $Nombre, sobre $padre"

    # El disco base se tomo con Windows andando: el primer arranque es como despues de un corte de luz
    Start-VM -VM $vm
    $cred = New-Object pscredential("$($d.equipo)\$($d.usuario)", (ConvertTo-SecureString $d.clave -AsPlainText -Force))
    $t = [Diagnostics.Stopwatch]::StartNew()
    while ($true) {
        try { $info = Invoke-Command -VMName $Nombre -Credential $cred -ErrorAction Stop -ScriptBlock { $so = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'; "$($so.EditionID) $($so.CurrentBuild).$($so.UBR)" }; break }
        catch { if ($t.Elapsed.TotalMinutes -gt 15) { throw 'la copia no respondio por PowerShell Direct en 15 min' }; Start-Sleep -Seconds 10 }
    }
    Write-Paso "arranco: $info. Calma de $Calma min"
    Start-Sleep -Seconds ($Calma * 60)
    Checkpoint-VM -VM $vm -SnapshotName $d.punto
    Stop-VM -VM $vm -TurnOff -Force
    Write-Paso "punto de control `"$($d.punto)`" tomado; VM apagada"

    # Anotada para correr.ps1
    $vms = @($d.vm); if ($d.PSObject.Properties['vms']) { $vms = @($d.vms) }
    if ($vms -notcontains $Nombre) { $vms += $Nombre }
    $d | Add-Member -NotePropertyName vms -NotePropertyValue $vms -Force
    [IO.File]::WriteAllText($Datos, ($d | ConvertTo-Json), $utf8)
    Write-Paso "VM del laboratorio: $($vms -join ', ')"
    $codigo = 0
}
catch { "ERROR: $($_.Exception.Message)" }
'{0:0.0} min en total' -f $reloj.Elapsed.TotalMinutes
exit $codigo
