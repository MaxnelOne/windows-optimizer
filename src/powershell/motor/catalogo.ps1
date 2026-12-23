# SPDX-License-Identifier: GPL-3.0-or-later
# Catálogo: abrirlo, comprobarlo, filtrar lo compatible y armar el plan (ADR 0006, 0008, 0011 y 0012).

$script:Utf8 = New-Object Text.UTF8Encoding($false, $true)

function Test-VersionAdmitida([string]$Version) { $Version.Split('.')[0] -ceq '1' }

# usar o rechazar. Contenido: ruta -> bytes. Las clases que no se conocen se ignoran.
function Test-Catalogo($Manifiesto, $Contenido) {
    if (-not (Test-VersionAdmitida $Manifiesto.version_esquema)) { return 'rechazar' }
    foreach ($f in $Manifiesto.archivos) {
        if ('agrupacion', 'ajustes', 'ediciones', 'lote', 'textos' -cnotcontains $f.clase) { continue }
        $b = $Contenido[$f.ruta]
        if ($null -eq $b -or [OptimizerRebuild.Texto]::Sha256($b) -cne $f.sha256) { return 'rechazar' }
    }
    'usar'
}

# Los esquemas del contrato, para reconocer lo que el motor no entiende y validar los respaldos
function Open-Esquemas([string]$Carpeta) {
    $e = New-Object OptimizerRebuild.Esquemas
    foreach ($n in 'comun', 'atomo', 'lote', 'agrupacion', 'ajustes', 'respaldo', 'ediciones', 'textos', 'proyectos', 'manifiesto') {
        $e.Agregar("$n.schema.json", [OptimizerRebuild.Json]::Leer([IO.File]::ReadAllText([IO.Path]::Combine($Carpeta, "$n.schema.json"), $script:Utf8)))
    }
    $e
}

