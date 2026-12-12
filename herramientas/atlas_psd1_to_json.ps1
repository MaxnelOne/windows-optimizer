# Convierte las definiciones .psd1 de Atlas (Tweaks y Toggles) a JSON.
# Import-PowerShellDataFile usa el parser restringido de datos: no ejecuta código.
param([Parameter(Mandatory)][string]$AtlasRoot, [Parameter(Mandatory)][string]$OutFile)
$mod = Join-Path $AtlasRoot 'package\Executables\AtlasModules'
$out = [ordered]@{ tweaks = @(); toggles = @(); manifest = $null; errors = @() }
$manifestPath = Join-Path $mod 'Scripts\Tweaks\tweaks.manifest.psd1'
if (Test-Path -LiteralPath $manifestPath) { $out.manifest = Import-PowerShellDataFile -LiteralPath $manifestPath }
foreach ($kind in 'Tweaks', 'Toggles') {
    $root = if ($kind -eq 'Tweaks') { Join-Path $mod 'Scripts\Tweaks' } else { Join-Path $mod 'Toggles' }
    Get-ChildItem -LiteralPath $root -Recurse -Filter *.psd1 -File | Where-Object Name -ne 'tweaks.manifest.psd1' | ForEach-Object {
        $relPath = $_.FullName.Substring($AtlasRoot.Length + 1).Replace('\', '/')
        try {
            $d = Import-PowerShellDataFile -LiteralPath $_.FullName
            $entry = [ordered]@{ file = $relPath; slug = $_.FullName.Substring($root.Length + 1).Replace('\', '/') -replace '\.psd1$', ''; data = $d }
            if ($kind -eq 'Tweaks') { $out.tweaks += $entry } else { $out.toggles += $entry }
        } catch {
            $out.errors += "$relPath : $($_.Exception.Message)"
        }
    }
}
$out | ConvertTo-Json -Depth 12 | Out-File -LiteralPath $OutFile -Encoding utf8
"Atlas: {0} tweaks, {1} toggles, {2} errores" -f $out.tweaks.Count, $out.toggles.Count, $out.errors.Count
