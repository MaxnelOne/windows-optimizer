# Control de seguridad del laboratorio (P-14, regla 6 del PLAN).
#
# Toda prueba que escriba en el sistema empieza asi, antes de cualquier otra cosa:
#
#     $ErrorActionPreference = 'Stop'
#     Import-Module "<ruta>\pruebas\laboratorio\vm\control.psm1" -Force
#     Assert-Laboratorio
#
# Si el equipo no es la VM del laboratorio, TERMINA EL PROCESO con codigo 86, ya al importarlo. No lanza
# una excepcion porque un try/catch o un -ErrorAction la taparia y la prueba seguiria escribiendo.
# Compatible con Windows PowerShell 5.1 y PowerShell 7. Solo ASCII.
$ErrorActionPreference = 'Stop'

function Stop-PorControl([string[]]$motivos) {
    try {
        [Console]::Error.WriteLine('CONTROL DEL LABORATORIO: este equipo no es la VM del laboratorio. No se ejecuta nada.')
        foreach ($m in $motivos) { [Console]::Error.WriteLine("  - $m") }
        [Console]::Error.WriteLine('Las pruebas que escriben se lanzan con pruebas\laboratorio\laboratorio.ps1.')
    }
    finally { [Environment]::Exit(86) }
}

function Assert-Laboratorio {
    $paso = $false; $motivos = @('el control no termino de evaluarse')
    try {
        $r = Test-Laboratorio
        $motivos = @($r.Motivos)
        $paso = ($r.EsLaboratorio -is [bool]) -and $r.EsLaboratorio -and ($motivos.Count -eq 0)
    }
    catch { $motivos = @("error del control: $($_.Exception.Message)") }
    finally { if (-not $paso) { Stop-PorControl $motivos } }
}

# Un alias global le gana a una funcion de este modulo con el mismo nombre: si hay uno, alguien tapo el
# control (a proposito o no). Se mira antes de llamar a nada por su nombre.
foreach ($n in 'Assert-Laboratorio', 'Test-Laboratorio', 'Get-SenalesLaboratorio', 'Get-MotivosRechazo', 'Get-HuellaEquipo', 'Stop-PorControl') {
    if ($ExecutionContext.InvokeCommand.GetCommand($n, [Management.Automation.CommandTypes]::Alias)) {
        [Console]::Error.WriteLine("CONTROL DEL LABORATORIO: hay un alias que tapa $n. No se ejecuta nada.")
        [Environment]::Exit(86)
    }
}
try { . ([IO.Path]::Combine($PSScriptRoot, 'senales.ps1')) }
catch { Stop-PorControl @("no se pudo cargar senales.ps1: $($_.Exception.Message)") }
Assert-Laboratorio
Export-ModuleMember -Function Assert-Laboratorio, Test-Laboratorio
