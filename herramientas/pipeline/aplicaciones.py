"""Aplicaciones, características, capacidades y comandos que tocan las fuentes (T-017, paso 1: inventario).

    python -I herramientas/pipeline/aplicaciones.py               (escribe fuentes/INVENTARIO-APLICACIONES.md)
    python -I herramientas/pipeline/aplicaciones.py --verificar   (no escribe; sale 1 si cambiaría)
    python -I herramientas/pipeline/aplicaciones.py --lecturas    (además lista cada lectura con archivo y línea)

Lee los clones fijados en el lock como texto: nada se ejecuta. Lectura: {proyecto, archivo, linea, tipo, nombre, accion}.
- tipo `app`: paquete AppX o MSIX. accion: `quitar` (para las cuentas), `quitar_aprovisionado` (para las cuentas nuevas) o
  `quitar_todo` (las dos). Lo decide la fuente: si su código también quita el aprovisionamiento, es `quitar_todo`.
- tipo `caracteristica` (Windows optional feature): `apagar` o `encender`.
- tipo `capacidad` (Windows capability, «característica a petición»): `quitar` o `agregar`.
- tipo `comando`: una herramienta de Windows; `accion` es su primer argumento en minúsculas (un modificador o una suborden de SUBORDENES).
Lo que usa una variable cuenta como «sin resolver». Las fuentes que eligen las aplicaciones en pantalla, sin una lista
escrita, figuran en SIN_LISTA.

Cómo se vuelve a instalar cada aplicación y qué rompe se escribe a mano en fuentes/decisiones/aplicaciones.json, y también
qué se publica (incluir): con eso escribe catalogo/atomos/{appx,caracteristica_opcional,capacidad,comando}.json y sus textos (ADR 0021).
"""
import argparse
import collections
import json
import os
import re
import sys

if __package__ in (None, ''):
    sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from contrato import canonico, idatomo, manifiesto  # noqa: E402
from pipeline import extraer, fuentes, lectores, servicios  # noqa: E402

INFORME = os.path.join(fuentes.RAIZ, 'fuentes', 'INVENTARIO-APLICACIONES.md')
DECISIONES = os.path.join(fuentes.RAIZ, 'fuentes', 'decisiones', 'aplicaciones.json')

# Archivos con listas de aplicaciones: (patrón del archivo, forma de leerlo, acción).
LISTAS = {
    'atlas': [(r'.*/Atlas\.Appx/Domain/Removal\.ps1', 'atlas', 'quitar_todo')],
    'bloatynosy': [(r'Data/AppRules\.ini', 'ini', 'quitar')],
    'debloat-windows-10': [(r'scripts/remove-default-apps\.ps1', 'bloque', 'quitar_todo')],
    'privacy-sexy': [(r'src/application/collections/windows\.yaml', 'privacy', 'quitar')],
    'revi-playbook': [(r'src/Configuration/Tasks/packages/appx\.yml', 'bloque', 'quitar_todo')],
    'tiny11builder': [(r'tiny11maker\.ps1', 'tiny11', 'quitar_aprovisionado')],
    'win11debloat': [(r'Config/Apps\.json', 'appid', 'quitar_todo')],
    'windows10debloater': [(r'Windows10Debloater\.ps1', 'bloatware', 'quitar_todo')],
    'winutil': [(r'config/appx\.json', 'packageid', 'quitar'), (r'config/tweaks\.json', 'orden', 'quitar')],
    'xd-antispy': [(r'plugins/Remove default apps\.ps1', 'bloque', 'quitar'), (r'plugins/PluginDebloater\.json', 'orden', 'quitar')],
}
SIN_LISTA = {'bleachbit': 'no toca aplicaciones', 'optimizer': 'elige las aplicaciones en pantalla, sin lista escrita',
             'sophia': 'elige las aplicaciones en pantalla; solo trae listas de las que no marca',
             'thisiswin11': 'elige las aplicaciones en pantalla, sin lista escrita'}

# Archivos donde se buscan características, capacidades y comandos: los mismos guiones que lee el inventario de servicios.
ORDENES = dict(servicios.ARCHIVOS, sophia=r'src/Sophia_Script_for_Windows_11/Module/Sophia\.psm1')

