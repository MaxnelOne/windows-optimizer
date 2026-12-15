# Comprueba EN LA VM que el control deja pasar con cada cuenta y motor que hay adentro. Solo ASCII.
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\..\vm\control.psm1" -Force
Assert-Laboratorio
Import-Module "$PSScriptRoot\..\vm\cuentas.psm1" -Force

$dir = 'C:\OptLab\paso'; [void](New-Item -ItemType Directory $dir)
& icacls.exe $dir /grant '*S-1-5-32-545:(OI)(CI)M' | Out-Null
$ps1 = "$dir\caso.ps1"
[IO.File]::WriteAllText($ps1, "param(`$marca)`n`$ErrorActionPreference = 'Stop'`nImport-Module '$env:OPTLAB_REPO\pruebas\laboratorio\vm\control.psm1' -Force`nAssert-Laboratorio`n[IO.File]::WriteAllText(`$marca, 'paso')")
$admin = New-CuentaLab -Nombre 'OptLabOtroAdmin' -Administrador
$comun = New-CuentaLab -Nombre 'OptLabComun'
$ps = @{ '5.1' = "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"; '5.1 32 bits' = "$env:SystemRoot\SysWOW64\WindowsPowerShell\v1.0\powershell.exe" }
$motores = @('5.1', '5.1 32 bits')
if ($PSVersionTable.PSVersion.Major -ge 7) { $ps['7'] = [Diagnostics.Process]::GetCurrentProcess().MainModule.FileName; $motores += '7' }
$r = [ordered]@{}; $n = 0
foreach ($m in $motores) {
    foreach ($q in 'esta cuenta', 'administrador elevado', 'cuenta comun') {
        $n++; $marca = "$dir\marca-$n.txt"
        $arg = "-NoProfile -NonInteractive -ExecutionPolicy Bypass -File $ps1 $marca"
        switch ($q) {
            'esta cuenta' { $null = & $ps[$m] $arg.Split(' ') }
            'administrador elevado' { [void](Wait-ComoCuenta (Start-ComoCuenta $admin $ps[$m] $arg) 120) }
            'cuenta comun' { [void](Wait-ComoCuenta (Start-ComoCuenta $comun $ps[$m] $arg) 120) }
        }
        $r["$m, $q"] = [IO.File]::Exists($marca)
    }
}
$t = & "$PSScriptRoot\tabla-control.ps1"
$r['tabla de decision'] = "$($t.bien)/$($t.casos)"
[IO.File]::WriteAllText("$env:OPTLAB_SALIDA\resultado.json", ($r | ConvertTo-Json))
if (@($r.Values | Where-Object { $_ -is [bool] -and -not $_ }).Count -or $t.bien -ne $t.casos) { exit 1 } else { exit 0 }
