"""Genera script/optimizer.json en el modelo ATÓMICO (versión 1.7+).

Toma TODO el catálogo, lo parte en acciones atómicas (rompe los bundles), fusiona las
idénticas conservando los proyectos fuente, colapsa los pares opuestos (activar/desactivar)
dejando el lado que desactiva la característica, y categoriza cada átomo en:
  - dos grandes: reversibles / irreversibles (desinstalaciones),
  - una categoría temática (Seguridad, Juegos, Telemetría, Sistema/Shell, etc.),
  - un "tema" (grupo) por característica: si tiene 2+ formas, el interruptor se despliega.

Reusa el parser real de gen_privacidad.py (decodifica los comandos) sin correr su pipeline.
Uso: python -I herramientas/gen_opciones.py
"""
import sys, json, re, collections, hashlib
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
HER = ROOT / 'herramientas'
CAT = ROOT / 'catalogo' / 'tweaks.json'
OUT = ROOT / 'script' / 'optimizer.json'

# ---- reusar el parser real (solo las definiciones, no el pipeline) ----
src = (HER / 'gen_privacidad.py').read_text(encoding='utf-8-sig').split('salida, omitidas = [], []')[0]
g = {'__file__': str(HER / 'gen_privacidad.py'), '__name__': 'genmod'}
sys.argv = ['gen', str(CAT), str(OUT)]
exec(compile(src, 'gen_privacidad.py', 'exec'), g)
T = g['T']; acciones_de = g['acciones_de']; corregir = g['corregir']
completar_off = g['completar_off']; contraparte = g['contraparte']; DESC = g['DESC']; build_de = g['_build_de']

# ---- 1. parsear TODO el catálogo y atomizar ----
def ident(a):
    t = a['t']
    if t == 'reg':   return ('reg', (a.get('ruta') or '').lower().replace('\\wow6432node', '').rstrip('\\'), (a.get('nombre') or '').lower(), repr(a.get('on')), (a.get('tipo') or '').lower())
    if t == 'servicio': return ('servicio', (a.get('nombre') or '').lower(), repr(a.get('on')))
    if t in ('appx', 'capacidad'): return (t, (a.get('nombre') or '').lower())
    if t == 'tarea': return ('tarea', (a.get('ruta') or '').lower())
    if t == 'json':  return ('json', (a.get('archivo') or '').lower(), (a.get('clave') or '').lower(), repr(a.get('on')))
    if t == 'clave': return ('clave', (a.get('ruta') or '').lower())
    if t == 'feature': return ('feature', (a.get('nombre') or '').lower(), repr(a.get('on')))
    return (t, repr(a))

atoms = {}   # ident -> registro
for t in T:
    try:
        acc, _ = acciones_de(t); acc = corregir(acc)
        completar_off(acc, contraparte.get(t['id']))
    except Exception:
        continue
    nombre = t['name']; desc = DESC.get(t['id'], '') or ''
    mn, mx = build_de(t); naccs = len(acc); proj = t['project']
    for a in acc:
        k = ident(a)
        r = atoms.get(k)
        if r is None:
            r = atoms[k] = {'a': dict(a), 'proyectos': set(), 'nombre': nombre, 'desc': desc,
                            'espec': naccs, 'mins': [], 'maxs': []}
        r['proyectos'].add(proj)
        r['mins'].append(mn); r['maxs'].append(mx)
        # mejor etiqueta: la fuente MÁS específica (menos acciones), y a igualdad, la de desc más larga
        mejor = (naccs < r['espec']) or (naccs == r['espec'] and len(desc) > len(r['desc']))
        if mejor:
            r['espec'] = naccs; r['nombre'] = nombre
            if desc: r['desc'] = desc

# ---- 2. colapsar OPUESTOS (reg: misma ruta+nombre, distinto 'on') ----
porclave = collections.defaultdict(list)
for k in list(atoms):
    if k[0] == 'reg': porclave[(k[1], k[2])].append(k)