PAQUETE = r'[A-Za-z0-9][\w-]*(?:\.[\w-]+)+'
# Herramientas de Windows que las fuentes usan para cambios que no son registro, servicio ni tarea.
HERRAMIENTAS = r'bcdedit|powercfg|netsh|fsutil|wevtutil|compact|auditpol|wmic|setx|takeown|icacls|vssadmin|reagentc|cleanmgr|lodctr|wsreset|' \
               r'Set-MpPreference|Add-MpPreference|Disable-MMAgent|Enable-MMAgent|Set-ProcessMitigation|Set-NetTCPSetting|' \
               r'Disable-NetAdapterBinding|Set-NetAdapterAdvancedProperty|Set-NetOffloadGlobalSetting|Disable-WindowsErrorReporting'

# Un comando cuenta si le sigue un modificador (/x, -x) o una suborden conocida: así no cuenta la herramienta nombrada en un texto.
SUBORDENES = {'netsh': ('interface', 'int', 'advfirewall', 'winsock', 'winhttp', 'wlan', 'http', 'firewall'),
              'fsutil': ('behavior', 'usn', '8dot3name', 'resource'), 'wevtutil': ('sl', 'set-log', 'cl', 'clear-log'),
              'auditpol': (), 'wmic': ('path', 'computersystem', 'pagefileset')}
PARAMETROS_PS = {'erroraction', 'warningaction', 'argumentlist', 'wait', 'nonewwindow', 'windowstyle', 'passthru', 'filepath', 'verb',
                 'outvariable', 'verbose', 'confirm', 'whatif'}


def _lectura(proyecto, archivo, linea, tipo, nombre, accion):
    if nombre is not None:
        nombre = nombre.strip().strip('*').strip()
        if not nombre or '$' in nombre:
            nombre = None
    return {'proyecto': proyecto, 'archivo': archivo, 'linea': linea, 'tipo': tipo, 'nombre': nombre, 'accion': accion}


def _comillas(texto):
    return [(m.start(), m[1] or m[2]) for m in re.finditer(r'"([^"\n]*)"|\'([^\'\n]*)\'', texto)]


def apps(proyecto, archivo, t, forma, accion):
    """Aplicaciones de una lista escrita."""
    t = servicios._sin_comentarios(t, archivo)
    lin = lambda p: servicios._linea(t, p)  # noqa: E731
    s = []

    def poner(p, nombre):
        if re.fullmatch(r'\*?' + PAQUETE + r'\*?', nombre or ''):
            s.append(_lectura(proyecto, archivo, lin(p), 'app', nombre, accion))

    if forma == 'atlas':
        for m in re.finditer(r"Name\s*=\s*'([^']+)'", t):
            poner(m.start(1), m[1])
    elif forma == 'ini':
        seccion_segura = False
        for m in re.finditer(r'(?m)^(\[.*\]|Safety=(\w+)|Package=(\S+))\s*$', t):
            if m[2]:
                seccion_segura = m[2] == 'Safe'
            elif m[3] and seccion_segura and not m[3].startswith('*'):
                poner(m.start(3), m[3])
    elif forma in ('bloque', 'bloatware'):
        inicio = r'\$Bloatware\s*=\s*@\(' if forma == 'bloatware' else r'\$\w+\s*=\s*@\('
        for b in re.finditer(r'(?s)' + inicio + r'(.*?)\n\s*\)', t):
            for p, x in _comillas(b[1]):
                poner(b.start(1) + p, x)
    elif forma == 'privacy':
        for m in re.finditer(r'(?m)^\s*(?:- )?function: (UninstallStoreApp|UninstallSystemApp)\b', t):
            n = re.search(r'(?m)^\s*packageName: *([^\s#]+)', t[m.end():m.end() + 400])
            if n:
                poner(m.end() + n.start(1), n[1].strip('\'"'))
    elif forma == 'tiny11':
        b = re.search(r'(?s)\$packagePrefixes\s*=\s*(.*?)\n\s*\n', t)
        for p, x in _comillas(b[1]) if b else []:
            poner(b.start(1) + p, x)
    elif forma in ('appid', 'packageid'):
        for m in re.finditer(r'"(?:AppId|PackageId)"\s*:\s*"([^"]+)"', t):
            poner(m.start(1), m[1])
    elif forma == 'orden':
        for m in re.finditer(r'(?i)Get-AppxPackage\s+(?:-AllUsers\s+)?(?:-Name\s+)?(?:\\?["\'])?(\*?[\w.*-]+)', t):
            if m[1].lower() != '-allusers':
                poner(m.start(1), m[1])
    return s


