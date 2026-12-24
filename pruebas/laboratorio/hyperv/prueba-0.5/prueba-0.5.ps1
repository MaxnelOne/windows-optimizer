<#
.SYNOPSIS
Prueba de la 0.5 en la VM limpia: los ajustes de ida y vuelta, revertir desde el respaldo, respaldos de versiones viejas,
lo que sigue aplicado tras reiniciar y que lo irreversible no se aplique sin elegirlo. Solo ASCII.

.DESCRIPTION
Maneja el motor del programa como lo hace la consola (Get-PlanDe, Invoke-Aplicar, Invoke-Revertir, Update-Estado y la
columna Ahora) y lee Windows por fuera con mediciones\estado-inicial.ps1, en otro proceso.
1. Cada ajuste, en cada valor que no es el que tiene: queda escrito y Ahora lo dice; al elegir "como viene Windows" (o el
   valor que tenia, si el ajuste no lo marca) queda escrito ese valor y Ahora lo dice. Si ya era el inicial, ademas el
   registro queda como al principio, salvo claves vacias: "como viene Windows" quita el valor, no la clave (ADR 0024).
   En tandas sin objetivos en comun.
2. Revertir el respaldo de la vuelta deja lo de la ida; revertir el de la ida deja la lectura inicial.
3. Respaldos hechos con las versiones publicadas de -Paquetes (huella comprobada) se revierten con la 0.5.
4. Una muestra (servicio, tarea, directiva y las caracteristicas) sigue aplicada despues de reiniciar.
5. Poner en Si un grupo o un tema no elige nada irreversible; la consola pide escribir la palabra para lo irreversible, y
   sin ella no cambia nada (quien confirma es la consola, no el motor); lo irreversible queda como estaba al final.
Las caracteristicas piden reiniciar: cada paso suyo (ida, vuelta, revertir vuelta, revertir ida) va en su fase, con un
reinicio entre medio (-Reinicios 4 en correr.ps1). Una falla de preparacion corta (exit 2); la de un ajuste se anota y
sigue. Si mas de 20 fallas tienen la misma causa, corta.
-Modo preparacion: solo prepara. ensayo: 7 ajustes de tipos distintos, sin reinicio. ensayo-reinicio: suma la impresora XPS
y los reinicios. todo: los 234. Un ajuste que aca no se ofrece (PowerShell 2) se anota como no disponible, no como falla.
Con -Cuenta interactivo en correr.ps1: optlab, sin haber iniciado sesion, no tiene los valores de cuenta que Windows
escribe en el primer inicio, y no sirve de "Windows limpio" para ellos.
Salida en OPTLAB_SALIDA: registro.txt (lo mismo que la consola) y resultado.json.
#>
param(
    # Carpeta con src\powershell y catalogo del programa que se prueba
    [Parameter(Mandatory)][string]$Programa,
    # mediciones\estado-inicial.ps1
    [Parameter(Mandatory)][string]$Lector,
    # Carpeta con los .zip publicados (Optimizer-Rebuild-X.Y.Z.zip)
    [string]$Paquetes = '',
    [ValidateSet('preparacion', 'ensayo', 'ensayo-reinicio', 'todo')][string]$Modo = 'ensayo',
    # Con -Modo todo, una parte que se corre sola desde el punto limpio (completa.ps1 las encadena y retoma): respaldos
    # viejos; ajustes sin reinicio, de a -Partes; o reinicio (caracteristicas y muestra)
    [ValidateSet('entera', 'respaldos', 'ajustes', 'reinicio')][string]$Etapa = 'entera',
    [int]$Parte = 1,
    [int]$Partes = 1
)
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\..\..\vm\control.psm1" -Force
Assert-Laboratorio

$fase = [int]$env:OPTLAB_FASE; if (-not $fase) { $fase = 1 }
$sal = $env:OPTLAB_SALIDA; $local = 'C:\OptLab\local'; [void][IO.Directory]::CreateDirectory($local)
$archivoEstado = "$local\prueba-0.5.xml"; $registro = "$sal\registro.txt"
$reloj = [Diagnostics.Stopwatch]::StartNew()
# Huellas publicadas (get.ps1 de cada version): 0.1.0 en 2cd5873, 0.2.0 en v0.2.0, 0.3.0 en v0.3.0, 0.4.0 en v0.4.0
$publicadas = [ordered]@{
    '0.1.0' = '312B25052363B96C6BC51AB29C91BA783F34C203CDB7D55AE20B4F335C50CE0A'
    '0.2.0' = 'FF3378C3D10BE0282AD37075637F06B048B3E685C127992099FE390B67140144'
    '0.3.0' = 'F453BBD0D13077B409D3360F00DC708A2E00D9D6240E295419873B0932B10674'
    '0.4.0' = 'B8CD7D038E9DFF6737DB9B5136300089DB281225664828D2A71249F1E2A6DC6D'
}

# Un proceso aparte, con su salida de error como texto (en 5.1, 2>&1 con Stop la volveria un error que corta)
function Invoke-Proceso([string]$Guion, [string[]]$Argumentos) {
    $ErrorActionPreference = 'Continue'
    $o = & "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -File $Guion @Argumentos 2>&1 | ForEach-Object { "$_" }
    @{ codigo = $LASTEXITCODE; texto = (@($o) -join ' ') }
}
function Write-Linea([string]$t) {
    $l = '{0} [f{1} {2,5}s] {3}' -f (Get-Date).ToString('HH:mm:ss'), $fase, [int]$reloj.Elapsed.TotalSeconds, $t
    [Console]::Out.WriteLine($l); [Console]::Out.Flush(); [IO.File]::AppendAllText($registro, "$l`n")
}
# Estado entre fases
if ($fase -gt 1) { $E = Import-Clixml $archivoEstado }
else { $E = @{ casos = New-Object Collections.ArrayList; modo = $Modo; datos = @{}; segundos = @{} } }
function Save-Estado { $E | Export-Clixml -LiteralPath $archivoEstado -Depth 10 }
$causas = @{}
function Add-Caso([string]$Punto, [string]$Que, [bool]$Bien, [string]$Nota = '', [string]$Causa = '') {
    [void]$E.casos.Add(@{ punto = $Punto; que = $Que; bien = $Bien; nota = $Nota; causa = $Causa; fase = $fase })
    Write-Linea ("{0} p{1} {2}{3}" -f $(if ($Bien) { 'bien' } else { 'MAL ' }), $Punto, $Que, $(if ($Nota) { " -- $Nota" } else { '' }))
    if (-not $Bien) {
        $k = "$Punto|$Causa|" + ($Nota -replace '[0-9a-f]{16}', '#' -replace '\d+', 'n')
        $causas[$k] = 1 + [int]$causas[$k]
        if ($causas[$k] -gt 20) { Write-Linea "CORTE: mas de 20 fallas con la misma causa: $k"; Save-Resultado 'cortado'; exit 1 }
    }
}
function Save-Resultado([string]$Estado) {
    $c = @($E.casos)
    $r = [ordered]@{
        estado = $Estado; modo = $E.modo; fase = $fase; segundos_fase = [int]$reloj.Elapsed.TotalSeconds; segundos = $E.segundos
        bien = @($c | Where-Object { $_.bien }).Count; mal = @($c | Where-Object { -not $_.bien }).Count
        por_punto = [ordered]@{}; fallas = @($c | Where-Object { -not $_.bien } | ForEach-Object { [ordered]@{ punto = $_.punto; que = $_.que; nota = $_.nota; causa = $_.causa; fase = $_.fase } })
        datos = $E.datos
    }
    foreach ($p in '0', '1', '2', '3', '4', '5') { $x = @($c | Where-Object { $_.punto -ceq $p }); $r.por_punto["p$p"] = "$(@($x | Where-Object { $_.bien }).Count) bien, $(@($x | Where-Object { -not $_.bien }).Count) mal" }
    [IO.File]::WriteAllText("$sal\resultado.json", ($r | ConvertTo-Json -Depth 6))
}
function Stop-Preparacion([string]$Motivo) { Add-Caso '0' "preparacion: $Motivo" $false '' 'prueba'; Save-Resultado 'falla_preparacion'; Write-Linea "CORTE en la preparacion: $Motivo"; exit 2 }

