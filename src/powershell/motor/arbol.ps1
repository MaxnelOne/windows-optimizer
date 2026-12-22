# SPDX-License-Identifier: GPL-3.0-or-later
# El árbol que muestra la interfaz, derivado de temas y características (ADR 0017). La selección es siempre una lista de
# opciones: un grupo o un conjunto nunca entra en ella, solo marca o desmarca sus partes.
#
# Arbol   Temas      @{ id; ocultas; nodos }, en orden. Ocultas: solo las que se ocultan por ser irreversibles
#         Visibles   ids de las opciones que se muestran, en el orden de la pantalla
#         Ven        lo mismo, como conjunto
#         Excluye    id -> ids de las opciones visibles que no se pueden usar junto con ella
#         Nodos      "clase:id" -> nodo
# Nodo    clase (opcion, grupo o conjunto), id, partes (visibles), aplicadas, ocultas

# Sin New-Object ni tuberías: al abrir se llaman cientos de veces, y en 5.1 son lo más lento
function New-Conjunto($Ids = @()) { $c = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal); foreach ($x in $Ids) { if ($x) { [void]$c.Add($x) } }; , $c }
function Sort-Por($Ids, $Claves) { $k = [string[]]@(foreach ($x in $Ids) { $Claves[$x] + [char]1 + $x }); if ($k.Count) { foreach ($x in [OptimizerRebuild.Texto]::Ordenar($k)) { $x.Substring($x.LastIndexOf([char]1) + 1) } } }

