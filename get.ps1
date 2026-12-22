# SPDX-License-Identifier: GPL-3.0-or-later
# Optimizer-Rebuild: lo baja, comprueba su huella y lo abre. https://github.com/MaxnelOne/windows-optimizer
#   irm https://raw.githubusercontent.com/MaxnelOne/windows-optimizer/master/get.ps1 | iex
#   & ([scriptblock]::Create((irm https://raw.githubusercontent.com/MaxnelOne/windows-optimizer/master/get.ps1))) -Simular
# -Simular muestra lo que haría, sin pedir administrador y sin cambiar nada. -Desde abre otro .zip en lugar del publicado
# (para pruebas): la huella que se exige es la misma.
# No cambia la política de ejecución del equipo, no instala nada y no cierra esta consola. El programa se descomprime en
# una carpeta temporal nueva y se abre como si se hubiera hecho doble clic en Optimizador.cmd: Windows pide permiso y el
# programa se copia a una carpeta que solo tocan los administradores. Después se borra lo temporal.
param([switch]$Simular, [string]$Desde)

# Todo adentro de un bloque: con "| iex" corre en la consola de la persona y no tiene que dejarle variables ni preferencias
& {
    param([bool]$Simular, [string]$Desde)
    $ErrorActionPreference = 'Stop'; $ProgressPreference = 'SilentlyContinue'
    # Lo único que cambia con cada versión publicada: su número y la huella SHA-256 de su .zip
    $version = '0.2.0'; $huella = 'FF3378C3D10BE0282AD37075637F06B048B3E685C127992099FE390B67140144'
    $nombre = "Optimizer-Rebuild-$version"
    if (-not $Desde) { $Desde = "https://github.com/MaxnelOne/windows-optimizer/releases/download/v$version/$nombre.zip" }
    function Write-Problema([string]$Texto) { Write-Host $Texto -ForegroundColor Red }
    # Si hay una sesión del programa abierta (la ventana de administrador toma este bloqueo)
    function Test-Abierto {
        $m = $null; $hay = $false
        try { $hay = [Threading.Mutex]::TryOpenExisting('Global\OptimizerRebuild-Sesion', [ref]$m) } catch [UnauthorizedAccessException] { $hay = $true }
        if ($m) { $m.Dispose() }
        $hay
    }

    $v = [Environment]::OSVersion.Version
    if ($v.Major -ne 10 -or $v.Build -lt 22000 -or -not [Environment]::Is64BitOperatingSystem) {
        Write-Problema "Optimizer-Rebuild $version es para Windows 11 de 64 bits, y este equipo tiene Windows $($v.ToString()). No se bajó nada."; return
    }
    $protocolo = [Net.ServicePointManager]::SecurityProtocol; $borrar = $true
    $carpeta = [IO.Path]::Combine([IO.Path]::GetTempPath(), 'OptimizerRebuild-' + [IO.Path]::GetRandomFileName().Replace('.', ''))
    try {
        [void][IO.Directory]::CreateDirectory($carpeta); $zip = [IO.Path]::Combine($carpeta, "$nombre.zip")
        if ($Desde -match '^https://') {
            Write-Host "Bajando Optimizer-Rebuild $version..."
            # Windows PowerShell 5.1 no siempre ofrece TLS 1.2, que es lo que pide GitHub. Vale para todo el proceso: al
            # terminar vuelve a como estaba
            if ($PSVersionTable.PSVersion.Major -lt 6) { [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12 }
            try { Invoke-WebRequest -Uri $Desde -OutFile $zip -UseBasicParsing }
            catch { Write-Problema "No se pudo bajar el programa. ¿Hay conexión a internet? Detalle: $($_.Exception.Message)"; return }
        }
        else { Copy-Item -LiteralPath $Desde -Destination $zip }
        $h = (Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash
        if ($h -cne $huella) {
            Write-Problema "El archivo bajado no es el publicado: su huella SHA-256 es $h y tendría que ser $huella. No se abrió nada."; return
        }
        Expand-Archive -LiteralPath $zip -DestinationPath $carpeta
        $cmd = [IO.Path]::Combine($carpeta, $nombre, 'Optimizador.cmd')
        if ($Simular) { & $cmd -Simular; return }
        # Si esta consola ya es de administrador, el programa corrió acá mismo y ya terminó
        $admin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
        # Así el programa no sabe quién lo abrió (ADR 0005): no se le pasa ninguna cuenta adivinada
        if ($admin) { Write-Host 'Esta consola es de administrador: las opciones de tu cuenta no se van a mostrar. Para verlas, pegá el comando en una PowerShell común.' -ForegroundColor Yellow }
        # Con el programa ya abierto, la ventana nueva copia lo temporal y recién después dice que hay otra sesión: no hay
        # bloqueo nuevo que esperar, y si se borrara ahora fallaría por la huella. Queda la carpeta temporal
        if (Test-Abierto) { $borrar = $false }
        & $cmd
        if ($LASTEXITCODE -ne 0 -or $admin -or -not $borrar) { return }
        # La ventana de administrador copia el programa y después toma este bloqueo: recién ahí se puede borrar lo
        # temporal. Si se borrara antes, la copia no coincidiría con la huella y el programa no abriría
        $hasta = [DateTime]::UtcNow.AddMinutes(5)
        while ([DateTime]::UtcNow -lt $hasta -and -not (Test-Abierto)) { Start-Sleep -Milliseconds 500 }
    }
    catch { Write-Problema "No se pudo abrir el programa: $($_.Exception.Message)" }
    finally {
        [Net.ServicePointManager]::SecurityProtocol = $protocolo
        if ($borrar -and [IO.Directory]::Exists($carpeta)) { try { [IO.Directory]::Delete($carpeta, $true) } catch { Write-Host "Quedó una carpeta temporal que se puede borrar: $carpeta" } }
    }
} $Simular.IsPresent $Desde