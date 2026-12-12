"""Genera script/privacidad.json: las opciones de Privacidad y telemetría del catálogo,
convertidas en acciones que Privacidad.ps1 sabe leer, aplicar y revertir.

Uso: python -I gen_privacidad.py catalogo/tweaks.json script/privacidad.json

Reglas:
- Cada opción del tema "privacidad" se vuelve un interruptor, salvo la mitad "volver a activar"
  de los pares Activar/Desactivar (Sophia, Optimizer, Atlas, BloatyNosy): sus valores se usan como
  valor "original" del interruptor que queda.
- Si una opción escribe dos valores distintos en el mismo lugar (BloatyNosy, xd-AntiSpy, ThisIsWin11
  guardan Do y Undo), el primero es el valor privado y el segundo el original.
- Lo que no se puede aplicar de forma segura queda listado en "omitido" con el motivo.
"""
import json, re, sys
from pathlib import Path

here = Path(__file__).parent
cat_path, out_path = Path(sys.argv[1]), Path(sys.argv[2])
src = (here / 'gen_md.py').read_text(encoding='utf-8').split('# ---- descripción')[0]
sys.argv = ['gen_md.py', str(cat_path), 'x', 'x']
ns = {}
exec(src, ns)
T, tema = ns['T'], ns['tema']

DESC = {}
for f in sorted((cat_path.parent / 'descripciones').glob('*.json')):
    DESC.update(json.loads(f.read_text(encoding='utf-8')))

# Opciones de privacidad que el clasificador mandó a otro tema (limpieza, seguridad, red...).
RESCATE = re.compile(r'clipboard|telemetr|tracking|diagnostic.?data|privacy|advertis|feedback|activity.?(history|feed)|'
                     r'ceip|customer.?experience|data.?collection|recall|copilot', re.I)
def _build_de(t):
    """min_build / max_build que declara el proyecto de origen (22000+ = exclusiva de Windows 11,
    max_build 21999 = solo Windows 10). Devuelve (min, max) como enteros o None."""
    def _int(v):
        try: return int(v) if v else None
        except (TypeError, ValueError): return None
    return _int(t.get('min_version')), _int(t.get('max_version'))

# Opciones CURADAS que son exclusivas de Windows 11 (el catálogo no siempre trae min_version para
# ellas). build mínimo: 22000 = Windows 11, 22621 = Windows 11 22H2/23H2.
MIN_BUILD_CURADAS = {
    'interfaz__taskbar_izquierda': 22000,   # alinear la barra a la izquierda (W10 ya está así)
    'interfaz__ocultar_widgets': 22000,     # botón de widgets (solo W11)
    'interfaz__ocultar_chat': 22000,        # botón de Chat/Teams (solo W11)
    'interfaz__inicio_mas_anclados': 22000, # diseño del menú Inicio de W11
    'interfaz__vista_compacta': 22000,      # vista compacta del Explorador de W11
    'interfaz__finalizar_tarea': 22621,     # «Finalizar tarea» en la barra (W11 23H2)
    'apps__sin_marca_agua': 22000,          # marca de agua de «requisitos no cumplidos» de W11
}

def es_privacidad(t):
    if tema(t) == 'privacidad':
        return True
    resto = t['id'].split('__', 1)[1]          # sin el nombre del proyecto ("privacy_sexy" no cuenta)
    if re.match(r'(clear|block)_', resto) or 'preview_builds' in resto:
        return False                           # limpiezas de una sola vez y bloqueos en el archivo hosts
    return bool(RESCATE.search(resto + ' ' + t['name']))
P = [t for t in T if es_privacidad(t)]
by_id = {t['id']: t for t in P}

# ---------- pares Activar / Desactivar ----------
PAR_PROYECTOS = {'Sophia-Script-for-Windows', 'optimizer', 'Atlas', 'BloatyNosy'}
LADO_ORIGINAL = re.compile(r'(^|_)(enable|show|default|automatically|compromise|install)(_|$)')
LADO_PRIVADO = re.compile(r'(^|_)(disable|hide|never|minimal|uninstall|enhance)(_|$)')

def base_par(tid):
    proj, rest = tid.split('__', 1)
    rest = re.sub(r'(^|_)(enable|disable|show|hide|never|automatically|minimal|default|manually)(_|$)', r'\1\3', rest)
    rest = rest.replace('compromise_privacy', 'privacy').replace('enhance_privacy', 'privacy')
    rest = rest.replace('install_one_drive', 'one_drive')
    return proj + '__' + re.sub(r'_+', '_', rest).strip('_')

grupos = {}
for t in P:
    if t['project'] in PAR_PROYECTOS:
        grupos.setdefault(base_par(t['id']), []).append(t)

contraparte = {}     # id privado -> item "volver a activar"
descartados = {}     # id -> motivo
for base, items in grupos.items():
    if len(items) < 2:
        continue
    priv = [t for t in items if LADO_PRIVADO.search(t['id'].split('__', 1)[1])]
    orig = [t for t in items if t not in priv and LADO_ORIGINAL.search(t['id'].split('__', 1)[1])]
    if len(priv) == 1 and orig:
        contraparte[priv[0]['id']] = orig[0]
        for o in orig:
            descartados[o['id']] = 'Es la mitad "volver a activar" de ' + priv[0]['id'] + ' (ese interruptor la revierte).'

# Atlas: los "*_enable" de toggles y BloatyNosyAI "*_enable" sin par explícito también son reversa.
for t in P:
    tid = t['id']
    if tid in descartados or tid in contraparte:
        continue
    if t['project'] in ('Atlas', 'BloatyNosy', 'optimizer') and re.search(r'_enable$|__enable_', tid):
        descartados[tid] = 'Opción que vuelve a activar una función (es la reversa de otra opción).'
    if t['project'] == 'BloatyNosy' and re.search(r'_2$', tid):
        descartados[tid] = 'Duplicado de la versión Winpilot de BloatyNosy (la opción sin "_2" hace lo mismo).'

# ---------- normalización ----------
HIVES = {'HKEY_LOCAL_MACHINE': 'HKLM', 'HKEY_CURRENT_USER': 'HKCU', 'HKEY_USERS': 'HKU', 'HKEY_CLASSES_ROOT': 'HKCR'}

def ruta(p):
    p = (p or '').strip().strip('"').replace('/', '\\')
    for largo, corto in HIVES.items():
        if p.upper().startswith(largo):
            p = corto + p[len(largo):]
    p = re.sub(r'^(HKLM|HKCU|HKU|HKCR):?\\', r'\1\\', p, flags=re.I)
    p = re.sub(r'^HKLM\\SYSTEM\\ControlSet001\\', r'HKLM\\SYSTEM\\CurrentControlSet\\', p, flags=re.I)
    return p

SVC_START = re.compile(r'^HKLM\\SYSTEM\\CurrentControlSet\\Services\\[^\\]+$', re.I)

def corregir(acc):
    """Arreglos de datos que la prueba en Sandbox mostró necesarios."""
    # 1) En privacidad, el "Start" de un servicio nunca debe quedar en automático o manual:
    #    algunos extractores tomaron el valor de "deshacer" como el de "aplicar".
    for a in acc:
        if a['t'] == 'reg' and (a['nombre'] or '').lower() == 'start' and SVC_START.match(a['ruta']) \
                and isinstance(a['on'], int) and a['on'] in (2, 3):
            a['off'], a['on'] = a['on'], 4
    # 2) Si la opción borra una clave, no escribir valores adentro (la volverían a crear).
    borradas = [a['ruta'].lower() for a in acc if a['t'] == 'clave' and a['on'] == 'no existe']
    return [a for a in acc if not (a['t'] == 'reg' and a['ruta'].lower() in borradas)]

def tipo(t, v):
    t = (str(t or '')).lower().replace('reg_', '')
    if t in ('dword',): return 'DWord'
    if t in ('qword',): return 'QWord'
    if t in ('sz', 'string'): return 'String'
    if t in ('expand_sz', 'expandstring'): return 'ExpandString'
    if t in ('multi_sz', 'multistring'): return 'MultiString'
    if t in ('binary',): return 'Binary'
    if isinstance(v, bool): return 'DWord'
    if isinstance(v, int) or (isinstance(v, str) and re.fullmatch(r'-?\d+', v.strip())): return 'DWord'
    if isinstance(v, list): return 'MultiString'
    return 'String'

def valor(v, tp):
    if v is None: return None
    if tp in ('DWord', 'QWord'):
        if isinstance(v, bool): return int(v)
        if isinstance(v, int): return v
        s = str(v).strip()
        if re.fullmatch(r'-?\d+', s): return int(s)
        if re.fullmatch(r'0x[0-9a-fA-F]+', s): return int(s, 16)
        raise ValueError('número inválido: %r' % v)
    if tp == 'MultiString':
        if isinstance(v, list): return [str(x) for x in v]
        s = str(v)
        m = re.fullmatch(r'\[(.*)\]', s.strip(), re.S)
        if m:
            try: return [str(x) for x in json.loads(s)]
            except Exception: pass
        return [x for x in s.split('\\0') if x] if '\\0' in s else [s]
    return str(v)

SOSPECHOSO = re.compile(r'\$|\(Get-|newValue|tempInt|__PASSWORD__|%USERNAME%')
SERV = {'disabled': 4, 'manual': 3, 'automatic': 2, 'auto': 2, 'boot': 0, 'system': 1, '4': 4, '3': 3, '2': 2}

