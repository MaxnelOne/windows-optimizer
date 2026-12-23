<#
.SYNOPSIS
Comprueba una ISO de Windows bajada de Microsoft: tamano esperado, SHA-256, firma de setup.exe y lista de imagenes.

.DESCRIPTION
Monta la ISO solo para leer, revisa que setup.exe (y sources\setup.exe) tengan firma Authenticode valida de
Microsoft, lee las imagenes de install.wim o install.esd sin DISM y desmonta. Escribe el resultado en
<iso>.json al lado de la ISO y lo devuelve. Solo ASCII.

Codigos de salida: 0 bien - 1 algo no coincide

.EXAMPLE
powershell -NoProfile -ExecutionPolicy Bypass -File pruebas\laboratorio\hyperv\verificar-iso.ps1 -Iso D:\VMs\iso\Win10-x64-es-mx-22H2.iso -Tamano 5827438592 -Origen https://...
#>
param(
    [Parameter(Mandatory)][string]$Iso,
    # Tamano en bytes que anuncio el servidor de Microsoft (Content-Length)
    [Parameter(Mandatory)][long]$Tamano,
    # De donde se bajo (pagina oficial y servidor), para dejarlo anotado
    [string]$Origen = ''
)
$ErrorActionPreference = 'Stop'
. ([IO.Path]::Combine($PSScriptRoot, 'respuesta.ps1'))
$r = [ordered]@{ formato = 'optlab-iso 1'; archivo = [IO.Path]::GetFileName($Iso); origen = $Origen }
$fallas = New-Object System.Collections.ArrayList
$r.tamano = (Get-Item $Iso).Length
if ($r.tamano -ne $Tamano) { [void]$fallas.Add("tamano $($r.tamano), se esperaba $Tamano") }
$r.sha256 = (Get-FileHash $Iso -Algorithm SHA256).Hash
$m = Mount-DiskImage -ImagePath $Iso -PassThru
try {
    $letra = ($m | Get-Volume).DriveLetter
    $r.firmas = foreach ($rel in 'setup.exe', 'sources\setup.exe') {
        $f = "${letra}:\$rel"
        if (-not (Test-Path $f)) { [void]$fallas.Add("falta $rel"); continue }
        $s = Get-AuthenticodeSignature $f
        $sujeto = if ($s.SignerCertificate) { $s.SignerCertificate.Subject } else { '' }
        $o = [ordered]@{ archivo = $rel; estado = "$($s.Status)"; firmante = $sujeto; emisor = $(if ($s.SignerCertificate) { $s.SignerCertificate.Issuer } else { '' })
            version = (Get-Item $f).VersionInfo.ProductVersion }
        if ($o.estado -ne 'Valid' -or $sujeto -notmatch 'O=Microsoft Corporation') { [void]$fallas.Add("firma de ${rel}: $($o.estado) $sujeto") }
        $o
    }
    $wim = @('install.wim', 'install.esd' | ForEach-Object { "${letra}:\sources\$_" } | Where-Object { Test-Path $_ })
    if ($wim.Count -ne 1) { [void]$fallas.Add('no hay un unico install.wim o install.esd') }
    else {
        $r.imagenes_de = [IO.Path]::GetFileName($wim[0])
        $r.imagenes = @(Get-ImagenesWim $wim[0] | ForEach-Object { [ordered]@{ indice = $_.Indice; nombre = $_.Nombre; edicion = $_.Edicion; build = $_.Build; idioma = $_.Idioma; instalacion = $_.Instalacion } })
    }
}
finally { [void](Dismount-DiskImage -ImagePath $Iso) }
$r.comprobada = [DateTime]::UtcNow.ToString('o')
$r.fallas = @($fallas)
[IO.File]::WriteAllText("$Iso.json", ($r | ConvertTo-Json -Depth 5), (New-Object Text.UTF8Encoding($false)))
$r | ConvertTo-Json -Depth 5
if ($fallas.Count) { exit 1 } else { exit 0 }
