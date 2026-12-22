# SPDX-License-Identifier: GPL-3.0-or-later
# La consola de verdad y los datos que se muestran. Todo texto sale de una clave.
#
# $App.Pantalla es reemplazable:
#   EsConsola                    $false si no hay una consola donde dibujar y leer teclas
#   Escribir {param($texto, $color)}   un renglón suelto, antes o después de dibujar
#   Pausa                        espera Enter
#   Abrir, Cerrar                empieza y termina de dibujar. Cerrar deja la consola como estaba
#   Tamano                       @{ Ancho; Alto }
#   Dibujar {param($lineas)}     una por renglón: @{ t = texto; c = color; i = invertida }
#   LeerTecla                    @{ nombre; letra }, nombre Tamano si cambió la ventana, o $null si no hay más
#   HayTecla                     $true si ya hay otra tecla esperando
#   Vaciar                       descarta las teclas que se apretaron antes
#   Cancelo                      $true si se apretó Esc mientras se trabaja

function New-Pantalla {
    # Compartido por todos los bloques, que no ven las funciones del módulo
    $h = @{ Base = 0; Antes = @(); Ancho = 0; Alto = 0; Abierta = $false; Ui = $Host.UI }
    # Ctrl+C vale como Esc: si cortara el programa, podría quedar un cambio sin anotar
    $traducir = {
        param($t)
        $n = @{ UpArrow = 'Arriba'; DownArrow = 'Abajo'; RightArrow = 'Derecha'; LeftArrow = 'Izquierda'; PageUp = 'RePag'; PageDown = 'AvPag'; Home = 'Inicio'; End = 'Fin'; Spacebar = 'Espacio'; Enter = 'Enter'; Escape = 'Esc' }["$($t.Key)"]
        $ctrl = [bool]($t.Modifiers -band [ConsoleModifiers]::Control)
        if ($t.Key -eq 'C' -and $ctrl) { $n = 'Esc' }
        if ($n) { return @{ nombre = $n; letra = '' } }
        if ([char]::IsControl($t.KeyChar)) { return @{ nombre = 'Otra'; letra = '' } }
        @{ nombre = 'Letra'; letra = [string]$t.KeyChar }
    }
    $medir = { @{ Ancho = [Math]::Min(120, [Console]::WindowWidth - 1); Alto = [Console]::WindowHeight } }
    # Un lugar nuevo para dibujar debajo de lo que había, sin borrar el historial
    $ubicar = {
        $m = & $medir; $h.Ancho = [Console]::WindowWidth; $h.Alto = $m.Alto; $h.Antes = @()
        [Console]::CursorVisible = $false # Windows lo vuelve a mostrar al cambiar el tamaño
        try { [Console]::SetCursorPosition(0, [Math]::Min([Console]::BufferHeight - 1, [Console]::WindowTop + [Console]::WindowHeight - 1)) } catch { $null = $_ }
        for ($i = 0; $i -lt $m.Alto; $i++) { $h.Ui.WriteLine() }
        $h.Base = [Math]::Max(0, [Console]::CursorTop - $m.Alto + 1)
    }.GetNewClosure()
    # Windows Terminal y la terminal de VS Code buscan otra fuente si falta un signo; la consola clásica muestra un cuadrito
    @{ Simbolos = [bool]($env:WT_SESSION -or $env:TERM_PROGRAM -ceq 'vscode')
        EsConsola = {
            if ([Console]::IsInputRedirected -or [Console]::IsOutputRedirected) { return $false }
            try { [void][Console]::KeyAvailable; [Console]::WindowWidth -gt 0 } catch { $false }
        }
        Escribir = { param($texto, $color) if ($color) { Write-Host $texto -ForegroundColor $color } else { Write-Host $texto } }
        Pausa = { [void][Console]::In.ReadLine() }
        Tamano = $medir
        Abrir = {
            $h.Cursor = [Console]::CursorVisible; $h.CtrlC = [Console]::TreatControlCAsInput; $h.Abierta = $true; $h.Colores = [OptimizerRebuild.Dibujo]::Colores()
            [Console]::CursorVisible = $false; [Console]::TreatControlCAsInput = $true
            & $ubicar
        }.GetNewClosure()
        Cerrar = {
            if (-not $h.Abierta) { return }
            $h.Abierta = $false
            try {
                $vacio = ' ' * [Math]::Max(0, [Console]::WindowWidth - 1)
                for ($i = 0; $i -lt $h.Antes.Count; $i++) { [OptimizerRebuild.Dibujo]::Renglon($h.Base + $i, $vacio, $h.Colores) }
                [Console]::SetCursorPosition(0, $h.Base)
            }
            catch { $null = $_ }
            try { [Console]::TreatControlCAsInput = $h.CtrlC } catch { $null = $_ }
            try { [Console]::CursorVisible = $h.Cursor } catch { $null = $_ }
        }.GetNewClosure()
        # Solo escribe los renglones que cambiaron
        Dibujar = {
            param($lineas)
            try {
                if ([Console]::WindowWidth -ne $h.Ancho -or [Console]::WindowHeight -ne $h.Alto) { & $ubicar }
                $ancho = (& $medir).Ancho; $ahora = @()
                for ($i = 0; $i -lt $lineas.Count; $i++) {
                    $l = $lineas[$i]; $t = [string]$l.t; if ($t.Length -gt $ancho) { $t = $t.Substring(0, $ancho) }; $t = $t.PadRight($ancho)
                    $clave = "$($l.c)|$([bool]$l.i)|$t"; $ahora += $clave
                    if ($i -lt $h.Antes.Count -and [string]::Equals($h.Antes[$i], $clave, 'Ordinal')) { continue }
                    $c = $h.Colores; if ($l.i) { $c = (($c -band 15) -shl 4) -bor ($c -shr 4) } elseif ($l.c) { $c = ($c -band 0xF0) -bor [int][ConsoleColor]$l.c }
                    [OptimizerRebuild.Dibujo]::Renglon($h.Base + $i, $t, $c)
                }
                $h.Antes = $ahora
            }
            # La ventana cambió mientras se dibujaba: se vuelve a dibujar entera con la medida nueva
            catch [ArgumentException], [IO.IOException] { $h.Ancho = 0; Start-Sleep -Milliseconds 50 }
        }.GetNewClosure()
        LeerTecla = {
            while ($true) {
                if ([Console]::KeyAvailable) { return & $traducir ([Console]::ReadKey($true)) }
                if ([Console]::WindowWidth -ne $h.Ancho -or [Console]::WindowHeight -ne $h.Alto) { return @{ nombre = 'Tamano'; letra = '' } }
                Start-Sleep -Milliseconds 15
            }
        }.GetNewClosure()
        HayTecla = { [Console]::KeyAvailable }
        Vaciar = { while ([Console]::KeyAvailable) { [void][Console]::ReadKey($true) } }
        Cancelo = { while ([Console]::KeyAvailable) { if ((& $traducir ([Console]::ReadKey($true))).nombre -ceq 'Esc') { return $true } }; $false }.GetNewClosure() }
}

