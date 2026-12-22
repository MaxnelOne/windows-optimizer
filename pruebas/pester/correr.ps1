# Corre las pruebas del motor en Windows PowerShell 5.1 y en PowerShell 7, con el Pester 3.4 de Windows.
#   powershell -NoProfile -ExecutionPolicy Bypass -File pruebas\pester\correr.ps1 [-Archivos consola,cortes] [-Paralelo 4] [-RevisionCompleta]
# Un proceso por archivo (o por bloque Describe en los que se parten) y por versión, hasta -Paralelo a la vez. En 6
# núcleos con 12 hilos, 4 terminó antes que 6: los procesos de más se frenan entre sí. Los que
# no aguantan compañía van al final, de a uno. Nada escribe en el registro ni en el sistema. Termina con 0 si todo pasó
# en las dos; un proceso que muere, se pasa del tiempo o no informa cuenta como falla.
[CmdletBinding(PositionalBinding = $false)]
# -RevisionCompleta: cada respaldo guardado se revisa entero, sin recordar entradas (comun.ps1). Va en la tanda final
# de cada versión
param([string[]]$Archivos, [ValidateRange(1, 64)][int]$Paralelo = 4, [int]$TiempoLimite = 1800, [switch]$RevisionCompleta,
    # Para uso interno: un solo archivo, y si se da, un solo bloque Describe. Con -Partes, solo una parte de sus It: la 0,
    # -Aparte trae expresiones separadas por tabulaciones: la parte j corre el It que se llama como la j-ésima, y las
    # que siguen, el resto repartido en orden
    [string]$Uno, [string]$Bloque, [int]$Parte = 0, [int]$Partes = 1, [string]$Aparte = '')
$ErrorActionPreference = 'Stop'

if ($Uno) {
    $m = Get-Module -ListAvailable Pester | Where-Object { $_.Version.Major -eq 3 } | Select-Object -First 1
    if (-not $m) { Import-Module "$env:ProgramFiles\WindowsPowerShell\Modules\Pester\3.4.0\Pester.psd1" } else { Import-Module $m.Path }
    if ($Partes -gt 1) {
        # Los It de las otras partes ni se declaran: cada proceso informa solo los suyos y la suma da el total
        $global:OptimizerParte = @{ Parte = $Parte; Partes = $Partes; Aparte = @($Aparte.Split("`t") | Where-Object { $_ }); Resto = 0 }
        function global:It {
            [CmdletBinding(DefaultParameterSetName = 'Normal')]
            param([Parameter(Mandatory = $true, Position = 0)][string]$Name, [Parameter(Position = 1)][scriptblock]$Test = {},
                [Collections.IDictionary[]]$TestCases, [Parameter(ParameterSetName = 'Pending')][switch]$Pending,
                [Parameter(ParameterSetName = 'Skip')][switch]$Skip)
            $p = $global:OptimizerParte
            $j = -1; for ($i = 0; $i -lt $p.Aparte.Count -and $j -lt 0; $i++) { if ($Name -match $p.Aparte[$i]) { $j = $i } }
            if ($j -ge 0) { $mia = $p.Parte -eq $j }
            else { $m = $p.Aparte.Count; $mia = ($p.Resto % ($p.Partes - $m)) + $m -eq $p.Parte; $p.Resto++ }
            if ($mia) { Pester\It @PSBoundParameters }
        }
    }
    $r = if ($Bloque) { Invoke-Pester -Script $Uno -TestName $Bloque -PassThru } else { Invoke-Pester -Script $Uno -PassThru }
    $fallas = @($r.TestResult | Where-Object { -not $_.Passed } | ForEach-Object { "$($_.Describe) / $($_.Name)" }) -join ' | '
    # El renglón que lee el que reparte: sin él, cuenta como falla
    "@@RESUMEN`t$($PSVersionTable.PSVersion)`t$($r.PassedCount)`t$($r.TotalCount)`t$fallas"
    exit 0
}

# Los que van solos al final: abren consolas de verdad o lanzan el programa y miden lo que tarda en responder
$solos = 'consola-real', 'lanzador'
# Los que mandan el tiempo se parten por bloque Describe, y los bloques más largos, en partes: la 0 con los It que se
# llaman como Aparte (uno muy largo, una parte cada uno), y el resto repartido entre las demás
$partir = @{
    contrato = @{ 'Vectores del contrato y de los átomos reales' = @{ Partes = 4; Aparte = 'sesion\.json: todo-el-catalogo-sobre-otros-valores$', 'sesion\.json: todo-el-catalogo-sobre-un-perfil-vacio$' } }
    consola  = @{ 'Consola' = @{ Partes = 3; Aparte = @('^recorre todo') } }
}
# Los más largos primero, así el último en terminar no es uno grande
$orden = 'cortes', 'contrato', 'consola', 'detalle', 'lectura', 'equipo'