def elegir(name, ks):
    nl = name.lower()
    ons = {k: atoms[k]['a'].get('on') for k in ks}
    S = {str(v).lower() for v in ons.values()}
    def pick(val):
        for k, v in ons.items():
            if str(v).lower() == val: return k
        return None
    if 'allow' in S and 'deny' in S: return pick('deny')
    if 'allowtelemetry' in nl or 'maxtelemetry' in nl: return pick('0')
    neg = re.search(r'disable|turnoff|prevent|deny|block|nolock|dont|optout|restrict|hide', nl)
    pos = re.search(r'enable|allow|show|launch|turnon|optin|advertis|pin\b|button', nl)
    if neg and not pos and '1' in S: return pick('1')
    if pos and not neg and '0' in S: return pick('0')
    return None

n_colap = 0
for (ruta, nombre), ks in porclave.items():
    if len({repr(atoms[k]['a'].get('on')) for k in ks}) < 2: continue
    keep = elegir(nombre, ks)
    if keep is None: continue
    sv = atoms[keep]
    otros_on = [atoms[k]['a'].get('on') for k in ks if k != keep]
    if otros_on and sv['a'].get('off') in (None, '?'):
        sv['a']['off'] = otros_on[0]      # el lado "activar" es el valor original para revertir
    for k in ks:
        if k == keep: continue
        sv['proyectos'] |= atoms[k]['proyectos']
        sv['mins'] += atoms[k]['mins']; sv['maxs'] += atoms[k]['maxs']
        del atoms[k]; n_colap += 1

