# Corre DENTRO de la VM, como SYSTEM: prepara la cuenta y el motor pedidos, ejecuta el script y anota
# como termino. Lo llama laboratorio.ps1; no se usa a mano. Solo ASCII.
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\control.psm1" -Force
Assert-Laboratorio
Import-Module "$PSScriptRoot\cuentas.psm1" -Force

$entrada = 'C:\OptLab\entrada'; $salida = 'C:\OptLab\salida'
$t = [IO.File]::ReadAllText("$entrada\trabajo.json") | ConvertFrom-Json
$local = 'C:\OptLab\local'
[void][IO.Directory]::CreateDirectory($local)
$fin = [ordered]@{ codigo_salida = $null; cuenta = $t.cuenta; error = $null; powershell = $null; windows = $null }
$so = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
$fin.windows = "$($so.EditionID) $($so.CurrentBuild).$($so.UBR)"
try {
    $exe = "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"
    if ($t.paquete_pwsh7) {
        # Despues de un reinicio ya esta descomprimido
        if (-not [IO.File]::Exists("$local\pwsh7\pwsh.exe")) { Expand-Archive -LiteralPath "$entrada\paquetes\$($t.paquete_pwsh7)" -DestinationPath "$local\pwsh7" }
        $exe = "$local\pwsh7\pwsh.exe"
    }
    $fin.powershell = "$(& $exe -NoProfile -Command '$PSVersionTable.PSVersion.ToString()')"

    # Las variables van en el .cmd y no en el ambiente: la tarea programada no hereda el de este proceso
    $cmd = "$local\correr.cmd"
    # La fase cuenta los reinicios pedidos por la prueba (solo en la VM de Hyper-V): 1, 2, ... La anota
    # hyperv\correr.ps1 en C:\OptLab\fase.txt, fuera de la entrada, que es de solo lectura.
    $fase = 1
    if ([IO.File]::Exists('C:\OptLab\fase.txt')) { $fase = [int]([IO.File]::ReadAllText('C:\OptLab\fase.txt').Trim()) }
    $consola = 'consola.txt'; if ($fase -gt 1) { $consola = "consola-fase$fase.txt" }
    $lineas = @(
        '@echo off', 'chcp 65001 >nul',
        "set OPTLAB_ENTRADA=$entrada", "set OPTLAB_SALIDA=$salida", "set OPTLAB_REPO=$entrada\repo", "set OPTLAB_FASE=$fase",
        "cd /d $local",
        "`"$exe`" -NoProfile -NonInteractive -ExecutionPolicy Bypass -File `"$entrada\repo\$($t.script)`" $($t.argumentos) >`"$salida\$consola`" 2>&1",
        'exit /b %errorlevel%')
    [IO.File]::WriteAllText($cmd, ($lineas -join "`r`n") + "`r`n", (New-Object Text.UTF8Encoding($false)))

    if ($t.cuenta -eq 'sistema') {
        & "$env:SystemRoot\System32\cmd.exe" /d /c $cmd
        $fin.codigo_salida = $LASTEXITCODE
    }
    else {
        # Administrador ya elevado, con su HKU\<SID> cargado
        # Despues de un reinicio la cuenta ya existe: se le da una clave nueva
        $admin = New-CuentaLab -Nombre 'OptLabAdmin' -Administrador -Reusar ($fase -gt 1)
        $fin.codigo_salida = Wait-ComoCuenta (Start-ComoCuenta $admin "$env:SystemRoot\System32\cmd.exe" "/d /c $cmd")
    }
}
catch { $fin.error = "$($_.Exception.Message)"; $fin.codigo_salida = $null }
[IO.File]::WriteAllText("$salida\arranque.json", ($fin | ConvertTo-Json))
if ($fin.error) { exit 87 } else { exit 0 }
