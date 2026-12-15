# Ensayo 1: escribir y leer valores en crudo. Solo ASCII.
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\comun.psm1" -Force
Assert-Laboratorio
$v = "$env:OPTLAB_REPO\pruebas\vectores\contrato"
$utf8 = New-Object Text.UTF8Encoding($false)
$crudos = [ordered]@{}
foreach ($c in ([IO.File]::ReadAllText("$v\codificacion.json", $utf8) | ConvertFrom-Json).casos) { $crudos[$c.caso] = @([uint32]$c.crudo.tipo, $c.crudo.datos) }
Add-Dato 'casos de codificacion.json' $crudos.Count
# Casos propios que los vectores no tienen
$crudos['propio: 128 KiB binario'] = @([uint32]3, ('a5' * 128KB))
$crudos['propio: enlace fuera de lugar (tipo 6)'] = @([uint32]6, '41004200')
$crudos['propio: expand-sz sin nulo final'] = @([uint32]2, '2500')
$crudos['propio: sz de 1 byte'] = @([uint32]1, '41')

$raices = [ordered]@{ 'HKU' = "HKU\$yo\Software\OptLab"; 'HKLM' = 'HKLM\SOFTWARE\OptLab' }
$formas = [ordered]@{ 'byte[]' = -1; 'memoria seguida de 00' = 0; 'memoria seguida de ff' = 255 }
foreach ($r in $raices.Keys) {
    $k = $raices[$r]
    foreach ($f in $formas.Keys) {
        $mal = @()
        foreach ($c in $crudos.Keys) {
            $t, $hex = $crudos[$c]; $b = ConvertFrom-Hex $hex; $n = 'valor'
            [void][Lab]::BorrarArbol($k); [void][Lab]::CrearClave($k, $null, 0)
            # estado previo -> cambio -> reversion -> comparacion
            $e1 = [Lab]::EscribirValor($k, $n, $t, $b, $formas[$f])
            $previo = [Lab]::LeerValor($k, $n); $foto = [Lab]::Foto($k, $false)
            $e2 = [Lab]::EscribirValor($k, $n, 4, [byte[]](9, 9, 9, 9), 255)
            $cambiado = [Lab]::Foto($k, $false) -cne $foto
            $e3 = [Lab]::EscribirValor($k, $n, $previo.Tipo, $previo.Datos, $formas[$f])
            $ok = -not ($e1 -or $e2 -or $e3) -and $cambiado -and (Format-Valor $previo) -ceq "$t`:$hex" -and
                (Format-Valor ([Lab]::LeerNucleo($k, $n))) -ceq "$t`:$hex" -and [Lab]::Foto($k, $false) -ceq $foto
            if (-not $ok) {
                $leido = Format-Valor $previo; if ($leido.Length -gt 60) { $leido = $leido.Substring(0, 60) }
                $mal += "$c (quedo $leido; errores $e1 $e2 $e3)"
            }
        }
        # Lo que sigue a un byte[] en memoria es casualidad: ese modo se informa como medida
        if ($formas[$f] -lt 0) { Add-Medida "$r, $f`: distintos" $mal }
        else { Add-Dato "$r, $f`: distintos" $mal }
        if ($formas[$f] -eq 255) { Add-Caso "$r, $f`: $($crudos.Count) valores vuelven identicos" @() $mal }
    }
    [void][Lab]::BorrarArbol($k)
    Add-Caso "$r`: limpio al terminar" $false ([Lab]::Existe($k))
}

# Nombres especiales
$k = $raices['HKU']; [void][Lab]::CrearClave($k, $null, 0)
foreach ($n in '', 'con\barra', ([string][char]0xD800 + 'x'), ('n' * 16383)) {
    $e = [Lab]::EscribirValor($k, $n, 1, (ConvertFrom-Hex '4100'), 255)
    $q = $n; if ($n.Length -gt 100) { $q = 'de 16383 caracteres' } elseif ($n -eq '') { $q = 'vacio (predeterminado)' } elseif ($n[0] -eq [char]0xD800) { $q = 'con UTF-16 invalido' }
    Add-Caso "nombre de valor $q" '1:4100' $(if ($e) { "error al escribir $e" } else { Format-Valor ([Lab]::LeerValor($k, $n)) })
}
Add-Dato 'nombre de 16384 caracteres' "error $([Lab]::EscribirValor($k, 'n' * 16384, 1, (ConvertFrom-Hex '4100'), 255))"
[void][Lab]::BorrarArbol($k)
Save-Ensayo '1-crudo' 8