function New-Arbol($Temas, $Caracteristicas, $PorId, $Motivos, $Detecciones) {
    $a = @{ Temas = @(); Visibles = (New-Object Collections.Generic.List[string]); Ven = (New-Conjunto); Excluye = @{}; Nodos = @{} }
    $orden = @{}; $porTema = @{}; foreach ($t in $Temas) { $orden[$t.id] = ([long]$t.orden).ToString('d12') + [char]1 + $t.id }
    $por = @{}; $usan = @{}
    foreach ($c in $Caracteristicas) {
        $por[$c.id] = $c
        foreach ($x in $c.atomos) { if (-not $usan[$x]) { $usan[$x] = New-Object Collections.ArrayList }; [void]$usan[$x].Add($c.id) }
    }
    # Un conjunto no tiene átomos propios: son todos de características más chicas que contiene enteras
    $partes = @{}
    foreach ($c in $Caracteristicas) {
        $mios = $null; $hay = @{}; $cubre = @{}
        foreach ($x in $c.atomos) {
            if ($usan[$x].Count -lt 2) { continue }
            foreach ($j in $usan[$x]) {
                if ($j -ceq $c.id -or $hay.ContainsKey($j) -or $por[$j].atomos.Count -ge $c.atomos.Count) { continue }
                if (-not $mios) { $mios = New-Conjunto $c.atomos }
                $hay[$j] = $mios.IsSupersetOf([string[]]$por[$j].atomos); if ($hay[$j]) { foreach ($y in $por[$j].atomos) { $cubre[$y] = 1 } }
            }
        }
        if ($cubre.Count -eq $c.atomos.Count) { $partes[$c.id] = @(foreach ($j in $hay.Keys) { if ($hay[$j]) { $j } }) }
    }
    # Por tema y por orden; las que no lo traen, al final (ADR 0018). El plan no mira este campo
    $clave = @{}; foreach ($c in $Caracteristicas) { $n = '1'; if ($null -ne $c.orden) { $n = '0' + ([long]$c.orden).ToString('d12') }; $clave[$c.id] = $orden[$c.tema] + [char]1 + $n }
    $opciones = @(Sort-Por @(foreach ($c in $Caracteristicas) { if (-not $partes.ContainsKey($c.id)) { $c.id } }) $clave)
    $oculta = @{}; $aplicada = @{}; $duenio = @{}
    foreach ($i in $opciones) {
        $c = $por[$i]; if (-not $porTema[$c.tema]) { $porTema[$c.tema] = New-Object Collections.ArrayList }; [void]$porTema[$c.tema].Add($i)
        foreach ($x in $c.atomos) { if (-not $duenio[$x]) { $duenio[$x] = @() }; $duenio[$x] += $i }
        if (Test-CaracteristicaVisible $c $Motivos) {
            $a.Visibles.Add($i); [void]$a.Ven.Add($i); $aplicada[$i] = $true
            foreach ($x in $c.atomos) { if (-not $Motivos[$x] -and $Detecciones[$x] -cne 'aplicado') { $aplicada[$i] = $false } }
            continue
        }
        $oculta[$i] = $true; foreach ($x in $c.atomos) { if (-not $Motivos.ContainsKey($x) -or ($Motivos[$x] -and $Motivos[$x] -cne 'IRREVERSIBLE')) { $oculta[$i] = $false } }
    }
    foreach ($i in $opciones) {
        $fuera = New-Conjunto
        foreach ($x in $por[$i].atomos) { foreach ($y in $PorId[$x].relaciones.conflictos) { foreach ($j in $duenio[$y]) { if ($j -cne $i -and $a.Ven.Contains($j)) { [void]$fuera.Add($j) } } } }
        $a.Excluye[$i] = @($fuera)
    }
    $nodo = {
        param($clase, $id, $todas)
        $n = @{ clase = $clase; id = $id; partes = $null; aplicadas = 0; ocultas = 0 }; $ven = New-Object Collections.Generic.List[string]
        foreach ($j in $todas) { if ($a.Ven.Contains($j)) { $ven.Add($j) }; if ($aplicada[$j]) { $n.aplicadas++ }; if ($oculta[$j]) { $n.ocultas++ } }
        $n.partes = [string[]]$ven.ToArray()
        $n
    }
    $ids = @(Sort-Por @(foreach ($t in $Temas) { $t.id }) $orden); $padre = @{}; foreach ($t in $Temas) { $padre[$t.id] = $t.padre }
    foreach ($t in $ids) {
        if ($padre[$t]) { continue }
        $grupos = @(foreach ($g in $ids) { if ($padre[$g] -ceq $t) { & $nodo 'grupo' $g @(foreach ($i in $porTema[$g]) { if ($i) { $i } }) } })
        $propias = @(foreach ($i in $porTema[$t]) { if ($i) { $i } }); $n = @{ id = $t; ocultas = 0; nodos = @() }
        foreach ($i in $propias) { if ($a.Ven.Contains($i)) { $n.nodos += & $nodo 'opcion' $i @($i) }; if ($oculta[$i]) { $n.ocultas++ } }
        foreach ($i in Sort-Por @(foreach ($j in $partes.Keys) { if ($por[$j].tema -ceq $t) { $j } }) $clave) { $x = & $nodo 'conjunto' $i @(Sort-Por $partes[$i] $clave); if ($x.partes.Count) { $n.nodos += $x } }
        foreach ($g in $grupos) { $n.ocultas += $g.ocultas; if ($g.partes.Count) { $n.nodos += $g } }
        foreach ($x in $n.nodos) { $a.Nodos["$($x.clase):$($x.id)"] = $x }
        if ($n.nodos.Count -or $n.ocultas) { $a.Temas += $n }
    }
    $a.Visibles = [string[]]$a.Visibles.ToArray(); $a
}
# De estas partes, las que no están marcadas y todavía se pueden marcar sin sacar otra. Marcadas: New-Conjunto
function Get-SinElegir($Arbol, $Partes, $Marcadas) {
    foreach ($i in $Partes) {
        if ($Marcadas.Contains($i)) { continue }
        $si = $true; foreach ($j in $Arbol.Excluye[$i]) { if ($Marcadas.Contains($j)) { $si = $false; break } }
        if ($si) { $i }
    }
}
# nada, en_parte o completo
function Get-EstadoNodo($Arbol, $Nodo, $Marcadas) {
    $hay = $false; foreach ($i in $Nodo.partes) { if ($Marcadas.Contains($i)) { $hay = $true; break } }
    if (-not $hay) { 'nada' } elseif (@(Get-SinElegir $Arbol $Nodo.partes $Marcadas).Count) { 'en_parte' } else { 'completo' }
}
# Marca o desmarca un nodo: @{ Marcadas; Desmarcadas; Elegir }. Desmarcadas: las que se excluyen con la nueva.
# Elegir: las que se excluyen entre sí y hay que elegir a mano. Sueltas: las que un grupo no marca nunca, se marcan
# una por una (P-46); desmarcar el grupo sí las desmarca
function Switch-Nodo($Arbol, [string]$Clase, [string]$Id, $Marcadas, $Sueltas = @()) {
    $m = New-Conjunto @($Marcadas | Where-Object { $Arbol.Ven.Contains($_) }); $r = @{ Desmarcadas = @(); Elegir = @() }
    if ($Clase -ceq 'opcion') {
        if ($Arbol.Ven.Contains($Id) -and -not $m.Remove($Id)) {
            $r.Desmarcadas = [OptimizerRebuild.Texto]::Ordenar([string[]]@($Arbol.Excluye[$Id] | Where-Object { $m.Remove($_) })); [void]$m.Add($Id)
        }
    }
    elseif ($Arbol.Nodos["$($Clase):$Id"]) {
        $partes = $Arbol.Nodos["$($Clase):$Id"].partes; $mias = New-Conjunto $partes
        $nuevas = @(Get-SinElegir $Arbol $partes $m | Where-Object { -not $mias.Overlaps([string[]]$Arbol.Excluye[$_]) -and $Sueltas -cnotcontains $_ })
        if (-not $nuevas.Count -and $m.Overlaps($mias)) { $m.ExceptWith($mias) }
        else { foreach ($i in $nuevas) { [void]$m.Add($i) }; $r.Elegir = @(Get-SinElegir $Arbol $partes $m | Where-Object { $Sueltas -cnotcontains $_ }) }
    }
    $r.Marcadas = [OptimizerRebuild.Texto]::Ordenar([string[]]@($m)); $r
}
