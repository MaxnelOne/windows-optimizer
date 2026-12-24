# Aplica y revierte de verdad, dentro de la VM del laboratorio. ESCRIBE EN EL REGISTRO, LOS SERVICIOS Y LAS TAREAS: fuera de la VM el
# control termina el proceso. Se lanza desde la raíz del repo:
#   powershell -NoProfile -ExecutionPolicy Bypass -File pruebas\laboratorio\laboratorio.ps1 -Script pruebas\pester\vm\ida-y-vuelta.ps1 -Incluir src\powershell,catalogo,pruebas\pester
# Con -PowerShell7 al final, lo mismo en PowerShell 7.
# Maneja el lanzador real en una consola real, con flechas, espacio y letras. El programa corre como administrador y los cambios van a otra cuenta,
# común, así que también prueba RF-05.
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\..\..\laboratorio\vm\control.psm1" -Force
Assert-Laboratorio
Import-Module "$PSScriptRoot\..\..\laboratorio\vm\cuentas.psm1" -Force
Import-Module "$PSScriptRoot\..\teclado.psm1"
Import-Module "$env:OPTLAB_REPO\src\powershell\OptimizerRebuild.psm1" -DisableNameChecking
. "$PSScriptRoot\..\recorrido.ps1"
# Avance mientras corre un paso largo (T-030): un renglón por átomo y, si pasan 30 s sin ninguno, otro con el paso y el tiempo.
# Lo escribe un hilo aparte directo en la salida, sin esperar al final; no toca lo que se mide
if (-not ('AvanceVm' -as [type])) {
    Add-Type -TypeDefinition @"
public static class AvanceVm {
    static readonly object k = new object(); static System.Threading.Timer t; static string paso = "";
    static System.Diagnostics.Stopwatch desde = System.Diagnostics.Stopwatch.StartNew(), callado = System.Diagnostics.Stopwatch.StartNew();
    public static string Archivo;
    public static void Escribir(string s) { lock (k) { System.Console.Out.WriteLine(s); System.Console.Out.Flush(); callado.Restart(); if (Archivo != null) System.IO.File.AppendAllText(Archivo, s + "\n"); } }
    public static void Paso(string s) { lock (k) { paso = s; desde.Restart(); } Escribir(s); }
    public static void Atomo(string s) { Escribir("  " + s); }
    public static void Empezar() { if (t == null) t = new System.Threading.Timer(Latir, null, 1000, 1000); }
    static void Latir(object o) { string s = null; lock (k) { if (paso.Length > 0 && callado.Elapsed.TotalSeconds >= 30) s = paso + " (sigue: " + (int)desde.Elapsed.TotalSeconds + " s)"; } if (s != null) Escribir(s); }
}
"@
}
[AvanceVm]::Empezar()
function New-PorAtomo([string]$Verbo) { { param($evento, $datos) if ($evento -ceq 'entrada') { [AvanceVm]::Atomo("$Verbo $($datos.posicion + 1) de $($datos.total): $($datos.entrada.id_atomo)") } }.GetNewClosure() }
[AvanceVm]::Paso('carga la cuenta de la persona')

# Invoke-Teclas abre el programa con la misma versión de PowerShell que corre esta prueba
$ps = [Diagnostics.Process]::GetCurrentProcess().MainModule.FileName; $programa = "$env:OPTLAB_REPO\src\powershell\Optimizador.ps1"
$tmp = "$env:TEMP\ida-y-vuelta"; [void][IO.Directory]::CreateDirectory($tmp)
$r = [ordered]@{ resultado = ''; powershell = "$($PSVersionTable.PSVersion.Major).$($PSVersionTable.PSVersion.Minor)"; casos = @(); ocultas = @(); fallidos = @(); distintos = @(); cambiaron_solos = @() }
function Add-Caso([string]$Nombre, [bool]$Bien, [string]$Nota = '') {
    $r.casos += [ordered]@{ caso = $Nombre; bien = $Bien }
    "$(if ($Bien) { 'bien' } else { 'MAL ' }) $Nombre $Nota"
}

