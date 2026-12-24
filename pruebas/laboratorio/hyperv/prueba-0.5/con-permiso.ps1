<#
.SYNOPSIS
Corre paquete.ps1 en la VM y contesta que si al pedido de permiso de Windows, con el teclado de la VM. En la PC. Solo ASCII.

.DESCRIPTION
El pedido sale en el escritorio seguro, donde ningun programa de adentro puede escribir. Cuando la consola de la prueba dice
PIDE-PERMISO, guarda una captura y aprieta Alt+S (Si) por Hyper-V; si a los 12 s sigue, Izquierda y Enter. Solo la VM del
laboratorio. Codigos de salida: los de correr.ps1.
#>
param([Parameter(Mandatory)][string]$Zip, [Parameter(Mandatory)][string]$Huella, [Parameter(Mandatory)][string]$Version, [Parameter(Mandatory)][string]$Get, [Parameter(Mandatory)][string]$Pester, [Parameter(Mandatory)][string]$Destino)
$ErrorActionPreference = 'Stop'
$maquina = 'OptLab-W11'; $aqui = 'pruebas\laboratorio'; $lab = [IO.Path]::GetFullPath("$PSScriptRoot\..\.."); $vm = 'C:\OptLab\entrada\repo'
# Rutas de esos archivos dentro del repo
$antes = @(Get-ChildItem "$lab\resultados" -Directory -Filter '*-hyperv-paquete-*' | ForEach-Object { $_.Name })
$arg = "-Zip $vm\$Zip -Huella $Huella -Version $Version -Get $vm\$Get -Pester $vm\$Pester"
$orden = "& '$PSScriptRoot\..\correr.ps1' -Script '$aqui\hyperv\prueba-0.5\paquete.ps1' -Incluir '$aqui\hyperv\prueba-0.5','$aqui\vm','$Zip','$Get','$Pester' -Argumentos '$arg' -Cuenta interactivo -TiempoLimite 3600 -Maquina $maquina -Esperar 600; exit `$LASTEXITCODE"
$p = Start-Process powershell.exe "-NoProfile -ExecutionPolicy Bypass -EncodedCommand $([Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($orden)))" -WindowStyle Hidden -PassThru; $null = $p.Handle
function Send-Teclas([int[]]$Juntas) {
    $cs = Get-CimInstance -Namespace root\virtualization\v2 -ClassName Msvm_ComputerSystem -Filter "ElementName='$maquina'"
    $t = Get-CimAssociatedInstance -InputObject $cs -ResultClassName Msvm_Keyboard
    foreach ($k in $Juntas) { [void](Invoke-CimMethod -InputObject $t -MethodName PressKey -Arguments @{ keyCode = [uint32]$k }) }
    foreach ($k in $Juntas[($Juntas.Count - 1)..0]) { [void](Invoke-CimMethod -InputObject $t -MethodName ReleaseKey -Arguments @{ keyCode = [uint32]$k }) }
}
function Read-Consola { if ($script:n -and (Test-Path "$($script:n)\salida\consola.txt")) { $s = New-Object IO.FileStream("$($script:n)\salida\consola.txt", 'Open', 'Read', 'ReadWrite'); $x = (New-Object IO.StreamReader($s)).ReadToEnd(); $s.Dispose(); $x } else { '' } }
$n = $null; $hechos = 0; $otra = 0
while (-not $p.HasExited) {
    Start-Sleep -Seconds 2
    if (-not $n) { $n = @(Get-ChildItem "$lab\resultados" -Directory -Filter '*-hyperv-paquete-*' | Where-Object { $antes -cnotcontains $_.Name } | ForEach-Object { $_.FullName })[0]; continue }
    if ([regex]::Matches((Read-Consola), 'SIGUE-EL-PEDIDO').Count -gt $otra) { $otra++; 'sigue el pedido: Izquierda y Enter'; Send-Teclas @(0x25); Start-Sleep -Milliseconds 300; Send-Teclas @(0x0D) }
    if ([regex]::Matches((Read-Consola), 'PIDE-PERMISO').Count -le $hechos) { continue }
    $hechos++; Start-Sleep -Seconds 2
    try { [void](& "$PSScriptRoot\..\pantalla.ps1" -Destino "$n\permiso-$hechos.png" -Nombre $maquina) } catch { "captura $hechos : $($_.Exception.Message)" }
    Send-Teclas @(0x12, 0x53)
}
$cod = $p.ExitCode
if ($n) { $d = Join-Path $Destino (Split-Path $n -Leaf); [void][IO.Directory]::CreateDirectory($d); Get-ChildItem $n | Where-Object { $_.Name -cne 'entrada' } | Copy-Item -Destination $d -Recurse -Force; "resultados en $d" }
"correr.ps1 termino con $cod"; exit $cod
