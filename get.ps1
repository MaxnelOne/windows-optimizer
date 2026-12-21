# SPDX-License-Identifier: GPL-3.0-or-later
# Optimizer-Rebuild 0.1.0: lo baja, comprueba su huella y lo abre. https://github.com/MaxnelOne/windows-optimizer
#   irm https://raw.githubusercontent.com/MaxnelOne/windows-optimizer/master/get.ps1 | iex
#   & ([scriptblock]::Create((irm https://raw.githubusercontent.com/MaxnelOne/windows-optimizer/master/get.ps1))) -Simular
# -Simular muestra lo que haría, sin pedir administrador y sin cambiar nada. -Desde abre otro .zip en lugar del publicado
# (para pruebas): la huella que se exige es la misma.
# No cambia la política de ejecución del equipo, no instala nada y no cierra esta consola. El programa se descomprime en
# una carpeta temporal nueva y se abre como si se hubiera hecho doble clic en Optimizador.cmd: Windows pide permiso y el
# programa se copia a una carpeta que solo tocan los administradores. Después se borra lo temporal.
param([switch]$Simular, [string]$Desde = 'https://github.com/MaxnelOne/windows-optimizer/releases/download/v0.1.0/Optimizer-Rebuild-0.1.0.zip')

# Todo adentro de un bloque: con "| iex" corre en la consola de la persona y no tiene que dejarle variables ni preferencias
& {
    param([bool]$Simular, [string]$Desde)
    $ErrorActionPreference = 'Stop'; $ProgressPreference = 'SilentlyContinue'
    $huella = '312B25052363B96C6BC51AB29C91BA783F34C203CDB7D55AE20B4F335C50CE0A'
    function Write-Problema([string]$Texto) { Write-Host $Texto -ForegroundColor Red }

    $v = [Environment]::OSVersion.Version
    if ($v.Major -ne 10 -or $v.Build -lt 22000 -or -not [Environment]::Is64BitOperatingSystem) {
        Write-Problema "Optimizer-Rebuild 0.1.0 es para Windows 11 de 64 bits, y este equipo tiene Windows $($v.ToString()). No se bajó nada."; return
    }
    $carpeta = [IO.Path]::Combine([IO.Path]::GetTempPath(), 'OptimizerRebuild-' + [IO.Path]::GetRandomFileName().Replace('.', ''))
    try {
        [void][IO.Directory]::CreateDirectory($carpeta); $zip = [IO.Path]::Combine($carpeta, 'Optimizer-Rebuild-0.1.0.zip')
        if ($Desde -match '^https://') {
            Write-Host 'Bajando Optimizer-Rebuild 0.1.0...'
            # Windows PowerShell 5.1 no siempre ofrece TLS 1.2, que es lo que pide GitHub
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
        $cmd = [IO.Path]::Combine($carpeta, 'Optimizer-Rebuild-0.1.0', 'Optimizador.cmd')
        if ($Simular) { & $cmd -Simular; return }
        # Si esta consola ya es de administrador, el programa corrió acá mismo y ya terminó
        $admin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
        # Así el programa no sabe quién lo abrió (ADR 0005): no se le pasa ninguna cuenta adivinada
        if ($admin) { Write-Host 'Esta consola es de administrador: las opciones de tu cuenta no se van a mostrar. Para verlas, pegá el comando en una PowerShell común.' -ForegroundColor Yellow }
        & $cmd
        if ($LASTEXITCODE -ne 0 -or $admin) { return }
        # La ventana de administrador copia el programa y después toma este bloqueo: recién ahí se puede borrar lo
        # temporal. Si se borrara antes, la copia no coincidiría con la huella y el programa no abriría
        $hasta = [DateTime]::UtcNow.AddMinutes(5)
        while ([DateTime]::UtcNow -lt $hasta) {
            $m = $null; $hay = $false
            try { $hay = [Threading.Mutex]::TryOpenExisting('Global\OptimizerRebuild-Sesion', [ref]$m) } catch [UnauthorizedAccessException] { $hay = $true }
            if ($m) { $m.Dispose() }
            if ($hay) { break }
            Start-Sleep -Milliseconds 500
        }
    }
    catch { Write-Problema "No se pudo abrir el programa: $($_.Exception.Message)" }
    finally { if ([IO.Directory]::Exists($carpeta)) { try { [IO.Directory]::Delete($carpeta, $true) } catch { Write-Host "Quedó una carpeta temporal que se puede borrar: $carpeta" } } }
} $Simular.IsPresent $Desde