# El catálogo listo para usar, o $null si no se puede usar. Idiomas: de más a menos preferido; es va siempre.
function Open-Catalogo([string]$Carpeta, [string[]]$Idiomas = @()) {
    $esquemas = Open-Esquemas ([IO.Path]::Combine($Carpeta, 'esquema'))
    $man = [OptimizerRebuild.Json]::Leer([IO.File]::ReadAllText([IO.Path]::Combine($Carpeta, 'manifiesto.json'), $script:Utf8))
    if (-not (Test-VersionAdmitida $man.version_esquema)) { return $null }
    $contenido = New-Object 'Collections.Generic.Dictionary[string,byte[]]' ([StringComparer]::Ordinal)
    foreach ($f in $man.archivos) {
        # Nunca sale de la carpeta del catálogo (R-MAN-ARCHIVO)
        if ($f.ruta -cnotmatch '^[A-Za-z0-9_-][A-Za-z0-9._-]*(/[A-Za-z0-9_-][A-Za-z0-9._-]*)+$') { return $null }
        $ruta = [IO.Path]::Combine($Carpeta, $f.ruta.Replace('/', '\'))
        if ([IO.File]::Exists($ruta)) { $contenido[$f.ruta] = [IO.File]::ReadAllBytes($ruta) }
    }
    if ((Test-Catalogo $man $contenido) -cne 'usar') { return $null }

    $c = @{ Manifiesto = $man; Esquemas = $esquemas; Atomos = @(); PorId = @{}; Temas = @(); Caracteristicas = @(); Ajustes = @{}; Familias = @{}; Textos = $null }
    $textos = @{}; $deAjustes = @()
    foreach ($f in $man.archivos) {
        if ('agrupacion', 'ajustes', 'ediciones', 'lote', 'textos' -cnotcontains $f.clase) { continue }
        $doc = [OptimizerRebuild.Json]::Leer($script:Utf8.GetString($contenido[$f.ruta]))
        switch -CaseSensitive ($f.clase) {
            'lote' { foreach ($a in $doc.atomos) { $c.Atomos += $a; $c.PorId[$a.id] = $a } }
            'agrupacion' { $c.Temas += $doc.temas; $c.Caracteristicas += $doc.caracteristicas }
            # Los átomos de los valores nuevos van con los demás, sin estar en ninguna característica (ADR 0024). Después de
            # los de los lotes, esté donde esté el archivo en el manifiesto: el orden de siempre no cambia
            'ajustes' { $deAjustes += $doc.atomos; foreach ($x in $doc.ajustes) { $c.Ajustes[$x.caracteristica] = $x } }
            'ediciones' { foreach ($e in $doc.ediciones) { $c.Familias[[OptimizerRebuild.Texto]::Minusculas($e.edition_id)] = $e.familia } }
            'textos' { if (-not $textos[$doc.idioma]) { $textos[$doc.idioma] = @() }; $textos[$doc.idioma] += $doc.textos }
        }
    }
    foreach ($a in $deAjustes) { $c.Atomos += $a; $c.PorId[$a.id] = $a }
    # Cada idioma tapa al anterior, clave por clave: empieza por es (ADR 0009)
    $c.Textos = New-Object 'Collections.Generic.Dictionary[string,object]' ([StringComparer]::Ordinal)
    $cadena = @('es') + @($Idiomas | Where-Object { $_ -and $_ -cne 'es' })
    [array]::Reverse($cadena, 1, $cadena.Count - 1)
    foreach ($i in $cadena) { foreach ($d in $textos[$i]) { foreach ($k in $d.Keys) { $c.Textos[$k] = $d[$k] } } }
    $c
}

function Test-Texto($Textos, [string]$Clave) { $Textos.ContainsKey($Clave) }

# Texto de una clave con sus marcadores reemplazados. Una clave que no está se ve tal cual, nunca vacía.
$script:Marcador = New-Object regex '\{\{|\}\}|\{([a-z_][a-z0-9_]*)\}'
function Get-Texto($Textos, [string]$Clave, $Datos = @{}) {
    if (-not $Textos.ContainsKey($Clave)) { return $Clave }
    $t = $Textos[$Clave]
    if ($t -isnot [string]) {
        $forma = 'other'
        if ([string]$Datos[$t.variable] -ceq '1' -and $t.formas.ContainsKey('one')) { $forma = 'one' } # regla de es
        $t = $t.formas[$forma]
    }
    if ($t.IndexOf('{') -lt 0 -and $t.IndexOf('}') -lt 0) { return $t } # casi todos
    # Recorriendo las coincidencias y no con un evaluador: en 5.1 llamar un bloque desde .NET por cada una es lento
    $b = New-Object Text.StringBuilder; $desde = 0
    foreach ($m in $script:Marcador.Matches($t)) {
        [void]$b.Append($t, $desde, $m.Index - $desde); $desde = $m.Index + $m.Length
        if ($m.Value -ceq '{{') { [void]$b.Append('{'); continue }
        if ($m.Value -ceq '}}') { [void]$b.Append('}'); continue }
        $v = $Datos[$m.Groups[1].Value]
        if ($null -eq $v) { [void]$b.Append($m.Value) } else { [void]$b.Append([Convert]::ToString($v, [Globalization.CultureInfo]::CurrentCulture)) }
    }
    [void]$b.Append($t, $desde, $t.Length - $desde); $b.ToString()
}

# ---------- compatibilidad y filtro ----------
$script:Criticos = 'tipo', 'accion', 'objetivo', 'valor', 'tipo_dato', 'alcance', 'deteccion', 'reversion', 'requisitos', 'relaciones'

# $false si el átomo trae en un campo crítico algo que este contrato no conoce (ADR 0008)
function Test-Entiende($Esquemas, $Atomo) {
    foreach ($e in $Esquemas.Validar('atomo.schema.json', $Atomo)) {
        if ($e.Ruta.Length -and $script:Criticos -ccontains $e.Ruta[0] -and $e.Ruta -cnotcontains 'evidencia' -and $e.Ruta -cnotcontains 'motivo') { return $false }
    }
    $true
}
function Test-Build($Requisito, $Entorno) {
    if ($null -eq $Requisito.rangos) { return $true }
    foreach ($r in $Requisito.rangos) {
        if ($null -ne $r.familias -and $r.familias -cnotcontains $Entorno.familia) { continue }
        if ($Entorno.build -lt $r.minimo -or ($null -ne $r.maximo -and $Entorno.build -gt $r.maximo)) { continue }
        # El UBR solo se mira en el build mínimo: cada build tiene su propia numeración
        if ($Entorno.build -eq $r.minimo -and $null -ne $r.ubr_minimo -and $Entorno.ubr -lt $r.ubr_minimo) { continue }
        return $true
    }
    $false
}
function Get-MotivoPropio($Esquemas, $Atomo, $Entorno, $Opciones, $Deteccion, $Entiende) {
    # Validar es lo más lento y no cambia: se hace una vez por átomo
    if (-not $Entiende.ContainsKey($Atomo.id)) { $Entiende[$Atomo.id] = Test-Entiende $Esquemas $Atomo }
    if (-not $Entiende[$Atomo.id]) { return 'MOTOR' }
    if (@($Entorno.motor_acciones[$Atomo.tipo]) -cnotcontains $Atomo.accion) { return 'MOTOR' }
    $r = $Atomo.requisitos
    if ($r.ediciones.incluye -cnotcontains '*' -and $r.ediciones.incluye -cnotcontains $Entorno.familia) { return 'EDICION' }
    if (-not (Test-Build $r.build $Entorno)) { return 'BUILD' }
    if ($r.arquitecturas.incluye -cnotcontains '*' -and $r.arquitecturas.incluye -cnotcontains $Entorno.arquitectura) { return 'ARQUITECTURA' }
    if ($Atomo.alcance -ceq 'usuario') {
        if (-not $Entorno.usuario_destino) { return 'USUARIO_DESTINO' }
        # Un comando o una aplicación para la cuenta solo se pueden hacer desde esa cuenta (ADR 0021)
        if ('comando', 'appx' -ccontains $Atomo.tipo -and $Entorno.usuario_destino -cne $Entorno.proceso) { return 'USUARIO_DESTINO' }
    }
    if ($Atomo.reversion.reversibilidad -ceq 'irreversible' -and -not $Opciones.mostrar_irreversibles) { return 'IRREVERSIBLE' }
    # Una aplicación sin copia local no se podría revertir en este equipo (ADR 0021)
    if ($Deteccion -ceq 'sin_copia_local' -and -not $Opciones.mostrar_irreversibles) { return 'IRREVERSIBLE' }
    if ($Deteccion -ceq 'no_aplicable') { return 'NO_APLICABLE' }
    $null
}
# id -> primer motivo por el que se oculta, o $null si se muestra. Entiende: lo que ya se validó, para no repetirlo
function Get-Motivos($Esquemas, $Atomos, $Entorno, $Opciones, $Detecciones, $Entiende = @{}) {
    $m = @{}
    foreach ($a in $Atomos) { $m[$a.id] = Get-MotivoPropio $Esquemas $a $Entorno $Opciones $Detecciones[$a.id] $Entiende }
    do {
        $cambio = $false
        foreach ($a in $Atomos) {
            if ($m[$a.id]) { continue }
            foreach ($d in $a.relaciones.depende_de) {
                if ($m[$d] -or -not $m.ContainsKey($d)) { $m[$a.id] = 'DEPENDENCIA'; $cambio = $true; break }
            }
        }
    } while ($cambio)
    $m
}
function Test-CaracteristicaVisible($Caracteristica, $Motivos) {
    # Con un bucle y no con Where-Object: se llama cientos de veces al abrir, y en 5.1 la tubería es lo más lento
    $visibles = 0; foreach ($x in $Caracteristica.atomos) { if ($Motivos.ContainsKey($x) -and -not $Motivos[$x]) { $visibles++ } }
    switch -CaseSensitive ($Caracteristica.aplicacion) {
        'los_compatibles' { return $visibles -gt 0 }
        'todos_o_ninguno' { return $visibles -gt 0 -and $visibles -eq @($Caracteristica.atomos).Count }
        default { return $false }
    }
}

# ---------- plan ----------
# De las características elegidas a @{ orden; arrastrados } o @{ conflictos } (pares de ids)
function Get-Plan($Seleccion, $Temas, $Caracteristicas, $PorId, $Motivos) {
    # El peso es un texto que ordena igual que (arrastrado, orden del tema, tema, característica, posición, átomo)
    $s = [string][char]1; $orden = @{}; foreach ($t in $Temas) { $orden[$t.id] = ([long]$t.orden).ToString('d12') }
    $elegidas = New-Conjunto $Seleccion; $peso = @{}
    foreach ($c in $Caracteristicas) {
        if (-not $elegidas.Contains($c.id) -or -not (Test-CaracteristicaVisible $c $Motivos)) { continue }
        for ($i = 0; $i -lt $c.atomos.Count; $i++) {
            $x = $c.atomos[$i]
            if (-not $Motivos.ContainsKey($x) -or $Motivos[$x]) { continue }
            $k = [string]::Join($s, @('0', $orden[$c.tema], $c.tema, $c.id, $i.ToString('d6'), $x))
            if (-not $peso[$x] -or [OptimizerRebuild.Texto]::Comparar($k, $peso[$x]) -lt 0) { $peso[$x] = $k }
        }
    }
    # Las dependencias se agregan solas, también las indirectas, después de lo elegido
    $arrastrados = @()
    $pila = New-Object Collections.Generic.Stack[string]
    foreach ($x in @($peso.Keys)) { $pila.Push($x) }
    while ($pila.Count) {
        foreach ($d in $PorId[$pila.Pop()].relaciones.depende_de) {
            if (-not $peso[$d]) { $peso[$d] = '1' + $s + $d; $pila.Push($d); $arrastrados += $d }
        }
    }
    $pares = @{}
    foreach ($x in $peso.Keys) {
        foreach ($y in $PorId[$x].relaciones.conflictos) { if ($peso[$y]) { $p = [OptimizerRebuild.Texto]::Ordenar(@($x, $y)); $pares["$($p[0]) $($p[1])"] = $p } }
    }
    if ($pares.Count) { return @{ conflictos = @([OptimizerRebuild.Texto]::Ordenar(@($pares.Keys)) | ForEach-Object { , $pares[$_] }) } }

    # Siempre sale primero el de menor peso entre los que ya tienen sus dependencias
    $listos = New-Object 'Collections.Generic.SortedDictionary[string,string]' ([StringComparer]::Ordinal); $faltan = @{}; $esperan = @{}
    foreach ($x in $peso.Keys) {
        $faltan[$x] = 0; foreach ($d in $PorId[$x].relaciones.depende_de) { $faltan[$x]++; if (-not $esperan[$d]) { $esperan[$d] = @() }; $esperan[$d] += $x }
        if (-not $faltan[$x]) { $listos[$peso[$x]] = $x }
    }
    $salida = New-Object Collections.ArrayList
    while ($listos.Count) {
        foreach ($k in $listos.Keys) { break }
        $x = $listos[$k]; [void]$listos.Remove($k); [void]$salida.Add($x)
        foreach ($y in $esperan[$x]) { $faltan[$y]--; if (-not $faltan[$y]) { $listos[$peso[$y]] = $y } }
    }
    if ($salida.Count -ne $peso.Count) { throw 'R-REL-CICLO' }
    $salida = $salida.ToArray()
    @{ orden = $salida; arrastrados = @([OptimizerRebuild.Texto]::Ordenar([string[]]$arrastrados)) }
}

# Lo único que se pide al terminar: lo más fuerte entre lo que se escribió. Entradas: pares (resultado, requiere)
function Get-Requiere($Entradas) {
    $fuerza = 'nada', 'reiniciar_explorer', 'cerrar_sesion', 'reiniciar'; $max = 0
    foreach ($e in $Entradas) {
        if ('aplicado', 'fallido' -cnotcontains $e[0]) { continue }
        $n = [array]::IndexOf($fuerza, [string]$e[1]); if ($n -lt 0) { $n = 3 } # desconocido: como reiniciar
        if ($n -gt $max) { $max = $n }
    }
    $fuerza[$max]
}
