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

Describe 'Elevación (M2-02.2)' {
    $d = [IO.Path]::Combine([IO.Path]::GetTempPath(), 'optimizer-prueba-' + [guid]::NewGuid().ToString('N'))
    . ([IO.Path]::Combine($PSScriptRoot, 'comun.ps1'))
    $Copia = Get-Copia
    try {
        $h = & $Copia "$Repo\src\powershell" "$Repo\catalogo" "$d\uno"
        It 'la copia tiene la misma huella y sirve sola' {
            & $Copia "$d\uno" "$d\uno\catalogo" | Should BeExactly $h
            (Open-Catalogo "$d\uno\catalogo").Atomos.Count | Should Be (Open-Catalogo "$Repo\catalogo").Atomos.Count
        }
        It 'cambiar, agregar o renombrar cualquier archivo que se carga cambia la huella' {
            foreach ($cambio in { [IO.File]::AppendAllText("$d\dos\motor\arbol.ps1", ' ') }, { [IO.File]::AppendAllText("$d\dos\Optimizador.ps1", ' ') }, { [IO.File]::AppendAllText("$d\dos\catalogo\i18n\es\ui.json", ' ') }, { [IO.File]::Move("$d\dos\nativo\Datos.cs", "$d\dos\nativo\datos2.cs") }) {
                if ([IO.Directory]::Exists("$d\dos")) { [IO.Directory]::Delete("$d\dos", $true) }
                & $Copia "$d\uno" "$d\uno\catalogo" "$d\dos" | Should BeExactly $h
                & $cambio; & $Copia "$d\dos" "$d\dos\catalogo" | Should Not Be $h
            }
        }
        It 'la orden para la ventana elevada es válida con cualquier ruta, sin comillas dobles ni renglones' {
            $raro = "$d\it's [a] $([char]0x2019)b$([char]0x2019) %TEMP% `$(1)"; [void](& $Copia "$d\uno" "$d\uno\catalogo" $raro)
            $o = Get-OrdenElevada $raro "$raro\catalogo" $Sid 'di "algo"'; $mal = $null
            $arbol = [Management.Automation.Language.Parser]::ParseInput($o, [ref]$null, [ref]$mal)
            "$($mal.Count) $($o.IndexOfAny([char[]]@(34, 13, 10))) $($o.Length -lt 8000) $($o.Contains($h))" | Should BeExactly '0 -1 True True'
            @($arbol.FindAll({ param($n) $n -is [Management.Automation.Language.StringConstantExpressionAst] -and $n.Value -ceq $raro }, $true)).Count | Should Be 1
        }
    }
    finally { if ([IO.Directory]::Exists($d)) { [IO.Directory]::Delete($d, $true) } }
}
