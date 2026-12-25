# Aplica y repone los atomos de atomos.json (copia de los campos del catalogo de main 0722b54) para las mediciones.
# No es el motor: hace lo minimo para poner el valor del atomo y volver al estado previo. Solo ASCII.
$ErrorActionPreference = 'Stop'
$script:atomos = @{}
foreach ($a in (Get-Content "$PSScriptRoot\atomos.json" -Raw -Encoding UTF8 | ConvertFrom-Json).atomos) { $script:atomos[$a.id] = $a }

function Get-RutaRegistro($o) {
    $raiz = switch ($o.colmena) { 'HKLM' { 'HKLM:\' } 'HKCU' { 'HKCU:\' } default { throw "colmena $($o.colmena)" } }
    $raiz + $o.ruta
}

# Devuelve el estado previo, para pasarlo a Undo-Atomo.
function Set-Atomo([string]$Id) {
    $a = $script:atomos[$Id]; if (-not $a) { throw "atomo desconocido: $Id" }
    $o = $a.objetivo
    switch ($a.tipo) {
        'registro' {
            $ruta = Get-RutaRegistro $o
            $previo = [ordered]@{ id = $Id; existia_clave = (Test-Path $ruta); existia = $false; valor = $null; tipo = $null }
            if ($previo.existia_clave) {
                $k = Get-Item $ruta
                if ($k.GetValueNames() -contains $o.nombre) { $previo.existia = $true; $previo.valor = $k.GetValue($o.nombre, $null, 'DoNotExpandEnvironmentNames'); $previo.tipo = "$($k.GetValueKind($o.nombre))" }
            } else { New-Item $ruta -Force | Out-Null }
            $tipo = switch ($a.tipo_dato) { 'REG_DWORD' { 'DWord' } 'REG_SZ' { 'String' } default { throw "tipo_dato $($a.tipo_dato)" } }
            New-ItemProperty $ruta -Name $o.nombre -Value $a.valor -PropertyType $tipo -Force | Out-Null
            return $previo
        }
        'servicio' {
            $ruta = "HKLM:\SYSTEM\CurrentControlSet\Services\$($o.nombre)"
            $previo = [ordered]@{ id = $Id; start = (Get-ItemProperty $ruta).Start }
            if ($a.valor -ne 'deshabilitado') { throw "valor de servicio $($a.valor)" }
            Set-ItemProperty $ruta -Name Start -Value 4 -Type DWord
            return $previo
        }
        'tarea_programada' {
            $t = Get-ScheduledTask -TaskPath $o.carpeta -TaskName $o.nombre
            $previo = [ordered]@{ id = $Id; habilitada = ("$($t.State)" -ne 'Disabled') }
            Disable-ScheduledTask -TaskPath $o.carpeta -TaskName $o.nombre | Out-Null
            return $previo
        }
        default { throw "tipo no soportado en la medicion: $($a.tipo)" }
    }
}

function Undo-Atomo($Previo) {
    $a = $script:atomos[$Previo.id]; $o = $a.objetivo
    switch ($a.tipo) {
        'registro' {
            $ruta = Get-RutaRegistro $o
            if ($Previo.existia) { New-ItemProperty $ruta -Name $o.nombre -Value $Previo.valor -PropertyType $Previo.tipo -Force | Out-Null }
            elseif (Test-Path $ruta) {
                Remove-ItemProperty $ruta -Name $o.nombre -ErrorAction SilentlyContinue
                if (-not $Previo.existia_clave -and @((Get-Item $ruta).GetValueNames()).Count -eq 0 -and @(Get-ChildItem $ruta).Count -eq 0) { Remove-Item $ruta }
            }
        }
        'servicio' { Set-ItemProperty "HKLM:\SYSTEM\CurrentControlSet\Services\$($o.nombre)" -Name Start -Value $Previo.start -Type DWord }
        'tarea_programada' { if ($Previo.habilitada) { Enable-ScheduledTask -TaskPath $o.carpeta -TaskName $o.nombre | Out-Null } }
    }
}

Export-ModuleMember -Function Set-Atomo, Undo-Atomo
