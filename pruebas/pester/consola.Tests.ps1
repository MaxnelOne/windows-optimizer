# La consola, manejada por teclado simulado, y el arranque. Nada de acá escribe en el equipo: lo que lee
# de verdad es el entorno y la lista de perfiles.
. ([IO.Path]::Combine($PSScriptRoot, 'comun.ps1'))
. ([IO.Path]::Combine($PSScriptRoot, 'comun-consola.ps1'))

Describe 'Consola' {
    It 'recorre todo con 0 textos sueltos: elegir, plan, aplicar y revertir' {
        $s = New-SistemaPrueba (New-RegistroCatalogo); $inicial = $s.Registro.Volcado()
        $r = Invoke-Consola ($todas + 'ui.tecla.detalle' + 'Esc' + $aplicarPeligro + $revertir + 'ui.tecla.revertir' + 'Enter' + '7' + 'Otra' + 'Esc') $s
        Get-Suelto $r.texto | Should BeExactly ''
        $r.quedan | Should Be 0
        foreach ($k in 'ui.resultado.aplicado', 'ui.resultado.revertido', 'ui.plan.cambio', 'ui.revertir.vuelve', 'ui.simulacion.aviso', 'ui.aviso.tecla', 'ui.titulo.detalle', 'ui.respaldo.solo_irreversible') { "$k $(Test-Muestra $r.texto $k)" | Should BeExactly "$k True" }
        # Revertido todo, queda solo lo que no se deshace: lo mismo que aplicar únicamente eso (P-46: está a la vista)
        $b = New-SistemaPrueba (New-RegistroCatalogo); $irr = @($catalogo.Atomos | Where-Object { $_.tipo -ceq 'registro' -and $_.reversion.reversibilidad -ceq 'irreversible' })
        $b.Registro.Volcado() | Should BeExactly $inicial
        if ($irr.Count) { [void](Invoke-Aplicar $b (Open-Sesion $b) $irr) }
        $s.Registro.Volcado() | Should BeExactly $b.Registro.Volcado()
        @(Get-MalEnGuardados $s).Count | Should Be 0
        @(Get-RespaldoEnDisco $s)[0].entradas.Count | Should Be (Get-PlanDe (Get-AppDe) $todo.Marcadas).orden.Count
    }
    It 'con teclas se aplica lo mismo que por el motor' {
        $ids = 'privacidad.escritura', 'barra.a-la-izquierda', 'uso.sin-avisos'
        $a = New-SistemaPrueba (New-RegistroCatalogo); [void](Invoke-Consola (@(Get-Marcar $ids) + $aplicar) $a)
        $b = New-SistemaPrueba (New-RegistroCatalogo); $app = New-App $catalogo $b (Open-Sesion $b) @{}
        $plan = Get-PlanDe $app $ids; [void](Invoke-Aplicar $b $app.Sesion @($plan.orden | ForEach-Object { $catalogo.PorId[$_] }))
        $a.Registro.Volcado() | Should BeExactly $b.Registro.Volcado()
        $ea = @(Get-RespaldoEnDisco $a)[0].entradas; $eb = @(Get-RespaldoEnDisco $b)[0].entradas
        @($ea | ForEach-Object { "$($_.id_atomo) $($_.resultado)" }) -join ' ' | Should BeExactly (@($eb | ForEach-Object { "$($_.id_atomo) $($_.resultado)" }) -join ' ')
    }
    It 'si se elige una opción que choca con otra, la anterior se desmarca y se avisa' {
        # En el catálogo no quedan dos opciones que choquen: las del catálogo armado, donde g1.01 y g1.02 se excluyen
        $c = New-CatalogoGrupos 1 4; $s = New-SistemaPrueba (New-RegistroCatalogo); $r = Invoke-Consola (@(Get-Marcar 'g1.01', 'g1.02' $c) + 'Esc') $s $c
        $r.app.Eleccion -join ' ' | Should BeExactly 'g1.02'
        Get-Suelto $r.texto | Should BeExactly ''
        Test-Muestra $r.texto 'ui.aviso.choque' | Should Be $true
        $r = Invoke-Consola (@(Get-Marcar 'g1.01', 'g1.01' $c) + 'Esc') $s $c
        $r.app.Eleccion.Count | Should Be 0
    }
    It 'A nunca cambia nada sola: sin confirmar no hay escrituras ni respaldo' {
        $m = @(Get-Marcar 'apariencia.oscuro-windows')
        foreach ($teclas in @('ui.tecla.aplicar', 'Esc'), @('ui.tecla.aplicar', 'ui.tecla.aplicar', 'ui.tecla.aplicar', 'Espacio', 'Enter', 'n', 'Esc')) {
            $s = New-SistemaPrueba (New-RegistroCatalogo); $r = Invoke-Consola ($m + $teclas + 'Esc') $s
            "$(Test-Muestra $r.texto 'ui.aviso.nada_cambiado') $($s.Registro.Escrituras) $(@(Get-RespaldoEnDisco $s).Count) $($r.quedan) $($r.app.Eleccion.Count)" | Should BeExactly 'True 0 0 0 1'
        }
    }
    It 'las letras valen en mayúscula y en minúscula, y descarta lo apretado antes de cada pantalla' {
        $s = New-SistemaPrueba (New-RegistroCatalogo); $c = $catalogo; $p = New-PantallaPrueba (@(Get-Marcar 'apariencia.oscuro-windows') + 'a' + 's') $c.Textos
        $cuenta = @{ n = 0 }; $p.Vaciar = { $cuenta.n++ }.GetNewClosure()
        [void](Start-Consola (New-App $c $s (Open-Sesion $s) $p))
        "$($s.Registro.Escrituras -gt 0) $($cuenta.n)" | Should BeExactly 'True 3' # lista, plan y resultado
    }
    It 'sin nada marcado o sin respaldos, avisa y no se cae' {
        $r = Invoke-Consola @('ui.tecla.aplicar', 'ui.tecla.revertir', 'Enter', 'q') (New-SistemaPrueba (New-RegistroCatalogo))
        foreach ($k in 'ui.aviso.nada_elegido', 'ui.aviso.nada_para_revertir', 'ui.aviso.tecla') { "$k $(Test-Muestra $r.texto $k)" | Should BeExactly "$k True" }
        Get-Suelto $r.texto | Should BeExactly ''
    }
    It 'revierte solo los cambios que quedaron marcados' {
        $s = New-SistemaPrueba (New-RegistroCatalogo)
        $r = Invoke-Consola (@(Get-Marcar $colores) + $aplicar + @('ui.tecla.revertir', 'Enter', 'ui.tecla.todos', 'Enter', 'Abajo', 'Espacio', 'Enter', 'ui.tecla.confirmar', 'Enter', 'Esc', 'Esc')) $s
        $e = @(Get-RespaldoEnDisco $s)[0].entradas
        "$($e.Count) $(@($e | Where-Object { Test-Revertible $_ }).Count) $($r.quedan) $(Test-Muestra $r.texto 'ui.aviso.nada_marcado')" | Should BeExactly '3 2 0 True'
    }
    It 'dice lo que ya está aplicado, entero o en parte, y lo recalcula después de aplicar' {
        # Sin casillas ni marcas: lo dice la columna Ahora (desde la 0.5 son ajustes: dice su valor), y la cuenta en un grupo (ADR 0024)
        $t = Get-Marcado $catalogo.Textos; $grupo = $abre + $catalogo.Textos['tema.modo-oscuro.titulo'] + $cierra; $sola = $abre + $catalogo.Textos["ajuste.$($colores[2]).titulo"] + $cierra
        $fila = { param($cuadro, $titulo) [string]@($cuadro | Where-Object { $_.Contains($titulo) })[0] }
        $s = New-SistemaPrueba (New-RegistroCatalogo); $r = Invoke-Consola (@(Get-Marcar $colores) + $aplicar + 'Esc') $s; $c = $r.app.Pantalla.Cuadros
        $antes = $c[0]; $despues = $c[$c.Count - 1]
        $aj = $r.app.Ajustes[$colores[2]]; "$($aj.estado) $($aj.valor -ceq $aj.opcion)" | Should BeExactly 'actual True'
        ((& $fila $despues $sola) -replace '[\u27E6\u27E7]', '').TrimEnd().EndsWith(((Get-AhoraAjuste $r.app $colores[2]) -replace '[\u27E6\u27E7]', '')) | Should Be $true
        (& $fila $antes $sola) -ceq (& $fila $despues $sola) | Should Be $false
        (& $fila $despues $grupo) -match '2[^0-9]*$' | Should Be $true # las dos del grupo, aplicadas
        # Aplicada una sola parte del grupo
        $s = New-SistemaPrueba (New-RegistroCatalogo); $r = Invoke-Consola (@(Get-Marcar $colores[0]) + $aplicar + 'Esc') $s
        (& $fila @($r.app.Pantalla.Cuadros)[-1] $grupo) -match '1[^0-9]*$' | Should Be $true
        Test-Muestra $r.texto 'ui.pie.leyenda_ajustes' | Should Be $true
    }
    It 'Esc vuelve un paso por vez sin revertir nada' {
        $s = New-SistemaPrueba (New-RegistroCatalogo); [void](Invoke-Consola (@(Get-Marcar $colores) + $aplicar) $s); $antes = $s.Registro.Volcado()
        $r = Invoke-Consola @('ui.tecla.revertir', 'Enter', 'Enter', 'Esc', 'Esc', 'Esc', 'Esc', 'Abajo') $s
        $s.Registro.Volcado() | Should BeExactly $antes
        $r.quedan | Should Be 1 # el último Esc salió del programa
    }
    It 'lo modificado después se pregunta aparte' {
        $a = $catalogo.PorId['reg-5b2f19fafab8081a']; $mio = $Sid
        foreach ($pisa in $true, $false) {
            $s = New-SistemaPrueba (New-RegistroCatalogo); $inicial = $s.Registro.Volcado()
            $otro = { $s.Registro.SembrarValor("HKU\$mio\$($a.objetivo.ruta)", $a.objetivo.nombre, 4, '09000000') }.GetNewClosure()
            $ultima = 'Esc'; if ($pisa) { $ultima = 'ui.tecla.confirmar' }
            $r = Invoke-Consola (@(Get-Marcar $colores) + $aplicar + $otro + $revertir + $ultima) $s
            Test-Muestra $r.texto 'ui.revertir.modificados' | Should Be $true
            Get-Suelto $r.texto | Should BeExactly ''
            $s.Registro.Volcado() -ceq $inicial | Should Be $pisa
        }
    }
    It 'avisa lo que se deshizo por fuera (RF-10), el equipo administrado y la sesión interrumpida' {
        $s = New-SistemaPrueba (New-RegistroCatalogo); $sesion = Open-Sesion $s; $a = $catalogo.PorId['reg-5b2f19fafab8081a']; $a1 = 'apariencia.oscuro-aplicaciones'
        [void](Invoke-Aplicar $s $sesion @($a)); $s.Registro.SembrarValor("HKU\$Sid\$($a.objetivo.ruta)", $a.objetivo.nombre, 4, '01000000')
        $s.Entorno.administracion.mdm = $true; $sesion.Cerrados = $sesion.Respaldos
        $sesion.Avisos = @(@{ clave = 'ui.respaldo.ilegible'; datos = @{ ruta = 'X:\a' } }, @{ clave = 'ui.respaldo.ajeno'; datos = @{ ruta = 'X:\b' } })
        $r = Invoke-Consola (@('Enter') + @(Get-Marcar $a1) + 'Esc') $s $catalogo $sesion
        foreach ($k in 'ui.inicio.deshechos', 'ui.opcion.deshecha', 'ui.inicio.administrado', 'ui.inicio.interrumpida', 'ui.respaldo.ilegible', 'ui.respaldo.ajeno') { "$k $(Test-Muestra $r.texto $k)" | Should BeExactly "$k True" }
        $r.texto -match 'Se deshizo por fuera' | Should Be $true # un solo cambio: la forma en singular
        Get-Suelto $r.texto | Should BeExactly ''
    }
    It 'sin usuario destino no se ofrece ningún cambio de usuario, y se dice por qué' {
        $s = New-SistemaPrueba (New-RegistroCatalogo); $s.UsuarioDestino = $null
        $r = Invoke-Consola @('Enter', 'ui.tecla.ocultas', 'Enter', 'Abajo', 'Espacio', 'ui.tecla.aplicar') $s
        # Una opción puede seguir a la vista por sus cambios de equipo; los de usuario, ninguno
        $deUsuario = @($catalogo.Atomos | Where-Object { $_.objetivo.colmena -ceq 'HKCU' -and -not $r.app.Motivos[$_.id] }).Count
        "$deUsuario $(Test-Muestra $r.texto 'ui.inicio.sin_usuario') $(Test-Muestra $r.texto 'ui.filtro.usuario_destino')" | Should BeExactly '0 True True'
        Get-Suelto $r.texto | Should BeExactly ''
    }
    It 'lo irreversible está a la vista sin tecla para ocultarlo, y lo que no se conoce se oculta con motivo (P-46)' {
        $c = $catalogo.Clone(); $c.PorId = @{}
        $c.Atomos = @($catalogo.Atomos | ForEach-Object { $x = [OptimizerRebuild.Json]::Copiar($_); $c.PorId[$x.id] = $x; $x })
        $x = $c.PorId['reg-5b2f19fafab8081a']; $x.reversion.reversibilidad = 'irreversible'; $x.reversion.motivo = 'efecto_fuera_del_equipo'; $x.reversion.estrategia = 'ninguna'; $x.efectos.riesgo = 'uno-nuevo' # se muestra como alto
        $c.Textos = New-Object 'Collections.Generic.Dictionary[string,object]' $catalogo.Textos; $c.Textos["atomo.$($x.id).riesgo"] = 'de prueba'
        Test-Entiende $c.Esquemas $x | Should Be $true # si no, quedaría oculto por otro motivo
        $x.efectos.directiva = @{ es_directiva = $true; pisable_por = @('mdm') }
        $c.PorId['reg-85dc7e1b8cc9d506'].accion = 'eliminar_clave'
        $s = New-SistemaPrueba (New-RegistroCatalogo); $s.Entorno.administracion.mdm = $true
        $r = Invoke-Consola (@('Enter', 'ui.tecla.ocultas', 'Enter', 'V') + @(Get-Marcar 'apariencia.oscuro-aplicaciones' $c)) $s $c
        "$($r.app.Motivos[$x.id]) $($r.app.Eleccion.Count)" | Should BeExactly ' 1' # V ya no hace nada: sigue a la vista y marcada
        foreach ($k in 'ui.aviso.tecla', 'ui.filtro.motor', 'ui.alerta.irreversible', 'ui.marca.peligro', 'ui.opcion.irreversible', 'ui.opcion.pisable', 'ui.riesgo.alto') { "$k $(Test-Muestra $r.texto $k)" | Should BeExactly "$k True" }
        Get-Suelto $r.texto | Should BeExactly ''
    }
    It 'cada código de error, aviso y bloqueo se muestra completo' {
        $s = New-SistemaPrueba (New-RegistroCatalogo); $c = $catalogo.Clone(); $c.Textos = Get-Marcado $catalogo.Textos
        $p = New-PantallaPrueba @() $c.Textos; $app = New-App $c $s (Open-Sesion $s) $p
        $e = @(New-Entradas $s @($catalogo.Atomos[0]))[0]; $n = 0
        foreach ($k in @($catalogo.Textos.Keys | Where-Object { $_ -clike 'error.*' })) { $n++; & $p.Escribir (Format-Error $app @{ codigo = $k.Substring(6).ToUpperInvariant(); mensaje = 'x' } $e) }
        foreach ($k in 'ui.bloqueo.espacio', 'ui.bloqueo.espacio_revertir') { & $p.Escribir (Get-LineaAviso $app @{ clave = $k; datos = @{ unidad = 'X:\'; libre = 1; necesario = 99MB } }).t }
        & $p.Escribir (Get-LineaAviso $app @{ clave = 'ui.bloqueo.carpeta'; datos = @{ ruta = 'X:\' } }).t
        $n | Should Be 19
        $t = $p.Salida -join "`n"; Get-Suelto $t | Should BeExactly ''
        $t -match '\{[a-z_]+\}' | Should Be $false
    }
    It 'cancelar en medio: lo aplicado queda, se dice, y se puede revertir' {
        $s = New-SistemaPrueba (New-RegistroCatalogo); $inicial = $s.Registro.Volcado(); $sesion = Open-Sesion $s
        $c = $catalogo.Clone(); $c.Textos = Get-Marcado $catalogo.Textos
        $p = New-PantallaPrueba (@(Get-Marcar $colores) + $aplicar + $revertir) $c.Textos
        $cuenta = @{ n = 0 }; $p.Cancelo = { $cuenta.n++; $cuenta.n -eq 2 }.GetNewClosure() # la primera es después de preparar
        [void](Start-Consola (New-App $c $s $sesion $p)); $t = $p.Salida -join "`n"
        Test-Muestra $t 'ui.resultado.cancelado' | Should Be $true
        Get-Suelto $t | Should BeExactly ''
        $s.Registro.Volcado() | Should BeExactly $inicial
    }
    It 'si el disco se llena mientras aplica, lo dice y no deja seguir' {
        $s = New-SistemaPrueba (New-RegistroCatalogo); $sesion = Open-Sesion $s; $c = $catalogo.Clone(); $c.Textos = Get-Marcado $catalogo.Textos
        $p = New-PantallaPrueba (@(Get-Marcar $colores) + $aplicar + @(Get-Marcar $colores[0]) + 'ui.tecla.aplicar' + 'Enter' + 'ui.tecla.revertir') $c.Textos
        $cuenta = @{ n = 0 }; $p.Cancelo = { $cuenta.n++; if ($cuenta.n -eq 2) { $s.Disco.SinLugar = 2 }; $false }.GetNewClosure()
        [void](Start-Consola (New-App $c $s $sesion $p)); $t = $p.Salida -join "`n"
        foreach ($k in 'ui.resultado.frenado', 'ui.resultado.sin_guardar', 'error.respaldo_no_disponible') { "$k $(Test-Muestra $t $k)" | Should BeExactly "$k True" }
        Get-Suelto $t | Should BeExactly ''
    }
}

# La lista sola: qué cambia con cada tecla y cómo se ve
Describe 'Lista' {
    $app = @{ Catalogo = $catalogo; Sistema = @{ Simulado = $false } }
    # Encabezado, 3 filas, encabezado, 9 filas
    $filas = @(@{ titulo = 'T1' }) + @(1..3 | ForEach-Object { @{ id = "a$_"; titulo = "Fila a$_"; estado = 'x' } }) + @(@{ titulo = 'T2' }) + @(1..9 | ForEach-Object { @{ id = "b$_"; titulo = "Fila b$_"; estado = 'x' } })
    $detalle = @{}; foreach ($f in $filas) { if ($f.id) { $detalle[$f.id] = @(@{ t = "Detalle de $($f.id)"; s = 0 }) } }
    $vista = @{ Cabecera = @(@{ t = 'Arriba de todo' }); Filas = $filas; Detalle = $detalle; Pie = @(New-Pie 'ui.pie.mover'); Acciones = @{ 'ui.tecla.aplicar' = 'aplicar' } }
    function Invoke-Pasos($Teclas, $Estado = (New-Estado), [int]$Alto = 6, $De = $vista) {
        foreach ($t in $Teclas) { $k = @{ nombre = $t; letra = '' }; if ($t.Length -eq 1) { $k = @{ nombre = 'Letra'; letra = $t } }; $Estado = Get-Paso $app $Estado $k $De (Get-Lista $De $Estado 80) $Alto }
        $Estado
    }
    It 'arriba y abajo pasan de fila en fila, saltan los encabezados y se frenan en los bordes' {
        (Invoke-Pasos 'Arriba').Cursor | Should BeExactly 'a1'
        (Invoke-Pasos 'Abajo', 'Abajo').Cursor | Should BeExactly 'a3'
        (Invoke-Pasos 'Abajo', 'Abajo', 'Abajo').Cursor | Should BeExactly 'b1'
        (Invoke-Pasos 'Abajo', 'Abajo', 'Abajo', 'Arriba').Cursor | Should BeExactly 'a3'
        (Invoke-Pasos 'Fin').Cursor | Should BeExactly 'b9'
        (Invoke-Pasos 'Fin', 'Abajo').Cursor | Should BeExactly 'b9'
        (Invoke-Pasos 'Fin', 'Inicio').Cursor | Should BeExactly 'a1'
    }
    It 'RePág y AvPág recorren todo, con cualquier alto' {
        foreach ($alto in 1..15) {
            $e = New-Estado; $vistos = @{}; $n = 0
            while ($e.Cursor -cne 'b9' -and $n -lt 40) { $e = Invoke-Pasos 'AvPag' $e $alto; $n++ }
            "$alto $($e.Cursor)" | Should BeExactly "$alto b9"
            $n = 0; while ($e.Cursor -cne 'a1' -and $n -lt 40) { $e = Invoke-Pasos 'RePag' $e $alto; $n++ }
            "$alto $($e.Cursor)" | Should BeExactly "$alto a1"
        }
    }
    It 'la lista se desplaza y la fila del cursor siempre está a la vista' {
        foreach ($alto in 1, 2, 3, 6, 13, 14, 30) {
            $e = New-Estado
            foreach ($t in @('Abajo') * 12 + @('Arriba') * 12 + 'Fin', 'RePag', 'AvPag', 'Inicio') {
                $e = Invoke-Pasos $t $e $alto; $f = (Get-Lista $vista $e 80).Indice[$e.Cursor]
                if ($f -lt $e.Tope -or $f -ge $e.Tope + $alto -or $e.Tope -lt 0 -or ($filas.Count -ge $alto -and $e.Tope + $alto -gt $filas.Count)) { throw "alto $alto, tecla $($t): fila $f, tope $($e.Tope)" }
            }
            if ($alto -gt 1) { $e.Tope | Should Be 0 } # al volver arriba se ve el primer encabezado
        }
    }
    It 'espacio marca y desmarca la fila del cursor, y no toca el estado anterior' {
        $e0 = New-Estado; $e = Invoke-Pasos 'Abajo', 'Espacio' $e0
        "$($e.Eleccion -join ' ') $($e0.Eleccion.Count) $($null -eq $e0.Cursor)" | Should BeExactly 'a2 0 True'
        (Invoke-Pasos 'Espacio' $e).Eleccion.Count | Should Be 0
    }
    It 'una letra sin uso avisa y no cambia nada; la que sirve pide su acción en mayúscula o minúscula' {
        $e = Invoke-Pasos 'Espacio', 'z'
        "$($e.Avisos[0].clave) $($e.Eleccion -join ' ') $($e.Cursor) [$($e.Accion)]" | Should BeExactly 'ui.aviso.tecla a1 a1 []'
        "$((Invoke-Pasos 'a').Accion) $((Invoke-Pasos 'A').Accion) $((Invoke-Pasos 'Esc').Accion)" | Should BeExactly 'aplicar aplicar volver'
        (Invoke-Pasos 'Enter').Avisos[0].clave | Should BeExactly 'ui.aviso.tecla'
    }
    It 'una lista sin filas no se cae con ninguna tecla' {
        $v = @{ Cabecera = @(); Filas = @(); Detalle = @{}; Pie = @(New-Pie 'ui.pie.mover') }
        foreach ($t in $Nombres + 'a') { $e = Invoke-Pasos $t (New-Estado) 6 $v; $null -eq $e.Cursor -and -not $e.Eleccion.Count | Should Be $true }
        (Get-Cuadro $app $v (New-Estado) 80 24).Lineas.Count | Should Be 24
    }
    It 'cada cuadro ocupa justo la ventana, en cualquier tamaño' {
        $r = New-SistemaPrueba (New-RegistroCatalogo); $a = New-App $catalogo $r (Open-Sesion $r) @{}; $v = New-VistaPrincipal $a; $n = 0; $abiertos = @($v.Filas | Where-Object { $_.partes } | ForEach-Object { $_.id })
        $l = Get-Lista $v @{ Abiertos = $abiertos } 80; $puntas = @($l.Elegibles[0], $l.Elegibles[-1] | ForEach-Object { $l.Filas[$_].id }) + $abiertos[0]
        foreach ($ancho in 10, 59, 60, 61, 79, 119) { foreach ($alto in 3, 19, 20, 25, 30, 60) { foreach ($cursor in $puntas) {
                    $e = New-Estado $orden; $e.Abiertos = $abiertos; $e.Cursor = $cursor; $e.Avisos = @(@{ clave = 'ui.aviso.tecla'; datos = @{} }); $c = Get-Cuadro $a $v $e $ancho $alto; $n++
                    $largos = @($c.Lineas | Where-Object { ([string]$_.t).Length -gt $ancho }).Count; $con = @($c.Lineas | Where-Object { $_.i }).Count; $chica = $ancho -lt 60 -or $alto -lt 20
                    "$ancho x $($alto): $($c.Lineas.Count) $largos $con $($c.Chica)" | Should BeExactly "$ancho x $($alto): $alto 0 $(if ($chica) { 0 } else { 1 }) $chica"
                } } }
        $n | Should Be 108
    }
    It 'un título largo se corta con … en la fila y sale completo en el detalle' {
        $largo = 'palabra ' * 20 + 'fin'; $v = $vista.Clone(); $v.Filas = @(@{ id = 'x'; titulo = $largo; estado = 'estado'; alerta = 'ojo' }); $v.Detalle = @{ x = @(@{ t = $largo; s = 0 }) }
        $l = (Get-Cuadro $app $v (New-Estado) 79 25).Lineas; $fila = @($l | Where-Object { $_.i })[0].t
        $fila -cmatch '…\s+ojo\s+estado$' | Should Be $true
        (@($l | Where-Object { -not $_.i } | ForEach-Object { $_.t }) -join ' ').Contains($largo) | Should Be $true
    }
    It 'si el detalle no entra lo dice, y con su tecla se ve entero' {
        $v = $vista.Clone(); $v.Detalle = @{ a1 = @(1..40 | ForEach-Object { @{ t = "renglón $_"; s = 0 } }) }; $v.Acciones = @{ 'ui.tecla.detalle' = 'detalle' }
        $p = New-PantallaPrueba @('d', 'Fin', 'Enter', 'Esc') $catalogo.Textos 79 25; $a = @{ Catalogo = $catalogo; Sistema = @{ Simulado = $false }; Pantalla = $p; Salir = $false }
        (Show-Vista $a $v (New-Estado)).Accion | Should BeExactly 'volver'
        "$(Test-Muestra ($p.Cuadros[0] -join "`n") 'ui.aviso.hay_mas') $($p.Cuadros[0] -ccontains 'renglón 40') $($p.Cuadros[2] -ccontains 'renglón 40') $($p.Cola.Count)" | Should BeExactly 'True False True 0'
    }
    It 'al achicar la ventana avisa, solo deja volver, y al agrandarla sigue donde estaba' {
        $p = New-PantallaPrueba @() $catalogo.Textos 100 30; $m = $p.Medida
        foreach ($x in 'Abajo', 'Espacio', { $m.Alto = 10 }, 'Tamano', 'Abajo', 'Espacio', 'a', { $m.Alto = 30 }, 'Tamano', 'a') { $p.Cola.Enqueue($x) }
        $a = @{ Catalogo = $catalogo; Sistema = @{ Simulado = $false }; Pantalla = $p; Salir = $false }; $e = Show-Vista $a $vista (New-Estado)
        "$($e.Accion) $($e.Cursor) $($e.Eleccion -join ' ') $(Test-Muestra ($p.Salida -join "`n") 'ui.aviso.ventana_chica')" | Should BeExactly 'aplicar a2 a2 True'
    }
    It 'con teclas en cola las atiende todas y dibuja al final' {
        $p = New-PantallaPrueba (@('Abajo') * 9 + 'Espacio' + 'a') $catalogo.Textos 100 30; $cola = $p.Cola; $p.HayTecla = { $cola.Count -gt 0 }.GetNewClosure()
        $a = @{ Catalogo = $catalogo; Sistema = @{ Simulado = $false }; Pantalla = $p; Salir = $false }; $e = Show-Vista $a $vista (New-Estado)
        "$($e.Accion) $($e.Eleccion -join ' ') $($p.Cuadros.Count -lt 11)" | Should BeExactly 'aplicar b7 True'
    }
    It 'un dato con caracteres de control no llega a la consola' {
        $v = "a$([char]27)[2Jb`r`nc$([char]0x9B)d"
        (New-Linea $app 'ui.formato.elemento' @{ titulo = $v }).t -match '[\x00-\x1f\x7f-\x9f]' | Should Be $false
    }
}

Describe 'Grupos' {
    $c = New-CatalogoGrupos; $s = New-SistemaPrueba (New-Object OptimizerRebuild.RegistroSimulado); $s.Registro.Sembrar("HKU\$Sid\Software")
    $app = New-App $c $s (Open-Sesion $s) @{}; $v = New-VistaPrincipal $app
    # La lista empieza por el conjunto y los grupos; las acciones (la suelta y lo irreversible de cada grupo, P-46) van después
    function Get-Desde([string]$Fila) { $e = New-Estado; $e.Cursor = $Fila; $e }
    function Invoke-Pasos($Teclas, $Estado = (New-Estado), $A = $app, $De = $v) { foreach ($t in $Teclas) { $Estado = Get-Paso $A $Estado @{ nombre = $t; letra = '' } $De (Get-Lista $De $Estado 80) 10 }; $Estado }
    # Los renglones de las filas a la vista (sin encabezados): las opciones ya no tienen casilla (ADR 0024)
    function Get-Filas($Estado, $A = $app, $De = $v) {
        $q = Get-Cuadro $A $De $Estado 110 40; $i = @($De.Cabecera).Count + 2
        @(for ($k = 0; $k -lt $q.Alto; $k++) { $f = $q.Lista.Filas[$q.Estado.Tope + $k]; if ($f.id) { $q.Lineas[$i + $k].t } })
    }
    It 'empiezan plegados; derecha despliega, izquierda vuelve al grupo y pliega' {
        @(Get-Filas (New-Estado)).Count | Should Be 6
        $e = Invoke-Pasos 'Derecha' (Get-Desde 'grupo:g2'); "$($e.Cursor) $(@(Get-Filas $e).Count)" | Should BeExactly 'grupo:g2 10'
        $e = Invoke-Pasos 'Derecha', 'Abajo', 'Abajo' $e; $e.Cursor | Should BeExactly 'grupo:g2/g2.02'
        $e = Invoke-Pasos 'Derecha', 'Izquierda' $e; "$($e.Cursor) $($e.Abiertos.Count)" | Should BeExactly 'grupo:g2 1'
        $e = Invoke-Pasos 'Izquierda' $e; "$($e.Cursor) $($e.Abiertos.Count)" | Should BeExactly 'grupo:g2 0'
        $e = Invoke-Pasos 'Derecha', 'Izquierda' (Get-Desde 'opcion:suelta'); "$($e.Cursor) $($e.Abiertos.Count) $($e.Avisos.Count)" | Should BeExactly 'opcion:suelta 0 0'
    }
    It 'la marca dice nada, en parte o completo, y la fila cuenta marcadas y aplicadas con la alerta más grave' {
        $e = Invoke-Pasos 'Derecha', 'Abajo', 'Espacio' (Get-Desde 'grupo:g2'); $g = @(Get-Filas $e)[2]
        $g | Should Match '▼ \[Parte\] +Grupo 2 +!! NO SE DESHACE +1 de 4 elegidas, 0 aplicadas'
        $e = Invoke-Pasos 'Abajo', 'Abajo', 'Espacio', 'Abajo', 'Espacio' $e; @(Get-Filas $e)[2] | Should Match '▼ \[Sí\] +Grupo 2 .*3 de 4 elegidas'
        @(Get-Filas (New-Estado))[2] | Should Match '► \[No\] +Grupo 2 .*0 de 4 elegidas'
    }
    It 'el grupo entero no elige entre las que se excluyen, y lo avisa con sus nombres' {
        $e = Invoke-Pasos 'Espacio' (Get-Desde 'grupo:g2')
        "$($e.Eleccion -join ' ') $($e.Avisos[0].clave) $($e.Avisos[0].datos.opciones)" | Should BeExactly 'g2.03 ui.aviso.elegir Opción g2.01 | Opción g2.02'
        "$($e.Avisos[1].clave) $($e.Avisos[1].datos.n)" | Should BeExactly 'ui.aviso.sueltas 1' # la irreversible tampoco
        (Invoke-Pasos 'Espacio' $e).Eleccion.Count | Should Be 0
    }
    It 'una opción de un conjunto se ve marcada en los dos lugares y entra una sola vez en el plan' {
        $e = Invoke-Pasos 'Espacio', 'Derecha'; $f = @(Get-Filas $e)
        $f[0] | Should Match '\[Sí\] +Conjunto .*2 de 2 elegidas'; $f[1] | Should Match 'Opción g1.03 .*→  Hacer$'; $f[3] | Should Match '\[Parte\] +Grupo 1'; $f[4] | Should Match '\[Parte\] +Grupo 2'
        @((Get-PlanDe $app $e.Eleccion).orden).Count | Should Be 2
    }
    It 'lo irreversible se ve en la lista con marca y no solo color, también en la consola clásica (P-46)' {
        $f = @(Get-Filas (Invoke-Pasos 'Derecha' (Get-Desde 'grupo:g2')))
        # En el grupo desplegado y, sin desplegar nada, en las acciones
        $f[2] | Should Match '► |▼ '; @($f | Where-Object { $_ -match 'Opción g2\.04 +!! NO SE DESHACE' }).Count | Should Be 2
        @(Get-Filas (New-Estado) | Where-Object { $_ -match 'Opción g[12]\.04 +!! NO SE DESHACE' }).Count | Should Be 2
        @($f | Where-Object { $_ -match 'Opción g2\.03 +riesgo medio' }).Count | Should Be 1
        $t = (Get-Cuadro $app $v (New-Estado) 110 40).Lineas.t -join "`n"; $t.Contains('ocultas') | Should Be $false
        $app.Pantalla.Simbolos | Should Not Be $true # sin símbolos: la marca es de ASCII
    }
    It 'poner un grupo en Sí no marca lo irreversible: se marca solo, y el grupo lo dice (P-46)' {
        $e = Invoke-Pasos 'Espacio' (Get-Desde 'grupo:g2'); $e.Eleccion -ccontains 'g2.04' | Should Be $false
        $e = Invoke-Pasos 'Derecha', 'Abajo', 'Abajo', 'Abajo', 'Abajo', 'Espacio' $e; $e.Eleccion -ccontains 'g2.04' | Should Be $true
        # Otra vez el grupo: lo desmarca todo, también la irreversible
        (Invoke-Pasos 'Izquierda', 'Espacio' $e).Eleccion.Count | Should Be 0
        $d = @(Get-DetalleFila $app (New-FilaNodo $app @($app.Arbol.Temas[0].nodos)[-1]) | ForEach-Object { $_.t }) -join "`n"
        $d.Contains($c.Textos['ui.grupo.sueltas']) | Should Be $true
        $app.Eleccion.Count | Should Be 0 # nada viene en Sí de fábrica
    }
    It 'lo irreversible va arriba de todo, aparte, en el detalle y en la confirmación, y se confirma escribiendo la palabra (P-46)' {
        $s1 = New-SistemaPrueba (New-Object OptimizerRebuild.RegistroSimulado); $s1.Registro.Sembrar("HKU\$Sid\Software")
        $d = @(Get-DetalleCompleto $app (New-FilaOpcion $app 'g1.04') | ForEach-Object { $_.t })
        "$($d[1]) | $($d[2].Trim())" | Should BeExactly "$($c.Textos['ui.peligro.irreversible']) | $($c.Textos['ui.formato.elemento'] -replace '\{titulo\}', 'Cambio g1.04')"
        # La S de siempre no alcanza: ni escribe ni guarda respaldo
        $r = Invoke-Consola (@(Get-Marcar 'g1.04', 'suelta' $c) + 'ui.tecla.aplicar' + 'ui.tecla.confirmar' + 'Esc' + 'Esc') $s1 $c
        "$($s1.Registro.Escrituras) $(@(Get-RespaldoEnDisco $s1).Count) $(Test-Muestra $r.texto 'ui.pregunta.aplicar_peligro') $(Test-Muestra $r.texto 'ui.aviso.tecla')" | Should BeExactly '0 0 True True'
        $plan = @($r.app.Pantalla.Cuadros | Where-Object { $_[0].Contains($c.Textos['ui.titulo.plan']) })[0]
        $i = [array]::IndexOf($plan, (@($plan | Where-Object { $_.Contains($c.Textos['ui.peligro.irreversible']) })[0])); $i | Should BeLessThan 5 # arriba de todo
        # Escribiéndola, letra por letra y sin importar mayúsculas, se aplica
        $s1 = New-SistemaPrueba (New-Object OptimizerRebuild.RegistroSimulado); $s1.Registro.Sembrar("HKU\$Sid\Software"); $p = New-PantallaPrueba (@(Get-Marcar 'g1.04', 'suelta' $c) + 'ui.tecla.aplicar' + 's' + 'X' + 's' + 'i' + 'Enter' + 'Esc') $c.Textos
        $a = New-App $c $s1 (Open-Sesion $s1) $p; [void](Start-Consola $a)
        $e = @(Get-RespaldoEnDisco $s1)[0].entradas; @($e | ForEach-Object { "$($_.resultado) $($_.estrategia)" }) -join ' | ' | Should BeExactly 'aplicado restaurar_estado_previo | aplicado ninguna'
        ($p.Salida -join "`n").Contains(($c.Textos['ui.resultado.irreversible'] -replace '\{titulo\}.*$', '')) | Should Be $true
        # Lo irreversible aplicado se ve en los respaldos al abrir otra vez
        $r = Invoke-Consola @('ui.tecla.revertir', 'Esc') $s1 $c
        "$([bool]$r.app.Opciones.mostrar_irreversibles) $(Test-Muestra $r.texto 'ui.respaldo.solo_irreversible')" | Should BeExactly 'True False'
    }
    It 'lo reversible que borra datos (no_vuelve datos) tiene su aviso, no se marca con el grupo y pide la palabra (P-46, ADR 0022)' {
        # g1.03 pasa a ser Notas rápidas, con el mismo id; g2.03, un registro con riesgo alto, no borra datos
        $g = New-CatalogoGrupos; $id = ($g.Caracteristicas | Where-Object { $_.id -ceq 'g1.03' }).atomos[0]
        $x = [OptimizerRebuild.Json]::Copiar($catalogo.PorId['apx-f25e0b7d129a1008']); $x.id = $id; $g.PorId[$id] = $x; $g.Atomos = @($g.Atomos | ForEach-Object { if ($_.id -ceq $id) { $x } else { $_ } })
        $y = $g.PorId[($g.Caracteristicas | Where-Object { $_.id -ceq 'g2.03' }).atomos[0]]; $y.efectos.riesgo = 'alto'
        # Una aplicación se quita solo de la cuenta que abrió el programa
        $nuevo = { $x = New-Object OptimizerRebuild.RegistroSimulado; $x.Sembrar("HKU\$SidProceso\Software"); New-SistemaPrueba $x $SidProceso }
        $s1 = & $nuevo; $a = New-App $g $s1 (Open-Sesion $s1) @{}
        "$(Get-Peligro $a $y)|$((New-FilaOpcion $a 'g2.03').alerta)" | Should BeExactly "|$($g.Textos['ui.alerta.riesgo_alto'])"
        "$(Get-Peligro $a $x) $((New-FilaOpcion $a 'g1.03').alerta)" | Should BeExactly "borra_datos !! $($g.Textos['ui.alerta.borra_datos'])"
        $m = (Switch-Eleccion $a @() 'grupo' 'g1').Eleccion; $m -ccontains 'g1.03' -or $m -ccontains 'g1.04' | Should Be $false
        $d = @(Get-DetalleCompleto $a (New-FilaOpcion $a 'g1.03') | ForEach-Object { $_.t }); $d[1] | Should BeExactly $g.Textos['ui.peligro.borra_datos']
        $r = Invoke-Consola (@(Get-Recorrido $a 'g1.03') + $aplicar + 'Esc' + 'Esc') $s1 $g
        "$(@(Get-RespaldoEnDisco $s1).Count) $(Test-Muestra $r.texto 'ui.peligro.borra_datos') $(Test-Muestra $r.texto 'ui.pregunta.aplicar_peligro')" | Should BeExactly '0 True True'
        $r = Invoke-Consola (@(Get-Recorrido $a 'g1.03') + $aplicarPeligro + 'Esc') $s1 $g
        @(Get-RespaldoEnDisco $s1)[0].entradas[0].resultado | Should BeExactly 'aplicado'
        # Lo de siempre sigue con la S
        $s2 = & $nuevo
        $r = Invoke-Consola (@(Get-Recorrido $a 'suelta') + $aplicar + 'Esc') $s2 $g; "$(Test-Muestra $r.texto 'ui.peligro.borra_datos') $(@(Get-RespaldoEnDisco $s2).Count)" | Should BeExactly 'False 1'
    }
    It 'una aplicación con riesgo alto y sin no_vuelve ya no cuenta como que borra datos (ADR 0022)' {
        $x = [OptimizerRebuild.Json]::Copiar($catalogo.PorId['apx-f25e0b7d129a1008']); [void]$x.reversion.Remove('no_vuelve'); $x.efectos.riesgo = 'alto'
        $s1 = New-SistemaPrueba (New-RegistroCatalogo) $SidProceso; $a = New-App $catalogo $s1 (Open-Sesion $s1) @{}
        "[$(Get-Peligro $a $x)] $(Get-Gravedad $a @($x))" | Should BeExactly '[] 4' # riesgo_alto
    }
    It 'la directiva de Copilot (no_vuelve efecto) lleva su aviso en la lista, el detalle y la confirmación, y pide SI (ADR 0022)' {
        $s1 = New-SistemaPrueba (New-RegistroCatalogo) $SidProceso; $a = New-App $catalogo $s1 (Open-Sesion $s1) @{}
        @($catalogo.Atomos | Where-Object { (Get-Peligro $a $_) -ceq 'efecto_no_vuelve' } | ForEach-Object { $_.id }) -join ' ' | Should BeExactly 'reg-cab370b7ecf69f9b'
        $c = @($catalogo.Caracteristicas | Where-Object { $_.atomos -ccontains 'reg-cab370b7ecf69f9b' })[0]
        $f = New-FilaOpcion $a $c.id; $f.alerta | Should BeExactly (Get-TextoAlerta $a 'efecto_no_vuelve')
        $f.alerta.StartsWith($catalogo.Textos['ui.marca.peligro']) | Should Be $true
        $d = @(Get-DetalleCompleto $a $f | ForEach-Object { $_.t }); $d -ccontains $catalogo.Textos['ui.peligro.efecto_no_vuelve'] | Should Be $true
        $r = Invoke-Consola (@(Get-Recorrido $a @($c.id)) + $aplicar + 'Esc' + 'Esc') $s1
        "$(@(Get-RespaldoEnDisco $s1).Count) $(Test-Muestra $r.texto 'ui.peligro.efecto_no_vuelve') $(Test-Muestra $r.texto 'ui.pregunta.aplicar_peligro')" | Should BeExactly '0 True True'
    }
    It 'en el catálogo real, BORRA DATOS sale exactamente en seis: Recall, Notas rápidas, Reloj, Solitaire, nuevo Outlook y Power Automate (P-46)' {
        $s1 = New-SistemaPrueba (New-RegistroCatalogo) $SidProceso; $a = New-App $catalogo $s1 (Open-Sesion $s1) @{}; $seis = 'apx-624effdcc6876ed8', 'apx-84ce13dd781fdc42', 'apx-d7a48aaa4212d389', 'apx-f25e0b7d129a1008', 'apx-f3f199e09026d276', 'opt-a564e30697ca920f'
        @($catalogo.Atomos | Where-Object { (Get-Peligro $a $_) -ceq 'borra_datos' } | ForEach-Object { $_.id } | Sort-Object) -join ' ' | Should BeExactly ($seis -join ' ')
        # Y se ven: cada una con su alerta en la lista
        $alerta = Get-TextoAlerta $a 'borra_datos'
        $con = @($catalogo.Caracteristicas | Where-Object { $a.Arbol.Ven.Contains($_.id) -and (New-FilaOpcion $a $_.id).alerta -ceq $alerta } | ForEach-Object { $_.atomos } | Sort-Object)
        $con -join ' ' | Should BeExactly ($seis -join ' ')
    }
    It 'en la confirmación cada grupo sale una sola vez, aunque una dependencia cambie el orden' {
        $g = New-CatalogoGrupos; $id = @{}; foreach ($x in $g.Caracteristicas) { $id[$x.id] = $x.atomos[0] }
        $g.PorId[$id['g1.03']].relaciones.depende_de = @($id['g2.03'], $id['g2.01']) # g2.01 no se marcó: se agrega sola
        $s1 = New-SistemaPrueba (New-Object OptimizerRebuild.RegistroSimulado); $s1.Registro.Sembrar("HKU\$Sid\Software"); $p = New-PantallaPrueba @('Esc') $g.Textos 100 200
        $a = New-App $g $s1 (Open-Sesion $s1) $p; $a.Eleccion = 'g1.01', 'g1.03', 'g2.03'; Show-Plan $a; $l = $p.Cuadros[0]
        "$(@($l | Where-Object { $_ -match '^Grupo 1 \(2\)' }).Count) $(@($l | Where-Object { $_ -match '^Grupo 2 \(2\)' }).Count) $(@($l | Where-Object { $_ -match '^Grupo' }).Count)" | Should BeExactly '1 1 2'
        @($l | ForEach-Object { if ($_ -match '^(\d)\. ') { $Matches[1] } }) -join '' | Should BeExactly '1234'
    }
    It 'la confirmación va agrupada, se desplaza entera y no pierde ningún riesgo' {
        $g = New-CatalogoGrupos 12 5; $s1 = New-SistemaPrueba (New-Object OptimizerRebuild.RegistroSimulado); $s1.Registro.Sembrar("HKU\$Sid\Software")
        $p = New-PantallaPrueba (@(1..12 | ForEach-Object { Get-Marcar "grupo:g$_" $g }) + 'a' + @('AvPag') * 40 + 'Esc' + 'Esc') $g.Textos 100 30
        [void](Start-Consola (New-App $g $s1 (Open-Sesion $s1) $p)); $t = @($p.Cuadros | ForEach-Object { $_ }) -join "`n"
        foreach ($n in 1..12) { "$n $($t.Contains("Grupo $n (2)")) $($t.Contains("riesgo de g$n"))" | Should BeExactly "$n True True" }
        "$($t.Contains('12 cambios tienen algún riesgo')) $($s1.Registro.Escrituras)" | Should BeExactly 'True 0'
    }
}

Describe 'Textos por clave' {
    $fuentes = @(Get-ChildItem "$Repo\src\powershell" -Recurse -File | Where-Object { $_.Extension -in '.ps1', '.psm1' })
    $exactas = @{}; $prefijos = @{}
    foreach ($f in $fuentes) {
        $arbol = [Management.Automation.Language.Parser]::ParseFile($f.FullName, [ref]$null, [ref]$null)
        foreach ($x in $arbol.FindAll({ param($n) $n -is [Management.Automation.Language.StringConstantExpressionAst] -or $n -is [Management.Automation.Language.ExpandableStringExpressionAst] }, $true)) {
            $v = $x.Value; if ($v -cnotmatch '^(ui|error)\.[a-z_.$]') { continue }
            if ($x -is [Management.Automation.Language.ExpandableStringExpressionAst] -or $v.EndsWith('.')) { $prefijos[$v.Split('$')[0]] = 1 } else { $exactas[$v] = 1 }
        }
    }
    It 'toda clave que usa el código existe en español' { @($exactas.Keys | Where-Object { -not $catalogo.Textos.ContainsKey($_) }) -join ', ' | Should BeExactly '' }
    It 'no sobra ninguna clave ui.*' {
        $sobran = @($catalogo.Textos.Keys | Where-Object { $_ -clike 'ui.*' -and -not $exactas[$_] } | Where-Object { $k = $_; -not @($prefijos.Keys | Where-Object { $k.StartsWith($_) }).Count })
        $sobran -join ', ' | Should BeExactly ''
    }
    It 'solo la pantalla y el aviso de arranque escriben directo en la consola' {
        $mal = @()
        foreach ($f in $fuentes) {
            $arbol = [Management.Automation.Language.Parser]::ParseFile($f.FullName, [ref]$null, [ref]$null)
            foreach ($x in $arbol.FindAll({ param($n) ($n -is [Management.Automation.Language.CommandAst] -and $n.GetCommandName() -match '^(Write-(Host|Output|Warning|Error|Verbose|Information)|Out-.*|echo)$') -or ($n -is [Management.Automation.Language.InvokeMemberExpressionAst] -and "$($n.Member)" -match '^(Write(Line)?|Renglon)$') }, $true)) {
                $m = $x.Parent; while ($m -and $m -isnot [Management.Automation.Language.FunctionDefinitionAst]) { $m = $m.Parent }
                if (-not $m -or 'New-Pantalla', 'Stop-SinMotor' -cnotcontains $m.Name -and $f.Name -cne 'elevacion.ps1') { $mal += "$($f.Name):$($x.Extent.StartLineNumber)" }
            }
        }
        $mal -join ', ' | Should BeExactly ''
    }
    It 'las teclas son distintas entre sí' { $t = @($catalogo.Textos.Keys | Where-Object { $_ -clike 'ui.tecla.*' } | ForEach-Object { $catalogo.Textos[$_] }); @($t | Select-Object -Unique).Count | Should Be $t.Count }
}

Describe 'Simulación' {
    It 'no le pide nada que escriba al registro ni al disco de verdad' {
        $real = New-SistemaPrueba (New-RegistroCatalogo); $antes = $real.Registro.Volcado(); $s = ConvertTo-Simulado $real $catalogo.Atomos
        [object]::ReferenceEquals($s.Registro, $real.Registro) -or [object]::ReferenceEquals($s.Disco, $real.Disco) | Should Be $false
        $real.Registro.Pasos.CortarEn = 1 # cualquier escritura en el "verdadero" cortaría el programa
        foreach ($a in $catalogo.Atomos) { $o = Get-ObjetivoResuelto $a $Sid; "$($a.id) $((Get-Lectura $s $a $o).deteccion)" | Should BeExactly "$($a.id) $((Get-Lectura $real $a $o).deteccion)" }
        $r = Invoke-Consola ($todas + $aplicarPeligro + $revertir + 'Esc') $s
        Test-Muestra $r.texto 'ui.resultado.revertido' | Should Be $true
        "$($real.Registro.Escrituras) $($real.Registro.Pasos.Cuenta)" | Should BeExactly '0 0'
        $real.Registro.Volcado() | Should BeExactly $antes
    }
}

Describe 'Arranque' {
    function New-ArranquePrueba([bool]$Admin, $Bloqueo = 'tomado', $Elevar = { $true }) {
        $mio = $Sid; $llamadas = New-Object Collections.ArrayList; $h = @{ llamadas = $llamadas }
        $nuevo = ${function:New-SistemaPrueba}; $registro = ${function:New-RegistroCatalogo} # una clausura no ve las funciones de la prueba
        $h.a = @{ EsAdministrador = { $Admin }.GetNewClosure(); Sid = { $mio }.GetNewClosure()
            Elevar = { param($s) [void]$h.llamadas.Add("elevar $s"); & $Elevar }.GetNewClosure()
            Bloqueo = { [void]$h.llamadas.Add('bloqueo'); @{ estado = $Bloqueo } }.GetNewClosure()
            Sistema = { param($c, $s) [void]$llamadas.Add("sistema $s"); & $nuevo (& $registro) $s }.GetNewClosure() }
        $h
    }
    function Invoke-Arranque($H, [string]$Argumento, [bool]$Simular, $Teclas = @('Esc'), [bool]$Consola = $true) {
        $c = $catalogo.Clone(); $c.Textos = Get-Marcado $catalogo.Textos; $p = New-PantallaPrueba $Teclas $c.Textos; $p.EsConsola = { $Consola }.GetNewClosure()
        $codigo = Start-Optimizador $c $p $H.a $Argumento $Simular
        if ($p.Abierta) { throw 'la pantalla quedó abierta' }
        @{ codigo = $codigo; pausas = $p.Pausas; texto = ($p.Salida -join "`n"); llamadas = ($H.llamadas -join ', ') }
    }
    It 'sin una consola donde leer teclas lo dice y sale con 1, sin pedir permiso ni esperar' {
        foreach ($simula in $true, $false) {
            $r = Invoke-Arranque (New-ArranquePrueba $false) '' $simula @() $false
            "$($r.codigo) $($r.llamadas) $($r.pausas) $(Test-Muestra $r.texto 'ui.bloqueo.sin_consola') $(Get-Suelto $r.texto)" | Should BeExactly '1  0 True '
        }
    }
    It 'sin administrador guarda el SID, pide permiso y no hace nada más' {
        $r = Invoke-Arranque (New-ArranquePrueba $false) '' $false
        "$($r.codigo) $($r.llamadas)" | Should BeExactly "0 elevar $Sid"
    }
    It 'si la persona rechaza el permiso, sale con un mensaje claro' {
        $r = Invoke-Arranque (New-ArranquePrueba $false 'tomado' { $false }) '' $false
        "$($r.codigo) $(Test-Muestra $r.texto 'ui.elevacion.rechazada') $(Get-Suelto $r.texto)" | Should BeExactly '1 True '
    }
    It 'no vuelve a pedir permiso si la ventana elevada no lo tiene' {
        $r = Invoke-Arranque (New-ArranquePrueba $false) $Sid $false
        "$($r.codigo) $($r.llamadas) $(Test-Muestra $r.texto 'ui.elevacion.sin_permiso')" | Should BeExactly '1  True'
    }
    It 'con administrador usa el SID que recibió, después de tomar el bloqueo' {
        $r = Invoke-Arranque (New-ArranquePrueba $true) $Sid $false
        "$($r.codigo) $($r.llamadas)" | Should BeExactly "0 bloqueo, sistema $Sid"
    }
    It 'con otra sesión abierta, o el bloqueo de otra cuenta, no sigue' {
        foreach ($x in @('ocupado', 'ui.bloqueo.otra_sesion'), @('denegado', 'ui.bloqueo.mutex')) {
            $r = Invoke-Arranque (New-ArranquePrueba $true $x[0]) $Sid $false
            "$($r.codigo) $($r.llamadas) $(Test-Muestra $r.texto $x[1])" | Should BeExactly '1 bloqueo True'
        }
    }
    It 'la simulación no pide permiso ni toma el bloqueo' {
        $r = Invoke-Arranque (New-ArranquePrueba $false) '' $true
        "$($r.codigo) $($r.llamadas)" | Should BeExactly "0 sistema $Sid"
    }
    It 'en Server Core avisa y no aplica' {
        $h = New-ArranquePrueba $true; $base = $h.a.Sistema; $h.a.Sistema = { param($c, $s) $x = & $base $c $s; $x.Entorno.instalacion = 'Server Core'; $h.s = $x; $x }.GetNewClosure()
        $r = Invoke-Arranque $h $Sid $false (@('Enter') + @(Get-Marcar $colores[0]) + $aplicar)
        "$(Test-Muestra $r.texto 'ui.bloqueo.server_core') $($h.s.Registro.Escrituras)" | Should BeExactly 'True 0'
    }
    It 'un error inesperado se muestra y devuelve 1' {
        $h = New-ArranquePrueba $true; $h.a.Sistema = { throw 'detalle de prueba' }; $r = Invoke-Arranque $h $Sid $false
        "$($r.codigo) $($r.texto -match 'detalle de prueba') $(Get-Suelto $r.texto)" | Should BeExactly '1 True '
    }
    It 'el lanzador guarda el SID y lo pasa, y no escribe nada por su cuenta' {
        $t = [IO.File]::ReadAllText("$Repo\src\powershell\interfaz\elevacion.ps1")
        $t -match '-UsuarioDestinoSid \$sid' | Should Be $true
        [IO.File]::ReadAllText("$Repo\src\powershell\Optimizador.ps1") -match 'Set-Item|New-Item|Remove-Item|Set-Content|Out-File|reg\.exe' | Should Be $false
    }
}

Describe 'Equipo, solo lecturas' {
    It 'detecta el entorno con todos los datos' {
        $e = Get-Entorno $catalogo.Familias
        foreach ($k in 'edition_id', 'build', 'arquitectura', 'instalacion') { [bool]$e[$k] | Should Be $true }
        'x64', 'arm64' -ccontains $e.arquitectura | Should Be $true
    }
    It 'solo acepta como usuario destino un SID con perfil en el equipo' {
        $yo = Get-SidProceso
        if ($yo -cne 'S-1-5-18') { (Get-UsuarioDestino $yo).sid | Should BeExactly $yo }
        $null -eq (Get-UsuarioDestino 'S-1-5-21-1-2-3-999999') | Should Be $true
        $null -eq (Get-UsuarioDestino "$yo\..\x") | Should Be $true
        $null -eq (Get-UsuarioDestino 'HKLM') | Should Be $true
    }
    It 'el bloqueo: uno solo a la vez, y el que dejó un programa muerto se toma' {
        $nombre = 'Local\OptimizerRebuild-Prueba-' + [guid]::NewGuid(); $b = Enter-Bloqueo $nombre
        $b.estado | Should BeExactly 'tomado'
        $otro = [powershell]::Create(); [void]$otro.AddScript('param($ruta, $n) Import-Module $ruta -DisableNameChecking; (Enter-Bloqueo $n).estado').AddArgument("$Repo\src\powershell\OptimizerRebuild.psm1").AddArgument($nombre)
        "$($otro.Invoke())" | Should BeExactly 'ocupado'
        Exit-Bloqueo $b
        # Otro hilo lo toma y termina sin soltarlo
        "$($otro.Invoke())" | Should BeExactly 'tomado'; $otro.Runspace.Dispose(); $otro.Dispose()
        $b = Enter-Bloqueo $nombre; $b.estado | Should BeExactly 'tomado'; Exit-Bloqueo $b
    }
}