def ordenes(proyecto, archivo, t):
    """Características, capacidades y comandos, en cualquier archivo de guiones."""
    t = servicios._sin_comentarios(t, archivo)
    listas, s, lazo = servicios._listas(t), [], []
    for n, linea in enumerate(t.splitlines(), 1):
        if m := re.search(r'(?i)\bforeach\s*\(\s*\$\w+\s+in\s+([^)]*)\)', linea):
            lazo = listas.get(m[1].strip('$()@ ').lower(), []) or [(n, x[1:-1]) for x in re.findall(r'"[^"]*"|\'[^\']*\'', m[1])]
        if re.search(r'(?i)^\s*function\b|\bWrite-(Host|Output|Warning|Verbose)\b|\bGet-Windows(OptionalFeature|Capability)\b', linea):
            continue
        for m in re.finditer(r'(?i)\b(Enable|Disable)-WindowsOptionalFeature\b.*?-FeatureName\s+(' + servicios.TEXTO + ')', linea):
            for x in _nombres(m[2], listas, lazo):
                s.append(_lectura(proyecto, archivo, x[0] or n, 'caracteristica', x[1], 'encender' if m[1].lower() == 'enable' else 'apagar'))
        for m in re.finditer(r'(?i)\b(Enable|Disable)-WindowsFeature\s+(' + servicios.TEXTO + ')', linea):
            s.append(_lectura(proyecto, archivo, n, 'caracteristica', servicios._limpio(m[2]), 'encender' if m[1].lower() == 'enable' else 'apagar'))
        for m in re.finditer(r'(?i)/(Enable|Disable)-Feature\b.*?/FeatureName:(' + servicios.TEXTO + ')', linea):
            s.append(_lectura(proyecto, archivo, n, 'caracteristica', servicios._limpio(m[2]), 'encender' if m[1].lower() == 'enable' else 'apagar'))
        for m in re.finditer(r'(?i)\b(Remove|Add)-WindowsCapability\b.*?-Name\s+(' + servicios.TEXTO + ')', linea):
            for x in _nombres(m[2], listas, lazo):
                s.append(_lectura(proyecto, archivo, x[0] or n, 'capacidad', x[1], 'quitar' if m[1].lower() == 'remove' else 'agregar'))
        for m in re.finditer(r'(?i)/(Remove|Add)-Capability\b.*?/CapabilityName:(' + servicios.TEXTO + ')', linea):
            s.append(_lectura(proyecto, archivo, n, 'capacidad', servicios._limpio(m[2]), 'quitar' if m[1].lower() == 'remove' else 'agregar'))
        for m in re.finditer(r'(?i)(?<![\w-])(' + HERRAMIENTAS + r')(?:\.exe)?\b((?:\s+["\']?[/-]?[\w.:{}-]+["\']?){0,2})', linea):
            herramienta = m[1].lower()
            args = [a.strip('"\'').lower().replace('-', '/', 1) if a.strip('"\'').startswith('-') and herramienta in ('powercfg', 'bcdedit')
                    else a.strip('"\'').lower() for a in m[2].split()]
            primero = args[0] if args else ''
            if re.fullmatch(r'[/-][a-z][\w:]*', primero) and primero.lstrip('-/').split(':')[0] not in PARAMETROS_PS \
                    or primero in SUBORDENES.get(herramienta, ()) or herramienta == 'setx' and re.fullmatch(r'[a-z]+_\w+', primero):
                s.append(_lectura(proyecto, archivo, n, 'comando', herramienta, primero))
    return s


