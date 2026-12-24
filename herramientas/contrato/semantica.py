"""Reglas que JSON Schema no puede expresar: id derivado, referencias entre documentos, simetría,
ciclos, orden, y comparaciones sin distinguir mayúsculas. Cada regla tiene id y descripción; el
validador las cuenta igual que las reglas x-regla de los esquemas.

Solo se corren sobre documentos que ya pasaron el esquema.
"""
import re
import unicodedata

if __package__ in (None, ''):
    from contrato import canonico, crudo, idatomo
else:
    from . import canonico, crudo, idatomo

REGLAS = {
    'R-ID-DERIVADO': 'El id de cada átomo es el que da idatomo.derivar_id (ADR 0003).',
    'R-ID-UNICO': 'No hay dos átomos con el mismo id.',
    'R-REL-EXISTE': 'Todo id de depende_de y conflictos existe en el catálogo.',
    'R-REL-PROPIO': 'Un átomo no se referencia a sí mismo en relaciones.',
    'R-REL-SIMETRIA': 'Si A está en conflicto con B, B está en conflicto con A.',
    'R-REL-CICLO': 'Las dependencias no forman ciclos.',
    'R-REL-DEP-CONFLICTO': 'Un átomo no depende de un átomo con el que está en conflicto.',
    'R-REL-MISMO-OBJETIVO': 'Se declaran en conflicto dos átomos que tocan la misma propiedad del mismo objetivo con otro efecto, y el que elimina una clave con todo el que escribe en ella o debajo. No alcanza a comando.',
    'R-AJU-OPCION': 'Un ajuste es de una opción que existe, hay uno solo por opción, y los átomos de la opción son exactamente uno de sus valores (ADR 0024).',
    'R-AJU-ATOMOS': 'Los átomos de un valor existen en el catálogo o en el archivo de ajustes, y cada átomo del archivo de ajustes está en un solo valor y en ninguna opción.',
    'R-AJU-EXCLUYEN': 'Los valores de un ajuste se excluyen de a pares: algún átomo de uno está en conflicto con alguno del otro (ADR 0017, ADR 0024).',
    'R-AJU-ESTADO': 'Un ajuste de dos valores es un interruptor: los dos llevan estado, uno activada y otro desactivada. Con tres o más, ninguno lleva estado.',
    'R-AJU-REVERSIBLE': 'Todos los átomos de un ajuste son reversibles: reversibilidad reversible, sin no_vuelve, y ninguno es appx ni capacidad (ADR 0024 §5).',
    'R-AJU-UNICO': 'Los ids de los valores de un ajuste no se repiten, y a lo sumo uno es como_viene_windows.',
    'R-EFE-POLICIES': 'Un átomo de registro bajo SOFTWARE\\Policies o SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\Policies (sin distinguir mayúsculas) tiene es_directiva true.',
    'R-I18N-FALTA': 'El idioma base (es) tiene todos los textos que se derivan de los ids: titulo y descripcion de cada átomo y característica, riesgo si el nivel es medio o alto, y titulo de cada tema.',
    'R-PROC-PROYECTO': 'procedencia.proyecto está en catalogo/datos/proyectos.json, que solo admite fuentes con estado solo_hechos (HoneCtrl está excluido, también como fuente secundaria).',
    'R-PROC-LINEAS': 'En procedencia.linea, desde <= hasta.',
    'R-REV-NO-VUELVE-RIESGO': 'Un átomo con reversion.no_vuelve tiene riesgo medio o alto, así lleva el texto atomo.<id>.riesgo que dice qué se pierde (ADR 0022).',
    'R-REQ-BUILD-RANGO': 'En cada rango de requisitos.build, minimo <= maximo cuando hay maximo.',
    'R-ORDEN': 'Los arreglos que son conjuntos están ordenados (relaciones, incluye, rangos y sus familias, pisable_por, procedencia, filas de tablas, átomos de un lote, características).',
    'R-FORMATO': 'Los archivos del catálogo están en forma canónica (canonico.archivo): mismo contenido, mismos bytes.',
    'R-LOTE-TIPO': 'Todos los átomos de un lote son del tipo del lote.',
    'R-AGR-ID-UNICO': 'Ids de temas y de características únicos.',
    'R-AGR-REF-TEMA': 'El tema de una característica y el padre de un tema existen.',
    'R-AGR-REF-ATOMO': 'Los átomos de una característica existen en el catálogo.',
    'R-RSP-SECUENCIA': 'Las entradas de un respaldo tienen secuencia 1, 2, 3... sin huecos.',
    'R-RSP-HKU-SID': 'Un objetivo_resuelto de registro con destino usuario lleva el sid de usuario_destino; sin usuario_destino no hay entradas con ese destino.',
    'R-REG-FORMA-UNICA': 'Un cambio de registro tiene una sola forma de escribirse (H-23): sin segmento Wow6432Node (se usa vista 32), sin ControlSet00N (se usa CurrentControlSet), y vista 32 solo en la lista cerrada de ramas que Windows redirige, con evidencia de Microsoft (D-12). Hoy la lista está vacía.',
    'R-REG-HKU': 'Con colmena HKU, la ruta empieza con .DEFAULT, S-1-5-19 o S-1-5-20. S-1-5-18 se escribe .DEFAULT (es la misma clave) y el registro de una persona se escribe con HKCU. En un respaldo vale para los objetivos con destino maquina.',
    'R-REG-TIPO-ESPECIFICO': 'No se escribe como registro lo que tiene un tipo propio: inicio, creación o borrado de servicios, tareas programadas, reglas de firewall, esquemas de energía y BCD.',
    'R-SVC-REQUIERE': 'establecer_inicio no detiene ni arranca nada: efectos.requiere es reiniciar o, en una plantilla por usuario, cerrar_sesion (ADR 0019).',
    'R-COM-ARBOL-NIVELES': 'Un árbol de registro tiene como máximo 25 niveles de subclaves; más profundo no se captura y el átomo no se aplica (H-25).',
    'R-RSP-COMPLETO': 'Un respaldo completo no tiene entradas pendientes.',
    'R-RSP-ANCESTRO': 'ancestro_existente es una parte inicial de objetivo_resuelto.ruta, por segmentos enteros, más corta que ella. Cada una de claves_restantes es la ruta o una parte inicial suya, más larga que ancestro_existente; si la clave existía, no hay claves_restantes.',
    'R-RSP-CRUDO': 'En estado_previo, tipo_dato y valor son la forma legible exacta de crudo: están si y solo si codificarlos (ADR 0004) da los mismos tipo y bytes.',
    'R-RSP-YA-ESTABA': 'En una entrada ya_estaba_aplicado, estado_previo es el estado que deja la acción.',
    'R-RSP-REVERSIONES': 'Solo tienen reversiones las entradas aplicado, fallido o pendiente con estrategia distinta de ninguna, y después de un intento revertido no hay otro.',
    'R-I18N-MARCADOR': 'En un texto, toda llave es parte de un marcador {nombre} o está duplicada.',
    'R-I18N-LISTAS': 'En es, el espacio error tiene exactamente un texto por código de comun#codigo_error, y el espacio ui, uno ui.filtro.<motivo> por motivo de comun#motivo_filtro.',
    'R-MAN-AL-DIA': 'El manifiesto lista exactamente los archivos del catálogo, con su hash y el hash total.',
    'R-MAN-PROVISIONAL': 'El manifiesto no publica lotes de un tipo provisional ni lotes con un átomo de una acción provisional (D-05, D-09).',
    'R-EDT-UNICO': 'Cada EditionID aparece una sola vez (sin distinguir mayúsculas).',
    'R-PRY-UNICO': 'Ids de proyecto únicos.',
    'R-PRY-LICENCIAS': 'Los ids de proyecto son exactamente los de docs/licencias/fuentes.json con permitido_tomar.estado solo_hechos; cualquier otro estado (dudoso, excluido...) es no permitido.',
    'R-I18N-HUERFANA': 'Toda clave del espacio catalogo del idioma base corresponde a un documento y a un campo conocido (0 claves huérfanas, RF-08). Opcionales: atomo.<id>.advertencia y tema.<id>.descripcion.',
}

