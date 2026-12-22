# SPDX-License-Identifier: GPL-3.0-or-later
# Tipos servicio y tarea_programada: capturar, detectar, cambiar y reponer (ADR 0019). Nunca se detiene ni se arranca nada.
# $Equipo es un OptimizerRebuild.IEquipo: el de Windows o uno en memoria.

$script:NumeroInicio = @{ automatico = 2; automatico_retrasado = 2; manual = 3; deshabilitado = 4 }

function Test-EsTarea($Objetivo) { $Objetivo.ContainsKey('carpeta') }
# estado_previo; @{ existia = $false } si no está o es de otra clase que la del átomo, o $null si no se pudo leer
function Get-CapturaEquipo($Equipo, $Objetivo) {
    if (Test-EsTarea $Objetivo) {
        $t = $Equipo.Tarea($Objetivo.carpeta + $Objetivo.nombre)
        if ($t.Estado -lt 0) { return $null }
        if (-not $t.Estado) { return @{ existia = $false } }
        return @{ existia = $true; habilitada = $t.Habilitada }
    }
    $clase = 'servicio'; if ($Objetivo.por_usuario) { $clase = 'plantilla' }
    $s = $Equipo.Servicio($Objetivo.nombre)
    if ($s.Estado -lt 0) { return $null }
    if (-not $s.Estado -or $s.Clase -cne $clase) { return @{ existia = $false } }
    $p = @{ existia = $true; en_ejecucion = $s.Corre }
    switch ($s.Inicio) {
        2 { $p.inicio = 'automatico'; if ($s.Retrasado) { $p.inicio = 'automatico_retrasado' } }
        3 { $p.inicio = 'manual' }
        4 { $p.inicio = 'deshabilitado' }
        default { return $null }
    }
    # La marca de inicio diferido que con ese inicio no hace nada
    if ($s.Retrasado -and $s.Inicio -ne 2) { $p.retrasado = $true }
    $p
}
function Test-CumpleEquipo([string]$Accion, $Deseado, $Actual) {
    switch -CaseSensitive ($Accion) {
        'establecer_inicio' { return $Actual.inicio -ceq $Deseado.valor }
        'deshabilitar' { return -not $Actual.habilitada }
        'habilitar' { return $Actual.habilitada }
    }
    throw $Accion
}
# en_ejecucion no se compara: que un servicio arranque o pare solo no es un cambio
function Test-MismoEquipo($A, $B) { $A.inicio -ceq $B.inicio -and [bool]$A.retrasado -eq [bool]$B.retrasado -and $A.habilitada -eq $B.habilitada }