def _nombres(texto, listas, lazo):
    """[(línea o None, nombre)] de un argumento: literal, lista de literales, variable con una lista en el mismo archivo o
    variable de un foreach sobre una lista."""
    nombres = [servicios._limpio(x) for x in re.findall(servicios.TEXTO, texto)]
    salida = []
    for x in nombres:
        directas = listas.get(x.strip('${}').lower()) if x.startswith('$') else None
        salida += directas or (lazo if x.startswith('$') else []) or [(None, x)]
    return salida


def datos_privacy(archivo, t):
    """privacy-sexy usa sus propias funciones en lugar de las órdenes."""
    s = []
    for m in re.finditer(r'(?m)^\s*(?:- )?function: (DisableWindowsFeature|UninstallCapability)\b', t):
        n = re.search(r'(?m)^\s*(featureName|capabilityName): *([^\s#]+)', t[m.end():m.end() + 400])
        if n and '{{' not in n[2]:
            tipo = 'caracteristica' if m[1] == 'DisableWindowsFeature' else 'capacidad'
            s.append(_lectura('privacy-sexy', archivo, servicios._linea(t, m.end() + n.start(2)), tipo, n[2].strip('\'"'),
                              'apagar' if tipo == 'caracteristica' else 'quitar'))
    return s


def datos_sophia(archivo, t):
    """Sophia marca por defecto las características y capacidades de dos listas."""
    listas, s = servicios._listas(servicios._sin_comentarios(t, archivo)), []
    for nombre, tipo, accion in (('checkedfeatures', 'caracteristica', 'apagar'), ('checkedcapabilities', 'capacidad', 'quitar')):
        s += [_lectura('sophia', archivo, n, tipo, x, accion) for n, x in listas.get(nombre, [])]
    return s


def datos_revi(archivo, t):
    """revi-playbook pasa a su función una lista de @{ Name = "x"; Bool = $true }."""
    t = servicios._sin_comentarios(t, archivo)
    return [_lectura('revi-playbook', archivo, servicios._linea(t, m.start(1)), 'caracteristica', m[1], 'encender' if m[2].lower() == 'true' else 'apagar')
            for m in re.finditer(r'(?i)@\{\s*Name\s*=\s*"([^"]+)"\s*;\s*Bool\s*=\s*\$(true|false)\s*\}', t)]


DATOS = {'privacy-sexy': datos_privacy, 'sophia': datos_sophia, 'revi-playbook': datos_revi}


def leer(proyecto, clon):
    salida = []
    if proyecto == 'bleachbit':
        return salida
    for archivo in sorted(fuentes.leer_contenido(clon)[0]):
        t = None
        for patron, forma, accion in LISTAS.get(proyecto, []):
            if re.fullmatch(patron, archivo):
                t = t or lectores._texto(clon, archivo)
                salida += apps(proyecto, archivo, t, forma, accion)
        if re.fullmatch(ORDENES[proyecto], archivo):
            t = t or lectores._texto(clon, archivo)
            salida += ordenes(proyecto, archivo, t) + (DATOS[proyecto](archivo, t) if proyecto in DATOS else [])
    unicas = {json.dumps(x, sort_keys=True): x for x in salida}
    return [unicas[k] for k in sorted(unicas)]


def leer_todo(destino):
    lecturas = []
    for f in canonico.leer(fuentes.LOCK)[0]['fuentes']:
        clon = os.path.join(destino, f['id'])
        dif = fuentes.revisar(clon, f)
        if dif:
            raise lectores.ErrorLectura(f'{f["id"]} no coincide con el lock: {dif[0]}')
        lecturas += leer(f['id'], clon)
    return lecturas


def agrupar(lecturas):
    """{(tipo, nombre en minúscula): {accion: {proyectos}}} y {clave: nombre como se escribe más seguido}."""
    acciones, nombres = collections.defaultdict(lambda: collections.defaultdict(set)), collections.defaultdict(collections.Counter)
    for x in lecturas:
        if x['nombre']:
            k = x['tipo'], x['nombre'].lower()
            acciones[k][x['accion']].add(x['proyecto'])
            nombres[k][x['nombre']] += 1
    return acciones, {k: sorted(c.items(), key=lambda p: (-p[1], p[0]))[0][0] for k, c in nombres.items()}


