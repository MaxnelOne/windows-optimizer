"""Genera optimizaciones-windows.md: todas las opciones del catálogo, agrupadas por tema y proyecto,
con una descripción en español de lo que hace cada una (armada a partir de sus acciones reales).
Uso: python -I gen_md.py catalogo/tweaks.json catalogo/guia_rapida.md optimizaciones-windows.md"""
import json, re, sys, collections
from pathlib import Path

T = json.loads(Path(sys.argv[1]).read_text(encoding='utf-8'))
DESC = {}
for f in sorted((Path(sys.argv[1]).parent / 'descripciones').glob('*.json')):
    DESC.update(json.loads(f.read_text(encoding='utf-8')))
guia = Path(sys.argv[2]).read_text(encoding='utf-8') if Path(sys.argv[2]).exists() else ''
OUT = Path(sys.argv[3])

# ---- temas (se evalúan en orden; gana el primero que coincide) ----
TEMAS = [
    ('limpieza', 'Limpieza y mantenimiento', r'\bclean|clear|cache|temp\b|temporary|history|recent|cookies|log files|thumbnail|recycle|dump|limpieza|sfc|dism'),
    ('update', 'Windows Update', r'windows ?update|wuauserv|\bupdates?\b|driver.*update|delivery ?optimi|insider|preview ?build'),
    ('seguridad', 'Seguridad y Defender', r'defender|smartscreen|security|\buac\b|mitigation|\bvbs\b|firewall|spectre|meltdown|hvci|core isolation|credential|bitlocker|tamper|exploit|smb ?v?1|antivirus'),
    ('red', 'Red', r'network|\bdns\b|\btcp|nagle|netsh|ipv6|\bsmb\b|wi-?fi|hotspot|llmnr|netbios|proxy|internet|hosts'),
    ('rendimiento', 'Rendimiento y gaming', r'performance|game|gaming|\bpower(?!shell)|mmcss|priority|latency|ntfs|hibernat|sysmain|superfetch|prefetch|visual effect|throttl|\bcpu\b|\bgpu\b|memory|\bram\b|responsiveness|fast ?startup|sleep|timer|boot|startup delay|maintenance|indexing|search index'),
    ('privacidad', 'Privacidad y telemetría', r'telemetr|privacy|diagnostic|tracking|advertis|\bads?\b|cortana|copilot|recall|\bai\b|location|feedback|consent|activity|data ?collection|spy|personaliz.*(ad|tip)|suggest|tips|inking|typing|speech|camera|microphone|contacts|calendar|biometr|clipboard|sync|cloud|experience|ceip|customer experience|error report|webcam|account info'),
    ('apps', 'Apps preinstaladas y debloat', r'\bapps?\b|appx|uninstall|remove|bloat|onedrive|\bedge\b|store|xbox|teams|outlook|office|widget|news|weather|chat|phone ?link|paint|notepad|chrome|firefox|vs ?code|nvidia'),
    ('interfaz', 'Interfaz, Explorador y escritorio', r'explorer|taskbar|start ?menu|context ?menu|theme|dark|light|\bui\b|interface|personaliz|desktop|icon|extension|snap|wallpaper|lock ?screen|notification|font|mouse|keyboard|sticky|numlock|clock|accessib|file ?explorer|this pc|quick access|menu|window'),
    ('servicios', 'Servicios y tareas programadas', r'service|servicio|scheduled|task'),
]
INTRO_TEMA = {
    'privacidad': 'Opciones que reducen o cortan el envío de datos a Microsoft y a terceros: telemetría, publicidad, sugerencias, IA, permisos de apps, etc.',
    'seguridad': 'Opciones que tocan Defender, SmartScreen, UAC y mitigaciones. Muchas **bajan** la seguridad a cambio de privacidad o rendimiento: revisá cada una.',
    'update': 'Cómo y cuándo se descarga e instala Windows Update, incluidos drivers y Delivery Optimization.',
    'red': 'Ajustes de la pila de red, DNS, protocolos antiguos y servicios de descubrimiento.',
    'rendimiento': 'Energía, prioridades de CPU/GPU, ajustes de juegos, sistema de archivos y servicios de rendimiento.',
    'apps': 'Desinstalación de apps preinstaladas, Edge/OneDrive, y ajustes de programas de terceros (Office, Chrome, Firefox, NVIDIA, VS Code).',
    'interfaz': 'Explorador, barra de tareas, menú Inicio, menú contextual, temas y comportamiento del escritorio.',
    'limpieza': 'Borrado de archivos temporales, cachés, historiales y registros.',
    'servicios': 'Servicios y tareas programadas que no encajan en otro tema.',
    'otros': 'Opciones que no encajan en ningún tema anterior.',
}

def tema(t):
    txt = f"{t['category']} {t['name']}".lower()
    if t['project'] == 'bleachbit':
        return 'limpieza'
    for k, _, rx in TEMAS:
        if re.search(rx, txt):
            return k
    regs = ' '.join(f"{r.get('path', '')} {r.get('name') or ''}" for r in t['registry']).lower()
    for k, _, rx in TEMAS:
        if regs and re.search(rx, regs):
            return k
    if t['appx']:
        return 'apps'
    if t['services'] or t['tasks']:
        return 'servicios'
    return 'otros'

