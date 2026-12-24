# Cortes en cada paso y los puntos 1 y 6 a 9 de la revisión T-004. Todo en memoria.
. ([IO.Path]::Combine($PSScriptRoot, 'comun.ps1'))

# Uno de la cuenta, cualquiera
$modelo = @((Open-Catalogo "$Repo\catalogo").Atomos | Where-Object { $_.objetivo.colmena -ceq 'HKCU' -and $_.tipo_dato -ceq 'REG_DWORD' })[0]
function New-Atomo([int]$N, [string]$Accion, [string]$Ruta, $Nombre, $Valor, $DependeDe = @()) {
    $a = [OptimizerRebuild.Json]::Copiar($modelo); $a.id = 'reg-{0:x16}' -f $N; $a.accion = $Accion; $a.objetivo.ruta = $Ruta
    foreach ($k in 'valor', 'tipo_dato') { [void]$a.Remove($k) }
    if ($null -eq $Nombre) { [void]$a.objetivo.Remove('nombre') } else { $a.objetivo.nombre = $Nombre }
    if ($null -ne $Valor) { $a.valor = [long]$Valor; $a.tipo_dato = 'REG_DWORD' }
    $a.relaciones.depende_de = [object[]]$DependeDe
    $a
}
# Un plan chico con todo lo que cambia el orden de los pasos: claves nuevas compartidas, un valor que
# existe, uno que se borra, una clave, uno que ya estaba y una dependencia
$plan = @(
    (New-Atomo 1 'establecer_valor' 'Software\Nueva\Honda' 'a' 1), (New-Atomo 2 'establecer_valor' 'Software\Nueva\Honda' 'b' 2 @('reg-0000000000000001'))
    (New-Atomo 3 'establecer_valor' 'Software\Vieja' 'c' 3), (New-Atomo 4 'eliminar_valor' 'Software\Vieja' 'd' $null)
    (New-Atomo 5 'crear_clave' 'Software\Nueva\Otra' $null $null), (New-Atomo 6 'establecer_valor' 'Software\Vieja' 'e' 5)
)
$antes = @{ "HKU\$Sid\Software\Vieja" = @{ c = @{ tipo = 1; datos = '78000000' }; d = @{ tipo = 3; datos = '00ff' }; e = @{ tipo = 4; datos = '05000000' } } }
function New-Escenario {
    $reg = New-RegistroSimulado $antes; $s = New-SistemaPrueba $reg
    @{ reg = $reg; s = $s; inicial = $reg.Volcado(); pasos = $reg.Pasos }
}
function Invoke-Corte($Escenario, [int]$En, [scriptblock]$Que) {
    $Escenario.pasos.Cuenta = 0; $Escenario.pasos.Nombres.Clear(); $Escenario.pasos.CortarEn = $En
    try { [void](& $Que) } catch { $null = $_ }
    $corto = $Escenario.pasos.Cortado; $nombre = ''; if ($Escenario.pasos.Nombres.Count) { $nombre = $Escenario.pasos.Nombres[$Escenario.pasos.Nombres.Count - 1] }
    $Escenario.pasos.Revivir()
    # El corte también puede dejar el temporal escrito por la mitad
    if ($corto -and $nombre -match 'respaldo\.json\.tmp$') {
        foreach ($f in $Escenario.s.Disco.Contenido()) {
            if ($f -match '(respaldo\.json|reserva\.bin)$') { $Escenario.s.Disco.SembrarArchivo(($f -replace '[^\\]+$', 'respaldo.json.tmp'), $Estricto.GetBytes('{"formato": "resp')); break }
        }
    }
    $corto
}
function Get-Restos($S) { @($S.Disco.Contenido() | Where-Object { $_ -match '(\.tmp|reserva\.bin)$' }) -join ', ' }
function Get-Estados($S) { @(Get-RespaldoEnDisco $S | ForEach-Object { $_.estado }) -join ', ' }