def acciones_de(t):
    acc, omit, ya = [], [], {}
    for r in t['registry']:
        p = ruta(r.get('path'))
        if not p.split('\\')[0] in ('HKLM', 'HKCU', 'HKU', 'HKCR'):
            omit.append('Registro con ruta no reconocida: ' + str(r.get('path'))); continue
        a = str(r.get('action') or '').lower()
        nombre = r.get('name')
        if nombre is None or a in ('createregistrykey', 'deleteregistrykey', 'key'):
            if nombre is None:
                debe = 'existe' if a == 'createregistrykey' else 'no existe'
                k = ('key', p.lower())
                if k not in ya:
                    ya[k] = True
                    acc.append({'t': 'clave', 'ruta': p, 'on': debe})
                continue
        if a == 'delete':
            k = ('reg', p.lower(), nombre.lower())
            if k not in ya:
                ya[k] = len(acc)
                acc.append({'t': 'reg', 'ruta': p, 'nombre': nombre, 'tipo': None, 'on': None, 'off': '?'})
            continue
        v = r.get('value')
        if v is None:
            omit.append('Valor sin dato: %s\\%s' % (p, nombre)); continue
        if isinstance(v, str) and SOSPECHOSO.search(v):
            omit.append('Valor calculado en tiempo de ejecución: %s\\%s = %s' % (p, nombre, v[:40])); continue
        tp = tipo(r.get('type'), v)
        try:
            vv = valor(v, tp)
        except ValueError as e:
            omit.append('%s\\%s: %s' % (p, nombre, e)); continue
        k = ('reg', p.lower(), (nombre or '').lower())
        if k in ya and isinstance(ya[k], int):
            prev = acc[ya[k]]
            if prev['on'] != vv and prev.get('off') == '?':
                prev['off'] = vv           # segundo valor = original (Undo)
            continue
        ya[k] = len(acc)
        orig = r.get('original')
        off = '?'
        if orig not in (None, ''):
            try: off = valor(orig, tp)
            except ValueError: off = '?'
        acc.append({'t': 'reg', 'ruta': p, 'nombre': nombre, 'tipo': tp, 'on': vv, 'off': off})
    for s in t['services']:
        st = str(s.get('startup') or '').lower()
        if st not in SERV:
            continue
        n = s['name']
        k = ('svc', n.lower())
        if k in ya:
            prev = acc[ya[k]]
            if prev['off'] == '?' and SERV[st] != prev['on']: prev['off'] = SERV[st]
            continue
        ya[k] = len(acc)
        off = SERV.get(str(s.get('original') or '').lower(), '?')
        acc.append({'t': 'servicio', 'nombre': n, 'on': SERV[st], 'off': off})
    for x in t['tasks']:
        k = ('task', x.lower())
        if k not in ya:
            ya[k] = True
            acc.append({'t': 'tarea', 'ruta': x, 'on': 'Deshabilitada'})
    for x in t['appx']:
        acc.append({'t': 'appx', 'nombre': x, 'on': 'no instalada'})
    for c in t['commands']:
        c = c.strip()
        m = re.match(r'setx\s+(\w+)\s+(\S+)(\s+/M)?', c, re.I)
        if m:
            acc.append({'t': 'reg', 'ruta': 'HKLM\\SYSTEM\\CurrentControlSet\\Control\\Session Manager\\Environment' if m[3] else 'HKCU\\Environment',
                        'nombre': m[1], 'tipo': 'String', 'on': m[2], 'off': None}); continue
        m = re.match(r'SetJsonPropertyValue\(jsonFilePath=([^,]+), propertyKey=([^,]+), powerShellValueExpression=([^,)]+)', c)
        if m:
            v = {'$true': True, '$false': False}.get(m[3].strip(), m[3].strip().strip("'\""))
            acc.append({'t': 'json', 'archivo': m[1].strip(), 'clave': m[2].strip(), 'on': v, 'off': None}); continue
        m = re.match(r'UninstallCapability\(capabilityName=([^,)]+)', c)
        if m:
            acc.append({'t': 'capacidad', 'nombre': m[1].strip(), 'on': 'no instalada'}); continue
        fn = re.match(r'([A-Za-z][\w-]*)', c)
        fn = fn[1] if fn else c[:20]
        if fn in ('Comment', 'ShowMessage', 'SetVsCodeSetting', 'SetWinGetSetting', 'RunPowerShell') and fn != 'RunPowerShell':
            continue          # comentarios, o envoltorios de un SetJsonPropertyValue que ya tomamos
        if fn in ('BlockUWPAccessViaConsentStore', 'BlockUWPAccessViaGPO', 'BlockUWPLegacyDeviceAccess', 'SetEdgePolicyViaRegistry',
                  'SetLegacyEdgePolicyViaRegistry', 'HideExplorerThisPCFolderViaClsid', 'HideExplorerThisPCFolderViaGuid',
                  'TerminateExecutableOnLaunch', 'BlockExecutablesFromRunningViaShell') and t['registry']:
            continue          # sus valores de registro ya están resueltos en "registry"
        if fn == 'RunPowerShell' and any(a['t'] == 'capacidad' for a in acc):
            continue
        omit.append('Comando no automatizado (%s): %s' % (fn, c[:90].replace('\n', ' ')))
    return acc, omit

def completar_off(acc, contra):
    """Usa los valores de la opción "volver a activar" como original."""
    if not contra:
        return
    c_acc, _ = acciones_de(contra)
    idx = {}
    for a in c_acc:
        if a['t'] == 'reg': idx[('reg', a['ruta'].lower(), (a['nombre'] or '').lower())] = a['on']
        if a['t'] == 'servicio': idx[('svc', a['nombre'].lower())] = a['on']
    for a in acc:
        if a.get('off') != '?':
            continue
        if a['t'] == 'reg':
            k = ('reg', a['ruta'].lower(), (a['nombre'] or '').lower())
            if k in idx: a['off'] = idx[k]
        elif a['t'] == 'servicio':
            k = ('svc', a['nombre'].lower())
            if k in idx: a['off'] = idx[k]

salida, omitidas = [], []
for t in P:
    if re.search(r'file_explorer_opens_to', t['id']):
        omitidas.append({'id': t['id'], 'nombre': t['name'], 'proyecto': t['project'], 'motivo': 'No es de privacidad (cambia la carpeta en la que abre el Explorador).'})
        continue
    if t['id'] in descartados:
        omitidas.append({'id': t['id'], 'nombre': t['name'], 'proyecto': t['project'], 'motivo': descartados[t['id']]})
        continue
    acc, omit = acciones_de(t)
    acc = corregir(acc)
    completar_off(acc, contraparte.get(t['id']))
    if not acc:
        omitidas.append({'id': t['id'], 'nombre': t['name'], 'proyecto': t['project'],
                         'motivo': '; '.join(omit) or 'El catálogo no tiene acciones concretas para esta opción.'})
        continue
    desc = DESC.get(t['id'], '')
    op = {
        'id': t['id'], 'nombre': t['name'], 'proyecto': t['project'], 'categoria': t.get('category') or '',
        'desc': desc,
        'irreversible': any(a['t'] in ('appx', 'capacidad') for a in acc),
        'acciones': acc, 'omitido': omit,
        'fuente': t.get('source_file') or '',
    }
    mn, mx = _build_de(t)
    if mn: op['min_build'] = mn
    if mx: op['max_build'] = mx
    salida.append(op)

# Ajustes de interfaz que el tema "privacidad" atrapó por error.
NO_PRIVACIDAD = re.compile(r'barra de tareas a la izquierda|bot[oó]n vista de tareas|men[uú] contextual cl[aá]sico|mensajes detallados al iniciar|bot[oó]n de widgets en la barra', re.I)
for o in [o for o in salida if NO_PRIVACIDAD.search(o['desc'])]:
    salida.remove(o)
    omitidas.append({'id': o['id'], 'nombre': o['nombre'], 'proyecto': o['proyecto'], 'motivo': 'No es de privacidad (ajuste de interfaz).'})

# --- Resolver conflictos entre proyectos: misma clave, valores opuestos ---
# Cuando varios proyectos escriben la MISMA clave/servicio con valores distintos, al
# activarlos todos solo uno puede ganar y el otro quedaba "sin aplicar". Acá se fija el
# valor que corresponde a MÁS privacidad, para que todos coincidan y ninguno quede afuera.
# (ruta que debe contener, nombre del valor, valor de privacidad)
PRIVACIDAD_REG = [
    ('capabilityaccessmanager\\consentstore\\location', 'Value', 'Deny'),   # bloquear ubicación
    ('policies\\microsoft\\windows\\datacollection', 'AllowTelemetry', 0),
    ('currentversion\\policies\\datacollection', 'AllowTelemetry', 0),
    ('datacollection', 'MaxTelemetryAllowed', 0),
    ('policies\\microsoft\\windows\\appcompat', 'SbEnable', 0),
    ('policies\\microsoft\\edge', 'HubsSidebarEnabled', 0),
    ('windowsai', 'DisableClickToDo', 1),
    ('backgroundaccessapplications', 'GlobalUserDisabled', 1),
    ('currentversion\\cdp', 'CdpSessionUserAuthzPolicy', 0),
    ('currentversion\\search', 'AllowSearchToUseLocation', 0),
    ('siuf\\rules', 'PeriodInNanoSeconds', 0),
    ('diagnostics\\diagtrack', 'ShowedToastAtLevel', 1),
]
PRIVACIDAD_SVC = { 'wersvc': 4 }   # servicio de informe de errores: deshabilitado
n_norm = 0
for o in salida:
    for a in o['acciones']:
        if a['t'] == 'reg' and a.get('nombre'):
            rl, nl = a['ruta'].lower(), a['nombre'].lower()
            for sub, nombre, val in PRIVACIDAD_REG:
                if sub in rl and nl == nombre.lower() and a.get('on') != val:
                    a['on'] = val; n_norm += 1
        elif a['t'] == 'servicio' and a['nombre'].lower() in PRIVACIDAD_SVC:
            val = PRIVACIDAD_SVC[a['nombre'].lower()]
            if a.get('on') != val: a['on'] = val; n_norm += 1

# --- Sacar los appx que esta versión de Windows NO deja desinstalar ---
# Devuelven 0x80070032 (no soportado): son componentes del sistema (Windows Hello,
# pantallas de configuración, teclado táctil). Dejarlos solo generaba un error al aplicar.
APPX_NO_QUITABLES = {
    'f46d4000-fd22-4db4-ac8e-4e1ddde828fe',      # "Agregar carpetas sugeridas"
    'microsoft.asynctextservice',                # teclado táctil / escritura
    'microsoft.bioenrollment',                   # Windows Hello
    'microsoft.windows.cloudexperiencehost',     # pantallas de configuración / OOBE
}
for o in list(salida):
    appx = [a for a in o['acciones'] if a['t'] == 'appx' and str(a.get('nombre', '')).lower() in APPX_NO_QUITABLES]
    if not appx:
        continue
    for a in appx:
        o['acciones'].remove(a)
        o.setdefault('omitido', []).append('Windows no permite desinstalar %s (componente del sistema).' % a['nombre'])
    if not o['acciones']:
        salida.remove(o)
        omitidas.append({'id': o['id'], 'nombre': o['nombre'], 'proyecto': o['proyecto'],
                         'motivo': 'Windows no permite desinstalar este componente del sistema (error 0x80070032).'})

print('conflictos normalizados a valor de privacidad: %d acciones' % n_norm)

sys.path.insert(0, str(here))
from agrupar import agrupar
grupos = agrupar(salida)

