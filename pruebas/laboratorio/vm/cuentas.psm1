# Cuentas de prueba dentro de la VM. Crea cuentas locales y corre programas con ellas.
# Exige el control: fuera de la VM termina el proceso. Solo ASCII.
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\control.psm1" -Force
Assert-Laboratorio

# Crea una cuenta local con una clave al azar, que muere con la VM. { Nombre, Sid, Credencial }
# Con -Reusar y la cuenta ya creada (una fase despues de reiniciar), solo le cambia la clave.
function New-CuentaLab([Parameter(Mandatory)][string]$Nombre, [switch]$Administrador, [bool]$Reusar = $false) {
    Assert-Laboratorio
    $clave = ConvertTo-SecureString ('Ol1!' + [guid]::NewGuid().ToString('N')) -AsPlainText -Force
    $u = $null
    if ($Reusar) { $u = Get-LocalUser -Name $Nombre -ErrorAction SilentlyContinue }
    if ($u) {
        Set-LocalUser -Name $Nombre -Password $clave
        return [pscustomobject]@{ Nombre = $Nombre; Sid = $u.SID.Value; Credencial = New-Object pscredential("$env:COMPUTERNAME\$Nombre", $clave) }
    }
    $u = New-LocalUser -Name $Nombre -Password $clave -PasswordNeverExpires
    if ($Administrador) { Add-LocalGroupMember -SID 'S-1-5-32-544' -Member $Nombre }
    else {
        Add-LocalGroupMember -SID 'S-1-5-32-545' -Member $Nombre
        # Las tareas programadas piden el derecho "iniciar sesion como proceso por lotes". Una cuenta
        # comun no lo tiene; este grupo si, y no da permiso de escritura sobre nada del sistema.
        Add-LocalGroupMember -SID 'S-1-5-32-559' -Member $Nombre
    }
    [pscustomobject]@{ Nombre = $Nombre; Sid = $u.SID.Value; Credencial = New-Object pscredential("$env:COMPUTERNAME\$Nombre", $clave) }
}

# Arranca un programa con esa cuenta y su colmena cargada. Un administrador corre ya elevado (token
# completo): la VM trae UAC apagado, asi que no hay administradores sin elevar.
function Start-ComoCuenta([Parameter(Mandatory)]$Cuenta, [Parameter(Mandatory)][string]$Programa, [string]$Argumentos = '') {
    Assert-Laboratorio
    $tarea = 'OptLab-' + [guid]::NewGuid().ToString('N')
    $a = New-ScheduledTaskAction -Execute $Programa -Argument $Argumentos
    $c = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit ([TimeSpan]::Zero) -Priority 5
    [void](Register-ScheduledTask -TaskName $tarea -Action $a -Settings $c -RunLevel Highest -User $Cuenta.Credencial.UserName -Password $Cuenta.Credencial.GetNetworkCredential().Password)
    Start-ScheduledTask -TaskName $tarea
    $tarea
}

# Espera a que termine y devuelve su codigo de salida.
function Wait-ComoCuenta([Parameter(Mandatory)][string]$Tarea, [int]$Segundos = 7200) {
    $r = [Diagnostics.Stopwatch]::StartNew()
    do {
        if ($r.Elapsed.TotalSeconds -gt $Segundos) { Stop-ScheduledTask -TaskName $Tarea; throw "la tarea no termino en $Segundos s" }
        Start-Sleep -Milliseconds 200
        $estado = (Get-ScheduledTask -TaskName $Tarea).State
        $codigo = (Get-ScheduledTaskInfo -TaskName $Tarea).LastTaskResult
        # 267009 corriendo, 267011 todavia no arranco, 267045 en cola
    } while ($estado -in 'Running', 'Queued' -or $codigo -in 267009, 267011, 267045)
    Unregister-ScheduledTask -TaskName $Tarea -Confirm:$false
    # LastTaskResult viene sin signo
    [BitConverter]::ToInt32([BitConverter]::GetBytes([uint32]$codigo), 0)
}
Export-ModuleMember -Function New-CuentaLab, Start-ComoCuenta, Wait-ComoCuenta