Describe 'Cortes en cada paso' {
    It 'al aplicar: al volver a abrir no queda nada a medias y revertir deja todo como estaba' {
        $n = 0; $mal = @()
        do {
            $n++; $x = New-Escenario
            $corto = Invoke-Corte $x $n { Invoke-Aplicar $x.s (Open-Sesion $x.s) $plan }
            $tocado = $x.reg.Volcado() -cne $x.inicial
            $sesion = Open-Sesion $x.s; $estados = Get-Estados $x.s
            if ($tocado -and -not $estados) { $mal += "$($n): se cambió algo y no hay respaldo" }
            if ($corto -and $estados -notmatch '^(incompleto|completo|)$') { $mal += "$($n): quedó $estados" }
            if ($sesion.Bloqueo -or $sesion.Avisos.Count) { $mal += "$($n): bloqueo o aviso al abrir" }
            if (Get-Restos $x.s) { $mal += "$($n): restos $(Get-Restos $x.s)" }
            foreach ($r in $sesion.Respaldos) { [void](Invoke-Revertir $x.s $sesion @(@{ id = $r.Doc.id })) }
            if ($x.reg.Volcado() -cne $x.inicial) { $mal += "$($n): no volvió al estado inicial`n$($x.reg.Volcado())" }
            $mal += @(Get-MalEnGuardados $x.s | ForEach-Object { "$($n): $_" })
        } while ($corto -and $n -lt 500)
        $mal -join "`n" | Should BeExactly ''
        $n | Should BeGreaterThan 20
        Write-Host "      cortes al aplicar: $($n - 1)"
    }
    It 'al revertir: se puede repetir y deja todo como estaba' {
        $n = 0; $mal = @()
        do {
            $n++; $x = New-Escenario; $sesion = Open-Sesion $x.s; [void](Invoke-Aplicar $x.s $sesion $plan); $id = $sesion.Respaldos[0].Doc.id
            $corto = Invoke-Corte $x $n { Invoke-Revertir $x.s $sesion @(@{ id = $id }) }
            $sesion = Open-Sesion $x.s
            if ($sesion.Bloqueo -or $sesion.Avisos.Count) { $mal += "$($n): bloqueo o aviso al abrir" }
            if ((Get-Estados $x.s) -cne 'completo') { $mal += "$($n): $(Get-Estados $x.s)" }
            if (Get-Restos $x.s) { $mal += "$($n): restos $(Get-Restos $x.s)" }
            [void](Invoke-Revertir $x.s $sesion @(@{ id = $id }))
            if ($x.reg.Volcado() -cne $x.inicial) { $mal += "$($n): no volvió al estado inicial`n$($x.reg.Volcado())" }
            $mal += @(Get-MalEnGuardados $x.s | ForEach-Object { "$($n): $_" })
        } while ($corto -and $n -lt 500)
        $mal -join "`n" | Should BeExactly ''
        $n | Should BeGreaterThan 20
        Write-Host "      cortes al revertir: $($n - 1)"
    }
    It 'al abrir después de un corte: un segundo corte tampoco pierde nada' {
        # Un corte a mitad de la aplicación deja un respaldo en_curso; después se corta cada paso del cierre
        $x = New-Escenario; [void](Invoke-Corte $x 0 { Invoke-Aplicar $x.s (Open-Sesion $x.s) $plan }); $mal = @(); $total = 0
        foreach ($primero in 8, 12, 16) {
            $n = 0
            do {
                $n++; $total++; $x = New-Escenario
                [void](Invoke-Corte $x $primero { Invoke-Aplicar $x.s (Open-Sesion $x.s) $plan })
                $corto = Invoke-Corte $x $n { Open-Sesion $x.s }
                $sesion = Open-Sesion $x.s
                foreach ($r in $sesion.Respaldos) { [void](Invoke-Revertir $x.s $sesion @(@{ id = $r.Doc.id })) }
                if ($sesion.Bloqueo -or $sesion.Avisos.Count -or (Get-Restos $x.s)) { $mal += "$primero/$($n): quedó algo a medias" }
                if ($x.reg.Volcado() -cne $x.inicial) { $mal += "$primero/$($n): no volvió al estado inicial" }
            } while ($corto -and $n -lt 100)
        }
        $mal -join "`n" | Should BeExactly ''
        Write-Host "      cortes al abrir: $($total - 3)"
    }
}

