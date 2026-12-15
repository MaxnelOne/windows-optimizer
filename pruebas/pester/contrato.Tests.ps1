# El motor contra el contrato: vectores, esquemas y catálogo. Pester 3.4 ("Should Be", sin guion).
. ([IO.Path]::Combine($PSScriptRoot, 'comun.ps1'))

# Lo que no le toca a este motor, con el motivo. Si cambia la cantidad de casos, la prueba avisa.
$noCorresponden = @{
    'provisional-deteccion-eliminar-clave.json' = 2     # eliminar_clave es provisional (ADR 0008): el motor no la implementa
    'provisional-ida-y-vuelta-eliminar-clave.json' = 4  # lo mismo
}

Describe 'Vectores del contrato y de los átomos reales' {
    $total = @{ corridos = 0; aparte = 0 }
    foreach ($f in Get-ChildItem "$Repo\pruebas\vectores\*\*.json") {
        if ($noCorresponden[$f.Name]) {
            It "$($f.Directory.Name)/$($f.Name): no corresponde, $($noCorresponden[$f.Name]) casos" {
                $doc = Read-Json $f.FullName; $total.aparte += $doc.casos.Count
                $doc.casos.Count | Should Be $noCorresponden[$f.Name]
                foreach ($a in $doc.atomos.Values) { $a.accion | Should BeExactly 'eliminar_clave' }
            }
            continue
        }
        It "$($f.Directory.Name)/$($f.Name)" {
            $r = Invoke-Vectores $f.FullName; $total.corridos += $r.total
            $r.mal -join "`n" | Should BeExactly ''
            $r.total | Should BeGreaterThan 0
        }
    }
    It 'corren todos: 608, y 6 que no corresponden' {
        $total.corridos | Should Be 608
        $total.aparte | Should Be 6
    }
}

# Parche JSON (RFC 6902) con lo que usan los casos: add, remove y replace
function Set-Parche($Doc, $Parche) {
    foreach ($p in $Parche) {
        $partes = @($p.path.Substring(1).Split('/') | ForEach-Object { $_.Replace('~1', '/').Replace('~0', '~') })
        $madre = $null; $x = $Doc
        for ($i = 0; $i -lt $partes.Count - 1; $i++) { $madre = @($x, $partes[$i]); if ($x -is [array]) { $x = $x[[int]$partes[$i]] } else { $x = $x[$partes[$i]] } }
        $k = $partes[-1]
        if ($x -is [Collections.IDictionary]) { if ($p.op -ceq 'remove') { [void]$x.Remove($k) } else { $x[$k] = $p.value }; continue }
        if ($p.op -ceq 'replace') { $x[[int]$k] = $p.value; continue }
        $l = New-Object Collections.ArrayList (, $x)
        if ($p.op -ceq 'remove') { $l.RemoveAt([int]$k) } elseif ($k -ceq '-') { [void]$l.Add($p.value) } else { $l.Insert([int]$k, $p.value) }
        if ($madre[0] -is [array]) { $madre[0][[int]$madre[1]] = $l.ToArray() } else { $madre[0][$madre[1]] = $l.ToArray() }
    }
}

