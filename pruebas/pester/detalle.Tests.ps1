# El detalle completo de cada opción (RF-20)
. ([IO.Path]::Combine((Split-Path $MyInvocation.MyCommand.Path), 'comun.ps1'))
. ([IO.Path]::Combine((Split-Path $MyInvocation.MyCommand.Path), 'comun-consola.ps1'))
$t = $catalogo.Textos
# En la ventana más chica, y sin espacios: así se ve si al partir en renglones se perdió una letra
# El texto de la acción: los tipos de la 0.3 lo tienen por tipo, porque repiten acciones (deshabilitar)
function Get-TextoAccion($A) { if ('appx', 'caracteristica_opcional', 'capacidad', 'comando' -ccontains $A.tipo) { return $t["ui.accion.$($A.tipo).$($A.accion)"] }; $t["ui.accion.$($A.accion)"] }
function Get-Junto([string[]]$Lineas) { [string]::Join('', $Lineas) -replace '\s', '' }
function Get-Renglones($App, [string]$Id, [int]$Ancho = 61) { @(Split-Lineas @(Get-DetalleCompleto $App (New-FilaOpcion $App $Id)) $Ancho | ForEach-Object { $_.t }) }
# Un encabezado puede llevar delante el valor del ajuste al que corresponde (ui.detalle.con_valor)
function Get-Cabeza([string[]]$Renglones, [string]$Clave) {
    for ($k = 0; $k -lt $Renglones.Count; $k++) { if ($Renglones[$k] -ceq $t[$Clave] -or $Renglones[$k].EndsWith('»: ' + $t[$Clave])) { return $k } }
    -1
}
function Get-Parte([string[]]$Renglones, [string]$Desde, [string]$Hasta) {
    $i = Get-Cabeza $Renglones $Desde; $f = $Renglones.Count; if ($Hasta) { $f = Get-Cabeza $Renglones $Hasta }
    if ($i -lt 0 -or $f -le $i) { throw "$Desde $Hasta" }
    @($Renglones[$i..($f - 1)])
}
# Una opción sola, con los átomos que se pidan a partir de uno real
function New-AppSola([scriptblock]$Cambiar, [int]$Atomos = 1, $Registro = (New-RegistroCatalogo)) {
    $c = $catalogo.Clone(); $c.Textos = New-Object 'Collections.Generic.Dictionary[string,object]' $catalogo.Textos; $c.PorId = @{}; $c.Atomos = @(); $ids = @()
    for ($n = 1; $n -le $Atomos; $n++) {
        $a = [OptimizerRebuild.Json]::Copiar($catalogo.PorId['reg-5b2f19fafab8081a']); $a.id = 'reg-' + $n.ToString('x16'); $a.objetivo.ruta = 'Software\Prueba'; $a.objetivo.nombre = "v$n"; $a.procedencia = @()
        $c.Atomos += $a; $c.PorId[$a.id] = $a; $ids += $a.id
    }
    $c.Temas = @(@{ id = 'tema'; orden = [long]1 }); $c.Caracteristicas = @(@{ id = 'sola'; tema = 'tema'; aplicacion = 'todos_o_ninguno'; atomos = $ids })
    & $Cambiar $c.Atomos
    $s = New-SistemaPrueba $Registro; $app = New-App $c $s (Open-Sesion $s) @{}; $app.Opciones.mostrar_irreversibles = $true; Update-Estado $app; $app
}
function New-Microsoft([string]$Id, [string]$Respalda) { @{ clase = 'hecho'; clase_fuente = 'microsoft'; documento = 'learn'; identificador = $Id; referencia = "https://learn.microsoft.com/$Id"; respalda = $Respalda; version = '1.0' } }

