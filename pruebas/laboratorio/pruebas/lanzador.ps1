# Comprueba los codigos de salida del lanzador con casos reales. Abre varias VM, de a una. Solo ASCII.
#
#   powershell -NoProfile -ExecutionPolicy Bypass -File pruebas\laboratorio\pruebas\lanzador.ps1
$ErrorActionPreference = 'Stop'
$lab = [IO.Path]::GetFullPath("$PSScriptRoot\..")
$ps = "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"
$p = 'pruebas\laboratorio\pruebas'
$casos = @(
    @('humo, administrador', 0, "-Script $p\humo.ps1"),
    @('humo, sistema', 0, "-Script $p\humo.ps1 -Cuenta sistema"),
    @('control en la VM', 0, "-Script $p\control-en-vm.ps1 -Incluir $p\tabla-control.ps1"),
    @('Pester', 0, "-Script pruebas\laboratorio\vm\pester.ps1 -Incluir $p\pester-ejemplo -Argumentos `"-Ruta $p\pester-ejemplo`""),
    @('un ensayo con un caso fallado', 1, "-Script pruebas\laboratorio\ensayos\todos.ps1 -Incluir pruebas\laboratorio\ensayos,$p -Argumentos `"-Carpeta $p\ensayos-falsos -Cuales 1,2`""),
    @('una prueba de Pester salteada', 1, "-Script pruebas\laboratorio\vm\pester.ps1 -Incluir $p\pester-falsos -Argumentos `"-Ruta $p\pester-falsos\salteada.Tests.ps1`""),
    @('fallos provocados', 0, "-Script $p\fallos-provocados.ps1 -Incluir pruebas\laboratorio\ensayos,$p,pruebas\laboratorio\vm"),
    @('el script falla', 1, "-Script $p\termina-mal.ps1 -Argumentos `"-Modo codigo`" -Cuenta sistema"),
    @('el script lanza un error', 1, "-Script $p\termina-mal.ps1 -Argumentos `"-Modo error`" -Cuenta sistema"),
    @('el script no termina', 2, "-Script $p\termina-mal.ps1 -Argumentos `"-Modo colgado`" -Cuenta sistema -TiempoLimite 45"),
    @('el script llena la salida', 2, "-Script $p\termina-mal.ps1 -Argumentos `"-Modo salida`" -Cuenta sistema"),
    @('el script no existe', 4, "-Script $p\no-existe.ps1"),
    @('el script esta fuera del repo', 4, '-Script ..\..\..\..\x.ps1'),
    @('PowerShell 7 (4 si falta el paquete)', $(if (Test-Path "$lab\paquetes\PowerShell-*-win-x64.zip") { 0 } else { 4 }), "-Script $p\humo.ps1 -PowerShell7")
)
$bien = 0
foreach ($c in $casos) {
    # Una sola linea de comandos, con las mismas comillas que escribiria una persona (ver README)
    $x = New-Object Diagnostics.Process
    $x.StartInfo.FileName = $ps; $x.StartInfo.UseShellExecute = $false; $x.StartInfo.RedirectStandardOutput = $true
    $x.StartInfo.Arguments = "-NoProfile -ExecutionPolicy Bypass -File `"$lab\laboratorio.ps1`" $($c[2])"
    # 3 = otra sesion esta usando el Sandbox, que es uno solo: se espera, hasta una hora
    for ($v = 0; $v -lt 120; $v++) { [void]$x.Start(); $s = $x.StandardOutput.ReadToEnd(); $x.WaitForExit(); $codigo = $x.ExitCode; if ($codigo -ne 3) { break }; Start-Sleep 30 }
    $i = $s | ConvertFrom-Json
    $ok = $i -and $codigo -eq $c[1] -and $i.vm_cerrada -ne $false; if ($ok) { $bien++ }
    '{0,-5} {1,-36} codigo {2} (esperado {3})  {4,6} s  {5}' -f $(if ($ok) { 'BIEN' } else { 'MAL' }), $c[0], $codigo, $c[1], $i.segundos, $i.mensaje
}
"Lanzador: $bien/$($casos.Count)"
if ($bien -eq $casos.Count) { 'RESULTADO: OK'; exit 0 } else { 'RESULTADO: FALLA'; exit 1 }
