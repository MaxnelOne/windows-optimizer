# Medicion: con Windows Update apagado y Defender apuntado a MMPC (atomos de main 0722b54), Defender baja
# definiciones por su cuenta, sin que nadie se lo pida? Nunca se llama Update-MpSignature ni MpCmdRun.
# Correr con: -Cuenta sistema -ConRed -Reinicios 1 -TiempoLimite <mas que el plazo>. Solo ASCII.
# Fase 1: estado inicial, aplica los atomos y pide reinicio (3010): los atomos piden reiniciar.
# Fase 2: define el plazo con lo que configura Windows (Get-MpPreference) y cada -Cada minutos mira la version de
# las definiciones, los eventos de Defender y si hay salida a internet. Termina cuando cambian o vence el plazo.
param([int]$Cada = 5, [int]$TopeHoras = 26)
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\..\..\vm\control.psm1" -Force
Assert-Laboratorio
Import-Module "$PSScriptRoot\atomos.psm1" -Force
$local = 'C:\OptLab\local'
$fase = [int]$env:OPTLAB_FASE
$atomos = 'reg-288f6da39217a633', 'reg-37280bc4fa321d1c', 'reg-ad3fe829067cef95', 'reg-45f3c221e24a8406', 'reg-a2a20d192f6f5b20',
    'reg-496221d4e6ef1576', 'reg-37d4c26805a836f4', 'reg-21ef687c5e221547', 'svc-38490bbbc4784a49', 'svc-0d67156b11b92f72',
    'tsk-7642c60c4947bf0c', 'reg-514fadd0fa12d380'
$canal = 'Microsoft-Windows-Windows Defender/Operational'

function Get-Firmas {
    $m = Get-MpComputerStatus
    [ordered]@{ version = "$($m.AntivirusSignatureVersion)"; actualizadas = $m.AntivirusSignatureLastUpdated.ToString('s'); edad_dias = $m.AntivirusSignatureAge
        motor = "$($m.AMEngineVersion)"; plataforma = "$($m.AMProductVersion)"; nis = "$($m.NISSignatureVersion)"; vencidas = $m.DefenderSignaturesOutOfDate }
}
function Get-Preferencias {
    $p = Get-MpPreference
    [ordered]@{ SignatureUpdateInterval = $p.SignatureUpdateInterval; SignatureScheduleDay = "$($p.SignatureScheduleDay)"; SignatureScheduleTime = "$($p.SignatureScheduleTime)"
        SignatureUpdateCatchupInterval = $p.SignatureUpdateCatchupInterval; SignatureFallbackOrder = $p.SignatureFallbackOrder; SignatureFirstAuGracePeriod = $p.SignatureFirstAuGracePeriod
        SignatureAuGracePeriod = $p.SignatureAuGracePeriod; SignatureDisableUpdateOnStartupWithoutEngine = $p.SignatureDisableUpdateOnStartupWithoutEngine
        ScanScheduleDay = "$($p.ScanScheduleDay)"; ScanScheduleQuickScanTime = "$($p.ScanScheduleQuickScanTime)"; DisableScheduledScanning = $p.DisableScheduledScanning }
}
function Test-Salida {
    try { $c = New-Object Net.Sockets.TcpClient; $ok = $c.ConnectAsync('definitionupdates.microsoft.com', 443).Wait(10000) -and $c.Connected; $c.Close(); $ok } catch { $false }
}
function Get-Eventos([datetime]$Desde) {
    @(Get-WinEvent -FilterHashtable @{ LogName = $canal; StartTime = $Desde } -ErrorAction SilentlyContinue |
        Where-Object { $_.Id -ge 2000 -and $_.Id -le 2099 } | Sort-Object TimeCreated |
        ForEach-Object { [ordered]@{ hora = $_.TimeCreated.ToString('s'); id = $_.Id; texto = (($_.Message -replace '\s+', ' ').Trim() | ForEach-Object { if ($_.Length -gt 700) { $_.Substring(0, 700) } else { $_ } }) } })
}
function Save-Resultado($r) { [IO.File]::WriteAllText("$env:OPTLAB_SALIDA\defender.json", ($r | ConvertTo-Json -Depth 6)) }

