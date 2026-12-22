# Lo que lee la persona no habla de opciones avanzadas: desde P-46 no hay interruptor ni tecla V
$Raiz = [IO.Path]::GetFullPath([IO.Path]::Combine($PSScriptRoot, '..', '..'))

Describe 'Textos para la persona' {
    It 'el LEEME, los textos del catálogo y el lanzador no dicen "opciones avanzadas" (P-46)' {
        $archivos = @("$Raiz\build\LEEME.txt", "$Raiz\src\powershell\Optimizador.ps1", "$Raiz\src\powershell\Optimizador.cmd") + @(Get-ChildItem "$Raiz\catalogo\i18n" -Recurse -Filter *.json | ForEach-Object { $_.FullName })
        $archivos.Count -gt 3 | Should Be $true
        $mal = @(foreach ($f in $archivos) { if ([IO.File]::ReadAllText($f, [Text.Encoding]::UTF8) -match '(?i)opci[oó]n(es)? avanzada') { $f.Substring($Raiz.Length + 1) } })
        $mal -join ', ' | Should BeExactly ''
    }
}