# ---- 3. categorización (dos grandes + categoría temática) ----
CATS = [
 ('Copilot / IA', r'copilot|windowsai|wsaifabric|recall|aidataanalysis|clicktodo|chatbot|bingchat|ai\.?agent|generativeai|cocreator|imagecreator|windowsnotepad'),
 ('Navegadores', r'\\edge|msedge|microsoftedge|google\\chrome|chromehtml|\\mozilla|firefox|bravesoftware|\\opera|vivaldi|\\chromium'),
 ('Juegos', r'gameconfigstore|gamedvr|gamebar|game_bar|gamemode|xbox|xbl|gamingoverlay|gamingservices|gamepanel'),
 ('Seguridad', r'schannel|cipher|\bssl\b|\btls\b|dtls|\brc2\b|\brc4\b|\bdes\b|\bmd5\b|\bpct\b|diffie|keyexchange|\\protocols\\|enablelua|consentprompt|\blsa\b|credential|smartscreen|defender|mitigation|exploitguard|\buac\b|\basr\b|attacksurface|tamperprotection|wdigest|ntlm|kerberos|bitlocker|applocker|controlledfolder|terminal server|terminal services|remotedesktop|\brdp\b'),
 ('Telemetría', r'telemetry|diagtrack|\bceip\b|\bsqm\b|wersvc|werfault|errorreport|windows error|\bwer\b|feedback|siuf|census|appraiser|compattel|compatappraiser|aeinv|\binventory|autologger|tailored|customerexperience|dmwappush|diagnosticdata|datacollection|allowtelemetry|unifiedtelemetry|\bdps\b|\\wdi\\'),
 ('Publicidad y sugerencias', r'advertis|contentdeliver|subscribedcontent|spotlight|suggest|\btips?\b|consumerfeature|silentinstall|preinstalled|\boobe\b|whatsnew|softlanding|rotatinglock|startupboost|promot|cloudcontent|windowsconsumer'),
 ('Ubicación y sensores', r'location|geoloc|lfsvc|sensor|findmydevice|\bmaps\b|mapsbroker'),
 ('Permisos de apps', r'consentstore|capabilityaccess|letapps|appprivacy|backgroundaccessapplications|deviceaccess'),
 ('Búsqueda / Cortana', r'cortana|\bbing\b|websearch|searchsettings|\bsearch\\|searchcompanion|searchboxtaskbar|allowsearchtouselocation|searchhighlights'),
 ('Sincronización y nube', r'settingsync|onedrive|skydrive|clipboard|cbdhsvc|\bcdp\b|cloudstore|pushnotification|\bwpn\b'),
 ('Actividad / historial', r'activityfeed|publishuseractivities|uploaduseractivities|userassist|recentdocs|runmru|\brecent|\bmru\b|mostrecent|acmru|recentfilelist|recenturllist|\\applets\\'),
 ('Escritura y voz', r'inputpersonal|handwriting|\bink\b|typing|\bspeech|onlinespeechprivacy|linguistic|textinput|\btipc\b|autocorrect|autocomplete|predict|dictation'),
 ('Red y conexión', r'tcpip|lanmanworkstation|lanmanserver|\bsmb\b|\bndu\b|\bndis\b|netbios|\bipv6\b|dnsclient|sharedaccess|\bics\b|p2p|peerdist|wifisense|wlansvc|hotspot|teredo|\bnla\b'),
 ('Windows Update / entrega', r'windowsupdate|\bwuau|deliveryoptimization|\bdodownload|\bbits\b|\bwsus\b|updateorchestrator|usoclient|preview_?build|insider|flighting|allowbuild'),
 ('Office / Outlook', r'\\office\\|office\\1[0-9]\.0|microsoft\.office|\boffice\b|outlook|usenewoutlook|vsto|onenote|officeclicktorun'),
 ('Rendimiento y energía', r'\\power\b|powersettings|powercfg|crashcontrol|session manager\\power|hiberboot|hibernat|\bmmcss\b|systemresponsiveness|prioritycontrol|\bsysmain\b|superfetch|prefetch|largesystemcache|disablepagingexecutive|win32prioritysep|hwschmode|\bhags\b|tdrlevel|tdrdelay|throttling|powerthrottling|faststartup|menushowdelay|visualfx|svchostsplit'),
 ('Dispositivos y drivers', r'device metadata|devicemetadata|driversearching|device installer|deviceinstaller|devicesetup|driverupdate|\bpnp\b|usbstor|autoplay|autorun|deviceguard'),
 ('Almacenamiento y mantenimiento', r'storagesense|systemrestore|\bvss\b|diskcleanup|cleanmgr|fsutil|\bntfs|lastaccess|8dot3|reservedstorage'),
 ('Teclado, mouse y accesibilidad', r'control panel\\keyboard|control panel\\mouse|control panel\\accessibility|\\accessibility\\|filterkeys|togglekeys|stickykeys|mousekeys|control panel\\cursors|smoothscroll|keyboard layout'),
 ('Widgets y noticias', r'widget|webexperience|\bfeeds\b|\bdsh\b|newsandinterests|taskbarda'),
 ('Interfaz y Explorador', r'\\advanced|flyoutmenu|glomlevel|appsuselighttheme|systemuseslighttheme|allappsview|taskband|taskbar|startmenu|start_|control panel\\desktop|\\accent|\\colors|\\themes|personaliz|explorer|hidefileext|showhidden|thispc|navpane|windowmetrics|peoplebar|snapassist|aero|\\dwm|immersive|colorprevalence'),
 ('Sistema / Shell (ver después)', r'\.[a-z0-9]{2,5}(\\|$)|progid|fileexts|openwithprogids|\\classes\\|contextmenuhandler|shellex|propertysheet|\\shell\\|\bclsid\b|programmaticaccessonly|\\command|dragdrop|\bftp\b|\.exe\\|appcompatflags|\\layers\\'),
 ('Sistema (núcleo)', r'session manager|featuremanagement|timezoneinformation|\\control\\windows|policies\\system|bootstatuspolicy|errorcontrol|driversigning|fipsalgorithm|policymanager|sidebyside'),
]
CATS_RX = [(n, re.compile(rx)) for n, rx in CATS]

def blob(k):
    if k[0] in ('reg', 'clave', 'json'): return ' '.join(str(x) for x in k).lower()
    return k[0] + ' ' + ' '.join(str(x) for x in k[1:]).lower()

