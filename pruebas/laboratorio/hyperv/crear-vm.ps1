<#
.SYNOPSIS
Crea desde cero la VM de Hyper-V del laboratorio, instala Windows (11 Pro de entrada) sin intervencion y deja el punto
de control "limpio".

.DESCRIPTION
Generacion 2, arranque seguro, vTPM, 4 procesadores, 4 GB fijos para instalar y despues memoria
dinamica (inicio 3 GB, minimo 2, maximo 4) y un VHDX dinamico de 64 GB. La instalacion
corre sin red, con un autounattend.xml propio en una segunda ISO chica. La cuenta local de administrador y
su clave al azar quedan en <Carpeta>\laboratorio.json, fuera del repo. No pide administrador: alcanza con
estar en "Administradores de Hyper-V". Ver pruebas\laboratorio\hyperv\README.md.

Otras versiones (preparado, sin crear todavia): -Edicion es el EditionID del install.wim (Core, Professional,
ServerStandardEval...). Si la ISO tiene dos imagenes con esa edicion (Server con y sin escritorio), se toma la de
escritorio; -Indice elige una a mano. El idioma sale de la imagen y la clave, de la edicion (ver Get-ClaveInstalacion).

Codigos de salida: 0 bien - 4 error - 6 ya existe la VM (usar -Reemplazar)

.EXAMPLE
powershell -NoProfile -ExecutionPolicy Bypass -File pruebas\laboratorio\hyperv\crear-vm.ps1
#>
param(
    [string]$Iso = 'D:\VMs\iso\Win11-x64-es-mx-26300.iso',
    [string]$Carpeta = 'D:\VMs\OptLab-W11',
    [string]$Nombre = 'OptLab-W11',
    [string]$Edicion = 'Professional',
    # Indice de la imagen en install.wim; 0 = la unica de -Edicion (o la de escritorio, en Server)
    [ValidateRange(0, 99)][int]$Indice = 0,
    # Nombre del equipo dentro de la VM, hasta 15 caracteres
    [ValidatePattern('^[A-Z0-9-]{1,15}$')][string]$Equipo = 'OPTLAB-W11',
    # Minutos para toda la instalacion, hasta que responde PowerShell Direct
    [ValidateRange(20, 600)][int]$TiempoLimite = 120,
    # Minutos de calma despues del primer arranque, antes de tomar el punto limpio
    [ValidateRange(0, 60)][int]$Calma = 5,
    # Borra la VM del laboratorio que ya exista (solo la nuestra) y su carpeta
    [switch]$Reemplazar,
    # Retoma una creacion cortada: no instala, espera a la VM que ya esta instalandose y sigue
    [switch]$Continuar
)
$ErrorActionPreference = 'Stop'
. ([IO.Path]::Combine($PSScriptRoot, 'respuesta.ps1'))
$reloj = [Diagnostics.Stopwatch]::StartNew()
$utf8 = New-Object Text.UTF8Encoding($false)

# Clave de instalacion por EditionID. Son las claves genericas de cliente KMS que publica Microsoft
# (learn.microsoft.com/windows-server/get-started/kms-client-activation-keys): solo eligen la edicion y, sin un
# servidor KMS, Windows queda sin activar. Las de evaluacion no piden clave. Home (Core) no tiene clave KMS: va sin
# clave y Setup elige por el indice (sin probar todavia).
function Get-ClaveInstalacion([string]$EditionId) {
    switch -CaseSensitive ($EditionId) {
        'Professional' { 'W269N-WFGWX-YVC9B-4J6C9-T83GX' }
        'Enterprise' { 'NPPR9-FWDCX-D2C8J-H872K-2YT43' }
        'EnterpriseS' { 'M7XTQ-FN8P6-TTKYV-9D4CC-J462D' }
        'ServerStandard' { 'TVRH6-WHNXV-R9WG3-9XRFY-MY832' }
        'ServerDatacenter' { 'D764K-2NDRG-47T6Q-P8T8W-YP6DF' }
        default { '' }
    }
}
function Write-Paso([string]$t) { '{0,7:0.0} min  {1}' -f $reloj.Elapsed.TotalMinutes, $t }

