# La consola, manejada por teclado simulado, y el arranque. Nada de acá escribe en el equipo: lo que lee
# de verdad es el entorno y la lista de perfiles.
. ([IO.Path]::Combine($PSScriptRoot, 'comun.ps1'))

$catalogo = Open-Catalogo "$Repo\catalogo"
# Marcas que no pueden salir de otro lado: todo lo que no quede entre ellas es un texto suelto en el código
$abre = [string][char]0x27E6; $cierra = [string][char]0x27E7
function Get-Marcado($Textos) {
    $r = New-Object 'Collections.Generic.Dictionary[string,object]' ([StringComparer]::Ordinal)
    foreach ($k in $Textos.Keys) {
        $t = $Textos[$k]
        if ($t -is [string]) { $r[$k] = $abre + $t + $cierra; continue }
        $f = @{}; foreach ($x in $t.formas.Keys) { $f[$x] = $abre + $t.formas[$x] + $cierra }; $r[$k] = @{ variable = $t.variable; formas = $f }
    }
    , $r
}
# Teclas: lo que se escribe, en orden. Un bloque hace algo por fuera y no cuenta como respuesta
function New-PantallaPrueba($Teclas, $Textos) {
    $p = @{ Ancho = 100; Salida = New-Object Collections.ArrayList; Cola = New-Object Collections.Queue (, [object[]]@($Teclas)); Cancela = $false }
    $p.Escribir = { param($texto, $color) [void]$p.Salida.Add($texto) }.GetNewClosure()
    $p.Leer = {
        while ($p.Cola.Count) {
            $x = $p.Cola.Dequeue()
            if ($x -is [scriptblock]) { [void](& $x); continue }
            if ($Textos.ContainsKey([string]$x)) { return $Textos[[string]$x] }
            return [string]$x
        }
    }.GetNewClosure()
    $p.Cancelo = { $p.Cancela }.GetNewClosure(); $p.Trabajando = { param($si) }
    $p
}
# Solo lo que tienen los átomos del catálogo: sus claves, con un valor distinto del que escribe
function New-RegistroCatalogo {
    $r = New-Object OptimizerRebuild.RegistroSimulado; $r.Sembrar("HKU\$Sid\Software"); $n = 0
    foreach ($a in $catalogo.Atomos) { $n++; if ($n % 2) { $r.SembrarValor("HKU\$Sid\$($a.objetivo.ruta)", $a.objetivo.nombre, 4, '07000000') } }
    $r
}
function Invoke-Consola($Teclas, $Sistema, $Catalogo1 = $catalogo, $Sesion) {
    $c = $Catalogo1.Clone(); $c.Textos = Get-Marcado $Catalogo1.Textos
    if (-not $Sesion) { $Sesion = Open-Sesion $Sistema }
    $p = New-PantallaPrueba $Teclas $c.Textos; $app = New-App $c $Sistema $Sesion $p
    [void](Start-Consola $app)
    @{ app = $app; texto = ($p.Salida -join "`n"); quedan = $p.Cola.Count }
}
# Lo que queda después de sacar, de adentro hacia afuera, todo lo que salió de una clave
function Get-Suelto([string]$Texto) {
    do { $antes = $Texto; $Texto = [regex]::Replace($Texto, "$abre[^$abre$cierra]*$cierra", '') } while ($Texto -cne $antes)
    $Texto.Trim()
}
function Test-Muestra([string]$Texto, [string]$Clave) {
    $formas = @($catalogo.Textos[$Clave]); if ($formas[0] -isnot [string]) { $formas = @($formas[0].formas.Values) }
    foreach ($t in $formas) {
        # La pantalla corta en renglones: se compara con cualquier espacio
        $faltan = @([regex]::Split($t, '\{[a-z_]+\}') | Where-Object { $_.Trim() } | Where-Object { $Texto -notmatch ([regex]::Escape($_.Trim()) -replace '(\\ )+', '\s+') })
        if (-not $faltan.Count) { return $true }
    }
    $false
}
$todas = @(1, '1 2 3 4 5 6', 'ui.tecla.volver', 2, '1 2 3 4 5', 'ui.tecla.volver', 3, '1 2 3 4 5 6', 'ui.tecla.volver', 4, '1 2 3', 'ui.tecla.volver', 5, '1 2 3', 'ui.tecla.volver')
$aplicar = 'ui.tecla.aplicar', 'ui.tecla.si'
$revertir = 'ui.tecla.revertir', 'ui.tecla.todos', 'ui.tecla.todos', 'ui.tecla.si'