# La cuenta que "abrió el programa", con su registro cargado mientras dura la prueba
$persona = New-CuentaLab 'persona'
$tarea = Start-ComoCuenta $persona "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe" '-NoProfile -Command Start-Sleep 3600'
$sid = $persona.Sid; $yo = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
$w = [Diagnostics.Stopwatch]::StartNew()
while (-not (Get-UsuarioDestino $sid) -or -not (Test-Path "Registry::HKEY_USERS\$sid\Software\Microsoft\Windows\CurrentVersion")) { if ($w.Elapsed.TotalSeconds -gt 120) { throw 'no se cargó la cuenta' }; Start-Sleep 1 }

# Foto completa de una cuenta, hecha con reg.exe y no con el motor
function Get-Foto([string]$Cual) {
    $f = "$tmp\foto.reg"; & "$env:SystemRoot\System32\reg.exe" export "HKU\$Cual" $f /y | Out-Null
    if ($LASTEXITCODE) { throw "reg export: $LASTEXITCODE" }
    [IO.File]::ReadAllText($f)
}
# Windows termina de preparar las cuentas un rato después, y la primera vez que se abre una consola. Eso no es del
# programa: se abre una que no lo usa y se espera a que las dos cuentas no cambien durante 20 segundos
[void](Invoke-Teclas 'Write-Host listo' @('espera listo'))
$w.Reset(); $w.Start(); $igual = 0; $foto = ''
while ($igual -lt 4) {
    if ($w.Elapsed.TotalSeconds -gt 180) { throw 'las cuentas no dejan de cambiar' }
    Start-Sleep 5; $f = (Get-Foto $sid) + (Get-Foto $yo); if ($f -ceq $foto) { $igual++ } else { $igual = 0; $foto = $f }
}
# Lo mismo de las claves de HKLM que toca el catálogo y de todas las que las contienen, leídas con .NET
function Get-FotoMaquina {
    $l = New-Object Collections.ArrayList; $ya = @{}
    foreach ($a in $catalogo.Atomos) {
        if ($a.objetivo.colmena -cne 'HKLM') { continue }
        $partes = $a.objetivo.ruta.Split('\')
        for ($n = 1; $n -le $partes.Length; $n++) {
            $c = [string]::Join('\', $partes, 0, $n).ToLowerInvariant(); $hoja = $n -eq $partes.Length
            if ($ya["$hoja $c"]) { continue }; $ya["$hoja $c"] = 1
            $k = [Microsoft.Win32.Registry]::LocalMachine.OpenSubKey($c); [void]$l.Add("$c $($null -ne $k)"); if (-not $k) { continue }
            if ($hoja) { foreach ($v in $k.GetValueNames()) { [void]$l.Add("$c | $v = $($k.GetValueKind($v)) $(@($k.GetValue($v, $null, 'DoNotExpandEnvironmentNames')) -join ' ')") } }
            $k.Dispose()
        }
    }
    [string]::Join("`n", @($l | Sort-Object))
}
# El inicio de los servicios y las tareas del catálogo, sin pasar por el motor: del registro y con CIM. @{} de clave -> texto
function Get-Equipo {
    $e = @{}
    foreach ($a in $catalogo.Atomos) {
        $o = $a.objetivo
        if ($a.tipo -ceq 'servicio') {
            $k = [Microsoft.Win32.Registry]::LocalMachine.OpenSubKey("SYSTEM\CurrentControlSet\Services\$($o.nombre)"); if (-not $k) { $e[$a.id] = 'no está'; continue }
            $e[$a.id] = "Start $($k.GetValue('Start')) DelayedAutostart $($k.GetValue('DelayedAutostart')) FailureActions $(@($k.GetValue('FailureActions')) -join ' ') Type $($k.GetValue('Type')) ImagePath $($k.GetValue('ImagePath'))"; $k.Dispose()
        }
        if ($a.tipo -ceq 'tarea_programada') { $x = Get-ScheduledTask -TaskPath $o.carpeta -TaskName $o.nombre -ErrorAction SilentlyContinue; $e[$a.id] = 'no está'; if ($x) { $e[$a.id] = "habilitada $($x.Settings.Enabled)" } }
    }
    $e
}
function Get-FotoEquipo { $e = Get-Equipo; [string]::Join("`n", @($e.Keys | Sort-Object | ForEach-Object { "$_ $($e[$_])" })) }
function Get-Todas { (Get-Foto $sid) + "`n" + (Get-FotoMaquina) + "`n" + (Get-FotoEquipo) }
function Get-Diferencia([string]$A, [string]$B) { @(Compare-Object $A.Split("`n") $B.Split("`n") | Select-Object -First 6 | ForEach-Object { "$($_.SideIndicator) $($_.InputObject.Trim())" }) -join ' | ' }
# Maneja el programa con teclas. El texto es el de todas sus fotos
function Invoke-Programa([string[]]$Pasos) {
    $x = Invoke-Teclas "& '$programa' -UsuarioDestinoSid $sid" $Pasos
    $t = @($x.fotos.Values) -join "`n"; if ($x.codigo -lt 0) { $t += $x.fin }
    @{ codigo = $x.codigo; texto = $t }
}
$catalogo = Open-Catalogo "$env:OPTLAB_REPO\catalogo"
# Los átomos que están como pide el catálogo, leídos sin el motor
function Get-Aplicados {
    $equipo = Get-Equipo; $inicio = @{ deshabilitado = 4; manual = 3; automatico = 2; automatico_retrasado = 2 }
    foreach ($a in $catalogo.Atomos) {
        if ($a.tipo -ceq 'servicio') { if ($equipo[$a.id].StartsWith("Start $($inicio[$a.valor]) ")) { $a.id }; continue }
        if ($a.tipo -ceq 'tarea_programada') { if ($equipo[$a.id] -ceq "habilitada $($a.accion -ceq 'habilitar')") { $a.id }; continue }
        if ($a.objetivo.colmena -ceq 'HKCU') { $k = [Microsoft.Win32.Registry]::Users.OpenSubKey("$sid\$($a.objetivo.ruta)") } else { $k = [Microsoft.Win32.Registry]::LocalMachine.OpenSubKey($a.objetivo.ruta) }
        if (-not $k) { continue }
        $v = $k.GetValue($a.objetivo.nombre); if ($null -ne $v -and "$($k.GetValueKind($a.objetivo.nombre)) $v" -ceq "$(@{ REG_DWORD = 'DWord'; REG_SZ = 'String' }[$a.tipo_dato]) $($a.valor)") { $a.id }
        $k.Dispose()
    }
}
[AvanceVm]::Paso('lee el equipo y arma los planes')
# Lo que este equipo muestra, para saber qué teclas hacen falta
$sim = ConvertTo-Simulado (New-Sistema $catalogo $sid) $catalogo.Atomos; $app = New-App $catalogo $sim (Open-Sesion $sim) @{}; $todo = Get-Todo $app
$r.ocultas = @($catalogo.Atomos | Where-Object { $app.Motivos[$_.id] } | ForEach-Object { "$($_.id) $($app.Motivos[$_.id])" })
"edición $($app.Sistema.Entorno.edition_id) $($app.Sistema.Entorno.build); $($app.Arbol.Visibles.Count) opciones; ocultos: $(if ($r.ocultas) { $r.ocultas -join ', ' } else { 'ninguno' })"
$plan = @((Get-PlanDe $app $todo.Marcadas).orden); $plan2 = @((Get-PlanDe $app $todo.Faltan).orden)
$nuevos = @($plan | Where-Object { $catalogo.PorId[$_].tipo -cne 'registro' }); "servicios y tareas en el plan: $($nuevos.Count). Al empezar: "; Get-FotoEquipo
$principal = 'espera Esc: salir'
function Get-PasosAplicar($Ids, [int]$Cuantas) {
    @($principal) + @(ConvertTo-Pasos (Get-Recorrido $app $Ids)) + @("espera ($Cuantas en Sí", 'letra a', 'espera Lo que se va a hacer', 'letra s', 'espera Para deshacer estos cambios', 'foto resultado', 'tecla Enter', $principal, 'tecla Esc')
}
# El respaldo más nuevo y todos sus cambios ya vienen marcados
$deshacer = 'letra r', 'espera Elegí qué respaldos', 'tecla Enter', 'espera Elegí qué cambios', 'tecla Enter', 'espera Lo que se va a revertir', 'letra s', 'espera Resultado', 'foto revertido', 'tecla Enter', $principal, 'tecla Esc'
$revertir = @($principal) + $deshacer
$traslacorte = @('espera Antes de empezar', 'foto aviso', 'tecla Enter', $principal) + $deshacer
$real = New-Object OptimizerRebuild.RegistroWindows

foreach ($vuelta in 'limpia', 'con datos raros') {
    if ($vuelta -ceq 'con datos raros') {
        # Tipos equivocados, textos sin cierre, tipos que no existen y valores vacíos: tienen que volver igual
        $raros = @(1, '31003200'), @(4, '0100'), @(0, ''), @(3, '00ff10'), @(7, '610000'), @(305419896, 'aabb'), @(2, '2500540045004d0050002500'), @(11, '0100000000000000')
        $i = 0; foreach ($a in $catalogo.Atomos) { if ($a.objetivo.colmena -cne 'HKCU') { continue }; $x = $raros[$i++ % $raros.Count]; $k = "HKU\$sid\$($a.objetivo.ruta)"; if ($real.CrearClave($k) -or $real.Escribir($k, $a.objetivo.nombre, $x[0], $x[1])) { throw 'no se pudo sembrar' } }
    }
    $pasadas = @(, @('todo', $todo.Ids, $todo.Marcadas.Count, $plan)); if ($vuelta -ceq 'limpia') { $pasadas += , @('las que se excluyen', $todo.Faltan, $todo.Faltan.Count, $plan2) }
    foreach ($x in $pasadas) {
        $antes = Get-Todas; $mio = Get-Foto $yo; $base = @(Get-Aplicados)
        $n = "$($vuelta), $($x[0])"; [AvanceVm]::Paso("$($n): aplica $($x[3].Count) átomos con el programa")
        $s = Invoke-Programa (Get-PasosAplicar $x[1] $x[2]); $hay = @(Get-Aplicados)
        $doc = @(Get-ChildItem "$env:ProgramData\OptimizerRebuild\respaldos" -Directory | Sort-Object CreationTimeUtc | Select-Object -Last 1 | ForEach-Object { [IO.File]::ReadAllText("$($_.FullName)\respaldo.json") | ConvertFrom-Json })[0]
        $no = @($doc.entradas | Where-Object { 'aplicado', 'ya_estaba_aplicado' -cnotcontains $_.resultado }); $r.fallidos += @($no | ForEach-Object { "$n $($_.id_atomo) $($_.resultado) $($_.error.codigo)" })
        $distintos = @($x[3] | Where-Object { $hay -cnotcontains $_ -and @($no | ForEach-Object { $_.id_atomo }) -cnotcontains $_ }); $r.distintos += @($distintos | ForEach-Object { "$n $_" })
        Add-Caso "$($n): aplica $($x[3].Count) átomos" ($s.codigo -eq 0 -and -not $distintos.Count -and -not $no.Count) "antes $(@($x[3] | Where-Object { $base -ccontains $_ }).Count), después $(@($x[3] | Where-Object { $hay -ccontains $_ }).Count), fallidos: $(@($no | ForEach-Object { "$($_.id_atomo) $($_.error.codigo)" }) -join ', '), distintos: $($distintos -join ', ') $(if ($s.codigo) { $s.texto })"
        # ¿Algo los cambia solo?
        [AvanceVm]::Paso("$($n): espera 20 s por si algo los cambia solo")
        Start-Sleep 20; $luego = @(Get-Aplicados); $solos = @($hay | Where-Object { $luego -cnotcontains $_ }); $r.cambiaron_solos += @($solos | ForEach-Object { "$n $_" }); if ($solos.Count) { "     cambiaron solos: $($solos -join ', ')" }
        [AvanceVm]::Paso("$($n): revierte con el programa")
        $s2 = Invoke-Programa $revertir; $ahora = Get-Todas
        Add-Caso "$($n): revertir deja todo idéntico" ($s2.codigo -eq 0 -and $ahora -ceq $antes) "código $($s2.codigo) $(if ($s2.codigo) { $s2.texto }) $(Get-Diferencia $antes $ahora)"
        Add-Caso "$($n): la cuenta que administra no cambia" ((Get-Foto $yo) -ceq $mio) (Get-Diferencia $mio (Get-Foto $yo))
    }
}
# El programa muere de golpe a mitad de la aplicación. Al volver a abrir lo dice, y revertir deja todo igual
foreach ($en in 0, 7, ($plan.Count - 1)) {
    [AvanceVm]::Paso("muere antes del átomo $($en)")
    $antes = Get-Todas
    [IO.File]::WriteAllText("$tmp\muere.ps1", @"
Import-Module '$env:OPTLAB_REPO\src\powershell\OptimizerRebuild.psm1' -DisableNameChecking
`$c = Open-Catalogo '$env:OPTLAB_REPO\catalogo'; `$s = New-Sistema `$c '$sid'
`$atomos = @('$($plan -join "','")' | ForEach-Object { `$c.PorId[`$_] })
Invoke-Aplicar `$s (Open-Sesion `$s) `$atomos { param(`$evento, `$datos) if (`$evento -ceq 'entrada' -and `$datos.posicion -eq $en) { [Diagnostics.Process]::GetCurrentProcess().Kill() } }
"@)
    $p = Start-Process $ps "-NoProfile -ExecutionPolicy Bypass -File `"$tmp\muere.ps1`"" -NoNewWindow -PassThru -Wait
    $cambio = (Get-Todas) -cne $antes
    [AvanceVm]::Paso("muere antes del átomo $($en): abre el programa y revierte")
    $s = Invoke-Programa $traslacorte; $ahora = Get-Todas
    Add-Caso "muere antes del átomo $($en): lo dice al abrir" ($p.ExitCode -ne 0 -and $cambio -eq ($en -gt 0) -and $s.texto -match 'se cerró mientras\s+aplicaba') "código $($s.codigo)"
    Add-Caso "muere antes del átomo $($en): revertir deja todo idéntico" ($ahora -ceq $antes) (Get-Diferencia $antes $ahora)
}

# Lo que es de Windows y no del registro se probó de verdad: hubo servicios y tareas en el plan
Add-Caso 'el plan tenía servicios y tareas' (@($nuevos | Where-Object { $catalogo.PorId[$_].tipo -ceq 'servicio' }).Count -gt 0 -and @($nuevos | Where-Object { $catalogo.PorId[$_].tipo -ceq 'tarea_programada' }).Count -gt 0) "$($nuevos.Count)"

[AvanceVm]::Paso('respaldos, permisos y el pedido de administrador')
# Los respaldos: válidos, sin restos y solo para SYSTEM y Administradores
$raiz = "$env:ProgramData\OptimizerRebuild\respaldos"; $docs = @(Get-ChildItem $raiz -Directory)
$validos = @($docs | Where-Object { (Read-Documento $catalogo.Esquemas ([IO.File]::ReadAllBytes("$($_.FullName)\respaldo.json"))).como -ceq 'entero' }).Count
Add-Caso '6 respaldos, todos válidos y sin restos' ($docs.Count -eq 6 -and $validos -eq 6 -and @(Get-ChildItem $raiz -Recurse -File | Where-Object { $_.Name -cne 'respaldo.json' }).Count -eq 0) "$($docs.Count) $validos"
$acl = Get-Acl $raiz; $quienes = @($acl.GetAccessRules($true, $true, [Security.Principal.SecurityIdentifier]) | ForEach-Object { $_.IdentityReference.Value } | Sort-Object -Unique) -join ' '
Add-Caso 'la carpeta solo la tocan SYSTEM y Administradores' ($acl.AreAccessRulesProtected -and $quienes -ceq 'S-1-5-18 S-1-5-32-544') $quienes

# Los permisos se leen de verdad en las dos versiones (H7): una carpeta común se rechaza y la del programa se acepta
$d = New-Object OptimizerRebuild.DiscoWindows; $comun = "$env:ProgramData\carpeta-comun"; [void][IO.Directory]::CreateDirectory($comun)
Add-Caso 'distingue una carpeta segura de una que no lo es' ((Test-Raiz $d.Carpeta($raiz)) -ceq 'usar' -and (Test-Raiz $d.Carpeta($comun)) -ceq 'rechazar')

# Con otra ventana abierta no se puede usar; después sí
$b = Enter-Bloqueo; $s = Invoke-Programa @('espera ya está abierto', 'foto aviso', 'tecla Enter'); Exit-Bloqueo $b
Add-Caso 'con otra sesión abierta avisa y sale' ($s.codigo -eq 1 -and $s.texto -match 'ya está abierto')
# Un SID que no es de nadie: no se ofrece ningún cambio de usuario
$guardado = $sid; $sid = 'S-1-5-21-1-2-3-4'; $s = Invoke-Programa @('espera Antes de empezar', 'foto aviso', 'tecla Enter', $principal, 'tecla Esc'); $sid = $guardado
Add-Caso 'sin usuario destino lo dice y no ofrece cambios de usuario' ($s.codigo -eq 0 -and $s.texto -match 'No se pudo saber quién abrió')

# Pasar a administrador (M2-02.2): corre una copia comprobada que solo tocan los administradores, y no la deja
$prog = "$tmp\programa"; Copy-Item "$env:OPTLAB_REPO\src\powershell" $prog -Recurse; Copy-Item "$env:OPTLAB_REPO\catalogo" "$prog\catalogo" -Recurse
$ps51 = "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"; $copias = { @(Get-ChildItem "$env:SystemRoot\Temp" -Directory -Filter 'OptimizerRebuild-*').Count }
$orden = Get-OrdenElevada $prog "$prog\catalogo" $sid 'AVISO-DE-CAMBIO'; [IO.File]::WriteAllText("$tmp\orden.txt", $orden)
$abre = "& '$ps51' -NoProfile -ExecutionPolicy Bypass -Command ([IO.File]::ReadAllText('$tmp\orden.txt'))"
$x = Invoke-Teclas $abre @($principal, 'foto abierto', 'tecla Esc'); Add-Caso 'la copia comprobada abre y no deja nada' ($x.codigo -eq 0 -and (& $copias) -eq 0) "$($x.fin) copias $(& $copias)"
[IO.File]::AppendAllText("$prog\motor\arbol.ps1", "`n[IO.File]::WriteAllText('$tmp\colado.txt', 'x')`n")
$x = Invoke-Teclas $abre @('espera AVISO-DE-CAMBIO', 'foto aviso', 'tecla Enter'); Add-Caso 'si un archivo cambió después de pedir permiso, no corre' (-not [IO.File]::Exists("$tmp\colado.txt") -and $x.codigo -ge 0 -and (& $copias) -eq 0) "$($x.fin) copias $(& $copias)"
# El pedido de verdad a Windows, con la orden entera
Copy-Item "$env:OPTLAB_REPO\src\powershell\motor\arbol.ps1" "$prog\motor\arbol.ps1" -Force
$previos = @(Get-Process powershell | ForEach-Object { $_.Id }); $si = & (New-Arranque $prog "$prog\catalogo" $catalogo.Textos).Elevar $sid; $estado = ''
for ($n = 0; $n -lt 60 -and $estado -cne 'ocupado'; $n++) { Start-Sleep 1; $b = Enter-Bloqueo; $estado = $b.estado; Exit-Bloqueo $b }
$nuevo = @(Get-Process powershell | Where-Object { $previos -notcontains $_.Id }); Add-Caso 'Windows abre la ventana elevada con esa orden' ($si -and $estado -ceq 'ocupado' -and $nuevo.Count -eq 1) "$si $estado $($nuevo.Count)"
Start-Sleep 10; $nuevo | Stop-Process -Force; Start-Sleep 1; Add-Caso 'aunque se cierre de golpe no queda la copia' ((& $copias) -eq 0) "$(& $copias)"

Stop-ScheduledTask -TaskName $tarea
$mal = @($r.casos | Where-Object { -not $_.bien }).Count
$r.resultado = $(if ($mal -or $r.casos.Count -ne 25) { 'FALLA' } else { 'OK' })
[IO.File]::WriteAllText("$env:OPTLAB_SALIDA\resultado.json", (ConvertTo-Json -InputObject $r -Depth 4))
"RESULTADO: $($r.resultado), $($r.casos.Count - $mal)/$($r.casos.Count)"
if ($r.resultado -ceq 'OK') { exit 0 } else { exit 1 }
