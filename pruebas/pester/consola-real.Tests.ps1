# El programa entero en una consola de verdad, oculta, con teclas de verdad. Siempre con -Simular: solo lee.
. ([IO.Path]::Combine($PSScriptRoot, 'comun.ps1'))
. ([IO.Path]::Combine($PSScriptRoot, 'recorrido.ps1'))
Import-Module ([IO.Path]::Combine($PSScriptRoot, 'teclado.psm1'))
$catalogo = Open-Catalogo "$Repo\catalogo"
# La aplicación como la va a ver este equipo, solo para calcular las teclas
function Get-AppReal([bool]$Avanzadas) {
    $s = ConvertTo-Simulado (New-Sistema $catalogo (Get-SidProceso)) $catalogo.Atomos; $a = New-App $catalogo $s (Open-Sesion $s) @{}
    if ($Avanzadas) { $a.Opciones.mostrar_irreversibles = $true; Update-Estado $a }
    $a
}
$abrir = "& '$Repo\src\powershell\Optimizador.ps1' -Simular"
# Lo que dice el pie después de la cantidad elegida, con el texto que tenga ui.json ("267 en Sí)" o "267 elegidos)")
# La flecha de Al aplicar (ui.formato.destino), también de ui.json
$flecha = [regex]::Escape(([string]$catalogo.Textos['ui.formato.destino'] -replace '\{valor\}.*$', '').Trim())
function Get-Elegidos([int]$N) { $x = $catalogo.Textos['ui.pie.aplicar']; $x.Substring($x.IndexOf('{n}')).Replace('{n}', "$N") }

Describe 'Consola real' {
    It 'marca, aplica y revierte en simulación, y deja la consola como estaba' {
        # Marca todas, porque no se sabe cuáles ya están aplicadas en el equipo que corre la prueba
        $app = Get-AppReal; $todo = Get-Todo $app; $todas = @(ConvertTo-Pasos (Get-Recorrido $app $todo.Ids))
        $r = Invoke-Teclas $abrir (@('ventana 120 40', 'espera Esc: salir', 'foto inicio') + $todas + @("espera $(Get-Elegidos $todo.Marcadas.Count)", 'tecla Inicio', 'foto marcada'
                'letra a 5', 'espera Lo que se va a hacer', 'foto plan', 'tecla Esc', 'espera No se cambió nada', 'letra z', 'espera Esa tecla no hace nada'
                'letra A', 'espera Lo que se va a hacer', 'letra s', 'letra i', 'espera Resultado', 'tecla Enter', 'espera Esc: salir'
                'letra r', 'espera Elegí qué respaldos', 'tecla Enter', 'espera Elegí qué cambios', 'tecla Enter', 'espera Lo que se va a revertir', 'letra S', 'espera revertido', 'tecla Enter', 'espera Esc: salir', 'tecla Esc'))
        $r.fin | Should Match '^FIN-DEL-PROGRAMA 0 ctrlc False cursor True'
        # Sin casillas (ADR 0024): lo elegido se ve en Al aplicar
        @($r.fotos.inicio.Split("`n") | Where-Object { $_ -match '^\*> ' -and $_ -notmatch $flecha }).Count | Should Be 1
        @($r.fotos.marcada.Split("`n") | Where-Object { $_ -match "^\*> .*$flecha" }).Count | Should Be 1
        $r.fotos.plan.Contains('Simulación: nada de esto cambia tu equipo.') | Should Be $true # acentos bien
        $r.fotos.fin.Contains((Get-Elegidos $todo.Marcadas.Count)) | Should Be $false # borró lo que había dibujado
    }
    It 'un grupo entero, una parte de otro y lo irreversible, que está a la vista y se confirma escribiendo SI: se aplica y se revierte' {
        $app = Get-AppReal; $esFijo = { param($i) @($app.PorCaracteristica[$i].atomos | Where-Object { $catalogo.PorId[$_].reversion.reversibilidad -ceq 'irreversible' }).Count }
        # Un grupo sin opciones que se excluyan ni irreversibles, para saber cuántas marca
        $grupo = @(Get-Nodos $app | Where-Object { $_.clase -ceq 'grupo' -and -not @($_.partes | Where-Object { $app.Arbol.Excluye[$_].Count -or (& $esFijo $_) }).Count })[0]
        $parte = @(Get-Nodos $app | Where-Object { $_.clase -ceq 'grupo' } | ForEach-Object { $_.partes } | Where-Object { $grupo.partes -cnotcontains $_ -and -not (& $esFijo $_) })[0]
        $fijo = @($app.Arbol.Visibles | Where-Object { @($app.PorCaracteristica[$_].atomos | Where-Object { $catalogo.PorId[$_].reversion.reversibilidad -ceq 'irreversible' }).Count })[0]
        $r = Invoke-Teclas $abrir (@('ventana 120 40', 'espera Esc: salir') + @(ConvertTo-Pasos (Get-Recorrido $app @("grupo:$($grupo.id)", $parte, $fijo))) + @("espera $(Get-Elegidos ($grupo.partes.Count + 2))", 'foto marcada', 'letra a', 'espera Lo que se va a hacer'
                'letra s', 'letra i', 'espera Resultado', 'foto resultado', 'tecla Enter', 'espera Esc: salir', 'letra r', 'espera Elegí qué respaldos', 'foto respaldos', 'tecla Enter', 'espera Elegí qué cambios', 'tecla Enter', 'espera Lo que se va a revertir'
                'letra s', 'espera revertido', 'tecla Enter', 'espera Esc: salir', 'tecla Esc'))
        $r.fin | Should Match '^FIN-DEL-PROGRAMA 0 ctrlc False cursor True'
        "$($r.fotos.resultado.Contains('No se puede deshacer')) $($r.fotos.respaldos.Contains('No se puede deshacer'))" | Should BeExactly 'True True'
    }
    It 'se acomoda al cambiar la ventana y Ctrl+C sale como Esc' {
        $r = Invoke-Teclas $abrir @('ventana 120 40', 'espera Esc: salir', 'tecla Abajo', 'tecla Espacio', "espera $(Get-Elegidos 1)", 'ventana 50 12', 'espera La ventana es muy chica', 'tecla Abajo 2', 'foto aviso', 'ventana 75 24', 'espera Esc: salir', 'foto chica', 'tecla CtrlC')
        $r.fin | Should Match '^FIN-DEL-PROGRAMA 0 ctrlc False cursor True'
        $l = $r.fotos.chica.TrimEnd("`n").Split("`n")
        "$($l.Count) $(@($l | Where-Object { $_ -match "^\*> .*$flecha" }).Count) $(@($l | Where-Object { $_.Length -gt 75 }).Count)" | Should BeExactly '24 1 0'
    }
    It 'con la entrada o la salida redirigida lo dice y sale con 1' {
        $exe = [Diagnostics.Process]::GetCurrentProcess().MainModule.FileName
        $i = New-Object Diagnostics.ProcessStartInfo $exe, "-NoProfile -ExecutionPolicy Bypass -File `"$Repo\src\powershell\Optimizador.ps1`" -Simular"
        $i.UseShellExecute = $false; $i.RedirectStandardInput = $true; $i.RedirectStandardOutput = $true; $i.CreateNoWindow = $true
        $p = [Diagnostics.Process]::Start($i); $t = $p.StandardOutput.ReadToEndAsync() # la entrada queda abierta: no tiene que esperarla
        $p.WaitForExit(60000) | Should Be $true
        "$($p.ExitCode) $($t.Result -match 'se maneja con el teclado')" | Should BeExactly '1 True'
    }
}