TIPOS = (('app', 'Aplicaciones (AppX y MSIX)'), ('caracteristica', 'Características opcionales'), ('capacidad', 'Capacidades (características a petición)'),
         ('comando', 'Comandos'))
REINSTALAR = {'windows': 'Sin internet; sin aprovisionar, Tienda', 'windows_sin_tienda': 'Sin internet; sin aprovisionar, no',
              'tienda': 'Solo Tienda', 'no': 'No'}
VUELTA = {'caracteristica': 'Sí, sin internet (los archivos quedan)', 'capacidad': 'Con Windows Update o el medio de instalación'}


def clasificacion(decisiones):
    """{nombre en minúscula: {'reinstalar': valor, 'rompe': texto}} de decisiones/aplicaciones.json."""
    d = collections.defaultdict(dict)
    for g in decisiones.get('reinstalar', []):
        for x in g['nombres']:
            if 'reinstalar' in d[x.lower()]:
                raise lectores.ErrorLectura(f'{x} figura dos veces en reinstalar')
            d[x.lower()]['reinstalar'] = g['valor']
    for g in decisiones.get('rompe', []) + decisiones.get('caracteristicas', []):
        for x in g['nombres']:
            d[x.lower()]['rompe'] = g['rompe']
    return d


def informe(lecturas, ids, decisiones):
    acciones, nombres = agrupar(lecturas)
    n = {k: len(set().union(*v.values())) for k, v in acciones.items()}
    total = {t: [k for k in acciones if k[0] == t] for t, _ in TIPOS}
    apps_dec = clasificacion(decisiones)
    sobran = sorted(x for x in apps_dec if not any(k[1] == x for k in acciones))
    if sobran:
        raise lectores.ErrorLectura(f'decisiones/aplicaciones.json nombra lo que ninguna fuente toca: {sobran[:5]}')
    s = ['# Aplicaciones, características, capacidades y comandos en las fuentes (T-017)', '',
         'Generado por `python -I herramientas/pipeline/aplicaciones.py`: no se edita a mano. Son hechos leídos de las fuentes. Cómo se',
         'vuelve a instalar cada aplicación y qué rompe se escribe a mano en [`decisiones/aplicaciones.json`](decisiones/aplicaciones.json).',
         'Entre paréntesis, cuántas fuentes. Un nombre con `*` en la fuente se cuenta sin el `*`.', '',
         '## Cómo se vuelve atrás', '',
         '- **Quitar una aplicación para las cuentas** deja el paquete en el equipo si sigue aprovisionado: se vuelve a registrar sin internet.',
         '- **Quitar el aprovisionamiento** borra el paquete: solo vuelve desde la Tienda, y si no está en la Tienda no vuelve.',
         '- **Apagar una característica** deja sus archivos: se vuelve a encender sin internet. Quitarla del todo (`/Remove`) no lo usa ninguna fuente leída.',
         '- **Quitar una capacidad** borra sus archivos: vuelve solo desde Windows Update o un medio de instalación.', '',
         '## Por fuente', '', '| Fuente | Aplicaciones | Características | Capacidades | Comandos | Sin resolver |', '|---|--:|--:|--:|--:|--:|']
    for i in ids:
        mias = [x for x in lecturas if x['proyecto'] == i]
        d = {t: len({x['nombre'].lower() for x in mias if x['nombre'] and x['tipo'] == t}) for t, _ in TIPOS}
        s.append(f'| {i} | {d["app"]} | {d["caracteristica"]} | {d["capacidad"]} | {d["comando"]} | {sum(x["nombre"] is None for x in mias)} |')
    s.append('| **Distintos** | ' + ' | '.join(str(len(total[t])) for t, _ in TIPOS) + ' | |')
    s.append('| **En 2 o más fuentes** | ' + ' | '.join(str(sum(n[k] >= 2 for k in total[t])) for t, _ in TIPOS) + ' | |')
    s += ['', 'Sin lista de aplicaciones: ' + '; '.join(f'`{k}` ({v})' for k, v in SIN_LISTA.items()) + '.']
    clas = collections.Counter(apps_dec.get(k[1], {}).get('reinstalar', 'sin clasificar') for k in total['app'] if n[k] >= 2)
    rompe = sum(bool(apps_dec.get(k[1], {}).get('rompe')) for k in total['app'] if n[k] >= 2)
    s += ['', f'De las {sum(clas.values())} aplicaciones en 2 o más fuentes: {clas["windows"] + clas["windows_sin_tienda"]} vienen en la imagen y vuelven'
          f' sin internet si solo se quitan para las cuentas ({clas["windows_sin_tienda"]} de ellas no están en la Tienda), {clas["tienda"]} vuelven'
          f' solo desde la Tienda, {clas["no"]} no vuelven y {clas["sin clasificar"]} quedan sin clasificar. Rompen algo conocido y se descartan: {rompe}.',
          '', decisiones.get('nota', '')]
    for tipo, titulo in TIPOS:
        cab = {'app': ' Se reinstala | Rompe |', 'comando': ''}.get(tipo, ' Se vuelve atrás | Rompe |')
        s += ['', f'## {titulo}', '', '| Nombre | Fuentes | Qué hacen |' + cab, '|---|--:|---|' + '---|' * cab.count('|')]
        for k in sorted(total[tipo], key=lambda k: (-n[k], k)):
            if tipo == 'comando' and n[k] < 2:
                continue
            v = '; '.join(f'{e} ({len(p)}: {", ".join(sorted(p))})' for e, p in sorted(acciones[k].items(), key=lambda x: (-len(x[1]), x[0])))
            fila = f'| `{nombres[k]}` | {n[k]} | {v} |'
            d = apps_dec.get(k[1], {})
            if tipo == 'app':
                fila += f' {REINSTALAR.get(d.get("reinstalar"), "")} | {d.get("rompe", "")} |'
            elif tipo != 'comando':
                fila += f' {VUELTA[tipo] if any(e in ("apagar", "quitar") for e in acciones[k]) else ""} | {d.get("rompe", "")} |'
            s.append(fila)
        if tipo == 'comando':
            s.append(f'\nComandos de una sola fuente, sin listar: {sum(n[k] < 2 for k in total[tipo])}.')
    return '\n'.join(s) + '\n'


