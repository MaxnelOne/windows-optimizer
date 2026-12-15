# SPDX-License-Identifier: GPL-3.0-or-later
# El lanzador, en otro proceso. Siempre con -Simular y con la salida redirigida: nunca llega a pedir administrador
$Repo = Split-Path (Split-Path $PSScriptRoot)
$Lanzador = "$Repo\src\powershell\Optimizador.ps1"

function Invoke-Lanzador([string]$Argumentos, [string]$Modulos) {
    $i = New-Object Diagnostics.ProcessStartInfo
    $i.FileName = [Diagnostics.Process]::GetCurrentProcess().MainModule.FileName
    $i.Arguments = "-NoProfile -NonInteractive -ExecutionPolicy Bypass -File `"$Lanzador`" $Argumentos"
    $i.UseShellExecute = $false; $i.CreateNoWindow = $true
    $i.RedirectStandardInput = $true; $i.RedirectStandardOutput = $true; $i.RedirectStandardError = $true
    if ($Modulos) { $i.EnvironmentVariables['PSModulePath'] = $Modulos + ';' + $env:PSModulePath }
    $p = [Diagnostics.Process]::Start($i)
    $p.StandardInput.Close(); $e = $p.StandardError.ReadToEndAsync(); $s = $p.StandardOutput.ReadToEnd(); $p.WaitForExit()
    @{ Codigo = $p.ExitCode; Texto = $s + $e.Result }
}

Describe 'Lanzador' {
    It 'no carga módulos de carpetas que puede escribir el usuario (M2-02)' {
        $m = "$TestDrive\modulos"; $marca = "$TestDrive\plantado.txt"
        foreach ($n in 'Microsoft.PowerShell.Utility', 'Microsoft.PowerShell.Management') {
            [void][IO.Directory]::CreateDirectory("$m\$n")
            [IO.File]::WriteAllText("$m\$n\$n.psm1", "[IO.File]::WriteAllText('$marca', 'x'); function Join-Path { }; function Test-Path { }; function Add-Type { }; function New-Object { }")
        }
        [void](Invoke-Lanzador '-Simular' $m)
        [IO.File]::Exists($marca) | Should Be $false
    }
    It 'rechaza un parámetro mal escrito (M2-06)' {
        $r = Invoke-Lanzador '-Simular -Simullar'
        $r.Codigo | Should Not Be 0
        $r.Texto -match 'Simullar' | Should Be $true
    }
    It 'rechaza una palabra suelta en lugar de tomarla como usuario (M2-06)' {
        (Invoke-Lanzador '-Simular Simullar').Texto -match 'Simullar' | Should Be $true
    }
    It 'el .cmd usa el PowerShell de Windows por su ruta completa (M2-05)' {
        [IO.File]::ReadAllText("$Repo\src\powershell\Optimizador.cmd") -match '^@"%SystemRoot%\\System32\\WindowsPowerShell\\v1\.0\\powershell\.exe" ' | Should Be $true
    }
}