# ---------- el programa ----------
$sid = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
try {
    Import-Module "$Programa\src\powershell\OptimizerRebuild.psm1" -DisableNameChecking
    $cat = Open-Catalogo "$Programa\catalogo"
}
catch { Stop-Preparacion "no carga el programa: $($_.Exception.Message)" }
if (-not $cat) { Stop-Preparacion 'el catalogo no se pudo abrir (manifiesto o version)' }
function New-AppNueva { $s = New-Sistema $cat $sid; New-App $cat $s (Open-Sesion $s) $null }
# New-App lee los atomos de todo el catalogo (unos 30 s). Para armar planes alcanza con que se ofrece, que no cambia en la
# prueba: se lee entero una vez por fase, y cada paso abre de nuevo el sistema y los respaldos
$script:base = $null
function Get-Base { if (-not $script:base) { $script:base = New-AppNueva }; $script:base }
function New-AppCorta { $a = (Get-Base).Clone(); $a.Sistema = New-Sistema $cat $sid; $a.Sesion = Open-Sesion $a.Sistema; $a }
function Get-Objetivo($a) {
    $o = $a.objetivo
    switch ($a.tipo) {
        'registro' { "reg|$($o.colmena)|$($o.ruta)|$($o.nombre)".ToLowerInvariant() }
        'servicio' { "svc|$($o.nombre)".ToLowerInvariant() }
        'tarea_programada' { "tsk|$($o.carpeta)|$($o.nombre)".ToLowerInvariant() }
        default { "$($a.tipo)|$($o.nombre)".ToLowerInvariant() }
    }
}
function Get-AtomosAjuste([string]$Id) { @(foreach ($v in $cat.Ajustes[$Id].valores) { $v.atomos }) | Select-Object -Unique }
function Get-AtomosValor([string]$Id, [string]$Valor) { @(foreach ($v in $cat.Ajustes[$Id].valores) { if ($v.id -ceq $Valor) { $v.atomos } }) }

# ---------- lectura por fuera ----------
# id -> @{ texto (para comparar); e (el objeto) }
function Read-Windows([string[]]$Ids) {
    $ids = @($Ids | Select-Object -Unique)
    [IO.File]::WriteAllLines("$local\ids.txt", [string[]]$ids)
    $o = Invoke-Proceso $Lector @('-Catalogo', "$Programa\catalogo", '-Cuenta', 'local_admin', '-Punto', 'prueba', '-Sid', $sid, '-Salida', "$local\lectura.json", '-SoloIds', "$local\ids.txt")
    if ($o.codigo) { throw "el lector fallo ($($o.codigo)): $($o.texto)" }
    $m = @{}
    foreach ($e in ([IO.File]::ReadAllText("$local\lectura.json") | ConvertFrom-Json).atomos) { $m[$e.id] = @{ texto = ($e | ConvertTo-Json -Compress -Depth 5); e = $e } }
    $m
}
function ConvertTo-Textos($M) { $t = @{}; foreach ($k in $M.Keys) { $t[$k] = $M[$k].texto }; $t }
# $null si Windows tiene lo que pide el atomo; si no, que tiene
function Test-Atomo($a, $L) {
    $x = $L[$a.id]; if (-not $x) { return 'sin lectura' }; $e = $x.e
    $ok = switch ($a.tipo) {
        'registro' { if ($a.accion -ceq 'establecer_valor') { $e.igual_al_atomo -eq $true } else { $e.existe_valor -eq $false } }
        'servicio' { $i = if ($a.objetivo.por_usuario) { $e.plantilla.inicio } else { $e.inicio }; $i -ceq [string]$a.valor }
        'tarea_programada' { if ($a.accion -ceq 'deshabilitar') { $e.habilitada -eq $false } else { $e.habilitada -eq $true } }
        'caracteristica_opcional' { if ($a.accion -ceq 'deshabilitar') { "$($e.estado)" -match '^Disabl' } else { "$($e.estado)" -match '^Enabl' } }
        default { $false }
    }
    if ($ok) { return $null }
    "$($a.id) $($a.tipo)/$($a.accion): Windows tiene $($x.texto)"
}
# Las diferencias entre dos lecturas (textos) en esos ids
function Remove-Clave([string]$T) { $T -replace '"existe_clave":(true|false),', '' }
function Get-Diferencias($A, $B, $Ids) { @(foreach ($i in $Ids) { if ($A[$i] -cne $B[$i]) { "$i antes $($A[$i]) ahora $($B[$i])" } }) }

