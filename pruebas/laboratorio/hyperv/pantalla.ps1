<#
.SYNOPSIS
Guarda una captura de la pantalla de la VM del laboratorio en un PNG. Sirve para ver en que anda la
instalacion o una prueba trabada, sin abrir la consola de Hyper-V. Solo lee.

.EXAMPLE
powershell -NoProfile -ExecutionPolicy Bypass -File pruebas\laboratorio\hyperv\pantalla.ps1 -Destino $env:TEMP\vm.png
#>
param(
    [Parameter(Mandatory)][string]$Destino,
    [string]$Nombre = 'OptLab-W11',
    [int]$Ancho = 1024,
    [int]$Alto = 768
)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$ns = 'root\virtualization\v2'
$cs = Get-CimInstance -Namespace $ns -ClassName Msvm_ComputerSystem -Filter "ElementName='$Nombre'"
if (-not $cs) { throw "no existe la VM $Nombre" }
$cfg = Get-CimAssociatedInstance -InputObject $cs -ResultClassName Msvm_VirtualSystemSettingData |
    Where-Object VirtualSystemType -eq 'Microsoft:Hyper-V:System:Realized'
$svc = Get-CimInstance -Namespace $ns -ClassName Msvm_VirtualSystemManagementService
$r = Invoke-CimMethod -InputObject $svc -MethodName GetVirtualSystemThumbnailImage -Arguments @{
    TargetSystem = $cfg; WidthPixels = [uint16]$Ancho; HeightPixels = [uint16]$Alto }
if ($r.ReturnValue -ne 0 -or -not $r.ImageData) { throw "Hyper-V no devolvio la imagen ($($r.ReturnValue))" }
# Viene en RGB 565, de arriba hacia abajo
$bmp = New-Object Drawing.Bitmap($Ancho, $Alto, [Drawing.Imaging.PixelFormat]::Format16bppRgb565)
$d = $bmp.LockBits((New-Object Drawing.Rectangle(0, 0, $Ancho, $Alto)), 'WriteOnly', $bmp.PixelFormat)
$img = [byte[]]$r.ImageData
$fila = $Ancho * 2
if ($img.Length -lt $fila * $Alto) { $bmp.UnlockBits($d); throw "la imagen vino corta: $($img.Length) bytes" }
for ($y = 0; $y -lt $Alto; $y++) {
    [Runtime.InteropServices.Marshal]::Copy($img, $y * $fila, [IntPtr]($d.Scan0.ToInt64() + $y * $d.Stride), $fila)
}
$bmp.UnlockBits($d)
$bmp.Save($Destino, [Drawing.Imaging.ImageFormat]::Png)
$bmp.Dispose()
$Destino
