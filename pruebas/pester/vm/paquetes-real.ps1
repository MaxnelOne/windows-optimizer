# Aplicaciones, características y comandos de verdad (T-017, ADR 0021): aplicar, revertir y cortes a mitad de camino.
# ESCRIBE EN WINDOWS: solo corre en una máquina virtual descartable y con -EnLaVM. No depende del laboratorio:
#   powershell -NoProfile -ExecutionPolicy Bypass -File paquetes-real.ps1 -EnLaVM -Paquete C:\prueba\OptimizerRebuild -Salida C:\prueba\resultado.json
# -Paquete: la carpeta con OptimizerRebuild.psm1 (el paquete descomprimido, o src\powershell del repo); el catálogo, -Catalogo o
# <Paquete>\catalogo. -Salida: el JSON del resultado; al lado quedan la foto inicial y una copia de cada respaldo. Sin red: lo
# reversible tiene que volver sin internet. La persona que abrió el programa es la misma cuenta que lo corre: si no, las
# aplicaciones de la cuenta se ocultan (ADR 0021). Termina con 0 si todo salió como se espera, 1 si no y 2 si no se pudo correr.
# Si al revertir algo pide reiniciar (REINICIO_PENDIENTE, V-8R), termina con 3010: con OPTLAB_FASE=2, después del reinicio,
# revierte lo que quedó y compara con la foto inicial (en el laboratorio, -Reinicios 1).
param([Parameter(Mandatory)][string]$Paquete, [string]$Catalogo, [Parameter(Mandatory)][string]$Salida, [switch]$EnLaVM, [string]$Solo = '')
$ErrorActionPreference = 'Stop'
# Una PC de verdad nunca: hace falta pedirlo y que Windows diga que es una máquina virtual
$cs = Get-CimInstance Win32_ComputerSystem
if (-not $EnLaVM -or "$($cs.Manufacturer) $($cs.Model)" -notmatch 'Virtual|VMware|QEMU|VirtualBox|Xen') { [Console]::Error.WriteLine("Solo en una máquina virtual, con -EnLaVM. Esta es: $($cs.Manufacturer) $($cs.Model)"); exit 2 }
$Paquete = (Resolve-Path $Paquete).Path; if (-not $Catalogo) { $Catalogo = Join-Path $Paquete 'catalogo' }; $Catalogo = (Resolve-Path $Catalogo).Path
$Salida = [IO.Path]::GetFullPath($Salida); $carpeta = [IO.Path]::GetDirectoryName($Salida); [void][IO.Directory]::CreateDirectory($carpeta)
Import-Module "$Paquete\OptimizerRebuild.psm1" -DisableNameChecking
$r = [ordered]@{ resultado = ''; powershell = "$($PSVersionTable.PSVersion.Major).$($PSVersionTable.PSVersion.Minor)"; casos = @(); plan = @(); ocultas = @(); entradas = @() }
# Qué se probó (B-04 de T-017-parte-3): la huella de cada carpeta, el SHA-256 de los renglones "<SHA-256> <ruta>" de sus
# archivos en orden. En la VM no hay git; quien lanza la prueba anota el commit
function Get-Huella([string]$Carpeta) {
    $l = foreach ($f in @(Get-ChildItem -LiteralPath $Carpeta -Recurse -File | Sort-Object { $_.FullName.Substring($Carpeta.Length).Replace('\', '/') } -CaseSensitive)) {
        "$([OptimizerRebuild.Texto]::Sha256([IO.File]::ReadAllBytes($f.FullName))) $($f.FullName.Substring($Carpeta.Length).TrimStart('\').Replace('\', '/'))"
    }
    [OptimizerRebuild.Texto]::Sha256([Text.Encoding]::UTF8.GetBytes([string]::Join("`n", @($l))))
}
$r.huella_motor = Get-Huella $Paquete; $r.huella_catalogo = Get-Huella $Catalogo
# El avance también va a un archivo al lado de -Salida, por si se corta
$registro = "$carpeta\registro.txt"; $fase2 = $env:OPTLAB_FASE -eq '2'; if (-not $fase2) { [IO.File]::WriteAllText($registro, '') }
function Write-Avance([string]$Texto) { [IO.File]::AppendAllText($registro, "$Texto`n"); $Texto }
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
[AvanceVm]::Archivo = $registro; [AvanceVm]::Paso('lee lo que hay antes de empezar')

function Add-Caso([string]$Nombre, [bool]$Bien, [string]$Nota = '') { $r.casos += [ordered]@{ caso = $Nombre; bien = $Bien; nota = $Nota }; Write-Avance "$(if ($Bien) { 'bien' } else { 'MAL ' }) $Nombre $Nota" }
# Un error suelto deja dónde cayó y lo que se alcanzó a medir
trap {
    Write-Avance "ERROR: $($_.Exception.Message)`n$($_.ScriptStackTrace)"; $r.resultado = 'ERROR'; $r.error = "$($_.Exception.Message) | $($_.ScriptStackTrace)"
    [IO.File]::WriteAllText($Salida, (ConvertTo-Json -InputObject $r -Depth 4)); exit 1
}
$ps = [Diagnostics.Process]::GetCurrentProcess().MainModule.FileName; $tmp = "$env:TEMP\paquetes-real"; [void][IO.Directory]::CreateDirectory($tmp)
$sid = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
$nuevos = 'appx', 'caracteristica_opcional', 'capacidad', 'comando'

# Lo que dice Windows, sin el motor. Lo pendiente de reinicio cuenta como el estado al que va (H-19)
function Get-Foto($Atomos) {
    $prov = @(Get-AppxProvisionedPackage -Online | ForEach-Object { $_.DisplayName }); $mias = @(Get-AppxPackage -User $sid | ForEach-Object { $_.Name })
    $opt = @{}; foreach ($x in Get-WindowsOptionalFeature -Online) { $opt[$x.FeatureName] = ([string]$x.State) -replace 'Pending$', '' -replace '^Enable$', 'Enabled' -replace '^Disable$', 'Disabled' }
    $l = foreach ($a in $Atomos) {
        $o = $a.objetivo
        switch -CaseSensitive ($a.tipo) {
            'appx' { "$($a.id) appx $($o.nombre) cuenta=$($mias -ccontains $o.nombre) imagen=$($prov -ccontains $o.nombre)" }
            'caracteristica_opcional' { "$($a.id) opt $($o.nombre) $($opt[$o.nombre])" }
            'comando' { "$($a.id) comando HibernateEnabled=$((Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Power').HibernateEnabled)" }
        }
    }
    [string]::Join("`n", @($l | Sort-Object))
}
function Get-Diferencia([string]$A, [string]$B) { @(Compare-Object $A.Split("`n") $B.Split("`n") | Select-Object -First 8 | ForEach-Object { "$($_.SideIndicator) $($_.InputObject.Trim())" }) -join ' | ' }

$cat = Open-Catalogo $Catalogo
$estadoFase1 = "$carpeta\fase1.json"
if ($fase2 -and $cat) {
    # Después del reinicio: lo que pidió reiniciar se revierte ahora, y todo tiene que quedar como al principio
    $f1 = [OptimizerRebuild.Json]::Leer([IO.File]::ReadAllText($estadoFase1)); $r = [ordered]@{}; foreach ($k in $f1.r.Keys) { $r[$k] = $f1.r[$k] }; $r.casos = @($f1.r.casos)
    $planTodo = @($f1.plan | ForEach-Object { $cat.PorId[$_] })
    [AvanceVm]::Paso('fase 2: revierte lo que esperaba el reinicio')
    $sx = New-Sistema $cat $sid; $rx = Invoke-Revertir $sx (Open-Sesion $sx) @(@{ id = $f1.respaldo }) $false (New-PorAtomo 'revirtiendo')
    $mal = @($rx.intentos | Where-Object { 'revertido' -cne $_.intento.resultado })
    Add-Caso "después de reiniciar revierte lo pendiente ($(@($rx.intentos).Count))" (-not $rx.causa -and @($rx.intentos).Count -eq @($f1.pendientes).Count -and -not $mal.Count) "$($rx.causa) $(@($mal | ForEach-Object { "$($_.entrada.id_atomo) $($_.intento.resultado) $($_.intento.error.codigo)" }) -join ' | ')"
    $ahora = Get-Foto $planTodo
    Add-Caso 'después de reiniciar todo quedó como al principio' ($ahora -ceq $f1.inicio) (Get-Diferencia $f1.inicio $ahora)
    $m = @($r.casos | Where-Object { -not $_.bien }).Count; $r.resultado = $(if ($m) { 'FALLA' } else { 'OK' })
    [IO.File]::WriteAllText($Salida, (ConvertTo-Json -InputObject $r -Depth 4))
    Write-Avance "RESULTADO: $($r.resultado), $($r.casos.Count - $m)/$($r.casos.Count)"; if ($m) { exit 1 } else { exit 0 }
}
if (-not $cat) {
    # Por qué no se puede usar: la versión o un archivo que no coincide con el manifiesto
    $man = [OptimizerRebuild.Json]::Leer([IO.File]::ReadAllText("$Catalogo\manifiesto.json"))
    $mal = @($man.archivos | Where-Object { $f = "$Catalogo\$($_.ruta -replace '/', '\')"; -not (Test-Path -LiteralPath $f) -or [OptimizerRebuild.Texto]::Sha256([IO.File]::ReadAllBytes($f)) -cne $_.sha256 } | ForEach-Object { $_.ruta })
    throw "el catálogo no se puede usar: esquema $($man.version_esquema), $($man.archivos.Count) archivos, no coinciden: $($mal -join ', ')"
}
# Una cuenta que nunca entró al escritorio no tiene las aplicaciones de la imagen: se registran las que el catálogo ofrece,
# como lo hace el motor al revertir (M-02 de T-017-parte-2). Cuántas vuelven ya dice si registrar desde la imagen anda
$e0 = New-Object OptimizerRebuild.EquipoWindows; $reg = @(); $noReg = @()
foreach ($a in @($cat.Atomos | Where-Object { $_.tipo -ceq 'appx' -and $_.accion -ceq 'desinstalar' -and $_.reversion.reversibilidad -ceq 'reversible' })) {
    $x = $e0.App($a.objetivo.nombre, $sid)
    if ($x.Estado -eq 1 -and $x.Aprovisionado -and -not $x.Instalado) {
        $c = $e0.RegistrarApp($a.objetivo.nombre, $sid); $y = $e0.App($a.objetivo.nombre, $sid)
        if ($c -eq 0 -and $y.Instalado) { $reg += $a.objetivo.nombre } else { $noReg += "$($a.objetivo.nombre)=$c" }
    }
}
$r.registradas = $reg; $r.no_registradas = $noReg
Add-Caso "registra desde la imagen las que faltan en la cuenta: $($reg.Count) de $($reg.Count + $noReg.Count)" (-not $noReg.Count) ($noReg -join ', ')
# Lo que lee el equipo para desaprovisionar (la imagen) y para la cuenta, con su código si falla
$e0.Olvidar(); $r.lecturas = @(foreach ($q in @([NullString]::Value, $sid)) { $x = $e0.App('Microsoft.GetHelp', $q); "sid=$q estado=$($x.Estado) codigo=$($x.Codigo) instalado=$($x.Instalado) aprovisionado=$($x.Aprovisionado)" })
$r.lecturas | ForEach-Object { Write-Avance "lectura: $_" }
$s = New-Sistema $cat $sid; $app = New-App $cat $s (Open-Sesion $s) @{}
$todos = @($cat.Atomos | Where-Object { $nuevos -ccontains $_.tipo })
Write-Avance "átomos de la 0.3 en el catálogo: $($todos.Count)"
# Lo que se ofrece sin el interruptor y está por aplicar: los reversibles
$plan = @($todos | Where-Object { -not $app.Motivos[$_.id] -and $app.Detecciones[$_.id] -ceq 'no_aplicado' -and $_.reversion.reversibilidad -ceq 'reversible' })
if ($Solo) { $plan = @($plan | Where-Object { $_.tipo -ceq $Solo }) }
# Los que chocan entre sí no van juntos: uno de cada objetivo
$visto = @{}; $plan = @($plan | Where-Object { $k = "$($_.tipo) $($_.objetivo.nombre) $($_.objetivo.interprete)"; if ($visto[$k]) { $false } else { $visto[$k] = 1; $true } })
# En el orden de sus opciones: una característica hija va antes que su madre (ADR 0021, M-03)
$orden = @{}; $i = 0; foreach ($c in $cat.Caracteristicas) { foreach ($x in $c.atomos) { if (-not $orden.ContainsKey($x)) { $orden[$x] = $i++ } } }
$plan = @($plan | Sort-Object { $orden[$_.id] })
$r.ocultas = @($todos | Where-Object { $plan -notcontains $_ } | ForEach-Object { "$($_.id) $($_.tipo)/$($_.accion) $($_.objetivo.nombre) $($app.Detecciones[$_.id]) $($app.Motivos[$_.id])" })
$r.plan = @($plan | ForEach-Object { "$($_.id) $($_.tipo)/$($_.accion) $($_.objetivo.nombre)" })
Write-Avance "en el plan: $($plan.Count)"; $r.plan | ForEach-Object { Write-Avance "  $_" }
Add-Caso 'el plan tiene aplicaciones y características' (@($plan | Where-Object { $_.tipo -ceq 'appx' }).Count -and @($plan | Where-Object { $_.tipo -ceq 'caracteristica_opcional' }).Count) (@($plan | Group-Object tipo | ForEach-Object { "$($_.Name) $($_.Count)" }) -join ', ')
# El comando de la hibernación: sin hibernación (Hyper-V no da S4) tiene que quedar oculto sin romper nada (pedido de la orquestadora)
foreach ($a in @($todos | Where-Object { $_.tipo -ceq 'comando' -and $plan -notcontains $_ })) {
    Add-Caso "el comando que no entra al plan no rompe nada: $($app.Detecciones[$a.id]) $($app.Motivos[$a.id])" ('desconocido', 'no_aplicado', 'aplicado', 'no_aplicable' -ccontains $app.Detecciones[$a.id])
}
$inicio = Get-Foto $plan; [IO.File]::WriteAllText("$carpeta\foto-inicio.txt", $inicio)

# 1. Ida y vuelta entera
[AvanceVm]::Paso("1. aplica los $($plan.Count)")
$reloj = [Diagnostics.Stopwatch]::StartNew()
$res = Invoke-Aplicar $s $app.Sesion $plan (New-PorAtomo 'aplicando'); $tApl = [int]$reloj.Elapsed.TotalSeconds
$doc = $res.respaldo.Doc; $r.entradas = @($doc.entradas | ForEach-Object { "$($_.id_atomo) $($_.resultado) $($_.error.codigo) $(ConvertTo-Json -InputObject $_.estado_previo -Compress)" })
$no = @($doc.entradas | Where-Object { $_.resultado -cne 'aplicado' })
Add-Caso "aplica los $($plan.Count) en $tApl s" (-not $no.Count -and $doc.estado -ceq 'completo') (@($no | ForEach-Object { "$($_.id_atomo) $($_.resultado) $($_.error.codigo) $($_.error.mensaje)" }) -join ' | ')
$aplicado = Get-Foto $plan
$s2 = New-Sistema $cat $sid; $app2 = New-App $cat $s2 (Open-Sesion $s2) @{}
$sigue = @($plan | Where-Object { $app2.Detecciones[$_.id] -cne 'aplicado' })
Add-Caso 'otra sesión los ve aplicados' (-not $sigue.Count) (@($sigue | ForEach-Object { "$($_.id) $($app2.Detecciones[$_.id])" }) -join ', ')
Add-Caso 'el respaldo guarda la detección y el código del comando, y no el nombre completo' (@($doc.entradas | Where-Object { ($_.tipo -ceq 'comando' -and -not ($_.deteccion.captura -and $_.codigo_reversion)) -or $_.estado_previo.nombre_completo }).Count -eq 0)
[AvanceVm]::Paso("1. revierte los $($plan.Count)")
$reloj.Restart(); $rev = Invoke-Revertir $s2 $app2.Sesion @(@{ id = $doc.id }) $false (New-PorAtomo 'revirtiendo'); $tRev = [int]$reloj.Elapsed.TotalSeconds
# Lo que pide reiniciar queda para después del reinicio (REINICIO_PENDIENTE); de acá en más el plan sigue sin eso
$pend = @($rev.intentos | Where-Object { $_.intento.resultado -ceq 'omitido' -and $_.intento.error.codigo -ceq 'REINICIO_PENDIENTE' } | ForEach-Object { $_.entrada.id_atomo })
$malr = @($rev.intentos | Where-Object { $_.intento.resultado -cne 'revertido' -and $pend -cnotcontains $_.entrada.id_atomo })
Add-Caso "revierte los $($plan.Count) en $tRev s ($($pend.Count) esperan un reinicio)" (-not $rev.causa -and -not $malr.Count) "$($rev.causa) $(@($malr | ForEach-Object { "$($_.entrada.id_atomo) $($_.intento.resultado) $($_.intento.error.codigo) $($_.intento.error.mensaje)" }) -join ' | ') pendientes: $($pend -join ', ')"
$planTodo = $plan; $inicioTodo = $inicio
$plan = @($plan | Where-Object { $pend -cnotcontains $_.id }); $inicio = [string]::Join("`n", @($inicio.Split("`n") | Where-Object { $pend -cnotcontains $_.Split(' ')[0] }))
$vuelta = Get-Foto $plan
Add-Caso 'revertir deja todo como estaba (salvo lo que espera el reinicio)' ($vuelta -ceq $inicio) (Get-Diferencia $inicio $vuelta)

# 2. Revertir otra vez no hace nada, y revertir lo que alguien ya repuso cuenta como revertido
[AvanceVm]::Paso('2. revierte otra vez')
$s3 = New-Sistema $cat $sid; $rev2 = Invoke-Revertir $s3 (Open-Sesion $s3) @(@{ id = $doc.id }) $false (New-PorAtomo 'revirtiendo')
$otra = @($rev2.intentos | Where-Object { -not ($_.intento.error.codigo -ceq 'REINICIO_PENDIENTE' -and $pend -ccontains $_.entrada.id_atomo) })
Add-Caso 'revertir dos veces no encuentra nada más que lo que espera el reinicio' (($rev2.causa -ceq 'vacio' -and -not $pend.Count) -or ($pend.Count -and -not $rev2.causa -and -not $otra.Count)) "$($rev2.causa) $(@($otra | ForEach-Object { "$($_.entrada.id_atomo) $($_.intento.resultado) $($_.intento.error.codigo)" }) -join ' | ')"

# 3. El programa muere a mitad de la aplicación: al volver a abrir, revertir deja todo como estaba
$ids = @($plan | ForEach-Object { $_.id })
foreach ($en in 1, [int]($plan.Count / 2), ($plan.Count - 1)) {
    [AvanceVm]::Paso("3. muere antes del cambio $($en)")
    $antes = Get-Foto $plan
    [IO.File]::WriteAllText("$tmp\muere.ps1", @"
Import-Module '$Paquete\OptimizerRebuild.psm1' -DisableNameChecking
`$c = Open-Catalogo '$Catalogo'; `$s = New-Sistema `$c '$sid'
`$atomos = @('$($ids -join "','")' | ForEach-Object { `$c.PorId[`$_] })
Invoke-Aplicar `$s (Open-Sesion `$s) `$atomos { param(`$evento, `$datos) if (`$evento -ceq 'entrada' -and `$datos.posicion -eq $en) { [Diagnostics.Process]::GetCurrentProcess().Kill() } }
"@)
    $p = Start-Process $ps "-NoProfile -ExecutionPolicy Bypass -File `"$tmp\muere.ps1`"" -NoNewWindow -PassThru -Wait
    $medio = Get-Foto $plan
    $sx = New-Sistema $cat $sid; $sesion = Open-Sesion $sx
    $ultimo = @($sesion.Respaldos | Sort-Object { $_.Doc.creado_utc } | Select-Object -Last 1)[0]
    $hechas = @($ultimo.Doc.entradas | Where-Object { $_.resultado -ceq 'aplicado' }).Count
    [AvanceVm]::Paso("3. revierte lo que cambió antes de morir en $($en)")
    $rx = Invoke-Revertir $sx $sesion @(@{ id = $ultimo.Doc.id }) $false (New-PorAtomo 'revirtiendo')
    $ahora = Get-Foto $plan
    Add-Caso "muere antes del cambio $($en): cambió $hechas y revertir deja todo como estaba" ($p.ExitCode -ne 0 -and $medio -cne $antes -and $ahora -ceq $antes -and @($rx.intentos | Where-Object { 'revertido' -cne $_.intento.resultado }).Count -eq 0) "estado $($ultimo.Doc.estado) $(Get-Diferencia $antes $ahora) $(@($rx.intentos | Where-Object { 'revertido' -cne $_.intento.resultado } | ForEach-Object { "$($_.entrada.id_atomo) $($_.intento.resultado) $($_.intento.error.codigo)" }) -join ' | ')"
}

# 4. Muere a mitad de la reversión: la segunda vez termina lo que faltaba
[AvanceVm]::Paso("4. aplica los $($plan.Count) y muere a mitad de la reversión")
$ra = Invoke-Aplicar $s (Open-Sesion $s) $plan (New-PorAtomo 'aplicando'); $id = $ra.respaldo.Doc.id; $en = [int]($plan.Count / 2)
[IO.File]::WriteAllText("$tmp\muere-rev.ps1", @"
Import-Module '$Paquete\OptimizerRebuild.psm1' -DisableNameChecking
`$c = Open-Catalogo '$Catalogo'; `$s = New-Sistema `$c '$sid'
Invoke-Revertir `$s (Open-Sesion `$s) @(@{ id = '$id' }) `$false { param(`$evento, `$datos) if (`$evento -ceq 'entrada' -and `$datos.posicion -eq $en) { [Diagnostics.Process]::GetCurrentProcess().Kill() } }
"@)
$p = Start-Process $ps "-NoProfile -ExecutionPolicy Bypass -File `"$tmp\muere-rev.ps1`"" -NoNewWindow -PassThru -Wait
[AvanceVm]::Paso('4. la segunda reversión termina lo que faltaba')
$sx = New-Sistema $cat $sid; $rx = Invoke-Revertir $sx (Open-Sesion $sx) @(@{ id = $id }) $false (New-PorAtomo 'revirtiendo'); $ahora = Get-Foto $plan
Add-Caso "muere a mitad de la reversión: la segunda termina ($(@($rx.intentos).Count) que faltaban)" ($p.ExitCode -ne 0 -and $ahora -ceq $inicio -and @($rx.intentos | Where-Object { 'revertido' -cne $_.intento.resultado }).Count -eq 0) (Get-Diferencia $inicio $ahora)

# 5. Lo que ve la persona, con los textos de A
$s4 = New-Sistema $cat $sid; $app4 = New-App $cat $s4 (Open-Sesion $s4) @{}
[AvanceVm]::Paso('5. tres más, ida y vuelta')
$r5 = Invoke-Aplicar $s4 $app4.Sesion @($plan | Select-Object -First 3) (New-PorAtomo 'aplicando')
"== Lo que ve la persona al aplicar"; foreach ($l in @(Get-Resultado $app4 $r5)) { "  $($l.t)" }
$rv = Invoke-Revertir $s4 $app4.Sesion @(@{ id = $r5.respaldo.Doc.id }) $false (New-PorAtomo 'revirtiendo')
Add-Caso 'tres más, ida y vuelta, con lo que se ve' (@($rv.intentos | Where-Object { 'revertido' -cne $_.intento.resultado }).Count -eq 0 -and (Get-Foto $plan) -ceq $inicio)

[AvanceVm]::Paso('6. una aplicación de una sola cuenta')
# 6. Una aplicación que solo tiene la cuenta de la persona, quitada de la cuenta y para las cuentas nuevas en el mismo plan
# (ADR 0022). Con otra cuenta que la tenga, el -AllUsers la sigue viendo y el caso no se ve: se saca de las otras antes. Sin red
# no vuelve a la imagen: va al final, mejor con una aplicación que el resto no usa. Si todas las de la imagen están en el plan
# (como en la VM de 26300), va una del plan y sale de la foto con que la segunda fase compara
if (-not $Solo -or $Solo -ceq 'appx') {
    function Get-EstadoApp([string]$N) {
        $cuentas = @(foreach ($x in @(Get-AppxPackage -AllUsers -Name $N)) { foreach ($u in @($x.PackageUserInformation)) { if ("$($u.InstallState)" -ceq 'Installed') { $u.UserSecurityId.Sid } } }) | Sort-Object -Unique
        [ordered]@{ mia = $cuentas -ccontains $sid; otras = @($cuentas | Where-Object { $_ -cne $sid }).Count; aprovisionada = [bool]@(Get-AppxProvisionedPackage -Online | Where-Object { $_.DisplayName -ceq $N }).Count }
    }
    function Get-LineaApp($E) { "mia=$($E.mia) otras=$($E.otras) aprovisionada=$($E.aprovisionada)" }
    $usados = @($planTodo | Where-Object { $_.tipo -ceq 'appx' } | ForEach-Object { $_.objetivo.nombre })
    $quitan = @($cat.Atomos | Where-Object { $_.tipo -ceq 'appx' -and $_.accion -ceq 'desinstalar' -and $_.reversion.reversibilidad -ceq 'reversible' } | ForEach-Object { $_.objetivo.nombre })
    $candidatas = @($cat.Atomos | Where-Object { $_.tipo -ceq 'appx' -and $_.accion -ceq 'desaprovisionar' -and $quitan -ccontains $_.objetivo.nombre } | ForEach-Object { $_.objetivo.nombre } | Sort-Object -Unique)
    $candidatas = @($candidatas | Where-Object { $usados -cnotcontains $_ }) + @($candidatas | Where-Object { $usados -ccontains $_ })
    $n = $null; $e = $null
    foreach ($x in $candidatas) {
        if (-not @(Get-AppxProvisionedPackage -Online | Where-Object { $_.DisplayName -ceq $x }).Count) { continue }
        try {
            foreach ($y in @(Get-AppxPackage -AllUsers -Name $x)) { foreach ($u in @($y.PackageUserInformation)) { if ("$($u.InstallState)" -ceq 'Installed' -and $u.UserSecurityId.Sid -cne $sid) { Remove-AppxPackage -Package $y.PackageFullName -User $u.UserSecurityId.Sid } } }
            if (-not (Get-AppxPackage -Name $x)) {
                # Como el motor: InstallLocation puede ser la carpeta o un manifiesto
                $pp = @(Get-AppxProvisionedPackage -Online | Where-Object { $_.DisplayName -ceq $x })[0]; $mm = [Environment]::ExpandEnvironmentVariables([string]$pp.InstallLocation)
                if ($mm -notmatch '\.xml$') { $mm = Join-Path $mm 'AppxManifest.xml' }; Add-AppxPackage -Register -DisableDevelopmentMode -Path $mm
            }
        }
        catch { Write-Avance "  $x no se pudo preparar: $($_.Exception.Message)"; continue }
        $e = Get-EstadoApp $x; if ($e.mia -and -not $e.otras -and $e.aprovisionada) { $n = $x; break }
    }
    Add-Caso "una sola cuenta: $n está solo en esta cuenta y en la imagen, ninguna otra la tiene" ([bool]$n) $(if ($e) { Get-LineaApp $e })
    if ($n -and $usados -ccontains $n) {
        $fuera = @($planTodo | Where-Object { $_.tipo -ceq 'appx' -and $_.objetivo.nombre -ceq $n } | ForEach-Object { $_.id })
        $planTodo = @($planTodo | Where-Object { $fuera -cnotcontains $_.id })
        $inicioTodo = [string]::Join("`n", @($inicioTodo.Split("`n") | Where-Object { $fuera -cnotcontains $_.Split(' ')[0] }))
    }
    if ($n) {
        $ids = @(@('desinstalar', 'desaprovisionar') | ForEach-Object { $acc = $_; @($cat.Atomos | Where-Object { $_.tipo -ceq 'appx' -and $_.accion -ceq $acc -and $_.objetivo.nombre -ceq $n })[0].id })
        $ops = @($cat.Caracteristicas | Where-Object { $_.atomos -ccontains $ids[0] -or $_.atomos -ccontains $ids[1] } | ForEach-Object { $_.id })
        # La confirmación como la ve la persona, en una pantalla alta que guarda cada cuadro
        $cuadros = New-Object Collections.ArrayList
        $pa = @{ EsConsola = { $true }; Pausa = {}; Vaciar = {}; HayTecla = { $false }; Abrir = {}; Cerrar = {}; Escribir = {}; Tamano = { @{ Ancho = 110; Alto = 300 } }
            Dibujar = { param($l) [void]$cuadros.Add(@($l | ForEach-Object { ([string]$_.t).Trim() })) }.GetNewClosure(); LeerTecla = { @{ nombre = 'Esc'; letra = '' } }; Cancelo = { $false } }
        $s6 = New-Sistema $cat $sid; $app6 = New-App $cat $s6 (Open-Sesion $s6) $pa; $app6.Eleccion = $ops; Show-Plan $app6
        $c = @($cuadros[0] | Where-Object { $_ }); $t = $cat.Textos; $i = [array]::IndexOf($c, $t['ui.peligro.irreversible'])
        $sec = @(if ($i -ge 0) { for ($j = $i + 1; $j -lt $c.Count -and $c[$j] -match '^·'; $j++) { $c[$j] } })
        Add-Caso 'una sola cuenta: la confirmación pone las dos entre lo que no se deshace' ($sec.Count -eq 2) ($sec -join ' | ')
        $no = @($c | Where-Object { $_ -ceq $t['ui.opcion.irreversible'] }).Count
        Add-Caso 'una sola cuenta: en la lista de cambios las dos dicen que no se deshacen' ($no -eq 2) "$no"
        # Aplicar como la consola: lo confirmado como que no se deshace va en confirmados
        $orden = @((Get-PlanDe $app6 $ops).orden)
        $x6 = Invoke-Aplicar $s6 $app6.Sesion @($orden | ForEach-Object { $cat.PorId[$_] }) (New-PorAtomo 'aplicando') { $false } @{ mostrar_irreversibles = $true; confirmados = $orden }
        $ent = @($x6.respaldo.Doc.entradas | ForEach-Object { "$($_.id_atomo) $($_.resultado) $($_.estrategia) $($_.error.codigo)".Trim() })
        Add-Caso 'una sola cuenta: las dos aplicadas y sin reversión en el respaldo' (($ent -join ',') -ceq "$($orden[0]) aplicado ninguna,$($orden[1]) aplicado ninguna") ($ent -join ', ')
        $e = Get-EstadoApp $n; Add-Caso 'una sola cuenta: no queda ni en la cuenta ni en la imagen' (-not $e.mia -and -not $e.otras -and -not $e.aprovisionada) (Get-LineaApp $e)
        Add-Caso 'una sola cuenta: el respaldo es 1.4.0' ($x6.respaldo.Doc.version_esquema -ceq '1.4.0') $x6.respaldo.Doc.version_esquema
    }
}

# Los respaldos, todos válidos
$raiz = "$env:ProgramData\OptimizerRebuild\respaldos"; $docs = @(Get-ChildItem $raiz -Directory)
$validos = @($docs | Where-Object { (Read-Documento $cat.Esquemas ([IO.File]::ReadAllBytes("$($_.FullName)\respaldo.json"))).como -ceq 'entero' }).Count
Add-Caso 'todos los respaldos son válidos' ($validos -eq $docs.Count) "$validos de $($docs.Count)"
foreach ($d in $docs) { Copy-Item "$($d.FullName)\respaldo.json" "$carpeta\respaldo-$($d.Name).json" }

$m = @($r.casos | Where-Object { -not $_.bien }).Count; $r.resultado = $(if ($m) { 'FALLA' } else { 'OK' })
[IO.File]::WriteAllText($Salida, (ConvertTo-Json -InputObject $r -Depth 4))
if ($pend.Count) {
    # Lo que espera el reinicio se revierte en la segunda fase
    [IO.File]::WriteAllText($estadoFase1, (ConvertTo-Json -InputObject @{ respaldo = $doc.id; pendientes = $pend; plan = @($planTodo | ForEach-Object { $_.id }); inicio = $inicioTodo; r = $r } -Depth 6))
    Write-Avance "fase 1: $($r.casos.Count - $m)/$($r.casos.Count); reinicio para revertir $($pend.Count)"; exit 3010
}
"RESULTADO: $($r.resultado), $($r.casos.Count - $m)/$($r.casos.Count)"; if ($m) { exit 1 } else { exit 0 }
