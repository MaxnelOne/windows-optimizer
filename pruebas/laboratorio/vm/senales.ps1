# Senales que distinguen la VM del laboratorio de cualquier otro equipo. SOLO LEE.
#
# Este archivo no protege nada por si solo: quien escribe en el sistema carga control.psm1.
# Sirve aparte para preguntar sin cortar el proceso, por ejemplo para saltear pruebas en la PC.
#
# Usa .NET directo y no cmdlets a proposito: un alias o una funcion global con el nombre de un cmdlet
# taparia al verdadero. Compatible con Windows PowerShell 5.1 y PowerShell 7. Solo ASCII.

function Get-SenalesLaboratorio {
    $s = @{}
    $entrada = 'C:\OptLab\entrada'
    $vista = [Microsoft.Win32.RegistryKey]::OpenBaseKey('LocalMachine', 'Registry64')

    # 1. El nucleo dice que este Windows es un contenedor con maquina virtual propia (Windows Sandbox).
    $k = $vista.OpenSubKey('SYSTEM\CurrentControlSet\Control')
    $s.tipo_contenedor = $k.GetValue('ContainerType')

    # 2. El firmware es el de una maquina virtual de Microsoft, no el de una PC.
    $k = $vista.OpenSubKey('HARDWARE\DESCRIPTION\System\BIOS')
    $s.fabricante = $k.GetValue('SystemManufacturer')
    $s.modelo = $k.GetValue('SystemProductName')

    # 3. El agente por el que el anfitrion manda comandos a la VM esta corriendo, no solo instalado.
    $s.agente = @([Diagnostics.Process]::GetProcessesByName('CExecSvc')).Count -gt 0

    # 4. La cuenta propia de Windows Sandbox tiene perfil en este equipo.
    $s.perfil_sandbox = $false
    $perfiles = $vista.OpenSubKey('SOFTWARE\Microsoft\Windows NT\CurrentVersion\ProfileList')
    foreach ($n in $perfiles.GetSubKeyNames()) {
        if ($n -match '^S-1-5-21-\d+-\d+-\d+-504$') { $s.perfil_sandbox = $true }
    }

    # 5. El lanzador dejo una sesion vigente, escrita para esta corrida.
    $s.sesion_id = $null; $s.sesion_vigente = $false; $s.pc_anfitriona = $null
    $archivo = "$entrada\sesion.txt"
    if ([IO.File]::Exists($archivo)) {
        $l = [IO.File]::ReadAllLines($archivo)
        if ($l.Count -eq 5 -and $l[0] -ceq 'laboratorio-optimizer-rebuild 1') {
            $s.sesion_id = $l[1]
            $ahora = [DateTime]::UtcNow.Ticks
            $s.sesion_vigente = ($ahora -ge [long]$l[2]) -and ($ahora -le [long]$l[3])
            $s.pc_anfitriona = $l[4]
        }
    }

    # 6. Este equipo no es la PC desde la que se lanzo: se compara la huella de su MachineGuid.
    $k = $vista.OpenSubKey('SOFTWARE\Microsoft\Cryptography')
    $s.este_equipo = Get-HuellaEquipo $k.GetValue('MachineGuid')
    $s
}

function Get-HuellaEquipo([string]$guid) {
    if (-not $guid) { return $null }
    $sha = [Security.Cryptography.SHA256]::Create()
    $b = $sha.ComputeHash([Text.Encoding]::UTF8.GetBytes('optlab:' + $guid.ToLowerInvariant()))
    ([BitConverter]::ToString($b) -replace '-', '').ToLowerInvariant()
}

# Decide a partir de las senales. Tienen que cumplirse TODAS: una que falte o no se entienda es un no.
# Devuelve los motivos del rechazo; una lista vacia quiere decir que es el laboratorio.
function Get-MotivosRechazo($s) {
    if ($s -isnot [hashtable]) { return 'no se pudieron leer las senales' }
    if (-not ($s.tipo_contenedor -is [int] -and $s.tipo_contenedor -eq 4)) { 'Windows no dice ser un contenedor de Sandbox' }
    if (-not ($s.fabricante -ceq 'Microsoft Corporation' -and $s.modelo -ceq 'Virtual Machine')) { 'el firmware no es el de una maquina virtual' }
    if (-not ($s.agente -is [bool] -and $s.agente)) { 'el agente de Sandbox no esta corriendo' }
    if (-not ($s.perfil_sandbox -is [bool] -and $s.perfil_sandbox)) { 'falta la cuenta propia de Sandbox' }
    if ("$($s.sesion_id)" -cnotmatch '^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$') { 'no hay una sesion del lanzador' }
    if (-not ($s.sesion_vigente -is [bool] -and $s.sesion_vigente)) { 'la sesion del lanzador no esta vigente' }
    if ("$($s.este_equipo)" -cnotmatch '^[0-9a-f]{64}$' -or "$($s.pc_anfitriona)" -cnotmatch '^[0-9a-f]{64}$') { 'no se pudo distinguir este equipo de la PC anfitriona' }
    elseif ($s.este_equipo -ceq $s.pc_anfitriona) { 'este equipo es la PC anfitriona' }
}

# Para preguntar sin cortar nada. { EsLaboratorio, Motivos }
function Test-Laboratorio {
    $motivos = @('error al leer las senales')
    try {
        $ErrorActionPreference = 'Stop'
        $motivos = @(Get-MotivosRechazo (Get-SenalesLaboratorio))
    }
    catch { $motivos = @("error al leer las senales: $($_.Exception.Message)") }
    [pscustomobject]@{ EsLaboratorio = ($motivos.Count -eq 0); Motivos = $motivos }
}
