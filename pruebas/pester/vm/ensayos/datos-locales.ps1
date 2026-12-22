# ¿Quitar una aplicación de la cuenta y revertir conserva sus datos locales (LocalState)? (T-017). Quita y registra con las
# mismas funciones del motor (EquipoWindows.QuitarApp y RegistrarApp). ESCRIBE EN WINDOWS: solo en una máquina virtual, con -EnLaVM.
#   powershell -NoProfile -ExecutionPolicy Bypass -File datos-locales.ps1 -EnLaVM -Paquete <src\powershell> -Salida C:\prueba\datos.json
param([Parameter(Mandatory)][string]$Paquete, [Parameter(Mandatory)][string]$Salida, [switch]$EnLaVM, [string[]]$Apps = @('Microsoft.MicrosoftStickyNotes', 'Microsoft.WindowsSoundRecorder'))
$ErrorActionPreference = 'Stop'
$cs = Get-CimInstance Win32_ComputerSystem
if (-not $EnLaVM -or "$($cs.Manufacturer) $($cs.Model)" -notmatch 'Virtual|VMware|QEMU|VirtualBox|Xen') { [Console]::Error.WriteLine("Solo en una máquina virtual, con -EnLaVM. Esta es: $($cs.Manufacturer) $($cs.Model)"); exit 2 }
$Paquete = (Resolve-Path $Paquete).Path; $Salida = [IO.Path]::GetFullPath($Salida); [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($Salida))
Import-Module "$Paquete\OptimizerRebuild.psm1" -DisableNameChecking
$sid = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
$e = New-Object OptimizerRebuild.EquipoWindows
$r = [ordered]@{ equipo = (Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion').CurrentBuild; apps = @() }
foreach ($n in $Apps) {
    $x = [ordered]@{ app = $n }
    try {
        $a = $e.App($n, $sid)
        # Una cuenta que nunca entró al escritorio no la tiene: se registra primero, como al revertir
        if (-not $a.Instalado -and $a.Aprovisionado) { $x.registrada_antes = $e.RegistrarApp($n, $sid) }
        $p = @(Get-AppxPackage -User $sid -Name $n)[0]; if (-not $p) { throw 'no está en la cuenta' }
        $carpeta = Join-Path $env:LOCALAPPDATA "Packages\$($p.PackageFamilyName)"
        $local = Join-Path $carpeta 'LocalState'; [void][IO.Directory]::CreateDirectory($local)
        $archivo = Join-Path $local 'prueba-optimizer.txt'; [IO.File]::WriteAllText($archivo, 'dato de prueba')
        $x.carpeta = $carpeta; $x.archivo_antes = Test-Path $archivo
        $e.Olvidar(); $x.quitar = $e.QuitarApp($n, $sid); $e.Olvidar(); $x.quitada = -not $e.App($n, $sid).Instalado
        $x.carpeta_tras_quitar = Test-Path $carpeta; $x.archivo_tras_quitar = Test-Path $archivo
        $x.registrar = $e.RegistrarApp($n, $sid); $e.Olvidar(); $x.vuelve = $e.App($n, $sid).Instalado
        $x.archivo_tras_revertir = Test-Path $archivo
        if ($x.archivo_tras_revertir) { $x.contenido = [IO.File]::ReadAllText($archivo) }
    }
    catch { $x.error = $_.Exception.Message }
    $r.apps += [pscustomobject]$x
}
[IO.File]::WriteAllText($Salida, (ConvertTo-Json -InputObject $r -Depth 4)); $r | ConvertTo-Json -Depth 4
exit 0
