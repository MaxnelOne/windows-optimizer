# Tabla de decision del control: con todas las senales bien deja pasar; con una sola mal, falta o rara, no.
# Solo calcula, no lee ni escribe el sistema: corre igual en la PC y en la VM. Devuelve { casos, bien }.
. "$PSScriptRoot\..\vm\senales.ps1"
function Get-Buenas {
    @{ tipo_contenedor = 4; fabricante = 'Microsoft Corporation'; modelo = 'Virtual Machine'; agente = $true; perfil_sandbox = $true
        sesion_id = '11111111-2222-3333-4444-555555555555'; sesion_vigente = $true; este_equipo = 'a' * 64; pc_anfitriona = 'b' * 64 }
}
$casos = 0; $bien = 0
function Confirm-Caso([string]$nombre, $senales, [bool]$debePasar) {
    $script:casos++
    $pasa = @(Get-MotivosRechazo $senales).Count -eq 0
    if ($pasa -eq $debePasar) { $script:bien++ } else { Write-Host "MAL: $nombre" }
}
Confirm-Caso 'todas bien' (Get-Buenas) $true
Confirm-Caso 'sin senales' $null $false
Confirm-Caso 'tabla vacia' @{} $false
foreach ($n in @((Get-Buenas).Keys | Sort-Object)) {
    foreach ($malo in 'SIN', $null, '', 'true', 1, 'x') {
        $s = Get-Buenas
        if ($malo -eq 'SIN' -and $malo -is [string]) { $s.Remove($n) } else { $s[$n] = $malo }
        Confirm-Caso "$n = '$malo'" $s $false
    }
}
$s = Get-Buenas; $s.pc_anfitriona = $s.este_equipo; Confirm-Caso 'es la PC anfitriona' $s $false
$s = Get-Buenas; $s.sesion_vigente = $false; Confirm-Caso 'sesion vencida' $s $false
$s = Get-Buenas; $s.tipo_contenedor = 2; Confirm-Caso 'otro tipo de contenedor' $s $false
$s = Get-Buenas; $s.tipo_contenedor = '4'; Confirm-Caso 'tipo de contenedor como texto' $s $false
$s = Get-Buenas; $s.modelo = 'VMware Virtual Platform'; Confirm-Caso 'otra maquina virtual' $s $false
# La VM de Hyper-V: sus propias senales en lugar de las de Sandbox
function Get-BuenasHyperV {
    @{ fabricante = 'Microsoft Corporation'; modelo = 'Virtual Machine'; marca_hyperv = 'abcdef66-7777-8888-9999-0000000000ff'; vm_hyperv = 'OptLab-W11'
        sesion_id = '11111111-2222-3333-4444-555555555555'; sesion_vigente = $true; este_equipo = 'a' * 64; pc_anfitriona = 'b' * 64 }
}
Confirm-Caso 'Hyper-V: todas bien' (Get-BuenasHyperV) $true
foreach ($n in @((Get-BuenasHyperV).Keys | Sort-Object)) {
    foreach ($malo in 'SIN', $null, '', 'true', 1, 'x') {
        $s = Get-BuenasHyperV
        if ($malo -eq 'SIN' -and $malo -is [string]) { $s.Remove($n) } else { $s[$n] = $malo }
        Confirm-Caso "Hyper-V: $n = '$malo'" $s $false
    }
}
$s = Get-BuenasHyperV; $s.vm_hyperv = 'OtraVM'; Confirm-Caso 'Hyper-V: VM de otro' $s $false
$s = Get-BuenasHyperV; $s.marca_hyperv = $s.marca_hyperv.ToUpperInvariant(); Confirm-Caso 'Hyper-V: marca en mayusculas' $s $false
$s = Get-BuenasHyperV; $s.pc_anfitriona = $s.este_equipo; Confirm-Caso 'Hyper-V: es la PC anfitriona' $s $false
$s = Get-BuenasHyperV; $s.modelo = 'VMware Virtual Platform'; Confirm-Caso 'Hyper-V: otra maquina virtual' $s $false
[pscustomobject]@{ casos = $casos; bien = $bien }
