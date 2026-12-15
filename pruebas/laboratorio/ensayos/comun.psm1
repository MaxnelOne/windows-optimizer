# Lo que comparten los ensayos. Exige el control: fuera de la VM termina el proceso. Solo ASCII.
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\..\vm\control.psm1" -Force
Assert-Laboratorio
Import-Module "$PSScriptRoot\..\vm\cuentas.psm1" -Force
if (-not ('Lab' -as [type])) { Add-Type -TypeDefinition ([IO.File]::ReadAllText("$PSScriptRoot\nativo.cs")) }

# Borrar, copiar y comparar claves enteras pide estos privilegios; el administrador los tiene, apagados
foreach ($p in 'SeBackupPrivilege', 'SeRestorePrivilege', 'SeSecurityPrivilege') { if (-not [Lab]::Privilegio($p, $true)) { throw "no se pudo activar $p" } }

$casos = New-Object Collections.ArrayList
$datos = [ordered]@{}
$medidas = [ordered]@{}

function ConvertTo-Compacto($o) {
    if ($null -eq $o) { 'nulo' } elseif ($o -is [string]) { $o } else { ConvertTo-Json -InputObject $o -Compress -Depth 6 }
}
# Un caso con resultado esperado: lo que tiene que pasar para que el contrato se sostenga.
function Add-Caso([string]$nombre, $esperado, $obtenido) {
    $e = ConvertTo-Compacto $esperado; $o = ConvertTo-Compacto $obtenido
    [void]$casos.Add([ordered]@{ caso = $nombre; bien = ($e -ceq $o); esperado = $e; obtenido = $o })
}
# Un hecho que se queria saber. Tiene que dar igual en cada corrida.
function Add-Dato([string]$nombre, $valor) { $datos[$nombre] = $valor }
# Numeros que pueden cambiar entre corridas (tiempos, tamanos). Van a otro archivo.
function Add-Medida([string]$nombre, $valor) { $medidas[$nombre] = $valor }
# $esperados: cuantos casos tiene el ensayo. Si corrieron otros, o alguno no dio lo esperado, termina con 1.
function Save-Ensayo([string]$nombre, [int]$esperados) {
    $r = [ordered]@{ ensayo = $nombre; esperados = $esperados; casos = $casos.Count; bien = @($casos | Where-Object { $_.bien }).Count; detalle = $casos; datos = $datos }
    [IO.File]::WriteAllText("$env:OPTLAB_SALIDA\$nombre.json", (ConvertTo-Json -InputObject $r -Depth 8))
    [IO.File]::WriteAllText("$env:OPTLAB_SALIDA\$nombre.medidas.json", (ConvertTo-Json -InputObject $medidas -Depth 6))
    "$nombre`: $($r.bien)/$($r.casos), de $esperados esperados"
    $casos | Where-Object { -not $_.bien } | ForEach-Object { "  DISTINTO $($_.caso): esperado $($_.esperado), obtenido $($_.obtenido)" }
    if (-not $esperados -or $r.casos -ne $esperados -or $r.bien -ne $r.casos) { exit 1 }
}
function ConvertFrom-Hex([string]$h) {
    $b = New-Object byte[] ($h.Length / 2)
    for ($i = 0; $i -lt $b.Length; $i++) { $b[$i] = [Convert]::ToByte($h.Substring($i * 2, 2), 16) }
    , $b
}
function ConvertTo-Hex($b) { if ($null -eq $b) { 'nulo' } else { ([BitConverter]::ToString([byte[]]$b) -replace '-', '').ToLowerInvariant() } }
# "tipo:datos", o "error N"
function Format-Valor($v) { if ($v.Error) { "error $($v.Error)" } else { "$($v.Tipo):$(ConvertTo-Hex $v.Datos)" } }
function Get-Huella([string]$t) {
    $s = [Security.Cryptography.SHA256]::Create()
    (ConvertTo-Hex $s.ComputeHash([Text.Encoding]::UTF8.GetBytes($t))).Substring(0, 16)
}
function Compare-Foto([string]$antes, [string]$despues) {
    if ($antes -ceq $despues) { return 'identica' }
    $a = $antes -split "`n"; $d = $despues -split "`n"
    $dif = @($a | Where-Object { $d -cnotcontains $_ } | ForEach-Object { "- $_" }) + @($d | Where-Object { $a -cnotcontains $_ } | ForEach-Object { "+ $_" })
    'distinta: ' + (($dif | Select-Object -First 8) -join ' ; ').Replace($yo, '<SID>')
}
$yo = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
Export-ModuleMember -Function * -Variable yo
