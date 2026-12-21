# SPDX-License-Identifier: GPL-3.0-or-later
# Cómo se pasa a administrador. El programa es portable, así que su carpeta la puede escribir cualquier programa de la
# persona: lo que corre elevado no puede salir de ahí sin comprobarlo. La ventana elevada recibe en su línea de
# comandos, que ya nadie puede cambiar, la huella de los archivos; los copia a una carpeta que solo tocan los
# administradores, comprueba lo copiado, corre la copia y la borra apenas la cargó.

# Huella de los archivos que usa el programa; con Destino, además los copia. Cada uno se lee una sola vez: lo que se
# compara es lo que se copió. Va como texto en la línea de comandos: sin comentarios ni comillas dobles, y cada
# instrucción termina en punto y coma
$script:Copia = {
    param($programa, $catalogo, $destino);
    $rutas = New-Object 'Collections.Generic.SortedDictionary[string,string]' ([StringComparer]::Ordinal);
    foreach ($n in 'Optimizador.ps1', 'OptimizerRebuild.psm1') { $rutas[$n] = [IO.Path]::Combine($programa, $n); };
    foreach ($n in 'interfaz', 'motor', 'nativo', 'catalogo') {
        $de = [IO.Path]::Combine($programa, $n); if ($n -ceq 'catalogo') { $de = $catalogo; };
        foreach ($f in [IO.Directory]::GetFiles($de, '*', 'AllDirectories')) { $rutas[$n + $f.Substring($de.Length)] = $f; };
    };
    $sha = [Security.Cryptography.SHA256]::Create(); $todo = New-Object Text.StringBuilder;
    foreach ($n in $rutas.Keys) {
        $b = [IO.File]::ReadAllBytes($rutas[$n]); [void]$todo.Append($n + '|' + [Convert]::ToBase64String($sha.ComputeHash($b)) + '|');
        if ($destino) { $a = [IO.Path]::Combine($destino, $n); [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($a)); [IO.File]::WriteAllBytes($a, $b); };
    };
    [Convert]::ToBase64String($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($todo.ToString())));
}
# Lo que corre la ventana elevada. TEMP también va adentro: ahí se compila la parte en C#
$script:Arranca = {
    $ErrorActionPreference = 'Stop'; $env:PSModulePath = $PSHOME + '\Modules'; $c = 1;
    $d = [IO.Path]::Combine([Environment]::GetFolderPath('Windows'), 'Temp', 'OptimizerRebuild-' + [guid]::NewGuid().ToString('N'));
    try {
        $a = New-Object Security.AccessControl.DirectorySecurity; $a.SetSecurityDescriptorSddlForm('O:BAG:BAD:P(A;OICI;FA;;;SY)(A;OICI;FA;;;BA)');
        [void][IO.Directory]::CreateDirectory($d, $a); $env:TEMP = $d + '\tmp'; $env:TMP = $env:TEMP; [void][IO.Directory]::CreateDirectory($env:TEMP);
        $h = & $copia $programa $catalogo $d; if ($h -cne $huella) { throw 'SHA-256'; };
        & ($d + '\Optimizador.ps1') -UsuarioDestinoSid $sid -BorrarAlCargar $d; $c = $LASTEXITCODE;
    }
    catch { Write-Host ($aviso + ' ' + $_) -ForegroundColor Red; [void](Read-Host); }
    finally { if ([IO.Directory]::Exists($d)) { [IO.Directory]::Delete($d, $true); }; };
    exit $c;
}
function Get-Copia { $script:Copia }
function Get-OrdenElevada([string]$Programa, [string]$Catalogo, [string]$Sid, [string]$Aviso) {
    $q = { param($t) "'" + [Management.Automation.Language.CodeGeneration]::EscapeSingleQuotedStringContent($t.Replace('"', '')) + "'" }
    $una = { param($b) [regex]::Replace($b.ToString().Trim(), '\s*\r?\n\s*', ' ') }
    '& { $programa = ' + (& $q $Programa) + '; $catalogo = ' + (& $q $Catalogo) + '; $sid = ' + (& $q $Sid) + '; $aviso = ' + (& $q $Aviso) + '; $huella = ' + (& $q (& $script:Copia $Programa $Catalogo)) +
    '; $copia = { ' + (& $una $script:Copia) + ' }; ' + (& $una $script:Arranca) + ' }'
}