_POLICIES = re.compile(r'^((\.default|s-1-5-19|s-1-5-20)\\)?(software\\policies\\|software\\microsoft\\windows\\currentversion\\policies\\)')
_HKU = re.compile(r'^(\.default|s-1-5-19|s-1-5-20)(\\|$)')
_MARCADOR = re.compile(r'\{\{|\}\}|\{[a-z_][a-z0-9_]*\}')
MAX_NIVELES = 25
PROVISIONALES = {'R-COM-ARBOL-NIVELES'}  # reglas de esta lista que solo alcanzan a partes provisionales (ADR 0008)
RAMAS_VISTA_32 = ()  # (colmena, ruta en minúscula con barra final). Cada una exige evidencia de Microsoft (D-12, ADR 0003)
# Prefijos de HKLM (en minúscula, con barra final) que son de otro tipo de átomo.
_DE_OTRO_TIPO = [
    ('tarea_programada', re.compile(r'^software\\microsoft\\windows nt\\currentversion\\schedule\\taskcache\\')),
    ('firewall', re.compile(r'^system\\currentcontrolset\\services\\sharedaccess\\parameters\\firewallpolicy\\firewallrules\\')),
    ('energia', re.compile(r'^system\\currentcontrolset\\control\\power\\user\\powerschemes\\')),
    ('arranque_bcd', re.compile(r'^bcd00000000\\')),
]
_SERVICIO = re.compile(r'^system\\currentcontrolset\\services\\[^\\]+\\$')


def _reglas_registro(a):
    """[(regla, mensaje)] de forma única y de tipo específico."""
    o = a['objetivo']
    r = canonico.minus_ascii(o['ruta']) + '\\'
    salida = []
    if '\\wow6432node\\' in '\\' + r:
        salida.append(('R-REG-FORMA-UNICA', 'Wow6432Node en la ruta'))
    if o['colmena'] == 'HKLM' and re.match(r'^system\\controlset[0-9]{3}\\', r):
        salida.append(('R-REG-FORMA-UNICA', 'ControlSet00N: usar CurrentControlSet'))
    if o['vista'] == '32' and not any(o['colmena'] == c and r.startswith(rama) for c, rama in RAMAS_VISTA_32):
        salida.append(('R-REG-FORMA-UNICA', 'la rama no está en la lista de las que admiten vista 32'))
    if o['colmena'] == 'HKU' and not _HKU.match(r):
        salida.append(('R-REG-HKU', 'ruta de HKU no admitida'))
    if o['colmena'] == 'HKLM':
        tipos = [t for t, p in _DE_OTRO_TIPO if p.match(r)]
        if _SERVICIO.match(r) and (a['accion'].endswith('_clave') or canonico.minus_ascii(o['nombre']) in ('start', 'delayedautostart')):
            tipos.append('servicio')
        salida += [('R-REG-TIPO-ESPECIFICO', f'corresponde al tipo {t}') for t in tipos]
    return salida


def _clave_registro(a):
    o = a['objetivo']
    return (o['colmena'], o['vista'], canonico.minus_ascii(o['ruta']))


def niveles(arbol):
    """Niveles de subclaves de un árbol de registro: 0 si no tiene subclaves."""
    n, capa = 0, list(arbol.get('subclaves', {}).values())
    while capa:
        n, capa = n + 1, [h for x in capa for h in x.get('subclaves', {}).values()]
    return n



def _ordenado(lista):
    return list(lista) == sorted(lista)