EXTRACTOR = {'nombre': 'aplicaciones', 'version': '1.0.0'}
LOTES = ('appx', 'caracteristica_opcional', 'capacidad', 'comando')
# Qué lecturas cuentan como la misma acción del átomo (P-32).
CUENTAN = {('appx', 'desinstalar'): ('app', {'quitar', 'quitar_todo'}), ('appx', 'desaprovisionar'): ('app', {'quitar_todo', 'quitar_aprovisionado'}),
           ('caracteristica_opcional', 'deshabilitar'): ('caracteristica', {'apagar'}), ('caracteristica_opcional', 'habilitar'): ('caracteristica', {'encender'}),
           ('capacidad', 'quitar'): ('capacidad', {'quitar'}), ('comando', 'ejecutar'): ('comando', None)}
REVERSIBLE = {'estrategia': 'restaurar_estado_previo', 'motivo': 'estado_previo_capturable', 'reversibilidad': 'reversible'}
SIN_PAQUETE = {'estrategia': 'ninguna', 'motivo': 'paquete_sin_fuente', 'reversibilidad': 'irreversible'}
SIN_CARGA = {'estrategia': 'ninguna', 'motivo': 'carga_quitada_de_imagen', 'reversibilidad': 'irreversible'}


def nucleo(d):
    """tipo, accion, objetivo y valor de una decisión."""
    t = d['tipo']
    o = {'appx': lambda: {'ambito': 'usuario' if d['accion'] == 'desinstalar' else 'imagen', 'nombre': d['nombre']},
         'comando': lambda: {'interprete': 'powershell'}}.get(t, lambda: {'nombre': d['nombre']})()
    a = {'tipo': t, 'accion': d['accion'], 'objetivo': o}
    if 'valor' in d:
        a['valor'] = d['valor']
    return a


