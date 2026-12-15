# Foto de SOLO LECTURA de la PC, para comprobar que el laboratorio no le cambia nada.
#
#   powershell -NoProfile -ExecutionPolicy Bypass -File pruebas\laboratorio\foto-pc.ps1 -Guardar antes.json
#   powershell -NoProfile -ExecutionPolicy Bypass -File pruebas\laboratorio\foto-pc.ps1 -Comparar antes.json
#
# Todo lo que crean los ensayos lleva la marca "OptLab" o "OptimizerRebuild" en el nombre, asi que se
# busca esa marca en todo el registro que esta cuenta puede leer. Ademas se comparan listas que no
# deberian cambiar solas. Solo ASCII en los .ps1: Windows PowerShell 5.1 lee como ANSI un archivo sin BOM.
[CmdletBinding(DefaultParameterSetName = 'Guardar')]
param(
    [Parameter(Mandatory, ParameterSetName = 'Guardar')][string]$Guardar,
    [Parameter(Mandatory, ParameterSetName = 'Comparar')][string]$Comparar
)
$ErrorActionPreference = 'Stop'
$sid = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value

function Find-Marca {
    $r = @()
    foreach ($raiz in 'HKLM', "HKU\$sid", "HKU\${sid}_Classes") {
        foreach ($marca in 'OptLab', 'OptimizerRebuild') {
            # /k /v: nombres de claves y de valores. reg.exe no sigue los enlaces con esta busqueda.
            $r += @(& reg.exe query $raiz /f $marca /s /k /v 2>$null | Where-Object { $_ -match '^HKEY' -or $_ -match "^\s+\S*$marca" })
        }
    }
    @($r | Sort-Object -Unique)
}
function Get-Pares([string]$ruta) {
    $k = Get-Item -LiteralPath $ruta -ErrorAction SilentlyContinue
    if ($k) { @($k.GetValueNames() | Sort-Object | ForEach-Object { '{0}={1}' -f $_, ($k.GetValue($_, '', 'DoNotExpandEnvironmentNames') -join ';') }) } else { @() }
}
$foto = [ordered]@{
    marcas_registro = Find-Marca
    programdata     = @(Get-ChildItem -LiteralPath $env:ProgramData -Force | ForEach-Object Name | Sort-Object)
    cuentas         = @(Get-LocalUser | ForEach-Object { "$($_.Name)|$($_.SID)|$($_.Enabled)" } | Sort-Object)
    administradores = @(Get-LocalGroupMember -SID 'S-1-5-32-544' | ForEach-Object { "$($_.SID)" } | Sort-Object)
    servicios       = @(Get-ChildItem 'HKLM:\SYSTEM\CurrentControlSet\Services' -ErrorAction SilentlyContinue | ForEach-Object {
            $n = $_.PSChildName
            # Los servicios por usuario llevan un sufijo que cambia en cada inicio de sesion
            if ($n -notmatch '_[0-9a-f]{4,}$') { "$n|$($_.GetValue('Start'))|$($_.GetValue('ImagePath', '', 'DoNotExpandEnvironmentNames'))" } } | Sort-Object)
    tareas          = @(Get-ScheduledTask | ForEach-Object { "$($_.TaskPath)$($_.TaskName)|$($_.State -eq 'Disabled')" } | Sort-Object)
    caracteristicas = @(Get-CimInstance Win32_OptionalFeature | ForEach-Object { "$($_.Name)|$($_.InstallState)" } | Sort-Object)
    inicio          = @(Get-Pares 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run') + @(Get-Pares 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run')
    entorno         = @(Get-Pares 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Environment') + @(Get-Pares 'HKCU:\Environment')
    uac             = Get-Pares 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System'
    sandbox         = Get-Pares 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Sandbox'
    directiva_ps    = @(Get-ExecutionPolicy -List | ForEach-Object { "$($_.Scope)=$($_.ExecutionPolicy)" })
    letras          = @([IO.DriveInfo]::GetDrives() | ForEach-Object { $_.Name })
}
# El proceso que saca la foto puede traer su propia directiva (-ExecutionPolicy Bypass): no es de la PC
$foto.directiva_ps = @($foto.directiva_ps | Where-Object { $_ -notmatch '^Process=' })

if ($Guardar) {
    [IO.File]::WriteAllText([IO.Path]::GetFullPath([IO.Path]::Combine($PWD.ProviderPath, $Guardar)), ($foto | ConvertTo-Json -Depth 4))
    foreach ($k in $foto.Keys) { '{0,-16} {1}' -f $k, @($foto[$k]).Count }
    exit 0
}
$antes = [IO.File]::ReadAllText([IO.Path]::GetFullPath([IO.Path]::Combine($PWD.ProviderPath, $Comparar))) | ConvertFrom-Json
$total = 0
foreach ($k in $foto.Keys) {
    # 5.1 guarda una lista vacia como {}: solo cuentan los textos
    $a = @($antes.$k | Where-Object { $_ -is [string] }); $b = @($foto[$k] | Where-Object { $_ -is [string] })
    $fuera = @($a | Where-Object { $b -cnotcontains $_ }); $nuevo = @($b | Where-Object { $a -cnotcontains $_ })
    $total += $fuera.Count + $nuevo.Count
    '{0,-16} antes {1,5}  ahora {2,5}  diferencias {3}' -f $k, $a.Count, $b.Count, ($fuera.Count + $nuevo.Count)
    $fuera | ForEach-Object { "    - $_" }; $nuevo | ForEach-Object { "    + $_" }
}
"TOTAL de diferencias: $total"
if ($total) { exit 1 } else { exit 0 }