# ---------- aplicar y revertir como la consola ----------
function Invoke-Valores($Tokens, [string]$Que) {
    $app = New-AppCorta
    $p = Get-PlanDe $app @($Tokens)
    if ($p.conflictos) { return @{ error = "conflictos en el plan: $(@($p.conflictos | ForEach-Object { $_ -join '/' }) -join ', ')" } }
    $atomos = @($p.orden | ForEach-Object { $cat.PorId[$_] })
    Write-Linea "$Que : aplica $($atomos.Count) atomos de $(@($Tokens).Count) valores"
    $op = $app.Opciones.Clone(); $op.confirmados = @()
    $av = { param($ev, $d) if ($ev -ceq 'entrada' -and ($d.posicion % 25) -eq 0) { Write-Linea "  aplicando $($d.posicion + 1) de $($d.total)" } }
    $r = Invoke-Aplicar $app.Sistema $app.Sesion $atomos $av { $false } $op
    if ($r.causa) { return @{ error = "Invoke-Aplicar: $($r.causa) $(ConvertTo-Json $r.datos -Compress -Depth 4)" } }
    $mal = @($r.respaldo.Doc.entradas | Where-Object { 'aplicado', 'ya_estaba_aplicado' -cnotcontains $_.resultado } | ForEach-Object { "$($_.id_atomo) $($_.resultado) $($_.error.codigo)" })
    @{ error = $null; respaldo = [string]$r.respaldo.Doc.id; malas = $mal; atomos = @($p.orden); arrastrados = @($p.arrastrados) }
}
function Invoke-Reversion([string]$Respaldo, [string]$Que) {
    $app = New-AppCorta
    Write-Linea "$Que : revierte el respaldo $Respaldo"
    $r = Invoke-Revertir $app.Sistema $app.Sesion @(@{ id = $Respaldo }) $false
    if ($r.causa) { return @{ error = "Invoke-Revertir: $($r.causa) $(ConvertTo-Json $r.datos -Compress -Depth 4)" } }
    $mal = @($r.intentos | Where-Object { $_.intento.resultado -cne 'revertido' } | ForEach-Object { "$($_.entrada.id_atomo) $($_.intento.resultado) $($_.intento.error.codigo)" })
    @{ error = $null; malas = $mal; n = @($r.intentos).Count }
}
# Lo que dice el programa de cada ajuste, leyendo de nuevo. Con $App, lo que ya leyo esa. Con $Completa, como la consola:
# todo el catalogo. Si no, con las mismas funciones del motor pero solo los atomos de esos ajustes
function Get-Ahora($Ids, $App = $null, [switch]$Completa) {
    $m = @{}
    if (-not $App -and $Completa) { $App = New-AppNueva }
    elseif (-not $App) {
        $App = New-AppCorta; $App.Ajustes = @{}; $det = @{}; $lec = @{}
        foreach ($i in $Ids) {
            foreach ($x in Get-AtomosAjuste $i) {
                $at = $cat.PorId[$x]; $l = Get-Lectura $App.Sistema $at (Get-ObjetivoResuelto $at $sid); $det[$x] = $l.deteccion
                if (-not $l.codigo) { $lec[$x] = $l.captura }
            }
            $r = Get-EstadoAjuste $cat.Ajustes[$i] $det $App.Motivos $lec
            if ($r.estado -cne 'sin_ajuste') { $App.Ajustes[$i] = @{ ajuste = $cat.Ajustes[$i]; estado = $r.estado; valor = $r.valor } }
        }
    }
    foreach ($i in $Ids) { $a = $app.Ajustes[$i]; if ($a) { $m[$i] = @{ estado = $a.estado; valor = $a.valor; texto = (Get-AhoraAjuste $app $i) } } else { $m[$i] = @{ estado = 'no_se_ofrece'; valor = $null; texto = '' } } }
    $m
}

# ---------- que ajustes ----------
function Select-Ajustes($App) {
    $todos = @($cat.Ajustes.Keys | Sort-Object)
    if ($Modo -ceq 'todo') { return $todos }
    $xps = 'componentes.printing-xpsservices-features'
    $tipos = { param($id) @(foreach ($x in Get-AtomosAjuste $id) { $cat.PorId[$x].tipo }) | Select-Object -Unique | Sort-Object }
    $el = New-Object Collections.ArrayList
    foreach ($id in 'barra.busqueda-oculta', 'apariencia.oscuro-aplicaciones', 'actualizaciones.sin-compartir', 'diagnostico.volcado-chico') { if ($cat.Ajustes[$id]) { [void]$el.Add($id) } }
    if ($Modo -ceq 'ensayo-reinicio') { [void]$el.Add($xps) }
    $reglas = @(
        { param($id) ((& $tipos $id) -join ',') -ceq 'servicio' },
        { param($id) ((& $tipos $id) -join ',') -ceq 'tarea_programada' },
        { param($id) ((& $tipos $id) -join ',') -ceq 'registro,servicio,tarea_programada' }
    )
    foreach ($r in $reglas) { foreach ($id in $todos) { if ($el -cnotcontains $id -and $App.Ajustes[$id] -and (& $r $id)) { [void]$el.Add($id); break } } }
    @($el)
}
function Test-ConReinicio([string]$Id) { [bool]@(Get-AtomosAjuste $Id | Where-Object { $cat.PorId[$_].tipo -ceq 'caracteristica_opcional' }).Count }

function Invoke-Final {
    # 5. Lo irreversible quedo como estaba
    $p = @($E.datos.ini_peligro.Keys)
    if ($p.Count) { $l5 = ConvertTo-Textos (Read-Windows $p); $dif = Get-Diferencias $E.datos.ini_peligro $l5 $p; Add-Caso '5' "lo $($p.Count) que no se deshace o borra datos quedo como estaba al final" (-not $dif.Count) (@($dif | Select-Object -First 10) -join ' | ') 'producto' }
    # Todo lo de los ajustes probados, como al principio
    $todo = @(foreach ($id in $E.datos.seleccion) { Get-AtomosAjuste $id }) | Select-Object -Unique
    if ($todo) { $lt = ConvertTo-Textos (Read-Windows $todo); $dif = Get-Diferencias $E.datos.ini $lt $todo }
    if ($todo) { Add-Caso '2' "al terminar, los $($todo.Count) atomos de los ajustes probados estan como al principio" (-not $dif.Count) (@($dif | Select-Object -First 10) -join ' | ') 'producto' }
    $E.segundos["fase$fase"] = [int]$reloj.Elapsed.TotalSeconds
    $m = @($E.casos | Where-Object { -not $_.bien }).Count
    Save-Resultado $(if ($m) { 'falla' } else { 'ok' })
    Write-Linea "claves vacias que deja volver a como viene Windows: $(@($E.datos.claves_vacias | Where-Object { $_ }).Count)"
    Write-Linea "RESULTADO: $(@($E.casos).Count - $m) bien, $m mal"
    if ($m) { exit 1 } else { exit 0 }
}

