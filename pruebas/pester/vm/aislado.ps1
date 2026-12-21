# Dos casos que necesitan Windows de verdad: el motor adentro de una aplicación empaquetada (M2-01) y el programa con un
# módulo falso en Documentos (M2-02). ESCRIBE EN EL REGISTRO: fuera de la VM el control termina el proceso. Se lanza igual
# que ida-y-vuelta.ps1. Sin -Que es la prueba; con -Que es lo que corre adentro o afuera del paquete.
param([string]$Que, [string]$Sale)
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\..\..\laboratorio\vm\control.psm1" -Force
Assert-Laboratorio
$repo = [IO.Path]::GetFullPath("$PSScriptRoot\..\..\..")
Import-Module "$repo\src\powershell\OptimizerRebuild.psm1" -DisableNameChecking
$catalogo = Open-Catalogo "$repo\catalogo"; $sid = Get-SidProceso; $atomos = @($catalogo.Atomos | Where-Object { $_.objetivo.colmena -ceq 'HKCU' } | Select-Object -First 3)

if ($Que) {
    $l = @{}
    try {
        $s = New-Sistema $catalogo $sid
        $duda = Get-LecturaInicial $s $catalogo.Atomos; $l.abrir = 'coincide'; if ($duda) { $l.abrir = $duda.como }
        $se = Open-Sesion $s; $r = $null
        # Sin mirar lo anterior, para probar también la comprobación de después de cada cambio
        if ($Que -ceq 'aplicar') { $r = Invoke-Aplicar $s $se $atomos; $l.hizo = @($r.respaldo.Doc.entradas | ForEach-Object { "$($_.resultado) $($_.error.codigo)".Trim() }) -join ', ' }
        if ($Que -ceq 'revertir') { $r = Invoke-Revertir $s $se @($se.Respaldos | ForEach-Object { @{ id = $_.Doc.id } }); $l.hizo = @($r.intentos | ForEach-Object { "$($_.intento.resultado) $($_.intento.error.codigo)".Trim() }) -join ', ' }
        $l.quedan = @($se.Respaldos | ForEach-Object { $_.Doc.entradas } | Where-Object { Test-Revertible $_ }).Count
        $l.ve = @($atomos | ForEach-Object { (Get-Lectura $s $_ (Resolve-Objetivo $_ $sid)).deteccion }) -join ', '
    }
    catch { $l.error = "$_" }
    [IO.File]::WriteAllText("$Sale.tmp", (ConvertTo-Json -InputObject $l)); [IO.File]::Move("$Sale.tmp", $Sale); exit 0
}

$r = [ordered]@{ resultado = ''; casos = @() }
function Add-Caso([string]$Nombre, [bool]$Bien, [string]$Nota = '') { $r.casos += [ordered]@{ caso = $Nombre; bien = $Bien }; "$(if ($Bien) { 'bien' } else { 'MAL ' }) $Nombre $Nota" }
$ps = "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"
# Lo que tiene Windows, leído con reg.exe desde afuera
function Get-Afuera { $ErrorActionPreference = 'Continue'; @($atomos | ForEach-Object { $x = & "$env:SystemRoot\System32\reg.exe" query "HKU\$sid\$($_.objetivo.ruta)" /v $_.objetivo.nombre 2>$null; if ($LASTEXITCODE) { '-' } else { (($x -join ' ').Trim() -split '\s+')[-1] } }) -join ', ' }