Describe 'Disco lleno' {
    It 'en cualquier entrada, con y sin la reserva disponible: frena, y revertir deja todo como estaba' {
        $mal = @()
        foreach ($falta in 1, 2) {
            for ($en = 0; $en -lt $plan.Count; $en++) {
                $x = New-Escenario; $sesion = Open-Sesion $x.s
                $avanza = { param($evento, $datos) if ($evento -ceq 'entrada' -and $datos.posicion -eq $en) { $x.s.Disco.SinLugar = $falta } }.GetNewClosure()
                $r = Invoke-Aplicar $x.s $sesion $plan $avanza
                if ($en -lt 5 -and -not $r.frenado) { $mal += "$falta/$($en): no frenó" }
                if ($falta -eq 2 -and -not $sesion.Bloqueo) { $mal += "$falta/$($en): debería quedar bloqueado hasta resolverlo" }
                $x.s.Disco.SinLugar = 0; $sesion = Open-Sesion $x.s
                foreach ($b in $sesion.Respaldos) { [void](Invoke-Revertir $x.s $sesion @(@{ id = $b.Doc.id })) }
                if ($x.reg.Volcado() -cne $x.inicial) { $mal += "$falta/$($en): no volvió al estado inicial" }
                $mal += @(Get-MalEnGuardados $x.s | ForEach-Object { "$falta/$($en): $_" })
            }
        }
        $mal -join "`n" | Should BeExactly ''
    }
    It 'si no alcanza el espacio para aplicar y revertir, no se toca nada (D-15)' {
        $x = New-Escenario; $x.s.Disco.Capacidad = 20MB; $r = Invoke-Aplicar $x.s (Open-Sesion $x.s) $plan
        "$($r.causa) $($r.datos.clave)" | Should BeExactly 'bloqueo ui.bloqueo.espacio'
        $x.reg.Escrituras | Should Be 0
        @($x.s.Disco.Contenido() | Where-Object { $_ -match '\.(json|bin|tmp)$' }).Count | Should Be 0
    }
    It 'si no alcanza para revertir, se avisa y no se toca nada' {
        $x = New-Escenario; $s = Open-Sesion $x.s; [void](Invoke-Aplicar $x.s $s $plan); $v = $x.reg.Volcado(); $x.s.Disco.Capacidad = 10MB
        $r = Invoke-Revertir $x.s $s @(@{ id = $s.Respaldos[0].Doc.id })
        "$($r.causa) $($r.datos.clave)" | Should BeExactly 'bloqueo ui.bloqueo.espacio_revertir'
        $x.reg.Volcado() | Should BeExactly $v
    }
}