# =====================================================================
if ($fase -eq 1) {
    # ---------- preparacion ----------
    Write-Linea "preparacion: modo $Modo, programa $Programa"
    if (@($cat.Ajustes.Keys).Count -ne 234) { Stop-Preparacion "el catalogo trae $(@($cat.Ajustes.Keys).Count) ajustes y se esperaban 234" }
    $resp = "$env:ProgramData\OptimizerRebuild\respaldos"
    if ((Test-Path $resp) -and @(Get-ChildItem $resp -Force).Count) { Stop-Preparacion "ya hay respaldos en $resp : la VM no esta limpia" }
    try { $app0 = Get-Base } catch { Stop-Preparacion "New-App: $($_.Exception.Message)" }
    if (@($app0.Eleccion).Count) { Stop-Preparacion "la eleccion no empieza vacia: $($app0.Eleccion -join ', ')" }
    $ofrecidos = @($cat.Ajustes.Keys | Where-Object { $app0.Ajustes[$_] })
    $noOfrecidos = @($cat.Ajustes.Keys | Where-Object { -not $app0.Ajustes[$_] } | Sort-Object | ForEach-Object { $id = $_; "$id (" + ((@(Get-AtomosAjuste $id | ForEach-Object { "$($app0.Motivos[$_])" }) | Select-Object -Unique) -join ',') + ')' })
    $E.datos.ajustes_ofrecidos = $ofrecidos.Count; $E.datos.ajustes_no_ofrecidos = $noOfrecidos
    Write-Linea "ajustes: 234 en el catalogo, $($ofrecidos.Count) se ofrecen aca"; foreach ($x in $noOfrecidos) { Write-Linea "  no disponible aca, no se prueba: $x" }
    $todosIds = @(foreach ($k in $cat.Ajustes.Keys) { Get-AtomosAjuste $k }) | Select-Object -Unique
    try { $t = [Diagnostics.Stopwatch]::StartNew(); $ini = Read-Windows $todosIds; $E.segundos.lectura_completa = [int]$t.Elapsed.TotalSeconds }
    catch { Stop-Preparacion "la lectura por fuera fallo: $($_.Exception.Message)" }
    Write-Linea "lectura inicial por fuera: $($ini.Count) atomos en $($E.segundos.lectura_completa) s"
    # Windows cambia cosas solo un rato despues de iniciar sesion (PcaSvc paso de manual a automatico retrasado): el punto de
    # comparacion es una lectura que se repite igual un minuto despues, y Ahora se lee en ese momento
    $E.datos.ini = ConvertTo-Textos $ini; $E.datos.cambio_solo = @()
    for ($vez = 1; $vez -le 6; $vez++) {
        Start-Sleep -Seconds 60
        $otra = ConvertTo-Textos (Read-Windows $todosIds); $dif = Get-Diferencias $E.datos.ini $otra $todosIds; $E.datos.ini = $otra
        if (-not $dif.Count) { break }
        $E.datos.cambio_solo += $dif; Write-Linea "Windows cambio solo $($dif.Count) en un minuto: $($dif -join ' | ')"
    }
    if ($dif.Count) { Stop-Preparacion 'Windows sigue cambiando solo despues de 6 lecturas' }
    Write-Linea 'lectura inicial estable: dos iguales con un minuto entre medio'
    $ahora0 = Get-Ahora @($cat.Ajustes.Keys); $E.datos.ahora_inicial = $ahora0
    $E.datos.sesion = (Get-Process -Id $PID).SessionId; $E.datos.ahora_por_estado = @{}
    foreach ($g in @($ofrecidos | Group-Object { $ahora0[$_].estado })) { $E.datos.ahora_por_estado[$g.Name] = $g.Count; Write-Linea "Ahora al empezar: $($g.Count) $($g.Name)$(if ($g.Name -cne 'actual') { ': ' + ($g.Group -join ', ') })" }
    # Se anota, no es falla: Ahora muestra el valor real aunque no sea el marcado (ADR 0024, M-02)
    $E.datos.distinto_de_lo_marcado = @(foreach ($id in ($ofrecidos | Sort-Object)) { $cv = @($cat.Ajustes[$id].valores | Where-Object { $_.como_viene_windows } | ForEach-Object { $_.id })[0]; if ($cv -and $ahora0[$id].estado -ceq 'actual' -and $ahora0[$id].valor -cne $cv) { "$id tiene $($ahora0[$id].valor), marcado $cv" } })
    Write-Linea "con otro valor que el marcado como viene Windows: $($E.datos.distinto_de_lo_marcado.Count) $($E.datos.distinto_de_lo_marcado -join '; ')"
    # Los paquetes viejos, con su huella
    $viejos = [ordered]@{}
    foreach ($v in $publicadas.Keys) {
        if ('entera', 'respaldos' -cnotcontains $Etapa) { break }
        $z = if ($Paquetes) { Join-Path $Paquetes "Optimizer-Rebuild-$v.zip" } else { '' }
        if (-not $z -or -not (Test-Path $z)) { $E.datos["paquete_$v"] = 'no esta'; Write-Linea "paquete $v : no esta (sin probar)"; continue }
        $h = (Get-FileHash $z -Algorithm SHA256).Hash
        if ($h -cne $publicadas[$v]) { Stop-Preparacion "la huella del paquete $v no es la publicada: $h" }
        $d = "$local\viejo-$v"; if (Test-Path $d) { Remove-Item $d -Recurse -Force }; Expand-Archive $z $d
        $viejos[$v] = (Get-ChildItem $d -Directory | Select-Object -First 1).FullName
        $E.datos["paquete_$v"] = "huella $h, como la publicada"; Write-Linea "paquete $v : huella publicada, $($viejos[$v])"
    }
    Add-Caso '0' "preparacion: programa, catalogo (234 ajustes, $($ofrecidos.Count) ofrecidos), lectura por fuera y $($viejos.Count) paquetes viejos" $true
    $E.segundos.preparacion = [int]$reloj.Elapsed.TotalSeconds
    if ($Modo -ceq 'preparacion') { Save-Resultado 'ok'; Write-Linea 'RESULTADO: preparacion OK'; exit 0 }

    $sel = @(Select-Ajustes $app0 | Where-Object { $app0.Ajustes[$_] })
    if ($Etapa -ceq 'respaldos') { $sel = @() }
    if ($Etapa -ceq 'ajustes') { $n = 0; $sel = @($sel | Where-Object { -not (Test-ConReinicio $_) } | Where-Object { ($n++ % $Partes) -eq ($Parte - 1) }) }
    Write-Linea "etapa $Etapa, parte $Parte de $Partes"
    $E.datos.etapa = "$Etapa $Parte/$Partes"; $E.datos.seleccion = $sel
    Write-Linea "ajustes a probar: $($sel.Count)"; if ($Modo -ceq 'ensayo') { foreach ($x in $sel) { Write-Linea "  $x ($($cat.Ajustes[$x].valores.Count) valores; $((@(Get-AtomosAjuste $x | ForEach-Object { $cat.PorId[$_].tipo }) | Select-Object -Unique) -join '+'))" } }

    # ---------- 3. respaldos de versiones viejas ----------
    $t3 = [Diagnostics.Stopwatch]::StartNew()
    [IO.File]::WriteAllLines("$local\conocidos.txt", [string[]]$todosIds)
    $usados = "$local\usados.txt"; if (Test-Path $usados) { Remove-Item $usados }
    # Que no pisen lo que se prueba despues
    [IO.File]::WriteAllLines($usados, [string[]]@(foreach ($x in $sel) { foreach ($y in Get-AtomosAjuste $x) { Get-Objetivo $cat.PorId[$y] } }))
    $deViejos = @()
    foreach ($v in $viejos.Keys) {
        Write-Linea "3. respaldo con la $v"
        $o = Invoke-Proceso "$PSScriptRoot\respaldo-viejo.ps1" @('-Paquete', $viejos[$v], '-Conocidos', "$local\conocidos.txt", '-Usados', $usados, '-Registro', '3', '-Equipo', '1', '-Salida', "$local\viejo-$v.json")
        Write-Linea "  $($o.texto)"
        if ($o.codigo) { Add-Caso '3' "la $v hace su respaldo" $false $o.texto 'prueba'; continue }
        $j = [IO.File]::ReadAllText("$local\viejo-$v.json") | ConvertFrom-Json
        $deViejos += @{ version = $v; respaldo = $j.respaldo; atomos = @($j.atomos); esquema = $j.version_esquema }
        $l = Read-Windows @($j.atomos); $no = @(@(foreach ($x in $j.atomos) { Test-Atomo $cat.PorId[$x] $l }) | Where-Object { $_ })
        Add-Caso '3' "la $v aplica $(@($j.atomos).Count) atomos con respaldo $($j.version_esquema)" (-not $no.Count) ($no -join ' | ') 'prueba'
    }
    if ($deViejos.Count) {
        $app = New-AppCorta; $ven = @($app.Sesion.Respaldos | ForEach-Object { [string]$_.Doc.id })
        foreach ($d in $deViejos) { Add-Caso '3' "la 0.5 lista el respaldo de la $($d.version)" ($ven -ccontains $d.respaldo) "ve $($ven.Count) respaldos" 'producto' }
        foreach ($d in @($deViejos)[($deViejos.Count - 1)..0]) {
            $rv = Invoke-Reversion $d.respaldo "3. revierte con la 0.5 el respaldo de la $($d.version)"
            # Una clave que creo una version anterior sigue hasta revertir esa: las claves se comparan al final
            $l = ConvertTo-Textos (Read-Windows $d.atomos); $dif = @($d.atomos | Where-Object { (Remove-Clave $E.datos.ini[$_]) -cne (Remove-Clave $l[$_]) } | ForEach-Object { "$_ antes $($E.datos.ini[$_]) ahora $($l[$_])" })
            $bien = -not $rv.error -and -not $rv.malas.Count -and -not $dif.Count
            Add-Caso '3' "la 0.5 revierte el respaldo $($d.esquema) de la $($d.version) y queda como al principio" $bien "$($rv.error) $($rv.malas -join ', ') $($dif -join ' | ')".Trim() 'producto'
        }
    }
    if ($deViejos.Count) {
        $x = @($deViejos | ForEach-Object { $_.atomos }); $dif = Get-Diferencias $E.datos.ini (ConvertTo-Textos (Read-Windows $x)) $x
        Add-Caso '3' "revertidos los $($deViejos.Count) respaldos, sus $($x.Count) atomos estan como al principio, claves incluidas" (-not $dif.Count) ($dif -join ' | ') 'producto'
    }
    $E.segundos.punto3 = [int]$t3.Elapsed.TotalSeconds

    # ---------- 5. lo irreversible ----------
    $t5 = [Diagnostics.Stopwatch]::StartNew(); $app = Get-Base
    $peligro = @($cat.Atomos | Where-Object { -not $app.Motivos[$_.id] -and (Get-Peligro $app $_) })
    $E.datos.irreversibles_visibles = @($peligro | ForEach-Object { $_.id })
    $nodos = @($app.Arbol.Nodos.Keys | Where-Object { -not $_.StartsWith('opcion:') } | Sort-Object)
    $conPeligro = @()
    foreach ($k in $nodos) {
        $i = $k.IndexOf(':'); $r = Switch-Eleccion $app @() $k.Substring(0, $i) $k.Substring($i + 1)
        $p = Get-PlanDe $app $r.Eleccion
        if ($p.orden) { $x = @($p.orden | Where-Object { Get-Peligro $app $cat.PorId[$_] }); if ($x.Count) { $conPeligro += "$k -> $($x -join ',')" } }
    }
    Add-Caso '5' "poner en Si cada uno de los $($nodos.Count) grupos y temas no elige nada de lo $($peligro.Count) que no se deshace o borra datos" (-not $conPeligro.Count) ($conPeligro -join ' | ') 'producto'
    $irr = @($peligro | Where-Object { $_.reversion.reversibilidad -ceq 'irreversible' -and $app.Detecciones[$_.id] -ceq 'no_aplicado' })
    if ($irr.Count) {
        # Quien pide confirmar es la consola (Show-Plan, P-46), no el motor. Con la tecla comun, Enter y Esc no tiene que aplicar
        $op = @($cat.Caracteristicas | Where-Object { $_.atomos -ccontains $irr[0].id })[0].id
        $app = New-AppCorta; $app.Eleccion = @($op); $txt = $cat.Textos; $palabra = Get-Texto $txt 'ui.tecla.confirmar_peligro'
        $cuadros = New-Object Collections.ArrayList; $cola = New-Object Collections.Queue
        $cola.Enqueue(@{ nombre = 'Letra'; letra = (Get-Texto $txt 'ui.tecla.confirmar') }); $cola.Enqueue(@{ nombre = 'Enter'; letra = '' })
        $app.Pantalla = @{ Vaciar = { }; HayTecla = { $false }; Cancelo = { $false }; Pausa = { }; Tamano = { @{ Ancho = 160; Alto = 50 } }
            Dibujar = { param($lineas) foreach ($x in $lineas) { [void]$cuadros.Add([string]$x.t) } }.GetNewClosure()
            LeerTecla = { if ($cola.Count) { $cola.Dequeue() } else { @{ nombre = 'Esc'; letra = '' } } }.GetNewClosure() }
        $antes = @(Get-ChildItem $resp -Force -ErrorAction SilentlyContinue).Count
        Show-Plan $app
        $despues = @(Get-ChildItem $resp -Force -ErrorAction SilentlyContinue).Count
        $pide = [bool]@($cuadros | Where-Object { $_.Contains($palabra) }).Count
        Add-Caso '5' "la consola pide escribir la palabra para $op ($($irr[0].tipo)/$($irr[0].accion)), y sin ella no aplica" ($pide -and $antes -eq $despues -and -not $cola.Count) "pide la palabra: $pide; respaldos antes $antes, despues $despues" 'producto'
    }
    $E.datos.ini_peligro = ConvertTo-Textos (Read-Windows @($peligro | ForEach-Object { $_.id }))
    $E.segundos.punto5_inicio = [int]$t5.Elapsed.TotalSeconds

    # ---------- 1 y 2. ajustes sin reinicio, en tandas ----------
    $t1 = [Diagnostics.Stopwatch]::StartNew()
    $sinR = @($sel | Where-Object { -not (Test-ConReinicio $_) }); $conR = @($sel | Where-Object { Test-ConReinicio $_ })
    # Para cada ajuste: el valor que tiene (v0), a cual se vuelve y que valores se prueban
    $plan = @{}
    foreach ($id in $sel) {
        $a = $ahora0[$id]; $v0 = if ($a.estado -ceq 'actual') { $a.valor } else { $null }
        $cv = @($cat.Ajustes[$id].valores | Where-Object { $_.como_viene_windows } | ForEach-Object { $_.id })[0]
        $vuelta = if ($cv) { $cv } else { $v0 }
        $vis = @($app0.Ajustes[$id].valores | ForEach-Object { $_.id })
        $plan[$id] = @{ v0 = $v0; vuelta = $vuelta; probar = @($vis | Where-Object { $_ -cne $v0 }); objetivos = @(Get-AtomosAjuste $id | ForEach-Object { Get-Objetivo $cat.PorId[$_] }) }
        if (-not $vuelta) { $E.datos.sin_vuelta = @($E.datos.sin_vuelta | Where-Object { $_ }) + $id; Write-Linea "  $id : no marca como viene Windows y ahora esta $($a.estado): solo se vuelve revirtiendo" }
    }
    $E.datos.plan = $plan
    $paraMuestra = $sinR; if ($Etapa -ceq 'reinicio') { $sinR = @() }
    $max = 0; foreach ($id in $sinR) { if ($plan[$id].probar.Count -gt $max) { $max = $plan[$id].probar.Count } }
    for ($ronda = 0; $ronda -lt $max; $ronda++) {
        # Tandas: ajustes sin objetivos en comun
        $tandas = New-Object Collections.ArrayList
        foreach ($id in $sinR) {
            if ($plan[$id].probar.Count -le $ronda) { continue }
            $puesto = $false
            foreach ($t in $tandas) { if (-not @($plan[$id].objetivos | Where-Object { $t.objetivos.ContainsKey($_) }).Count) { [void]$t.ids.Add($id); foreach ($o in $plan[$id].objetivos) { $t.objetivos[$o] = 1 }; $puesto = $true; break } }
            if (-not $puesto) { $n = @{ ids = (New-Object Collections.ArrayList); objetivos = @{} }; [void]$n.ids.Add($id); foreach ($o in $plan[$id].objetivos) { $n.objetivos[$o] = 1 }; [void]$tandas.Add($n) }
        }
        $nt = 0
        for ($ti = 0; $ti -lt $tandas.Count; $ti++) {
            $t = $tandas[$ti]; $nt++; $ids = @($t.ids); $q = "ronda $($ronda + 1), tanda $nt de $($tandas.Count) ($($ids.Count) ajustes)"
            $at = @(foreach ($id in $ids) { Get-AtomosAjuste $id }) | Select-Object -Unique
            # Ida
            $tok = @($ids | ForEach-Object { "$_=$($plan[$_].probar[$ronda])" })
            $ida = Invoke-Valores $tok "1. $q, ida"
            if ($ida.error) {
                # Un plan que choca: de a uno
                if ($ids.Count -gt 1 -and $ida.error -like 'conflictos*') { Write-Linea "  $($ida.error): se prueban de a uno" ; foreach ($id in $ids) { $u = New-Object Collections.ArrayList; [void]$u.Add($id); [void]$tandas.Add(@{ ids = $u; objetivos = @{} }) }; continue }
                foreach ($id in $ids) { Add-Caso '1' "$id = $($plan[$id].probar[$ronda]) se aplica" $false $ida.error 'producto' }; continue
            }
            if ($ida.arrastrados.Count) { Write-Linea "  arrastrados por dependencia: $($ida.arrastrados -join ', ')" }
            $l1 = Read-Windows $at; $ah1 = Get-Ahora $ids -Completa
            foreach ($id in $ids) {
                $v = $plan[$id].probar[$ronda]
                $no = @(@(foreach ($x in Get-AtomosValor $id $v) { if (-not $app0.Motivos[$x]) { Test-Atomo $cat.PorId[$x] $l1 } }) | Where-Object { $_ })
                $no += @($ida.malas | Where-Object { (Get-AtomosValor $id $v) -ccontains ($_ -split ' ')[0] })
                $okAhora = $ah1[$id].estado -ceq 'actual' -and $ah1[$id].valor -ceq $v
                Add-Caso '1' "$id = $v queda escrito y Ahora lo dice" (-not $no.Count -and $okAhora) (@($no) + @($(if (-not $okAhora) { "Ahora: $($ah1[$id].estado) $($ah1[$id].valor) '$($ah1[$id].texto)'" })) -join ' | ') 'producto'
            }
            # Vuelta: el valor de como viene Windows (o el que tenia)
            $conVuelta = @($ids | Where-Object { $plan[$_].vuelta -and $plan[$_].vuelta -cne $plan[$_].probar[$ronda] })
            $vu = $null
            if ($conVuelta.Count) {
                $vu = Invoke-Valores @($conVuelta | ForEach-Object { "$_=$($plan[$_].vuelta)" }) "1. $q, vuelta"
                $l2 = Read-Windows $at; $l2x = ConvertTo-Textos $l2; $ah2 = Get-Ahora $conVuelta
                foreach ($id in $conVuelta) {
                    $w = $plan[$id].vuelta; $suyos = @(Get-AtomosAjuste $id)
                    $no = @(@(foreach ($x in Get-AtomosValor $id $w) { if (-not $app0.Motivos[$x]) { Test-Atomo $cat.PorId[$x] $l2 } }) | Where-Object { $_ })
                    $no += @($vu.malas | Where-Object { (Get-AtomosValor $id $w) -ccontains ($_ -split ' ')[0] })
                    # Si se volvio al valor inicial, lo demas tampoco cambio. Una clave vacia que quedo se cuenta aparte
                    if ($w -ceq $plan[$id].v0) { $no += @($suyos | Where-Object { (Remove-Clave $E.datos.ini[$_]) -cne (Remove-Clave $l2x[$_]) } | ForEach-Object { "$_ antes $($E.datos.ini[$_]) ahora $($l2x[$_])" }) }
                    foreach ($x in $suyos) { if ($E.datos.ini[$x] -match '"existe_clave":false' -and $l2x[$x] -match '"existe_clave":true.*"existe_valor":false') { $E.datos.claves_vacias = @($E.datos.claves_vacias | Where-Object { $_ -and $_ -cne $x }) + $x } }
                    $okAhora = $ah2[$id].estado -ceq 'actual' -and $ah2[$id].valor -ceq $w
                    Add-Caso '1' "$id vuelve a '$w' y Ahora lo dice$(if ($w -cne $plan[$id].v0) { " (al empezar: $($ahora0[$id].estado) $($ahora0[$id].valor))" })" (-not $vu.error -and -not $no.Count -and $okAhora) ((@($vu.error) + $no + @($(if (-not $okAhora) { "Ahora: $($ah2[$id].estado) $($ah2[$id].valor) '$($ah2[$id].texto)'" })) | Where-Object { $_ }) -join ' | ') 'producto'
                }
            }
            # 2. Revertir: la vuelta deja lo de la ida; la ida deja lo inicial
            $t1x = ConvertTo-Textos $l1
            if ($vu -and -not $vu.error) {
                $rv = Invoke-Reversion $vu.respaldo "2. $q, revierte la vuelta"
                $l3 = ConvertTo-Textos (Read-Windows $at); $dif = Get-Diferencias $t1x $l3 $at
                Add-Caso '2' "$q : revertir la vuelta deja lo de la ida ($($ids.Count) ajustes)" (-not $rv.error -and -not $rv.malas.Count -and -not $dif.Count) ((@($rv.error) + $rv.malas + $dif | Where-Object { $_ }) -join ' | ') 'producto'
            }
            $rv = Invoke-Reversion $ida.respaldo "2. $q, revierte la ida"
            $l4 = ConvertTo-Textos (Read-Windows $at); $dif = Get-Diferencias $E.datos.ini $l4 $at
            Add-Caso '2' "$q : revertir la ida deja lo inicial ($($ids.Count) ajustes)" (-not $rv.error -and -not $rv.malas.Count -and -not $dif.Count) ((@($rv.error) + $rv.malas + $dif | Where-Object { $_ }) -join ' | ') 'producto'
            $ah4 = Get-Ahora $ids; $malA = @($ids | Where-Object { $ah4[$_].estado -cne $ahora0[$_].estado -or $ah4[$_].valor -cne $ahora0[$_].valor } | ForEach-Object { "$_ $($ah4[$_].estado) $($ah4[$_].valor)" })
            Add-Caso '2' "$q : despues de revertir, Ahora dice lo mismo que al principio" (-not $malA.Count) ($malA -join ' | ') 'producto'
            Save-Estado
        }
    }
    $E.segundos.puntos12_sin_reinicio = [int]$t1.Elapsed.TotalSeconds
    if ($Modo -ceq 'ensayo' -or 'respaldos', 'ajustes' -ccontains $Etapa) { Invoke-Final }

    # ---------- 4. muestra que sigue tras reiniciar, y caracteristicas (ida) ----------
    $muestra = @()
    foreach ($r in @({ param($id) ((@(Get-AtomosAjuste $id | ForEach-Object { $cat.PorId[$_].tipo }) | Select-Object -Unique) -join ',') -ceq 'servicio' },
            { param($id) @(Get-AtomosAjuste $id | ForEach-Object { $cat.PorId[$_].tipo }) -ccontains 'tarea_programada' },
            { param($id) @(Get-AtomosAjuste $id | Where-Object { $cat.PorId[$_].efectos.directiva.es_directiva }).Count })) {
        $c = @($paraMuestra | Where-Object { $muestra -cnotcontains $_ -and $plan[$_].probar.Count -and (& $r $_) })[0]; if ($c) { $muestra += $c }
    }
    if ($Etapa -ceq 'reinicio') { $E.datos.seleccion = @($muestra) + $conR }
    $E.datos.muestra = $muestra; $E.datos.con_reinicio = $conR
    # Dos respaldos: la muestra (se revierte tras el primer reinicio) y las caracteristicas (siguen su camino)
    foreach ($par in @(@('m', $muestra), @('c', $conR))) {
        $ids = @($par[1]); if (-not $ids.Count) { continue }
        $ida = Invoke-Valores @($ids | ForEach-Object { "$_=$($plan[$_].probar[0])" }) "4. ida de $(if ($par[0] -ceq 'm') { 'la muestra' } else { 'las caracteristicas' }) ($($ids -join ', '))"
        if ($ida.error) { foreach ($id in $ids) { Add-Caso '1' "$id = $($plan[$id].probar[0]) se aplica" $false $ida.error 'producto' }; continue }
        $E.datos["r4$($par[0])"] = $ida.respaldo
        $at = @(foreach ($id in $ids) { Get-AtomosAjuste $id }) | Select-Object -Unique
        $l = Read-Windows $at; $ah = Get-Ahora $ids
        foreach ($id in $ids) {
            $v = $plan[$id].probar[0]; $no = @(@(foreach ($x in Get-AtomosValor $id $v) { if (-not $app0.Motivos[$x]) { Test-Atomo $cat.PorId[$x] $l } }) | Where-Object { $_ })
            $no += @($ida.malas | Where-Object { (Get-AtomosValor $id $v) -ccontains ($_ -split ' ')[0] })
            Add-Caso '1' "$id = $v queda escrito antes de reiniciar (Ahora: $($ah[$id].estado) '$($ah[$id].texto)')" (-not $no.Count) ($no -join ' | ') 'producto'
        }
    }
    $E.segundos.fase1 = [int]$reloj.Elapsed.TotalSeconds
    Save-Estado; Save-Resultado 'fase1'
    Write-Linea 'fase 1 terminada: reinicio para ver la muestra y las caracteristicas'; exit 3010
}