Describe 'Validador de esquemas' {
    It 'acepta todos los ejemplos válidos y el catálogo' {
        $n = 0
        foreach ($d in Get-ChildItem "$Repo\pruebas\esquema\validos" -Directory) {
            foreach ($f in Get-ChildItem $d.FullName -Filter *.json) {
                $n++; $e = $Esquemas.Validar("$($d.Name).schema.json", (Read-Json $f.FullName)); "$($f.Name) $($e | ForEach-Object { $_.Regla })" | Should BeExactly "$($f.Name) "
            }
        }
        $n | Should BeGreaterThan 30
    }
    It 'encuentra las mismas reglas que el validador de referencia en cada ejemplo inválido' {
        $delEsquema = @{}; foreach ($f in Get-ChildItem "$Repo\catalogo\esquema\*.schema.json") { foreach ($m in [regex]::Matches([IO.File]::ReadAllText($f.FullName), '"x-regla":\s*"([^"]+)"')) { $delEsquema[$m.Groups[1].Value] = 1 } }
        $n = 0; $mal = @()
        foreach ($f in Get-ChildItem "$Repo\pruebas\esquema\invalidos\*.json") {
            $lote = Read-Json $f.FullName
            foreach ($c in $lote.casos) {
                $n++; $doc = Read-Json "$Repo\pruebas\esquema\$($c.base)"; Set-Parche $doc $c.parche
                $dio = @($Esquemas.Validar("$($lote.clase).schema.json", $doc) | ForEach-Object { $_.Regla } | Sort-Object -Unique) -join ' '
                $espera = @($c.espera | Where-Object { $delEsquema[$_] } | Sort-Object -Unique) -join ' '
                if ($dio -cne $espera) { $mal += "$($f.Name) $($c.caso): dio [$dio], espera [$espera]" }
            }
        }
        $mal -join "`n" | Should BeExactly ''
        $n | Should Be 243
    }
    It 'los respaldos inválidos se dan por ilegibles' {
        $lote = Read-Json "$Repo\pruebas\esquema\invalidos\respaldo.json"; $aceptados = @()
        foreach ($c in $lote.casos) {
            # Los niveles de un árbol son de eliminar_clave, que es provisional: el motor ni lo lee ni lo repone
            if (($c.espera -join ' ') -ceq 'R-COM-ARBOL-NIVELES') { continue }
            $doc = Read-Json "$Repo\pruebas\esquema\$($c.base)"; Set-Parche $doc $c.parche
            if ((Read-Documento $Esquemas $Estricto.GetBytes([OptimizerRebuild.Json]::Archivo($doc))).como -cne 'ilegible') { $aceptados += $c.caso }
        }
        $aceptados -join ', ' | Should BeExactly ''
    }
}

Describe 'Catálogo' {
    $cat = Open-Catalogo "$Repo\catalogo"
    It 'se abre y tiene 26 átomos, 23 características y 5 temas' { "$($cat.Atomos.Count) $($cat.Caracteristicas.Count) $($cat.Temas.Count)" | Should BeExactly '26 23 5' }
    It 'se rechaza si cambia un solo byte de cualquier archivo que usa el motor' {
        $man = $cat.Manifiesto; $b = @{}; foreach ($f in $man.archivos) { $b[$f.ruta] = [IO.File]::ReadAllBytes("$Repo\catalogo\$($f.ruta)") }
        Test-Catalogo $man $b | Should BeExactly 'usar'
        foreach ($f in $man.archivos) {
            if ('agrupacion', 'ediciones', 'lote', 'textos' -cnotcontains $f.clase) { continue }
            $b[$f.ruta][5] = $b[$f.ruta][5] -bxor 1; Test-Catalogo $man $b | Should BeExactly 'rechazar'; $b[$f.ruta][5] = $b[$f.ruta][5] -bxor 1
        }
    }
    It 'lo provisional se informa como no soportado y no se aplica' {
        $a = [OptimizerRebuild.Json]::Copiar($cat.Atomos[0]); $a.accion = 'eliminar_clave'
        $s = New-SistemaPrueba (New-RegistroSimulado @{ "HKU\$Sid" = @{} })
        $e = @(New-Entradas $s @($a))[0]
        "$($e.resultado) $($e.error.codigo)" | Should BeExactly 'omitido NO_SOPORTADO_EN_MOTOR'
    }
}

Describe 'Archivos del motor' {
    $mios = @(Get-ChildItem "$Repo\src\powershell", "$Repo\pruebas\pester" -Recurse -File | Where-Object { $_.Extension -in '.ps1', '.psm1' })
    It 'todo .ps1 con acentos lleva BOM, porque PowerShell 5.1 sin BOM lo lee mal' {
        $mal = @(foreach ($f in $mios) {
                $b = [IO.File]::ReadAllBytes($f.FullName); $bom = $b.Length -gt 2 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF
                if (-not $bom -and @($b | Where-Object { $_ -gt 127 }).Count) { $f.Name }
            })
        $mal -join ', ' | Should BeExactly ''
    }
    It 'todo el código del programa declara su licencia' {
        $sin = @(Get-ChildItem "$Repo\src\powershell" -Recurse -File | Where-Object { $_.Extension -in '.ps1', '.psm1', '.cs' -and [IO.File]::ReadAllText($_.FullName) -notmatch 'SPDX-License-Identifier: GPL-3\.0-or-later' } | ForEach-Object { $_.Name })
        $sin -join ', ' | Should BeExactly ''
    }
}