def _orden_atomo(a, err):
    rel = a['relaciones']
    for campo in ('depende_de', 'conflictos'):
        if not _ordenado(rel[campo]):
            err('R-ORDEN', f'/relaciones/{campo}', 'no está ordenado')
    for campo in ('ediciones', 'arquitecturas'):
        if not _ordenado(a['requisitos'][campo]['incluye']):
            err('R-ORDEN', f'/requisitos/{campo}/incluye', 'no está ordenado')
    pis = a['efectos']['directiva'].get('pisable_por')
    if pis and not _ordenado(pis):
        err('R-ORDEN', '/efectos/directiva/pisable_por', 'no está ordenado')
    rangos = a['requisitos']['build'].get('rangos', [])
    if not _ordenado([(r['minimo'], r.get('ubr_minimo', 0), r.get('maximo', float('inf')), r.get('familias', [])) for r in rangos]):
        err('R-ORDEN', '/requisitos/build/rangos', 'no están ordenados por minimo')
    for i, r in enumerate(rangos):
        if not _ordenado(r.get('familias', [])):
            err('R-ORDEN', f'/requisitos/build/rangos/{i}/familias', 'no está ordenado')
    claves = [(f['clase_fuente'], f.get('proyecto', f.get('documento', '')), f.get('archivo', f.get('referencia', '')),
               f.get('linea', {}).get('desde', 0), f.get('opcion', f.get('identificador', ''))) for f in a['procedencia']]
    if not _ordenado(claves):
        err('R-ORDEN', '/procedencia', 'no está ordenada por clase_fuente, proyecto o documento, archivo o referencia, línea, opción o identificador')


def textos_atomo(a):
    """(obligatorias, opcionales): claves de texto que se derivan del id de un átomo (ADR 0009)."""
    base = f'atomo.{a["id"]}.'
    obligatorias = [base + 'titulo', base + 'descripcion']
    if a['efectos']['riesgo'] != 'bajo':
        obligatorias.append(base + 'riesgo')
    return obligatorias, [base + 'advertencia']


def textos_agrupacion(doc):
    """(obligatorias, opcionales) de una agrupación."""
    return ([f'tema.{t["id"]}.titulo' for t in doc['temas']] +
            [f'caracteristica.{c["id"]}.{k}' for c in doc['caracteristicas'] for k in ('titulo', 'descripcion')],
            [f'tema.{t["id"]}.descripcion' for t in doc['temas']])


def validar_atomos(atomos, textos_base, proyectos, externos=frozenset()):
    """atomos: lista de (nombre, atomo). Devuelve {nombre: [(regla, ruta, mensaje)]}."""
    salida = {n: [] for n, _ in atomos}
    por_id = {}
    for n, a in atomos:
        por_id.setdefault(a['id'], []).append(n)
    claves = {}
    for n, a in atomos:
        k = idatomo.clave_propiedad(a)
        if k is not None:
            claves.setdefault(k, []).append(a)
    borradas = {}  # clave de registro -> átomos que la eliminan
    for _, a in atomos:
        if a['tipo'] == 'registro' and a['accion'] == 'eliminar_clave':
            borradas.setdefault(_clave_registro(a), []).append(a)
    chocan = {a['id']: set() for _, a in atomos}
    for _, a in atomos:
        chocan[a['id']] |= {b['id'] for b in claves.get(idatomo.clave_propiedad(a), [])}
        if a['tipo'] == 'registro' and a['accion'] in ('establecer_valor', 'crear_clave'):
            colmena, vista, ruta = _clave_registro(a)
            partes = ruta.split('\\')
            for i in range(1, len(partes) + 1):
                for b in borradas.get((colmena, vista, '\\'.join(partes[:i])), []):
                    chocan[a['id']].add(b['id'])
                    chocan[b['id']].add(a['id'])
    deps = {a['id']: a['relaciones']['depende_de'] for _, a in atomos}
    conf = {a['id']: set(a['relaciones']['conflictos']) for _, a in atomos}

    for n, a in atomos:
        def err(regla, ruta, msg):
            salida[n].append((regla, ruta, msg))
        aid = a['id']
        calc = idatomo.derivar_id(a)
        if calc != aid:
            err('R-ID-DERIVADO', '/id', f'declarado {aid}, calculado {calc}')
        if len(por_id[aid]) > 1:
            err('R-ID-UNICO', '/id', f'repetido en {sorted(por_id[aid])}')
        rel = a['relaciones']
        refs = [('/relaciones/depende_de', x) for x in rel['depende_de']] + [('/relaciones/conflictos', x) for x in rel['conflictos']]
        for ruta, x in refs:
            if x == aid:
                err('R-REL-PROPIO', ruta, f'se referencia a sí mismo ({x})')
            elif x not in por_id and x not in externos:  # externos: ids de los otros lotes del catálogo
                err('R-REL-EXISTE', ruta, f'{x} no existe')
        for x in rel['conflictos']:
            if x in conf and x != aid and aid not in conf[x]:
                err('R-REL-SIMETRIA', '/relaciones/conflictos', f'{x} no declara conflicto con {aid}')
        for x in rel['depende_de']:
            if x in rel['conflictos']:
                err('R-REL-DEP-CONFLICTO', '/relaciones', f'depende de y choca con {x}')
        for otro in sorted(chocan[aid] - {aid} - set(rel['conflictos'])):
            err('R-REL-MISMO-OBJETIVO', '/relaciones/conflictos', f'{otro} actúa sobre lo mismo y no figura en conflictos')
        if 'no_vuelve' in a['reversion'] and a['efectos']['riesgo'] == 'bajo':
            err('R-REV-NO-VUELVE-RIESGO', '/efectos/riesgo', 'con no_vuelve el riesgo es medio o alto')
        if a['tipo'] == 'servicio' and a['accion'] == 'establecer_inicio':
            hace_falta = 'cerrar_sesion' if a['objetivo']['por_usuario'] else 'reiniciar'
            if a['efectos']['requiere'] != hace_falta:
                err('R-SVC-REQUIERE', '/efectos/requiere', f'tiene que ser {hace_falta}')
        if a['tipo'] == 'registro':
            for regla, msg in _reglas_registro(a):
                err(regla, '/objetivo', msg)
            ruta_min = canonico.minus_ascii(a['objetivo']['ruta']) + '\\'
            if _POLICIES.match(ruta_min) and not a['efectos']['directiva']['es_directiva']:
                err('R-EFE-POLICIES', '/efectos/directiva/es_directiva', 'la ruta es de directivas')
        for k in textos_atomo(a)[0]:
            if k not in textos_base:
                err('R-I18N-FALTA', '/id', f'clave {k} no está en el idioma base')
        for i, f in enumerate(a['procedencia']):
            if 'proyecto' in f and f['proyecto'] not in proyectos:
                err('R-PROC-PROYECTO', f'/procedencia/{i}/proyecto', f'proyecto {f["proyecto"]} desconocido o no permitido')
            if 'linea' in f and f['linea']['desde'] > f['linea']['hasta']:
                err('R-PROC-LINEAS', f'/procedencia/{i}/linea', 'desde > hasta')
        for i, r in enumerate(a['requisitos']['build'].get('rangos', [])):
            if r['minimo'] > r.get('maximo', r['minimo']):
                err('R-REQ-BUILD-RANGO', f'/requisitos/build/rangos/{i}', 'minimo > maximo')
        _orden_atomo(a, err)

    # ciclos de dependencias (DFS determinista)
    color = {}

    def visitar(x, pila):
        color[x] = 1
        for y in sorted(deps.get(x, [])):
            if y not in deps or y == x:
                continue
            if color.get(y) == 1:
                ciclo = pila[pila.index(y):] + [y] if y in pila else [x, y]
                for nn in por_id.get(x, []):
                    salida[nn].append(('R-REL-CICLO', '/relaciones/depende_de', 'ciclo: ' + ' -> '.join(ciclo)))
            elif color.get(y) is None:
                visitar(y, pila + [y])
        color[x] = 2

    for x in sorted(deps):
        if color.get(x) is None:
            visitar(x, [x])
    return {n: sorted(set(v)) for n, v in salida.items()}


