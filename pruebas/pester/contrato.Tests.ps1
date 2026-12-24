# El motor contra el contrato: vectores, esquemas y catálogo. Pester 3.4 ("Should Be", sin guion).
. ([IO.Path]::Combine($PSScriptRoot, 'comun.ps1'))

# Lo que no le toca a este motor, con el motivo. Si cambia la cantidad de casos, la prueba avisa.
$noCorresponden = @{
    'provisional-deteccion-eliminar-clave.json' = 2     # eliminar_clave es provisional (ADR 0008): el motor no la implementa
    'provisional-ida-y-vuelta-eliminar-clave.json' = 4  # lo mismo
}

Describe 'Vectores del contrato y de los átomos reales' {
    # Los casos se cuentan leyendo los archivos: correr.ps1 puede repartir estas pruebas entre varios procesos, y cada
    # una comprueba que su archivo corre entero
    $total = @{ corridos = 0; aparte = 0 }
    # Los que tardan minutos por caso: un It por caso, así correr.ps1 los reparte
    $porCaso = @('catalogo/sesion.json')
    foreach ($f in Get-ChildItem "$Repo\pruebas\vectores\*\*.json") {
        $doc = Read-Json $f.FullName; $casos = @($doc.casos).Count
        if ($noCorresponden[$f.Name]) {
            $total.aparte += $casos
            It "$($f.Directory.Name)/$($f.Name): no corresponde, $($noCorresponden[$f.Name]) casos" {
                $doc = Read-Json $f.FullName
                $doc.casos.Count | Should Be $noCorresponden[$f.Name]
                foreach ($a in $doc.atomos.Values) { $a.accion | Should BeExactly 'eliminar_clave' }
            }
            continue
        }
        $total.corridos += $casos
        if ($porCaso -ccontains "$($f.Directory.Name)/$($f.Name)") {
            foreach ($c in $doc.casos) {
                $caso = $c.caso
                It "$($f.Directory.Name)/$($f.Name): $caso" {
                    $r = Invoke-Vectores $f.FullName $caso
                    $r.mal -join "`n" | Should BeExactly ''
                    $r.total | Should Be 1
                }
            }
            continue
        }
        It "$($f.Directory.Name)/$($f.Name)" {
            $r = Invoke-Vectores $f.FullName
            $r.mal -join "`n" | Should BeExactly ''
            $r.total | Should Be $casos
        }
    }
    It 'corren todos los del contrato y los del catálogo, menos 6 que no corresponden' {
        $total.corridos -ge 2236 | Should Be $true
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
        $n -ge 244 | Should Be $true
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
    It 'se abre con todo lo que trae' { $cat.Atomos.Count -ge 166 -and $cat.Caracteristicas.Count -ge 138 -and $cat.Temas.Count -ge 19 | Should Be $true }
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

# H7 de pruebas/laboratorio/ENSAYOS.md: lo que cambia entre PowerShell 5.1 y 7
Describe 'Igual en 5.1 y en 7 (H7)' {
    $casos = @{ '' = 'cortado'; ' ' = 'cortado'; '{' = 'cortado'; '[' = 'cortado'; '{"formato": "resp' = 'cortado'; ([string][char]0 * 8) = 'cortado'; '[]' = 'ilegible'; '{}' = 'ilegible'; 'null' = 'ilegible'; '0' = 'ilegible'; '""' = 'ilegible' }
    It 'punto 1: un archivo vacío o cortado no se confunde con un JSON completo que no es un respaldo' {
        foreach ($t in $casos.Keys) { "[$t] $((Read-Documento $Esquemas $Estricto.GetBytes($t)).como)" | Should BeExactly "[$t] $($casos[$t])" }
    }
    It 'punto 1: al abrir, la carpeta de uno cortado se borra y la de uno ilegible no se toca' {
        $dir = "$RaizPrueba\00000000-0000-4000-8000-0000000000aa"
        foreach ($t in $casos.Keys) {
            foreach ($f in 'respaldo.json', 'respaldo.json.tmp') {
                $s = New-SistemaPrueba (New-RegistroSimulado @{ "HKU\$Sid" = @{} }); [void](Initialize-Raiz $s)
                $s.Disco.SembrarCarpeta($dir, $null); $s.Disco.SembrarArchivo("$dir\$f", $Estricto.GetBytes($t)); $x = Open-Sesion $s
                # Un respaldo.json cortado también se respeta: solo se borra si lo cortado es el temporal
                $borra = $f -clike '*.tmp' -and $casos[$t] -ceq 'cortado'
                "[$t] $f $($null -eq $s.Disco.Ver("$dir\$f")) $($x.Avisos.Count)" | Should BeExactly "[$t] $f $borra $([int](-not $borra))"
            }
        }
    }
    It 'punto 2: los permisos de una carpeta de verdad se leen en las dos versiones' {
        $i = (New-Object OptimizerRebuild.DiscoWindows).Carpeta([OptimizerRebuild.Equipo]::ProgramData())
        "$($i.EsCarpeta) $($i.Propietario) $($i.Escriben -ccontains 'S-1-5-18')" | Should BeExactly 'True S-1-5-18 True'
        Test-Raiz $i | Should BeExactly 'rechazar' # ahí escribe cualquiera: no sirve como raíz de respaldos
    }
    It 'punto 3: el texto y el tamaño de un respaldo no dependen de la versión' {
        $doc = Read-Json "$Repo\pruebas\esquema\validos\respaldo\ejemplo.json"; $b = $Estricto.GetBytes([OptimizerRebuild.Json]::Archivo($doc))
        "$($b.Length) $([OptimizerRebuild.Texto]::Sha256($b))" | Should BeExactly '5868 f67ea9262f5b05ea89f4f3fbcbaa3c83b0c4d828b2467f68795ff1cb6da4fe9e'
        $b.Length | Should Be ([IO.File]::ReadAllBytes("$Repo\pruebas\esquema\validos\respaldo\ejemplo.json")).Length
    }
    It 'el motor no usa lo que cambia entre versiones' {
        $mal = @()
        foreach ($f in Get-ChildItem "$Repo\src\powershell" -Recurse -File | Where-Object { $_.Extension -in '.ps1', '.psm1' }) {
            $arbol = [Management.Automation.Language.Parser]::ParseFile($f.FullName, [ref]$null, [ref]$null)
            foreach ($x in $arbol.FindAll({ param($n) ($n -is [Management.Automation.Language.CommandAst] -and $n.GetCommandName() -match '^(ConvertFrom-Json|ConvertTo-Json|Get-Acl|Set-Acl)$') -or ($n -is [Management.Automation.Language.InvokeMemberExpressionAst] -and "$($n.Member)" -match '^[GS]etAccessControl$') }, $true)) {
                $m = $x.Parent; while ($m -and $m -isnot [Management.Automation.Language.FunctionDefinitionAst]) { $m = $m.Parent }
                # La excepción: buscar el texto de un aviso cuando el módulo no puede cargar. No lee ni escribe respaldos
                if (-not $m -or $m.Name -cne 'Stop-SinMotor') { $mal += "$($f.Name):$($x.Extent.StartLineNumber)" }
            }
        }
        $mal -join ', ' | Should BeExactly ''
    }
}