# ======================================================================
# Categoría: Apps preinstaladas y debloat (DESINSTALACIONES).
# Listas CURADAS: solo se ofrece quitar apps que reconocemos como bloat seguro o
# utilitario conocido. Todo lo demás (críticas del sistema, runtimes, basura de
# extracción, o apps ya cubiertas en privacidad) se descarta. Una opción por app,
# deduplicada entre proyectos. Todas irreversibles (se reinstalan desde la Store).
# ======================================================================
DEBLOAT_SEGURO = {
    # Terceros / promocionales
    'king.com.candycrushsaga','king.com.candycrushsodasaga','king.com.bubblewitch3saga',
    'facebook.facebook','facebook.instagrambeta','9e2f88e3.twitter','flipboard.flipboard',
    'spotifyab.spotifymusic','d5ea27b7.duolingo-learnlanguagesforfree','clearchannelradiodigital.iheartradio',
    'pandoramediainc.29680b314efc2','shazamentertainmentltd.shazam','adobesystemsincorporated.adobephotoshopexpress',
    '46928bounde.eclipsemanager','actiprosoftwarellc.562882feeb491','clipchamp.clipchamp',
    'microsoft.minecraftuwp','microsoft.microsoftpowerbiforwindows',
    # Microsoft no esenciales
    'microsoft.3dbuilder','microsoft.microsoft3dviewer','microsoft.print3d','windows.print3d',
    'microsoft.messaging','microsoft.commsphone','microsoft.microsoftsolitairecollection',
    'microsoft.bingfinance','microsoft.bingnews','microsoft.news','microsoft.bingsports','microsoft.bingweather',
    'microsoft.bingfoodanddrink','microsoft.binghealthandfitness','microsoft.bingtranslator','microsoft.bingtravel',
    'microsoft.zunemusic','microsoft.zunevideo','microsoft.skypeapp','microsoft.groupme10',
    'microsoft.microsoftofficehub','microsoft.office.sway','microsoft.office.lens','microsoft.office.todo.list',
    'microsoft.todos','microsoft.whiteboard','microsoft.windowsmaps','microsoft.gethelp','microsoft.getstarted',
    'microsoft.oneconnect','microsoft.windowsphone','microsoft.windowsreadinglist','microsoft.freshpaint',
    'microsoft.networkspeedtest','microsoft.wallet','microsoft.mixedreality.portal','microsoft.windowsalarms',
    'microsoft.people','microsoft.yourphone','microsoft.windows.devhome','microsoftcorporationii.quickassist',
    'microsoftcorporationii.microsoftfamily','microsoft.gamingapp','microsoft.xboxapp','microsoft.xbox.tcui',
    'microsoft.xboxgameoverlay','microsoft.xboxgamingoverlay','microsoft.powerautomatedesktop',
    'microsoft.office.onenote','microsoft.copilot','microsoft.windows.copilot','microsoft.windows.teams',
    'microsoft.outlookforwindows',
}
DEBLOAT_RIESGO = {
    'microsoft.windowscalculator','microsoft.windows.photos','microsoft.paint','microsoft.mspaint',
    'microsoft.paint3d','microsoft.windowsstore','microsoft.windowsterminal','microsoft.screensketch',
    'microsoft.microsoftstickynotes','microsoft.windowssoundrecorder','microsoft.gamingservices',
    'microsoft.heifimageextension','microsoft.hevcvideoextension','microsoft.vp9videoextensions',
    'microsoft.rawimageextension','microsoft.webpimageextension','microsoft.webmediaextensions',
    'microsoft.remotedesktop','microsoft.storepurchaseapp',
}
NOMBRE_APP = {
    'king.com.candycrushsaga':'Candy Crush Saga','king.com.candycrushsodasaga':'Candy Crush Soda Saga',
    'king.com.bubblewitch3saga':'Bubble Witch 3 Saga','9e2f88e3.twitter':'Twitter / X',
    'd5ea27b7.duolingo-learnlanguagesforfree':'Duolingo','clearchannelradiodigital.iheartradio':'iHeartRadio',
    'pandoramediainc.29680b314efc2':'Pandora','shazamentertainmentltd.shazam':'Shazam',
    'adobesystemsincorporated.adobephotoshopexpress':'Adobe Photoshop Express','46928bounde.eclipsemanager':'Eclipse Manager',
    'actiprosoftwarellc.562882feeb491':'Actipro (app promocional)','spotifyab.spotifymusic':'Spotify',
    'microsoft.microsoftpowerbiforwindows':'Power BI','microsoft.microsoft3dviewer':'Visor 3D',
    'microsoft.3dbuilder':'3D Builder','microsoft.print3d':'Print 3D','windows.print3d':'Print 3D (componente)',
    'microsoft.microsoftsolitairecollection':'Microsoft Solitaire Collection','microsoft.bingfinance':'Bing Finanzas',
    'microsoft.bingnews':'Bing Noticias','microsoft.news':'Microsoft News','microsoft.bingsports':'Bing Deportes',
    'microsoft.bingweather':'Bing Clima (El tiempo)','microsoft.bingfoodanddrink':'Bing Comida y bebida',
    'microsoft.binghealthandfitness':'Bing Salud y estado físico','microsoft.bingtranslator':'Traductor',
    'microsoft.bingtravel':'Bing Viajes','microsoft.zunemusic':'Groove Música (Zune)','microsoft.zunevideo':'Películas y TV (Zune)',
    'microsoft.skypeapp':'Skype','microsoft.groupme10':'GroupMe','microsoft.microsoftofficehub':'Office (hub)',
    'microsoft.office.sway':'Sway','microsoft.office.lens':'Office Lens','microsoft.office.todo.list':'To Do (lista)',
    'microsoft.todos':'Microsoft To Do','microsoft.whiteboard':'Whiteboard','microsoft.windowsmaps':'Mapas',
    'microsoft.gethelp':'Obtener ayuda','microsoft.getstarted':'Sugerencias (Tips)','microsoft.oneconnect':'Paga por uso móvil (OneConnect)',
    'microsoft.windowsphone':'Tu teléfono (viejo)','microsoft.windowsreadinglist':'Lista de lectura',
    'microsoft.freshpaint':'Fresh Paint','microsoft.networkspeedtest':'Network Speed Test','microsoft.wallet':'Wallet',
    'microsoft.mixedreality.portal':'Portal de Realidad Mixta','microsoft.windowsalarms':'Alarmas y reloj',
    'microsoft.people':'Contactos (People)','microsoft.yourphone':'Vincular al teléfono (Phone Link)',
    'microsoft.windows.devhome':'Dev Home','microsoftcorporationii.quickassist':'Asistencia rápida (Quick Assist)',
    'microsoftcorporationii.microsoftfamily':'Microsoft Family','microsoft.gamingapp':'Xbox (app)',
    'microsoft.xboxapp':'Xbox Console Companion','microsoft.xbox.tcui':'Xbox TCUI','microsoft.xboxgameoverlay':'Xbox Game Bar (overlay)',
    'microsoft.xboxgamingoverlay':'Xbox Game Bar','microsoft.powerautomatedesktop':'Power Automate Desktop',
    'microsoft.office.onenote':'OneNote (UWP)','microsoft.copilot':'Copilot (app)','microsoft.windows.copilot':'Copilot (componente)',
    'microsoft.windows.teams':'Teams (personal / Chat)','microsoft.outlookforwindows':'Outlook nuevo','facebook.facebook':'Facebook',
    'facebook.instagrambeta':'Instagram','flipboard.flipboard':'Flipboard','clipchamp.clipchamp':'Clipchamp','microsoft.minecraftuwp':'Minecraft',
    # riesgo
    'microsoft.windowscalculator':'Calculadora','microsoft.windows.photos':'Fotos','microsoft.paint':'Paint',
    'microsoft.mspaint':'Paint','microsoft.paint3d':'Paint 3D','microsoft.windowsstore':'Microsoft Store',
    'microsoft.windowsterminal':'Windows Terminal','microsoft.screensketch':'Recorte y anotación (Snipping)',
    'microsoft.microsoftstickynotes':'Notas rápidas (Sticky Notes)','microsoft.windowssoundrecorder':'Grabadora de voz',
    'microsoft.gamingservices':'Gaming Services (instalador de juegos Xbox)','microsoft.heifimageextension':'Extensión de imágenes HEIF',
    'microsoft.hevcvideoextension':'Extensión de video HEVC','microsoft.vp9videoextensions':'Extensión de video VP9',
    'microsoft.rawimageextension':'Extensión de imágenes RAW','microsoft.webpimageextension':'Extensión de imágenes WebP',
    'microsoft.webmediaextensions':'Extensiones multimedia web','microsoft.remotedesktop':'Escritorio remoto',
    'microsoft.storepurchaseapp':'Compras de la Store',
}
def nombre_app(ax):
    axl = ax.lower()
    if axl in NOMBRE_APP: return NOMBRE_APP[axl]
    base = ax.split('.')[-1]
    base = re.sub(r'(?<=[a-z0-9])(?=[A-Z])', ' ', base)   # camelCase -> palabras
    return base or ax

removibles = {}   # appx_lower -> {raw, proyectos, tier}
for t in [x for x in T if tema(x) == 'apps' and not es_privacidad(x)]:
    for ax in t['appx']:
        axl = ax.lower()
        tier = 'seguro' if axl in DEBLOAT_SEGURO else 'riesgo' if axl in DEBLOAT_RIESGO else None
        if not tier:
            continue
        r = removibles.setdefault(axl, {'raw': ax, 'proyectos': set(), 'tier': tier})
        r['proyectos'].add(t['project'])
SEC_DEBLOAT = 'Debloat: apps de terceros y de Microsoft no esenciales (se reinstalan)'
SEC_DEBLOAT_R = 'Debloat: apps del sistema que quizás uses (riesgo medio, se reinstalan)'
_gid = len(grupos)
for axl, info in sorted(removibles.items(), key=lambda kv: nombre_app(kv[1]['raw']).lower()):
    nom = nombre_app(info['raw'])
    oid = 'debloat__' + re.sub(r'[^a-z0-9]+', '_', axl).strip('_')
    salida.append({'id': oid, 'nombre': 'Desinstalar ' + nom, 'proyecto': 'debloat', 'categoria': 'apps',
                   'desc': 'Desinstala la app «%s». No es de privacidad; se puede volver a instalar desde la Microsoft Store.' % nom,
                   'irreversible': True, 'acciones': [{'t': 'appx', 'nombre': info['raw'], 'on': 'no instalada'}],
                   'omitido': [], 'fuente': '', 'proyectos_origen': sorted(info['proyectos'])})
    grupos.append({'id': 'g%03d' % _gid, 'seccion': (SEC_DEBLOAT_R if info['tier'] == 'riesgo' else SEC_DEBLOAT),
                   'titulo': 'Desinstalar ' + nom, 'proyectos': sorted(info['proyectos']), 'opciones': [oid]})
    _gid += 1
print('debloat: %d apps (%d seguras, %d riesgo medio)' % (len(removibles),
      sum(1 for v in removibles.values() if v['tier'] == 'seguro'), sum(1 for v in removibles.values() if v['tier'] == 'riesgo')))

# ======================================================================
# Categoría: Interfaz, Explorador y escritorio.
# Lista CURADA de interruptores conocidos y reversibles (todos de registro). Cada uno
# tiene 'on' (valor al activar) y 'off' (valor de reserva al revertir, por si no hubiera
# respaldo; normalmente el script restaura el valor real que había antes de aplicar).
# Se agrupan en secciones propias de interfaz, aparte de privacidad.
# ======================================================================
ADV_IF = r'HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'
PERS_IF = r'HKCU\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize'
HDI_NSP = r'HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\HideDesktopIcons\NewStartPanel'
HDI_CSM = r'HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\HideDesktopIcons\ClassicStartMenu'

def _r(ruta, nombre, on, off, tipo='DWord'):
    return {'t': 'reg', 'ruta': ruta, 'nombre': nombre, 'tipo': tipo, 'on': on, 'off': off}

def _icono_escritorio(clsid, on, off):
    # Mostrar/ocultar un icono del escritorio se escribe en las dos vistas del menú.
    return [_r(HDI_NSP, clsid, on, off), _r(HDI_CSM, clsid, on, off)]