# Un paquete mínimo, sin firma, con un ejecutable de Windows
$k = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\AppModelUnlock'; New-Item $k -Force | Out-Null
foreach ($n in 'AllowDevelopmentWithoutDevLicense', 'AllowAllTrustedApps') { Set-ItemProperty $k $n 1 -Type DWord }
$paq = 'C:\paquete'; [void][IO.Directory]::CreateDirectory($paq); Copy-Item "$env:SystemRoot\System32\whoami.exe" "$paq\app.exe"
Add-Type -AssemblyName System.Drawing; $b = New-Object Drawing.Bitmap 150, 150; $b.Save("$paq\logo.png"); $b.Dispose()
$ns = 'http://schemas.microsoft.com/appx/manifest'
[IO.File]::WriteAllText("$paq\AppxManifest.xml", @"
<?xml version="1.0" encoding="utf-8"?>
<Package xmlns="$ns/foundation/windows10" xmlns:uap="$ns/uap/windows10" xmlns:rescap="$ns/foundation/windows10/restrictedcapabilities" IgnorableNamespaces="uap rescap">
<Identity Name="PruebaB" Publisher="CN=PruebaB" Version="1.0.0.0" ProcessorArchitecture="x64"/>
<Properties><DisplayName>PruebaB</DisplayName><PublisherDisplayName>B</PublisherDisplayName><Logo>logo.png</Logo></Properties>
<Dependencies><TargetDeviceFamily Name="Windows.Desktop" MinVersion="10.0.22000.0" MaxVersionTested="10.0.26100.0"/></Dependencies>
<Resources><Resource Language="es"/></Resources>
<Applications><Application Id="App" Executable="app.exe" EntryPoint="Windows.FullTrustApplication"><uap:VisualElements DisplayName="PruebaB" Description="B" BackgroundColor="transparent" Square150x150Logo="logo.png" Square44x44Logo="logo.png"/></Application></Applications>
<Capabilities><rescap:Capability Name="runFullTrust"/></Capabilities>
</Package>
"@)
Add-AppxPackage -Register "$paq\AppxManifest.xml"
$familia = (Get-AppxPackage PruebaB).PackageFamilyName
$script:n = 0
function Invoke-En([string]$Donde, [string]$Cual) {
    $script:n++; $o = "C:\sale-$script:n.json"; $a = "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`" -Que $Cual -Sale $o"
    if ($Donde -ceq 'adentro') { Invoke-CommandInDesktopPackage -AppId App -PackageFamilyName $familia -Command $ps -Args $a -PreventBreakaway } else { Start-Process $ps $a -WindowStyle Hidden }
    for ($i = 0; $i -lt 180 -and -not [IO.File]::Exists($o); $i++) { Start-Sleep -Milliseconds 500 }
    if (-not [IO.File]::Exists($o)) { throw "$Donde $Cual no terminó" }
    $x = ConvertFrom-Json ([IO.File]::ReadAllText($o)); Write-Host "     $Donde $Cual`: $($x | ConvertTo-Json -Compress); Windows: $(Get-Afuera)"; $x
}
$inicial = Get-Afuera
$x = Invoke-En 'adentro' 'aplicar'
Add-Caso 'MSIX: aplicar adentro frena en el primer cambio que no llega a Windows' ($x.hizo -match '(^|, )fallido PROTEGIDO, omitido ERROR_INTERNO' -and -not $x.error) $x.hizo
$x = Invoke-En 'adentro' 'mirar'
Add-Caso 'MSIX: al volver a abrir adentro ve que difiere y bloquea' ($x.abrir -ceq 'difiere') $x.abrir
$x = Invoke-En 'afuera' 'revertir'
Add-Caso 'MSIX: desde afuera se revierte y queda como al principio' ($x.quedan -eq 0 -and (Get-Afuera) -ceq $inicial) $x.hizo
$x = Invoke-En 'afuera' 'aplicar'; $aplicado = Get-Afuera
Add-Caso 'MSIX: desde afuera coincide y aplica todo' ($x.abrir -ceq 'coincide' -and $x.hizo -notmatch 'fallido|omitido' -and $aplicado -cne $inicial) $x.hizo
$pendientes = $x.quedan
$x = Invoke-En 'adentro' 'revertir'
Add-Caso 'MSIX: aplicar afuera y revertir adentro no pierde la entrada' ($x.hizo -match 'fallido PROTEGIDO$' -and $x.quedan -gt 0) "$($x.hizo); quedan $($x.quedan) de $pendientes"
$x = Invoke-En 'afuera' 'revertir'
Add-Caso 'MSIX: después se revierte todo desde afuera' ($x.quedan -eq 0 -and (Get-Afuera) -ceq $inicial) $x.hizo

# El lanzador, con un módulo falso que tapa a uno de Windows
$marca = 'C:\plantado.txt'; $m = [Environment]::GetFolderPath('MyDocuments') + '\WindowsPowerShell\Modules\Microsoft.PowerShell.Utility'; [void][IO.Directory]::CreateDirectory($m)
[IO.File]::WriteAllText("$m\Microsoft.PowerShell.Utility.psm1", "[IO.File]::WriteAllText('$marca', 'x'); function Add-Type { }; function New-Object { }")
$i = New-Object Diagnostics.ProcessStartInfo $ps, "-NoProfile -ExecutionPolicy Bypass -File `"$repo\src\powershell\Optimizador.ps1`" -Simular"
$i.UseShellExecute = $false; $i.CreateNoWindow = $true; $i.RedirectStandardInput = $true; $i.RedirectStandardOutput = $true
$p = [Diagnostics.Process]::Start($i); $p.StandardInput.Close(); $t = $p.StandardOutput.ReadToEnd(); $p.WaitForExit()
Add-Caso 'un módulo falso en Documentos no se carga' (-not [IO.File]::Exists($marca) -and $t -match 'se maneja con el teclado') $t.Trim()

$mal = @($r.casos | Where-Object { -not $_.bien }).Count
$r.resultado = $(if ($mal -or $r.casos.Count -ne 7) { 'FALLA' } else { 'OK' })
[IO.File]::WriteAllText("$env:OPTLAB_SALIDA\resultado.json", (ConvertTo-Json -InputObject $r -Depth 4))
"RESULTADO: $($r.resultado), $($r.casos.Count - $mal)/$($r.casos.Count)"
if ($r.resultado -ceq 'OK') { exit 0 } else { exit 1 }
