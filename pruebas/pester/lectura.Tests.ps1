# La lectura independiente (ADR 0016, M2-01) y los demás hallazgos de la revisión T-010. Un registro en memoria hace
# de copia privada, la que ve el motor, y otro de Windows. Lo único real son lecturas.
. ([IO.Path]::Combine($PSScriptRoot, 'comun.ps1'))
. ([IO.Path]::Combine($PSScriptRoot, 'comun-consola.ps1'))

$tres = @($colores | ForEach-Object { $c = $_; ($catalogo.Caracteristicas | Where-Object { $_.id -ceq $c }).atomos } | ForEach-Object { $catalogo.PorId[$_] })
function New-RegistroVacio { $r = New-Object OptimizerRebuild.RegistroSimulado; $r.Sembrar("HKU\$Sid\Software"); $r }
# Con las claves de los tres ya creadas: así cada cambio es una sola escritura, sea cual sea su posición en el catálogo
function New-RegistroTres { $r = New-RegistroCatalogo; foreach ($a in $tres) { $o = Resolve-Objetivo $a $Sid; $r.Sembrar("$(Get-RaizRegistro $o)\$($o.ruta)") }; $r }
function New-LecturaRota { @{ Valores = { throw 'sin servicio' }; Dato = { throw 'sin servicio' } } }
function Get-Resumen($Entradas) { @($Entradas | ForEach-Object { "$($_.resultado) $($_.error.codigo)".Trim() }) -join ', ' }
function Get-Revertibles($Sistema) { @(@(Get-RespaldoEnDisco $Sistema) | ForEach-Object { $_.entradas } | Where-Object { Test-Revertible $_ }).Count }