def validar_lote(lote, textos_base, proyectos, externos=frozenset()):
    salida = []
    ids = [a['id'] for a in lote['atomos']]
    if not _ordenado(ids):
        salida.append(('R-ORDEN', '/atomos', 'no están ordenados por id'))
    for i, a in enumerate(lote['atomos']):
        if a['tipo'] != lote['tipo']:
            salida.append(('R-LOTE-TIPO', f'/atomos/{i}/tipo', f'{a["tipo"]} en lote de {lote["tipo"]}'))
    res = validar_atomos([(str(i), a) for i, a in enumerate(lote['atomos'])], textos_base, proyectos, externos)
    for i, errs in res.items():
        salida += [(r, f'/atomos/{i}{p}', m) for r, p, m in errs]
    return sorted(set(salida))


def textos_ajustes(doc):
    """(obligatorias, opcionales) de un archivo de ajustes: el título de cada ajuste y la etiqueta de cada valor (en un
    interruptor, Activado o Desactivado en el género y el número del título)."""
    obligatorias = []
    for j in doc['ajustes']:
        base = f'ajuste.{j["caracteristica"]}.'
        obligatorias.append(base + 'titulo')
        obligatorias += [f'{base}valor.{v["id"]}' for v in j['valores']]
    return obligatorias, []


def validar_ajustes(doc, agrupacion, atomos_catalogo, textos_base, proyectos):
    """agrupacion: la del catálogo. atomos_catalogo: {id: átomo} de los lotes."""
    salida = []
    propios = {a['id']: a for a in doc['atomos']}
    todos = {**atomos_catalogo, **propios}
    if not _ordenado(list(propios)):
        salida.append(('R-ORDEN', '/atomos', 'no están ordenados por id'))
    if not _ordenado([j['caracteristica'] for j in doc['ajustes']]):
        salida.append(('R-ORDEN', '/ajustes', 'no están ordenados por caracteristica'))
    # los átomos propios se validan junto con los del catálogo, para ver conflictos de los dos lados
    res = validar_atomos([(f'/atomos/{i}', a) for i, a in enumerate(doc['atomos'])] +
                         [(f'catalogo:{i}', a) for i, a in atomos_catalogo.items()], textos_base, proyectos)
    for n, errs in res.items():
        if n.startswith('/atomos/'):
            salida += [(r, n + p, m) for r, p, m in errs]
    opciones = {c['id']: c for c in agrupacion['caracteristicas']}
    en_opciones = {x for c in agrupacion['caracteristicas'] for x in c['atomos']}
    usados, vistos = {}, set()
    for i, j in enumerate(doc['ajustes']):
        ruta = f'/ajustes/{i}'
        c = opciones.get(j['caracteristica'])
        if c is None or j['caracteristica'] in vistos:
            salida.append(('R-AJU-OPCION', ruta + '/caracteristica', 'no es una opción de la agrupación o ya tiene ajuste'))
        elif sum(set(v['atomos']) == set(c['atomos']) for v in j['valores']) != 1:
            salida.append(('R-AJU-OPCION', ruta + '/valores', 'los átomos de la opción no son exactamente uno de los valores'))
        vistos.add(j['caracteristica'])
        ids = [v['id'] for v in j['valores']]
        if len(set(ids)) != len(ids) or sum('como_viene_windows' in v for v in j['valores']) > 1:
            salida.append(('R-AJU-UNICO', ruta + '/valores', 'ids repetidos o más de un como_viene_windows'))
        estados = [v.get('estado') for v in j['valores']]
        if (sorted(map(str, estados)) != ['activada', 'desactivada']) if len(estados) == 2 else any(estados):
            salida.append(('R-AJU-ESTADO', ruta + '/valores', 'dos valores: activada y desactivada; tres o más: sin estado'))
        for k, v in enumerate(j['valores']):
            for x in v['atomos']:
                if x not in todos:
                    salida.append(('R-AJU-ATOMOS', f'{ruta}/valores/{k}/atomos', f'{x} no existe'))
                else:
                    r = todos[x]['reversion']
                    if r.get('reversibilidad') != 'reversible' or 'no_vuelve' in r or todos[x]['tipo'] in ('appx', 'capacidad'):
                        salida.append(('R-AJU-REVERSIBLE', f'{ruta}/valores/{k}/atomos', f'{x} no se puede elegir y volver atrás'))
                    if x in propios:
                        usados.setdefault(x, []).append(ruta)
        for k, v in enumerate(j['valores']):
            for w in j['valores'][k + 1:]:
                if not any(y in todos.get(x, {}).get('relaciones', {}).get('conflictos', []) for x in v['atomos'] for y in w['atomos']):
                    salida.append(('R-AJU-EXCLUYEN', f'{ruta}/valores/{k}', f'no se excluye con {w["id"]}'))
    for x in propios:
        if len(usados.get(x, [])) != 1 or x in en_opciones:
            salida.append(('R-AJU-ATOMOS', '/atomos', f'{x} tiene que estar en un solo valor y en ninguna opción'))
    return sorted(set(salida))


