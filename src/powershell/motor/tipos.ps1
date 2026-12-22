# SPDX-License-Identifier: GPL-3.0-or-later
# Lo que el plan, el respaldo, la reversión y la simulación le piden a cada tipo de átomo. Ellos no saben de registro: agregar
# un tipo es agregar una tabla acá, con las mismas claves. S es el $Sistema; O, el objetivo ya resuelto.
#   Acciones   las que sabe aplicar
#   Resolver   {Atomo, Sid} -> objetivo_resuelto
#   Impide     {S, O} -> código por el que ahora no se puede leer ni escribir, o nada
#   Capturar   {S, Accion, O} -> estado_previo, o $null si no se pudo leer
#   Cumple     {Accion, Deseado, Actual} -> $true si lo capturado es lo que deja la acción. Deseado: el átomo o su entrada
#   Cambiar    {S, Entrada, Creadas} -> @{ resultado; error?; sin_confirmar? }. Relee, compara, escribe y confirma
#   Reponer    {S, Entrada, Confirma} -> un intento de revertir, con la misma forma
#   Afuera     {S, O, Captura} -> lo que difiere de la lectura de otro proceso al abrir (ADR 0016), o nada. $null: no se compara
#   Largo      {Entrada} -> letras que puede sumarle al respaldo un intento de revertir, además de lo fijo
#   Errores    {Entrada, Sid} -> reglas que no cumple una entrada guardada
#   Sembrar    {S, O, Captura} -> deja en la copia en memoria lo que se leyó del equipo; sin captura, que no se puede leer
$script:Tipos = @{
    registro = @{
        Acciones = @('crear_clave', 'eliminar_valor', 'establecer_valor')
        Resolver = { param($Atomo, $Sid) Resolve-Objetivo $Atomo $Sid }
        Impide = { param($S, $O) if (Test-SinColmena $S.Registro $O) { 'COLMENA_NO_CARGADA' } }
        Capturar = { param($S, $Accion, $O) Get-Captura $S.Registro $Accion $O }
        Cumple = { param($Accion, $Deseado, $Actual) Test-Cumple $Accion $Deseado $Actual }
        Cambiar = { param($S, $Entrada, $Creadas) Invoke-Cambio $S.Registro $Entrada $Creadas $S.Afuera }
        Reponer = { param($S, $Entrada, $Confirma) Invoke-Reposicion $S.Registro $Entrada $Confirma $S.Afuera }
        Afuera = { param($S, $O, $Captura) Test-Afuera $S.Afuera $O $Captura }
        Largo = { param($Entrada) $n = 0; foreach ($k in Get-ClavesFaltantes $Entrada.objetivo_resuelto $Entrada.estado_previo) { $n += $k.Length }; $n }
        Errores = { param($Entrada, $Sid) Get-ErroresRegistro $Entrada $Sid }
        Sembrar = { param($S, $O, $Captura) Set-RegistroSembrado $S.Registro $O $Captura }
    }
}
# Servicios y tareas comparten todo menos las acciones (ADR 0019)
$script:Tipos.servicio = @{
    Acciones = @('establecer_inicio')
    Resolver = { param($Atomo) [OptimizerRebuild.Json]::Copiar($Atomo.objetivo) }
    Impide = { }
    Capturar = { param($S, $Accion, $O) Get-CapturaEquipo $S.Equipo $O }
    Cumple = { param($Accion, $Deseado, $Actual) Test-CumpleEquipo $Accion $Deseado $Actual }
    Cambiar = { param($S, $Entrada) Invoke-CambioEquipo $S $Entrada }
    Reponer = { param($S, $Entrada, $Confirma) Invoke-ReposicionEquipo $S $Entrada $Confirma }
    Afuera = $null
    Largo = { 0 }
    Errores = { param($Entrada) Get-ErroresEquipo $Entrada }
    Sembrar = { param($S, $O, $Captura) Set-EquipoSembrado $S.Equipo $O $Captura }
}
$script:Tipos.tarea_programada = $script:Tipos.servicio.Clone(); $script:Tipos.tarea_programada.Acciones = @('deshabilitar', 'habilitar')
# tipo -> acciones que este motor sabe aplicar. Lo demás se informa con MOTOR o NO_SOPORTADO_EN_MOTOR
$script:AccionesMotor = @{}; foreach ($k in $script:Tipos.Keys) { $script:AccionesMotor[$k] = $script:Tipos[$k].Acciones }

function Test-Soportado($Deseado) { @($script:AccionesMotor[$Deseado.tipo]) -ccontains $Deseado.accion }
# Un cambio de la cuenta de la persona, sin saber cuál es
function Test-SinUsuario($Atomo, [string]$Sid) { $Atomo.objetivo.colmena -ceq 'HKCU' -and -not $Sid }
function Get-ObjetivoResuelto($Atomo, [string]$Sid) { & $script:Tipos[$Atomo.tipo].Resolver $Atomo $Sid }
# Cómo está ahora un objetivo: @{ captura; codigo; deteccion }. Con codigo no hay captura, y la detección es desconocido o no_aplicable
function Get-Lectura($Sistema, $Deseado, $Objetivo) {
    $t = $script:Tipos[$Deseado.tipo]; $codigo = & $t.Impide $Sistema $Objetivo
    if ($codigo) { return @{ captura = $null; codigo = $codigo; deteccion = 'desconocido' } }
    $c = & $t.Capturar $Sistema $Deseado.accion $Objetivo
    if ($null -eq $c) { return @{ captura = $null; codigo = 'CAPTURA_IMPOSIBLE'; deteccion = 'desconocido' } }
    # Lo que un átomo cambia pero no crea: si no está, la opción no se ofrece
    if ($c.existia -eq $false -and $c.ContainsKey('existia')) { return @{ captura = $null; codigo = 'OBJETIVO_INEXISTENTE'; deteccion = 'no_aplicable' } }
    $d = 'no_aplicado'; if (& $t.Cumple $Deseado.accion $Deseado $c) { $d = 'aplicado' }
    @{ captura = $c; codigo = $null; deteccion = $d }
}