$todos = @(Get-ChildItem -LiteralPath $PSScriptRoot -Filter '*.Tests.ps1' | Sort-Object Name)
if ($Archivos) {
    $elegidos = @()
    # Con -File llegan como un solo texto: "-Archivos consola,cortes"
    foreach ($a in @($Archivos | ForEach-Object { $_.Split(",") } | ForEach-Object { $_.Trim() } | Where-Object { $_ })) {
        $n = [IO.Path]::GetFileName($a) -replace '(\.Tests)?(\.ps1)?$', ''
        $x = @($todos | Where-Object { $_.Name -ceq "$n.Tests.ps1" })
        if (-not $x) { Write-Host "No hay pruebas que se llamen $a" -ForegroundColor Red; exit 2 }
        $elegidos += $x
    }
    $todos = @($elegidos | Sort-Object Name -Unique)
}

$exes = @()
$resumen = @(); $mal = 0
foreach ($exe in 'powershell.exe', 'pwsh.exe') {
    if (Get-Command $exe -ErrorAction SilentlyContinue) { $exes += $exe } else { $resumen += "$($exe): no está en este equipo"; $mal = 1 }
}

# Los trabajos: archivo y bloque, por cada versión
$trabajos = New-Object Collections.Generic.List[object]
foreach ($f in $todos) {
    $n = $f.Name -replace '\.Tests\.ps1$', ''
    $bloques = @($null)
    if ($partir.Contains($n)) {
        $bloques = @([regex]::Matches([IO.File]::ReadAllText($f.FullName), "(?m)^Describe '([^']+)'") | ForEach-Object { $_.Groups[1].Value })
        if (-not $bloques) { $bloques = @($null) }
    }
    $peso = [array]::IndexOf($orden, $n); if ($peso -lt 0) { $peso = $orden.Count }
    foreach ($b in $bloques) {
        $pp = $null; if ($b -and $partir[$n].Contains($b)) { $pp = $partir[$n][$b] }
        $partes = if ($pp) { $pp.Partes } else { 1 }
        for ($k = 0; $k -lt $partes; $k++) { foreach ($exe in $exes) {
            # Los It largos que van aparte arrancan primero
            $w = $peso; if ($pp -and $k -lt @($pp.Aparte).Count) { $w = -1 }
            $trabajos.Add([pscustomobject]@{ Exe = $exe; Archivo = $f.FullName; Nombre = $n; Bloque = $b; Parte = $k; Partes = $partes; Aparte = $(if ($pp) { @($pp.Aparte) -join "`t" } else { '' })
                    Solo = $solos -ccontains $n; Peso = $w
                    Proceso = $null; Salida = $null; Error = $null; Inicio = $null; Segundos = 0; Version = $null; Pasadas = 0; Total = 0; Fallas = ''; Problema = $null })
        } }
    }
}
$cola = New-Object Collections.Generic.List[object]
foreach ($t in @($trabajos | Where-Object { -not $_.Solo } | Sort-Object Peso, Nombre, Exe, Parte)) { $cola.Add($t) }
foreach ($t in @($trabajos | Where-Object { $_.Solo } | Sort-Object Nombre, Exe)) { $cola.Add($t) }