INTERFAZ = [
    # ---- Barra de tareas ----
    ('Barra de tareas', 'interfaz__taskbar_izquierda', 'Alinear la barra de tareas a la izquierda',
     'Pone el menú Inicio y los iconos a la izquierda, como en Windows 10, en vez de centrados.',
     [_r(ADV_IF, 'TaskbarAl', 0, 1)]),
    ('Barra de tareas', 'interfaz__ocultar_vista_tareas', 'Ocultar el botón «Vista de tareas»',
     'Saca de la barra el botón de Vista de tareas (los escritorios virtuales siguen funcionando con Win+Tab).',
     [_r(ADV_IF, 'ShowTaskViewButton', 0, 1)]),
    ('Barra de tareas', 'interfaz__ocultar_widgets', 'Ocultar el botón de widgets',
     'Saca de la barra el botón de widgets (clima, noticias). Se aplica como directiva del equipo, porque en Windows 11 moderno el interruptor por usuario está bloqueado.',
     [_r(r'HKLM\SOFTWARE\Policies\Microsoft\Dsh', 'AllowNewsAndInterests', 0, 1)]),
    ('Barra de tareas', 'interfaz__ocultar_chat', 'Ocultar el botón de Chat (Teams)',
     'Saca de la barra el botón de Chat/Teams personal.',
     [_r(ADV_IF, 'TaskbarMn', 0, 1)]),
    ('Barra de tareas', 'interfaz__ocultar_busqueda', 'Ocultar el cuadro de búsqueda de la barra',
     'Saca el cuadro/ícono de búsqueda de la barra de tareas. La búsqueda sigue disponible desde el menú Inicio.',
     [_r(r'HKCU\Software\Microsoft\Windows\CurrentVersion\Search', 'SearchboxTaskbarMode', 0, 1)]),
    ('Barra de tareas', 'interfaz__reloj_segundos', 'Mostrar los segundos en el reloj',
     'Agrega los segundos al reloj de la barra de tareas. Consume un poco más de batería/CPU.',
     [_r(ADV_IF, 'ShowSecondsInSystemClock', 1, 0)]),
    ('Barra de tareas', 'interfaz__no_combinar', 'No combinar botones y mostrar etiquetas',
     'Muestra cada ventana como un botón separado con su texto, en vez de agruparlas (Windows 11 23H2 o posterior).',
     [_r(ADV_IF, 'TaskbarGlomLevel', 2, 0)]),
    ('Barra de tareas', 'interfaz__finalizar_tarea', 'Agregar «Finalizar tarea» al clic derecho de la barra',
     'Permite cerrar a la fuerza una app desde el clic derecho en su botón de la barra, sin abrir el Administrador de tareas.',
     [_r(ADV_IF + r'\TaskbarDeveloperSettings', 'TaskbarEndTask', 1, 0)]),
    # ---- Menú Inicio ----
    ('Menú Inicio', 'interfaz__inicio_mas_anclados', 'Menú Inicio con más espacio para anclados',
     'Cambia el diseño del menú Inicio para mostrar más apps ancladas y menos recomendaciones.',
     [_r(ADV_IF, 'Start_Layout', 1, 0)]),
    # ---- Explorador de archivos ----
    ('Explorador de archivos', 'interfaz__abrir_este_equipo', 'Abrir el Explorador en «Este equipo»',
     'Hace que el Explorador abra en «Este equipo» (los discos) en vez de en «Inicio»/«Acceso rápido».',
     [_r(ADV_IF, 'LaunchTo', 1, 2)]),
    ('Explorador de archivos', 'interfaz__proceso_separado', 'Abrir cada ventana en un proceso separado',
     'Cada ventana del Explorador corre en su propio proceso: si una se cuelga, no arrastra a las demás. Usa un poco más de memoria.',
     [_r(ADV_IF, 'SeparateProcess', 1, 0)]),
    ('Explorador de archivos', 'interfaz__panel_todas_carpetas', 'Mostrar todas las carpetas en el panel izquierdo',
     'Muestra en el panel de navegación todas las carpetas (incluidas Papelera, Panel de control, carpeta del usuario).',
     [_r(ADV_IF, 'NavPaneShowAllFolders', 1, 0)]),
    ('Explorador de archivos', 'interfaz__ruta_completa_titulo', 'Mostrar la ruta completa en la barra de título',
     'Muestra la ruta completa de la carpeta en la barra de título del Explorador, en vez de solo el nombre.',
     [_r(r'HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\CabinetState', 'FullPath', 1, 0)]),
    ('Explorador de archivos', 'interfaz__casillas_seleccion', 'Casillas para seleccionar archivos',
     'Muestra una casilla al pasar el mouse sobre cada archivo o carpeta, para seleccionarlos sin usar Ctrl.',
     [_r(ADV_IF, 'AutoCheckSelect', 1, 0)]),
    ('Explorador de archivos', 'interfaz__vista_compacta', 'Vista compacta (filas más juntas)',
     'Junta las filas del Explorador, como en Windows 10, para ver más archivos de un vistazo.',
     [_r(ADV_IF, 'UseCompactMode', 1, 0)]),
    ('Explorador de archivos', 'interfaz__sin_sufijo_acceso_directo', 'Quitar el sufijo « - Acceso directo»',
     'Los accesos directos nuevos se crean sin el texto « - Acceso directo» al final del nombre.',
     [_r(r'HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer', 'link', '00 00 00 00', '1e 00 00 00', 'Binary')]),
    # ---- Escritorio e iconos ----
    ('Escritorio e iconos', 'interfaz__ocultar_iconos_escritorio', 'Ocultar todos los iconos del escritorio',
     'Esconde todos los iconos del escritorio (siguen estando, solo no se muestran). Útil para capturas o presentaciones.',
     [_r(ADV_IF, 'HideIcons', 1, 0)]),
    ('Escritorio e iconos', 'interfaz__mostrar_este_equipo', 'Mostrar «Este equipo» en el escritorio',
     'Agrega el icono «Este equipo» al escritorio.',
     _icono_escritorio('{20D04FE0-3AEA-1069-A2D8-08002B30309D}', 0, 1)),
    ('Escritorio e iconos', 'interfaz__mostrar_carpeta_usuario', 'Mostrar la carpeta del usuario en el escritorio',
     'Agrega el icono de tu carpeta personal al escritorio.',
     _icono_escritorio('{59031a47-3f72-44a7-89c5-5595fe6b30ee}', 0, 1)),
    ('Escritorio e iconos', 'interfaz__mostrar_red', 'Mostrar «Red» en el escritorio',
     'Agrega el icono «Red» al escritorio.',
     _icono_escritorio('{F02C1A0D-BE21-4350-88B0-7367FC96EF3C}', 0, 1)),
    ('Escritorio e iconos', 'interfaz__mostrar_panel_control', 'Mostrar «Panel de control» en el escritorio',
     'Agrega el icono del Panel de control al escritorio.',
     _icono_escritorio('{5399E694-6CE5-4D6C-8FCE-1D8870FDCBA0}', 0, 1)),
    ('Escritorio e iconos', 'interfaz__ocultar_papelera', 'Ocultar la Papelera del escritorio',
     'Esconde el icono de la Papelera de reciclaje del escritorio.',
     _icono_escritorio('{645FF040-5081-101B-9F08-00AA002F954E}', 1, 0)),
    # ---- Apariencia y efectos ----
    ('Apariencia y efectos', 'interfaz__modo_oscuro', 'Modo oscuro',
     'Activa el tema oscuro en Windows y en las apps.',
     [_r(PERS_IF, 'AppsUseLightTheme', 0, 1), _r(PERS_IF, 'SystemUsesLightTheme', 0, 1)]),
    ('Apariencia y efectos', 'interfaz__sin_transparencias', 'Desactivar transparencias',
     'Quita los efectos de transparencia de la barra, el menú Inicio y las ventanas. Un poco más de rendimiento.',
     [_r(PERS_IF, 'EnableTransparency', 0, 1)]),
    ('Apariencia y efectos', 'interfaz__acento_barras_titulo', 'Color de acento en barras de título y bordes',
     'Pinta las barras de título y los bordes de las ventanas con tu color de acento.',
     [_r(r'HKCU\Software\Microsoft\Windows\DWM', 'ColorPrevalence', 1, 0)]),
    ('Apariencia y efectos', 'interfaz__sin_anim_barra', 'Desactivar animaciones de la barra de tareas',
     'Quita las animaciones de la barra de tareas. Se siente más instantánea.',
     [_r(ADV_IF, 'TaskbarAnimations', 0, 1)]),
    ('Apariencia y efectos', 'interfaz__sin_anim_ventanas', 'Desactivar animaciones al minimizar/maximizar',
     'Quita la animación de las ventanas al minimizar y maximizar.',
     [_r(r'HKCU\Control Panel\Desktop\WindowMetrics', 'MinAnimate', '0', '1', 'String')]),
    # ---- Mouse y teclado ----
    ('Mouse y teclado', 'interfaz__sin_aceleracion_mouse', 'Desactivar la aceleración del mouse',
     'Apaga la "precisión mejorada del puntero": el cursor se mueve 1:1 con el mouse, útil para juegos y diseño.',
     [_r(r'HKCU\Control Panel\Mouse', 'MouseSpeed', '0', '1', 'String'),
      _r(r'HKCU\Control Panel\Mouse', 'MouseThreshold1', '0', '6', 'String'),
      _r(r'HKCU\Control Panel\Mouse', 'MouseThreshold2', '0', '10', 'String')]),
    ('Mouse y teclado', 'interfaz__bloqnum_inicio', 'Activar Bloq Num al iniciar sesión',
     'Deja el teclado numérico (Bloq Num) encendido al prender la computadora.',
     [_r(r'HKCU\Control Panel\Keyboard', 'InitialKeyboardIndicators', '2', '2147483648', 'String')]),
    ('Mouse y teclado', 'interfaz__sin_teclas_especiales', 'Desactivar el aviso de Teclas especiales (Shift ×5)',
     'Evita que aparezca el cartel de "Teclas especiales" al apretar Shift cinco veces.',
     [_r(r'HKCU\Control Panel\Accessibility\StickyKeys', 'Flags', '506', '510', 'String')]),
    ('Mouse y teclado', 'interfaz__sin_teclas_filtro', 'Desactivar el aviso de Teclas de filtro',
     'Evita que aparezca el cartel de "Teclas de filtro" al mantener Shift derecho apretado.',
     [_r(r'HKCU\Control Panel\Accessibility\Keyboard Response', 'Flags', '122', '126', 'String')]),
]
SEC_IF_ORDEN = ['Barra de tareas', 'Menú Inicio', 'Explorador de archivos',
                'Escritorio e iconos', 'Apariencia y efectos', 'Mouse y teclado']
_if_por_sec = {}
for sec, oid, nom, desc, acc in INTERFAZ:
    _if_por_sec.setdefault(sec, []).append((oid, nom, desc, acc))
for sec in SEC_IF_ORDEN:
    for oid, nom, desc, acc in _if_por_sec.get(sec, []):
        salida.append({'id': oid, 'nombre': nom, 'proyecto': 'interfaz', 'categoria': 'interfaz',
                       'desc': desc, 'irreversible': False, 'acciones': acc, 'omitido': [], 'fuente': ''})
        grupos.append({'id': 'g%03d' % len(grupos), 'seccion': sec, 'titulo': nom,
                       'proyectos': ['interfaz'], 'opciones': [oid]})
print('interfaz: %d opciones en %d secciones' % (len(INTERFAZ), len(SEC_IF_ORDEN)))