# Un renglón suelto, para lo que se dice antes de dibujar o cuando no se puede
function Write-Texto($App, [string]$Clave, $Datos = @{}, [string]$Color) {
    foreach ($l in Split-Linea (New-Linea $App $Clave $Datos).t 100) { & $App.Pantalla.Escribir $l $Color }
}
function Test-Tecla($App, [string]$Letra, [string]$Clave) { [string]::Equals($Letra, (Get-Texto $App.Catalogo.Textos $Clave), 'OrdinalIgnoreCase') }

# ---------- datos que se muestran ----------
function Format-Tamano($App, [long]$Bytes) { Get-Texto $App.Catalogo.Textos 'ui.formato.mb' @{ n = [Math]::Ceiling($Bytes / 1MB).ToString('N0', [Globalization.CultureInfo]::CurrentCulture) } }
function Format-Fecha([string]$Utc) {
    [DateTime]::Parse($Utc, [Globalization.CultureInfo]::InvariantCulture, [Globalization.DateTimeStyles]::RoundtripKind).ToLocalTime().ToString('g', [Globalization.CultureInfo]::CurrentCulture)
}
# Tipo: el del átomo o la entrada, para los que el objetivo no alcanza a distinguir
function Format-Objetivo($App, $Objetivo, [string]$Tipo) {
    $t = $App.Catalogo.Textos
    switch -CaseSensitive ($Tipo) {
        'comando' { return Get-Texto $t 'ui.objetivo.comando' @{ interprete = $Objetivo.interprete } }
        'appx' { return Get-Texto $t "ui.objetivo.app_$($Objetivo.ambito)" @{ nombre = $Objetivo.nombre } }
        'capacidad' { return Get-Texto $t 'ui.objetivo.capacidad' @{ nombre = $Objetivo.nombre } }
        'caracteristica_opcional' { return Get-Texto $t 'ui.objetivo.caracteristica' @{ nombre = $Objetivo.nombre } }
    }
    if (-not $Objetivo.colmena) {
        if (Test-EsTarea $Objetivo) { return Get-Texto $App.Catalogo.Textos 'ui.objetivo.tarea' @{ ruta = $Objetivo.carpeta + $Objetivo.nombre } }
        $k = 'ui.objetivo.servicio'; if ($Objetivo.por_usuario) { $k = 'ui.objetivo.servicio_por_usuario' }
        return Get-Texto $App.Catalogo.Textos $k @{ nombre = $Objetivo.nombre }
    }
    $c = $Objetivo.colmena; if ($Objetivo.destino -ceq 'usuario') { $c = 'HKCU' }
    $t = $c + '\' + $Objetivo.ruta; if ($Objetivo.nombre) { $t += '\' + $Objetivo.nombre }
    $t
}
# Un valor del registro: el de un estado previo o el que escribe un átomo
function Format-Valor($App, $De, [bool]$Existe) {
    if (-not $Existe) { return Get-Texto $App.Catalogo.Textos 'ui.valor.no_existe' }
    if (-not $De.ContainsKey('valor')) { return Get-Texto $App.Catalogo.Textos 'ui.valor.otro' @{ tipo = $De.crudo.tipo; n = $De.crudo.datos.Length / 2 } }
    $v = $De.valor
    if ($v -is [array]) { $v = [string]::Join(' | ', $v) }
    if ([string]$v -ceq '') { return Get-Texto $App.Catalogo.Textos 'ui.valor.vacio' }
    [Convert]::ToString($v, [Globalization.CultureInfo]::InvariantCulture)
}
# Cómo está o cómo queda un servicio, una tarea, una aplicación, una característica, una capacidad o un comando: De es un
# estado previo, o un átomo o su entrada
function Format-Equipo($App, $De) {
    $t = $App.Catalogo.Textos
    if ($De.accion -and $De.tipo -and 'appx', 'caracteristica_opcional', 'capacidad', 'comando' -ccontains $De.tipo) { return Get-Texto $t "ui.queda.$($De.tipo).$($De.accion)" }
    if ($De.ContainsKey('instalado')) { $k = 'ui.app.no_instalada'; if ($De.instalado) { $k = 'ui.app.instalada' }; $a = 'ui.app.no_aprovisionada'; if ($De.aprovisionado) { $a = 'ui.app.aprovisionada' }; return Get-Texto $t 'ui.app.estado' @{ instalada = (Get-Texto $t $k); aprovisionada = (Get-Texto $t $a) } }
    if ($De.ContainsKey('estado')) { return Get-Texto $t "ui.estado_paquete.$($De.estado)" }
    if ($De.ContainsKey('valor_inicial')) { return Get-Texto $t 'ui.comando.valor' @{ valor = $De.valor_inicial } }
    if ($De.ContainsKey('aplicado')) { return Get-Texto $t 'ui.comando.sin_valor' }
    $k = "ui.inicio.$($De.inicio)"
    if ($De.accion) { $k = "ui.inicio.$($De.valor)"; if ($De.accion -cne 'establecer_inicio') { $k = 'ui.tarea.deshabilitada'; if ($De.accion -ceq 'habilitar') { $k = 'ui.tarea.habilitada' } } }
    elseif ($De.ContainsKey('habilitada')) { $k = 'ui.tarea.deshabilitada'; if ($De.habilitada) { $k = 'ui.tarea.habilitada' } }
    Get-Texto $App.Catalogo.Textos $k
}
# Lo que había en un estado previo, o $null si solo decía si una clave existía
function Format-Previo($App, $Previo) {
    if ($Previo.ContainsKey('existia') -or $Previo.ContainsKey('instalado') -or $Previo.ContainsKey('estado') -or $Previo.ContainsKey('valor_inicial')) { Format-Equipo $App $Previo } elseif ($Previo.ContainsKey('valor_existia')) { Format-Valor $App $Previo $Previo.valor_existia }
}
function Format-Titulo($App, [string]$IdAtomo) {
    $k = "atomo.$IdAtomo.titulo"
    if (Test-Texto $App.Catalogo.Textos $k) { Get-Texto $App.Catalogo.Textos $k } else { Get-Texto $App.Catalogo.Textos 'ui.formato.sin_titulo' @{ id = $IdAtomo } }
}
# El texto de un error de una entrada, con sus datos
function Format-Error($App, $Problema, $Entrada) {
    $mio = $App.Sistema.UsuarioDestino; $u = ''; if ($mio) { $u = $mio.nombre }
    $o = $Entrada.objetivo_resuelto; if ($o -and $o.sid -and (-not $mio -or $o.sid -cne $mio.sid)) { $u = $o.sid }
    $detalle = $Problema.codigo; if ($Problema.mensaje) { $detalle = $Problema.mensaje }
    $objetivo = $Entrada.id_atomo; if ($o) { $objetivo = Format-Objetivo $App $o $Entrada.tipo }
    Get-Texto $App.Catalogo.Textos ('error.' + $Problema.codigo.ToLowerInvariant()) @{ objetivo = $objetivo; usuario = $u; detalle = $detalle }
}
# Un bloqueo o un aviso del motor, como línea. Los tamaños llegan en bytes
function Get-LineaAviso($App, $Aviso, [string]$Color = 'Yellow') {
    $d = @{}; foreach ($k in $Aviso.datos.Keys) { $d[$k] = $Aviso.datos[$k]; if ('libre', 'necesario' -ccontains $k) { $d[$k] = Format-Tamano $App $d[$k] } }
    New-Linea $App $Aviso.clave $d $Color
}