Describe 'Lectura independiente' {
    It 'al aplicar, si el cambio no llega a Windows frena y la entrada se puede revertir' {
        foreach ($x in @('difiere', 'PROTEGIDO'), @('imposible', 'ACCESO_DENEGADO')) {
            $s = New-SistemaPrueba (New-RegistroTres); $se = Open-Sesion $s
            $s.Afuera = $(if ($x[0] -ceq 'difiere') { New-LecturaDe (New-RegistroTres) } else { New-LecturaRota })
            $r = Invoke-Aplicar $s $se $tres; $d = @(Get-RespaldoEnDisco $s)[0]
            "$($d.estado): $(Get-Resumen $d.entradas); $($r.sin_confirmar.como) $($s.Registro.Escrituras) $(Get-Revertibles $s)" | Should BeExactly "incompleto: fallido $($x[1]), omitido ERROR_INTERNO, omitido ERROR_INTERNO; $($x[0]) 1 1"
            $d.entradas[0].error.mensaje -match '^Lectura independiente' -and $d.entradas[0].error.mensaje -ceq $d.entradas[2].error.mensaje | Should Be $true
            @(Get-MalEnGuardados $s).Count | Should Be 0
        }
    }
    It 'aplicar afuera y revertir adentro no pierde la entrada, y desde afuera se revierte todo' {
        $s = New-SistemaPrueba (New-RegistroCatalogo); $se = Open-Sesion $s; $inicial = $s.Registro.Volcado(); $windows = $s.Registro
        [void](Invoke-Aplicar $s $se $tres); $aplicado = $windows.Volcado(); $id = $se.Respaldos[0].Doc.id
        # Adentro, la copia privada arranca igual que Windows, o ya está como antes de aplicar
        foreach ($copia in 'igual', 'como antes') {
            $s.Registro = New-RegistroCatalogo
            if ($copia -ceq 'igual') { $otro = New-SistemaPrueba $s.Registro; [void](Invoke-Aplicar $otro (Open-Sesion $otro) $tres) }
            $s.Afuera = New-LecturaDe $windows
            $r = Invoke-Revertir $s $se @(@{ id = $id })
            "$copia $(Get-Resumen @($r.intentos | ForEach-Object { $_.intento })); $($r.sin_confirmar.como) $(Get-Revertibles $s)" | Should BeExactly "$copia fallido PROTEGIDO; difiere 3"
            $windows.Volcado() | Should BeExactly $aplicado
        }
        $s.Registro = $windows; $s.Afuera = New-LecturaDe $windows; $se = Open-Sesion $s
        $r = Invoke-Revertir $s $se @(@{ id = $id })
        "$(Get-Resumen @($r.intentos | ForEach-Object { $_.intento })) $(Get-Revertibles $s)" | Should BeExactly 'revertido, revertido, revertido 0'
        $windows.Volcado() | Should BeExactly $inicial
        @(Get-MalEnGuardados $s).Count | Should Be 0
    }
    It 'una clave que el motor borró y Windows conserva no cuenta como revertida' {
        $a = $tres[0]; $s = New-SistemaPrueba (New-RegistroVacio); $se = Open-Sesion $s; [void](Invoke-Aplicar $s $se @($a))
        # Windows ya no tiene el valor, pero sí la clave
        $w = New-RegistroVacio; $w.Sembrar("HKU\$Sid\$($a.objetivo.ruta)"); $s.Afuera = New-LecturaDe $w
        $r = Invoke-Revertir $s $se @(@{ id = $se.Respaldos[0].Doc.id })
        "$(Get-Resumen @($r.intentos[0].intento)) $($r.sin_confirmar.como) $(Get-Revertibles $s)" | Should BeExactly 'fallido PROTEGIDO difiere 1'
    }
    It 'las claves que quedaron de otra reversión siguen anotadas si el borrado no llega a Windows' {
        $s = New-SistemaPrueba (New-RegistroVacio); $se = Open-Sesion $s; $k = "HKU\$Sid\$($tres[0].objetivo.ruta)"
        [void](Invoke-Aplicar $s $se @($tres[0])); $viejo = $se.Respaldos[0].Doc.id
        $s.Registro.SembrarValor($k, 'ajeno', 4, '01000000'); [void](Invoke-Revertir $s $se @(@{ id = $viejo })); [void]$s.Registro.QuitarValor($k, 'ajeno')
        $otra = $orden | ForEach-Object { $c = $_; ($catalogo.Caracteristicas | Where-Object { $_.id -ceq $c }).atomos } | ForEach-Object { $catalogo.PorId[$_] } | Where-Object { $_.objetivo.ruta -cne $tres[0].objetivo.ruta } | Select-Object -First 1
        [void](Invoke-Aplicar $s $se @($otra)); $nuevo = $se.Respaldos[0].Doc.id
        # Windows coincide en todo, salvo en que esa clave sigue estando
        $bien = New-LecturaDe $s.Registro; $fija = "$Sid\$($tres[0].objetivo.ruta)"
        $s.Afuera = @{ Dato = $bien.Dato; Valores = { param($o, $ruta) if ($ruta -ceq $fija) { @{ codigo = 0; nombres = @(); tipos = @() } } else { & $bien.Valores $o $ruta } }.GetNewClosure() }
        $r = Invoke-Revertir $s $se @(@{ id = $nuevo }); $r.intentos[0].intento.resultado | Should BeExactly 'revertido'
        $queda = @(Get-RespaldoEnDisco $s | Where-Object { $_.id -ceq $viejo })[0].entradas[0]
        "$($r.sin_confirmar.como) $((Get-UltimoIntento $queda).claves_restantes.Count -gt 0)" | Should BeExactly 'difiere True'
    }
    It 'al abrir, si las lecturas difieren o no hay otra lectura, no aplica ni revierte y dice cómo abrirlo' {
        foreach ($x in @('igual', ''), @('difiere', 'ui.bloqueo.lectura_distinta'), @('imposible', 'ui.bloqueo.lectura_imposible')) {
            $s = New-SistemaPrueba (New-RegistroCatalogo); [void](Invoke-Aplicar $s (Open-Sesion $s) @($tres[0])); $antes = $s.Registro.Escrituras
            if ($x[0] -ceq 'difiere') { $s.Afuera = New-LecturaDe (New-RegistroCatalogo) } elseif ($x[0] -ceq 'imposible') { $s.Afuera = New-LecturaRota }
            $c = $catalogo.Clone(); $c.Textos = Get-Marcado $catalogo.Textos
            $teclas = @(Get-Marcar $colores[1]) + 'ui.tecla.aplicar' + 'ui.tecla.confirmar' + 'Enter' + 'ui.tecla.revertir' + 'Enter' + 'Esc' + 'Esc' + 'Esc'
            if ($x[1]) { $teclas = @('Enter') + $teclas }
            $p = New-PantallaPrueba $teclas $c.Textos; $mio = $s; $uno = $Sid
            $a = @{ EsAdministrador = { $true }; Sid = { $uno }.GetNewClosure(); Bloqueo = { @{ estado = 'tomado' } }; Sistema = { param($c, $s) $mio }.GetNewClosure() }
            Start-Optimizador $c $p $a $Sid $false | Should Be 0
            $t = $p.Salida -join "`n"; Get-Suelto $t | Should BeExactly ''
            "$($x[0]) $($s.Registro.Escrituras -gt $antes)" | Should BeExactly "$($x[0]) $(-not $x[1])"
            foreach ($k in 'ui.bloqueo.lectura_distinta', 'ui.bloqueo.lectura_imposible') { "$k $(Test-Muestra $t $k)" | Should BeExactly "$k $($k -ceq $x[1])" }
        }
    }
    It 'una clave que el motor no puede leer deja sola a esa opción, sin bloquear el resto' {
        $s = New-SistemaPrueba (New-RegistroCatalogo); $a = $tres[2]; $s.Registro.Fallar("HKU\$Sid\$($a.objetivo.ruta)", 'ilegible')
        $null -eq (Get-LecturaInicial $s $catalogo.Atomos) | Should Be $true
        (New-App $catalogo $s (Open-Sesion $s) @{}).Detecciones[$a.id] | Should BeExactly 'desconocido'
    }
    It 'con -Simular solo avisa, y se puede seguir' {
        foreach ($distinta in $true, $false) {
            $s = New-SistemaPrueba (New-RegistroCatalogo); if ($distinta) { $s.Afuera = New-LecturaDe (New-RegistroVacio) }
            $r = Invoke-Consola (@(Get-Marcar $colores) + $aplicar) (ConvertTo-Simulado $s $catalogo.Atomos)
            "$(Test-Muestra $r.texto 'ui.simulacion.dudosa') $(Test-Muestra $r.texto 'ui.resultado.aplicado')" | Should BeExactly "$distinta True"
            Get-Suelto $r.texto | Should BeExactly ''
        }
    }
    It 'si falla después de abrir, la consola lo dice y no deja seguir' {
        $s = New-SistemaPrueba (New-RegistroTres); $s.Afuera = New-LecturaDe (New-RegistroTres)
        $r = Invoke-Consola (@(Get-Marcar $colores) + $aplicar + @(Get-Marcar $colores[0]) + 'ui.tecla.aplicar' + 'Enter' + 'ui.tecla.revertir' + 'Enter') $s
        foreach ($k in 'ui.resultado.sin_confirmar', 'ui.bloqueo.lectura_distinta', 'error.protegido') { "$k $(Test-Muestra $r.texto $k)" | Should BeExactly "$k True" }
        "$($s.Registro.Escrituras) $(Test-Muestra $r.texto 'ui.resultado.como_revertir') $(Get-Suelto $r.texto)" | Should BeExactly '1 False '
    }
    # Lo que devolvió StdRegProv en la VM para cada crudo. ? es que no se comparan los datos
    It 'compara lo que WMI muestra de cada tipo' {
        foreach ($x in @(1, '', ''), @(1, '31003200', '12'), @(1, '3100320000003300', '12'), @(1, '310032', '1'), @(2, '310000', '1'), @(2, '2500540045004d00500025000000', '?'), @(4, '0100', '?'), @(4, '01000080', '2147483649'),
            @(11, '01', '?'), @(11, 'ffffffffffffffff', '18446744073709551615'), @(7, '0000', ''), @(7, '610000006200000000000000', '?'), @(7, '61000000620000000000', "a`0b"), @(7, '6100', '?'), @(3, '00ff10', '00ff10'), @(0, '0102', '?'), @(305419896, 'aabb', '?')) {
            $v = ConvertTo-Visible @{ tipo = $x[0]; datos = $x[1] }; if ($null -eq $v) { $v = '?' }
            "$($x[0]) $($x[1]) $v" | Should BeExactly "$($x[0]) $($x[1]) $($x[2])"
        }
        (ConvertTo-Visible @{ tipo = 1; datos = '00d80000' })[0] -eq [char]0xD800 | Should Be $true
    }
    It 'un tipo, un dato o una clave distintos son una diferencia' {
        $o = @{ destino = 'usuario'; colmena = 'HKU'; sid = $Sid; ruta = 'Software\P'; vista = '64'; nombre = 'v' }; $k = "HKU\$Sid\Software\P"
        $a = New-RegistroVacio; $a.SembrarValor($k, 'v', 4, '01000000'); $c = Get-Captura $a 'establecer_valor' $o
        foreach ($x in @(4, '01000000', ''), @(4, '02000000', 'difiere'), @(3, '01000000', 'difiere'), @(0, '', 'difiere'), @($null, '', 'difiere')) {
            $w = New-RegistroVacio; if ($null -ne $x[0]) { $w.SembrarValor($k, 'V', $x[0], $x[1]) }
            "$($x[0]) $($x[1]) $((Test-Afuera (New-LecturaDe $w) $o $c).como)" | Should BeExactly "$($x[0]) $($x[1]) $($x[2])"
        }
    }
    It 'la lectura real de WMI coincide con la del motor en HKLM, de los seis tipos, y cuenta los errores como errores' {
        $w = New-LecturaWindows; $reg = New-Object OptimizerRebuild.RegistroWindows; $vistos = @{}
        foreach ($x in @('SOFTWARE\Microsoft\Windows NT\CurrentVersion', 'EditionID'), @('SOFTWARE\Microsoft\Windows NT\CurrentVersion', 'DigitalProductId'), @('SOFTWARE\Microsoft\Windows NT\CurrentVersion', 'InstallTime'),
            @('SOFTWARE\Microsoft\Windows NT\CurrentVersion', 'UBR'), @('SOFTWARE\Microsoft\Windows\CurrentVersion', 'DevicePath'), @('SYSTEM\CurrentControlSet\Control\Session Manager', 'BootExecute'),
            @('SOFTWARE\Microsoft\Windows NT\CurrentVersion', 'no-existe'), @('SOFTWARE\no-existe', 'v')) {
            $o = @{ destino = 'maquina'; colmena = 'HKLM'; ruta = $x[0]; nombre = $x[1]; vista = '64' }; $c = Get-Captura $reg 'establecer_valor' $o
            if ($c.valor_existia) { $vistos[$c.crudo.tipo] = 1 }
            "$($x[1]) $((Test-Afuera $w $o $c).detalle)" | Should BeExactly "$($x[1]) "
        }
        $vistos.Count | Should Be 6
        $o = @{ destino = 'maquina'; colmena = 'HKLM'; ruta = 'SECURITY'; nombre = 'v'; vista = '64' }
        if (-not (Test-Administrador)) { (Test-Afuera $w $o @{ clave_existia = $false; valor_existia = $false }).como | Should BeExactly 'imposible' }
    }
}