# Lo heredan los procesos de las pruebas
if ($RevisionCompleta) { $env:OPTIMIZER_REVISION_COMPLETA = '1' } else { $env:OPTIMIZER_REVISION_COMPLETA = $null }
$carpeta = [IO.Path]::Combine([IO.Path]::GetTempPath(), 'optimizer-pester-' + [guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($carpeta)
$reloj = [Diagnostics.Stopwatch]::StartNew()

function Get-Etiqueta($T) { "$($T.Nombre)$(if ($T.Bloque) { " [$($T.Bloque)$(if ($T.Partes -gt 1) { " $($T.Parte + 1)/$($T.Partes)" })]" }) en $(if ($T.Exe -ceq 'pwsh.exe') { '7' } else { '5.1' })" }
function Start-Trabajo($T, [int]$N) {
    $T.Salida = [IO.Path]::Combine($carpeta, "$N.txt"); $T.Error = [IO.Path]::Combine($carpeta, "$N.err")
    $a = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSCommandPath`"", '-Uno', "`"$($T.Archivo)`"")
    if ($T.Bloque) { $a += '-Bloque', "`"$($T.Bloque)`"" }
    if ($T.Partes -gt 1) { $a += '-Parte', $T.Parte, '-Partes', $T.Partes, '-Aparte', "`"$($T.Aparte)`"" }
    $T.Inicio = $reloj.Elapsed
    $T.Proceso = Start-Process $T.Exe -ArgumentList $a -NoNewWindow -PassThru -RedirectStandardOutput $T.Salida -RedirectStandardError $T.Error
}
function Complete-Trabajo($T) {
    $T.Segundos = ($reloj.Elapsed - $T.Inicio).TotalSeconds
    $renglon = @(Get-Content -LiteralPath $T.Salida -Encoding UTF8 -ErrorAction SilentlyContinue | Where-Object { $_ -clike '@@RESUMEN*' })
    if ($T.Problema) { }
    elseif ($renglon.Count -ne 1) { $T.Problema = "terminó sin informar (código $($T.Proceso.ExitCode))" }
    else {
        $p = $renglon[0].Split("`t"); $T.Version = $p[1]; $T.Pasadas = [int]$p[2]; $T.Total = [int]$p[3]; $T.Fallas = $p[4]
        if ($T.Total -lt 1) { $T.Problema = 'no corrió ninguna prueba' }
    }
    $bien = -not $T.Problema -and $T.Pasadas -eq $T.Total
    $texto = "{0,-48} {1,4} de {2,-4} {3,5:0} s" -f (Get-Etiqueta $T), $T.Pasadas, $T.Total, $T.Segundos
    if ($bien) { Write-Host $texto } else { Write-Host "$texto  FALLA $(if ($T.Problema) { $T.Problema } else { $T.Fallas })" -ForegroundColor Red }
}

$corriendo = New-Object Collections.Generic.List[object]; $n = 0
try {
    while ($cola.Count -or $corriendo.Count) {
        # Un solo no arranca hasta que no quede nada corriendo, y mientras corre no arranca otro
        while ($cola.Count -and $corriendo.Count -lt $Paralelo -and -not ($corriendo.Count -and ($cola[0].Solo -or $corriendo[0].Solo))) {
            $t = $cola[0]; $cola.RemoveAt(0); $n++; Start-Trabajo $t $n; $corriendo.Add($t)
        }
        Start-Sleep -Milliseconds 200
        foreach ($t in $corriendo.ToArray()) {
            if (-not $t.Proceso.HasExited -and ($reloj.Elapsed - $t.Inicio).TotalSeconds -gt $TiempoLimite) {
                try { $t.Proceso.Kill() } catch { $null = $_ }
                $t.Problema = "se pasó de $TiempoLimite s y se cerró"; [void]$t.Proceso.WaitForExit(10000)
            }
            if ($t.Proceso.HasExited) { $t.Proceso.WaitForExit(); [void]$corriendo.Remove($t); Complete-Trabajo $t }
        }
    }
}
finally {
    foreach ($t in $corriendo) { try { if (-not $t.Proceso.HasExited) { $t.Proceso.Kill() } } catch { $null = $_ } }
}

# Lo que dijo Pester en los que fallaron, para no tener que volver a correrlos
foreach ($t in $trabajos) {
    if ($t.Problema -or $t.Pasadas -ne $t.Total) {
        Write-Host ''; Write-Host "--- $(Get-Etiqueta $t) ---" -ForegroundColor Red
        foreach ($f in $t.Salida, $t.Error) { if ($f -and (Test-Path -LiteralPath $f)) { Get-Content -LiteralPath $f -Encoding UTF8 | Where-Object { $_ -cnotlike '@@RESUMEN*' } | ForEach-Object { Write-Host $_ } } }
        $mal = 1
    }
}
try { [IO.Directory]::Delete($carpeta, $true) } catch { $null = $_ }

Write-Host ''
foreach ($exe in $exes) {
    $d = @($trabajos | Where-Object { $_.Exe -ceq $exe })
    $v = @($d | Where-Object { $_.Version } | Select-Object -First 1)
    $pasadas = ($d | Measure-Object Pasadas -Sum).Sum; $total = ($d | Measure-Object Total -Sum).Sum
    $suma = ($d | Measure-Object Segundos -Sum).Sum
    $nombre = if ($v) { "PowerShell $($v[0].Version)" } else { $exe }
    $resumen += "$($nombre): $pasadas de $total en $($d.Count) procesos ($([int]$suma) s sumados)"
}
$resumen += "Tiempo total: $([int]$reloj.Elapsed.TotalSeconds) s, hasta $Paralelo a la vez$(if ($RevisionCompleta) { ', con la revisión completa de los respaldos' })"
$resumen | ForEach-Object { Write-Host $_ }
Write-Host $(if ($mal) { 'RESULTADO: FALLA' } else { 'RESULTADO: OK' })
exit $mal
