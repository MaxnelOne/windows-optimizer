# Aplica y revierte de verdad, dentro de la VM del laboratorio. ESCRIBE EN EL REGISTRO: fuera de la VM el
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

# Invoke-Teclas abre el programa con la misma versión de PowerShell que corre esta prueba
$ps = [Diagnostics.Process]::GetCurrentProcess().MainModule.FileName; $programa = "$env:OPTLAB_REPO\src\powershell\Optimizador.ps1"
$tmp = "$env:TEMP\ida-y-vuelta"; [void][IO.Directory]::CreateDirectory($tmp)
$r = [ordered]@{ resultado = ''; powershell = "$($PSVersionTable.PSVersion.Major).$($PSVersionTable.PSVersion.Minor)"; casos = @() }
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
function Get-Diferencia([string]$A, [string]$B) { @(Compare-Object $A.Split("`n") $B.Split("`n") | Select-Object -First 6 | ForEach-Object { "$($_.SideIndicator) $($_.InputObject.Trim())" }) -join ' | ' }
# Maneja el programa con teclas. El texto es el de todas sus fotos
function Invoke-Programa([string[]]$Pasos) {
    $x = Invoke-Teclas "& '$programa' -UsuarioDestinoSid $sid" $Pasos
    $t = @($x.fotos.Values) -join "`n"; if ($x.codigo -lt 0) { $t += $x.fin }
    @{ codigo = $x.codigo; texto = $t }
}
$catalogo = Open-Catalogo "$env:OPTLAB_REPO\catalogo"
# Cuántos átomos están como pide el catálogo, leídos con .NET y no con el motor
function Get-Aplicados {
    $n = 0
    foreach ($a in $catalogo.Atomos) {
        $k = [Microsoft.Win32.Registry]::Users.OpenSubKey("$sid\$($a.objetivo.ruta)"); if (-not $k) { continue }
        $v = $k.GetValue($a.objetivo.nombre); if ($null -ne $v -and "$($k.GetValueKind($a.objetivo.nombre)) $v" -ceq "$(@{ REG_DWORD = 'DWord'; REG_SZ = 'String' }[$a.tipo_dato]) $($a.valor)") { $n++ }
        $k.Dispose()
    }
    $n
}
$principal = 'espera Esc: salir'
$aplicar = @($principal, 'tecla Espacio') + @(1..8 | ForEach-Object { 'tecla Abajo'; 'tecla Espacio' }) + @('espera elegí una', 'tecla Derecha', 'tecla Abajo 2', 'tecla Espacio', 'tecla Izquierda 2') + @(1..5 | ForEach-Object { 'tecla Abajo'; 'tecla Espacio' }) + @('espera (22 marcadas)', 'letra a', 'espera Lo que se va a hacer', 'letra s', 'espera Para deshacer estos cambios', 'foto resultado', 'tecla Enter', $principal, 'tecla Esc')
# El respaldo más nuevo y todos sus cambios ya vienen marcados
$deshacer = 'letra r', 'espera Elegí qué respaldos', 'tecla Enter', 'espera Elegí qué cambios', 'tecla Enter', 'espera Lo que se va a revertir', 'letra s', 'espera Resultado', 'foto revertido', 'tecla Enter', $principal, 'tecla Esc'
$revertir = @($principal) + $deshacer
$traslacorte = @('espera Antes de empezar', 'foto aviso', 'tecla Enter', $principal) + $deshacer
$real = New-Object OptimizerRebuild.RegistroWindows