def topic(k):
    """Característica a la que pertenece el átomo (Copilot, Xbox/Juegos, Office, etc.).
    Se aplica a TODOS los tipos para que todo lo de un mismo tema quede junto."""
    b = blob(k)
    for n, rx in CATS_RX:
        if rx.search(b): return n
    if k[0] in ('appx', 'capacidad'): return 'Apps y componentes'
    if k[0] in ('servicio', 'tarea'): return 'Servicios y tareas'
    return 'Otros ajustes (revisar)'

def seccion_de(k):
    # dos grupos raíz: lo que se puede revertir y lo que no (desinstalar apps/características)
    return 'Irreversibles' if k[0] in ('appx', 'capacidad') else 'Reversibles'

def nombre_real(a):
    """Nombre técnico real del átomo para la hoja (aunque no sea legible): la clave,
    el servicio o la app de verdad. El significado humano lo da el desplegable padre."""
    t = a['t']
    if t == 'reg':
        segs = [s for s in (a.get('ruta') or '').split('\\') if s]
        corto = '\\'.join(segs[-2:]) if len(segs) >= 2 else (a.get('ruta') or '')
        return '%s\\%s = %s' % (corto, a.get('nombre'), a.get('on'))
    if t == 'clave':
        segs = [s for s in (a.get('ruta') or '').split('\\') if s]
        return '[borrar clave] ' + ('\\'.join(segs[-2:]) if segs else '')
    if t == 'appx': return '[app] ' + str(a.get('nombre'))
    if t == 'capacidad': return '[capacidad] ' + str(a.get('nombre'))
    if t == 'servicio': return '[servicio] %s = %s' % (a.get('nombre'), a.get('on'))
    if t == 'tarea': return '[tarea] ' + str(a.get('ruta'))
    if t == 'feature': return '[caract. Windows] ' + str(a.get('nombre'))
    if t == 'json': return '[json] %s:%s = %s' % (a.get('archivo'), a.get('clave'), a.get('on'))
    return str(a)

def feature(k):
    if k[0] in ('reg', 'clave'):
        segs = k[1].split('\\'); return (segs[-1] if segs else '', k[2] if len(k) > 2 else '')
    if k[0] in ('appx', 'capacidad'):
        base = re.sub(r'^[0-9a-z]+\.', '', k[1]); base = re.sub(r'^(microsoftcorporationii|microsoft|windows)\.', '', base)
        return (base.split('_')[0].split('.')[0],)
    return (k[0],) + tuple(k[1:2])

def titulo_de(desc, nombre):
    t = re.split(r'(?<=[.:;])\s', desc or nombre)[0].rstrip('.:;')
    return (t or nombre)[:90]

# ---- 4. construir opciones y grupos ----
salida = []; por_ident_id = {}
for k, r in atoms.items():
    mins = [m for m in r['mins'] if m]; maxs = [m for m in r['maxs'] if m]
    hay_sin_min = any(m is None for m in r['mins']); hay_sin_max = any(m is None for m in r['maxs'])
    oid = k[0] + '_' + hashlib.md5(repr(k).encode()).hexdigest()[:12]
    por_ident_id[k] = oid
    op = {'id': oid, 'nombre': nombre_real(r['a']), 'proyecto': sorted(r['proyectos'])[0],
          'proyectos_fusion': sorted(r['proyectos']), 'categoria': topic(k), 'seccion': seccion_de(k),
          'subgrupo': ' / '.join(str(x) for x in feature(k)),
          'desc': '', 'irreversible': k[0] in ('appx', 'capacidad'),
          'acciones': [r['a']], 'omitido': [], 'fuente': r['desc'] or r['nombre']}
    if mins and not hay_sin_min: op['min_build'] = min(mins)
    if maxs and not hay_sin_max: op['max_build'] = max(maxs)
    salida.append(op)