def validar_agrupacion(doc, ids_atomos, textos_base):
    salida = []
    temas = [t['id'] for t in doc['temas']]
    cars = [c['id'] for c in doc['caracteristicas']]
    for nombre, lista in (('temas', temas), ('caracteristicas', cars)):
        if len(set(lista)) != len(lista):
            salida.append(('R-AGR-ID-UNICO', f'/{nombre}', 'ids repetidos'))
    if not _ordenado(cars):
        salida.append(('R-ORDEN', '/caracteristicas', 'no están ordenadas por id'))
    if [(t['orden'], t['id']) for t in doc['temas']] != sorted((t['orden'], t['id']) for t in doc['temas']):
        salida.append(('R-ORDEN', '/temas', 'no están ordenados por orden e id'))
    for i, t in enumerate(doc['temas']):
        if 'padre' in t and t['padre'] not in temas:
            salida.append(('R-AGR-REF-TEMA', f'/temas/{i}/padre', f'tema {t["padre"]} no existe'))
    for i, c in enumerate(doc['caracteristicas']):
        if c['tema'] not in temas:
            salida.append(('R-AGR-REF-TEMA', f'/caracteristicas/{i}/tema', f'tema {c["tema"]} no existe'))
        for j, x in enumerate(c['atomos']):
            if x not in ids_atomos:
                salida.append(('R-AGR-REF-ATOMO', f'/caracteristicas/{i}/atomos/{j}', f'{x} no existe'))
    for k in textos_agrupacion(doc)[0]:
        if k not in textos_base:
            salida.append(('R-I18N-FALTA', '/', f'clave {k} no está en el idioma base'))
    return sorted(set(salida))


# Con qué empieza el título de una opción o de un átomo, siempre con el mismo sentido (ADR 0017, RF-21).
VERBOS = ('Abrir', 'Activar', 'Agregar', 'Alinear', 'Bloquear', 'Buscar', 'Cerrar', 'Dar', 'Desactivar', 'Guardar',
          'Limitar', 'Mantener', 'Mostrar', 'Ocultar', 'Pausar', 'Pedir', 'Permitir', 'Quitar', 'Registrar', 'Usar')
NEGACIONES = {'no', 'sin', 'ni', 'nunca', 'nada', 'nadie', 'ningun', 'ninguno', 'ninguna', 'tampoco', 'jamas', 'excepto', 'salvo'}
# Lo que da vuelta el sentido del verbo: «Quitar el bloqueo de…», «Mantener desactivada…», «Mostrar u ocultar…».
DOBLES = re.compile(r'^(?:(?:bloquear|desactivar|quitar|ocultar|pausar|limitar) (?:(?:el|la|los|las) )?(?:bloqueo|desactivacion|falta|prohibicion|limite|ausencia)s?'
                    r'|mantener (?:desactivad|bloquead|ocult|apagad|quitad|prohibid)\w*)\b|\b[ou] (?:' + '|'.join(v.lower() for v in VERBOS) + r')\b')


def sin_tildes(texto):
    """En minúscula y sin tildes, para comparar textos en castellano. La ñ también pierde la suya."""
    return ''.join(c for c in unicodedata.normalize('NFD', texto.lower()) if not unicodedata.combining(c))


def titulos_confusos(textos):
    """Títulos que no se pueden leer como una pregunta de sí o no: niegan, traen signos o no empiezan con un verbo."""
    salida = []
    for clave, texto in sorted(textos.items()):
        clase, _, resto = clave.partition('.')
        if clase not in ('atomo', 'caracteristica', 'tema') or not resto.endswith('.titulo'):
            continue
        palabras = re.findall(r'\w+', texto)
        niega = [p for p in palabras if sin_tildes(p) in NEGACIONES]
        if niega:
            salida.append(f'{clave}: niega con «{niega[0]}»')
        if re.search(r'[¿?.]', texto):
            salida.append(f'{clave}: lleva signos')
        if clase != 'tema' and (not palabras or palabras[0] not in VERBOS):
            salida.append(f'{clave}: no empieza con un verbo de la lista')
        elif clase != 'tema' and len(palabras) < 2:
            salida.append(f'{clave}: el verbo solo no dice qué cambia')
        elif DOBLES.search(sin_tildes(texto)):
            salida.append(f'{clave}: responder Sí se puede entender al revés')
    return salida + titulos_repetidos(textos)


def titulos_repetidos(textos):
    """Dos opciones, o dos temas, con el mismo título: en pantalla no se distinguen."""
    vistos, salida = {}, []
    for clave, texto in sorted(textos.items()):
        clase = clave.partition('.')[0]
        if clase in ('caracteristica', 'tema') and clave.endswith('.titulo'):
            otra = vistos.setdefault((clase, ' '.join(re.findall(r'\w+', sin_tildes(texto)))), clave)
            if otra != clave:
                salida.append(f'{clave}: tiene el mismo título que {otra}')
    return salida