def reversion(d, clases):
    """La reversión que corresponde (ADR 0021). Una aplicación que rompe algo o que no vuelve no se publica."""
    t, accion = d['tipo'], d['accion']
    if t == 'appx':
        c = clases.get(d['nombre'].lower(), {})
        if c.get('rompe') or c.get('reinstalar') in (None, 'no'):
            raise extraer.ErrorExtraccion(f'{d["nombre"]}: rompe algo, no vuelve o no tiene clase de reinstalación')
        return REVERSIBLE if accion == 'desinstalar' and c['reinstalar'].startswith('windows') else SIN_PAQUETE
    if t == 'capacidad':
        return SIN_CARGA
    if t == 'comando':
        return {'codigo': d['reversion'], 'estrategia': 'codigo', 'motivo': 'codigo_reversion_provisto', 'reversibilidad': 'reversible'}
    if clases.get(d['nombre'].lower(), {}).get('rompe'):
        raise extraer.ErrorExtraccion(f'{d["nombre"]}: rompe algo')
    return REVERSIBLE


def armar(lecturas, decisiones, lock, auditoria):
    """({tipo: átomos ordenados}, textos) de decisiones['incluir'] (ADR 0021)."""
    desconocida = {'fuente': 'ninguna', 'nivel': 'desconocido'}
    clases = clasificacion(decisiones)
    lotes, textos = {t: [] for t in LOTES}, {}
    for d in decisiones['incluir']:
        a = nucleo(d)
        a['id'] = idatomo.derivar_id(a)
        tipo_lectura, acciones = CUENTAN[(d['tipo'], d['accion'])]
        nombre = d['nombre'].split('~')[0].lower()
        vistas = [x for x in lecturas if x['tipo'] == tipo_lectura and x['nombre'] and x['nombre'].lower() == nombre
                  and (x['accion'] in acciones if acciones else x['accion'] in d['acciones'])]
        microsoft = d.get('microsoft', [])
        if len({x['proyecto'] for x in vistas}) < extraer.MINIMO_FUENTES and not any(m['respalda'] == 'cambio' for m in microsoft):
            raise extraer.ErrorExtraccion(f'{d["nombre"]} / {d["accion"]}: menos de {extraer.MINIMO_FUENTES} fuentes y Microsoft no lo documenta')
        registros = [{**x, 'linea': {'desde': x['linea'], 'hasta': x['linea']}, 'opcion': os.path.basename(x['archivo'])} for x in vistas]
        procedencia = extraer.procedencia(registros, microsoft, lock, auditoria, EXTRACTOR)
        if d['tipo'] == 'comando':
            a['deteccion'] = {'modo': 'consulta', 'consulta': {'interprete': 'powershell', 'codigo': d['consulta']},
                              'captura': {'interprete': 'powershell', 'codigo': d['captura']}}
            procedencia = sorted(procedencia + [{'archivo': 'fuentes/decisiones/aplicaciones.json', 'clase': 'codigo_propio', 'clase_fuente': 'manual',
                                                 'opcion': d['nombre']}], key=lambda f: (f['clase_fuente'], f.get('proyecto', f.get('documento', '')),
                                                                                         f.get('archivo', f.get('referencia')), f.get('linea', {}).get('desde', 0)))
        requiere = 'reiniciar' if d['tipo'] in ('caracteristica_opcional', 'capacidad') else d.get('requiere', 'nada')
        a.update({'alcance': 'usuario' if a['objetivo'].get('ambito') == 'usuario' else 'sistema',
                  'efectos': {'directiva': {'es_directiva': False}, 'requiere': requiere, 'riesgo': d['riesgo']},
                  'relaciones': {'conflictos': [], 'depende_de': []},
                  'requisitos': {'arquitecturas': {'evidencia': desconocida, 'incluye': ['*']}, 'build': {'evidencia': desconocida},
                                 'ediciones': {'evidencia': desconocida, 'incluye': ['*']}},
                  'reversion': {**reversion(d, clases), **({'no_vuelve': d['no_vuelve']} if 'no_vuelve' in d else {})},
                  'procedencia': procedencia})
        lotes[d['tipo']].append(a)
        textos.update({f'atomo.{a["id"]}.{k}': v for k, v in d['textos'].items()})
        if not microsoft:
            textos[f'atomo.{a["id"]}.descripcion'] += extraer.SIN_VERIFICAR
    por_nombre = {(a['tipo'], a['accion'], a['objetivo'].get('nombre', '').lower()): a for x in lotes.values() for a in x}
    for d in decisiones['incluir']:  # la madre depende de sus hijas: si una hija no se apaga, la madre no se aplica (ADR 0021)
        if d.get('depende_de'):
            por_nombre[(d['tipo'], d['accion'], d['nombre'].lower())]['relaciones']['depende_de'] = sorted(por_nombre[(d['tipo'], d['accion'], n.lower())]['id'] for n in d['depende_de'])
    return {t: sorted(x, key=lambda a: a['id']) for t, x in lotes.items()}, textos