# inferir tipo de registro faltante (igual que el generador viejo)
def _entero(v):
    if isinstance(v, bool): return False
    if isinstance(v, int): return True
    return isinstance(v, str) and v.strip().lstrip('-').isdigit()
for op in salida:
    for a in op['acciones']:
        if a.get('t') == 'reg' and a.get('on') is not None and not a.get('tipo'):
            a['tipo'] = 'DWord' if _entero(a['on']) else 'String'

# agrupar por (sección raíz, característica): todo un tema junto en un solo desplegable
op_by_id = {op['id']: op for op in salida}
grp = collections.OrderedDict()
for k, r in atoms.items():
    grp.setdefault((seccion_de(k), topic(k)), []).append(por_ident_id[k])

# EXTRAS (utilidades que no vienen del catálogo: WSL, Sandbox, etc.)
ADV = r'HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'
SEC_EXTRAS = 'Utilidades y ajustes del equipo (no son de privacidad)'
EXTRAS = [
    {'id': 'extra__long_paths', 'nombre': 'Rutas largas (más de 260 caracteres)',
     'desc': 'Permite rutas de archivo de más de 260 caracteres. Útil para desarrollo (node_modules, proyectos con rutas profundas). Algunos programas viejos pueden no respetarlo.',
     'acciones': [{'t': 'reg', 'ruta': r'HKLM\SYSTEM\CurrentControlSet\Control\FileSystem', 'nombre': 'LongPathsEnabled', 'tipo': 'DWord', 'on': 1, 'off': 0}]},
    {'id': 'extra__file_extensions', 'nombre': 'Mostrar las extensiones de archivo',
     'desc': 'Muestra la extensión de cada archivo (.txt, .exe, .ps1) en el Explorador. Ayuda a no abrir un .exe disfrazado de documento.',
     'acciones': [{'t': 'reg', 'ruta': ADV, 'nombre': 'HideFileExt', 'tipo': 'DWord', 'on': 0, 'off': 1}]},
    {'id': 'extra__hidden_files', 'nombre': 'Mostrar archivos y carpetas ocultos',
     'desc': 'Muestra los archivos y carpetas ocultos en el Explorador (por ejemplo AppData, .git).',
     'acciones': [{'t': 'reg', 'ruta': ADV, 'nombre': 'Hidden', 'tipo': 'DWord', 'on': 1, 'off': 2}]},
    {'id': 'extra__classic_context_menu', 'nombre': 'Menú contextual clásico (como Windows 10)',
     'desc': 'Vuelve al menú de clic derecho completo de Windows 10, sin tener que entrar en "Mostrar más opciones". Hay que reiniciar el Explorador (o la sesión) para verlo.',
     'acciones': [{'t': 'clave', 'ruta': r'HKCU\Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}\InprocServer32', 'on': 'existe'}]},
    {'id': 'extra__clipboard_history', 'nombre': 'Historial del portapapeles (Win+V)',
     'desc': 'Activa el historial del portapapeles: con Win+V ves y pegás lo último que copiaste. Es local; la sincronización en la nube se desactiva aparte, en privacidad.',
     'acciones': [{'t': 'reg', 'ruta': r'HKCU\Software\Microsoft\Clipboard', 'nombre': 'EnableClipboardHistory', 'tipo': 'DWord', 'on': 1, 'off': 0}]},
    {'id': 'extra__windows_sandbox', 'nombre': 'Windows Sandbox',
     'desc': 'Activa Windows Sandbox: un Windows descartable y aislado para probar programas sin ensuciar tu equipo. Requiere Windows Pro/Enterprise, virtualización en el BIOS y reiniciar.',
     'acciones': [{'t': 'feature', 'nombre': 'Containers-DisposableClientVM', 'on': 'Enabled', 'off': 'Disabled'}]},
    {'id': 'extra__wsl', 'nombre': 'Subsistema de Windows para Linux (WSL)',
     'desc': 'Activa WSL: las dos características de Windows que necesita. Requiere virtualización en el BIOS y reiniciar. Después instalá una distro con «wsl --install -d Ubuntu». Desactivar el interruptor vuelve a apagar las características.',
     'acciones': [{'t': 'feature', 'nombre': 'Microsoft-Windows-Subsystem-Linux', 'on': 'Enabled', 'off': 'Disabled'},
                  {'t': 'feature', 'nombre': 'VirtualMachinePlatform', 'on': 'Enabled', 'off': 'Disabled'}]},
]
for ex in EXTRAS:
    ex.update({'proyecto': 'extras', 'proyectos_fusion': ['extras'], 'categoria': SEC_EXTRAS,
               'seccion': 'Reversibles', 'subgrupo': '', 'irreversible': False, 'omitido': [], 'fuente': ''})
    salida.append(ex)
    op_by_id[ex['id']] = ex
    grp.setdefault(('Reversibles', SEC_EXTRAS), []).append(ex['id'])