Describe 'Consola' {
    It 'recorre todo con 0 textos sueltos: elegir, plan, aplicar y revertir' {
        $s = New-SistemaPrueba (New-RegistroCatalogo); $inicial = $s.Registro.Volcado()
        $r = Invoke-Consola ($todas + $aplicar + 1 + 'ui.tecla.volver' + $revertir + 'ui.tecla.revertir' + 'x9' + '1 99' + 'ui.tecla.salir') $s
        Get-Suelto $r.texto | Should BeExactly ''
        $r.quedan | Should Be 0
        foreach ($k in 'ui.resultado.aplicado', 'ui.resultado.revertido', 'ui.plan.cambio', 'ui.revertir.vuelve', 'ui.aviso.choque', 'ui.simulacion.aviso', 'ui.aviso.no_entendido') { "$k $(Test-Muestra $r.texto $k)" | Should BeExactly "$k True" }
        $s.Registro.Volcado() | Should BeExactly $inicial
        @(Get-MalEnGuardados $s).Count | Should Be 0
        @(Get-RespaldoEnDisco $s)[0].entradas.Count | Should Be 25
    }
    It 'si se elige una opción que choca con otra, la anterior se desmarca y se avisa' {
        $s = New-SistemaPrueba (New-RegistroCatalogo); $r = Invoke-Consola @(3, 2, 3, 'ui.tecla.volver') $s
        $r.app.Eleccion -join ' ' | Should BeExactly 'barra.busqueda-oculta'
        Test-Muestra $r.texto 'ui.aviso.choque' | Should Be $true
        $r = Invoke-Consola @(3, 3, 2, 2, 'ui.tecla.volver') $s
        $r.app.Eleccion.Count | Should Be 0
    }
    It 'si no se confirma, no se cambia nada y no queda respaldo' {
        foreach ($respuesta in '', 'no', 'ui.tecla.salir') {
            $s = New-SistemaPrueba (New-RegistroCatalogo); $r = Invoke-Consola @(4, 1, 'ui.tecla.volver', 'ui.tecla.aplicar', $respuesta) $s
            "$(Test-Muestra $r.texto 'ui.aviso.nada_cambiado') $($s.Registro.Escrituras) $(@(Get-RespaldoEnDisco $s).Count)" | Should BeExactly 'True 0 0'
        }
    }
    It 'sin nada elegido, sin respaldos o sin entrada, avisa y no se cae' {
        $r = Invoke-Consola @('', 'ui.tecla.aplicar', 'ui.tecla.revertir', 'cualquiera') (New-SistemaPrueba (New-RegistroCatalogo))
        foreach ($k in 'ui.aviso.nada_elegido', 'ui.aviso.nada_para_revertir', 'ui.aviso.no_entendido') { "$k $(Test-Muestra $r.texto $k)" | Should BeExactly "$k True" }
        Get-Suelto $r.texto | Should BeExactly ''
    }
    It 'lo modificado después se pregunta aparte' {
        $s = New-SistemaPrueba (New-RegistroCatalogo); $a = $catalogo.PorId['reg-5b2f19fafab8081a']; $inicial = $s.Registro.Volcado()
        $mio = $Sid; $otro = { $s.Registro.SembrarValor("HKU\$mio\$($a.objetivo.ruta)", $a.objetivo.nombre, 4, '09000000') }.GetNewClosure()
        $r = Invoke-Consola (@(4, '1 2 3', 'ui.tecla.volver') + $aplicar + $otro + $revertir + 'ui.tecla.si' + 'ui.tecla.salir') $s
        Test-Muestra $r.texto 'ui.revertir.modificados' | Should Be $true
        Get-Suelto $r.texto | Should BeExactly ''
        $s.Registro.Volcado() | Should BeExactly $inicial
    }
    It 'avisa lo que se deshizo por fuera (RF-10), el equipo administrado y la sesión interrumpida' {
        $s = New-SistemaPrueba (New-RegistroCatalogo); $sesion = Open-Sesion $s; $a = $catalogo.PorId['reg-5b2f19fafab8081a']
        [void](Invoke-Aplicar $s $sesion @($a)); $s.Registro.SembrarValor("HKU\$Sid\$($a.objetivo.ruta)", $a.objetivo.nombre, 4, '01000000')
        $s.Entorno.administracion.mdm = $true; $sesion.Cerrados = $sesion.Respaldos
        $sesion.Avisos = @(@{ clave = 'ui.respaldo.ilegible'; datos = @{ ruta = 'X:\a' } }, @{ clave = 'ui.respaldo.ajeno'; datos = @{ ruta = 'X:\b' } })
        $r = Invoke-Consola @(4, 'ui.tecla.volver') $s $catalogo $sesion
        foreach ($k in 'ui.inicio.deshechos', 'ui.opcion.deshecha', 'ui.inicio.administrado', 'ui.inicio.interrumpida', 'ui.respaldo.ilegible', 'ui.respaldo.ajeno') { "$k $(Test-Muestra $r.texto $k)" | Should BeExactly "$k True" }
        $r.texto -match 'Se deshizo por fuera' | Should Be $true # un solo cambio: la forma en singular
        Get-Suelto $r.texto | Should BeExactly ''
    }
    It 'sin usuario destino no se ofrece ningún cambio de usuario, y se dice por qué' {
        $s = New-SistemaPrueba (New-RegistroCatalogo); $s.UsuarioDestino = $null
        $r = Invoke-Consola @('ui.tecla.ocultas', 1) $s
        "$($r.app.Visibles.Count) $(Test-Muestra $r.texto 'ui.inicio.sin_usuario') $(Test-Muestra $r.texto 'ui.filtro.usuario_destino')" | Should BeExactly '0 True True'
        Get-Suelto $r.texto | Should BeExactly ''
    }
    It 'lo irreversible y lo que no se conoce: oculto, con motivo, y el interruptor funciona' {
        $c = $catalogo.Clone(); $c.PorId = @{}
        $c.Atomos = @($catalogo.Atomos | ForEach-Object { $x = [OptimizerRebuild.Json]::Copiar($_); $c.PorId[$x.id] = $x; $x })
        $x = $c.PorId['reg-5b2f19fafab8081a']; $x.reversion = @{ reversibilidad = 'irreversible'; motivo = 'sin_estado_previo'; estrategia = 'ninguna' }; $x.efectos.riesgo = 'alto'
        $x.efectos.directiva = @{ es_directiva = $true; pisable_por = @('mdm') }
        $c.PorId['reg-85dc7e1b8cc9d506'].accion = 'eliminar_clave'
        $s = New-SistemaPrueba (New-RegistroCatalogo); $s.Entorno.administracion.mdm = $true
        $r = Invoke-Consola @('ui.tecla.ocultas', 4, 'ui.tecla.volver', 'ui.tecla.irreversibles', 4, 'ui.tecla.volver', 'ui.tecla.irreversibles') $s $c
        foreach ($k in 'ui.menu.mostrar_irreversibles', 'ui.menu.ocultar_irreversibles', 'ui.filtro.motor') { "$k $(Test-Muestra $r.texto $k)" | Should BeExactly "$k True" }
        Get-Suelto $r.texto | Should BeExactly ''
    }
    It 'cada código de error, aviso y bloqueo se muestra completo' {
        $s = New-SistemaPrueba (New-RegistroCatalogo); $c = $catalogo.Clone(); $c.Textos = Get-Marcado $catalogo.Textos
        $p = New-PantallaPrueba @() $c.Textos; $app = New-App $c $s (Open-Sesion $s) $p
        $e = @(New-Entradas $s @($catalogo.Atomos[0]))[0]; $n = 0
        foreach ($k in @($catalogo.Textos.Keys | Where-Object { $_ -clike 'error.*' })) { $n++; & $p.Escribir (Format-Error $app @{ codigo = $k.Substring(6).ToUpperInvariant(); mensaje = 'x' } $e) }
        foreach ($k in 'ui.bloqueo.espacio', 'ui.bloqueo.espacio_revertir') { Write-Aviso $app @{ clave = $k; datos = @{ unidad = 'X:\'; libre = 1; necesario = 99MB } } }
        Write-Aviso $app @{ clave = 'ui.bloqueo.carpeta'; datos = @{ ruta = 'X:\' } }
        $n | Should Be 17
        $t = $p.Salida -join "`n"; Get-Suelto $t | Should BeExactly ''
        $t -match '\{[a-z_]+\}' | Should Be $false
    }
    It 'cancelar en medio: lo aplicado queda, se dice, y se puede revertir' {
        $s = New-SistemaPrueba (New-RegistroCatalogo); $inicial = $s.Registro.Volcado(); $sesion = Open-Sesion $s
        $c = $catalogo.Clone(); $c.Textos = Get-Marcado $catalogo.Textos
        $p = New-PantallaPrueba (@(4, '1 2 3', 'ui.tecla.volver') + $aplicar + $revertir) $c.Textos
        $cuenta = @{ n = 0 }; $p.Cancelo = { $cuenta.n++; $cuenta.n -eq 2 }.GetNewClosure() # la primera es después de preparar
        [void](Start-Consola (New-App $c $s $sesion $p)); $t = $p.Salida -join "`n"
        Test-Muestra $t 'ui.resultado.cancelado' | Should Be $true
        Get-Suelto $t | Should BeExactly ''
        $s.Registro.Volcado() | Should BeExactly $inicial
    }
    It 'si el disco se llena mientras aplica, lo dice y no deja seguir' {
        $s = New-SistemaPrueba (New-RegistroCatalogo); $sesion = Open-Sesion $s; $c = $catalogo.Clone(); $c.Textos = Get-Marcado $catalogo.Textos
        $p = New-PantallaPrueba (@(4, '1 2 3', 'ui.tecla.volver') + $aplicar + 'ui.tecla.aplicar' + 'ui.tecla.revertir') $c.Textos
        $cuenta = @{ n = 0 }; $p.Cancelo = { $cuenta.n++; if ($cuenta.n -eq 2) { $s.Disco.SinLugar = 2 }; $false }.GetNewClosure()
        [void](Start-Consola (New-App $c $s $sesion $p)); $t = $p.Salida -join "`n"
        foreach ($k in 'ui.resultado.frenado', 'ui.resultado.sin_guardar', 'error.respaldo_no_disponible') { "$k $(Test-Muestra $t $k)" | Should BeExactly "$k True" }
        Get-Suelto $t | Should BeExactly ''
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
            foreach ($x in $arbol.FindAll({ param($n) ($n -is [Management.Automation.Language.CommandAst] -and $n.GetCommandName() -match '^(Write-(Host|Output|Warning|Error|Verbose|Information)|Out-.*|echo)$') -or ($n -is [Management.Automation.Language.InvokeMemberExpressionAst] -and "$($n.Member)" -match '^Write(Line)?$') }, $true)) {
                $m = $x.Parent; while ($m -and $m -isnot [Management.Automation.Language.FunctionDefinitionAst]) { $m = $m.Parent }
                if (-not $m -or 'New-Pantalla', 'Stop-SinMotor' -cnotcontains $m.Name) { $mal += "$($f.Name):$($x.Extent.StartLineNumber)" }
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
        foreach ($a in $catalogo.Atomos) { $o = Resolve-Objetivo $a $Sid; "$($a.id) $(Get-Deteccion $s.Registro $a $o)" | Should BeExactly "$($a.id) $(Get-Deteccion $real.Registro $a $o)" }
        $r = Invoke-Consola ($todas + $aplicar + $revertir + 'ui.tecla.salir') $s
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
    function Invoke-Arranque($H, [string]$Argumento, [bool]$Simular, $Teclas = @('ui.tecla.salir')) {
        $c = $catalogo.Clone(); $c.Textos = Get-Marcado $catalogo.Textos; $p = New-PantallaPrueba $Teclas $c.Textos
        $codigo = Start-Optimizador $c $p $H.a $Argumento $Simular
        @{ codigo = $codigo; texto = ($p.Salida -join "`n"); llamadas = ($H.llamadas -join ', ') }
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
        $r = Invoke-Arranque $h $Sid $false (@(4, 1, 'ui.tecla.volver') + $aplicar)
        "$(Test-Muestra $r.texto 'ui.bloqueo.server_core') $($h.s.Registro.Escrituras)" | Should BeExactly 'True 0'
    }
    It 'un error inesperado se muestra y devuelve 1' {
        $h = New-ArranquePrueba $true; $h.a.Sistema = { throw 'detalle de prueba' }; $r = Invoke-Arranque $h $Sid $false
        "$($r.codigo) $($r.texto -match 'detalle de prueba') $(Get-Suelto $r.texto)" | Should BeExactly '1 True '
    }
    It 'el lanzador guarda el SID y lo pasa, y no escribe nada por su cuenta' {
        $t = [IO.File]::ReadAllText("$Repo\src\powershell\interfaz\consola.ps1")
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
