# Regenera el catálogo y el grafo desde cero: clona (o actualiza) los repos, extrae y construye.
# Uso:  .\herramientas\actualizar.ps1 [-ReposDir C:\ruta\corta]
# ReposDir debe ser una ruta corta: algunos repos superan el límite de 260 caracteres de Windows.
param([string]$ReposDir = (Join-Path $env:TEMP 'optrepos'))
$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$proj = Split-Path -Parent $here
$env:GIT_TERMINAL_PROMPT = '0'; $env:GCM_INTERACTIVE = 'never'
$git = @('-c', 'core.longpaths=true', '-c', 'core.hooksPath=NUL', '-c', 'credential.helper=')

$repos = 'hellzerg/optimizer', 'ChrisTitusTech/winutil', 'undergroundwires/privacy.sexy',
    'farag2/Sophia-Script-for-Windows', 'Raphire/Win11Debloat', 'bleachbit/bleachbit',
    'meetrevision/playbook', 'auraside/HoneCtrl', 'builtbybel/ThisIsWin11', 'builtbybel/BloatyNosy',
    'builtbybel/xd-AntiSpy', 'Sycnex/Windows10Debloater', 'W4RH4WK/Debloat-Windows-10', 'ntdevlabs/tiny11builder'
New-Item -ItemType Directory -Force $ReposDir | Out-Null

foreach ($r in $repos) {
    $dir = Join-Path $ReposDir ($r -split '/')[1]
    if (Test-Path (Join-Path $dir '.git')) { & git @git -C $dir pull --quiet --depth 1 }
    else { & git @git clone --quiet --depth 1 "https://github.com/$r.git" $dir }
    "{0}: {1}" -f $r, $(if ($LASTEXITCODE -eq 0) { 'ok' } else { "error $LASTEXITCODE" })
}
# Atlas: solo los scripts y definiciones .psd1 (el repo completo trae binarios pesados)
$atlas = Join-Path $ReposDir 'Atlas'
if (-not (Test-Path (Join-Path $atlas '.git'))) {
    & git @git clone --quiet --depth 1 --filter=blob:none --sparse https://github.com/Atlas-OS/Atlas.git $atlas
} else { & git @git -C $atlas pull --quiet --depth 1 }
& git @git -C $atlas sparse-checkout set --no-cone '/package/Executables/**/*.psd1' '/package/Executables/**/*.ps1' '/package/Executables/**/*.cmd' '/package/Executables/**/*.reg'
& (Join-Path $here 'atlas_psd1_to_json.ps1') -AtlasRoot $atlas -OutFile (Join-Path $ReposDir 'atlas_defs.json')

Push-Location $proj
try {
    python -I (Join-Path $here 'extract.py') $ReposDir (Join-Path $proj 'catalogo')
    python -I (Join-Path $here 'consensus.py') (Join-Path $proj 'catalogo\tweaks.json')
    python -I (Join-Path $here 'gen_md.py') 'catalogo\tweaks.json' 'catalogo\guia_rapida.md' 'optimizaciones-windows.md'
    python -I (Join-Path $here 'build_graph.py') 'catalogo\tweaks.json'
    python -I (Join-Path $here 'gen_privacidad.py') 'catalogo\tweaks.json' 'script\privacidad.json'
    graphify export html
} finally { Pop-Location }
