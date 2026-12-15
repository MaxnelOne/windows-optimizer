# Lee los ejemplos y los vectores con PowerShell, sin nada instalado, y recalcula los ids con una
# implementacion aparte de la de Python (a partir de la que escribio R en T-003). No toca el sistema.
#
#   powershell -NoProfile -ExecutionPolicy Bypass -File pruebas\esquema\leer_con_powershell.ps1
#
# Solo ASCII en este archivo: Windows PowerShell 5.1 lee como ANSI un .ps1 sin BOM.
$ErrorActionPreference = 'Stop'
$raiz = Split-Path (Split-Path $PSScriptRoot)
$utf8 = New-Object Text.UTF8Encoding($false, $true)
$sha = [Security.Cryptography.SHA256]::Create()

function Read-Doc([string]$ruta) {
    $texto = [IO.File]::ReadAllText($ruta, $utf8)
    # PowerShell 7 convierte las fechas ISO en DateTime; 5.1 las deja como cadena
    if ((Get-Command ConvertFrom-Json).Parameters.ContainsKey('DateKind')) { return ConvertFrom-Json $texto -DateKind String }
    ConvertFrom-Json $texto
}
function ConvertTo-Cadena([string]$s) {
    $b = New-Object Text.StringBuilder
    foreach ($c in $s.ToCharArray()) {
        switch ([int]$c) {
            34 { [void]$b.Append('\"'); break }
            92 { [void]$b.Append('\\'); break }
            10 { [void]$b.Append('\n'); break }
            13 { [void]$b.Append('\r'); break }
            9 { [void]$b.Append('\t'); break }
            8 { [void]$b.Append('\b'); break }
            12 { [void]$b.Append('\f'); break }
            { $_ -lt 32 } { [void]$b.Append('\u' + $_.ToString('x4')); break }
            default { [void]$b.Append($c) }
        }
    }
    '"' + $b.ToString() + '"'
}
# sangria -1: forma compacta (ids); 2: forma de archivo
function ConvertTo-Canonico($o, [int]$sangria = -1, [int]$nivel = 0) {
    $nl = ''; $fin = ''; $sep = ':'
    if ($sangria -ge 0) { $nl = "`n" + (' ' * ($sangria * ($nivel + 1))); $fin = "`n" + (' ' * ($sangria * $nivel)); $sep = ': ' }
    if ($null -eq $o) { return 'null' }
    if ($o -is [string]) { return ConvertTo-Cadena $o }
    if ($o -is [bool]) { if ($o) { return 'true' } else { return 'false' } }
    if ($o -is [int] -or $o -is [long]) { return $o.ToString([Globalization.CultureInfo]::InvariantCulture) }
    $p = New-Object Collections.Generic.List[string]
    if ($o -is [array]) {
        if ($o.Length -eq 0) { return '[]' }
        foreach ($e in $o) { $p.Add($nl + (ConvertTo-Canonico $e $sangria ($nivel + 1))) }
        return '[' + ($p -join ',') + $fin + ']'
    }
    if ($o -is [Management.Automation.PSCustomObject]) {
        $claves = [string[]]@($o.PSObject.Properties | ForEach-Object { $_.Name })
        if ($claves.Length -eq 0) { return '{}' }
        [Array]::Sort($claves, [StringComparer]::Ordinal)
        foreach ($k in $claves) { $p.Add($nl + (ConvertTo-Cadena $k) + $sep + (ConvertTo-Canonico $o.PSObject.Properties[$k].Value $sangria ($nivel + 1))) }
        return '{' + ($p -join ',') + $fin + '}'
    }
    throw "tipo no previsto: $($o.GetType().FullName)"
}
function ConvertTo-Minusculas($o) {
    if ($o -is [string]) {
        $a = $o.ToCharArray()
        for ($i = 0; $i -lt $a.Length; $i++) { if ([int]$a[$i] -ge 65 -and [int]$a[$i] -le 90) { $a[$i] = [char]([int]$a[$i] + 32) } }
        return -join $a
    }
    if ($o -is [array]) { $r = @(foreach ($e in $o) { ConvertTo-Minusculas $e }); return , $r }
    if ($o -is [Management.Automation.PSCustomObject]) {
        $h = [ordered]@{}
        foreach ($q in $o.PSObject.Properties) { $h[$q.Name] = ConvertTo-Minusculas $q.Value }
        return [pscustomobject]$h
    }
    $o
}
function Get-Nucleo($a) {
    $h = [ordered]@{ tipo = $a.tipo; accion = $a.accion; objetivo = (ConvertTo-Minusculas $a.objetivo) }
    if ($a.PSObject.Properties['valor']) {
        $v = $a.valor
        if ($a.tipo -eq 'comando') {
            $l = @(($v -replace "`r`n", "`n" -replace "`r", "`n").Split("`n") | ForEach-Object { $_.TrimEnd(' ', "`t") })
            $i = 0; $j = $l.Length - 1
            while ($i -le $j -and $l[$i] -eq '') { $i++ }
            while ($j -ge $i -and $l[$j] -eq '') { $j-- }
            $v = ($l[$i..$j]) -join "`n"
        }
        if ($a.tipo -eq 'firewall') {
            $v = $v.PSObject.Copy()
            foreach ($k in 'perfiles', 'puertos_remotos', 'direcciones_remotas') {
                if ($v.PSObject.Properties[$k]) { $x = [string[]]$v.$k; [Array]::Sort($x, [StringComparer]::Ordinal); $v.$k = [object[]]$x }
            }
        }
        $h['valor'] = $v
    }
    if ($a.PSObject.Properties['tipo_dato']) { $h['tipo_dato'] = $a.tipo_dato }
    [pscustomobject]$h
}
$prefijo = @{ registro = 'reg'; servicio = 'svc'; tarea_programada = 'tsk'; appx = 'apx'; caracteristica_opcional = 'opt'; capacidad = 'cap'; archivo = 'fil'
    hosts = 'hst'; firewall = 'fwl'; dns = 'dns'; defender = 'def'; energia = 'pwr'; arranque_bcd = 'bcd'; comando = 'cmd' }