# ======================================================================
# Categoría: Rendimiento y gaming.
# Lista CURADA de interruptores conocidos y reversibles (registro y servicios). Se evitan
# los comandos powercfg/bcdedit y los hacks oscuros de un solo proyecto. Cada acción tiene
# 'on' (al activar) y 'off' (reserva al revertir; el script restaura el valor real respaldado).
# ======================================================================
MMPROF = r'HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile'
RENDIMIENTO = [
    # ---- Juegos (gaming) ----
    ('Juegos (gaming)', 'rend__modo_juego', 'Activar el Modo de juego de Windows',
     'Prioriza los recursos para el juego en primer plano y pausa tareas de fondo mientras jugás.',
     [_r(r'HKCU\Software\Microsoft\GameBar', 'AutoGameModeEnabled', 1, 0),
      _r(r'HKCU\Software\Microsoft\GameBar', 'AllowAutoGameMode', 1, 0)]),
    ('Juegos (gaming)', 'rend__sin_game_dvr', 'Desactivar la grabación en segundo plano (Game DVR)',
     'Apaga la captura en segundo plano de la Xbox Game Bar, que consume CPU/GPU mientras jugás o trabajás. No afecta las grabaciones manuales.',
     [_r(r'HKCU\System\GameConfigStore', 'GameDVR_Enabled', 0, 1),
      _r(r'HKCU\Software\Microsoft\Windows\CurrentVersion\GameDVR', 'AppCaptureEnabled', 0, 1),
      _r(r'HKLM\SOFTWARE\Policies\Microsoft\Windows\GameDVR', 'AllowGameDVR', 0, 1)]),
    ('Juegos (gaming)', 'rend__gpu_scheduling', 'Programación de GPU acelerada por hardware (HAGS)',
     'Activa la planificación de la GPU por hardware: puede reducir la latencia en juegos. Requiere GPU y driver compatibles, y reiniciar.',
     [_r(r'HKLM\SYSTEM\CurrentControlSet\Control\GraphicsDrivers', 'HwSchMode', 2, 1)]),
    ('Juegos (gaming)', 'rend__prioridad_juegos', 'Prioridad alta para los juegos (perfil multimedia)',
     'Sube la prioridad del perfil de juegos del sistema, para que el juego en primer plano reciba más CPU/GPU.',
     [_r(MMPROF + r'\Tasks\Games', 'Priority', 6, 2),
      _r(MMPROF + r'\Tasks\Games', 'Scheduling Category', 'High', 'Medium', 'String'),
      _r(MMPROF + r'\Tasks\Games', 'SFIO Priority', 'High', 'Normal', 'String')]),
    ('Juegos (gaming)', 'rend__responsiveness', 'Reservar menos CPU para tareas de fondo',
     'Baja la CPU que el sistema reserva para tareas de fondo (SystemResponsiveness 10 en vez de 20), dejando más para lo que estás usando.',
     [_r(MMPROF, 'SystemResponsiveness', 10, 20)]),
    # ---- Energía y arranque ----
    ('Energía y arranque', 'rend__power_throttling_off', 'Desactivar la limitación de energía (Power Throttling)',
     'Evita que Windows baje la frecuencia de la CPU en apps en segundo plano. Más rendimiento, un poco más de consumo (mejor en equipos de escritorio).',
     [_r(r'HKLM\SYSTEM\CurrentControlSet\Control\Power\PowerThrottling', 'PowerThrottlingOff', 1, 0)]),
    ('Energía y arranque', 'rend__sin_inicio_rapido', 'Desactivar el Inicio rápido (Fast Startup)',
     'Apaga el Inicio rápido: el apagado es un apagado real (no una hibernación parcial). Evita problemas con doble arranque, drivers y actualizaciones. El arranque puede tardar un poco más.',
     [_r(r'HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Power', 'HiberbootEnabled', 0, 1)]),
    ('Energía y arranque', 'rend__mostrar_hibernar', 'Mostrar «Hibernar» en el menú de apagado',
     'Agrega la opción Hibernar al menú de Inicio > Apagar.',
     [_r(r'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\FlyoutMenuSettings', 'ShowHibernateOption', 1, 0)]),
    # ---- Memoria y servicios ----
    ('Memoria y servicios', 'rend__sysmain_off', 'Desactivar SysMain (Superfetch)',
     'Apaga SysMain, que precarga apps en memoria. En discos lentos (HDD) puede causar uso constante de disco; en SSD aporta poco. Reversible.',
     [{'t': 'servicio', 'nombre': 'SysMain', 'on': 4, 'off': 2}]),
    ('Memoria y servicios', 'rend__busqueda_index_off', 'Desactivar la indización de búsqueda (WSearch)',
     'Apaga el servicio de indización de Windows Search. Ahorra disco y CPU; a cambio, la búsqueda en el Explorador es más lenta. Reversible.',
     [{'t': 'servicio', 'nombre': 'WSearch', 'on': 4, 'off': 2}]),
    # ---- Capacidad de respuesta ----
    ('Capacidad de respuesta', 'rend__efectos_rendimiento', 'Efectos visuales: ajustar para el mejor rendimiento',
     'Pone la opción de rendimiento del sistema en "ajustar para obtener el mejor rendimiento" (menos sombras y efectos). Más fluidez en equipos modestos.',
     [_r(r'HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects', 'VisualFXSetting', 2, 0)]),
    ('Capacidad de respuesta', 'rend__menus_rapidos', 'Menús más rápidos (sin retraso)',
     'Quita el retraso al abrir menús. Se sienten instantáneos.',
     [_r(r'HKCU\Control Panel\Desktop', 'MenuShowDelay', '0', '400', 'String')]),
    ('Capacidad de respuesta', 'rend__cerrar_servicios_rapido', 'Cerrar los servicios más rápido al apagar',
     'Reduce el tiempo que Windows espera a que un servicio se cierre al apagar (2 s en vez de 5 s).',
     [_r(r'HKLM\SYSTEM\CurrentControlSet\Control', 'WaitToKillServiceTimeout', '2000', '5000', 'String')]),
    ('Capacidad de respuesta', 'rend__sin_retraso_inicio', 'Sin retraso para las apps de inicio',
     'Quita el retraso que Windows agrega a las apps que arrancan con la sesión.',
     [_r(r'HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Serialize', 'StartupDelayInMSec', 0, None)]),
    ('Capacidad de respuesta', 'rend__cerrar_apps_colgadas', 'Cerrar apps que no responden al apagar',
     'Al apagar, Windows cierra automáticamente las apps que no responden en vez de esperar y mostrar un aviso.',
     [_r(r'HKCU\Control Panel\Desktop', 'AutoEndTasks', '1', '0', 'String')]),
]
SEC_REND_ORDEN = ['Juegos (gaming)', 'Energía y arranque', 'Memoria y servicios', 'Capacidad de respuesta']
_rend_por_sec = {}
for sec, oid, nom, desc, acc in RENDIMIENTO:
    _rend_por_sec.setdefault(sec, []).append((oid, nom, desc, acc))
for sec in SEC_REND_ORDEN:
    for oid, nom, desc, acc in _rend_por_sec.get(sec, []):
        salida.append({'id': oid, 'nombre': nom, 'proyecto': 'rendimiento', 'categoria': 'rendimiento',
                       'desc': desc, 'irreversible': False, 'acciones': acc, 'omitido': [], 'fuente': ''})
        grupos.append({'id': 'g%03d' % len(grupos), 'seccion': sec, 'titulo': nom,
                       'proyectos': ['rendimiento'], 'opciones': [oid]})
print('rendimiento: %d opciones en %d secciones' % (len(RENDIMIENTO), len(SEC_REND_ORDEN)))

# ======================================================================
# Categoría: Red.
# Lista CURADA de interruptores reversibles (registro, servicio y una característica).
# El tema "red" del catálogo es en su mayoría bloqueos del archivo hosts (una sola vez,
# no son interruptores), duplicados de privacidad, o cambios que rompen el indicador de
# conexión; acá solo van los que tienen sentido como interruptor reversible.
# ======================================================================
RED = [
    # ---- Protocolos y servicios de red ----
    ('Protocolos y servicios de red', 'red__preferir_ipv4', 'Preferir IPv4 sobre IPv6',
     'Hace que Windows use IPv4 antes que IPv6 cuando ambos están disponibles (no desactiva IPv6). Puede resolver lentitud o problemas de conexión en algunas redes/VPN. Requiere reiniciar.',
     [_r(r'HKLM\SYSTEM\CurrentControlSet\Services\Tcpip6\Parameters', 'DisabledComponents', 32, 0)]),
    ('Protocolos y servicios de red', 'red__sin_llmnr', 'Desactivar LLMNR',
     'Apaga la resolución de nombres multicast (LLMNR) en la red local. Reduce una vía de robo de credenciales en redes públicas; las resoluciones normales por DNS siguen funcionando.',
     [_r(r'HKLM\SOFTWARE\Policies\Microsoft\Windows NT\DNSClient', 'EnableMulticast', 0, 1)]),
    ('Protocolos y servicios de red', 'red__sin_wmp_sharing', 'Desactivar el uso compartido de Windows Media Player',
     'Apaga el servicio WMPNetworkSvc, que comparte la biblioteca de Media Player en la red. Si no transmitís multimedia a otros equipos, no hace falta. Reversible.',
     [{'t': 'servicio', 'nombre': 'WMPNetworkSvc', 'on': 4, 'off': 2}]),
    ('Protocolos y servicios de red', 'red__cliente_nfs', 'Activar el cliente de NFS (Network File System)',
     'Activa el cliente de NFS para montar carpetas compartidas de servidores Linux/Unix. Útil para desarrollo. Requiere reiniciar.',
     [{'t': 'feature', 'nombre': 'ServicesForNFS-ClientOnly', 'on': 'Enabled', 'off': 'Disabled'}]),
    # ---- Rendimiento de red ----
    ('Rendimiento de red', 'red__sin_network_throttling', 'Desactivar la limitación de red (Network Throttling)',
     'Quita el límite que Windows pone al tráfico de red de las apps multimedia. Puede mejorar la latencia en juegos y streaming en equipos con buena red.',
     [_r(MMPROF, 'NetworkThrottlingIndex', 0xffffffff, 10)]),
    ('Rendimiento de red', 'red__liberar_qos', 'Liberar el ancho de banda reservado por QoS',
     'Pone en 0 el ancho de banda que Windows reserva para QoS (por defecto hasta 20%). En la práctica casi siempre es inocuo y deja todo el ancho disponible para las apps.',
     [_r(r'HKLM\SOFTWARE\Policies\Microsoft\Windows\Psched', 'NonBestEffortLimit', 0, None)]),
]
SEC_RED_ORDEN = ['Protocolos y servicios de red', 'Rendimiento de red']
_red_por_sec = {}
for sec, oid, nom, desc, acc in RED:
    _red_por_sec.setdefault(sec, []).append((oid, nom, desc, acc))
for sec in SEC_RED_ORDEN:
    for oid, nom, desc, acc in _red_por_sec.get(sec, []):
        salida.append({'id': oid, 'nombre': nom, 'proyecto': 'red', 'categoria': 'red',
                       'desc': desc, 'irreversible': False, 'acciones': acc, 'omitido': [], 'fuente': ''})
        grupos.append({'id': 'g%03d' % len(grupos), 'seccion': sec, 'titulo': nom,
                       'proyectos': ['red'], 'opciones': [oid]})
print('red: %d opciones en %d secciones' % (len(RED), len(SEC_RED_ORDEN)))

# ======================================================================
# Categoría: Windows Update.
# Lista CURADA de interruptores reversibles para TOMAR CONTROL del update sin romperlo.
# Se evita a propósito apagar los servicios wuauserv/UsoSvc/WaaSMedicSvc (se auto-reparan y
# dejan el equipo sin parches de seguridad), las firmas de Defender (son de "Seguridad"),
# los actualizadores de terceros y los hacks de fechas de pausa.
# ======================================================================
POLWU = r'HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'
UPDATE = [
    # ---- Actualizaciones de Windows ----
    ('Actualizaciones de Windows', 'upd__avisar_antes', 'Avisar antes de descargar e instalar actualizaciones',
     'Windows deja de descargar e instalar solo: te avisa y vos decidís cuándo. Las actualizaciones siguen llegando, no se desactivan.',
     [_r(POLWU + r'\AU', 'NoAutoUpdate', 0, None), _r(POLWU + r'\AU', 'AUOptions', 2, None)]),
    ('Actualizaciones de Windows', 'upd__no_reinicio_auto', 'No reiniciar automáticamente con la sesión iniciada',
     'Evita que Windows reinicie solo para terminar una actualización mientras estás usando el equipo.',
     [_r(POLWU + r'\AU', 'NoAutoRebootWithLoggedOnUsers', 1, None)]),
    ('Actualizaciones de Windows', 'upd__excluir_drivers', 'No incluir drivers en Windows Update',
     'Windows Update deja de ofrecer e instalar controladores: los seguís actualizando vos o el fabricante. Las actualizaciones de calidad y seguridad siguen igual.',
     [_r(POLWU, 'ExcludeWUDriversInQualityUpdate', 1, 0)]),
    ('Actualizaciones de Windows', 'upd__no_upgrade_version', 'No actualizar a una nueva versión de Windows',
     'Bloquea el salto a una versión nueva de Windows (por ejemplo el próximo "feature update" o de Windows 10 a 11). Seguís recibiendo parches de seguridad de tu versión actual.',
     [_r(POLWU, 'DisableOSUpgrade', 1, None),
      _r(r'HKLM\SOFTWARE\Policies\Microsoft\WindowsStore', 'DisableOSUpgrade', 1, None)]),
    ('Actualizaciones de Windows', 'upd__sin_builds_preview', 'No recibir compilaciones preview (Insider)',
     'Impide que el equipo reciba compilaciones de prueba del programa Windows Insider.',
     [_r(r'HKLM\SOFTWARE\Policies\Microsoft\Windows\PreviewBuilds', 'AllowBuildPreview', 0, 1)]),
    ('Actualizaciones de Windows', 'upd__sin_almacen_reservado', 'Desactivar el almacenamiento reservado para actualizaciones',
     'Libera los ~7 GB que Windows aparta para las actualizaciones. Si el disco queda muy justo, la próxima actualización grande puede pedir espacio temporal.',
     [_r(r'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\ReserveManager', 'ShippedWithReserves', 0, 1)]),
    # ---- Delivery Optimization y Store ----
    ('Delivery Optimization y Store', 'upd__sin_p2p', 'No compartir actualizaciones con otras PC (P2P)',
     'Apaga la descarga/subida de actualizaciones entre equipos (Delivery Optimization en modo P2P). Las actualizaciones se bajan directo de Microsoft.',
     [_r(r'HKLM\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization', 'DODownloadMode', 0, 1)]),
    ('Delivery Optimization y Store', 'upd__store_sin_autoupdate', 'No actualizar las apps de la Store automáticamente',
     'Las apps de la Microsoft Store dejan de actualizarse solas; podés actualizarlas a mano desde la Store cuando quieras.',
     [_r(r'HKLM\SOFTWARE\Policies\Microsoft\WindowsStore', 'AutoDownload', 2, 4)]),
]
SEC_UPD_ORDEN = ['Actualizaciones de Windows', 'Delivery Optimization y Store']
_upd_por_sec = {}
for sec, oid, nom, desc, acc in UPDATE:
    _upd_por_sec.setdefault(sec, []).append((oid, nom, desc, acc))