Describe 'Revisión T-004' {
    It 'punto 1: el control detecta los 5 respaldos imposibles' {
        $x = New-Escenario; $s = Open-Sesion $x.s; [void](Invoke-Aplicar $x.s $s $plan)
        $doc = @(Get-RespaldoEnDisco $x.s)[0]; @(Get-MalEnRespaldo $doc).Count | Should Be 0
        $casos = @{
            'completo con CANCELADO' = { param($d) $d.entradas[0].resultado = 'omitido'; [void]$d.entradas[0].Remove('estado_previo'); $d.entradas[0].error = @{ codigo = 'CANCELADO' } }
            'completo con RESPALDO_NO_DISPONIBLE' = { param($d) $d.entradas[0].resultado = 'omitido'; [void]$d.entradas[0].Remove('estado_previo'); $d.entradas[0].error = @{ codigo = 'RESPALDO_NO_DISPONIBLE' } }
            'fallido con CANCELADO' = { param($d) $d.entradas[0].resultado = 'fallido'; $d.entradas[0].error = @{ codigo = 'CANCELADO' } }
            'incompleto con pendiente' = { param($d) $d.estado = 'incompleto'; $d.entradas[0].resultado = 'pendiente' }
            'en_curso con reversiones' = { param($d) $d.estado = 'en_curso'; $d.entradas[0].reversiones = @(@{ resultado = 'revertido' }) }
        }
        foreach ($k in $casos.Keys) { $d = [OptimizerRebuild.Json]::Copiar($doc); & $casos[$k] $d; @(Get-MalEnRespaldo $d) -ccontains $k | Should Be $true }
    }
    It 'la revisión de lo guardado recordando entradas detecta lo mismo que la entera' {
        $x = New-Escenario; [void](Invoke-Aplicar $x.s (Open-Sesion $x.s) $plan)
        $buenos = @($x.s.Disco.Guardados); $otro = 'S-1-5-21-9-9-9-1001'
        function Get-Version([int]$I) { [OptimizerRebuild.Json]::Leer($Estricto.GetString($buenos[$I])) }
        # Cada uno va después de las versiones buenas, que ya dejaron recordadas sus entradas
        $malos = [ordered]@{
            'una entrada que cambia' = { $d = Get-Version ($buenos.Count - 1); $d.entradas[$d.entradas.Count - 1].objetivo_resuelto.sid = $otro; $d }
            'una entrada que no debía cambiar' = { $d = Get-Version ($buenos.Count - 1); $d.entradas[0].estado_previo.ancestro_existente = 'Software\Otra'; $d }
            'el estado' = { $d = Get-Version 0; $d.estado = 'completo'; $d }
            'el SID, con las entradas iguales' = { $d = Get-Version ($buenos.Count - 1); $d.usuario_destino.sid = $otro; $d }
        }
        $sin = @{ Disco = @{ Guardados = $buenos } }
        "$(@(Get-MalEnGuardados $sin $false).Count) $(@(Get-MalEnGuardados $sin $true).Count)" | Should BeExactly '0 0'
        $vio = foreach ($k in $malos.Keys) {
            $con = @{ Disco = @{ Guardados = @($buenos) + @(, $Estricto.GetBytes([OptimizerRebuild.Json]::Archivo((& $malos[$k])))) } }
            $recordando = @(Get-MalEnGuardados $con $false) -join ', '; $entera = @(Get-MalEnGuardados $con $true) -join ', '
            "$($k): $(if ($recordando -and $recordando -ceq $entera) { 'igual' } else { "recordando [$recordando], entera [$entera]" })"
        }
        $vio -join "`n" | Should BeExactly (@($malos.Keys | ForEach-Object { "$($_): igual" }) -join "`n")
    }
    It 'punto 6: un plan vacío no deja respaldo' {
        $x = New-Escenario; (Invoke-Aplicar $x.s (Open-Sesion $x.s) @()).causa | Should BeExactly 'vacio'
        @(Get-RespaldoEnDisco $x.s).Count | Should Be 0
    }
    It 'punto 6: uno en el que todo ya estaba aplicado sí lo deja, completo y sin escribir en el registro' {
        $x = New-Escenario; [void](Invoke-Aplicar $x.s (Open-Sesion $x.s) @($plan[5])); $d = @(Get-RespaldoEnDisco $x.s)
        "$($d.Count) $($d[0].estado) $($d[0].entradas[0].resultado) $($x.reg.Escrituras)" | Should BeExactly '1 completo ya_estaba_aplicado 0'
    }
    It 'punto 6: cancelar mientras se prepara borra lo escrito' {
        $x = New-Escenario; (Invoke-Aplicar $x.s (Open-Sesion $x.s) $plan {} { $true }).causa | Should BeExactly 'cancelado'
        @($x.s.Disco.Contenido() | Where-Object { $_ -match '[0-9a-f]{12}' }).Count | Should Be 0
        $x.reg.Volcado() | Should BeExactly $x.inicial
    }
    It 'punto 7: una carpeta con la reserva y sin respaldo se borra, y otra con un archivo ajeno se respeta' {
        $x = New-Escenario; [void](Initialize-Raiz $x.s); $a = '00000000-0000-4000-8000-0000000000aa'; $b = '00000000-0000-4000-8000-0000000000bb'
        foreach ($k in $a, $b) { $x.s.Disco.SembrarCarpeta("$RaizPrueba\$k", $null); $x.s.Disco.SembrarArchivo("$RaizPrueba\$k\reserva.bin", (New-Object byte[] 8)) }
        $x.s.Disco.SembrarArchivo("$RaizPrueba\$b\notas.txt", (New-Object byte[] 3))
        $s = Open-Sesion $x.s; $hay = @($x.s.Disco.Contenido()) -join ' '
        $hay -match $a | Should Be $false
        $hay -match "$b\\notas\.txt" | Should Be $true
        "$($s.Avisos.Count) $($s.Avisos[0].clave) $($null -eq $s.Bloqueo)" | Should BeExactly '1 ui.respaldo.ajeno True'
    }
    It 'punto 8: al revertir varios hay una sola reserva, en el primero, y se borra al terminar' {
        $x = New-Escenario; $s = Open-Sesion $x.s
        [void](Invoke-Aplicar $x.s $s @($plan[0], $plan[1])); [void](Invoke-Aplicar $x.s $s @($plan[2], $plan[3]))
        $vistas = @{}; $mira = { param($evento, $datos) foreach ($f in $x.s.Disco.Contenido()) { if ($f -match 'reserva\.bin$') { $vistas[$f] = 1 } } }.GetNewClosure()
        $r = Invoke-Revertir $x.s $s @($s.Respaldos | ForEach-Object { @{ id = $_.Doc.id } }) $false $mira
        $r.intentos.Count | Should Be 4
        @($vistas.Keys).Count | Should Be 1
        @($vistas.Keys)[0] -match $s.Respaldos[0].Doc.id | Should Be $true
        Get-Restos $x.s | Should BeExactly ''
        $x.reg.Volcado() | Should BeExactly $x.inicial
    }
    It 'punto 9: un respaldo ilegible solo frena si es el que se quiere revertir' {
        $x = New-Escenario; $s = Open-Sesion $x.s
        [void](Invoke-Aplicar $x.s $s @($plan[0], $plan[1])); $viejo = $s.Respaldos[0].Doc.id; [void](Invoke-Aplicar $x.s $s @($plan[2])); $nuevo = $s.Respaldos[0].Doc.id
        $x.s.Disco.SembrarArchivo("$RaizPrueba\$viejo\respaldo.json", $Estricto.GetBytes('{}'))
        (Invoke-Revertir $x.s $s @(@{ id = $viejo })).datos.clave | Should BeExactly 'ui.respaldo.ilegible'
        (Invoke-Revertir $x.s $s @(@{ id = $nuevo })).intentos[0].intento.resultado | Should BeExactly 'revertido'
        $s = Open-Sesion $x.s
        "$($s.Avisos[0].clave) $($null -eq $s.Bloqueo) $($s.Respaldos.Count)" | Should BeExactly 'ui.respaldo.ilegible True 1'
        $Estricto.GetString($x.s.Disco.Ver("$RaizPrueba\$viejo\respaldo.json")) | Should BeExactly '{}'
    }
}

