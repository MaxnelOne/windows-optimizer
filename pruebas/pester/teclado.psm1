# Maneja el programa por teclado en una consola real. Ver teclado.ps1
$utf8 = New-Object Text.UTF8Encoding $false
# Programa: la orden de PowerShell que lo abre. Devuelve @{ fin; codigo; fotos }
function Invoke-Teclas([string]$Programa, [string[]]$Pasos, [int]$Segundos = 300) {
    $d = [IO.Path]::Combine([IO.Path]::GetTempPath(), 'teclado-' + [guid]::NewGuid().ToString('N')); [void][IO.Directory]::CreateDirectory($d)
    try {
        [IO.File]::WriteAllText("$d\programa.txt", $Programa, $utf8); [IO.File]::WriteAllLines("$d\pasos.txt", $Pasos, $utf8)
        $p = Start-Process ([Diagnostics.Process]::GetCurrentProcess().MainModule.FileName) "-NoProfile -ExecutionPolicy Bypass -File `"$PSScriptRoot\teclado.ps1`" -Salida `"$d`"" -WindowStyle Hidden -PassThru
        if (-not $p.WaitForExit($Segundos * 1000)) { $p.Kill(); throw 'la prueba por teclado no terminó' }
        $r = @{ fin = 'ERROR: no empezó'; codigo = -1; fotos = @{} }
        if ([IO.File]::Exists("$d\fin.txt")) { $r.fin = [IO.File]::ReadAllText("$d\fin.txt") }
        if ($r.fin -match '^FIN-DEL-PROGRAMA (\d+)') { $r.codigo = [int]$Matches[1] }
        foreach ($f in [IO.Directory]::GetFiles($d, 'foto-*.txt')) { $r.fotos[[IO.Path]::GetFileNameWithoutExtension($f).Substring(5)] = [IO.File]::ReadAllText($f) }
        $r
    }
    finally { [IO.Directory]::Delete($d, $true) }
}
Export-ModuleMember -Function Invoke-Teclas