Describe 'Detalle completo de una opción' {
    $app = Get-AppDe $catalogo $true
    It 'las opciones del catálogo muestran todos sus cambios y todas sus fuentes, y ningún renglón se pasa en la ventana más chica' {
        $mal = @(); $n = 0; $fuentes = 0; $registro = $app.Sistema.Registro; $equipo = $app.Sistema.Equipo
        # Sin registro ni equipo: si el detalle los leyera, fallaría
        $app.Sistema.Registro = $null; $app.Sistema.Equipo = $null
        try {
            foreach ($c in $catalogo.Caracteristicas) {
                $n++; $r = Get-Renglones $app $c.id; foreach ($x in $r) { if ($x.Length -gt 61) { $mal += "$($c.id) largo" } }
                $cambia = Get-Junto (Get-Parte $r 'ui.detalle.cambia' 'ui.detalle.si_no'); $de = Get-Junto (Get-Parte $r 'ui.detalle.fuentes'); $exacto = $false; $ms = $false
                foreach ($id in $c.atomos) {
                    $a = $catalogo.PorId[$id]; $o = $a.objetivo; $p = (Get-Lectura @{ Registro = $registro; Equipo = $equipo } $a (Get-ObjetivoResuelto $a $Sid)).captura
                    $ahora = $t['ui.valor.no_existe']; if ($p.valor_existia) { $ahora = "$($p.valor) ($($p.tipo_dato))" }
                    $queda = [string]$a.valor; if (-not $queda) { $queda = $t['ui.valor.vacio'] }
                    $espera = "Clave: $($o.colmena)\$($o.ruta) Nombre: $($o.nombre) Ahora: $ahora Queda: $queda ($($a.tipo_dato))" -replace '\s', ''
                    if ($a.tipo -ceq 'servicio') {
                        $espera = Get-Junto "Servicio: $($o.nombre)", $(if ($o.por_usuario) { $t['ui.detalle.por_usuario'] } elseif ($a.valor -ceq 'deshabilitado') { $t['ui.detalle.sigue'] }), "Ahora: $($t["ui.inicio.$($p.inicio)"]) Queda: $($t["ui.inicio.$($a.valor)"])"
                    }
                    # Una tarea: cómo está en el equipo simulado y cómo queda (los ajustes de la 0.5 también la habilitan)
                    if ($a.tipo -ceq 'tarea_programada') { $k = @{ $true = 'ui.tarea.habilitada'; $false = 'ui.tarea.deshabilitada' }; $espera = Get-Junto "Tarea: $($o.carpeta)$($o.nombre) Ahora: $($t[$k[[bool]$p.habilitada]]) Queda: $($t[$k[$a.accion -ceq 'habilitar']])" }
                    # Los de la 0.3: sobre qué actúa y cómo queda; lo de ahora depende de la VM de prueba
                    if ('appx', 'caracteristica_opcional', 'capacidad', 'comando' -ccontains $a.tipo) {
                        $sobre = switch -CaseSensitive ($a.tipo) { 'appx' { $t["ui.objetivo.app_$($o.ambito)"] -replace '\{nombre\}', $o.nombre } 'caracteristica_opcional' { $t['ui.objetivo.caracteristica'] -replace '\{nombre\}', $o.nombre } 'capacidad' { $t['ui.objetivo.capacidad'] -replace '\{nombre\}', $o.nombre } 'comando' { $t['ui.objetivo.comando'] -replace '\{interprete\}', $o.interprete } }
                        $espera = Get-Junto ($t['ui.detalle.objetivo'] -replace '\{objetivo\}', $sobre)
                        if (-not $cambia.Contains((Get-Junto ($t['ui.detalle.queda'] -replace '\{valor\}', $t["ui.queda.$($a.tipo).$($a.accion)"])))) { $mal += "$($c.id) $id queda" }
                    }
                    if (-not $cambia.Contains($espera)) { $mal += "$($c.id) $id cambio" }
                    foreach ($f in $a.procedencia) {
                        $fuentes++
                        if ($f.clase_fuente -ceq 'microsoft') { $ms = $true; if ($f.respalda -ceq 'cambio') { $exacto = $true }; $busca = @($f.identificador, $f.referencia) }
                        elseif ($f.clase_fuente -ceq 'manual') { $busca = @($f.archivo) }
                        else { $busca = @($catalogo.Proyectos[$f.proyecto], $f.archivo, [string]$f.linea.desde, [string]$f.linea.hasta) }
                        foreach ($b in $busca) { if (-not $b -or -not $de.Contains(($b -replace '\s', ''))) { $mal += "$($c.id) $id $b" } }
                    }
                }
                if ($exacto -ne $de.Contains((Get-Junto $t['ui.fuente.cambio']))) { $mal += "$($c.id) exacto" }
                if ($ms -and $c.atomos.Count -eq 1 -and $de.Contains((Get-Junto $t['ui.fuente.sin_microsoft']))) { $mal += "$($c.id) sobra" }
                if (-not $ms -and -not $de.Contains((Get-Junto $t['ui.fuente.sin_microsoft']))) { $mal += "$($c.id) falta" }
            }
        }
        finally { $app.Sistema.Registro = $registro; $app.Sistema.Equipo = $equipo }
        ($mal | Select-Object -First 8) -join ', ' | Should BeExactly ''
        "$n $fuentes" | Should BeExactly '298 1710'
    }
    It 'lo que guarda la lectura da el mismo estado que el motor' {
        $s = $app.Sistema; $mal = @($catalogo.Atomos | Where-Object { $app.Detecciones[$_.id] -cne (Get-Lectura $s $_ (Get-ObjetivoResuelto $_ $Sid)).deteccion -or -not $app.Lecturas[$_.id] }); $mal.Count | Should Be 0
    }
    It 'con D y las flechas se recorre entero en 61x20, y el panel dice cuántos cambios y fuentes hay' {
        $id = @($app.Arbol.Visibles | Sort-Object { - $app.PorCaracteristica[$_].atomos.Count }, { $_ })[0]; $r = Get-Renglones $app $id
        $c = $catalogo.Clone(); $s = New-SistemaPrueba (New-RegistroCatalogo); $ir = @(Get-Marcar $id); $ir = @($ir[0..([array]::IndexOf($ir, 'Espacio') - 1)])
        $p = New-PantallaPrueba ($ir + 'ui.tecla.detalle' + @(1..$r.Count | ForEach-Object { 'Abajo' }) + 'Esc' + 'Esc') $t 61 20
        [void](Start-Consola (New-App $c $s (Open-Sesion $s) $p))
        $todo = $p.Salida -join "`n"; $faltan = @($r | Where-Object { $_ -and -not $p.Salida.Contains($_) }); $faltan -join '|' | Should BeExactly ''
        $todo.Contains((Get-ResumenOpcion $app @($app.PorCaracteristica[$id].atomos | ForEach-Object { $catalogo.PorId[$_] })).t) | Should Be $true
        $p.Cola.Count | Should Be 0
    }
    It 'en cada opción el renglón de cambios y fuentes queda a la vista en 61x20' {
        $v = New-VistaPrincipal $app; $mal = @(); $v.Filas = @($app.Arbol.Visibles | ForEach-Object { New-FilaOpcion $app $_ }); $v.Arbol = $null
        foreach ($f in $v.Filas) { $e = New-Estado; $e.Cursor = $f.id; $k = (Get-ResumenOpcion $app @($app.PorCaracteristica[$f.opcion].atomos | ForEach-Object { $catalogo.PorId[$_] })).t; if (@((Get-Cuadro $app $v $e 61 20).Lineas | ForEach-Object { $_.t }) -cnotcontains $k) { $mal += $f.opcion } }
        $mal -join ', ' | Should BeExactly ''
    }
    It 'sin Microsoft, exacto o relacionado: cada uno dice lo suyo' {
        foreach ($x in @('', 'sin_microsoft'), @('cambio', 'cambio'), @('relacionado', 'relacionado'), @('otro', 'relacionado')) {
            $como = $x[0]; $r = Get-Renglones (New-AppSola { param($a) if ($como) { $a[0].procedencia = @((New-Microsoft 'Uno' $como)) } }) 'sola' 200
            foreach ($k in 'sin_microsoft', 'cambio', 'relacionado') { "$como $k $(($r -join "`n").Contains($t["ui.fuente.$k"]))" | Should BeExactly "$como $k $($k -ceq $x[1])" }
        }
    }
    It 'con varios cambios, cada fuente dice a cuáles se refiere, y cuáles no tienen ninguna de Microsoft' {
        $r = (Get-Renglones (New-AppSola { param($a) $a[0].procedencia = @((New-Microsoft 'Uno' 'cambio'), (New-Microsoft 'Dos' 'cambio')); $a[1].procedencia = @((New-Microsoft 'Uno' 'cambio')) } 3) 'sola' 200) -join "`n"
        foreach ($x in 'Uno (cambios: 1, 2)', 'Dos (cambios: 1)', "$($t['ui.fuente.sin_microsoft']) (cambios: 3)", 'Nombre: v1', 'Nombre: v2', 'Nombre: v3') { "$x $($r.Contains($x))" | Should BeExactly "$x True" }
    }
    It 'una acción dice si ya está aplicada en la columna Ahora, y no la confunde con lo elegido (ADR 0024)' {
        $r = New-RegistroCatalogo; $r.SembrarValor("HKU\$Sid\Software\Prueba", 'v1', 4, '00000000'); $a = New-AppSola { param($a) $a[0].valor = [long]0 } 1 $r
        $v = New-VistaPrincipal $a; $c = @((Get-Cuadro $a $v (New-Estado) 100 30).Lineas | ForEach-Object { $_.t }) -join "`n"
        $c | Should Match ('(?m)> +.+ +' + [regex]::Escape($t['ui.estado.aplicado']) + '$')
        $c.Contains($t['ui.opcion.ya_aplicada']) | Should Be $true
        $b = New-AppSola { }; @((Get-Cuadro $b (New-VistaPrincipal $b) (New-Estado @('sola')) 100 30).Lineas | ForEach-Object { $_.t }) -join "`n" | Should Match ('(?m)> +.+ +' + [regex]::Escape($t['ui.estado.no_aplicado']) + ' +' + [regex]::Escape(($t['ui.formato.destino'] -replace '\{valor\}', $t['ui.ajuste.hacer'])))
    }
    It 'en la lista ninguna fila es una pregunta: las opciones dicen la función o la acción (ADR 0024)' {
        foreach ($f in (New-VistaPrincipal $app).Filas) { if ($f.id) { $f.titulo.Contains('¿') | Should Be $false; foreach ($x in $f.partes) { $x.titulo.Contains('¿') | Should Be $false } } }
        $s = New-SistemaPrueba (New-RegistroCatalogo); $p = New-PantallaPrueba @('Esc') $t; $a = New-App $catalogo $s (Open-Sesion $s) $p; $a.Eleccion = @((Get-Todo $a).Marcadas); Show-Plan $a; ($p.Salida -join '').Contains('¿') | Should Be $false
    }
    It 'si el único cambio se llama como la opción, el título no se repite' {
        $iguales = 0
        foreach ($c in $catalogo.Caracteristicas) {
            $titulo = $t["caracteristica.$($c.id).titulo"]; if ($c.atomos.Count -ne 1 -or $t["atomo.$($c.atomos[0]).titulo"] -cne $titulo) { continue }
            $iguales++; $r = Get-Parte (Get-Renglones $app $c.id 200) 'ui.detalle.cambia' 'ui.detalle.si_no'; "$($c.id) $($r[1])" | Should BeExactly "$($c.id)   $(Get-Texto $t 'ui.detalle.accion' @{ accion = (Get-TextoAccion $catalogo.PorId[$c.atomos[0]]) })"
        }
        $iguales -gt 0 | Should Be $true
    }
    # Con la columna Al aplicar (ADR 0024) y los títulos de los ajustes, entran enteros desde 150 columnas
    It 'ningún título pisa la columna del riesgo ni la del estado, en 61x20 y en 150x30' {
        $v = New-VistaPrincipal $app; $e = New-Estado; $e.Abiertos = @($v.Filas | Where-Object { $_.partes } | ForEach-Object { $_.id }); $filas = @(foreach ($f in $v.Filas) { if ($f.id) { $f; foreach ($x in $f.partes) { $x } } })
        foreach ($ancho in 61, 150) {
            # Los renglones de las filas, sin los encabezados: solo los grupos tienen casilla (ADR 0024)
            $q = Get-Cuadro $app $v $e $ancho 2000; $k0 = @($v.Cabecera).Count + 2
            $l = @(for ($k = 0; $k -lt $q.Alto; $k++) { if ($q.Lista.Filas[$q.Estado.Tope + $k].id) { $q.Lineas[$k0 + $k].t } }); $l.Count | Should Be $filas.Count
            $en = @{}; $mal = 0
            for ($i = 0; $i -lt $l.Count; $i++) {
                if ($l[$i].Length -gt $ancho) { $mal++ }
                # El estado, entero o recortado, empieza siempre en la misma columna y con dos espacios antes
                # (el estado es lo último: sin nada elegido no hay Al aplicar; la cuenta de un grupo se calcula al dibujar)
                $x = $filas[$i].estado; $j = $l[$i].LastIndexOf('  ' + $x.Substring(0, [Math]::Min(3, $x.Length)))
                if ($j -lt 0) { $m = [regex]::Match($l[$i], '  \d+ de .*$'); if ($m.Success) { $j = $m.Index } }
                if ($j -lt 0) { $mal++ } else { $en[$j] = 1 }
            }
            "$ancho $mal $($en.Count)" | Should BeExactly "$ancho 0 1"
            if ($ancho -eq 150) { @($l | Where-Object { $_.Contains([string][char]0x2026) }).Count | Should Be 0 }
        }
    }
    It 'el mismo lugar de un proyecto sale una sola vez, con sus líneas en orden' {
        $f = { param($desde, $hasta) @{ clase_fuente = 'proyecto'; proyecto = 'atlas'; archivo = 'a/b.reg'; linea = @{ desde = [long]$desde; hasta = [long]$hasta } } }
        $r = Get-Renglones (New-AppSola { param($a) $a[0].procedencia = @((& $f 100 102), (& $f 9 9)); $a[1].procedencia = @((& $f 100 102)) } 2) 'sola' 200
        @($r | Where-Object { $_.Contains('a/b.reg') } | ForEach-Object { $_.Trim() }) -join '|' | Should BeExactly 'a/b.reg, líneas 9, 100 a 102'
        @($r | Where-Object { $_.Contains('Atlas: https://github.com/Atlas-OS/Atlas') }).Count | Should Be 1
    }
    It 'al revertir: vuelve a lo de antes, no se puede, o no se sabe' {
        foreach ($x in @('reversible', 'ui.detalle.vuelve'), @('irreversible', 'ui.opcion.irreversible'), @('desconocida', 'ui.opcion.reversion_desconocida')) {
            $como = $x[0]; $r = Get-Renglones (New-AppSola { param($a) $a[0].reversion.reversibilidad = $como }) 'sola' 200
            (Get-Parte $r 'ui.detalle.revertir' 'ui.detalle.fuentes') -join "`n" | Should BeExactly "$($t['ui.detalle.revertir'])`n  $($t[$x[1]])`n"
        }
    }
    It 'un valor ilegible se dice; uno que no se entiende, también' {
        # Sin la colmena de la persona no hay dónde leer
        $vacio = New-Object OptimizerRebuild.RegistroSimulado; $vacio.Sembrar('HKLM\SOFTWARE')
        (Get-Renglones (New-AppSola { } 1 $vacio) 'sola' 200) -ccontains "    Ahora: $($t['ui.valor.ilegible'])" | Should Be $true
        $raro = New-RegistroCatalogo; $raro.SembrarValor("HKU\$Sid\Software\Prueba", 'v1', 4, '0100')
        (Get-Renglones (New-AppSola { } 1 $raro) 'sola' 200) -ccontains "    Ahora: $(Get-Texto $t 'ui.valor.otro' @{ tipo = 4; n = 2 })" | Should Be $true
    }
    It 'borrar un valor y crear una clave también se explican' {
        $r = (Get-Renglones (New-AppSola { param($a) $a[0].accion = 'eliminar_valor'; $a[1].accion = 'crear_clave'; $a[1].objetivo.Remove('nombre') } 2) 'sola' 200) -join "`n"
        foreach ($x in "Acción: $($t['ui.accion.eliminar_valor'])", "Queda: $($t['ui.valor.no_existe'])", "Acción: $($t['ui.accion.crear_clave'])", "Queda: $($t['ui.valor.clave_existe'])", "$($t['ui.revertir.clave']) (cambios: 2)") { "$x $($r.Contains($x))" | Should BeExactly "$x True" }
    }
    It 'D sobre un grupo muestra lo mismo que el panel' {
        $f = New-FilaNodo $app @(Get-Nodos $app | Where-Object { $_.clase -ceq 'grupo' })[0]
        @(Get-DetalleCompleto $app $f | ForEach-Object { $_.t }) -join "`n" | Should BeExactly (@(Get-DetalleFila $app $f | ForEach-Object { $_.t }) -join "`n")
    }
    It 'sin proyectos.json se ve el id y el programa sigue' { @(Open-Proyectos 'C:\no-existe').Count | Should Be 1; (Open-Proyectos 'C:\no-existe').Count | Should Be 0 }
}