Describe 'Revisión T-010, parte 2' {
    It 'M2-03: la confirmación muestra el riesgo y la advertencia de cada cambio, y se puede desplazar' {
        $s = New-SistemaPrueba (New-RegistroCatalogo)
        $p = New-PantallaPrueba @('Esc', 'Esc') $catalogo.Textos 3000 3000; $app = New-App $catalogo $s (Open-Sesion $s) $p; $app.Opciones.mostrar_irreversibles = $true; Update-Estado $app
        # Los que se pueden elegir: las aplicaciones de la cuenta se ocultan si el programa se abrió con otra (ADR 0021)
        $con = @($catalogo.Atomos | Where-Object { -not $app.Motivos[$_.id] -and ($catalogo.Textos.ContainsKey("atomo.$($_.id).riesgo") -or $catalogo.Textos.ContainsKey("atomo.$($_.id).advertencia")) })
        $con.Count -ge 5 | Should Be $true
        $todo = Get-Todo $app; foreach ($ids in $todo.Marcadas, $todo.Faltan) { $app.Eleccion = $ids; Show-Plan $app }
        $t = $p.Cuadros[0] + $p.Cuadros[1] -join "`n"
        foreach ($a in $con) { foreach ($k in 'riesgo', 'advertencia') { $c = "atomo.$($a.id).$k"; if ($catalogo.Textos.ContainsKey($c)) { "$c $($t.Contains($catalogo.Textos[$c]))" | Should BeExactly "$c True" } } }
        # En la ventana más chica, con todo marcado, se llega al final y la pregunta sigue a la vista
        $p = New-PantallaPrueba @('Fin', 'Esc') $catalogo.Textos 60 20; $app.Pantalla = $p; $app.Eleccion = $todo.Marcadas; Show-Plan $app
        $pregunta = (Get-Texto $catalogo.Textos 'ui.pie.cancelar')
        foreach ($c in $p.Cuadros) { "$($c.Count) $(($c -join "`n").Contains($pregunta))" | Should BeExactly '20 True' }
        $p.Cuadros[0] -join "`n" -ceq ($p.Cuadros[1] -join "`n") | Should Be $false
    }
    It 'un riesgo o advertencia que comparten varios cambios de una opción sale una sola vez' {
        $s = New-SistemaPrueba (New-RegistroCatalogo); $p = New-PantallaPrueba @() $catalogo.Textos 3000 400; $app = New-App $catalogo $s (Open-Sesion $s) $p; $n = 0
        foreach ($x in $app.Arbol.Visibles) {
            $t = @{}; $veces = 0
            foreach ($y in $app.PorCaracteristica[$x].atomos) { foreach ($l in Get-AvisosCambio $app $catalogo.PorId[$y]) { $t[$l.t] = 1; $veces++ } }
            if ($veces -eq $t.Count) { continue }
            $n++; $p.Cuadros.Clear(); $p.Cola.Enqueue('Esc'); $app.Eleccion = @($x); Show-Plan $app
            # En el panel de un ajuste, el aviso dice de qué valor es («Con <valor>: …», P-62)
            $con = Get-ValorDescrito $app $x; $panel = @(Get-DetalleOpcion $app (New-FilaOpcion $app $x) | ForEach-Object { $_.t })
            foreach ($k in $t.Keys) {
                $enPanel = $k; if ($con) { $enPanel = Get-Texto $catalogo.Textos 'ui.detalle.con_valor' @{ valor = $con; texto = $k } }
                "$x $(@($p.Cuadros[0] | Where-Object { $_.Trim() -ceq $k }).Count) $(@($panel | Where-Object { $_.Trim() -ceq $enPanel }).Count)" | Should BeExactly "$x 1 1"
            }
        }
        $n -gt 0 | Should Be $true
    }
    It 'M2-03: también dice que no se puede deshacer' {
        $s = New-SistemaPrueba (New-RegistroCatalogo); $app = New-App $catalogo $s (Open-Sesion $s) @{}
        foreach ($x in @('irreversible', 'ui.opcion.irreversible'), @('desconocida', 'ui.opcion.reversion_desconocida')) {
            $a = [OptimizerRebuild.Json]::Copiar($tres[0]); $a.reversion.reversibilidad = $x[0]
            @(Get-AvisosCambio $app $a)[0].t | Should BeExactly $catalogo.Textos[$x[1]]
        }
    }
    It 'M2-04: al revertir otro respaldo no se pisa uno que se volvió ilegible, y se avisa' {
        $s = New-SistemaPrueba (New-RegistroVacio); $se = Open-Sesion $s; $k = "HKU\$Sid\$($tres[0].objetivo.ruta)"
        [void](Invoke-Aplicar $s $se @($tres[0])); $viejo = $se.Respaldos[0]
        $s.Registro.SembrarValor($k, 'ajeno', 4, '01000000'); [void](Invoke-Revertir $s $se @(@{ id = $viejo.Doc.id }))
        $otra = @($catalogo.Atomos | Where-Object { $_.tipo -ceq 'registro' -and $_.objetivo.ruta -cne $tres[0].objetivo.ruta })[0]; [void](Invoke-Aplicar $s $se @($otra)); $nuevo = $se.Respaldos[0].Doc.id
        $s.Disco.SembrarArchivo("$($viejo.Carpeta)\respaldo.json", $Estricto.GetBytes('{"de":"otro"}')); [void]$s.Registro.QuitarValor($k, 'ajeno')
        $r = Invoke-Revertir $s $se @(@{ id = $nuevo })
        "$($r.intentos[0].intento.resultado) $($r.avisos[0].clave) $($se.Respaldos.Count)" | Should BeExactly 'revertido ui.respaldo.ilegible 1'
        $Estricto.GetString($s.Disco.Ver("$($viejo.Carpeta)\respaldo.json")) | Should BeExactly '{"de":"otro"}'
    }
    It 'M2-07: antes de pisar un valor ajeno dice cuál se pierde y cuál vuelve' {
        $a = $catalogo.PorId['reg-5b2f19fafab8081a']; $s = New-SistemaPrueba (New-RegistroCatalogo); $mio = $Sid
        $s.Registro.SembrarValor("HKU\$Sid\$($a.objetivo.ruta)", $a.objetivo.nombre, 4, '07000000')
        $otro = { $s.Registro.SembrarValor("HKU\$mio\$($a.objetivo.ruta)", $a.objetivo.nombre, 4, '39300000') }.GetNewClosure()
        $p = New-PantallaPrueba (@(Get-Marcar 'apariencia.oscuro-aplicaciones') + $aplicar + $otro + $revertir + 'Esc') $catalogo.Textos
        [void](Start-Consola (New-App $catalogo $s (Open-Sesion $s) $p))
        ($p.Salida -join "`n").Contains((Get-Texto $catalogo.Textos 'ui.plan.cambio' @{ antes = '12345'; despues = '7' })) | Should Be $true
    }
    It 'M2-08: si el disco guarda otra cosa de la que se escribió, no se cambia nada' {
        $s = New-SistemaPrueba (New-RegistroCatalogo); $antes = $s.Registro.Volcado(); $s.Disco.Altera = $true
        $r = Invoke-Aplicar $s (Open-Sesion $s) $tres
        "$($r.causa) $($r.datos.clave) $($s.Registro.Escrituras) $(@($s.Disco.Contenido() | Where-Object { $_ -notmatch '\\$' }).Count)" | Should BeExactly 'bloqueo error.respaldo_no_disponible 0 0'
        $s.Registro.Volcado() | Should BeExactly $antes
    }
}
