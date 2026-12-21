# SPDX-License-Identifier: GPL-3.0-or-later
# Abre Optimizer-Rebuild. Guarda quién lo abrió y pide administrador.
#   -Simular             muestra lo que haría, sin pedir administrador y sin cambiar nada
#   -UsuarioDestinoSid   lo pasa este mismo lanzador a la ventana elevada
#   -BorrarAlCargar      también: la copia que corre, que se borra cuando ya está en memoria (interfaz/elevacion.ps1)
[CmdletBinding(PositionalBinding = $false)]
param([switch]$Simular, [string]$UsuarioDestinoSid, [string]$BorrarAlCargar)
# Antes que cualquier comando: solo los módulos de PowerShell, nunca los de carpetas que puede escribir el usuario
$env:PSModulePath = $PSHOME + '\Modules'
$ErrorActionPreference = 'Stop'

# Junto al programa en una versión publicada; en la raíz del repo mientras se desarrolla
$catalogo = Join-Path $PSScriptRoot 'catalogo'
if (-not (Test-Path -LiteralPath $catalogo)) { $catalogo = Join-Path (Split-Path (Split-Path $PSScriptRoot)) 'catalogo' }

# Para cuando el módulo no puede cargar: solo usa lo que anda también en modo de lenguaje restringido
function Stop-SinMotor([string]$Clave, [string]$Detalle) {
    $t = $Clave
    try {
        $x = (Get-Content -Raw -Encoding UTF8 -LiteralPath (Join-Path $catalogo 'i18n\es\ui.json') | ConvertFrom-Json).textos.$Clave
        if ($x) { $t = $x }
    }
    catch { $null = $_ }
    Write-Host ($t -replace '\{detalle\}', $Detalle.Replace('$', '$$')) -ForegroundColor Red
    [void](Read-Host)
    exit 1
}

if ("$($ExecutionContext.SessionState.LanguageMode)" -cne 'FullLanguage') { Stop-SinMotor 'ui.bloqueo.lenguaje' '' }
$datos = $null; $detalle = 'R-MAN-HASH'
try {
    Import-Module (Join-Path $PSScriptRoot 'OptimizerRebuild.psm1') -Force -DisableNameChecking
    $idioma = [Globalization.CultureInfo]::CurrentUICulture
    $datos = Open-Catalogo $catalogo @($idioma.Name, $idioma.TwoLetterISOLanguageName)
    if ($datos) { $datos.Proyectos = Open-Proyectos $catalogo }
}
catch { $detalle = [string]$_ }
if (-not $datos) { Stop-SinMotor 'ui.bloqueo.catalogo' $detalle }

# Así no queda nada aunque se cierre la ventana de golpe. Solo si es esta misma carpeta
if ($BorrarAlCargar -and $BorrarAlCargar -ceq $PSScriptRoot) { try { [IO.Directory]::Delete($PSScriptRoot, $true) } catch { $null = $_ } }

exit (Start-Optimizador $datos (New-Pantalla) (New-Arranque $PSScriptRoot $catalogo $datos.Textos) $UsuarioDestinoSid $Simular.IsPresent)