# ---- 5. orden de secciones y armado final de grupos ----
# orden de las características dentro de cada sección raíz
ORDEN = ['Copilot / IA', 'Telemetría', 'Publicidad y sugerencias', 'Búsqueda / Cortana', 'Ubicación y sensores',
         'Permisos de apps', 'Actividad / historial', 'Escritura y voz', 'Sincronización y nube', 'Navegadores',
         'Office / Outlook', 'Windows Update / entrega', 'Red y conexión', 'Juegos', 'Rendimiento y energía',
         'Dispositivos y drivers', 'Almacenamiento y mantenimiento', 'Teclado, mouse y accesibilidad',
         'Interfaz y Explorador', 'Widgets y noticias', 'Seguridad', 'Servicios y tareas', 'Sistema (núcleo)',
         SEC_EXTRAS, 'Apps y componentes', 'Sistema / Shell (ver después)', 'Otros ajustes (revisar)']
orden_idx = {s: i for i, s in enumerate(ORDEN)}
SEC_ORDEN = {'Reversibles': 0, 'Irreversibles': 1}

grupos = []
items = sorted(grp.items(), key=lambda kv: (SEC_ORDEN.get(kv[0][0], 9), orden_idx.get(kv[0][1], 99)))
for (sec, tema), ids in items:
    proys = sorted({p for i in ids for p in op_by_id[i].get('proyectos_fusion', [op_by_id[i]['proyecto']])})
    grupos.append({'id': 'g%04d' % len(grupos), 'seccion': sec, 'titulo': tema,
                   'proyectos': proys, 'opciones': list(ids)})

# ---- 6. escribir optimizer.json + embeber en optimizer.ps1 ----
rever = sum(1 for o in salida if not o['irreversible'])
irre = len(salida) - rever
OUT.write_text(json.dumps({'generado_de': str(CAT).replace('\\', '/'), 'grupos': grupos,
                           'opciones': salida, 'no_incluidas': []}, ensure_ascii=False, indent=1), encoding='utf-8')
print('opuestos colapsados:', n_colap)
print('%s: %d temas, %d opciones (%d reversibles + %d irreversibles), %d secciones' %
      (OUT.name, len(grupos), len(salida), rever, irre, len({g['seccion'] for g in grupos})))

ps1 = OUT.parent / 'optimizer.ps1'
if ps1.exists():
    datos = json.dumps({'grupos': grupos, 'opciones': salida, 'no_incluidas': []}, ensure_ascii=False, separators=(',', ':'))
    assert '#>' not in datos
    codigo = ps1.read_text(encoding='utf-8-sig')
    marca = '\n# ---------- datos incluidos (los genera herramientas/gen_privacidad.py) ----------'
    codigo = codigo.split(marca)[0].rstrip('\r\n')
    codigo = codigo + marca + '\n<#DATOS\n' + datos + '\nDATOS#>\n'
    ps1.write_bytes(b'\xef\xbb\xbf' + codigo.replace('\r', '').replace('\n', '\r\n').encode('utf-8'))
    print('%s: datos incluidos (%d KB)' % (ps1.name, len(datos) // 1024))
