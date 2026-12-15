# Ensayo 4: borrar un enlace de registro y recrearlo sin tocar el destino (P-16). Solo ASCII.
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\comun.psm1" -Force
Assert-Laboratorio
$uni = [Text.Encoding]::Unicode
function ConvertTo-Nucleo([string]$r) { $r -replace '^HKLM\\', '\REGISTRY\MACHINE\' -replace '^HKU\\', '\REGISTRY\USER\' }

$lugares = [ordered]@{
    'HKLM\SOFTWARE' = 'HKLM\SOFTWARE'; 'HKLM\SYSTEM' = 'HKLM\SYSTEM\CurrentControlSet\Control'
    'HKU\<SID>' = "HKU\$yo\Software"; 'HKU\<SID>_Classes' = "HKU\${yo}_Classes"; 'HKU\.DEFAULT' = 'HKU\.DEFAULT\Software'
}
$posible = [ordered]@{}
foreach ($de in $lugares.Keys) {
    foreach ($a in $lugares.Keys) {
        $enlace = "$($lugares[$de])\OptLab4Enlace"; $destino = "$($lugares[$a])\OptLab4Destino"; $par = "$de -> $a"
        [void][Lab]::BorrarSinSeguir($enlace); [void][Lab]::BorrarArbol($destino)
        [void][Lab]::CrearClave("$destino\Hija", $null, 0); [void][Lab]::EscribirValor($destino, 'ajeno', 1, $uni.GetBytes('x'), 255)
        $fotoDestino = [Lab]::Foto($destino, $true)
        $e = [Lab]::CrearEnlace($enlace, $uni.GetBytes((ConvertTo-Nucleo $destino)), $false)
        if ($e) { $posible[$par] = "Windows no deja crearlo: error $e"; [void][Lab]::BorrarSinSeguir($enlace); [void][Lab]::BorrarArbol($destino); continue }
        $sigue = [Lab]::LeerValor($enlace, 'ajeno')
        if ([Lab]::PonerSddl($enlace, 'O:SYG:SYD:P(A;;KA;;;SY)(A;;KR;;;BA)')) { throw 'no se pudieron poner permisos al enlace' }
        # captura: bytes y permisos -> borrar -> recrear -> comparar
        $foto = [Lab]::Foto($enlace, $true); $c = [Lab]::LeerEnlace($enlace); $sd = [Lab]::LeerPermisos($enlace, $true)
        $b = [Lab]::BorrarSinSeguir($enlace); $sinEnlace = -not [Lab]::Existe($enlace); $intacto = [Lab]::Foto($destino, $true) -ceq $fotoDestino
        $r = [Lab]::CrearEnlace($enlace, $c.Datos, $false); $s = [Lab]::PonerPermisos($enlace, $sd, $true)
        $igual = [Lab]::Foto($enlace, $true) -ceq $foto; $intacto2 = [Lab]::Foto($destino, $true) -ceq $fotoDestino
        $ok = -not ($b -or $r -or $s) -and $sinEnlace -and $intacto -and $igual -and $intacto2
        $posible[$par] = $(if ($sigue.Error) { "Windows deja crearlo pero no seguirlo: error $($sigue.Error)" } else { 'Windows lo sigue' })
        Add-Caso "$par`: borrar y recrear" 'enlace identico, destino intacto' $(if ($ok) { 'enlace identico, destino intacto' } else { "borrar $b, recrear $r, permisos $s; borrado $sinEnlace, destino $intacto $intacto2, identico $(Compare-Foto $foto ([Lab]::Foto($enlace, $true)))" })
        [void][Lab]::BorrarSinSeguir($enlace); [void][Lab]::BorrarArbol($destino)
    }
}
Add-Dato 'combinaciones' $posible

# Casos sueltos, en HKLM\SOFTWARE
$enlace = 'HKLM\SOFTWARE\OptLab4Enlace'; $destino = 'HKLM\SOFTWARE\OptLab4Destino'; $b = $uni.GetBytes((ConvertTo-Nucleo $destino))
$e = [Lab]::CrearEnlace($enlace, $b, $false); $foto = [Lab]::Foto($enlace, $true); $sd = [Lab]::LeerPermisos($enlace, $true)
[void][Lab]::BorrarSinSeguir($enlace); [void][Lab]::CrearEnlace($enlace, $b, $false); [void][Lab]::PonerPermisos($enlace, $sd, $true)
Add-Caso 'enlace a un destino que no existe: se recrea identico y no crea el destino' $true (-not $e -and [Lab]::Foto($enlace, $true) -ceq $foto -and -not [Lab]::Existe($destino))
[void][Lab]::BorrarSinSeguir($enlace)

$e = [Lab]::CrearEnlace($enlace, $b, $true); $volatil = [Lab]::Foto($enlace, $true)
Add-Dato 'enlace volatil' "crear: error $e; su contenido y permisos $(if ($volatil -ceq $foto) { 'se leen igual que los de uno permanente' } else { 'se leen distinto' })"
[void][Lab]::BorrarSinSeguir($enlace)

[void][Lab]::CrearClave($destino, $null, 0); [void][Lab]::EscribirValor($destino, 'ajeno', 4, [byte[]](1, 0, 0, 0), 255)
$e = [Lab]::CrearEnlace($enlace, ($b + [byte[]](0, 0)), $false)
Add-Dato 'destino escrito con un nulo final' "crear: error $e; seguirlo: $(Format-Valor ([Lab]::LeerValor($enlace, 'ajeno')))"
[void][Lab]::BorrarSinSeguir($enlace)

[void][Lab]::CrearEnlace($enlace, $b, $false); $e = [Lab]::BorrarClave($enlace)
Add-Dato 'borrar el enlace con RegDeleteKeyExW' "error $e; el enlace $(if ([Lab]::Existe($enlace)) { 'sigue' } else { 'se borro' }); el destino $(if ([Lab]::Existe($destino)) { 'sigue' } else { 'SE BORRO' })"
[void][Lab]::BorrarSinSeguir($enlace); [void][Lab]::BorrarArbol($destino)

# Los enlaces que trae Windows, solo lectura
foreach ($x in 'HKLM\SYSTEM\CurrentControlSet', "HKU\$yo\Software\Classes", 'HKLM\SOFTWARE\WOW6432Node\Classes', 'HKLM\SOFTWARE\Classes\WOW6432Node', 'HKU\S-1-5-18') {
    $l = [Lab]::LeerEnlace($x)
    Add-Dato "enlace de Windows $($x.Replace($yo, '<SID>'))" $(if ($l.Error) { "no es un enlace ($($l.Error))" } else { $uni.GetString($l.Datos).Replace($yo, '<SID>') })
}
# El enlace real Software\Classes de la cuenta de prueba: borrarlo y recrearlo
$x = "HKU\$yo\Software\Classes"; $l = [Lab]::LeerEnlace($x)
$foto = [Lab]::Foto($x, $true); $sd = [Lab]::LeerPermisos($x, $true); $padre = [Lab]::LeerPermisos("HKU\$yo\Software", $true)
$prueba = "HKU\${yo}_Classes\OptLab4"; [void][Lab]::CrearClave($prueba, $null, 0)
$e1 = [Lab]::BorrarSinSeguir($x); $e2 = [Lab]::CrearEnlace($x, $l.Datos, $false); $tipo = 'permanente'
if ($e2) { $e2 = [Lab]::CrearEnlace($x, $l.Datos, $true); $tipo = 'volatil' }
$e3 = [Lab]::PonerPermisos($x, $sd, $true)
Add-Caso 'borrar y recrear el Software\Classes real de la cuenta' 'errores 0 0 0; identica; destino intacto True; se sigue True' "errores $e1 $e2 $e3; $(Compare-Foto $foto ([Lab]::Foto($x, $true))); destino intacto $([Lab]::Existe($prueba)); se sigue $([Lab]::Existe("$x\OptLab4"))"
Add-Dato 'como se recreo Software\Classes' $tipo
[void][Lab]::BorrarArbol($prueba)
Save-Ensayo '4-enlaces' 27