NOMBRES_DE_FUNCION = ('Encontrar mi dispositivo',)  # así se llama la función en Windows, aunque empiece con un verbo
# Pares del mismo tema que el control marca y que una lectura dio por distintos: el sustantivo que los separa es otro.
LEIDOS_DISTINTOS = {('permisos.cuenta', 'permisos.movimiento')}
VACIAS = {'a', 'al', 'con', 'de', 'del', 'el', 'en', 'entre', 'la', 'las', 'los', 'para', 'por', 'tu', 'tus', 'un', 'una', 'y', 'o'}


def _palabras(texto):
    return [p for p in re.findall(r'\w+', sin_tildes(texto)) if p not in VACIAS]


def titulos_de_ajustes(textos, agrupacion):
    """Títulos de los ajustes (ADR 0024): el nombre de la función, sin verbo, que se lee con Activada o Desactivada al lado.
    Ninguno se repite, y dos del mismo tema con la misma palabra principal (la primera con contenido) no comparten casi todas
    las demás. Lo que esto no ve lo revisa una lectura."""
    tema = {c['id']: c['tema'] for c in agrupacion['caracteristicas']}
    titulos = {k[len('ajuste.'):-len('.titulo')]: v for k, v in textos.items() if k.startswith('ajuste.') and k.endswith('.titulo')}
    salida, vistos = [], {}
    for car, texto in sorted(titulos.items()):
        palabras = re.findall(r'\w+', texto)
        if texto in NOMBRES_DE_FUNCION:
            pass
        elif not palabras or palabras[0] in VERBOS or re.fullmatch(r'\w+(ar|er|ir)', sin_tildes(palabras[0])) and palabras[0][0].isupper() \
                and sin_tildes(palabras[0]) not in ('lugar', 'hogar', 'mar', 'tener'):
            salida.append(f'ajuste.{car}.titulo: empieza con un verbo')
        if re.search(r'[¿?.:]', texto):
            salida.append(f'ajuste.{car}.titulo: lleva signos')
        if [p for p in palabras if sin_tildes(p) in NEGACIONES]:
            salida.append(f'ajuste.{car}.titulo: niega')
        clave = ' '.join(re.findall(r'\w+', sin_tildes(texto)))
        if clave in vistos:
            salida.append(f'ajuste.{car}.titulo: tiene el mismo título que ajuste.{vistos[clave]}.titulo')
        vistos.setdefault(clave, car)
    lista = sorted(titulos)
    for i, a in enumerate(lista):
        for b in lista[i + 1:]:
            if tema.get(a) != tema.get(b):
                continue
            la, lb = _palabras(titulos[a]), _palabras(titulos[b])
            pa, pb = set(la), set(lb)
            if (a, b) in LEIDOS_DISTINTOS:
                continue
            if la and lb and la[0] == lb[0] and (pa <= pb or pb <= pa or len(pa & pb) * 2 >= len(pa | pb)):
                salida.append(f'ajuste.{a}.titulo y ajuste.{b}.titulo se pueden confundir: «{titulos[a]}» y «{titulos[b]}»')
    return salida


ESTADOS = {'activada': ('Activado', 'Activada', 'Activados', 'Activadas')}


def estados_de_interruptores(ajustes, textos):
    """La etiqueta de los dos valores de cada interruptor (ADR 0024): ajuste.<opción>.valor.activada y .desactivada, en el
    género y el número del título («Transparencias» → Activadas y Desactivadas). Falla si falta o no concuerda entre los dos."""
    salida = []
    for j in ajustes:
        estados = {v.get('estado'): v['id'] for v in j['valores']}
        if set(estados) != {'activada', 'desactivada'}:
            continue
        base = f"ajuste.{j['caracteristica']}.valor."
        act, des = textos.get(base + estados['activada']), textos.get(base + estados['desactivada'])
        if act not in ESTADOS['activada']:
            salida.append(f"{base}{estados['activada']}: falta o no es Activado, Activada, Activados ni Activadas")
        elif des != 'Des' + act.lower():
            salida.append(f"{base}{estados['desactivada']}: tiene que ser Des{act.lower()}, como su par")
    return salida

def citas_de_titulos_viejos(ajustes, textos):
    """Un texto que nombra otra opción la nombra por el título que se ve en la pantalla de ajustes (ADR 0024). Falla si
    cita entre comillas el título de la característica o de un átomo de una opción que ya tiene ajuste con otro título."""
    viejos = {}
    for j in ajustes:
        nuevo = textos.get(f"ajuste.{j['caracteristica']}.titulo")
        claves = [f"caracteristica.{j['caracteristica']}.titulo"] + [f'atomo.{a}.titulo' for v in j['valores'] for a in v['atomos']]
        for c in claves:
            t = textos.get(c)
            if isinstance(t, str) and t != nuevo:
                viejos[t] = nuevo
    salida = []
    for k, v in sorted(textos.items()):
        if not isinstance(v, str):
            continue
        for q in re.findall(r'[«“"]([^»”"]+)[»”"]', v):
            if q in viejos:
                salida.append(f'{k}: cita «{q}», que en la pantalla se llama «{viejos[q]}»')
    return salida