# ---- descripción en español a partir de las acciones ----
TIPO = {'dword': 'DWORD', 'qword': 'QWORD', 'string': 'texto', 'expandstring': 'texto expandible', 'reg_dword': 'DWORD',
        'reg_sz': 'texto', 'binary/hex': 'binario', 'multistring': 'multicadena'}
STARTUP = {'disabled': 'deshabilitado', 'manual': 'manual', 'automatic': 'automático', 'auto': 'automático',
           'demand': 'manual', 'enabled': 'habilitado', 'boot': 'arranque', 'system': 'sistema', '4': 'deshabilitado',
           '3': 'manual', '2': 'automático', 'autodelayedstart': 'automático (retrasado)', 'delete': 'eliminado', 'stop': 'detenido'}

def short(s, n=140):
    s = re.sub(r'\s+', ' ', str(s)).strip()
    return s if len(s) <= n else s[:n - 1] + '…'

def hive_es(path):
    p = path.upper()
    return 'del equipo (HKLM)' if p.startswith('HKLM') else 'del usuario (HKCU)' if p.startswith('HKCU') else \
        'de usuarios (HKU)' if p.startswith('HKU') else 'de clases (HKCR)' if p.startswith('HKCR') else ''

def que_hace(t):
    partes = []
    regs = t['registry']
    sets = [r for r in regs if r.get('name') and r.get('action') not in ('delete', 'delete_key', 'Delete')]
    dels = [r for r in regs if r not in sets]
    if sets:
        pol = sum('\\policies\\' in r['path'].lower() for r in sets)
        vals = ', '.join(f"`{r['name']}`={short(r.get('value'), 30)}" for r in sets[:4])
        extra = f' y {len(sets) - 4} más' if len(sets) > 4 else ''
        donde = 'como directiva de grupo' if pol == len(sets) else 'en el registro'
        partes.append(f"Cambia {len(sets)} valor{'es' if len(sets) > 1 else ''} {donde} ({vals}{extra})")
    if dels:
        partes.append(f"Borra {len(dels)} clave{'s' if len(dels) > 1 else ''}/valor{'es' if len(dels) > 1 else ''} de registro")
    if t['services']:
        sv = ', '.join(f"{s['name']} → {STARTUP.get(str(s.get('startup')).lower(), s.get('startup') or 'modificado')}" for s in t['services'][:5])
        partes.append(f"Ajusta servicios: {sv}{' …' if len(t['services']) > 5 else ''}")
    if t['tasks']:
        partes.append(f"Deshabilita {len(t['tasks'])} tarea{'s' if len(t['tasks']) > 1 else ''} programada{'s' if len(t['tasks']) > 1 else ''}")
    if t['appx']:
        partes.append(f"Desinstala apps: {', '.join(t['appx'][:5])}{' …' if len(t['appx']) > 5 else ''}")
    cmds = t['commands']
    if cmds and not (sets or dels or t['services'] or t['tasks'] or t['appx']):
        borra = [c for c in cmds if re.match(r'(delete|truncate|shred|SoftDeleteFiles|DeleteFiles|ClearDirectoryContents)', c, re.I)]
        if borra:
            partes.append(f"Borra archivos/carpetas ({len(borra)} ubicación{'es' if len(borra) > 1 else ''})")
        else:
            partes.append('Ejecuta comandos/scripts (ver «Cómo»)')
    elif cmds:
        partes.append('además ejecuta comandos')
    return ('. '.join(partes) + '.') if partes else 'Sin acciones detectadas en el código (ver el archivo fuente).'

def original(t):
    d = re.sub(r'\[(\d+)\]', '', t['description'] or '')
    d = re.sub(r'[*`>#]', '', d)
    d = re.split(r'(?<=[.!?])\s', d.strip(), maxsplit=1)[0] if d.strip() else ''
    return short(d, 260)

def como(t):
    out = []
    for r in t['registry'][:8]:
        if r.get('name'):
            v = f" = `{short(r.get('value'), 60)}`" if r.get('value') not in (None, '') else ''
            ty = f" ({TIPO.get(str(r.get('type')).lower(), r.get('type'))})" if r.get('type') else ''
            act = ' — borrar' if r.get('action') in ('delete', 'Delete') else ''
            out.append(f"`{r['path']}\\{r['name']}`{v}{ty}{act}")
        else:
            out.append(f"`{r['path']}` — clave ({r.get('action') or 'crear/borrar'})")
    if len(t['registry']) > 8:
        out.append(f"… y {len(t['registry']) - 8} valores más (ver `tweaks.json`)")
    for s in t['services'][:6]:
        out.append(f"Servicio `{s['name']}` → {STARTUP.get(str(s.get('startup')).lower(), s.get('startup') or 'modificado')}")
    for k in t['tasks'][:6]:
        out.append(f"Tarea `{k}`")
    for c in t['commands'][:3]:
        c1 = short(c.splitlines()[0] if c.strip() else c, 150).replace('`', "'")
        out.append(f"Comando: `{c1}`")
    if len(t['commands']) > 3:
        out.append(f"… y {len(t['commands']) - 3} comandos más")
    return out