function Get-IdAtomo($a) {
    $hash = $sha.ComputeHash($utf8.GetBytes((ConvertTo-Canonico (Get-Nucleo $a))))
    $prefijo[$a.tipo] + '-' + ((($hash | ForEach-Object { $_.ToString('x2') }) -join '').Substring(0, 16))
}

$mal = New-Object Collections.Generic.List[string]
$esquema = Join-Path $raiz 'pruebas\esquema'

# 1. documentos validos y datos reales: se leen y vuelven a salir identicos en forma canonica
$archivos = @(Get-ChildItem (Join-Path $esquema 'validos') -Recurse -Filter *.json) + @(Get-ChildItem (Join-Path $raiz 'catalogo\datos'), (Join-Path $raiz 'catalogo\i18n') -Recurse -Filter *.json) + @(Get-Item (Join-Path $raiz 'catalogo\manifiesto.json'))
$iguales = 0
foreach ($f in $archivos) {
    if (((ConvertTo-Canonico (Read-Doc $f.FullName) 2) + "`n") -ceq [IO.File]::ReadAllText($f.FullName, $utf8)) { $iguales++ } else { $mal.Add("no vuelve identico: $($f.Name)") }
}

# 2. ids de todos los atomos, contando aparte los de registro
$vectores = @{}
foreach ($v in (Read-Doc (Join-Path $esquema 'vectores_id.json')).vectores) { $vectores[$v.origen] = $v }
$total = 0; $bien = 0; $regTotal = 0; $regBien = 0
$atomos = New-Object Collections.Generic.List[object]
foreach ($f in Get-ChildItem (Join-Path $esquema 'validos\atomo') -Filter *.json) {
    $atomos.Add([pscustomobject]@{ origen = "pruebas/esquema/validos/atomo/$($f.Name)"; atomo = (Read-Doc $f.FullName) })
}
foreach ($n in (Read-Doc (Join-Path $esquema 'nucleos_dificiles.json')).nucleos) { $atomos.Add([pscustomobject]@{ origen = "pruebas/esquema/nucleos_dificiles.json#$($n.nombre)"; atomo = $n.atomo }) }
foreach ($x in $atomos) {
    $id = Get-IdAtomo $x.atomo
    $v = $vectores[$x.origen]
    $ok = $id -ceq $v.id -and (ConvertTo-Canonico (Get-Nucleo $x.atomo)) -ceq $v.nucleo_canonico
    if ($x.atomo.PSObject.Properties['id']) {
        $ok = $ok -and $id -ceq $x.atomo.id
        if ($x.atomo.tipo -eq 'registro') { $regTotal++; if ($ok) { $regBien++ } }
    }
    $total++; if ($ok) { $bien++ } else { $mal.Add("id distinto: $($x.origen) $id") }
}

# 3. hash de cada archivo del manifiesto y hash total
$man = Read-Doc (Join-Path $raiz 'catalogo\manifiesto.json')
$hashes = 0
foreach ($a in $man.archivos) {
    $h = ($sha.ComputeHash([IO.File]::ReadAllBytes((Join-Path (Join-Path $raiz 'catalogo') $a.ruta))) | ForEach-Object { $_.ToString('x2') }) -join ''
    if ($h -ceq $a.sha256) { $hashes++ } else { $mal.Add("hash distinto: $($a.ruta)") }
}
$h = ($sha.ComputeHash($utf8.GetBytes((ConvertTo-Canonico ([object[]]$man.archivos)))) | ForEach-Object { $_.ToString('x2') }) -join ''
if ($h -cne $man.sha256) { $mal.Add('hash total distinto') }

# 4. vectores de lectura: DWORD y QWORD sin signo
$lectura = (Read-Doc (Join-Path $raiz 'pruebas\vectores\contrato\lectura.json')).casos
$leidos = 0
foreach ($c in $lectura) {
    switch ($c.tipo_dato) {
        'REG_DWORD' { $r = [BitConverter]::ToUInt32([BitConverter]::GetBytes([int]$c.leido), 0) }
        'REG_QWORD' { $r = [BitConverter]::ToUInt64([BitConverter]::GetBytes([long]$c.leido), 0).ToString() }
        default { $r = $c.leido }
    }
    if ("$r" -ceq "$($c.espera)") { $leidos++ } else { $mal.Add("lectura: $($c.caso)") }
}

"PowerShell $($PSVersionTable.PSVersion)"
"documentos que vuelven identicos: $iguales/$($archivos.Count)"
"ejemplos de registro leidos con id igual: $regBien/$regTotal"
"ids iguales en total, con los casos dificiles: $bien/$total"
"hashes del manifiesto: $hashes/$(@($man.archivos).Count)"
"vectores de lectura: $leidos/$(@($lectura).Count)"
$mal
if ($mal.Count) { 'RESULTADO: FALLA'; exit 1 }
'RESULTADO: OK'
