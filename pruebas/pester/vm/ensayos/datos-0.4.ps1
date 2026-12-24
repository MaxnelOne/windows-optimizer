# Mediciones de la 0.4 sobre datos de la persona (P-46, PENDIENTE-EN-VM). ESCRIBE EN WINDOWS: solo en una máquina virtual, con
# -EnLaVM, y en una sesión de escritorio (-Cuenta interactivo del laboratorio): el portapapeles y el Explorador lo necesitan.
# Aplica y revierte con el motor, como el programa. Pide un reinicio (sale con 3010) para volver a encender Carpetas de trabajo.
#   correr.ps1 -Script pruebas\pester\vm\ensayos\datos-0.4.ps1 -Incluir 'src\powershell,catalogo' -Cuenta interactivo -Reinicios 1
#     -Argumentos '-EnLaVM -Paquete C:\OptLab\entrada\repo\src\powershell -Catalogo C:\OptLab\entrada\repo\catalogo -Salida C:\OptLab\salida\datos.json'
param([Parameter(Mandatory)][string]$Paquete, [Parameter(Mandatory)][string]$Catalogo, [Parameter(Mandatory)][string]$Salida, [switch]$EnLaVM)
$ErrorActionPreference = 'Stop'
$cs = Get-CimInstance Win32_ComputerSystem
if (-not $EnLaVM -or "$($cs.Manufacturer) $($cs.Model)" -notmatch 'Virtual|VMware|QEMU|VirtualBox|Xen') { [Console]::Error.WriteLine("Solo en una máquina virtual, con -EnLaVM. Esta es: $($cs.Manufacturer) $($cs.Model)"); exit 2 }
$Salida = [IO.Path]::GetFullPath($Salida); $dir = [IO.Path]::GetDirectoryName($Salida); [void][IO.Directory]::CreateDirectory($dir)
$fase1 = Join-Path $dir 'datos-fase1.json'; $registro = Join-Path $dir 'registro.txt'
function Write-Avance([string]$Texto) { [IO.File]::AppendAllText($registro, "$Texto`n"); $Texto }
Import-Module "$Paquete\OptimizerRebuild.psm1" -DisableNameChecking
$cat = Open-Catalogo $Catalogo; $sid = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
$cv = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
if ($env:OPTLAB_FASE -eq '2') { $r = [ordered]@{}; $f = Get-Content $fase1 -Raw -Encoding UTF8 | ConvertFrom-Json; foreach ($p in $f.PSObject.Properties) { $r[$p.Name] = $p.Value } }
else { $r = [ordered]@{ equipo = "$($cv.EditionID) $($cv.CurrentBuild).$($cv.UBR)"; cuenta = $sid; sesion = [Environment]::UserInteractive } }
function Save-Resultado { [IO.File]::WriteAllText($Salida, (ConvertTo-Json -InputObject $r -Depth 6)) }
function Invoke-Medida([string]$Nombre, [scriptblock]$Hacer) {
    Write-Avance "== $Nombre"; $w = [Diagnostics.Stopwatch]::StartNew()
    try { $r[$Nombre] = & $Hacer } catch { $r[$Nombre] = "FALLA: $($_.Exception.Message) | $($_.ScriptStackTrace)" }
    Write-Avance "   $([int]$w.Elapsed.TotalSeconds) s"; Write-Avance (ConvertTo-Json -InputObject $r[$Nombre] -Depth 5); Save-Resultado
}
# Con el motor, como el programa: el id del respaldo y cómo quedó cada entrada
function Invoke-Motor([string[]]$Ids) {
    $s = New-Sistema $cat $sid; $x = Invoke-Aplicar $s (Open-Sesion $s) @($Ids | ForEach-Object { $cat.PorId[$_] })
    @{ respaldo = $x.respaldo.Doc.id; entradas = @($x.respaldo.Doc.entradas | ForEach-Object { "$($_.id_atomo) $($_.resultado) $($_.estrategia) $($_.error.codigo)".Trim() }) }
}
function Undo-Motor([string]$Id) {
    $s = New-Sistema $cat $sid; $x = Invoke-Revertir $s (Open-Sesion $s) @(@{ id = $Id })
    @($x.intentos | ForEach-Object { "$($_.entrada.id_atomo) $($_.intento.resultado) $($_.intento.error.codigo)".Trim() })
}
function Restart-Explorador { Get-Process explorer -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep 3; if (-not (Get-Process explorer -ErrorAction SilentlyContinue)) { Start-Process explorer.exe }; Start-Sleep 8 }