$conR = @($E.datos.con_reinicio); $muestra = @($E.datos.muestra); $plan = $E.datos.plan
$atM = @(foreach ($id in $muestra) { Get-AtomosAjuste $id }) | Select-Object -Unique
$atR = @(foreach ($id in $conR) { Get-AtomosAjuste $id }) | Select-Object -Unique
# Lo que dice Windows de las caracteristicas comparado con una lectura guardada, y lo que dice Ahora comparado con lo inicial
function Test-Caracteristicas([string]$Punto, [string]$Que, $Contra, [bool]$AhoraInicial) {
    if (-not $conR.Count) { return }
    $l = ConvertTo-Textos (Read-Windows $atR); $ah = Get-Ahora $conR
    foreach ($id in $conR) {
        $dif = Get-Diferencias $Contra $l @(Get-AtomosAjuste $id)
        $okA = $true; $nA = ''
        if ($AhoraInicial) { $okA = $ah[$id].estado -ceq $E.datos.ahora_inicial[$id].estado -and $ah[$id].valor -ceq $E.datos.ahora_inicial[$id].valor; $nA = "Ahora: $($ah[$id].estado) $($ah[$id].valor) '$($ah[$id].texto)'" }
        Add-Caso $Punto "$id $Que" (-not $dif.Count -and $okA) ((@($dif) + @($(if (-not $okA) { $nA })) | Where-Object { $_ }) -join ' | ') 'producto'
    }
}
function Stop-Fase([string]$Que) { $E.segundos["fase$fase"] = [int]$reloj.Elapsed.TotalSeconds; Save-Estado; Save-Resultado "fase$fase"; Write-Linea "fase $fase terminada: $Que"; exit 3010 }