foreach ($vuelta in 'limpia', 'con datos raros') {
    if ($vuelta -ceq 'con datos raros') {
        # Tipos equivocados, textos sin cierre, tipos que no existen y valores vacíos: tienen que volver igual
        $raros = @(1, '31003200'), @(4, '0100'), @(0, ''), @(3, '00ff10'), @(7, '610000'), @(305419896, 'aabb'), @(2, '2500540045004d0050002500'), @(11, '0100000000000000')
        $i = 0; foreach ($a in $catalogo.Atomos) { $x = $raros[$i++ % $raros.Count]; $k = "HKU\$sid\$($a.objetivo.ruta)"; if ($real.CrearClave($k) -or $real.Escribir($k, $a.objetivo.nombre, $x[0], $x[1])) { throw 'no se pudo sembrar' } }
    }
    $antes = Get-Foto $sid; $mio = Get-Foto $yo; $base = Get-Aplicados
    $s = Invoke-Programa $aplicar; $n = Get-Aplicados
    Add-Caso "$($vuelta): aplica 25 de 26 (dos se excluyen entre sí)" ($s.codigo -eq 0 -and $n -eq 25) "antes $base, después $n, código $($s.codigo) $(if ($s.codigo) { $s.texto })"
    $s2 = Invoke-Programa $revertir; $ahora = Get-Foto $sid
    Add-Caso "$($vuelta): revertir deja el registro idéntico" ($s2.codigo -eq 0 -and $ahora -ceq $antes) "código $($s2.codigo) $(if ($s2.codigo) { $s2.texto }) $(Get-Diferencia $antes $ahora)"
    Add-Caso "$($vuelta): la cuenta que administra no cambia" ((Get-Foto $yo) -ceq $mio) (Get-Diferencia $mio (Get-Foto $yo))
}

# El programa muere de golpe a mitad de la aplicación. Al volver a abrir lo dice, y revertir deja todo igual
foreach ($en in 0, 7, 24) {
    $antes = Get-Foto $sid
    [IO.File]::WriteAllText("$tmp\muere.ps1", @"
Import-Module '$env:OPTLAB_REPO\src\powershell\OptimizerRebuild.psm1' -DisableNameChecking
`$c = Open-Catalogo '$env:OPTLAB_REPO\catalogo'; `$s = New-Sistema `$c '$sid'
`$atomos = @(`$c.Atomos | Where-Object { `$_.id -cne 'reg-751ca6fd29635d9f' })
Invoke-Aplicar `$s (Open-Sesion `$s) `$atomos { param(`$evento, `$datos) if (`$evento -ceq 'entrada' -and `$datos.posicion -eq $en) { [Diagnostics.Process]::GetCurrentProcess().Kill() } }
"@)
    $p = Start-Process $ps "-NoProfile -ExecutionPolicy Bypass -File `"$tmp\muere.ps1`"" -NoNewWindow -PassThru -Wait
    $cambio = (Get-Foto $sid) -cne $antes
    $s = Invoke-Programa $traslacorte; $ahora = Get-Foto $sid
    Add-Caso "muere antes del átomo $($en): lo dice al abrir" ($p.ExitCode -ne 0 -and $cambio -eq ($en -gt 0) -and $s.texto -match 'se cerró mientras\s+aplicaba') "código $($s.codigo)"
    Add-Caso "muere antes del átomo $($en): revertir deja el registro idéntico" ($ahora -ceq $antes) (Get-Diferencia $antes $ahora)
}

# Los respaldos: válidos, sin restos y solo para SYSTEM y Administradores
$raiz = "$env:ProgramData\OptimizerRebuild\respaldos"; $docs = @(Get-ChildItem $raiz -Directory)
$validos = @($docs | Where-Object { (Read-Documento $catalogo.Esquemas ([IO.File]::ReadAllBytes("$($_.FullName)\respaldo.json"))).como -ceq 'entero' }).Count
Add-Caso '5 respaldos, todos válidos y sin restos' ($docs.Count -eq 5 -and $validos -eq 5 -and @(Get-ChildItem $raiz -Recurse -File | Where-Object { $_.Name -cne 'respaldo.json' }).Count -eq 0) "$($docs.Count) $validos"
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

Stop-ScheduledTask -TaskName $tarea
$mal = @($r.casos | Where-Object { -not $_.bien }).Count
$r.resultado = $(if ($mal -or $r.casos.Count -ne 17) { 'FALLA' } else { 'OK' })
[IO.File]::WriteAllText("$env:OPTLAB_SALIDA\resultado.json", (ConvertTo-Json -InputObject $r -Depth 4))
"RESULTADO: $($r.resultado), $($r.casos.Count - $mal)/$($r.casos.Count)"
if ($r.resultado -ceq 'OK') { exit 0 } else { exit 1 }
