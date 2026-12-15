# Comprueba en la VM que un fallo provocado nunca termina con 0: ensayos, Pester y red. Solo ASCII.
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\..\vm\control.psm1" -Force
Assert-Laboratorio
$ps = [Diagnostics.Process]::GetCurrentProcess().MainModule.FileName  # el mismo motor: 5.1 o 7
$raiz = $env:OPTLAB_SALIDA; $lab = "$env:OPTLAB_REPO\pruebas\laboratorio"
$e = @("$lab\ensayos\todos.ps1", '-Carpeta', 'pruebas\laboratorio\pruebas\ensayos-falsos', '-Cuales')
$p = @("$lab\vm\pester.ps1", '-Ruta'); $f = 'pruebas\laboratorio\pruebas\pester-falsos'
$casos = @(
    @('ensayo bien', $true, ($e + '1')), @('un caso fallado', $false, ($e + '2')), @('un caso faltante', $false, ($e + '3')),
    @('ensayo sin casos', $false, ($e + '4')), @('ensayo que se corta con 0', $false, ($e + '5')), @('ensayo con error', $false, ($e + '6')),
    @('ensayo que dice estar bien', $false, ($e + '7')), @('ensayo que no existe', $false, ($e + '9')), @('uno bien y uno mal', $false, ($e + '1,2')),
    @('Pester: salteada', $false, ($p + "$f\salteada.Tests.ps1")),
    @('Pester: salteada permitida', $true, ($p + "$f\salteada.Tests.ps1" + '-Permitidas' + "$f\permitidas.txt")),
    @('Pester: otra salteada, con lista', $false, ($p + "$f\sin-escribir.Tests.ps1" + '-Permitidas' + "$f\permitidas.txt")),
    @('Pester: sin escribir', $false, ($p + "$f\sin-escribir.Tests.ps1")), @('Pester: archivo sin pruebas', $false, ($p + "$f\sin-pruebas.Tests.ps1")),
    @('Pester: archivo que no carga', $false, ($p + "$f\no-carga.Tests.ps1")), @('Pester: error de sintaxis', $false, ($p + "$f\sintaxis.Tests.ps1")),
    @('Pester: exit 0 en una prueba', $false, ($p + "$f\corta.Tests.ps1")), @('Pester: una que falla', $false, ($p + "$f\falla.Tests.ps1")),
    @('Pester: carpeta sin archivos', $false, ($p + 'pruebas\laboratorio\pruebas\ensayos-falsos')),
    @('humo sin red', $true, @("$lab\pruebas\humo.ps1")), @('humo con un adaptador', $false, @("$lab\pruebas\humo.ps1", '-ProbarFalla'))
)
$bien = 0; $i = 0; $r = [ordered]@{}
foreach ($c in $casos) {
    $i++; $env:OPTLAB_SALIDA = "$raiz\$i"; [void][IO.Directory]::CreateDirectory($env:OPTLAB_SALIDA)
    $ErrorActionPreference = 'Continue'; $s = & $ps -NoProfile -NonInteractive -ExecutionPolicy Bypass -File @($c[2]) 2>&1 | ForEach-Object { "$_" }
    $cod = $LASTEXITCODE; $ErrorActionPreference = 'Stop'; [IO.File]::WriteAllLines("$env:OPTLAB_SALIDA\consola.txt", [string[]]@($s))
    $ok = ($cod -eq 0) -eq $c[1]; if ($ok) { $bien++ }; $r[$c[0]] = $(if ($cod) { 'falla' } else { 'pasa' })
    '{0,-5} {1,-36} codigo {2}  {3}' -f $(if ($ok) { 'BIEN' } else { 'MAL' }), $c[0], $cod, (@($s | Where-Object { $_ -match '^(MAL|RESULTADO)' }) -join ' / ')
}
$env:OPTLAB_SALIDA = $raiz
[IO.File]::WriteAllText("$raiz\resultado.json", (ConvertTo-Json -InputObject $r))
"Fallos provocados: $bien/$($casos.Count)"
if ($bien -eq $casos.Count) { exit 0 } else { exit 1 }