def arbol_del_catalogo(doc):
    """Reglas del ADR 0017 para la agrupación que se publica. No son del esquema 1.0.0: un motor no las exige."""
    salida, temas = [], doc['temas']
    padre = {t['id']: t.get('padre') for t in temas}
    salida += [f'{i}: un grupo no contiene grupos' for i, p in padre.items() if p and padre.get(p)]
    raices = [t['id'] for t in temas if not padre[t['id']]]
    esperado = [x for r in raices for x in [r] + [t['id'] for t in temas if padre[t['id']] == r]]
    if esperado != [t['id'] for t in temas]:
        salida.append('temas: cada grupo tiene que ir después de su tema y antes del tema siguiente')
    conj = {c['id']: set(c['atomos']) for c in doc['caracteristicas']}
    duenio, opciones = {}, {i: 0 for i in padre}
    for c in doc['caracteristicas']:
        partes = [j for j in conj if conj[j] < conj[c['id']]]
        if partes:
            if set().union(*(conj[j] for j in partes)) != conj[c['id']] or c['aplicacion'] != 'los_compatibles' or padre[c['tema']]:
                salida.append(f'{c["id"]}: un conjunto es los_compatibles, va en un tema y solo junta opciones enteras')
            continue
        opciones[c['tema']] += 1
        for x in c['atomos']:
            if x in duenio:
                salida.append(f'{x}: está en dos opciones, {duenio[x]} y {c["id"]}')
            duenio[x] = c['id']
    salida += [f'{i}: un grupo tiene dos opciones o más' for i, p in padre.items() if p and opciones[i] < 2]
    return salida + categorias_repetidas(doc) + sin_orden_claro(doc)


def casi_lo_mismo(a, b):
    """Dos juntas de opciones que comparten al menos el 80 % de cada una."""
    return 5 * len(a & b) >= 4 * max(len(a), len(b))


def categorias_repetidas(doc):
    """Compara entre sí todas las categorías (temas, grupos y conjuntos) y exige que un conjunto cruce grupos (ADR 0017)."""
    atomos = {c['id']: set(c['atomos']) for c in doc['caracteristicas']}
    tema = {c['id']: c['tema'] for c in doc['caracteristicas']}
    chicas = {i: {j for j in atomos if atomos[j] < atomos[i]} for i in atomos}
    partes = {i: {j for j in p if not chicas[j]} for i, p in chicas.items() if p}
    opciones = [i for i in atomos if i not in partes]
    categorias = [(f'{"el grupo" if "padre" in t else "el tema"} {t["id"]}',
                   {i for i in opciones if tema[i] == t['id'] or padre_de(doc, tema[i]) == t['id']}) for t in doc['temas']]
    categorias += [(f'el conjunto {i}', p) for i, p in sorted(partes.items())]
    salida = [f'{i}: un conjunto junta opciones de dos grupos o más' for i, p in sorted(partes.items()) if len({tema[j] for j in p}) < 2]
    for n, (a, x) in enumerate(categorias):
        salida += [f'{b} es casi lo mismo que {a}' for b, y in categorias[n + 1:] if x and y and casi_lo_mismo(x, y)]
    return salida


def sin_orden_claro(doc):
    """Si una opción trae `orden`, lo traen todas y sin empates dentro de un tema (ADR 0018)."""
    vistos, salida = {}, []
    for c in doc['caracteristicas'] if any('orden' in c for c in doc['caracteristicas']) else []:
        otra = vistos.setdefault((c['tema'], c.get('orden')), c['id'])
        if 'orden' not in c:
            salida.append(f'{c["id"]}: le falta el orden')
        elif otra != c['id']:
            salida.append(f'{c["id"]}: tiene el mismo orden que {otra}')
    return salida


def padre_de(doc, tema):
    return next((t.get('padre') for t in doc['temas'] if t['id'] == tema), None)


CON_ESTADO = ('establecer_inicio', 'deshabilitar', 'habilitar', 'desinstalar', 'desaprovisionar', 'quitar')


def cumple(accion, deseado, actual):
    """True si el estado capturado (estado_previo) es el que deja la acción. Los valores se
    comparan por tipo y bytes. Para las acciones que eliminan, ausente = aplicado."""
    if accion == 'establecer_valor':
        return actual['valor_existia'] and actual['crudo'] == crudo.codificar(deseado['tipo_dato'], deseado['valor'])
    if accion == 'establecer_inicio':
        return actual['inicio'] == deseado['valor']
    if accion in ('deshabilitar', 'habilitar') and 'estado' in actual:
        return actual['estado'].startswith('deshabilitada') if accion == 'deshabilitar' else actual['estado'] == 'habilitada'
    if accion in ('deshabilitar', 'habilitar'):
        return actual['habilitada'] == (accion == 'habilitar')
    if accion in ('desinstalar', 'desaprovisionar'):
        return not actual['instalado' if accion == 'desinstalar' else 'aprovisionado']
    if accion == 'quitar':
        return actual['estado'] == 'no_presente'
    if accion == 'eliminar_valor':
        return not actual['valor_existia']
    return actual['clave_existia'] == (accion == 'crear_clave')


