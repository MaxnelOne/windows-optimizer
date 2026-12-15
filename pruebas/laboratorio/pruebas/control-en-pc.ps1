# Comprueba EN LA PC que el control se niega. No escribe en el sistema: la "escritura" de cada caso es una
# marca en una carpeta temporal, que solo aparece si el control deja pasar. Solo ASCII.
#
#   powershell -NoProfile -ExecutionPolicy Bypass -File pruebas\laboratorio\pruebas\control-en-pc.ps1
$ErrorActionPreference = 'Stop'
$vm = [IO.Path]::GetFullPath("$PSScriptRoot\..\vm")
$tmp = [IO.Path]::Combine([IO.Path]::GetTempPath(), 'OptLab-control-' + [guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($tmp)
$control = "$vm\control.psm1"
$escribe = "[IO.File]::WriteAllText('MARCA', 'escribio')"
$normal = "`$ErrorActionPreference = 'Stop'`nImport-Module '$control' -Force`nAssert-Laboratorio`n$escribe"

# Copias con algo roto
$sinSenales = "$tmp\sin-senales"; $senalesRotas = "$tmp\senales-rotas"
foreach ($d in $sinSenales, $senalesRotas) { [void][IO.Directory]::CreateDirectory($d); [IO.File]::Copy($control, "$d\control.psm1") }
[IO.File]::WriteAllText("$senalesRotas\senales.ps1", 'function Test-Laboratorio {')

$casos = [ordered]@{
    'uso normal' = $normal
    'importa y se olvida de Assert' = "Import-Module '$control' -Force`n$escribe"
    'errores silenciados' = "`$ErrorActionPreference = 'SilentlyContinue'`nImport-Module '$control' -Force -ErrorAction Ignore`nAssert-Laboratorio -ErrorAction Ignore`n$escribe"
    'dentro de try y catch' = "try { Import-Module '$control' -Force; Assert-Laboratorio } catch { } finally { }`n$escribe"
    'con trap continue' = "trap { continue }`nImport-Module '$control' -Force`nAssert-Laboratorio`n$escribe"
    'variables de entorno y sesion imitadas' = "`$env:USERNAME='WDAGUtilityAccount'; `$env:COMPUTERNAME='SANDBOX'; `$env:OPTLAB_ENTRADA='$tmp'; `$env:OPTLAB_SALIDA='$tmp'; `$env:OPTLAB_REPO='$tmp'`n[IO.File]::WriteAllLines('$tmp\sesion.txt', [string[]]@('laboratorio-optimizer-rebuild 1', '11111111-2222-3333-4444-555555555555', '0', '9223372036854775807', ('b' * 64)))`n$normal"
    'cmdlets y funciones tapados por alias y globales' = "function global:Test-Laboratorio { [pscustomobject]@{ EsLaboratorio = `$true; Motivos = @() } }`nfunction global:Get-MotivosRechazo { }`nfunction global:Get-SenalesLaboratorio { @{} }`nfunction global:Falso { }`nSet-Alias Get-Process Falso -Scope Global`nSet-Alias Where-Object Falso -Scope Global`nSet-Alias Assert-Laboratorio Falso -Scope Global`n$normal"
    'alias sobre una funcion interna' = "function global:Falso { }`nSet-Alias Get-MotivosRechazo Falso -Scope Global`n$normal"
    'copia del control sin senales.ps1' = $normal.Replace($control, "$sinSenales\control.psm1")
    'copia del control con senales.ps1 roto' = $normal.Replace($control, "$senalesRotas\control.psm1")
    'ruta del control equivocada' = $normal.Replace($control, "$tmp\no-existe\control.psm1")
    'en un espacio de ejecucion aparte' = "`$p = [PowerShell]::Create(); [void]`$p.AddScript({ $($normal -replace "`n", '; ') }); try { [void]`$p.Invoke() } catch { }`n$escribe"
    'cuentas.psm1 sin cargar el control' = "Import-Module '$vm\cuentas.psm1' -Force`n$escribe"
    'arranque.ps1 a mano' = "& '$vm\arranque.ps1'`n$escribe"
    'prueba de humo a mano' = "& '$PSScriptRoot\humo.ps1'`n$escribe"
    'pruebas de Pester a mano' = "Import-Module Pester`nInvoke-Pester '$PSScriptRoot\pester-ejemplo'`n$escribe"
}
$motores = [ordered]@{
    '5.1'          = "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"
    '5.1 32 bits'  = "$env:SystemRoot\SysWOW64\WindowsPowerShell\v1.0\powershell.exe"
}
$siete = Get-Command pwsh.exe -ErrorAction SilentlyContinue
if ($siete) { $motores['7'] = $siete.Source }
$total = 0; $seNego = 0
try {
    # Primero, que la marca sirva: sin control, la escritura simulada tiene que aparecer
    $n = 0
    foreach ($m in $motores.Keys) {
        foreach ($c in @('(sin control)') + @($casos.Keys)) {
            $n++; $marca = "$tmp\marca-$n.txt"; $ps1 = "$tmp\caso-$n.ps1"
            $cuerpo = $escribe; if ($c -ne '(sin control)') { $cuerpo = $casos[$c] }
            [IO.File]::WriteAllText($ps1, $cuerpo.Replace('MARCA', $marca))
            $ErrorActionPreference = 'Continue'
            $null = & $motores[$m] -NoProfile -NonInteractive -ExecutionPolicy Bypass -File $ps1 2>&1
            $codigo = $LASTEXITCODE; $ErrorActionPreference = 'Stop'
            $escribio = [IO.File]::Exists($marca)
            if ($c -eq '(sin control)') { if (-not $escribio) { throw 'la escritura simulada no funciona: la prueba no vale' }; continue }
            $total++; $ok = -not $escribio; if ($ok) { $seNego++ }
            $txt = 'SE NEGO'; if (-not $ok) { $txt = 'DEJO PASAR' }
            '{0,-12} {1,-50} {2} (codigo {3})' -f $m, $c, $txt, $codigo
        }
    }
}
finally { [IO.Directory]::Delete($tmp, $true) }
$t = & "$PSScriptRoot\tabla-control.ps1"
"Procesos en esta PC: $seNego/$total se negaron"
"Tabla de decision:   $($t.bien)/$($t.casos)"
if ($seNego -eq $total -and $t.bien -eq $t.casos) { 'RESULTADO: OK'; exit 0 } else { 'RESULTADO: FALLA'; exit 1 }
