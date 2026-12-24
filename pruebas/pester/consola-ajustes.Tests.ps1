# La pantalla de Activar y Desactivar de la 0.5 (ADR 0024, P-54 a P-57): en un catálogo chico con ajustes armados
# (simulado-ajustes.ps1) y con los del catálogo, que carga el motor.
. ([IO.Path]::Combine($PSScriptRoot, 'comun.ps1'))
. ([IO.Path]::Combine($PSScriptRoot, 'comun-consola.ps1'))
# Un tema con la opción suelta (desplegable de tres valores), el conjunto y un grupo de cuatro: las tres primeras son
# interruptores y la cuarta, irreversible, queda como acción
$c = New-CatalogoGrupos 1 4; [void](Add-AjustesSimulados $c 1)
function New-SistemaVacio { $r = New-Object OptimizerRebuild.RegistroSimulado; $r.Sembrar("HKU\$Sid\Software"); $r.Sembrar('HKLM\SOFTWARE'); New-SistemaPrueba $r }
function Get-Plano($R) { $R.texto -replace '[\u27E6\u27E7]', '' }
# El renglón de una opción en el último cuadro dibujado
function Get-RenglonDe($R, [string]$Titulo) { $q = @($R.app.Pantalla.Cuadros)[-1]; (@($q | Where-Object { ($_ -replace '[\u27E6\u27E7]', '') -match "^\S*\s+$([regex]::Escape($Titulo))\b" })[0]) -replace '[\u27E6\u27E7]', '' }

