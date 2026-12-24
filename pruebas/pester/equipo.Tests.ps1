# SPDX-License-Identifier: GPL-3.0-or-later
# Servicios y tareas programadas (ADR 0019), además de los vectores: cortes, simulación, la marca de inicio diferido y la
# pantalla. Todo en memoria; lo real se prueba en la VM. Pester 3.4 ("Should Be", sin guion).
. ([IO.Path]::Combine($PSScriptRoot, 'comun.ps1'))
. ([IO.Path]::Combine($PSScriptRoot, 'comun-consola.ps1'))

function New-Servicio([string]$Nombre, [string]$Valor, [bool]$PorUsuario = $false) {
    $a = [OptimizerRebuild.Json]::Copiar(@($catalogo.Atomos | Where-Object { $_.tipo -ceq 'servicio' })[0])
    $a.objetivo.nombre = $Nombre; $a.objetivo.por_usuario = $PorUsuario; $a.valor = $Valor; $a.relaciones.depende_de = @(); $a.relaciones.conflictos = @()
    $a.id = 'svc-' + [OptimizerRebuild.Texto]::Sha256($Estricto.GetBytes("$Nombre$Valor$PorUsuario")).Substring(0, 16); $a
}
$tarea = @($catalogo.Atomos | Where-Object { $_.tipo -ceq 'tarea_programada' })[0]; $deRegistro = $catalogo.PorId['reg-5b2f19fafab8081a']
# Uno de cada tipo. El servicio pasa a automático retrasado, que son dos escrituras
$mezcla = @($deRegistro, (New-Servicio 'Medidor' 'automatico_retrasado'), (New-Servicio 'Copias' 'deshabilitado' $true), $tarea)
function New-Mezcla {
    $e = New-Object OptimizerRebuild.EquipoSimulado; $e.SembrarServicio('Medidor', 3, $false, $true, 'servicio'); $e.SembrarServicio('Copias', 2, $true, $false, 'plantilla')
    $e.SembrarTarea($tarea.objetivo.carpeta + $tarea.objetivo.nombre, $true); New-SistemaPrueba (New-RegistroCatalogo) $Sid $e
}
function Get-Todo2($S) { $S.Registro.Volcado() + "`n--`n" + $S.Equipo.Volcado() }