RECO = {'standard': 'recomendada (estándar)', 'strict': 'solo modo estricto', 'default preset': 'incluida en el preset por defecto',
        'opcional': 'opcional (comentada en el preset)', 'default': 'valor por defecto del proyecto'}

# ---- armado ----
grupos = collections.defaultdict(lambda: collections.defaultdict(list))
for t in T:
    grupos[tema(t)][t['project']].append(t)
orden = [k for k, _, _ in TEMAS] + ['otros']
titulo = dict((k, n) for k, n, _ in TEMAS); titulo['otros'] = 'Otros ajustes del sistema'
ancla = lambda s: re.sub(r'[^a-z0-9áéíóúñ -]', '', s.lower()).replace(' ', '-')

L = ['# Catálogo completo de optimizaciones de Windows', '',
     f'**{len(T)} opciones** extraídas del código de {len({t["project"] for t in T})} proyectos '
     '(Optimizer, WinUtil, privacy.sexy, Sophia Script, Win11Debloat, Atlas OS, ReviOS, BleachBit, ThisIsWin11, '
     'BloatyNosy, xd-AntiSpy, Debloat-Windows-10, Windows10Debloater, tiny11builder, HoneCtrl).', '',
     '- **Parte 1, Guía rápida:** el resumen curado con riesgos, mitos y recomendaciones de diseño.',
     '- **Parte 2, Catálogo completo:** todas las opciones, agrupadas por tema y proyecto.', '',
     'Cómo leer cada opción:', '',
     '- **Qué hace:** explicación en español de para qué sirve (temas ya redactados) o, si todavía no tiene, un resumen automático de lo que cambia.',
     '- **Cambios:** resumen automático de lo que modifica (registro, servicios, tareas, apps).',
     '- **Descripción original:** primera frase del texto del proyecto (en inglés), cuando la tiene.',
     '- **Cómo:** valores de registro, servicios, tareas y comandos exactos.',
     '- **Fuente:** archivo del repo donde está definida.', '',
     '> ⚠️ Los valores son los que aplica cada proyecto, no una recomendación. En Sophia, cada opción lista los valores de ambas variantes (activar y desactivar). Probá todo en una VM.', '',
     '## Índice', '', '- [Parte 1, Guía rápida](#parte-1-guía-rápida)', '- Parte 2, Catálogo completo:']
for k in orden:
    if grupos.get(k):
        n = sum(len(v) for v in grupos[k].values())
        L.append(f"  - [{titulo[k]}](#{ancla(titulo[k])}) ({n})")
L += ['', '---', '', '# Parte 1, Guía rápida', '']
L += [re.sub(r'^(#+)', r'#\1', ln) if ln.startswith('#') else ln for ln in guia.splitlines()[1:]]
L += ['', '---', '', '# Parte 2, Catálogo completo', '']
for k in orden:
    if not grupos.get(k):
        continue
    L += [f'## {titulo[k]}', '', INTRO_TEMA[k], '']
    for proj, ts in sorted(grupos[k].items(), key=lambda x: -len(x[1])):
        L += [f'### {proj} ({len(ts)})', '']
        for t in sorted(ts, key=lambda x: (x['category'], x['name'])):
            cat = f" · _{short(t['category'], 80)}_" if t['category'] else ''
            L.append(f"- **{short(t['name'], 120)}**{cat}")
            if t['id'] in DESC:
                L.append(f"  - Qué hace: {DESC[t['id']]}")
                L.append(f"  - Cambios: {que_hace(t)}")
            else:
                L.append(f"  - Qué hace: {que_hace(t)}")
            o = original(t)
            if o:
                L.append(f"  - Descripción original: {o}")
            c = como(t)
            if c:
                L.append('  - Cómo: ' + ' · '.join(c))
            extra = []
            if t.get('recommend') in RECO:
                extra.append(RECO[t['recommend']])
            if t.get('revert_file'):
                extra.append(f"revertir con `{t['revert_file']}`")
            if t.get('revert_commands'):
                extra.append('tiene script para revertir')
            L.append(f"  - Fuente: `{t['source_file']}`" + (f" · {'; '.join(extra)}" if extra else ''))
        L.append('')
OUT.write_text('\n'.join(L) + '\n', encoding='utf-8-sig')
print(f'{OUT.name}: {len(L)} líneas, {OUT.stat().st_size // 1024} KB · descripciones en español: {sum(t["id"] in DESC for t in T)}/{len(T)}')
faltan = set(DESC) - {t['id'] for t in T}
if faltan: print('IDs de descripciones que no existen en el catálogo:', sorted(faltan)[:20])
for k in orden:
    if grupos.get(k):
        print(f"  {titulo[k]}: {sum(len(v) for v in grupos[k].values())}")
