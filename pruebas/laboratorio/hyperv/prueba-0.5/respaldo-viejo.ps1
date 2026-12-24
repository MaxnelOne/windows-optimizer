# Hace un respaldo con una version publicada vieja (P-57): carga su motor y su catalogo, aplica unos pocos atomos reversibles
# que la 0.5 tambien conoce y anota el respaldo. Lo llama prueba-0.5.ps1 en un proceso aparte, uno por version, porque cada
# version trae sus propias funciones. Solo en la VM del laboratorio. Solo ASCII.
param(
    [Parameter(Mandatory)][string]$Paquete,
    # Ids que la 0.5 conoce, uno por renglon
    [Parameter(Mandatory)][string]$Conocidos,
    # Objetivos ya usados por otra version, uno por renglon; se agregan los de esta
    [Parameter(Mandatory)][string]$Usados,
    [int]$Registro = 3,
    [int]$Equipo = 1,
    [Parameter(Mandatory)][string]$Salida
)
$ErrorActionPreference = 'Stop'
trap { [Console]::Out.WriteLine("ERROR: $($_.Exception.Message) | $($_.InvocationInfo.PositionMessage) | $($_.ScriptStackTrace)"); exit 1 }
Import-Module "$PSScriptRoot\..\..\vm\control.psm1" -Force
Assert-Laboratorio
Import-Module (Join-Path $Paquete 'OptimizerRebuild.psm1') -DisableNameChecking
$sid = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
# Otro nombre que el del parametro: PowerShell no distingue mayusculas, y $conocidos seria el mismo $Conocidos [string]
$mapaConocidos = @{}; foreach ($l in [IO.File]::ReadAllLines($Conocidos)) { if ($l) { $mapaConocidos[$l] = 1 } }
$mapaUsados = @{}; if (Test-Path $Usados) { foreach ($l in [IO.File]::ReadAllLines($Usados)) { if ($l) { $mapaUsados[$l] = 1 } } }
function Get-Objetivo($a) {
    $o = $a.objetivo
    switch ($a.tipo) {
        'registro' { "reg|$($o.colmena)|$($o.ruta)|$($o.nombre)".ToLowerInvariant() }
        'servicio' { "svc|$($o.nombre)".ToLowerInvariant() }
        'tarea_programada' { "tsk|$($o.carpeta)|$($o.nombre)".ToLowerInvariant() }
        default { "$($a.tipo)|$($o.nombre)".ToLowerInvariant() }
    }
}
$cat = Open-Catalogo (Join-Path $Paquete 'catalogo')
if (-not $cat) { throw "el catalogo de $Paquete no se pudo abrir" }
$s = New-Sistema $cat $sid
$app = New-App $cat $s (Open-Sesion $s) $null
$elegidos = @(); $cuenta = @{ registro = 0; equipo = 0 }
foreach ($a in $cat.Atomos) {
    if (-not $mapaConocidos.ContainsKey($a.id) -or $app.Motivos[$a.id] -or $app.Detecciones[$a.id] -cne 'no_aplicado') { continue }
    if ($a.reversion.reversibilidad -cne 'reversible' -or $a.relaciones.depende_de.Count) { continue }
    $k = Get-Objetivo $a; if ($mapaUsados.ContainsKey($k)) { continue }
    # Solo lo que aca se puede aplicar y no lo esta
    if ($app.Motivos[$a.id] -or $app.Detecciones[$a.id] -cne 'no_aplicado') { continue }
    if ($a.tipo -ceq 'registro' -and $cuenta.registro -lt $Registro) { $cuenta.registro++ }
    elseif ('servicio', 'tarea_programada' -ccontains $a.tipo -and $cuenta.equipo -lt $Equipo) { $cuenta.equipo++ }
    else { continue }
    $mapaUsados[$k] = 1; $elegidos += $a
}
if (-not $elegidos.Count) { throw "la version de $Paquete no tiene atomos para probar" }
$r = Invoke-Aplicar $app.Sistema $app.Sesion $elegidos
if ($r.causa) { throw "no se pudo aplicar con $Paquete : $($r.causa)" }
[IO.File]::WriteAllLines($Usados, [string[]]@($mapaUsados.Keys))
$doc = $r.respaldo.Doc
$o = [ordered]@{
    respaldo = [string]$doc.id; version_esquema = [string]$doc.version_esquema; estado = [string]$doc.estado
    atomos = @($elegidos | ForEach-Object { $_.id })
    resultados = @($doc.entradas | ForEach-Object { "$($_.id_atomo) $($_.resultado)" })
}
[IO.File]::WriteAllText($Salida, ($o | ConvertTo-Json -Depth 4))
"respaldo $($o.respaldo) ($($o.version_esquema)): " + ($o.resultados -join ', ')
