<#
.SYNOPSIS
Corre en la PC la prueba completa de la 0.5 por etapas, cada una desde el punto limpio de la VM. Solo ASCII.

.DESCRIPTION
Etapas: respaldos, ajustes-1..N y reinicio. Al terminar cada una copia su salida a -Destino\completa-<programa>\<etapa>\ y
recien entonces deja terminada.json. Si la PC se corta, el mismo comando saltea las terminadas y repite la que quedo a medias.
Una etapa con fallas tambien esta terminada: corta ahi (exit 1) para mirarla; -Seguir corre igual las que faltan.
El programa (src\powershell y catalogo) y paquetes-publicados tienen que estar en pruebas\laboratorio\resultados\.

Codigos de salida: 0 todas bien - 1 alguna con fallas - 2 una etapa no llego a terminar
#>
param(
    # Nombre de la carpeta del programa en pruebas\laboratorio\resultados
    [Parameter(Mandatory)][string]$Programa,
    # Donde quedan los resultados: fuera del worktree, que se borra al archivar
    [Parameter(Mandatory)][string]$Destino,
    [ValidateRange(1, 20)][int]$Partes = 3,
    [string]$Maquina = 'OptLab-W11',
    [switch]$Seguir
)
$ErrorActionPreference = 'Stop'
trap { [Console]::Out.WriteLine("ERROR: $($_.Exception.Message)"); exit 2 }
$aqui = 'pruebas\laboratorio'; $lab = [IO.Path]::GetFullPath("$PSScriptRoot\..\.."); $vm = "C:\OptLab\entrada\repo\$aqui"
foreach ($x in "$Programa\src\powershell\OptimizerRebuild.psm1", "$Programa\catalogo\manifiesto.json", 'paquetes-publicados') { if (-not (Test-Path "$lab\resultados\$x")) { throw "falta $lab\resultados\$x" } }
$raiz = Join-Path $Destino "completa-$Programa"; [void][IO.Directory]::CreateDirectory($raiz)
# La huella del catalogo probado: retomar con otro programa bajo el mismo nombre mezclaria resultados
$huella = @(Get-ChildItem "$lab\resultados\$Programa\src", "$lab\resultados\$Programa\catalogo" -Recurse -File | Sort-Object FullName | ForEach-Object { (Get-FileHash $_.FullName -Algorithm SHA256).Hash }) + "partes $Partes" -join "`n"
if ((Test-Path "$raiz\programa.txt") -and [IO.File]::ReadAllText("$raiz\programa.txt") -cne $huella) { throw "$raiz es de otro programa o de otra cantidad de partes" }
[IO.File]::WriteAllText("$raiz\programa.txt", $huella)
$etapas = @(@{ n = 'respaldos'; a = '-Etapa respaldos'; r = 0 }) + @(1..$Partes | ForEach-Object { @{ n = "ajustes-$_"; a = "-Etapa ajustes -Parte $_ -Partes $Partes"; r = 0 } }) + @(@{ n = 'reinicio'; a = '-Etapa reinicio'; r = 4 })
$mal = 0
foreach ($e in $etapas) {
    $d = "$raiz\$($e.n)"; $marca = "$d\terminada.json"
    if (Test-Path $marca) { $m = [IO.File]::ReadAllText($marca) | ConvertFrom-Json; "$($e.n): ya estaba terminada, $($m.bien) bien, $($m.mal) mal" }
    else {
        "$((Get-Date).ToString('HH:mm:ss')) $($e.n): empieza"
        $antes = @(Get-ChildItem "$lab\resultados" -Directory -Filter '*-hyperv-prueba-0.5-*' | ForEach-Object { $_.Name })
        $c = @{ Script = "$aqui\hyperv\prueba-0.5\prueba-0.5.ps1"; Cuenta = 'interactivo'; TiempoLimite = 7200; Reinicios = $e.r; Maquina = $Maquina; Esperar = 600
            Incluir = @("$aqui\hyperv\prueba-0.5", "$aqui\hyperv\mediciones", "$aqui\vm", "$aqui\resultados\$Programa", "$aqui\resultados\paquetes-publicados")
            Argumentos = "-Programa $vm\resultados\$Programa -Lector $vm\hyperv\mediciones\estado-inicial.ps1 -Paquetes $vm\resultados\paquetes-publicados -Modo todo $($e.a)" }
        & "$PSScriptRoot\..\correr.ps1" @c | Out-Null
        $n = @(Get-ChildItem "$lab\resultados" -Directory -Filter '*-hyperv-prueba-0.5-*' | Where-Object { $antes -cnotcontains $_.Name } | Sort-Object Name)[-1]
        $f = if ($n) { "$($n.FullName)\salida\resultado.json" } else { '' }
        if (-not $f -or -not (Test-Path $f)) { "$($e.n): NO TERMINO ($($n.Name)). El mismo comando la repite"; exit 2 }
        $j = [IO.File]::ReadAllText($f) | ConvertFrom-Json
        if ('ok', 'falla' -cnotcontains $j.estado) { "$($e.n): NO TERMINO, quedo en $($j.estado) ($($n.Name)). El mismo comando la repite"; exit 2 }
        if (Test-Path $d) { Move-Item $d "$d-sin-terminar-$((Get-Date).ToString('yyyyMMdd-HHmmss'))" }
        Copy-Item "$($n.FullName)\salida" $d -Recurse; Copy-Item "$($n.FullName)\laboratorio.json" $d
        $m = [pscustomobject]@{ corrida = $n.Name; bien = $j.bien; mal = $j.mal }
        [IO.File]::WriteAllText($marca, ($m | ConvertTo-Json))
        "$((Get-Date).ToString('HH:mm:ss')) $($e.n): $($m.bien) bien, $($m.mal) mal"
    }
    if ($m.mal) { $mal += $m.mal; if (-not $Seguir) { "corta en $($e.n) por sus fallas: ver $d"; exit 1 } }
}
"RESULTADO: $($etapas.Count) etapas terminadas, $mal fallas"
if ($mal) { exit 1 }