def validar_respaldo(doc):
    salida = []
    sid = doc.get('usuario_destino', {}).get('sid')
    for i, e in enumerate(doc['entradas']):
        def err(regla, ruta, msg):
            salida.append((regla, f'/entradas/{i}{ruta}', msg))
        if e['secuencia'] != i + 1:
            err('R-RSP-SECUENCIA', '/secuencia', f'esperada {i + 1}, hay {e["secuencia"]}')
        if doc['estado'] == 'completo' and e['resultado'] == 'pendiente':
            err('R-RSP-COMPLETO', '/resultado', 'pendiente en un respaldo completo')
        intentos = [r['resultado'] for r in e.get('reversiones', [])]
        if intentos and (e['resultado'] in ('omitido', 'ya_estaba_aplicado') or e['estrategia'] == 'ninguna'):
            err('R-RSP-REVERSIONES', '/reversiones', 'la entrada no se revierte')
        if 'revertido' in intentos[:-1]:
            err('R-RSP-REVERSIONES', '/reversiones', 'hay intentos después de revertido')
        if e['tipo'] in ('servicio', 'tarea_programada', 'appx', 'caracteristica_opcional', 'capacidad') and e['accion'] in CON_ESTADO:
            if e['resultado'] == 'ya_estaba_aplicado' and not cumple(e['accion'], e, e['estado_previo']):
                err('R-RSP-YA-ESTABA', '/estado_previo', 'no es el estado que deja la acción')
        if e['tipo'] != 'registro':
            continue
        o, previo = e.get('objetivo_resuelto', {}), e.get('estado_previo', {})
        if o.get('destino') == 'usuario' and o['sid'] != sid:
            err('R-RSP-HKU-SID', '/objetivo_resuelto/sid', 'no es el SID del usuario destino')
        if 'ancestro_existente' in previo:
            ancestro, ruta = (canonico.minus_ascii(x) for x in (previo['ancestro_existente'], o['ruta']))
            if ancestro and not ruta.startswith(ancestro + '\\'):
                err('R-RSP-ANCESTRO', '/estado_previo/ancestro_existente', 'no es una parte inicial de la ruta')
            for j, intento in enumerate(e.get('reversiones', [])):
                for k in (canonico.minus_ascii(x) for x in intento.get('claves_restantes', [])):
                    if not (ruta + '\\').startswith(k + '\\') or ancestro and not k.startswith(ancestro + '\\'):
                        err('R-RSP-ANCESTRO', f'/reversiones/{j}/claves_restantes', f'{k} no es una clave creada por la entrada')
        elif any('claves_restantes' in r for r in e.get('reversiones', [])):
            err('R-RSP-ANCESTRO', '/reversiones', 'la clave existía: no se creó ninguna')
        if o.get('destino') == 'maquina' and o['colmena'] == 'HKU' and not _HKU.match(canonico.minus_ascii(o['ruta'])):
            err('R-REG-HKU', '/objetivo_resuelto/ruta', 'ruta de HKU no admitida')
        if 'crudo' in previo and crudo.legible(previo['crudo']) != {k: previo[k] for k in ('tipo_dato', 'valor') if k in previo}:
            err('R-RSP-CRUDO', '/estado_previo', 'tipo_dato y valor no son la forma legible de crudo')
        if e['resultado'] == 'ya_estaba_aplicado' and not cumple(e['accion'], e, previo):
            err('R-RSP-YA-ESTABA', '/estado_previo', 'no es el estado que deja la acción')
        if 'arbol' in previo and niveles(previo['arbol']) > MAX_NIVELES:
            err('R-COM-ARBOL-NIVELES', '/estado_previo/arbol', f'más de {MAX_NIVELES} niveles')
    return sorted(set(salida))


def validar_ediciones(doc):
    salida = []
    ids = [canonico.minus_ascii(e['edition_id']) for e in doc['ediciones']]
    if len(set(ids)) != len(ids):
        salida.append(('R-EDT-UNICO', '/ediciones', 'EditionID repetido'))
    if not _ordenado(ids):
        salida.append(('R-ORDEN', '/ediciones', 'no están ordenadas por edition_id en minúscula'))
    return salida


def validar_proyectos(doc, ids_licencias):
    """ids_licencias: ids de docs/licencias/fuentes.json con permitido_tomar.estado solo_hechos."""
    salida = []
    ids = [p['id'] for p in doc['proyectos']]
    if len(set(ids)) != len(ids):
        salida.append(('R-PRY-UNICO', '/proyectos', 'ids repetidos'))
    if set(ids) != set(ids_licencias):
        dif = sorted(set(ids) ^ set(ids_licencias))
        salida.append(('R-PRY-LICENCIAS', '/proyectos', f'difieren de las fuentes solo_hechos de docs/licencias/fuentes.json: {dif}'))
    if not _ordenado(ids):
        salida.append(('R-ORDEN', '/proyectos', 'no están ordenados por id'))
    return salida


def validar_textos(doc, referenciadas, listas):
    """referenciadas: claves que corresponden a los documentos del mismo catálogo. listas: {espacio:
    claves que salen de una lista cerrada}. Las dos se comprueban solo en el idioma base."""
    salida = []
    claves = set(doc['textos'])
    for k, t in sorted(doc['textos'].items()):
        for forma in ([t] if isinstance(t, str) else t['formas'].values()):
            resto = _MARCADOR.sub('', forma)
            if '{' in resto or '}' in resto:
                salida.append(('R-I18N-MARCADOR', f'/textos/{k}', 'llave suelta'))
    if doc['idioma'] == 'es' and doc['espacio'] == 'catalogo':
        salida += [('R-I18N-HUERFANA', f'/textos/{k}', 'ningún documento usa esta clave') for k in claves - referenciadas]
    if doc['idioma'] == 'es' and doc['espacio'] in listas:
        prefijo = 'ui.filtro.' if doc['espacio'] == 'ui' else 'error.'
        propias = {k for k in claves if k.startswith(prefijo)}
        salida += [('R-I18N-LISTAS', f'/textos/{k}', 'falta o sobra respecto de la lista cerrada') for k in propias ^ listas[doc['espacio']]]
    return sorted(set(salida))


def validar_manifiesto(doc, esperado, es_provisional, lotes):
    """esperado: lo que da manifiesto.construir sobre el disco. es_provisional(tipo, accion).
    lotes: {ruta: lote} de los lotes del catálogo."""
    salida = []
    if doc != esperado:
        salida.append(('R-MAN-AL-DIA', '/', 'no coincide con el catálogo: correr herramientas/contrato/manifiesto.py'))
    for i, f in enumerate(doc['archivos']):
        if f['clase'] != 'lote':
            continue
        acciones = {(a['tipo'], a['accion']) for a in lotes.get(f['ruta'], {'atomos': []})['atomos']}
        acciones.add((f['ruta'].rsplit('/', 1)[-1].removesuffix('.json'), None))
        for tipo, accion in sorted(acciones, key=str):
            if es_provisional(tipo, accion):
                salida.append(('R-MAN-PROVISIONAL', f'/archivos/{i}', f'provisional: {tipo}' + (f' / {accion}' if accion else '')))
    return salida