# Aprieta Enter en el teclado de la VM: el DVD de Microsoft pide "una tecla para arrancar desde el CD"
function Send-Enter([string]$vm) {
    $cs = Get-CimInstance -Namespace root\virtualization\v2 -ClassName Msvm_ComputerSystem -Filter "ElementName='$vm'"
    $kb = Get-CimAssociatedInstance -InputObject $cs -ResultClassName Msvm_Keyboard
    [void](Invoke-CimMethod -InputObject $kb -MethodName TypeKey -Arguments @{ keyCode = [uint32]13 })
}
function Test-Directo([string]$vm, [pscredential]$cred) {
    try { [bool](Invoke-Command -VMName $vm -Credential $cred -ScriptBlock { $env:COMPUTERNAME } -ErrorAction Stop) } catch { $false }
}
function Wait-Directo([string]$vm, [pscredential]$cred, [int]$minutos) {
    $r = [Diagnostics.Stopwatch]::StartNew()
    while (-not (Test-Directo $vm $cred)) {
        if ($r.Elapsed.TotalMinutes -gt $minutos) { throw "la VM no respondio por PowerShell Direct en $minutos min" }
        # Un reinicio del invitado se ve un instante como Stopping o Starting: solo cuenta quedar apagada
        if ((Get-VM -Name $vm).State -eq 'Off') { throw 'la VM se apago sola' }
        Start-Sleep -Seconds 20
    }
}

