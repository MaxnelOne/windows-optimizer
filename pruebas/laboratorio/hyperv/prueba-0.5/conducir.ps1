# Maneja por teclado una ventana del programa que ya esta abierta (la que abrio Windows al dar permiso). Lo llama paquete.ps1
# en un proceso aparte, porque para usar esa consola hay que soltar la propia. El acceso a la consola sale de
# pruebas\pester\teclado.ps1. Solo en la VM del laboratorio. Solo ASCII.
# Pasos, uno por renglon: tecla NOMBRE [VECES] | letra X | espera TEXTO | una TEXTO1|TEXTO2 (Enter si es el 1) | foto NOMBRE
param([Parameter(Mandatory)][int]$Proceso, [Parameter(Mandatory)][string]$Teclado, [Parameter(Mandatory)][string]$Carpeta, [int]$Limite = 180)
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\..\..\vm\control.psm1" -Force
Assert-Laboratorio
$utf8 = New-Object Text.UTF8Encoding $false
$vk = @{ Arriba = 0x26; Abajo = 0x28; Derecha = 0x27; Izquierda = 0x25; Inicio = 0x24; Fin = 0x23; Espacio = 0x20; Enter = 0x0D; Esc = 0x1B }
$car = @{ Espacio = ' '; Enter = "`r"; Esc = [string][char]27 }
$fin = 'ok'; $l = ''
function Read-Pantalla { try { [Teclado]::Pantalla() } catch { '' } }
function Wait-Texto([string[]]$Textos) {
    $w = [Diagnostics.Stopwatch]::StartNew()
    while ($true) {
        $t = Read-Pantalla; foreach ($x in $Textos) { if ($t.Contains($x)) { return $x } }
        if (-not (Get-Process -Id $Proceso -ErrorAction SilentlyContinue) -or $w.Elapsed.TotalSeconds -gt $Limite) { throw "no aparecio '$($Textos -join "' ni '")'. En pantalla: $t" }
        Start-Sleep -Milliseconds 100
    }
}
try {
    Add-Type -TypeDefinition ([regex]::Match([IO.File]::ReadAllText($Teclado), "(?s)@'\r?\n(.*?)\r?\n'@").Groups[1].Value)
    $w = [Diagnostics.Stopwatch]::StartNew()
    while (-not [Teclado]::Conectar($Proceso)) { if ($w.Elapsed.TotalSeconds -gt 60) { throw 'no se pudo usar su consola' }; Start-Sleep -Milliseconds 200 }
    foreach ($l in [IO.File]::ReadAllLines("$Carpeta\pasos.txt", $utf8)) {
        $que, $resto = $l.Split([char[]]' ', 2)
        switch ($que) {
            'espera' { [void](Wait-Texto @($resto)) }
            'una' { $dos = $resto.Split('|'); $cual = Wait-Texto $dos; [IO.File]::WriteAllText("$Carpeta\foto-inicio.txt", (Read-Pantalla), $utf8); if ($cual -ceq $dos[0]) { [Teclado]::Apretar(0x0D, "`r", 0); [void](Wait-Texto @($dos[1])) } }
            'foto' { Start-Sleep -Milliseconds 700; [IO.File]::WriteAllText("$Carpeta\foto-$resto.txt", (Read-Pantalla), $utf8) }
            'letra' { [Teclado]::Apretar([uint16][char]$resto.ToUpperInvariant(), [char]$resto, 0) }
            'tecla' {
                $x = $resto.Split(' '); $n = 1; if ($x.Count -gt 1) { $n = [int]$x[1] }; $c = [char]0; if ($car[$x[0]]) { $c = [char]$car[$x[0]] }
                for ($k = 0; $k -lt $n; $k++) { [Teclado]::Apretar($vk[$x[0]], $c, 0); if ($k % 20 -eq 19) { Start-Sleep -Milliseconds 300 } }
                Start-Sleep -Milliseconds 300
            }
            default { throw "paso desconocido" }
        }
    }
}
catch { $fin = "ERROR en '$l': $_" }
[IO.File]::WriteAllText("$Carpeta\fin.txt", $fin, $utf8)