for sec in SEC_UPD_ORDEN:
    for oid, nom, desc, acc in _upd_por_sec.get(sec, []):
        salida.append({'id': oid, 'nombre': nom, 'proyecto': 'update', 'categoria': 'update',
                       'desc': desc, 'irreversible': False, 'acciones': acc, 'omitido': [], 'fuente': ''})
        grupos.append({'id': 'g%03d' % len(grupos), 'seccion': sec, 'titulo': nom,
                       'proyectos': ['update'], 'opciones': [oid]})
print('update: %d opciones en %d secciones' % (len(UPDATE), len(SEC_UPD_ORDEN)))

# ======================================================================
# Categoría: Servicios y tareas.
# Lista CURADA de servicios conocidos y reversibles que mucha gente apaga si no los usa.
# Se evitan a propósito los mega-paquetes de Atlas/playbook (apagan decenas de servicios,
# incluidos drivers de arranque como BTHPORT/rdbss/srv2, que pueden impedir que Windows
# arranque) y los paquetes de configuración sin servicios concretos.
# Cada servicio: on=4 (deshabilitado), off=valor por defecto (el script igual respalda el real).
# ======================================================================
def _svc(nombre, off):
    return {'t': 'servicio', 'nombre': nombre, 'on': 4, 'off': off}

SERVICIOS = [
    ('Servicios opcionales (apagá los que no uses)', 'serv__spooler_off', 'Desactivar la cola de impresión (Print Spooler)',
     'Apaga el servicio de impresión. Si no imprimís, ahorra recursos y cierra una vía de ataque conocida (PrintNightmare). No vas a poder imprimir hasta reactivarlo.',
     [_svc('Spooler', 2)]),
    ('Servicios opcionales (apagá los que no uses)', 'serv__fax_off', 'Desactivar el servicio de Fax',
     'Apaga el servicio de Fax, que casi nadie usa.',
     [_svc('Fax', 3)]),
    ('Servicios opcionales (apagá los que no uses)', 'serv__bluetooth_off', 'Desactivar Bluetooth',
     'Apaga los servicios de Bluetooth (soporte, audio y gateway). Útil en equipos de escritorio sin Bluetooth. Si usás mouse/teclado/auriculares Bluetooth, no lo actives.',
     [_svc('bthserv', 3), _svc('BTAGService', 3), _svc('BthAvctpSvc', 3)]),
    ('Servicios opcionales (apagá los que no uses)', 'serv__sensores_off', 'Desactivar los servicios de sensores',
     'Apaga los servicios de sensores (brillo automático, orientación, ubicación por sensor). Útil en equipos de escritorio que no tienen sensores.',
     [_svc('SensorService', 3), _svc('SensrSvc', 3)]),
    ('Servicios opcionales (apagá los que no uses)', 'serv__pca_off', 'Desactivar el Asistente de compatibilidad de programas',
     'Apaga PcaSvc, que detecta programas viejos con problemas de compatibilidad. Apagarlo reduce procesos de fondo; dejás de ver el asistente cuando una app vieja falla.',
     [_svc('PcaSvc', 3)]),
    ('Servicios opcionales (apagá los que no uses)', 'serv__smb_server_off', 'Desactivar el servidor SMB (compartir carpetas e impresoras)',
     'Apaga LanmanServer: tu equipo deja de compartir carpetas e impresoras en la red (hardening). Seguís pudiendo abrir carpetas compartidas de otros equipos (eso es el cliente, no se toca).',
     [_svc('LanmanServer', 2)]),
]
SEC_SERV = 'Servicios opcionales (apagá los que no uses)'
for sec, oid, nom, desc, acc in SERVICIOS:
    salida.append({'id': oid, 'nombre': nom, 'proyecto': 'servicios', 'categoria': 'servicios',
                   'desc': desc, 'irreversible': False, 'acciones': acc, 'omitido': [], 'fuente': ''})
    grupos.append({'id': 'g%03d' % len(grupos), 'seccion': sec, 'titulo': nom,
                   'proyectos': ['servicios'], 'opciones': [oid]})
print('servicios: %d opciones en 1 sección' % len(SERVICIOS))

# ======================================================================
# Categoría: Seguridad y Defender — SOLO ENDURECER y QUITAR OBSOLETOS.
# Regla de esta sección: nada que baje la seguridad. No se incluye NADA que apague o
# debilite Defender, SmartScreen, el Firewall, VBS/Core Isolation ni UAC (el catálogo
# trae decenas de esas; quedan todas excluidas a propósito). Solo van opciones que
# endurecen el sistema o quitan componentes/protocolos obsoletos e inseguros. Todas
# reversibles (el script respalda y restaura el valor real).
# ======================================================================
SCHANNEL = r'HKLM\SYSTEM\CurrentControlSet\Control\SecurityProviders\SCHANNEL'
LSA = r'HKLM\SYSTEM\CurrentControlSet\Control\Lsa'

def _tls_viejo():
    acc = []
    for proto in ('SSL 2.0', 'SSL 3.0', 'TLS 1.0', 'TLS 1.1', 'DTLS 1.0'):
        for lado in ('Server', 'Client'):
            base = '%s\\Protocols\\%s\\%s' % (SCHANNEL, proto, lado)
            acc.append(_r(base, 'Enabled', 0, 1))
            acc.append(_r(base, 'DisabledByDefault', 1, 0))
    return acc

def _cifrados_viejos():
    nombres = ['RC4 128/128', 'RC4 64/128', 'RC4 56/128', 'RC4 40/128',
               'Triple DES 168', 'DES 56/56', 'RC2 128/128', 'RC2 56/128', 'RC2 40/128', 'NULL']
    return [_r('%s\\Ciphers\\%s' % (SCHANNEL, n), 'Enabled', 0, None) for n in nombres]

def _feat(nombre):
    return {'t': 'feature', 'nombre': nombre, 'on': 'Disabled', 'off': 'Enabled'}

SEGURIDAD = [
    # ---- Cifrados y protocolos TLS/SSL ----
    ('Cifrados y protocolos TLS/SSL', 'seg__sin_tls_viejo', 'Desactivar protocolos TLS/SSL obsoletos',
     'Apaga SSL 2.0, SSL 3.0, TLS 1.0, TLS 1.1 y DTLS 1.0 (todos rotos o en desuso). El tráfico seguro usa TLS 1.2/1.3. Aplicaciones o sitios muy viejos que solo hablen TLS 1.0/1.1 pueden dejar de conectar.',
     _tls_viejo()),
    ('Cifrados y protocolos TLS/SSL', 'seg__sin_cifrados_viejos', 'Desactivar cifrados obsoletos (RC4, DES, 3DES, RC2, NULL)',
     'Desactiva algoritmos de cifrado débiles o rotos en SCHANNEL. Endurece las conexiones TLS/SSL del sistema.',
     _cifrados_viejos()),
    # ---- Red e inicio de sesión ----
    ('Red e inicio de sesión', 'seg__sin_smbv1', 'Desactivar SMBv1 (protocolo obsoleto e inseguro)',
     'Quita el protocolo SMBv1, de hace décadas y vector de ransomware como WannaCry. El acceso moderno a carpetas compartidas usa SMBv2/3 y no se ve afectado. Requiere reiniciar.',
     [_feat('SMB1Protocol'),
      _r(r'HKLM\SYSTEM\CurrentControlSet\Services\LanmanServer\Parameters', 'SMB1', 0, 1)]),
    ('Red e inicio de sesión', 'seg__sin_lm_hash', 'No guardar los hashes LM de contraseñas',
     'Impide que Windows almacene el hash LM (débil) de tus contraseñas. Hardening clásico y sin efectos secundarios en equipos modernos.',
     [_r(LSA, 'NoLMHash', 1, 0)]),
    ('Red e inicio de sesión', 'seg__solo_ntlmv2', 'Usar solo NTLMv2 (rechazar LM y NTLMv1)',
     'Obliga a usar NTLMv2 y rechaza los esquemas LM/NTLMv1 antiguos. Más seguro contra ataques de red; dispositivos o NAS muy viejos que solo hablen NTLMv1 pueden dejar de autenticar.',
     [_r(LSA, 'LmCompatibilityLevel', 5, 3)]),
    ('Red e inicio de sesión', 'seg__sin_winrm_basic', 'Desactivar la autenticación básica en WinRM',
     'Impide la autenticación básica (usuario y contraseña en claro) en la administración remota de Windows (WinRM).',
     [_r(r'HKLM\SOFTWARE\Policies\Microsoft\Windows\WinRM\Client', 'AllowBasic', 0, 1)]),
    ('Red e inicio de sesión', 'seg__sin_remote_assistance', 'Desactivar la Asistencia remota de Windows',
     'Apaga la Asistencia remota entrante (invitar a alguien a controlar tu equipo). Reduce la superficie de ataque si no la usás. No afecta al Escritorio remoto ni a otras herramientas.',
     [_r(r'HKLM\SYSTEM\CurrentControlSet\Control\Remote Assistance', 'fAllowToGetHelp', 0, 1),
      _r(r'HKLM\SYSTEM\CurrentControlSet\Control\Remote Assistance', 'fAllowFullControl', 0, 1)]),
    # ---- Acceso anónimo y credenciales ----
    ('Acceso anónimo y credenciales', 'seg__restringir_anonimo', 'Restringir el acceso anónimo (SAM, shares, named pipes)',
     'Impide que usuarios anónimos (sin autenticar) enumeren cuentas, recursos compartidos y canalizaciones de tu equipo por la red. Hardening estándar en equipos personales.',
     [_r(LSA, 'RestrictAnonymous', 1, 0), _r(LSA, 'RestrictAnonymousSAM', 1, 0),
      _r(r'HKLM\SYSTEM\CurrentControlSet\Services\LanmanServer\Parameters', 'RestrictNullSessAccess', 1, 1)]),
    ('Acceso anónimo y credenciales', 'seg__lsass_ppl', 'Proteger LSASS contra robo de credenciales (RunAsPPL)',
     'Hace que LSASS (el proceso que guarda las credenciales) corra como proceso protegido, dificultando herramientas de robo de contraseñas como Mimikatz. Requiere reiniciar; en casos raros puede impedir cargar drivers o utilidades que se inyectan en LSASS.',
     [_r(LSA, 'RunAsPPL', 2, 0), _r(LSA, 'RunAsPPLBoot', 2, 0)]),
    # ---- Mitigaciones y endurecimiento ----
    ('Mitigaciones y endurecimiento', 'seg__sin_autorun', 'Desactivar la reproducción/ejecución automática (AutoPlay/AutoRun)',
     'Impide que Windows ejecute algo automáticamente al conectar un USB, CD o unidad de red. Cierra una vía clásica de infección por pendrives.',
     [_r(r'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer', 'NoDriveTypeAutoRun', 255, None),
      _r(r'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer', 'NoAutorun', 1, None),
      _r(r'HKLM\SOFTWARE\Policies\Microsoft\Windows\Explorer', 'NoAutoplayfornonVolume', 1, None)]),
    ('Mitigaciones y endurecimiento', 'seg__sehop', 'Activar SEHOP (protección contra exploits)',
     'Activa la protección contra sobrescritura del manejador de excepciones estructurado (SEHOP), que bloquea una técnica común de explotación.',
     [_r(r'HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\kernel', 'DisableExceptionChainValidation', 0, 1)]),
    ('Mitigaciones y endurecimiento', 'seg__dep', 'Forzar DEP (Prevención de ejecución de datos)',
     'Asegura que la Prevención de ejecución de datos (DEP) quede habilitada, impidiendo ejecutar código en zonas de memoria de datos.',
     [_r(r'HKLM\SOFTWARE\Policies\Microsoft\Windows\Explorer', 'NoDataExecutionPrevention', 0, 1),
      _r(r'HKLM\SOFTWARE\Policies\Microsoft\Windows\System', 'DisableHHDEP', 0, 1)]),
    ('Mitigaciones y endurecimiento', 'seg__spectre', 'Activar mitigaciones de Spectre y Meltdown',
     'Activa las mitigaciones de las vulnerabilidades de CPU Spectre v2 y Meltdown. Recomendado por seguridad; en procesadores viejos puede tener un costo de rendimiento.',
     [_r(r'HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management', 'FeatureSettingsOverride', 0, None),
      _r(r'HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management', 'FeatureSettingsOverrideMask', 3, None)]),
    ('Mitigaciones y endurecimiento', 'seg__no_install_elevated', 'Impedir instalaciones con privilegios elevados (Windows Installer)',
     'Asegura que los paquetes MSI no se instalen siempre con privilegios de sistema, una vía conocida de escalada de privilegios.',
     [_r(r'HKLM\SOFTWARE\Policies\Microsoft\Windows\Installer', 'AlwaysInstallElevated', 0, None)]),
    ('Mitigaciones y endurecimiento', 'seg__no_arso', 'Desactivar el reinicio con inicio de sesión automático (ARSO)',
     'Impide que Windows vuelva a iniciar tu sesión automáticamente después de un reinicio por actualización. Evita que el equipo quede desbloqueado solo.',
     [_r(r'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System', 'DisableAutomaticRestartSignOn', 1, 0)]),
    ('Mitigaciones y endurecimiento', 'seg__sin_cam_bloqueo', 'Desactivar el acceso a la cámara desde la pantalla de bloqueo',
     'Impide abrir la cámara sin desbloquear el equipo.',
     [_r(r'HKLM\SOFTWARE\Policies\Microsoft\Windows\Personalization', 'NoLockScreenCamera', 1, 0)]),
    # ---- Características obsoletas que podés quitar ----
    ('Características obsoletas que podés quitar', 'seg__sin_powershell2', 'Desactivar PowerShell 2.0 (obsoleto)',
     'Quita el motor de PowerShell 2.0, en desuso y usado en ataques de "downgrade" para evadir las protecciones de las versiones modernas. PowerShell 5.1/7 no se ve afectado. Requiere reiniciar.',
     [_feat('MicrosoftWindowsPowerShellV2'), _feat('MicrosoftWindowsPowerShellV2Root')]),
    ('Características obsoletas que podés quitar', 'seg__sin_telnet', 'Quitar el cliente Telnet',
     'Quita el cliente Telnet, un protocolo sin cifrado que casi no se usa. Requiere reiniciar.',
     [_feat('TelnetClient')]),
    ('Características obsoletas que podés quitar', 'seg__sin_tftp', 'Quitar el cliente TFTP',
     'Quita el cliente TFTP, un protocolo de transferencia sin autenticación ni cifrado. Requiere reiniciar.',
     [_feat('TFTP')]),
]
SEC_SEG_ORDEN = ['Cifrados y protocolos TLS/SSL', 'Red e inicio de sesión', 'Acceso anónimo y credenciales',
                 'Mitigaciones y endurecimiento', 'Características obsoletas que podés quitar']