$codigo = 4
try {
    $isoRespuesta = [IO.Path]::Combine($Carpeta, 'respuesta.iso')
    if ($Continuar) {
        $d = [IO.File]::ReadAllText([IO.Path]::Combine($Carpeta, 'laboratorio.json')) | ConvertFrom-Json
        $vm = Get-VM -Name $d.vm
        if ($vm.Notes -cne "OptLab-HyperV $($d.marca)") { throw "la VM $($d.vm) no es la de $Carpeta" }
        if (Get-VMSnapshot -VM $vm) { throw 'la VM ya tiene puntos de control: ya se creo' }
        if ($vm.State -eq 'Off') { Start-VM -VM $vm }
        $Nombre = $d.vm; $equipo = $d.equipo; $usuario = $d.usuario; $clave = $d.clave
        Write-Paso 'retomando la VM que se estaba instalando'
    }
    else {
        if (-not [IO.File]::Exists($Iso)) { throw "no existe la ISO: $Iso" }
        $previa = Get-VM -Name $Nombre -ErrorAction SilentlyContinue
        if ($previa -or [IO.Directory]::Exists($Carpeta)) {
            if (-not $Reemplazar) { $codigo = 6; throw "ya existe la VM $Nombre o la carpeta $Carpeta. Usa -Reemplazar para crearla de nuevo." }
            if ($previa) {
                if ($previa.Notes -notmatch '^OptLab-HyperV ') { throw "la VM $Nombre no es del laboratorio: no se toca" }
            # Primero las copias de clonar-vm.ps1: dependen del disco base de esta
            foreach ($c in @(Get-VM | Where-Object { $_.Notes -ceq $previa.Notes -and $_.Name -cne $Nombre })) {
                if ($c.State -ne 'Off') { Stop-VM -VM $c -TurnOff -Force }
                $dir = [IO.Path]::Combine([IO.Path]::GetDirectoryName($Carpeta), $c.Name)
                Get-VMSnapshot -VM $c | Remove-VMSnapshot
                Remove-VM -VM $c -Force
                if ([IO.File]::Exists([IO.Path]::Combine($dir, 'disco.vhdx'))) { [IO.Directory]::Delete($dir, $true) }
                Write-Paso "borrada la copia $($c.Name)"
            }
            $disco = [IO.Path]::Combine($Carpeta, 'disco.vhdx')
            if ([IO.File]::Exists($disco)) { [IO.File]::SetAttributes($disco, [IO.File]::GetAttributes($disco) -band -bnot [IO.FileAttributes]::ReadOnly) }
                if ($previa.State -ne 'Off') { Stop-VM -VM $previa -TurnOff -Force }
                Get-VMSnapshot -VM $previa | Remove-VMSnapshot
                Remove-VM -VM $previa -Force
            }
            if ([IO.Directory]::Exists($Carpeta)) {
                if (-not [IO.File]::Exists([IO.Path]::Combine($Carpeta, 'laboratorio.json'))) { throw "la carpeta $Carpeta no es del laboratorio: no se toca" }
                [IO.Directory]::Delete($Carpeta, $true)
            }
            Write-Paso 'borrada la VM anterior'
        }
        [void][IO.Directory]::CreateDirectory($Carpeta)

        # Que imagen instalar, leido de la propia ISO
        $m = Mount-DiskImage -ImagePath $Iso -PassThru
        try {
            $letra = ($m | Get-Volume).DriveLetter
            # Las ISO de la web de Windows 10 pueden traer install.esd: tiene el mismo encabezado
            $wim = @('install.wim', 'install.esd' | ForEach-Object { "${letra}:\sources\$_" } | Where-Object { Test-Path $_ })[0]
            if (-not $wim) { throw 'la ISO no tiene sources\install.wim ni install.esd' }
            $imagenes = @(Get-ImagenesWim $wim)
        }
        finally { [void](Dismount-DiskImage -ImagePath $Iso) }
        if ($Indice) { $imagen = @($imagenes | Where-Object Indice -eq $Indice) }
        else {
            $imagen = @($imagenes | Where-Object Edicion -ceq $Edicion)
            if ($imagen.Count -gt 1) { $imagen = @($imagen | Where-Object Instalacion -ne 'Server Core') }
        }
        if ($imagen.Count -ne 1) { throw "la ISO no tiene una sola imagen para -Edicion $Edicion -Indice $Indice" }
        $imagen = $imagen[0]
        Write-Paso "imagen $($imagen.Indice): $($imagen.Nombre), build $($imagen.Build), $($imagen.Idioma), $($imagen.Instalacion)"
        if ($imagen.Idioma -notin 'es-MX', 'es-ES', 'en-US') { throw "idioma de la imagen no previsto: $($imagen.Idioma)" }
        $claveProducto = Get-ClaveInstalacion $imagen.Edicion

        # Cuenta de prueba: clave al azar, solo letras, numeros y guiones (cabe en XML sin escapar)
        $alfabeto = 'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789'
        $rng = [Security.Cryptography.RandomNumberGenerator]::Create()
        $bytes = New-Object byte[] 24; $rng.GetBytes($bytes)
        $clave = 'Ol1-' + (-join ($bytes | ForEach-Object { $alfabeto[$_ % $alfabeto.Length] }))
        $marca = [guid]::NewGuid().ToString()
        $usuario = 'optlab'
        $datos = [ordered]@{
            formato = 'optlab-hyperv 1'; vm = $Nombre; marca = $marca; equipo = $equipo; usuario = $usuario; clave = $clave
            iso = $Iso; indice = $imagen.Indice; edicion = $imagen.Edicion; build = $imagen.Build; idioma = $imagen.Idioma
            instalacion = $imagen.Instalacion; punto = 'limpio'
            creada = [DateTime]::UtcNow.ToString('o')
        }
        [IO.File]::WriteAllText([IO.Path]::Combine($Carpeta, 'laboratorio.json'), ($datos | ConvertTo-Json), $utf8)

        # La ISO con la respuesta
        $tmp = [IO.Path]::Combine($Carpeta, 'respuesta')
        [void][IO.Directory]::CreateDirectory($tmp)
        [IO.File]::WriteAllText([IO.Path]::Combine($tmp, 'autounattend.xml'),
            (New-Respuesta -Indice $imagen.Indice -Usuario $usuario -Clave $clave -Equipo $equipo -Marca $marca -Idioma $imagen.Idioma -ClaveProducto $claveProducto), $utf8)
        New-IsoDeCarpeta $tmp $isoRespuesta 'OPTLAB'
        [IO.Directory]::Delete($tmp, $true)
        Write-Paso 'ISO de respuesta lista'

        # La VM. Sin -SwitchName el adaptador queda sin conectar: nada de red durante la instalacion
        $vhd = [IO.Path]::Combine($Carpeta, 'disco.vhdx')
        $vm = New-VM -Name $Nombre -Generation 2 -MemoryStartupBytes 4GB -NewVHDPath $vhd -NewVHDSizeBytes 64GB -Path $Carpeta
        Set-VM -VM $vm -ProcessorCount 4 -StaticMemory -CheckpointType Standard -AutomaticCheckpointsEnabled $false `
            -AutomaticStartAction Nothing -AutomaticStopAction TurnOff -Notes "OptLab-HyperV $marca"
        Set-VMFirmware -VM $vm -EnableSecureBoot On -SecureBootTemplate MicrosoftWindows
        Set-VMKeyProtector -VM $vm -NewLocalKeyProtector
        Enable-VMTPM -VM $vm
        $dvd = Add-VMDvdDrive -VM $vm -Path $Iso -Passthru
        [void](Add-VMDvdDrive -VM $vm -Path $isoRespuesta -Passthru)
        Set-VMFirmware -VM $vm -FirstBootDevice $dvd
        Write-Paso "VM creada: $Nombre"

        Start-VM -VM $vm
        # El aviso de "una tecla" dura unos segundos: se aprieta Enter un rato y despues nunca mas, para que
        # los reinicios de la instalacion sigan desde el disco
        $t = [Diagnostics.Stopwatch]::StartNew()
        while ($t.Elapsed.TotalSeconds -lt 25) { try { Send-Enter $Nombre } catch { }; Start-Sleep -Milliseconds 700 }
        Write-Paso 'instalando'
    }

    $cred = New-Object pscredential("$equipo\$usuario", (ConvertTo-SecureString $clave -AsPlainText -Force))
    Wait-Directo $Nombre $cred $TiempoLimite
    Write-Paso 'instalado: responde PowerShell Direct'

    # Fuera los DVD y a arrancar desde el disco
    # Apagado ordenado desde adentro: recien instalada, el servicio de apagado de Hyper-V a veces no responde
    Invoke-Command -VMName $Nombre -Credential $cred -ScriptBlock { & shutdown.exe /s /t 0 /d p:0:0 } -ErrorAction SilentlyContinue
    $t = [Diagnostics.Stopwatch]::StartNew()
    while ((Get-VM -Name $Nombre).State -ne 'Off') {
        if ($t.Elapsed.TotalMinutes -gt 10) { throw 'la VM no se apago en 10 min' }
        Start-Sleep -Seconds 5
    }
    Get-VMDvdDrive -VM $vm | Remove-VMDvdDrive
    Set-VMFirmware -VM $vm -FirstBootDevice (Get-VMHardDiskDrive -VM $vm)
    # La instalacion pide 4 GB fijos; despues, memoria dinamica para que entren dos VM a la vez
    Set-VMMemory -VMName $Nombre -DynamicMemoryEnabled $true -StartupBytes 3GB -MinimumBytes 2GB -MaximumBytes 4GB
    if ([IO.File]::Exists($isoRespuesta)) { Remove-Item -LiteralPath $isoRespuesta }
    Start-VM -VM $vm
    Wait-Directo $Nombre $cred 15
    $info = Invoke-Command -VMName $Nombre -Credential $cred -ScriptBlock {
        $so = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
        "$($so.EditionID) $($so.CurrentBuild).$($so.UBR)"
    }
    Write-Paso "arranco desde el disco: $info. Calma de $Calma min"
    Start-Sleep -Seconds ($Calma * 60)

    # El punto limpio, con la VM prendida: restaurarlo es reanudarla, sin arrancar Windows
    Checkpoint-VM -VM $vm -SnapshotName 'limpio'
    Stop-VM -VM $vm -TurnOff -Force
    Write-Paso 'punto de control "limpio" tomado; VM apagada'
    $codigo = 0
}
catch { "ERROR: $($_.Exception.Message)" }
'{0:0.0} min en total' -f $reloj.Elapsed.TotalMinutes
exit $codigo