Describe 'Servicios y tareas' {
    It 'si Windows acepta el inicio y rechaza la marca de inicio diferido, el servicio queda como estaba (B-01)' {
        $s = New-Mezcla; $s.Equipo.Fallar('Medidor', 'sin_marca'); $antes = Get-Todo2 $s; $se = Open-Sesion $s; $a = $mezcla[1]
        [void](Invoke-Aplicar $s $se @($a)); $e = @(@(Get-RespaldoEnDisco $s)[0].entradas | Where-Object { $_.id_atomo -ceq $a.id })[0]
        "$($e.resultado) $($e.error.codigo) $((Get-Todo2 $s) -ceq $antes)" | Should BeExactly 'fallido ACCESO_DENEGADO True'
        # Revertir sin confirmar no culpa a la persona: no hay nada que reponer
        $r = Invoke-Revertir $s $se @(@{ id = $se.Respaldos[0].Doc.id }); @($r.intentos | Where-Object { $_.intento.error.codigo -ceq 'MODIFICADO_DESPUES' }).Count | Should Be 0
        Get-Todo2 $s | Should BeExactly $antes
    }
    It 'si el servicio o la tarea dejan de existir justo antes de escribir, se omite con OBJETIVO_INEXISTENTE (B-02)' {
        foreach ($x in @(@($mezcla[1], 'Medidor'), @($tarea, ($tarea.objetivo.carpeta + $tarea.objetivo.nombre)))) {
            $s = New-Mezcla; $s.Equipo.Fallar($x[1], 'desaparece'); $se = Open-Sesion $s; [void](Invoke-Aplicar $s $se @($x[0]))
            $e = @(@(Get-RespaldoEnDisco $s)[0].entradas | Where-Object { $_.id_atomo -ceq $x[0].id })[0]
            # Se llegó a escribir: no lo frenó la relectura
            "$($e.resultado) $($e.error.codigo) $($s.Equipo.Escrituras)" | Should BeExactly 'omitido OBJETIVO_INEXISTENTE 1'
        }
        foreach ($c in 2, 3, 1060) { (New-ErrorEquipo 'f' $c).codigo | Should BeExactly 'OBJETIVO_INEXISTENTE' }
        (New-ErrorEquipo 'f' 5).codigo | Should BeExactly 'ACCESO_DENEGADO'
    }
    It 'un corte en cualquier paso de aplicar se puede revertir entero, y nunca se cambia nada sin respaldo' {
        $s = New-Mezcla; $se = Open-Sesion $s; $s.Disco.Pasos.Revivir(); [void](Invoke-Aplicar $s $se $mezcla); $pasos = $s.Disco.Pasos.Cuenta; $mal = @()
        @($s.Disco.Pasos.Nombres | Where-Object { $_ -ceq 'equipo:escrito' }).Count | Should Be 4
        for ($n = 1; $n -le $pasos; $n++) {
            $s = New-Mezcla; $se = Open-Sesion $s; $antes = Get-Todo2 $s; $s.Disco.Pasos.Revivir(); $s.Disco.Pasos.CortarEn = $n
            try { [void](Invoke-Aplicar $s $se $mezcla) } catch { $null = $_ }
            $s.Disco.Pasos.Revivir(); $cambio = (Get-Todo2 $s) -cne $antes; $se = Open-Sesion $s
            if ($cambio -and -not $se.Respaldos.Count) { $mal += "$n sin respaldo"; continue }
            if (-not $se.Respaldos.Count) { continue }
            $sel = @(@{ id = $se.Respaldos[0].Doc.id }); $r = Invoke-Revertir $s $se $sel
            # Cortado entre el inicio y la marca, el servicio no está ni como antes ni como quedó: hay que confirmarlo
            if (@($r.intentos | Where-Object { $_.intento.error.codigo -ceq 'MODIFICADO_DESPUES' }).Count) { [void](Invoke-Revertir $s $se $sel $true) }
            if ((Get-Todo2 $s) -cne $antes) { $mal += "$n no vuelve" }
            $mal += @(Get-MalEnGuardados $s)
        }
        $mal -join ', ' | Should BeExactly ''; $pasos -gt 15 | Should Be $true
    }
    It 'un corte en cualquier paso de revertir se termina al repetirlo' {
        $s = New-Mezcla; $inicial = Get-Todo2 $s; $se = Open-Sesion $s; [void](Invoke-Aplicar $s $se $mezcla); $s.Disco.Pasos.Revivir(); [void](Invoke-Revertir $s $se @(@{ id = $se.Respaldos[0].Doc.id })); $pasos = $s.Disco.Pasos.Cuenta; $mal = @()
        Get-Todo2 $s | Should BeExactly $inicial
        for ($n = 1; $n -le $pasos; $n++) {
            $s = New-Mezcla; $se = Open-Sesion $s; [void](Invoke-Aplicar $s $se $mezcla); $sel = @(@{ id = $se.Respaldos[0].Doc.id }); $s.Disco.Pasos.Revivir(); $s.Disco.Pasos.CortarEn = $n
            try { [void](Invoke-Revertir $s $se $sel) } catch { $null = $_ }
            $s.Disco.Pasos.Revivir(); $se = Open-Sesion $s; [void](Invoke-Revertir $s $se $sel $true)
            if ((Get-Todo2 $s) -cne $inicial) { $mal += "$n" }
        }
        $mal -join ', ' | Should BeExactly ''
    }
    It 'el respaldo lleva la versión 1.2.0 solo si tiene servicios o tareas' {
        foreach ($x in @(@($deRegistro), '1.0.0'), @(@($tarea), '1.2.0'), @($mezcla, '1.2.0')) {
            $s = New-Mezcla; $se = Open-Sesion $s; [void](Invoke-Aplicar $s $se $x[0]); @(Get-RespaldoEnDisco $s)[0].version_esquema | Should BeExactly $x[1]
        }
    }
    It 'la marca de inicio diferido no se escribe si ya está como debe' {
        foreach ($x in @('automatico', 3, $false, 1), @('automatico', 3, $true, 2), @('automatico_retrasado', 4, $true, 1), @('manual', 2, $true, 1), @('deshabilitado', 2, $false, 1)) {
            $s = New-Mezcla; $s.Equipo.SembrarServicio('Medidor', $x[1], $x[2], $false, 'servicio'); $antes = $s.Equipo.Volcado(); $se = Open-Sesion $s
            [void](Invoke-Aplicar $s $se @(New-Servicio 'Medidor' $x[0])); "$x $($s.Equipo.Escrituras)" | Should BeExactly "$x $($x[3])"
            [void](Invoke-Revertir $s $se @(@{ id = $se.Respaldos[0].Doc.id })); $s.Equipo.Volcado() | Should BeExactly $antes
        }
    }
    It 'la simulación copia lo que hay y no escribe en el equipo' {
        $real = New-Mezcla; $real.Equipo.SembrarServicio('Ajeno', 3, $false, $false, 'controlador'); $real.Equipo.Fallar('Copias', 'ilegible'); $antes = $real.Equipo.Volcado()
        $de = $mezcla + @((New-Servicio 'NoEsta' 'manual'), (New-Servicio 'Ajeno' 'deshabilitado')); $s = ConvertTo-Simulado $real $de
        foreach ($a in $de) { $o = Get-ObjetivoResuelto $a $Sid; "$($a.id) $((Get-Lectura $s $a $o).deteccion)" | Should BeExactly "$($a.id) $((Get-Lectura $real $a $o).deteccion)" }
        [void](Invoke-Aplicar $s (Open-Sesion $s) $de); $s.Equipo.Escrituras | Should Be 3; $real.Equipo.Escrituras | Should Be 0; $real.Equipo.Volcado() | Should BeExactly $antes
    }
    It 'una plantilla que no llegó al registro de Windows no se da por hecha' {
        $a = New-Servicio 'Copias' 'deshabilitado' $true; $k = 'HKLM\SYSTEM\CurrentControlSet\Services\Copias'
        foreach ($x in @('04000000', 'aplicado', ''), @('02000000', 'fallido', 'PROTEGIDO')) {
            $s = New-Mezcla; $se = Open-Sesion $s; $s.Simulado = $false; $s.Registro.SembrarValor($k, 'Start', 4, '04000000'); $w = $s.Registro.Copiar(); $w.SembrarValor($k, 'Start', 4, $x[0]); $s.Afuera = New-LecturaDe $w
            $r = Invoke-Aplicar $s $se @($a); $e = $r.respaldo.Doc.entradas[0]; "$($e.resultado) $($e.error.codigo) $([bool]$r.sin_confirmar)" | Should BeExactly "$($x[1]) $($x[2]) $($x[1] -ceq 'fallido')"
        }
    }
    It 'la pantalla aplica y revierte servicios y tareas, y dice cómo están y cómo quedan' {
        $con = @($catalogo.Caracteristicas | Where-Object { @($_.atomos | Where-Object { 'servicio', 'tarea_programada' -ccontains $catalogo.PorId[$_].tipo }).Count })
        $con.Count -gt 5 | Should Be $true; $s = New-SistemaPrueba (New-RegistroCatalogo); $antes = $s.Equipo.Volcado(); $de = @(Get-Marcar @($con | ForEach-Object { $_.id }))
        $r = Invoke-Consola ($de + $aplicar) $s; $s.Equipo.Volcado() | Should Not BeExactly $antes; Get-Suelto $r.texto | Should BeExactly ''
        foreach ($k in 'ui.objetivo.servicio', 'ui.objetivo.tarea', 'ui.tarea.habilitada', 'ui.tarea.deshabilitada', 'ui.inicio.automatico', 'ui.inicio.deshabilitado') { "$k $(Test-Muestra $r.texto $k)" | Should BeExactly "$k True" }
        $r = Invoke-Consola $revertir $s; $s.Equipo.Volcado() | Should BeExactly $antes; Get-Suelto $r.texto | Should BeExactly ''
        Test-Muestra $r.texto 'ui.revertir.vuelve' | Should Be $true
    }
    It 'la pantalla aplica y revierte aplicaciones, características y el comando, y dice sobre qué y cómo quedan' {
        # La persona abrió el programa con su cuenta: si no, las aplicaciones de la cuenta se ocultan (ADR 0021)
        $nuevos = 'appx', 'caracteristica_opcional', 'capacidad', 'comando'
        $s = New-SistemaPrueba (New-RegistroCatalogo) $SidProceso; $app = New-App $catalogo $s (Open-Sesion $s) @{}
        # Lo irreversible también se ve (P-46), pero acá se prueba la vuelta: queda afuera
        $con = @($catalogo.Caracteristicas | Where-Object { $app.Arbol.Visibles -contains $_.id -and -not @($_.atomos | Where-Object { $nuevos -cnotcontains $catalogo.PorId[$_].tipo -or $catalogo.PorId[$_].reversion.reversibilidad -cne 'reversible' }).Count })
        @($con | ForEach-Object { $_.atomos } | ForEach-Object { $catalogo.PorId[$_].tipo } | Sort-Object -Unique) -join ',' | Should BeExactly 'appx,caracteristica_opcional,comando'
        $antes = $s.Equipo.Volcado(); $de = @(Get-Recorrido $app @($con | ForEach-Object { $_.id }))
        # Entre ellas van las que borran datos: se confirma escribiendo la palabra
        $r = Invoke-Consola ($de + $aplicarPeligro) $s; $s.Equipo.Volcado() | Should Not BeExactly $antes; Get-Suelto $r.texto | Should BeExactly ''
        foreach ($k in 'ui.peligro.borra_datos', 'ui.objetivo.app_usuario', 'ui.objetivo.caracteristica', 'ui.objetivo.comando') { "$k $(Test-Muestra $r.texto $k)" | Should BeExactly "$k True" }
        $r = Invoke-Consola $revertir $s; $s.Equipo.Volcado() | Should BeExactly $antes; Get-Suelto $r.texto | Should BeExactly ''
        foreach ($k in 'ui.revertir.vuelve', 'ui.app.estado', 'ui.comando.valor') { "$k $(Test-Muestra $r.texto $k)" | Should BeExactly "$k True" }
    }
    It 'lo irreversible de aplicaciones y capacidades se ve, pide escribir SI y se aplica en el equipo simulado (P-46)' {
        $nuevos = 'appx', 'caracteristica_opcional', 'capacidad', 'comando'
        $s = New-SistemaPrueba (New-RegistroCatalogo) $SidProceso; $app = New-App $catalogo $s (Open-Sesion $s) @{}
        $irr = @($catalogo.Caracteristicas | Where-Object { $app.Arbol.Visibles -contains $_.id -and @($_.atomos | Where-Object { $nuevos -ccontains $catalogo.PorId[$_].tipo -and $catalogo.PorId[$_].reversion.reversibilidad -ceq 'irreversible' }).Count })
        @($irr | ForEach-Object { $_.atomos } | ForEach-Object { $catalogo.PorId[$_].tipo } | Sort-Object -Unique) -join ',' | Should BeExactly 'appx,capacidad'
        $uno = @(@($irr | Where-Object { $catalogo.PorId[$_.atomos[0]].tipo -ceq 'appx' })[0], @($irr | Where-Object { $catalogo.PorId[$_.atomos[0]].tipo -ceq 'capacidad' })[0])
        $de = @(Get-Recorrido $app @($uno | ForEach-Object { $_.id })); $antes = $s.Equipo.Volcado()
        # Con la S de siempre no pasa nada
        $r = Invoke-Consola ($de + $aplicar + 'Esc' + 'Esc') $s; "$($s.Equipo.Volcado() -ceq $antes) $(Test-Muestra $r.texto 'ui.peligro.irreversible')" | Should BeExactly 'True True'
        $r = Invoke-Consola ($de + $aplicarPeligro + 'Esc') $s; $s.Equipo.Volcado() | Should Not BeExactly $antes
        @(@(Get-RespaldoEnDisco $s)[0].entradas | ForEach-Object { "$($_.resultado) $($_.estrategia)" } | Sort-Object -Unique) -join ',' | Should BeExactly 'aplicado ninguna'
    }
    It 'una app que pierde su copia después de armar la lista se confirma como irreversible, escribiendo SI (M-01 del cierre de la 0.3)' {
        $s = New-SistemaPrueba (New-RegistroCatalogo) $SidProceso; $app = New-App $catalogo $s (Open-Sesion $s) @{}
        $x = $catalogo.PorId['apx-b3ba00f9595ae829']; $c = @($catalogo.Caracteristicas | Where-Object { $_.atomos -ccontains $x.id })[0]
        "$(Get-Peligro $app $x)|$($app.Arbol.Visibles -contains $c.id)" | Should BeExactly '|True'
        # La copia de la imagen desaparece con la lista ya armada, antes de apretar A
        $quita = { $s.Equipo.SembrarApp($x.objetivo.nombre, $true, $false) }.GetNewClosure(); $de = @(Get-Recorrido $app @($c.id))
        $r = Invoke-Consola ($de + $quita + $aplicar + 'Esc' + 'Esc') $s
        "$(@(Get-RespaldoEnDisco $s).Count) $(Test-Muestra $r.texto 'ui.peligro.irreversible') $(Test-Muestra $r.texto 'ui.pregunta.aplicar_peligro')" | Should BeExactly '0 True True'
        $r = Invoke-Consola ($de + $aplicarPeligro + 'Esc') $s
        @(@(Get-RespaldoEnDisco $s)[0].entradas | ForEach-Object { "$($_.resultado) $($_.estrategia)" }) -join ',' | Should BeExactly 'aplicado ninguna'
    }
    It 'si la copia desaparece mientras se lee la confirmación, con la S no se quita: MODIFICADO_ANTES (B-01 de T-018-parte-1)' {
        $s = New-SistemaPrueba (New-RegistroCatalogo) $SidProceso; $app = New-App $catalogo $s (Open-Sesion $s) @{}
        $x = $catalogo.PorId['apx-b3ba00f9595ae829']; $c = @($catalogo.Caracteristicas | Where-Object { $_.atomos -ccontains $x.id })[0]
        $quita = { $s.Equipo.SembrarApp($x.objetivo.nombre, $true, $false) }.GetNewClosure()
        $r = Invoke-Consola (@(Get-Recorrido $app @($c.id)) + 'ui.tecla.aplicar' + $quita + 'ui.tecla.confirmar' + 'Enter' + 'Esc') $s
        $e = @(@(Get-RespaldoEnDisco $s)[0].entradas | ForEach-Object { "$($_.resultado) $($_.error.codigo)" }) -join ','
        "$e $($s.Equipo.App($x.objetivo.nombre, $SidProceso).Instalado)" | Should BeExactly 'omitido MODIFICADO_ANTES True'
    }
    It 'quitar Noticias de la cuenta y para las cuentas nuevas en el mismo plan: las dos arriba como que no se deshacen, y quedan sin reversión (ADR 0022, medido en la VM)' {
        $s = New-SistemaPrueba (New-RegistroCatalogo) $SidProceso; $app = New-App $catalogo $s (Open-Sesion $s) @{}
        $ids = 'apx-b3ba00f9595ae829', 'apx-1101c01e46e0aae3'; $cs = @($catalogo.Caracteristicas | Where-Object { $_.atomos -ccontains $ids[0] -or $_.atomos -ccontains $ids[1] } | ForEach-Object { $_.id })
        # La confirmación entera, en una pantalla alta que guarda cada cuadro
        $cuadros = New-Object Collections.ArrayList
        $p = @{ EsConsola = { $true }; Pausa = {}; Vaciar = {}; HayTecla = { $false }; Abrir = {}; Cerrar = {}; Escribir = {}; Tamano = { @{ Ancho = 110; Alto = 300 } }
            Dibujar = { param($l) [void]$cuadros.Add(@($l | ForEach-Object { ([string]$_.t).Trim() })) }.GetNewClosure(); LeerTecla = { @{ nombre = 'Esc'; letra = '' } }; Cancelo = { $false } }
        $v = New-App $catalogo $s (Open-Sesion $s) $p; $v.Eleccion = $cs; Show-Plan $v; $c = @($cuadros[0]); $t = $catalogo.Textos
        # Arriba, aparte: las dos
        $i = [array]::IndexOf($c, $t['ui.peligro.irreversible']); $i -ge 0 | Should Be $true
        @($c[($i + 1)..($i + 2)] | ForEach-Object { $_ -replace '^·\s*', '' }) -join '|' | Should BeExactly (@($ids | ForEach-Object { Format-Titulo $v $_ }) -join '|')
        # En la lista de cambios, las dos con su aviso y contadas en el resumen (B-01 de T-018-parte-4)
        @($c | Where-Object { $_ -ceq $t['ui.opcion.irreversible'] }).Count | Should Be 2
        $c -ccontains ($t['ui.plan.con_riesgo'].formas.other -replace '\{n\}', '2') | Should Be $true
        $r = Invoke-Consola (@(Get-Recorrido $app $cs) + $aplicarPeligro + 'Esc') $s
        @(@(Get-RespaldoEnDisco $s)[0].entradas | ForEach-Object { "$($_.resultado) $($_.estrategia)" }) -join ',' | Should BeExactly 'aplicado ninguna,aplicado ninguna'
        $e = $s.Equipo.App('Microsoft.BingNews', $SidProceso); "$($e.Instalado) $($e.Aprovisionado)" | Should BeExactly 'False False'
        # Con aplicaciones, el respaldo dice el contrato con que se escribió (ADR 0022)
        @(Get-RespaldoEnDisco $s)[0].version_esquema | Should BeExactly '1.4.0'
    }
    It 'si sacarla de la imagen queda omitida en el mismo plan, quitarla de la cuenta sigue siendo reversible (ADR 0022, B-01 de T-018-parte-3)' {
        $s = New-SistemaPrueba (New-RegistroCatalogo) $SidProceso
        # z es otra aplicación que no se puede leer: queda omitida, y la desaprovisionar, que depende de ella, también
        $z = $catalogo.PorId['apx-d7a48aaa4212d389']; $s.Equipo.Fallar($z.objetivo.nombre, 'ilegible')
        $d = [OptimizerRebuild.Json]::Copiar($catalogo.PorId['apx-1101c01e46e0aae3']); $d.relaciones = @{ depende_de = @($z.id) }
        [void](Invoke-Aplicar $s (Open-Sesion $s) @($z, $catalogo.PorId['apx-b3ba00f9595ae829'], $d) { } { $false } @{ mostrar_irreversibles = $true })
        @(@(Get-RespaldoEnDisco $s)[0].entradas | ForEach-Object { "$($_.resultado) $($_.estrategia) $($_.error.codigo)".Trim() }) -join ',' |
            Should BeExactly 'omitido restaurar_estado_previo CAPTURA_IMPOSIBLE,aplicado restaurar_estado_previo,omitido ninguna DEPENDENCIA_FALLIDA'
    }
    It 'una aplicación que no está ni instalada ni aprovisionada sale aplicada, y la directiva de Copilot se ofrece igual (ADR 0022)' {
        $s = New-SistemaPrueba (New-RegistroCatalogo) $SidProceso; $s.Equipo.SembrarApp('Microsoft.BingNews', $false, $false); $app = New-App $catalogo $s (Open-Sesion $s) @{}
        "$($app.Detecciones['apx-b3ba00f9595ae829']) $($app.Detecciones['apx-1101c01e46e0aae3'])" | Should BeExactly 'aplicado aplicado'
        $c = @($catalogo.Caracteristicas | Where-Object { $_.atomos -ccontains 'reg-cab370b7ecf69f9b' })[0]; $app.Arbol.Ven.Contains($c.id) | Should Be $true
    }
    It 'lo que no existe en el equipo no se ofrece, y el detalle lo dice' {
        $s = New-SistemaPrueba (New-RegistroCatalogo) $Sid (New-Object OptimizerRebuild.EquipoSimulado); $app = New-App $catalogo $s (Open-Sesion $s) @{}
        # Un comando no es algo que pueda faltar: se queda afuera (en este equipo vacío no se puede leer)
        # Una aplicación que no está tampoco: es aplicado (ADR 0022)
        $existe = { param($Id) 'registro', 'comando', 'appx' -ccontains $catalogo.PorId[$Id].tipo }
        $solo = @($catalogo.Caracteristicas | Where-Object { -not @($_.atomos | Where-Object { & $existe $_ }).Count }); $solo.Count -gt 0 | Should Be $true
        foreach ($c in $solo) { "$($c.id) $($app.Arbol.Visibles -contains $c.id)" | Should BeExactly "$($c.id) False" }
        # Lo irreversible y las aplicaciones de otra cuenta se ocultan antes por eso; lo demás, porque no está
        foreach ($a in $catalogo.Atomos) {
            if (& $existe $a.id) { continue }
            "$($a.id) $($app.Detecciones[$a.id])" | Should BeExactly "$($a.id) no_aplicable"
            if ('IRREVERSIBLE', 'USUARIO_DESTINO' -cnotcontains $app.Motivos[$a.id]) { "$($a.id) $($app.Motivos[$a.id])" | Should BeExactly "$($a.id) NO_APLICABLE" }
        }
    }

    It 'un comando sin consulta que sale con 0 queda aplicado (B-02 de T-017-parte-2)' {
        $s = New-SistemaPrueba (New-RegistroCatalogo); $s.Equipo.SembrarComando('cmd-sin-consulta', '1', '0')
        $o = @{ interprete = 'powershell' }
        $e = @{ tipo = 'comando'; accion = 'ejecutar'; id_atomo = 'cmd-sin-consulta'; valor = 'exit 0'; objetivo_resuelto = $o; estado_previo = @{} }
        $r = Invoke-CambioPaquete $s $e @{ id = 'cmd-sin-consulta'; deteccion = @{} }
        $r.resultado | Should Be 'aplicado'
        $s.Equipo.Fallar('cmd-sin-consulta', 'codigo_salida')
        $r = Invoke-CambioPaquete $s $e @{ id = 'cmd-sin-consulta'; deteccion = @{} }
        "$($r.resultado) $($r.error.codigo)" | Should Be 'fallido COMANDO_FALLIDO'
    }

    It 'la imagen se lee sin cuenta: null y no "" (desaprovisionar, VM 20261222-120709)' {
        $eq = New-Object OptimizerRebuild.EquipoSimulado; $eq.CuentaEstricta = $true; $eq.SembrarApp('Ejemplo.Imagen', $true, $true)
        $c = Get-CapturaPaquete $eq 'appx' @{ nombre = 'Ejemplo.Imagen'; ambito = 'imagen' } $null
        "$($c.instalado) $($c.aprovisionado)" | Should Be 'True True'
        $null -eq (Get-CapturaPaquete $eq 'appx' @{ nombre = 'Ejemplo.Imagen'; ambito = 'usuario'; sid = '' } $null) | Should Be $true
    }
    It 'como Windows, la imagen lista la app de otra cuenta, y al simular eso no pasa a la cuenta (ADR 0024)' {
        $eq = New-Object OptimizerRebuild.EquipoSimulado; $eq.SembrarApp('Ejemplo.Otra', $false, $true, $true, $false)
        $img = @{ nombre = 'Ejemplo.Otra'; ambito = 'imagen' }; $cta = @{ nombre = 'Ejemplo.Otra'; ambito = 'usuario'; sid = $SidProceso }
        $i = Get-CapturaPaquete $eq 'appx' $img $null; $u = Get-CapturaPaquete $eq 'appx' $cta $null
        "$($i.instalado) $($u.instalado) $($u.aprovisionado)" | Should BeExactly 'True False True'
        # -Simular copia lo leído del equipo real átomo por átomo, en cualquier orden
        foreach ($orden in @($img, $cta), @($cta, $img)) {
            $s = New-Object OptimizerRebuild.EquipoSimulado
            foreach ($o in $orden) { Set-PaqueteSembrado $s 'appx' $o (Get-CapturaPaquete $eq 'appx' $o $null) $null }
            "$((Get-CapturaPaquete $s 'appx' $img $null).instalado) $((Get-CapturaPaquete $s 'appx' $cta $null).instalado)" | Should BeExactly 'True False'
        }
    }
}