Describe 'Ajustes en la consola, con datos simulados' {
    It 'cada ajuste dice su valor, el desplegable lleva su marca y las acciones van aparte' {
        $r = Invoke-Consola @('Esc') (New-SistemaVacio) $c; $t = Get-Plano $r
        $t | Should Match 'Ajuste\s+Ahora\s+Al aplicar'
        Get-RenglonDe $r 'Conjunto' | Should Match 'Conjunto\s+Activada \*$' # el riesgo es del otro valor: sin elegirlo, no se ve
        Get-RenglonDe $r 'Opción suelta' | Should Match 'Opción suelta ▾\s+Sin el valor \*$'
        $t | Should Match 'Acciones: no son ajustes'
        Get-RenglonDe $r 'Opción g1.04' | Should Match 'Opción g1.04\s+!! NO SE DESHACE' # la irreversible del grupo, sin desplegarlo (P-46)
        Get-Suelto $r.texto | Should BeExactly ''
    }
    It 'Espacio en un interruptor elige el otro valor, y otra vez lo saca' {
        $r = Invoke-Consola @('Espacio', 'Esc') (New-SistemaVacio) $c
        $r.app.Eleccion -join ',' | Should BeExactly 'junto'
        Get-RenglonDe $r 'Conjunto' | Should Match 'Activada \*\s+→  Desactivada$'
        $r = Invoke-Consola @('Espacio', 'Espacio', 'Esc') (New-SistemaVacio) $c
        @($r.app.Eleccion).Count | Should Be 0
    }
    It 'Enter abre los valores debajo del ajuste; Espacio elige uno, elegir el que ya tiene no cambia nada y Enter o Esc cierran' {
        # Abiertos: debajo de su fila, con el resto a la vista; el cursor empieza en el que tiene ahora
        $r = Invoke-Consola @('Abajo', 'Enter', 'Esc', 'Esc') (New-SistemaVacio) $c; $q = @($r.app.Pantalla.Cuadros)[0..2] | ForEach-Object { ($_ -join "`n") -replace '[\u27E6\u27E7]', '' }
        $q[2] | Should Match '(?m)^>\s+\( \) Sin el valor\s+actual · como viene Windows$'
        $q[2] | Should Match '(?m)^\s+\( \) Valor 1$'
        $q[2] | Should Match 'Conjunto' # lo demás sigue a la vista
        $r = Invoke-Consola @('Abajo', 'Enter', 'Abajo', 'Abajo', 'Espacio', 'Enter', 'Esc') (New-SistemaVacio) $c; $t = Get-Plano $r
        $t | Should Match '\(•\) Valor 1'
        $r.app.Eleccion -join ',' | Should BeExactly 'suelta=otro'
        Get-RenglonDe $r 'Opción suelta' | Should Match '→  Valor 1$'
        $r = Invoke-Consola @('Abajo', 'Enter', 'Espacio', 'Enter', 'Esc') (New-SistemaVacio) $c
        @($r.app.Eleccion).Count | Should Be 0
        Get-Plano $r | Should Match 'Ese valor es el que ya tiene'
        $r = Invoke-Consola @('Abajo', 'Enter', 'Abajo', 'Esc', 'Esc') (New-SistemaVacio) $c
        @($r.app.Eleccion).Count | Should Be 0
    }
    It 'un valor elegido se aplica con su plan y su respaldo, y se revierte' {
        $s = New-SistemaVacio
        $r = Invoke-Consola (@('Abajo', 'Enter', 'Abajo', 'Abajo', 'Espacio', 'Enter') + $aplicar + @('Enter', 'Esc')) $s $c
        Get-Plano $r | Should Match '1 cambio aplicado'
        Get-RenglonDe $r 'Opción suelta' | Should Match 'Opción suelta ▾\s+Valor 1$'
        $r = Invoke-Consola ($revertir + @('Enter', 'Esc')) $s $c
        Get-RenglonDe $r 'Opción suelta' | Should Match 'Sin el valor \*$'
    }
    It 'con los ajustes del catálogo, cada uno se ve con su título de función y un estado conocido, sin textos sueltos' {
        $cr = $catalogo; $cr.Ajustes.Count | Should BeGreaterThan 100
        $r = Invoke-Consola @('Esc') (New-SistemaPrueba (New-RegistroCatalogo)) $cr
        @($r.app.Ajustes.Values | Where-Object { 'actual', 'a_medias', 'sin_configurar', 'otro_valor', 'no_se_pudo_leer' -cnotcontains $_.estado }).Count | Should Be 0
        @($r.app.Ajustes.Keys | Where-Object { -not $cr.Textos.ContainsKey("ajuste.$_.titulo") }) -join ', ' | Should BeExactly ''
        Get-Suelto $r.texto | Should BeExactly ''
    }
    It 'en cada ajuste del catálogo, el panel y el detalle dicen a qué valor corresponden la descripción y los avisos; en una acción, no' {
        $app = Get-AppDe $catalogo $true; $t = $catalogo.Textos; $mal = @()
        foreach ($id in @($app.Ajustes.Keys | Sort-Object)) {
            $aj = $app.Ajustes[$id]; $valor = Get-EtiquetaValor $app $id (Get-Valor $app $id $aj.opcion); $desc = Get-Texto $t "caracteristica.$id.descripcion"
            $con = Get-Texto $t 'ui.detalle.con_valor' @{ valor = $valor; texto = $desc }
            $f = New-FilaOpcion $app $id; $otro = @($f.valores | Where-Object { $_.valor -cne $aj.opcion })[0]
            foreach ($x in @(@('ajuste', $f), @("valor $($otro.valor)", $otro))) {
                $l = @(Get-DetalleFila $app $x[1]); $i = [array]::IndexOf(@($l | ForEach-Object { $_.t }), $con)
                if ($i -lt 0) { $mal += "$id ($($x[0])): sin «Con $valor»"; continue }
                if (@($l | Where-Object { $_.t -ceq $desc }).Count) { $mal += "$id ($($x[0])): la descripción sola" }
                # Lo que sigue va debajo del valor, y los avisos (riesgo, atención) lo dicen también; lo de antes es el título y la lista de valores
                $prefijo = (Get-Texto $t 'ui.detalle.con_valor' @{ valor = $valor; texto = '' })
                $sueltas = @($l | Select-Object -Skip ($i + 1) | Where-Object { -not $_.fin -and [int]$_.s -lt 2 -and -not $_.t.StartsWith($prefijo) })
                $avisos = @($l | Select-Object -Skip ($i + 1) | Where-Object { 'Red', 'Yellow' -ccontains $_.c -and [int]$_.s -lt 2 -and -not $_.t.StartsWith($prefijo) }); if ($avisos.Count) { $mal += "$id ($($x[0])): aviso sin su valor: $($avisos[0].t)" }; if ($sueltas.Count) { $mal += "$id ($($x[0])): fuera del valor: $($sueltas[0].t)" }
                $antes = @($l | Select-Object -First $i | Where-Object { $_.c -ceq 'Red' -or $_.c -ceq 'Yellow' }); if ($antes.Count) { $mal += "$id ($($x[0])): aviso antes del valor: $($antes[0].t)" }
            }
            $d = @(Get-DetalleCompleto $app $f | ForEach-Object { $_.t })
            foreach ($k in 'ui.detalle.cambia', 'ui.detalle.revertir') { if ($d -cnotcontains (Get-Texto $t 'ui.detalle.con_valor' @{ valor = $valor; texto = (Get-Texto $t $k) })) { $mal += "$id (detalle): $k sin su valor" } }
        }
        $mal -join "`n" | Should BeExactly ''
        @($app.Ajustes.Keys).Count | Should BeGreaterThan 200
        # Una acción no tiene valores: su descripción va sola
        $a = @($catalogo.Caracteristicas | Where-Object { -not $app.Ajustes[$_.id] -and $app.Visibles -contains $_ })[0]
        $l = @(Get-DetalleFila $app (New-FilaOpcion $app $a.id) | ForEach-Object { $_.t }); $l -ccontains (Get-Texto $t "caracteristica.$($a.id).descripcion") | Should Be $true
    }
    It 'Espacio sobre un desplegable cerrado lo abre, como Enter, y no elige nada; adentro, Espacio elige' {
        $r = Invoke-Consola @('Abajo', 'Espacio', 'Esc', 'Esc') (New-SistemaVacio) $c
        @($r.app.Eleccion).Count | Should Be 0
        ((@($r.app.Pantalla.Cuadros)[2] -join "`n") -replace '[\u27E6\u27E7]', '') | Should Match '(?m)^>\s+\( \) Sin el valor'
        $r = Invoke-Consola @('Abajo', 'Espacio', 'Abajo', 'Espacio', 'Enter', 'Esc') (New-SistemaVacio) $c
        $r.app.Eleccion -join ',' | Should BeExactly 'suelta' # el segundo valor es el de la opción
    }
    It 'en la lista, el riesgo de un ajuste se ve solo si el valor elegido, o el que tiene cuando no se eligió nada, es el que lo tiene' {
        $app = Get-AppDe $catalogo $true; $v = New-VistaPrincipal $app
        $f = @($v.Filas | ForEach-Object { $_; $_.partes } | Where-Object { $_.ajuste -and $_.alerta -and -not $_.peligro -and $_.gravedad -lt 5 })[0]
        $aj = $app.Ajustes[$f.opcion]; $otro = @($aj.valores | Where-Object { $_.id -cne $aj.opcion })[0].id
        Get-AlertaFila $app $f @("$($f.opcion)=$($aj.opcion)") | Should BeExactly $f.alerta
        Get-AlertaFila $app $f @($f.opcion) | Should BeExactly $f.alerta
        Get-AlertaFila $app $f @("$($f.opcion)=$otro") | Should BeExactly ''
        $esperado = ''; if ($aj.estado -ceq 'actual' -and $aj.valor -ceq $aj.opcion) { $esperado = $f.alerta }
        Get-AlertaFila $app $f @() | Should BeExactly $esperado
        # Lo que no se deshace sigue siempre a la vista (P-46)
        $g = $f.Clone(); $g.peligro = 'irreversible'; Get-AlertaFila $app $g @("$($f.opcion)=$otro") | Should BeExactly $f.alerta
    }
    It 'elegir una acción suelta el valor de un ajuste que choca con ella, y al revés, y lo avisa (M-01, ADR 0017)' {
        # En el catálogo ya no hay ningún caso: se arma uno, el valor «otro» de la opción suelta choca con la acción g1.04
        $a = $c.PorId['reg-1c66317e38ffa55b']; $antes = $a.relaciones; $a.relaciones = @{ conflictos = @('reg-0000000000000004') }
        try {
            $app = New-App $c (New-SistemaVacio) (Open-Sesion (New-SistemaVacio)) @{}
            $fa = New-FilaOpcion $app 'g1.04'; $fv = @((New-FilaOpcion $app 'suelta').valores | Where-Object { $_.valor -ceq 'otro' })[0]
            $r = Switch-Fila $app @() $fa; $r = Set-ValorDe $app $r.Eleccion $fv
            $r.Eleccion -join ',' | Should BeExactly 'suelta=otro'
            @($r.Avisos | ForEach-Object { Get-Texto $c.Textos $_.clave $_.datos }) -join '' | Should Match 'Opción g1\.04.*Opción suelta en Valor 1'
            $r = Switch-Fila $app $r.Eleccion $fa
            $r.Eleccion -join ',' | Should BeExactly 'g1.04'; @($r.Avisos | Where-Object { $_.clave -ceq 'ui.aviso.choque' }).Count | Should Be 1
            # Con un valor que no choca, quedan los dos
            $f0 = @((New-FilaOpcion $app 'suelta').valores | Where-Object { $_.valor -ceq 'como-viene-windows' })[0]
            (Set-ValorDe $app @('g1.04') $f0).Eleccion -join ',' | Should BeExactly 'g1.04,suelta=como-viene-windows'
        }
        finally { $a.relaciones = $antes }
    }
    It 'con R se revierten desde la pantalla los respaldos de la 0.1 a la 0.4 (P-57)' {
        $doc = Read-Json "$Repo\pruebas\vectores\contrato\respaldo-anterior.json"
        $mal = foreach ($k in @($doc.casos | Where-Object { $_.caso -like '*-dos-atomos-que-comparten-claves-nuevas' })) {
            $texto = [OptimizerRebuild.Json]::Archivo($k.respaldo); $reg = New-RegistroSimulado $k.registro; $s = New-SistemaPrueba $reg; [void](Initialize-Raiz $s)
            $dir = "$RaizPrueba\$($k.respaldo.id)"; $s.Disco.SembrarCarpeta($dir, $null); $s.Disco.SembrarArchivo("$dir\respaldo.json", $Estricto.GetBytes($texto))
            [void](Invoke-Consola ($revertir + @('Enter', 'Esc')) $s)
            if ($reg.Volcado() -cne (Get-Volcado $k.espera.registro_final)) { $k.caso }
        }
        @($doc.casos | Where-Object { $_.caso -like '*-dos-atomos-que-comparten-claves-nuevas' }).Count | Should Be 4
        @($mal) -join ', ' | Should BeExactly ''
    }
    It 'el panel de abajo empieza con el título entero de la fila marcada: ajuste, grupo, acción y valor, aunque en la lista se corte' {
        $app = New-App $c (New-SistemaVacio) (Open-Sesion (New-SistemaVacio)) @{}; $v = New-VistaPrincipal $app
        $filas = @($v.Filas | Where-Object { $_.id }); $aj = @($filas | Where-Object { $_.valores })[0]
        foreach ($f in @($filas) + @($aj.valores)) { $d = @(Get-DetalleFila $app $f); "$($f.id) $($d[0].t)" | Should BeExactly "$($f.id) $($f.titulo)" }
        # En una ventana angosta el título se corta en la lista y en el panel sigue en el renglón siguiente, sin cortarse
        $f = $filas[0]; $f.titulo = 'Un título muy largo para que no entre en la columna de los títulos de esta ventana chica'
        $e = New-Estado; $e.Cursor = $f.id; $v.Detalle = @{}; $q = @((Get-Cuadro $app $v $e 61 20).Lineas | ForEach-Object { $_.t })
        @($q | Where-Object { $_ -match '^>\s+Un t\S*…' }).Count | Should Be 1 # en la lista, cortado
        $i = [array]::IndexOf($q, (@($q | Where-Object { $_.StartsWith('Un título muy largo') })[0])); ($q[$i] + ' ' + $q[$i + 1]).Trim() | Should BeExactly $f.titulo
    }
    It 'marcar el grupo elige el valor de cada opción, sin perder los valores elegidos en otras' {
        $r = Invoke-Consola @('Abajo', 'Enter', 'Abajo', 'Abajo', 'Espacio', 'Enter', 'Abajo', 'Abajo', 'Espacio', 'Esc') (New-SistemaVacio) $c
        $r.app.Eleccion -join ',' | Should Match 'suelta=otro'
        @($r.app.Eleccion | Where-Object { $_ -like 'g1.*' }).Count | Should BeGreaterThan 0
    }
}