# Deja un estado. La marca de inicio diferido se toca solo al dejar un inicio automático o si Estado la trae, y solo si
# es distinta. $null si Windows lo aceptó, o el error
function Set-Equipo($Equipo, $Objetivo, $Estado) {
    if (Test-EsTarea $Objetivo) {
        $e = $Equipo.Habilitar($Objetivo.carpeta + $Objetivo.nombre, $Estado.habilitada)
        if ($e) { New-ErrorEquipo 'IRegisteredTask.Enabled' $e }; return
    }
    $n = $Objetivo.nombre; $de = [bool]$Objetivo.por_usuario; $f = 'ChangeServiceConfigW', 'ChangeServiceConfig2W'; if ($de) { $f = 'RegSetValueExW', 'RegSetValueExW' }
    $antes = $Equipo.Servicio($n).Inicio
    $e = $Equipo.PonerInicio($n, $de, $script:NumeroInicio[$Estado.inicio]); if ($e) { return New-ErrorEquipo $f[0] $e }
    $automatico = $script:NumeroInicio[$Estado.inicio] -eq 2
    if (-not $automatico -and -not $Estado.ContainsKey('retrasado')) { return }
    $marca = $Estado.inicio -ceq 'automatico_retrasado'; if (-not $automatico) { $marca = [bool]$Estado.retrasado }
    if ($Equipo.Servicio($n).Retrasado -eq $marca) { return }
    $e = $Equipo.PonerRetraso($n, $de, $marca); if (-not $e) { return }
    # Sin la marca, el inicio vuelve a como estaba: el servicio no queda a medias (revisión T-016, B-01)
    if ($antes -ne $script:NumeroInicio[$Estado.inicio]) { [void]$Equipo.PonerInicio($n, $de, $antes) }
    New-ErrorEquipo $f[1] $e
}
# Que el servicio o la tarea ya no estén al escribir no es un error interno (ADR 0019): 2 y 3 (archivo o ruta), 1060 (servicio)
function New-ErrorEquipo([string]$Funcion, [int]$Codigo) {
    if (2, 3, 1060 -contains $Codigo) { return @{ codigo = 'OBJETIVO_INEXISTENTE'; mensaje = "$Funcion=$Codigo" } }
    New-ErrorDeWindows $Funcion $Codigo
}
# Lo que no llegó a escribirse porque el objetivo ya no está se omite, como si no estuviera al releer
function Get-ResultadoError($Error1) { if ($Error1.codigo -ceq 'OBJETIVO_INEXISTENTE') { 'omitido' } else { 'fallido' } }
# Un servicio común y una tarea los escribe otro proceso de Windows, y releerlos alcanza. Una plantilla se escribe en el
# registro: ahí hace falta la lectura independiente (ADR 0016). En memoria no hay registro que comparar
function Test-AfueraEquipo($Sistema, $Objetivo) {
    if ($Sistema.Simulado -or -not $Objetivo.por_usuario) { return }
    $o = @{ destino = 'maquina'; colmena = 'HKLM'; vista = '64'; ruta = 'SYSTEM\CurrentControlSet\Services\' + $Objetivo.nombre }
    foreach ($v in 'Start', 'DelayedAutostart') {
        $o.nombre = $v; $c = Get-Captura $Sistema.Registro 'establecer_valor' $o
        if ($null -eq $c) { return New-Duda 'imposible' ($o.ruta + '\' + $v) }
        $mal = Test-Afuera $Sistema.Afuera $o $c; if ($mal) { return $mal }
    }
}

# Segunda fase, para una entrada pendiente: releer, comparar, escribir y confirmar. La misma forma que Invoke-Cambio
function Invoke-CambioEquipo($Sistema, $Entrada) {
    $o = $Entrada.objetivo_resuelto; $accion = $Entrada.accion; $actual = Get-CapturaEquipo $Sistema.Equipo $o
    if ($null -eq $actual) { return @{ resultado = 'omitido'; error = @{ codigo = 'CAPTURA_IMPOSIBLE' } } }
    if (-not $actual.existia) { return @{ resultado = 'omitido'; error = @{ codigo = 'OBJETIVO_INEXISTENTE' } } }
    if (-not (Test-MismoEquipo $actual $Entrada.estado_previo)) { return @{ resultado = 'omitido'; error = @{ codigo = 'MODIFICADO_ANTES' } } }
    $deja = @{ habilitada = $accion -ceq 'habilitar' }; if ($accion -ceq 'establecer_inicio') { $deja = @{ inicio = $Entrada.valor } }
    $e = Set-Equipo $Sistema.Equipo $o $deja; if ($e) { return @{ resultado = (Get-ResultadoError $e); error = $e } }
    $despues = Get-CapturaEquipo $Sistema.Equipo $o
    if ($null -eq $despues) { return @{ resultado = 'fallido'; error = @{ codigo = 'ACCESO_DENEGADO' } } }
    if (-not $despues.existia -or -not (Test-CumpleEquipo $accion $Entrada $despues)) { return @{ resultado = 'fallido'; error = @{ codigo = 'PROTEGIDO' } } }
    $mal = Test-AfueraEquipo $Sistema $o
    if ($mal) { New-SinConfirmar $mal } else { @{ resultado = 'aplicado' } }
}
# Un intento de revertir: la misma forma que Invoke-Reposicion
function Invoke-ReposicionEquipo($Sistema, $Entrada, [bool]$Confirma) {
    $o = $Entrada.objetivo_resuelto; $previo = $Entrada.estado_previo; $actual = Get-CapturaEquipo $Sistema.Equipo $o
    if ($null -eq $actual) { return @{ resultado = 'fallido'; error = @{ codigo = 'ACCESO_DENEGADO' } } }
    if (-not $actual.existia) { return @{ resultado = 'omitido'; error = @{ codigo = 'OBJETIVO_INEXISTENTE' } } }
    if (-not (Test-MismoEquipo $actual $previo)) {
        if (-not $Confirma -and -not (Test-CumpleEquipo $Entrada.accion $Entrada $actual)) { return @{ resultado = 'omitido'; error = @{ codigo = 'MODIFICADO_DESPUES' } } }
        $deja = @{ habilitada = $previo.habilitada }; if (-not (Test-EsTarea $o)) { $deja = @{ inicio = $previo.inicio; retrasado = [bool]$previo.retrasado } }
        $e = Set-Equipo $Sistema.Equipo $o $deja; if ($e) { return @{ resultado = (Get-ResultadoError $e); error = $e } }
        $despues = Get-CapturaEquipo $Sistema.Equipo $o
        if ($null -eq $despues) { return @{ resultado = 'fallido'; error = @{ codigo = 'ACCESO_DENEGADO' } } }
        if (-not $despues.existia -or -not (Test-MismoEquipo $despues $previo)) { return @{ resultado = 'fallido'; error = @{ codigo = 'PROTEGIDO' } } }
    }
    # También si ya estaba como antes: puede estarlo solo en lo que ve este proceso
    $mal = Test-AfueraEquipo $Sistema $o
    if ($mal) { New-SinConfirmar $mal } else { @{ resultado = 'revertido' } }
}

# Lo que el esquema no puede decir de una entrada de estos tipos
function Get-ErroresEquipo($Entrada) {
    if ($Entrada.resultado -ceq 'ya_estaba_aplicado' -and $Entrada.estado_previo -and (Test-Soportado $Entrada) -and -not (Test-CumpleEquipo $Entrada.accion $Entrada $Entrada.estado_previo)) { 'R-RSP-YA-ESTABA' }
}
# Copia lo capturado a un equipo en memoria. Sin captura, queda ilegible ahí también
function Set-EquipoSembrado($Equipo, $Objetivo, $Captura) {
    if (Test-EsTarea $Objetivo) {
        $r = $Objetivo.carpeta + $Objetivo.nombre
        if ($Captura) { $Equipo.SembrarTarea($r, $Captura.habilitada) } else { $Equipo.Fallar($r, 'ilegible') }; return
    }
    if (-not $Captura) { $Equipo.Fallar($Objetivo.nombre, 'ilegible'); return }
    $clase = 'servicio'; if ($Objetivo.por_usuario) { $clase = 'plantilla' }
    $Equipo.SembrarServicio($Objetivo.nombre, $script:NumeroInicio[$Captura.inicio], ($Captura.inicio -ceq 'automatico_retrasado' -or [bool]$Captura.retrasado), $Captura.en_ejecucion, $clase)
}