_seg_por_sec = {}
for sec, oid, nom, desc, acc in SEGURIDAD:
    _seg_por_sec.setdefault(sec, []).append((oid, nom, desc, acc))
for sec in SEC_SEG_ORDEN:
    for oid, nom, desc, acc in _seg_por_sec.get(sec, []):
        salida.append({'id': oid, 'nombre': nom, 'proyecto': 'seguridad', 'categoria': 'seguridad',
                       'desc': desc, 'irreversible': False, 'acciones': acc, 'omitido': [], 'fuente': ''})
        grupos.append({'id': 'g%03d' % len(grupos), 'seccion': sec, 'titulo': nom,
                       'proyectos': ['seguridad'], 'opciones': [oid]})
print('seguridad: %d opciones en %d secciones' % (len(SEGURIDAD), len(SEC_SEG_ORDEN)))

# ======================================================================
# Categoría: Otros.
# El tema "otros" del catálogo es casi todo comandos/scripts que el script no automatiza,
# o cosas ya cubiertas (rutas largas, menú clásico, almacenamiento reservado) o excluidas
# (SmartScreen). Acá va el puñado de ajustes de registro reversibles y útiles que quedaban.
# ======================================================================
TABLETTIP = r'HKCU\SOFTWARE\Microsoft\TabletTip\1.7'
OTROS = [
    ('Otros ajustes del sistema', 'otros__hora_utc', 'Reloj del hardware en UTC (para arranque dual con Linux)',
     'Hace que Windows guarde la hora del reloj del hardware en UTC, como Linux. Evita que la hora se descoloque al alternar entre Windows y Linux en el mismo equipo.',
     [_r(r'HKLM\SYSTEM\CurrentControlSet\Control\TimeZoneInformation', 'RealTimeIsUniversal', 1, 0)]),
    ('Otros ajustes del sistema', 'otros__registro_backup', 'Activar la copia automática del registro (RegBack)',
     'Vuelve a activar la copia periódica del registro en C:\\Windows\\System32\\config\\RegBack, que Microsoft desactivó desde Windows 10 1803. Ayuda a recuperar el sistema si el registro se corrompe.',
     [_r(r'HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Configuration Manager', 'EnablePeriodicBackup', 1, 0)]),
    ('Otros ajustes del sistema', 'otros__bsod_detalles', 'Mostrar detalles técnicos en la pantalla azul (BSOD)',
     'Agrega la información técnica del error (parámetros de la detención) a la pantalla azul, útil para diagnosticar cuelgues.',
     [_r(r'HKLM\SYSTEM\CurrentControlSet\Control\CrashControl', 'DisplayParameters', 1, 0)]),
    ('Otros ajustes del sistema', 'otros__bypass_tpm', 'Permitir Windows 11 en hardware no compatible (omitir TPM/CPU)',
     'Permite actualizar o instalar Windows 11 en equipos sin TPM 2.0 o con CPU no soportada, omitiendo el chequeo de requisitos. Microsoft no recomienda equipos no compatibles; usalo bajo tu criterio.',
     [_r(r'HKLM\SYSTEM\Setup\MoSetup', 'AllowUpgradesWithUnsupportedTPMOrCPU', 1, 0)]),
    ('Otros ajustes del sistema', 'otros__sin_autocorreccion', 'Desactivar autocorrección y predicción de texto del sistema',
     'Apaga la autocorrección, la predicción de texto y el corrector ortográfico del teclado de Windows (por ejemplo el táctil). No afecta a la corrección propia de cada programa (Word, navegador, etc.).',
     [_r(TABLETTIP, 'EnableAutocorrection', 0, 1), _r(TABLETTIP, 'EnableSpellchecking', 0, 1),
      _r(TABLETTIP, 'EnableTextPrediction', 0, 1), _r(TABLETTIP, 'EnableDoubleTapSpace', 0, 1),
      _r(TABLETTIP, 'EnablePredictionSpaceInsertion', 0, 1)]),
]
SEC_OTROS = 'Otros ajustes del sistema'
for sec, oid, nom, desc, acc in OTROS:
    salida.append({'id': oid, 'nombre': nom, 'proyecto': 'otros', 'categoria': 'otros',
                   'desc': desc, 'irreversible': False, 'acciones': acc, 'omitido': [], 'fuente': ''})
    grupos.append({'id': 'g%03d' % len(grupos), 'seccion': SEC_OTROS, 'titulo': nom,
                   'proyectos': ['otros'], 'opciones': [oid]})
print('otros: %d opciones en 1 sección' % len(OTROS))

# ======================================================================
# Categoría: Apps y programas.
# Ajustes de registro (no desinstalaciones) de apps y programas que vienen con Windows.
# Lista CURADA y reversible; se dejan afuera los que ya están cubiertos en otras secciones
# (widgets, chat, modo oscuro, efectos visuales, retraso de inicio) y los permisos de apps
# (que son privacidad).
# ======================================================================
EDGEPOL = r'HKLM\SOFTWARE\Policies\Microsoft\Edge'
APPS = [
    # ---- OneDrive ----
    ('OneDrive', 'apps__onedrive_off', 'Desactivar OneDrive (sincronización)',
     'Apaga la sincronización de OneDrive mediante directiva del equipo. Tus archivos locales quedan intactos; OneDrive deja de sincronizar y de molestar. Reversible.',
     [_r(r'HKLM\SOFTWARE\Policies\Microsoft\Windows\OneDrive', 'DisableFileSyncNGSC', 1, 0),
      _r(r'HKLM\SOFTWARE\Policies\Microsoft\Windows\OneDrive', 'DisableFileSync', 1, 0)]),
    ('OneDrive', 'apps__onedrive_explorer', 'Quitar OneDrive del panel del Explorador',
     'Saca el icono de OneDrive del panel de navegación del Explorador de archivos (no desinstala nada).',
     [_r(r'HKCU\Software\Classes\CLSID\{018D5C66-4533-4307-9B53-224DE2ED1FE6}', 'System.IsPinnedToNameSpaceTree', 0, 1),
      _r(r'HKCU\Software\Classes\Wow6432Node\CLSID\{018D5C66-4533-4307-9B53-224DE2ED1FE6}', 'System.IsPinnedToNameSpaceTree', 0, 1)]),
    # ---- Microsoft Edge ----
    ('Microsoft Edge', 'apps__edge_debloat', 'Quitar funciones extra de Microsoft Edge',
     'Desactiva por directiva funciones agregadas de Edge: asistente de compras, Colecciones, Microsoft Rewards, Follow, botón Discover/barra lateral, barra de búsqueda en el escritorio, aviso de inicio de sesión en la página nueva y arranque anticipado (Startup Boost). No desinstala Edge.',
     [_r(EDGEPOL, 'EdgeShoppingAssistantEnabled', 0, None), _r(EDGEPOL, 'EdgeCollectionsEnabled', 0, None),
      _r(EDGEPOL, 'ShowMicrosoftRewards', 0, None), _r(EDGEPOL, 'EdgeFollowEnabled', 0, None),
      _r(EDGEPOL, 'EdgeDiscoverEnabled', 0, None), _r(EDGEPOL, 'HubsSidebarEnabled', 0, None),
      _r(EDGEPOL, 'WebWidgetAllowed', 0, None), _r(EDGEPOL, 'SignInCtaOnNtpEnabled', 0, None),
      _r(EDGEPOL, 'StartupBoostEnabled', 0, None)]),
    # ---- Apps, arranque y escritorio ----
    ('Apps y arranque', 'apps__persist_explorer', 'Reabrir las ventanas del Explorador al reiniciar',
     'Al volver a iniciar sesión, Windows reabre las carpetas del Explorador que tenías abiertas.',
     [_r(r'HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced', 'PersistBrowsers', 1, 0)]),
    ('Apps y arranque', 'apps__verbose_status', 'Mensajes detallados al iniciar y apagar Windows',
     'Muestra mensajes de estado detallados durante el arranque, apagado e inicio/cierre de sesión (qué está haciendo Windows). Útil para diagnosticar demoras.',
     [_r(r'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System', 'verbosestatus', 1, 0)]),
    ('Apps y arranque', 'apps__sin_marca_agua', 'Quitar la marca de agua de «requisitos no cumplidos»',
     'Saca el aviso del escritorio que aparece en equipos que no cumplen los requisitos de Windows 11. Acompaña a la opción de instalar en hardware no compatible.',
     [_r(r'HKCU\Control Panel\UnsupportedHardwareNotificationCache', 'SV2', 0, 1)]),
]
SEC_APPS_ORDEN = ['OneDrive', 'Microsoft Edge', 'Apps y arranque']
_apps_por_sec = {}
for sec, oid, nom, desc, acc in APPS:
    _apps_por_sec.setdefault(sec, []).append((oid, nom, desc, acc))