if ($fase -le 1) {
    $r = [ordered]@{ formato = 'optlab-medicion-defender 1'; catalogo = 'main 0722b54'; atomos = $atomos }
    $r.inicio = (Get-Date).ToString('s')
    $r.arranque_fase1 = (Get-CimInstance Win32_OperatingSystem).LastBootUpTime.ToString('s')
    $r.firmas_inicio = Get-Firmas
    $r.preferencias_antes = Get-Preferencias
    $r.salida_internet_fase1 = Test-Salida
    $r.eventos_fase1 = Get-Eventos (Get-Date).AddHours(-1)
    $previo = foreach ($id in $atomos) { Set-Atomo $id }
    [IO.File]::WriteAllText("$local\defender-previo.json", (@($previo) | ConvertTo-Json -Depth 4))
    [IO.File]::WriteAllText("$local\defender-r.json", ($r | ConvertTo-Json -Depth 6))
    Save-Resultado $r
    'atomos aplicados; reinicio'
    exit 3010
}

$r = Get-Content "$local\defender-r.json" -Raw | ConvertFrom-Json
$r | Add-Member arranque_fase2 (Get-CimInstance Win32_OperatingSystem).LastBootUpTime.ToString('s')
$arranque = (Get-CimInstance Win32_OperatingSystem).LastBootUpTime
$pref = Get-Preferencias
$r | Add-Member preferencias_despues $pref
$r | Add-Member politica_signature_updates ((Get-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender\Signature Updates' -ErrorAction SilentlyContinue | Select-Object FallbackOrder, UpdateOnStartUp | Out-String).Trim())

# Plazo por lo que configura Windows: si hay intervalo (1..24 h), dos intervalos; si no (0), el de puesta al dia
# (SignatureUpdateCatchupInterval, en dias) mas una hora: las firmas del punto limpio ya tienen mas de un dia.
$int = [int]$pref.SignatureUpdateInterval
if ($int -ge 1 -and $int -le 24) { $plazoMin = 2 * $int * 60; $regla = "2 x SignatureUpdateInterval ($int h)" }
else { $d = [int]$pref.SignatureUpdateCatchupInterval; if ($d -lt 1) { $d = 1 }; $plazoMin = $d * 24 * 60 + 60; $regla = "SignatureUpdateInterval=${int}: SignatureUpdateCatchupInterval ($d d) + 1 h" }
if ($plazoMin -gt $TopeHoras * 60) { $plazoMin = $TopeHoras * 60; $regla += " (tope $TopeHoras h)" }
$r | Add-Member plazo_minutos $plazoMin; $r | Add-Member plazo_regla $regla
$r | Add-Member contado_desde $arranque.ToString('s')

$inicial = "$($r.firmas_inicio.version)"
$rondas = New-Object System.Collections.ArrayList
$r | Add-Member rondas $rondas
$cambio = $null
while ($true) {
    $min = [int]((Get-Date) - $arranque).TotalMinutes
    $f = Get-Firmas
    $ev = Get-Eventos $arranque
    [void]$rondas.Add([ordered]@{ minuto = $min; firmas = $f.version; actualizadas = $f.actualizadas; salida = (Test-Salida); eventos = $ev.Count })
    if ($f.version -ne $inicial -and -not $cambio) { $cambio = [ordered]@{ minuto = $min; firmas = $f } }
    $r.PSObject.Properties.Remove('eventos_fase2'); $r | Add-Member eventos_fase2 $ev
    Save-Resultado $r
    if ($cambio -or $min -ge $plazoMin) { break }
    Start-Sleep ($Cada * 60)
}
$r | Add-Member bajo_solo ([bool]$cambio)
$r | Add-Member cambio $cambio
$r | Add-Member firmas_fin (Get-Firmas)
$r | Add-Member fin (Get-Date).ToString('s')
$r | Add-Member servicios ((@('wuauserv', 'UsoSvc', 'WaaSMedicSvc', 'WinDefend') | ForEach-Object { $s = Get-CimInstance Win32_Service -Filter "Name='$_'"; "$_ $($s.State) $($s.StartMode)" }) -join '; ')
Save-Resultado $r
"bajo_solo=$([bool]$cambio) plazo=$plazoMin min ($regla) firmas $inicial -> $($r.firmas_fin.version)"
exit 0
