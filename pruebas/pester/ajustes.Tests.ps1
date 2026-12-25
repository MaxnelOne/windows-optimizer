# SPDX-License-Identifier: GPL-3.0-or-later
# Ajustes (ADR 0024): la clase del catálogo y el estado con lo que tiene la sesión. La regla del estado la fijan los vectores
# de ajuste.json; acá, lo que los vectores no ven. Pester 3.4 ("Should Be", sin guion).
. ([IO.Path]::Combine($PSScriptRoot, 'comun.ps1'))

# Una copia del catálogo con un archivo de ajustes: la primera opción de un átomo de registro que pone un valor, más un valor
# nuevo que lo quita (como viene Windows)
function New-CatalogoConAjustes([string]$Carpeta, [switch]$HuellaMal) {
    $origen = [IO.Path]::Combine($PSScriptRoot, '..', '..', 'catalogo')
    & "$env:SystemRoot\System32\robocopy.exe" $origen $Carpeta /E /NFL /NDL /NJH /NJS /NP | Out-Null
    $cat = Open-Catalogo $Carpeta
    # Una opción que no tenga ya su ajuste en el catálogo (desde la 0.5 casi todas lo tienen)
    $c = @($cat.Caracteristicas | Where-Object { -not $cat.Ajustes.ContainsKey($_.id) -and $_.atomos.Count -eq 1 -and $cat.PorId[$_.atomos[0]].tipo -ceq 'registro' -and $cat.PorId[$_.atomos[0]].accion -ceq 'establecer_valor' })[0]
    $a = $cat.PorId[$c.atomos[0]]; $b = [OptimizerRebuild.Json]::Copiar($a)
    $b.id = 'reg-' + [OptimizerRebuild.Texto]::Sha256($Estricto.GetBytes("prueba $($a.id)")).Substring(0, 16); $b.accion = 'eliminar_valor'
    [void]$b.Remove('valor'); [void]$b.Remove('tipo_dato')
    $doc = @{ formato = 'ajustes'; version_esquema = $cat.Manifiesto.version_esquema; atomos = @($b)
        ajustes = @(@{ caracteristica = $c.id; valores = @(@{ id = 'puesto'; atomos = @($a.id) }, @{ id = 'como-viene-windows'; atomos = @($b.id); como_viene_windows = $true }) }) }
    $bytes = $Estricto.GetBytes([OptimizerRebuild.Json]::Archivo($doc)); [void][IO.Directory]::CreateDirectory("$Carpeta\ajustes"); [IO.File]::WriteAllBytes("$Carpeta\ajustes\prueba.json", $bytes)
    $huella = [OptimizerRebuild.Texto]::Sha256($bytes); if ($HuellaMal) { $huella = '0' * 64 }
    $m = $cat.Manifiesto; $m.archivos = @(@{ clase = 'ajustes'; ruta = 'ajustes/prueba.json'; sha256 = $huella }) + @($m.archivos)
    [IO.File]::WriteAllBytes("$Carpeta\manifiesto.json", $Estricto.GetBytes([OptimizerRebuild.Json]::Archivo($m)))
    @{ caracteristica = $c.id; puesto = $a.id; quitado = $b.id }
}

Describe 'La clase ajustes del catálogo' {
    It 'sus átomos van con los demás, sin estar en ninguna característica, y el ajuste queda por su opción' {
        $d = Join-Path $env:TEMP "ajustes-$PID"; if (Test-Path $d) { Remove-Item $d -Recurse -Force }
        try {
            $x = New-CatalogoConAjustes $d; $cat = Open-Catalogo $d
            "$($null -ne $cat.PorId[$x.quitado]) $(@($cat.Atomos | Where-Object { $_.id -ceq $x.quitado }).Count)" | Should BeExactly 'True 1'
            @($cat.Caracteristicas | Where-Object { $_.atomos -ccontains $x.quitado }).Count | Should Be 0
            # Después de los de los lotes, aunque el manifiesto liste los ajustes antes
            $aj = @{}; foreach ($f in $cat.Manifiesto.archivos) { if ($f.clase -ceq 'ajustes') { foreach ($y in ([OptimizerRebuild.Json]::Leer([IO.File]::ReadAllText("$d\$($f.ruta)"))).atomos) { $aj[$y.id] = 1 } } }
            $primera = [array]::IndexOf(@($cat.Manifiesto.archivos | ForEach-Object { $_.clase }), 'ajustes'); $primera -lt [array]::IndexOf(@($cat.Manifiesto.archivos | ForEach-Object { $_.clase }), 'lote') | Should Be $true
            $marcas = -join @($cat.Atomos | ForEach-Object { if ($aj.ContainsKey($_.id)) { 'a' } else { 'l' } }); $marcas -cmatch '^l+a+$' | Should Be $true
            @($cat.Ajustes[$x.caracteristica].valores | ForEach-Object { $_.id }) -join ',' | Should BeExactly 'puesto,como-viene-windows'
        }
        finally { Remove-Item $d -Recurse -Force -ErrorAction SilentlyContinue }
    }
    It 'un archivo de ajustes que no coincide con su huella hace que el catálogo no se use' {
        $d = Join-Path $env:TEMP "ajustes-mal-$PID"; if (Test-Path $d) { Remove-Item $d -Recurse -Force }
        try { [void](New-CatalogoConAjustes $d -HuellaMal); $null -eq (Open-Catalogo $d) | Should Be $true }
        finally { Remove-Item $d -Recurse -Force -ErrorAction SilentlyContinue }
    }
}

Describe 'El estado de un ajuste con lo que tiene la sesión' {
    $aj = @{ caracteristica = 'x'; valores = @(@{ id = 'apagada'; atomos = @('a') }, @{ id = 'como-viene'; atomos = @('b'); como_viene_windows = $true }) }
    $det = @{ a = 'no_aplicado'; b = 'no_aplicado' }
    It 'si falta el valor de todos los visibles es sin configurar; si existe con otro dato, otro valor' {
        $falta = @{ a = @{ valor_existia = $false }; b = @{ valor_existia = $false } }; $otro = @{ a = @{ valor_existia = $true; valor = 7 }; b = @{ valor_existia = $true; valor = 7 } }
        (Get-EstadoAjuste $aj $det @{ a = ''; b = '' } $falta).estado | Should BeExactly 'sin_configurar'
        (Get-EstadoAjuste $aj $det @{ a = ''; b = '' } $otro).estado | Should BeExactly 'otro_valor'
    }
    It 'sin lectura (no se pudo leer o no es de registro) no cuenta como que falta' {
        (Get-EstadoAjuste $aj $det @{ a = ''; b = '' } @{ a = @{ valor_existia = $false } }).estado | Should BeExactly 'otro_valor'
    }
    It 'un átomo con motivo no se ve: con un solo valor visible no es un ajuste' {
        (Get-EstadoAjuste $aj @{ a = 'aplicado'; b = 'no_aplicado' } @{ a = ''; b = 'EDICION' } @{}).estado | Should BeExactly 'sin_ajuste'
        $r = Get-EstadoAjuste $aj @{ a = 'aplicado'; b = 'no_aplicado' } @{ a = ''; b = '' } @{}; "$($r.estado) $($r.valor)" | Should BeExactly 'actual apagada'
    }
}