def generar(destino):
    """({ruta: texto}, lecturas) de todo lo que sale de acá, sin escribir."""
    lecturas, decisiones = leer_todo(destino), canonico.leer(DECISIONES)[0]
    fuentes_lock = canonico.leer(fuentes.LOCK)[0]['fuentes']
    ids, lock = [f['id'] for f in fuentes_lock], {f['id']: f for f in fuentes_lock}
    auditoria = {p['id']: p for p in canonico.leer(fuentes.LICENCIAS)[0]['proyectos']}
    lotes, textos = armar(lecturas, decisiones, lock, auditoria)
    copiados = extraer.textos_copiados(textos, destino, ids)
    if copiados:
        raise extraer.ErrorExtraccion(f'textos con {extraer.PALABRAS_IGUALES} o más palabras seguidas iguales a una fuente: {copiados}')
    version = canonico.leer(os.path.join(fuentes.RAIZ, 'catalogo', 'esquema', 'lote.schema.json'))[0]['x-version']
    doc = canonico.leer(extraer.TEXTOS)[0]
    prefijos = tuple(f'atomo.{idatomo.PREFIJO[t]}-' for t in LOTES)
    doc['textos'] = {**{k: v for k, v in doc['textos'].items() if not k.startswith(prefijos)}, **textos}
    salidas = {os.path.join(fuentes.RAIZ, 'catalogo', 'atomos', f'{t}.json'):
               canonico.archivo({'formato': 'lote-atomos', 'tipo': t, 'version_esquema': version, 'atomos': x}) for t, x in lotes.items()}
    return {**salidas, extraer.TEXTOS: canonico.archivo(doc), INFORME: informe(lecturas, ids, decisiones)}, lecturas


def main(argv):
    for f in (sys.stdout, sys.stderr):
        f.reconfigure(encoding='utf-8', errors='backslashreplace')
    p = argparse.ArgumentParser(description='Inventario de aplicaciones, características, capacidades y comandos de las fuentes.')
    p.add_argument('--destino', default=fuentes.DESTINO)
    p.add_argument('--verificar', action='store_true')
    p.add_argument('--lecturas', action='store_true')
    a = p.parse_args(argv)
    try:
        salidas, lecturas = generar(a.destino)
    except (extraer.ErrorExtraccion, lectores.ErrorLectura) as e:
        print(f'ERROR: {e}', file=sys.stderr)
        return 2
    if a.lecturas:
        for x in lecturas:
            print(f'{x["proyecto"]}:{x["archivo"]}:{x["linea"]}: {x["tipo"]} {x["nombre"]} -> {x["accion"]}')
    cambian = []
    for ruta, texto in salidas.items():
        actual = open(ruta, encoding='utf-8', newline='').read() if os.path.exists(ruta) else None
        if actual != texto:
            cambian.append(os.path.relpath(ruta, fuentes.RAIZ).replace(os.sep, '/'))
            if not a.verificar:
                extraer.escribir(ruta, texto)
    previo = canonico.leer(manifiesto.RUTA)[0]
    nuevo = manifiesto.construir(previo['version_catalogo'], previo['version_esquema'])
    if nuevo != previo:
        cambian.append('catalogo/manifiesto.json')
        if not a.verificar:
            canonico.escribir(manifiesto.RUTA, nuevo)
    print('\n'.join(x for x in salidas[INFORME].splitlines() if x.startswith('| **')))
    print(('cambiarían: ' if a.verificar else 'escritos: ') + (', '.join(cambian) or 'ninguno'))
    print('RESULTADO: ' + ('FALLA' if a.verificar and cambian else 'OK'))
    return int(a.verificar and bool(cambian))


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