for sec in SEC_APPS_ORDEN:
    for oid, nom, desc, acc in _apps_por_sec.get(sec, []):
        salida.append({'id': oid, 'nombre': nom, 'proyecto': 'apps', 'categoria': 'apps',
                       'desc': desc, 'irreversible': False, 'acciones': acc, 'omitido': [], 'fuente': ''})
        grupos.append({'id': 'g%03d' % len(grupos), 'seccion': sec, 'titulo': nom,
                       'proyectos': ['apps'], 'opciones': [oid]})
print('apps: %d opciones en %d secciones' % (len(APPS), len(SEC_APPS_ORDEN)))

# ======================================================================
# Categoría: Limpieza y mantenimiento.
# CASO ESPECIAL: no son interruptores on/off, son borrados de una sola vez. Usan el tipo
# de acción nuevo 'limpiar' (el programa lee cuánto hay para limpiar y, al ejecutar, borra
# el contenido de la carpeta; no se puede deshacer). Por eso van como IRREVERSIBLES.
# Lista CURADA de objetivos seguros y conocidos (temporales, cachés que Windows regenera);
# no se tocan perfiles de navegador, documentos ni datos de apps.
# ======================================================================
def _limpiar(ruta=None, papelera=False):
    a = {'t': 'limpiar'}
    if papelera: a['papelera'] = True
    else: a['ruta'] = ruta
    return a

LIMPIEZA = [
    ('Liberar espacio', 'limp__temp_usuario', 'Vaciar los archivos temporales del usuario',
     'Borra el contenido de tu carpeta de temporales (%LOCALAPPDATA%\\Temp). Es seguro: son archivos de uso pasajero; los que estén en uso se saltean.',
     [_limpiar(r'%LOCALAPPDATA%\Temp')]),
    ('Liberar espacio', 'limp__temp_windows', 'Vaciar los archivos temporales de Windows',
     'Borra el contenido de C:\\Windows\\Temp (temporales del sistema). Seguro; los archivos en uso se saltean.',
     [_limpiar(r'%SystemRoot%\Temp')]),
    ('Liberar espacio', 'limp__prefetch', 'Vaciar la carpeta Prefetch',
     'Borra los archivos de Prefetch (datos de arranque de apps). Windows los vuelve a generar solos; puede que las primeras aperturas sean un poco más lentas.',
     [_limpiar(r'%SystemRoot%\Prefetch')]),
    ('Liberar espacio', 'limp__update_cache', 'Vaciar la caché de Windows Update',
     'Borra las descargas de Windows Update ya aplicadas (%SystemRoot%\\SoftwareDistribution\\Download). Libera espacio; Windows vuelve a descargar lo que necesite.',
     [_limpiar(r'%SystemRoot%\SoftwareDistribution\Download')]),
    ('Liberar espacio', 'limp__entrega_optimizada', 'Vaciar la caché de Delivery Optimization',
     'Borra los archivos de actualización en caché de Delivery Optimization.',
     [_limpiar(r'%SystemRoot%\ServiceProfiles\NetworkService\AppData\Local\Microsoft\Windows\DeliveryOptimization\Cache')]),
    ('Liberar espacio', 'limp__miniaturas', 'Borrar la caché de miniaturas e iconos',
     'Borra la caché de miniaturas e iconos del Explorador. Windows la reconstruye; si algún archivo está en uso, se saltea.',
     [_limpiar(r'%LOCALAPPDATA%\Microsoft\Windows\Explorer')]),
    ('Liberar espacio', 'limp__volcados', 'Borrar los volcados de error (crash dumps)',
     'Borra los volcados de memoria que Windows guarda cuando una app o el sistema fallan.',
     [_limpiar(r'%LOCALAPPDATA%\CrashDumps'), _limpiar(r'%SystemRoot%\Minidump')]),
    ('Liberar espacio', 'limp__papelera', 'Vaciar la Papelera de reciclaje',
     'Vacía la Papelera de reciclaje de todas las unidades. Los archivos borrados no se recuperan.',
     [_limpiar(papelera=True)]),
    ('Historial (privacidad)', 'limp__recientes', 'Borrar el historial de archivos recientes',
     'Borra la lista de archivos y carpetas usados recientemente (%APPDATA%\\Microsoft\\Windows\\Recent). No borra los archivos, solo el historial.',
     [_limpiar(r'%APPDATA%\Microsoft\Windows\Recent')]),
]
SEC_LIMP_ORDEN = ['Liberar espacio', 'Historial (privacidad)']
_limp_por_sec = {}
for sec, oid, nom, desc, acc in LIMPIEZA:
    _limp_por_sec.setdefault(sec, []).append((oid, nom, desc, acc))
for sec in SEC_LIMP_ORDEN:
    for oid, nom, desc, acc in _limp_por_sec.get(sec, []):
        salida.append({'id': oid, 'nombre': nom, 'proyecto': 'limpieza', 'categoria': 'limpieza',
                       'desc': desc, 'irreversible': True, 'acciones': acc, 'omitido': [], 'fuente': ''})
        grupos.append({'id': 'g%03d' % len(grupos), 'seccion': sec, 'titulo': nom,
                       'proyectos': ['limpieza'], 'opciones': [oid]})
print('limpieza: %d opciones en %d secciones' % (len(LIMPIEZA), len(SEC_LIMP_ORDEN)))

# ======================================================================
# Extras: ajustes útiles para dev y usuarios que SÍ quieren activarlos, sin tener que
# navegar menús. No son de privacidad: van en su propia sección, con su interruptor.
# Cada acción tiene 'on' (valor cuando el interruptor está en SÍ) y 'off' (al revertir).
# ======================================================================
ADV = r'HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'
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
     'desc': 'Activa el historial del portapapeles: con Win+V ves y pegás lo último que copiaste. Es local; la sincronización en la nube se desactiva aparte, en la sección de privacidad (tema "Portapapeles").',
     'acciones': [{'t': 'reg', 'ruta': r'HKCU\Software\Microsoft\Clipboard', 'nombre': 'EnableClipboardHistory', 'tipo': 'DWord', 'on': 1, 'off': 0}]},
    {'id': 'extra__windows_sandbox', 'nombre': 'Windows Sandbox',
     'desc': 'Activa Windows Sandbox: un Windows descartable y aislado para probar programas sin ensuciar tu equipo. Requiere Windows Pro/Enterprise, virtualización en el BIOS y reiniciar.',
     'acciones': [{'t': 'feature', 'nombre': 'Containers-DisposableClientVM', 'on': 'Enabled', 'off': 'Disabled'}]},
    {'id': 'extra__wsl', 'nombre': 'Subsistema de Windows para Linux (WSL)',
     'desc': 'Activa WSL: las dos características de Windows que necesita (Subsistema de Windows para Linux y Plataforma de máquina virtual). Requiere virtualización en el BIOS y reiniciar. Después instalá una distro con «wsl --install -d Ubuntu» o desde la Microsoft Store. Desactivar el interruptor vuelve a apagar las características.',
     'acciones': [{'t': 'feature', 'nombre': 'Microsoft-Windows-Subsystem-Linux', 'on': 'Enabled', 'off': 'Disabled'},
                  {'t': 'feature', 'nombre': 'VirtualMachinePlatform', 'on': 'Enabled', 'off': 'Disabled'}]},
]
SEC_EXTRAS = 'Utilidades y ajustes del equipo (no son de privacidad)'
for ex in EXTRAS:
    ex.setdefault('proyecto', 'extras'); ex.setdefault('categoria', 'extras')
    ex.setdefault('irreversible', False); ex.setdefault('omitido', []); ex.setdefault('fuente', '')
    salida.append(ex)
    grupos.append({'id': 'g%03d' % len(grupos), 'seccion': SEC_EXTRAS, 'titulo': ex['nombre'],
                   'proyectos': ['extras'], 'opciones': [ex['id']]})

# Inferir el tipo de las acciones de registro a las que el catálogo no les dio uno:
# si el valor a escribir es numérico es un DWord; si no, una cadena (String). Sin esto, el
# motor los escribiría como String y un valor que Windows espera como DWord no haría efecto.
def _es_entero(v):
    if isinstance(v, bool): return False
    if isinstance(v, int): return True
    return isinstance(v, str) and v.strip().lstrip('-').isdigit()

_tipos_inferidos = 0
for o in salida:
    for a in o['acciones']:
        if a.get('t') == 'reg' and a.get('on') is not None and not a.get('tipo'):
            a['tipo'] = 'DWord' if _es_entero(a['on']) else 'String'
            _tipos_inferidos += 1
if _tipos_inferidos:
    print('tipo de registro inferido en %d acciones (faltaba en el catálogo)' % _tipos_inferidos)

# Marcar las opciones curadas exclusivas de Windows 11 (el catálogo no trae su min_version).
for o in salida:
    if o['id'] in MIN_BUILD_CURADAS:
        o['min_build'] = MIN_BUILD_CURADAS[o['id']]
_n11 = sum(1 for o in salida if o.get('min_build', 0) >= 22000)
_n10 = sum(1 for o in salida if o.get('max_build'))
print('versión de Windows: %d opciones solo Win11, %d opciones solo Win10' % (_n11, _n10))

out_path.parent.mkdir(parents=True, exist_ok=True)
out_path.write_text(json.dumps({'generado_de': str(cat_path).replace('\\', '/'), 'grupos': grupos, 'opciones': salida, 'no_incluidas': omitidas},
                               ensure_ascii=False, indent=1), encoding='utf-8')
n_acc = sum(len(o['acciones']) for o in salida)
print(f'{out_path.name}: {len(grupos)} temas, {len(salida)} opciones, {n_acc} acciones; {len(omitidas)} opciones no incluidas; '
      f'{sum(1 for o in salida if o["omitido"])} con partes omitidas')


# Copiar los datos al final de Privacidad.ps1 (dentro de un comentario), para que el script funcione solo.
ps1 = out_path.parent / 'Privacidad.ps1'
if ps1.exists():
    datos = json.dumps({'grupos': grupos, 'opciones': salida, 'no_incluidas': omitidas}, ensure_ascii=False, separators=(',', ':'))
    assert '#>' not in datos
    codigo = ps1.read_text(encoding='utf-8-sig')
    marca = '\n# ---------- datos incluidos (los genera herramientas/gen_privacidad.py) ----------'
    codigo = codigo.split(marca)[0].rstrip('\r\n')
    codigo = codigo + marca + '\n<#DATOS\n' + datos + '\nDATOS#>\n'
    ps1.write_bytes(b'\xef\xbb\xbf' + codigo.replace('\r', '').replace('\n', '\r\n').encode('utf-8'))
    print(f'{ps1.name}: datos incluidos ({len(datos) // 1024} KB)')
