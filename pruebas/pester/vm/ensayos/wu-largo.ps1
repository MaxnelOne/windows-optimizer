# Windows Update apagado con el motor y dejado así mucho tiempo, sin pedírselo (P-39, 0.4). ESCRIBE EN WINDOWS: solo en una
# máquina virtual, con -EnLaVM y con red. Fase 1: aplica las opciones de «Apagar las actualizaciones» (con Defender por MMPC) y
# reinicia. Fase 2: cada -Cada minutos, durante -Minutos, mira si Windows busca, si el motor sigue viendo todo aplicado, quién
# tocó los servicios y si Defender se actualiza; después revierte y reinicia. Fase 3: busca de nuevo y compara con el principio.
#   correr.ps1 -Script pruebas\pester\vm\ensayos\wu-largo.ps1 -Incluir 'src\powershell,catalogo' -ConRed -Reinicios 2 -TiempoLimite 14400
#     -Argumentos '-EnLaVM -Paquete C:\OptLab\entrada\repo\src\powershell -Catalogo C:\OptLab\entrada\repo\catalogo -Salida C:\OptLab\salida\wu.json'
param([Parameter(Mandatory)][string]$Paquete, [Parameter(Mandatory)][string]$Catalogo, [Parameter(Mandatory)][string]$Salida, [switch]$EnLaVM, [int]$Minutos = 170, [int]$Cada = 20)
$ErrorActionPreference = 'Stop'
$cs = Get-CimInstance Win32_ComputerSystem
if (-not $EnLaVM -or "$($cs.Manufacturer) $($cs.Model)" -notmatch 'Virtual|VMware|QEMU|VirtualBox|Xen') { [Console]::Error.WriteLine("Solo en una máquina virtual, con -EnLaVM. Esta es: $($cs.Manufacturer) $($cs.Model)"); exit 2 }
$Salida = [IO.Path]::GetFullPath($Salida); $dir = [IO.Path]::GetDirectoryName($Salida); [void][IO.Directory]::CreateDirectory($dir)
$estado = Join-Path $dir 'wu-estado.json'; $registro = Join-Path $dir 'registro.txt'
function Write-Avance([string]$Texto) { [IO.File]::AppendAllText($registro, "$([DateTime]::Now.ToString('HH:mm:ss')) $Texto`n"); $Texto }
Import-Module "$Paquete\OptimizerRebuild.psm1" -DisableNameChecking
$cat = Open-Catalogo $Catalogo; $sid = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
$fase = [int]$(if ($env:OPTLAB_FASE) { $env:OPTLAB_FASE } else { 1 })
if ($fase -gt 1) { $r = [ordered]@{}; $f = Get-Content $estado -Raw -Encoding UTF8 | ConvertFrom-Json; foreach ($p in $f.PSObject.Properties) { $r[$p.Name] = $p.Value } }
else { $cv = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'; $r = [ordered]@{ equipo = "$($cv.EditionID) $($cv.CurrentBuild).$($cv.UBR)"; rondas = @() } }
function Save-Estado { $j = ConvertTo-Json -InputObject $r -Depth 6; [IO.File]::WriteAllText($estado, $j); [IO.File]::WriteAllText($Salida, $j) }
$ids = @($cat.Caracteristicas | Where-Object { $_.id -like 'apagar-actualizaciones.*' } | ForEach-Object { $_.id })
function Get-Atomos { $s = New-Sistema $cat $sid; $a = New-App $cat $s (Open-Sesion $s) @{}; @{ app = $a; orden = @((Get-PlanDe $a $ids).orden) } }
# Una búsqueda de verdad, en otro proceso y con tope
function Find-Actualizaciones {
    $j = Start-Job { try { $s = (New-Object -ComObject Microsoft.Update.Session).CreateUpdateSearcher(); $s.Online = $true; $x = $s.Search('IsInstalled=0'); "busca: resultado $($x.ResultCode), $($x.Updates.Count) pendientes" } catch { $e = $_.Exception; while ($e.InnerException) { $e = $e.InnerException }; 'no busca: 0x{0:x8}' -f $e.HResult } }
    try { if (Wait-Job $j -Timeout 420) { [string](Receive-Job $j) } else { 'sin respuesta en 420 s' } } finally { Remove-Job $j -Force }
}
# Lo que lee el motor de cada objetivo, independiente de la lectura de detección: la foto para comparar al final
function Get-Foto([string[]]$Ids) { $s = New-Sistema $cat $sid; [string]::Join("`n", @(foreach ($i in $Ids) { $a = $cat.PorId[$i]; "$i $(ConvertTo-Json -InputObject (Get-Lectura $s $a (Get-ObjetivoResuelto $a $sid)).captura -Compress -Depth 6)" })) }
function Get-Inicio([string]$N) { $k = [Microsoft.Win32.Registry]::LocalMachine.OpenSubKey("SYSTEM\CurrentControlSet\Services\$N"); if (-not $k) { return "$N no existe" }; try { "$N $($k.GetValue('Start'))" } finally { $k.Dispose() } }
# Al cambiar de plataforma Defender se reinicia y por un rato su proveedor no contesta (0x80041013): se reintenta
function Get-Defender {
    for ($i = 1; $i -le 10; $i++) {
        try { $m = Get-MpComputerStatus -ErrorAction Stop; return "firmas $($m.AntivirusSignatureVersion), motor $($m.AMEngineVersion), plataforma $($m.AMProductVersion), firmas del $($m.AntivirusSignatureLastUpdated.ToString('s'))$(if ($i -gt 1) { " (contestó al intento $i)" })" }
        catch { $e = '0x{0:x8}' -f $_.Exception.HResult; Start-Sleep 30 }
    }
    "Defender no contesta en 5 minutos: $e"
}
function Get-Quien([DateTime]$Desde) { try { @(Get-WinEvent -FilterHashtable @{ LogName = 'System'; Id = 7040; StartTime = $Desde } -ErrorAction Stop | ForEach-Object { "$($_.TimeCreated.ToString('HH:mm')) $($_.Properties[0].Value): $($_.Properties[1].Value) -> $($_.Properties[2].Value) por $($_.UserId)" }) } catch { @() } }

switch ($fase) {
    1 {
        [IO.File]::WriteAllText($registro, '')
        $x = Get-Atomos; $r.orden = $x.orden; $r.busca_antes = Write-Avance (Find-Actualizaciones); $r.defender_antes = Write-Avance (Get-Defender)
        $r.inicio = Get-Foto $x.orden
        $s = New-Sistema $cat $sid; $a = Invoke-Aplicar $s (Open-Sesion $s) @($x.orden | ForEach-Object { $cat.PorId[$_] })
        $r.respaldo = $a.respaldo.Doc.id; $r.aplicar = @($a.respaldo.Doc.entradas | ForEach-Object { "$($_.id_atomo) $($_.resultado) $($_.error.codigo)".Trim() })
        $r.aplicar | ForEach-Object { Write-Avance $_ }; Save-Estado; exit 3010
    }
    2 {
        $r.arranque = (Get-CimInstance Win32_OperatingSystem).LastBootUpTime.ToString('s'); $desde = [DateTime]::Now
        $reloj = [Diagnostics.Stopwatch]::StartNew(); $vuelta = 0
        while ($true) {
            $x = Get-Atomos; $no = @($x.orden | Where-Object { $x.app.Detecciones[$_] -cne 'aplicado' } | ForEach-Object { "$_ $($x.app.Detecciones[$_])" })
            $ronda = [ordered]@{ minuto = [int]$reloj.Elapsed.TotalMinutes; busca = (Find-Actualizaciones); no_aplicados = $no; servicios = @('wuauserv', 'UsoSvc', 'WaaSMedicSvc' | ForEach-Object { Get-Inicio $_ }) -join ', ' }
            # Defender por MMPC: al principio, a la mitad y al final
            if ($vuelta -eq 0 -or $vuelta -eq [int]($Minutos / $Cada / 2) -or $reloj.Elapsed.TotalMinutes + $Cada -gt $Minutos) {
                try { Update-MpSignature -ErrorAction Stop; $ronda.defender = "actualiza: $(Get-Defender)" } catch { $ronda.defender = "$('0x{0:x8}' -f $_.Exception.HResult) $($_.Exception.Message) | $(Get-Defender)" }
            }
            $r.rondas = @($r.rondas) + @($ronda); $r.quien = Get-Quien $desde; Write-Avance (ConvertTo-Json -InputObject $ronda -Compress); Save-Estado
            $vuelta++; if ($reloj.Elapsed.TotalMinutes + $Cada -gt $Minutos) { break }; Start-Sleep ($Cada * 60)
        }
        $r.minutos_apagado = [int]$reloj.Elapsed.TotalMinutes
        $s = New-Sistema $cat $sid; $v = Invoke-Revertir $s (Open-Sesion $s) @(@{ id = $r.respaldo })
        $r.revertir = @($v.intentos | ForEach-Object { "$($_.entrada.id_atomo) $($_.intento.resultado) $($_.intento.error.codigo)".Trim() }); Save-Estado; exit 3010
    }
    default {
        $r.busca_al_revertir = Write-Avance (Find-Actualizaciones); $r.defender_al_revertir = Get-Defender
        $ahora = Get-Foto $r.orden; $r.igual_que_al_principio = ($ahora -ceq $r.inicio); if (-not $r.igual_que_al_principio) { $r.diferencia = @(Compare-Object $r.inicio.Split("`n") $ahora.Split("`n") | ForEach-Object { "$($_.SideIndicator) $($_.InputObject)" }) }
        Save-Estado; Write-Avance 'fin'; exit 0
    }
}