if ($env:OPTLAB_FASE -ne '2') {
    [IO.File]::WriteAllText($registro, '')
    # Portapapeles: el historial con tres textos, la directiva puesta y sacada. Lo fijado no se puede fijar por programa: se mira
    # si la carpeta de lo fijado sigue igual
    Invoke-Medida 'portapapeles' {
        Add-Type -AssemblyName System.Runtime.WindowsRuntime
        $aTarea = @([WindowsRuntimeSystemExtensions].GetMethods() | Where-Object { $_.Name -ceq 'AsTask' -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -ceq 'IAsyncOperation`1' })[0]
        $null = [Windows.ApplicationModel.DataTransfer.Clipboard, Windows.ApplicationModel.DataTransfer, ContentType = WindowsRuntime]
        $tipo = [Windows.ApplicationModel.DataTransfer.ClipboardHistoryItemsResult, Windows.ApplicationModel.DataTransfer, ContentType = WindowsRuntime]
        $historial = { $t = $aTarea.MakeGenericMethod($tipo).Invoke($null, @([Windows.ApplicationModel.DataTransfer.Clipboard]::GetHistoryItemsAsync())); [void]$t.Wait(30000); "$($t.Result.Status) $(@($t.Result.Items).Count)" }
        $fijado = { $p = "$env:LOCALAPPDATA\Microsoft\Windows\Clipboard"; if (Test-Path $p) { "$(@(Get-ChildItem $p -Recurse -File).Count) archivos" } else { 'no existe' } }
        Set-ItemProperty 'HKCU:\Software\Microsoft\Clipboard' -Name EnableClipboardHistory -Value 1 -Type DWord
        Add-Type -AssemblyName System.Windows.Forms
        foreach ($n in 1..3) { [Windows.Forms.Clipboard]::SetText("prueba-optimizer-$n"); Start-Sleep 2 }
        $o = [ordered]@{ habilitado_antes = [Windows.ApplicationModel.DataTransfer.Clipboard]::IsHistoryEnabled(); historial_antes = & $historial; carpeta_antes = & $fijado }
        $m = Invoke-Motor 'reg-475f1874f8e875e4'; $o.aplicar = $m.entradas; Start-Sleep 5
        $o.habilitado_con_directiva = [Windows.ApplicationModel.DataTransfer.Clipboard]::IsHistoryEnabled(); $o.historial_con_directiva = & $historial; $o.carpeta_con_directiva = & $fijado
        $o.revertir = Undo-Motor $m.respaldo; Start-Sleep 5
        $o.habilitado_al_revertir = [Windows.ApplicationModel.DataTransfer.Clipboard]::IsHistoryEnabled(); $o.historial_al_revertir = & $historial; $o.carpeta_al_revertir = & $fijado
        $o.fijado = 'no se puede fijar por programa: solo se mira la carpeta Clipboard'
        $o
    }
    # Recientes: tres archivos en la lista de recientes; Start_TrackDocs = 0 con el Explorador reiniciado; y al revertir
    Invoke-Medida 'recientes' {
        Add-Type -Namespace Lab -Name Shell -MemberDefinition '[DllImport("shell32.dll", CharSet = CharSet.Unicode)] public static extern void SHAddToRecentDocs(uint f, string p);'
        $d = "$env:USERPROFILE\Documents\prueba-recientes"; [void][IO.Directory]::CreateDirectory($d)
        foreach ($n in 1..3) { $f = "$d\reciente-$n.txt"; [IO.File]::WriteAllText($f, "$n"); [Lab.Shell]::SHAddToRecentDocs(3, $f) }; Start-Sleep 3
        $cuenta = { $p = "$env:APPDATA\Microsoft\Windows\Recent"; "$(@(Get-ChildItem $p -Filter 'reciente-*.lnk' -ErrorAction SilentlyContinue).Count) de prueba, $(@(Get-ChildItem $p -Filter *.lnk -ErrorAction SilentlyContinue).Count) en total" }
        $o = [ordered]@{ antes = & $cuenta }
        $m = Invoke-Motor 'reg-c11ff9275fe8da69'; $o.aplicar = $m.entradas; Restart-Explorador; $o.aplicado = & $cuenta
        [Lab.Shell]::SHAddToRecentDocs(3, "$d\reciente-1.txt"); Start-Sleep 2; $o.agrega_aplicado = & $cuenta
        $o.revertir = Undo-Motor $m.respaldo; Restart-Explorador; $o.al_revertir = & $cuenta
        $o
    }
    # Búsquedas del Explorador: tres en WordWheelQuery; la directiva con el Explorador reiniciado; y al revertir
    Invoke-Medida 'busquedas' {
        $k = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\WordWheelQuery'; [void](New-Item $k -Force)
        $lista = New-Object byte[] 16; foreach ($i in 0..2) { [BitConverter]::GetBytes([uint32]$i).CopyTo($lista, $i * 4) }; [BitConverter]::GetBytes([uint32]::MaxValue).CopyTo($lista, 12)
        foreach ($i in 0..2) { Set-ItemProperty $k -Name "$i" -Value ([Text.Encoding]::Unicode.GetBytes("busqueda-$i`0")) -Type Binary }
        Set-ItemProperty $k -Name MRUListEx -Value $lista -Type Binary
        $cuenta = { $p = Get-ItemProperty $k -ErrorAction SilentlyContinue; if (-not $p) { return 'no está la clave' }; "$(@($p.PSObject.Properties | Where-Object { $_.Name -match '^\d+$' }).Count) búsquedas" }
        $o = [ordered]@{ antes = & $cuenta }
        $m = Invoke-Motor 'reg-cc6a2e746b49a3e4'; $o.aplicar = $m.entradas; Restart-Explorador; $o.aplicado = & $cuenta
        $o.revertir = Undo-Motor $m.respaldo; Restart-Explorador; $o.al_revertir = & $cuenta
        $o
    }
    # Una app quitada de la cuenta y para las cuentas nuevas en el mismo plan: qué dice la confirmación y qué pasa al revertir
    Invoke-Medida 'cuenta_e_imagen' {
        $e = New-Object OptimizerRebuild.EquipoWindows; $n = 'Microsoft.BingNews'
        $antes = $e.App($n, $sid); if (-not $antes.Instalado -and $antes.Aprovisionado) { [void]$e.RegistrarApp($n, $sid); $e.Olvidar(); $antes = $e.App($n, $sid) }
        $o = [ordered]@{ antes = "instalada=$($antes.Instalado) aprovisionada=$($antes.Aprovisionado)" }
        # La confirmación como la ve la persona, sin confirmar
        $s = New-Sistema $cat $sid; $cuadros = New-Object Collections.ArrayList
        $p = @{ EsConsola = { $true }; Pausa = {}; Vaciar = {}; HayTecla = { $false }; Abrir = {}; Cerrar = {}; Escribir = {}; Tamano = { @{ Ancho = 110; Alto = 300 } }
            Dibujar = { param($l) [void]$cuadros.Add(@($l | ForEach-Object { ([string]$_.t).TrimEnd() })) }.GetNewClosure(); LeerTecla = { @{ nombre = 'Esc'; letra = '' } }; Cancelo = { $false } }
        $app = New-App $cat $s (Open-Sesion $s) $p
        $ids = @($cat.Caracteristicas | Where-Object { $_.atomos -ccontains 'apx-b3ba00f9595ae829' -or $_.atomos -ccontains 'apx-1101c01e46e0aae3' } | ForEach-Object { $_.id })
        $o.opciones = $ids; $app.Eleccion = $ids; Show-Plan $app; $o.confirmacion = @($cuadros[0] | Where-Object { $_ })
        $plan = Get-PlanDe $app $ids; $o.orden = @($plan.orden)
        $m = Invoke-Motor @($plan.orden); $o.aplicar = $m.entradas; $e.Olvidar(); $x = $e.App($n, $sid); $o.aplicada = "instalada=$($x.Instalado) aprovisionada=$($x.Aprovisionado)"
        $o.revertir = Undo-Motor $m.respaldo; $e.Olvidar(); $x = $e.App($n, $sid); $o.al_revertir = "instalada=$($x.Instalado) aprovisionada=$($x.Aprovisionado)"
        $o
    }
    # Carpetas de trabajo: sin servidor no hay asociación real. Se dejan marcas donde guarda su configuración y se mira si siguen
    # después de apagarla, reiniciar y encenderla
    Invoke-Medida 'carpetas_de_trabajo' {
        $k = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\WorkFolders'; [void](New-Item $k -Force); Set-ItemProperty $k -Name PruebaOptimizer -Value 'asociacion' -Type String
        $d = "$env:LOCALAPPDATA\Microsoft\Windows\WorkFolders"; [void][IO.Directory]::CreateDirectory($d); [IO.File]::WriteAllText("$d\prueba-optimizer.txt", 'asociacion')
        $o = [ordered]@{ estado_antes = [string](Get-WindowsOptionalFeature -Online -FeatureName WorkFolders-Client).State }
        $m = Invoke-Motor 'opt-a25d37e57a11eaa7'; $o.aplicar = $m.entradas; $o.respaldo = $m.respaldo
        $o.marcas_apagada = "registro=$([bool](Get-ItemProperty $k -Name PruebaOptimizer -ErrorAction SilentlyContinue)) archivo=$(Test-Path "$d\prueba-optimizer.txt")"
        $o.revertir_sin_reiniciar = Undo-Motor $m.respaldo
        $o
    }
    Save-Resultado; [IO.File]::WriteAllText($fase1, (ConvertTo-Json -InputObject $r -Depth 6)); Write-Avance 'reinicio'; exit 3010
}
# Después del reinicio: Carpetas de trabajo se vuelve a encender y se miran las marcas
Invoke-Medida 'carpetas_de_trabajo_tras_reiniciar' {
    $k = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\WorkFolders'; $d = "$env:LOCALAPPDATA\Microsoft\Windows\WorkFolders"
    $o = [ordered]@{ marcas_tras_reiniciar = "registro=$([bool](Get-ItemProperty $k -Name PruebaOptimizer -ErrorAction SilentlyContinue)) archivo=$(Test-Path "$d\prueba-optimizer.txt")" }
    $o.revertir = Undo-Motor $r.carpetas_de_trabajo.respaldo
    $o.estado = [string](Get-WindowsOptionalFeature -Online -FeatureName WorkFolders-Client).State
    $o.marcas_encendida = "registro=$([bool](Get-ItemProperty $k -Name PruebaOptimizer -ErrorAction SilentlyContinue)) archivo=$(Test-Path "$d\prueba-optimizer.txt")"
    $o
}
Write-Avance 'fin'; exit 0