function Invoke-RevertirIda {
    $rv = Invoke-Reversion $E.datos.r4c '2. revierte la ida de las caracteristicas'
    if ($rv.error -or $rv.malas.Count) { Add-Caso '2' 'revertir la ida de las caracteristicas' $false ((@($rv.error) + $rv.malas | Where-Object { $_ }) -join ' | ') 'producto' }
    $E.datos.siguiente = 'ver_rev_ida'; Stop-Fase 'reinicio para ver la reversion de la ida de las caracteristicas'
}
# Un paso por fase; el que sigue queda guardado
if (-not $E.datos.siguiente) { $E.datos.siguiente = 'ver_ida' }
while ($true) {
    switch ($E.datos.siguiente) {
        'ver_ida' {
            # 4. Lo aplicado sigue tras reiniciar, por fuera y en Ahora
            $ids = @(@($muestra | Where-Object { $E.datos.r4m }) + @($conR | Where-Object { $E.datos.r4c }))
            if ($ids.Count) {
                $at = @(foreach ($id in $ids) { Get-AtomosAjuste $id }) | Select-Object -Unique
                $l = Read-Windows $at; $ah = Get-Ahora $ids; $E.datos.lA = ConvertTo-Textos $l
                foreach ($id in $ids) {
                    $v = $plan[$id].probar[0]
                    $no = @(@(foreach ($x in Get-AtomosValor $id $v) { Test-Atomo $cat.PorId[$x] $l }) | Where-Object { $_ })
                    $pend = @(Get-AtomosValor $id $v | Where-Object { "$($l[$_].e.estado)" -match 'Pending' })
                    $okAhora = $ah[$id].estado -ceq 'actual' -and $ah[$id].valor -ceq $v
                    Add-Caso '4' "$id = $v sigue despues de reiniciar y Ahora lo dice" (-not $no.Count -and -not $pend.Count -and $okAhora) ((@($no) + @($pend | ForEach-Object { "$_ sigue pendiente de reinicio" }) + @($(if (-not $okAhora) { "Ahora: $($ah[$id].estado) $($ah[$id].valor) '$($ah[$id].texto)'" })) | Where-Object { $_ }) -join ' | ') 'producto'
                }
            }
            if ($E.datos.r4m) {
                $rv = Invoke-Reversion $E.datos.r4m '2. revierte la muestra despues de reiniciar'
                $l2 = ConvertTo-Textos (Read-Windows $atM); $dif = Get-Diferencias $E.datos.ini $l2 $atM
                Add-Caso '2' "revertir despues de reiniciar deja la muestra como al principio ($($muestra.Count) ajustes)" (-not $rv.error -and -not $rv.malas.Count -and -not $dif.Count) ((@($rv.error) + $rv.malas + $dif | Where-Object { $_ }) -join ' | ') 'producto'
            }
            # Caracteristicas: vuelta a como viene Windows (o al valor que tenian)
            $conV = @($conR | Where-Object { $E.datos.r4c -and $plan[$_].vuelta -and $plan[$_].vuelta -cne $plan[$_].probar[0] })
            if ($conV.Count) {
                $vu = Invoke-Valores @($conV | ForEach-Object { "$_=$($plan[$_].vuelta)" }) '1. vuelta de las caracteristicas'
                if (-not $vu.error) { $E.datos.rV = $vu.respaldo; $E.datos.siguiente = 'ver_vuelta'; Stop-Fase 'reinicio para ver la vuelta de las caracteristicas' }
                foreach ($id in $conV) { Add-Caso '1' "$id vuelve a '$($plan[$id].vuelta)'" $false $vu.error 'producto' }
            }
            if ($E.datos.r4c) { Invoke-RevertirIda }
            $E.datos.siguiente = 'final'
        }
        'ver_vuelta' {
            Test-Caracteristicas '1' 'vuelve a como viene Windows y queda como Windows limpio (tras reiniciar)' $E.datos.ini $true
            $rv = Invoke-Reversion $E.datos.rV '2. revierte la vuelta de las caracteristicas'
            if ($rv.error -or $rv.malas.Count) { Add-Caso '2' 'revertir la vuelta de las caracteristicas' $false ((@($rv.error) + $rv.malas | Where-Object { $_ }) -join ' | ') 'producto' }
            $E.datos.siguiente = 'ver_rev_vuelta'; Stop-Fase 'reinicio para ver la reversion de la vuelta'
        }
        'ver_rev_vuelta' {
            Test-Caracteristicas '2' 'revertir la vuelta deja lo de la ida (tras reiniciar)' $E.datos.lA $false
            Invoke-RevertirIda
        }
        'ver_rev_ida' {
            Test-Caracteristicas '2' 'revertir la ida deja lo inicial (tras reiniciar)' $E.datos.ini $true
            $E.datos.siguiente = 'final'
        }
        'final' { Invoke-Final }
    }
}
