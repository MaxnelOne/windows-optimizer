# Sondeo de la 0.3 (T-017): qué aplicaciones, características, capacidades e hibernación trae la VM. Solo lee. Desde la raíz del repo:
#   powershell -NoProfile -ExecutionPolicy Bypass -File pruebas\laboratorio\laboratorio.ps1 -Script pruebas\pester\vm\ensayos\sondeo-paquetes.ps1 -Incluir catalogo,pruebas\pester\vm\ensayos
$ErrorActionPreference = 'Stop'
# Cada parte por separado: que una falle no esconde las demás
function Invoke-Parte([string]$Nombre, [scriptblock]$Hacer) { "== $Nombre"; try { & $Hacer } catch { "  FALLA: $($_.Exception.Message)" } }
Import-Module "$PSScriptRoot\..\..\..\laboratorio\vm\control.psm1" -Force
Assert-Laboratorio
$cv = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
"edicion $($cv.EditionID) build $($cv.CurrentBuild).$($cv.UBR) $($cv.DisplayVersion)"
# Lo que pide el catálogo, por tipo
$pedidos = @{ appx = @{}; caracteristica_opcional = @{}; capacidad = @{} }
foreach ($f in Get-ChildItem "$env:OPTLAB_REPO\catalogo\atomos\*.json") {
    $d = Get-Content $f.FullName -Raw -Encoding UTF8 | ConvertFrom-Json
    foreach ($a in $d.atomos) { if ($pedidos.ContainsKey($a.tipo)) { $pedidos[$a.tipo][$a.objetivo.nombre] = "$($a.accion) $($a.reversion.reversibilidad)" } }
}
Invoke-Parte 'aplicaciones' {
    $prov = @(Get-AppxProvisionedPackage -Online | ForEach-Object { $_.DisplayName })
    $inst = @(Get-AppxPackage -AllUsers | ForEach-Object { $_.Name })
    "aprovisionadas: $($prov.Count) ($($prov -join ', ')); instaladas en alguna cuenta: $($inst.Count)"
    $hay = @($pedidos.appx.Keys | Where-Object { $prov -ccontains $_ -or $inst -ccontains $_ })
    "del catálogo: $($hay.Count) de $($pedidos.appx.Count)"; foreach ($n in ($hay | Sort-Object)) { "  appx $n [$($pedidos.appx[$n])] aprovisionada=$($prov -ccontains $n) instalada=$($inst -ccontains $n)" }
}
Invoke-Parte 'características' {
    $todas = @{}; foreach ($x in Get-WindowsOptionalFeature -Online) { $todas[$x.FeatureName] = [string]$x.State }
    foreach ($n in ($pedidos.caracteristica_opcional.Keys | Sort-Object)) { "  opt $n [$($pedidos.caracteristica_opcional[$n])] $(if ($todas.ContainsKey($n)) { $todas[$n] } else { 'NO EXISTE' })" }
}
Invoke-Parte 'características con dism.exe' { & "$env:SystemRoot\System32\dism.exe" /Online /Get-FeatureInfo /FeatureName:Recall 2>&1 | Select-Object -Last 8 | ForEach-Object { "  $_" } }
Invoke-Parte 'capacidades' {
    $caps = @{}; foreach ($x in Get-WindowsCapability -Online) { $caps[$x.Name] = [string]$x.State }
    foreach ($n in ($pedidos.capacidad.Keys | Sort-Object)) { "  cap $n [$($pedidos.capacidad[$n])] $(if ($caps.ContainsKey($n)) { $caps[$n] } else { 'NO EXISTE' })" }
}
Invoke-Parte 'hibernación' {
    "  HibernateEnabled = $((Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Power' -ErrorAction SilentlyContinue).HibernateEnabled)"
    & "$env:SystemRoot\System32\powercfg.exe" /a 2>&1 | ForEach-Object { "  $_" }
}
exit 0
