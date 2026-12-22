"""Servicios y tareas programadas: de lo que tocan las fuentes a los átomos del catálogo (T-016).

    python -I herramientas/pipeline/servicios.py               (escribe el inventario, los lotes y los textos)
    python -I herramientas/pipeline/servicios.py --verificar   (no escribe; sale 1 si cambiaría)
    python -I herramientas/pipeline/servicios.py --lecturas    (además lista cada lectura con archivo y línea)

Lee los clones fijados en el lock como texto: nada se ejecuta. Un servicio se cambia por su tipo de inicio, y se
escribe de muchas formas (`Set-Service`, `sc config`, el valor `Start` del registro, datos de cada proyecto). Lo que
usa variables se resuelve solo si la lista está escrita en el mismo archivo; si no, cuenta como "sin resolver".

Lectura: {proyecto, archivo, linea, tipo, nombre, estado}. En una tarea, `nombre` es la ruta completa; si la fuente
da solo el nombre y las demás coinciden en una carpeta, se completa.

Qué se publica, qué no y con qué textos se decide en fuentes/decisiones/servicios.json. Todo lo que está en dos fuentes o más
tiene que tener una decisión.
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
from pipeline import extraer, fuentes, lectores, lectores_texto  # noqa: E402

INFORME = os.path.join(fuentes.RAIZ, 'fuentes', 'INVENTARIO-SERVICIOS.md')
SCRIPTS_ATLAS = r'package/Executables/AtlasModules/(Toggles|Scripts/(Tweaks|Modules/Atlas\.(Network|Privacy|Search|Power|Services|Hardware)|Install/Tasks))/'

# Archivos que se leen por fuente, además del valor Start que ya encuentran los lectores de registro.
ARCHIVOS = {
    'atlas': SCRIPTS_ATLAS + r'.*\.(psd1|ps1)',
    'bloatynosy': r'Plugins/Packs/.*\.ps1',
    'debloat-windows-10': r'(scripts|utils)/.*\.ps1',
    'optimizer': r'Optimizer/OptimizeHelper\.cs|Optimizer/Resources/Scripts/.*\.bat',
    'privacy-sexy': r'src/application/collections/windows\.yaml',
    'revi-playbook': r'src/Configuration/Tasks/(?!revert).*\.yml|src/Executables/.*\.(ps1|cmd)',
    'sophia': r'src/Sophia_Script_for_Windows_11/Module/Sophia\.psm1',
    'thisiswin11': r'src/TIW11/Modules/OpenTweaks/Assessments/.*\.cs',
    'tiny11builder': r'tiny11(maker|Coremaker)\.ps1',
    'win11debloat': r'Scripts/Features/.*\.ps1',
    'windows10debloater': r'Windows10Debloater\.ps1|Individual Scripts/.*',
    'winutil': r'config/tweaks\.json|functions/public/Invoke-WPFUpdates.*\.ps1',
    'xd-antispy': r'xd-AntiSpy/Settings/.*\.cs|plugins/.*\.ps1',
}
SIN_LECTOR = {'bleachbit': 'limpia historiales, no toca servicios ni tareas'}

INICIOS = {'0': 'arranque', '1': 'sistema', '2': 'automatico', '3': 'manual', '4': 'deshabilitado', 'boot': 'arranque', 'system': 'sistema',
           'auto': 'automatico', 'automatic': 'automatico', 'automaticdelayedstart': 'automatico_retrasado', 'delayed-auto': 'automatico_retrasado',
           'demand': 'manual', 'manual': 'manual', 'disabled': 'deshabilitado'}
TAREAS = {'disable': 'deshabilitada', 'enable': 'habilitada', 'unregister': 'eliminada', 'delete': 'eliminada'}
VARIABLE = 'según la opción'  # el nombre es un literal y el estado no
TEXTO = r'(?:"[^"]*"|\'[^\']*\'|[^\s,;|)]+)'


def _limpio(x):
    return x.strip().strip('\\"\'') if '\\' not in x.strip('\\"\'') else re.sub(r'^[\'"]|[\'"]$', '', x.strip().replace('\\"', ''))


def _sin_comentarios(texto, archivo):
    """El mismo texto, con los comentarios en blanco para conservar los números de línea."""
    if archivo.endswith('.cs'):
        return re.sub(r'(?m)^\s*//.*$', '', texto)
    if archivo.endswith(('.bat', '.cmd')):
        return re.sub(r'(?mi)^\s*(rem\b|::).*$', '', texto)
    if archivo.endswith('.json'):
        return texto
    return re.sub(r'(?m)^\s*#.*$|(?<=[\s"\'])#[^"\'\n]*$', '', re.sub(r'(?s)<#.*?#>', lambda m: '\n' * m[0].count('\n'), texto))


def _listas(texto):
    """{variable: [(línea, texto)]} de las listas de textos literales escritas en el archivo."""
    salida = {}
    for m in re.finditer(r'\$(\w+)\s*=\s*(?:@\()?((?:\s*(?:"[^"\n]*"|\'[^\'\n]*\'),?)+)', texto):
        salida[m[1].lower()] = [(texto.count('\n', 0, m.start(2) + x.start()) + 1, x[0][1:-1]) for x in re.finditer(r'"[^"\n]*"|\'[^\'\n]*\'', m[2])]
    return salida


def ordenes(proyecto, archivo, texto):
    """Órdenes de PowerShell, sc.exe y schtasks, línea por línea, en cualquier formato que las contenga."""
    texto = _sin_comentarios(texto, archivo)
    listas, lazo, salida = _listas(texto), [], []

    def agregar(n, tipo, nombres, estado):
        for nombre in nombres:
            nombre = _limpio(nombre)
            if '$' in nombre or '{' in nombre and not re.search(r'\{[0-9A-Fa-f-]{36}\}', nombre) or not nombre:
                directas = listas.get(nombre.strip('${}').lower())
                for linea, x in directas or lazo or [(n, None)]:
                    salida.append(_lectura(proyecto, archivo, linea, tipo, x, estado if x else None))
            else:
                salida.append(_lectura(proyecto, archivo, n, tipo, nombre, estado))

    for n, linea in enumerate(texto.splitlines(), 1):
        if m := re.search(r'(?i)\bforeach\s*\(\s*\$\w+\s+in\s+(.*?)\)?\s*\{?\s*$', linea):
            lazo = listas.get(m[1].strip('$()@ ').lower(), []) or [(n, x[1:-1]) for x in re.findall(r'"[^"]*"|\'[^\']*\'', m[1])]
        if re.search(r'(?i)^\s*function\b|\bWrite-(Host|Output|Warning|Error|Verbose)\b', linea):
            continue
        if m := re.search(r'(?i)-StartupType[\s:]+(' + TEXTO + ')', linea):
            # Con una condición se leen los dos números; con una variable se sabe qué servicio es, pero no el estado.
            posibles = re.findall(r'\{\s*([0-4])\s*\}', linea) if '$(' in m[1] else [_limpio(m[1]).lower()]
            estados = [INICIOS.get(x, VARIABLE if x.startswith('$') else None) for x in posibles]
            nombres = re.search(r'(?i)\bGet-Service\s+(?:-Name\s+)?(' + TEXTO + r'(?:\s*,\s*' + TEXTO + r')*)|-Name\s+(' + TEXTO + r')|\bSet-Service\s+(?!-)(' + TEXTO + ')', linea)
            for estado in filter(None, estados if nombres else []):
                agregar(n, 'servicio', re.findall(TEXTO, next(x for x in nombres.groups() if x)), estado)
        elif m := re.search(r"'config', '(\w+)', 'start=', (\S+?)\)", linea):
            agregar(n, 'servicio', [m[1]], INICIOS.get(_limpio(m[2]).lower(), VARIABLE))
        elif m := re.search(r'(?i)\bsc(?:\.exe)?\s+config\s+(\\?"[^"]+"|\S+)\s+start=\s*([\w-]+)', linea):
            if m[2].lower() in INICIOS:
                agregar(n, 'servicio', [m[1]], INICIOS[m[2].lower()])
        elif m := re.search(r'(?i)Services\\\$\w+"?.*\bStart\b.*?-Value\s+([0-4])\b', linea):
            agregar(n, 'servicio', ['$'], INICIOS[m[1]])
        elif m := re.search(r'\b(Disable|Enable)(?:Protected)?Service\("([^"]+)"\)', linea):
            agregar(n, 'servicio', [m[2]], 'deshabilitado' if m[1] == 'Disable' else 'automatico')
        if m := re.search(r'(?i)\b(Disable|Enable|Unregister)-ScheduledTask\b', linea):
            con = {k.lower(): _limpio(v) for k, v in re.findall(r'(?i)-(TaskName|TaskPath)\s+(' + TEXTO + ')', linea)}
            suelto = re.search(r'(?i)\bGet-ScheduledTask\s+(?!-)(' + TEXTO + ')', linea)
            nombre = con.get('taskname') or (_limpio(suelto[1]) if suelto else '')
            if '@' in linea.split('ScheduledTask')[-1][:4]:
                nombre = '$'  # parámetros en una tabla
            if con.get('taskpath') and nombre and '$' not in con['taskpath'] + nombre:
                nombre = '\\' + con['taskpath'].strip('\\') + ('\\' if con['taskpath'].strip('\\') else '') + nombre
            agregar(n, 'tarea', [nombre or con.get('taskpath') or '$'], TAREAS[m[1].lower()])
        elif re.search(r'(?i)\bschtasks', linea) and (m := re.search(r'(?i)/tn\s+(\\"[^"]+"|""[^"]+""|"[^"]+"|[^\s"]+)', linea)):
            if v := re.search(r'(?i)/(disable|enable|delete)\b', linea):
                agregar(n, 'tarea', [m[1].replace('""', '"')], TAREAS[v[1].lower()])
    return salida


def _lectura(proyecto, archivo, linea, tipo, nombre, estado):
    if nombre is not None and tipo == 'tarea':
        nombre = nombre.replace('\\\\', '\\')
        nombre = nombre if nombre.startswith('\\') or '\\' not in nombre else '\\' + nombre
    return {'proyecto': proyecto, 'archivo': archivo, 'linea': linea, 'tipo': tipo, 'nombre': nombre, 'estado': estado}


# --- datos propios de cada fuente: (archivo, texto) -> lecturas ---------------------------------------

def _linea(texto, posicion):
    return texto.count('\n', 0, posicion) + 1


def datos_atlas(archivo, t):
    t = _sin_comentarios(t, archivo)
    s = [_lectura('atlas', archivo, _linea(t, m.start()), 'servicio', m[1], INICIOS[m[2]])
         for m in re.finditer(r"@\{\s*Name\s*=\s*'([^']+)';\s*StartupType\s*=\s*([0-4])", t)]
    for b in re.finditer(r'(?s)ScheduledTasks\s*=\s*@\((.*?)\n\s*\)', t):
        for m in re.finditer(r"@\{\s*Path\s*=\s*'([^']+)'([^}]*)\}", b[1]):
            estado = 'habilitada' if "'Enable'" in m[2] else 'deshabilitada'
            s.append(_lectura('atlas', archivo, _linea(t, b.start(1) + m.start()), 'tarea', m[1], estado))
    return s


def datos_privacy(archivo, t):
    s = []
    for m in re.finditer(r'(?m)^( *)(?:- )?function: (DisableService|DisableServiceInRegistry|DisablePerUserService|DisableScheduledTask)\b', t):
        siguiente = re.search(r'(?m)^ *(?:- )?function: ', t[m.end():])
        bloque = t[m.end():m.end() + (siguiente.start() if siguiente else 1200)]
        c = dict(re.findall(r'(?m)^\s*(serviceName|taskPathPattern|taskNamePattern): *(.*?)(?: +#.*)?$', bloque))
        c = {k: v.strip('\'"') for k, v in c.items()}
        if any('{{' in v for v in c.values()):
            continue  # la propia definición de la función
        nombre = c.get('taskPathPattern', '') + c.get('taskNamePattern', '') if m[2] == 'DisableScheduledTask' else c.get('serviceName')
        s.append(_lectura('privacy-sexy', archivo, _linea(t, m.start()), *(('tarea', nombre, 'deshabilitada') if m[2] == 'DisableScheduledTask'
                                                                         else ('servicio', nombre, 'deshabilitado'))))
    return s


def datos_revi(archivo, t):
    return [_lectura('revi-playbook', archivo, _linea(t, m.start()), 'servicio', m[1], INICIOS[m[2]])
            for m in re.finditer(r"(?m)^\s*- !service: \{name: '([^']+)', operation: change, startup: ([0-4])\}", t)]


def datos_sophia(archivo, t):
    lista = _listas(_sin_comentarios(t, archivo)).get('checkedscheduledtasks', [])
    return [_lectura('sophia', archivo, n, 'tarea', x, 'deshabilitada') for n, x in lista]


def datos_win11debloat(archivo, t):
    return [_lectura('win11debloat', archivo, _linea(t, m.start()), 'tarea', m[1] + m[2], 'deshabilitada')
            for m in re.finditer(r'@\{ Path = "(\\[^"]+\\)"; Name = "([^"]+)" \}', t)]


def datos_winutil(archivo, t):
    if not archivo.endswith('.json'):
        return []
    return [_lectura('winutil', archivo, _linea(t, m.start()), 'servicio', m[1], INICIOS[m[2].lower()])
            for m in re.finditer(r'"Name": "([^"]+)",\s*"StartupType": "(\w+)"', t)]


DATOS = {'atlas': datos_atlas, 'privacy-sexy': datos_privacy, 'revi-playbook': datos_revi, 'sophia': datos_sophia,
         'win11debloat': datos_win11debloat, 'winutil': datos_winutil}


# --- lectura completa ---------------------------------------------------------------------------------

def leer(proyecto, clon):
    """Lecturas de una fuente, sin repetir (archivo, línea, tipo, nombre, estado)."""
    salida = []
    if proyecto in SIN_LECTOR:
        return salida
    for archivo in sorted(fuentes.leer_contenido(clon)[0]):
        if re.fullmatch(ARCHIVOS[proyecto], archivo):
            t = lectores._texto(clon, archivo)
            # En privacy-sexy las órdenes sueltas son las plantillas de sus propias funciones.
            salida += ([] if proyecto == 'privacy-sexy' else ordenes(proyecto, archivo, t)) + (DATOS[proyecto](archivo, t) if proyecto in DATOS else [])
    for c in (lectores.LECTORES.get(proyecto) or lectores_texto.LECTORES[proyecto])(clon):
        m = re.search(r'(?i)\\(?:CurrentControlSet|ControlSet001)\\Services\\([^\\]+)$', c['clave'])
        if m and 'revert' not in c['archivo']:
            if (c['nombre'] or '').lower() == 'start' and c['accion'] == 'establecer_valor':
                salida.append(_lectura(proyecto, c['archivo'], c['linea']['desde'], 'servicio', m[1], INICIOS[str(int(c['dato'], 16))]))
            elif c['accion'] == 'eliminar_clave' and c['nombre'] is None:
                salida.append(_lectura(proyecto, c['archivo'], c['linea']['desde'], 'servicio', m[1], 'eliminado'))
    unicas = {json.dumps(x, sort_keys=True): x for x in salida}
    return [unicas[k] for k in sorted(unicas)]


def completar_rutas(lecturas):
    """Pone la carpeta a las tareas que una fuente nombra sin ella, si las demás coinciden en una sola."""
    carpetas = collections.defaultdict(dict)
    for x in lecturas:
        if x['tipo'] == 'tarea' and x['nombre'] and x['nombre'].startswith('\\') and '*' not in x['nombre']:
            carpetas[x['nombre'].rsplit('\\', 1)[1].lower()][x['nombre'].lower()] = x['nombre']
    for x in lecturas:
        if x['tipo'] == 'tarea' and x['nombre'] and not x['nombre'].startswith('\\'):
            posibles = list(carpetas.get(x['nombre'].lower(), {}).values())
            if len(posibles) == 1:
                x['nombre'] = posibles[0]
    return lecturas


def leer_todo(destino):
    lecturas = []
    for f in canonico.leer(fuentes.LOCK)[0]['fuentes']:
        clon = os.path.join(destino, f['id'])
        dif = fuentes.revisar(clon, f)
        if dif:
            raise lectores.ErrorLectura(f'{f["id"]} no coincide con el lock: {dif[0]}')
        lecturas += leer(f['id'], clon)
    return completar_rutas(lecturas)


def agrupar(lecturas):
    """{(tipo, nombre en minúscula): {estado: {proyectos}}} y {clave: nombre como se escribe más seguido}."""
    estados, nombres = collections.defaultdict(lambda: collections.defaultdict(set)), collections.defaultdict(collections.Counter)
    for x in lecturas:
        if x['nombre']:
            k = x['tipo'], x['nombre'].lower()
            estados[k][x['estado']].add(x['proyecto'])
            nombres[k][x['nombre']] += 1
    return estados, {k: sorted(c.items(), key=lambda p: (-p[1], p[0]))[0][0] for k, c in nombres.items()}


DECISIONES = os.path.join(fuentes.RAIZ, 'fuentes', 'decisiones', 'servicios.json')
EXTRACTOR = {'nombre': 'servicios', 'version': '1.0.0'}
CLASE = {'servicio': 'servicio', 'tarea_programada': 'tarea'}


def clave(tipo, objetivo):
    return CLASE[tipo], canonico.minus_ascii(objetivo.get('carpeta', '') + objetivo['nombre'])


def comprobar_decisiones(lecturas, decisiones):
    estados = agrupar(lecturas)[0]
    dentro = [clave(d['tipo'], d['objetivo']) for d in decisiones['incluir']]
    fuera = [(CLASE[e['tipo']], canonico.minus_ascii(n)) for e in decisiones['excluir'] for n in e['nombres']]
    faltan = sorted(k for k, v in estados.items() if len(set().union(*v.values())) >= extraer.MINIMO_FUENTES and k not in dentro + fuera)
    sobran = sorted(k for k in dentro + fuera if k not in estados or (dentro + fuera).count(k) > 1)
    if faltan or sobran or {e['motivo'] for e in decisiones['excluir']} - set(extraer.MOTIVOS):
        raise extraer.ErrorExtraccion(f'sin decisión: {faltan}; decididos dos veces o que ninguna fuente trae: {sobran}; o con un motivo desconocido')


def armar(lecturas, decisiones, lock, auditoria):
    """({tipo: átomos ordenados}, textos)."""
    desconocida = {'fuente': 'ninguna', 'nivel': 'desconocido'}
    lotes, textos = {t: [] for t in CLASE}, {}
    for d in decisiones['incluir']:
        a = {k: d[k] for k in ('tipo', 'accion', 'objetivo', 'valor') if k in d}
        a['id'] = idatomo.derivar_id(a)
        estado = d.get('valor') or {'deshabilitar': 'deshabilitada', 'habilitar': 'habilitada'}[d['accion']]
        vistas = [x for x in lecturas if x['nombre'] and (x['tipo'], canonico.minus_ascii(x['nombre'])) == clave(d['tipo'], d['objetivo']) and x['estado'] == estado]
        if len({x['proyecto'] for x in vistas}) < extraer.MINIMO_FUENTES and not any(m['respalda'] == 'cambio' for m in d['microsoft']):
            raise extraer.ErrorExtraccion(f'{d["objetivo"]}: menos de {extraer.MINIMO_FUENTES} fuentes hacen este cambio y Microsoft no lo documenta')
        registros = [{**x, 'linea': {'desde': x['linea'], 'hasta': x['linea']}, 'opcion': os.path.basename(x['archivo'])} for x in vistas]
        a.update({'alcance': 'sistema', 'efectos': {'directiva': {'es_directiva': False}, 'requiere': d['requiere'], 'riesgo': d['riesgo']},
                  'relaciones': {'conflictos': [], 'depende_de': []},
                  'requisitos': {'arquitecturas': {'evidencia': desconocida, 'incluye': ['*']}, 'build': {'evidencia': desconocida},
                                 'ediciones': {'evidencia': desconocida, 'incluye': ['*']}},
                  'reversion': {'estrategia': 'restaurar_estado_previo', 'motivo': 'estado_previo_capturable', 'reversibilidad': 'reversible'},
                  'procedencia': extraer.procedencia(registros, d['microsoft'], lock, auditoria, EXTRACTOR)})
        lotes[d['tipo']].append(a)
        textos.update({f'atomo.{a["id"]}.{k}': v for k, v in d['textos'].items()})
        if not d['microsoft']:
            textos[f'atomo.{a["id"]}.descripcion'] += extraer.SIN_VERIFICAR
    return {t: sorted(x, key=lambda a: a['id']) for t, x in lotes.items()}, textos


def generar(destino):
    """({ruta: texto}, lecturas) de todo lo que sale de acá, sin escribir."""
    lecturas, decisiones = leer_todo(destino), canonico.leer(DECISIONES)[0]
    comprobar_decisiones(lecturas, decisiones)
    ids = [f['id'] for f in canonico.leer(fuentes.LOCK)[0]['fuentes']]
    lock = {f['id']: f for f in canonico.leer(fuentes.LOCK)[0]['fuentes']}
    auditoria = {p['id']: p for p in canonico.leer(fuentes.LICENCIAS)[0]['proyectos']}
    lotes, textos = armar(lecturas, decisiones, lock, auditoria)
    copiados = extraer.textos_copiados(textos, destino, ids)
    if copiados:
        raise extraer.ErrorExtraccion(f'textos con {extraer.PALABRAS_IGUALES} o más palabras seguidas iguales a una fuente: {copiados}')
    version = canonico.leer(os.path.join(fuentes.RAIZ, 'catalogo', 'esquema', 'lote.schema.json'))[0]['x-version']
    doc = canonico.leer(extraer.TEXTOS)[0]
    doc['textos'] = {**{k: v for k, v in doc['textos'].items() if not k.startswith(('atomo.svc-', 'atomo.tsk-'))}, **textos}
    salidas = {os.path.join(fuentes.RAIZ, 'catalogo', 'atomos', f'{t}.json'):
               canonico.archivo({'formato': 'lote-atomos', 'tipo': t, 'version_esquema': version, 'atomos': x}) for t, x in lotes.items()}
    return {**salidas, extraer.TEXTOS: canonico.archivo(doc), INFORME: informe(lecturas, ids, decisiones)}, lecturas


def informe(lecturas, ids, decisiones):
    estados, nombres = agrupar(lecturas)
    decidido = {clave(d['tipo'], d['objetivo']): '**En el catálogo**' for d in decisiones['incluir']}
    for e in decisiones['excluir']:
        decidido.update({(CLASE[e['tipo']], canonico.minus_ascii(x)): f'{extraer.MOTIVOS[e["motivo"]]}. {e["nota"]}' for x in e['nombres']})
    s = ['# Servicios y tareas programadas en las fuentes (T-016)', '',
         'Generado por `python -I herramientas/pipeline/servicios.py`: no se edita a mano. Son hechos leídos de las fuentes; lo que se',
         'publica se decide en [`decisiones/servicios.json`](decisiones/servicios.json). Entre paréntesis, cuántas fuentes.',
         '`automatico`, `manual` y `habilitada` suelen ser la vuelta atrás',
         'de la misma fuente. `según la opción`: el estado sale de una variable. Un nombre con `*` abarca varios.', '', '## Por fuente', '',
         '| Fuente | Servicios | Tareas | Lecturas | Sin resolver |', '|---|--:|--:|--:|--:|']
    for i in ids:
        mias = [x for x in lecturas if x['proyecto'] == i]
        d = {t: len({x['nombre'].lower() for x in mias if x['nombre'] and x['tipo'] == t}) for t in ('servicio', 'tarea')}
        s.append(f'| {i} | {d["servicio"]} | {d["tarea"]} | {sum(x["nombre"] is not None for x in mias)} | {sum(x["nombre"] is None for x in mias)} |')
    total = {t: [k for k in estados if k[0] == t] for t in ('servicio', 'tarea')}
    n = {k: len(set().union(*v.values())) for k, v in estados.items()}
    s.append(f'| **Distintos** | {len(total["servicio"])} | {len(total["tarea"])} | | |')
    s.append(f'| **En 2 o más fuentes** | {sum(n[k] >= 2 for k in total["servicio"])} | {sum(n[k] >= 2 for k in total["tarea"])} | | |')
    s.append(f'| **En el catálogo** | {sum(d["tipo"] == "servicio" for d in decisiones["incluir"])} | {sum(d["tipo"] != "servicio" for d in decisiones["incluir"])} | | |')
    s += ['', 'Sin lector: ' + '; '.join(f'`{k}` ({v})' for k, v in SIN_LECTOR.items()) + '.']
    for tipo, titulo in (('servicio', 'Servicios'), ('tarea', 'Tareas')):
        s += ['', f'## {titulo}', '', '| Nombre | Fuentes | Estado que ponen | Decisión |', '|---|--:|---|---|']
        for k in sorted(total[tipo], key=lambda k: (-n[k], k)):
            v = '; '.join(f'{e} ({len(p)}: {", ".join(sorted(p))})' for e, p in sorted(estados[k].items(), key=lambda x: (-len(x[1]), x[0])))
            s.append(f'| `{nombres[k]}` | {n[k]} | {v} | {decidido.get(k, "Una sola fuente")} |')
    return '\n'.join(s) + '\n'


def main(argv):
    for f in (sys.stdout, sys.stderr):
        f.reconfigure(encoding='utf-8', errors='backslashreplace')
    p = argparse.ArgumentParser(description='Inventario de servicios y tareas de las fuentes.')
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
            print(f'{x["proyecto"]}:{x["archivo"]}:{x["linea"]}: {x["tipo"]} {x["nombre"]} -> {x["estado"]}')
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
    print('\n'.join(x for x in salidas[INFORME].splitlines() if x.startswith('| **') and x.count('|') == 6))
    print(('cambiarían: ' if a.verificar else 'escritos: ') + (', '.join(cambian) or 'ninguno'))
    print('RESULTADO: ' + ('FALLA' if a.verificar and cambian else 'OK'))
    return int(a.verificar and bool(cambian))


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