Describe 'Reversión' {
    It 'lo modificado después se respeta, y se revierte si la persona lo confirma' {
        $x = New-Escenario; $s = Open-Sesion $x.s; [void](Invoke-Aplicar $x.s $s @($plan[2])); $id = $s.Respaldos[0].Doc.id
        $x.reg.SembrarValor("HKU\$Sid\Software\Vieja", 'c', 4, '09000000')
        (Invoke-Revertir $x.s $s @(@{ id = $id })).intentos[0].intento.error.codigo | Should BeExactly 'MODIFICADO_DESPUES'
        (Invoke-Revertir $x.s $s @(@{ id = $id }) $true).intentos[0].intento.resultado | Should BeExactly 'revertido'
        $x.reg.Volcado() | Should BeExactly $x.inicial
    }
    It 'la carpeta de respaldos insegura bloquea sin tocarla' {
        $x = New-Escenario
        $i = New-Object OptimizerRebuild.InfoCarpeta -Property @{ EsCarpeta = $true; AclProtegida = $false; Propietario = 'S-1-5-18'; Escriben = [string[]]@('S-1-5-32-545') }
        $x.s.Disco.SembrarCarpeta('X:\Datos\OptimizerRebuild', $i); $s = Open-Sesion $x.s
        $s.Bloqueo.clave | Should BeExactly 'ui.bloqueo.carpeta'
        (Invoke-Aplicar $x.s $s $plan).causa | Should BeExactly 'bloqueo'
        $x.reg.Escrituras | Should Be 0
    }
}
