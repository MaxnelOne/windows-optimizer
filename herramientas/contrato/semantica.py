"""Reglas que JSON Schema no puede expresar: id derivado, referencias entre documentos, simetría,
ciclos, orden, y comparaciones sin distinguir mayúsculas. Cada regla tiene id y descripción; el
validador las cuenta igual que las reglas x-regla de los esquemas.

Solo se corren sobre documentos que ya pasaron el esquema.
"""
import re

if __package__ in (None, ''):
    from contrato import canonico, idatomo
else:
    from . import canonico, idatomo

REGLAS = {
    'R-ID-DERIVADO': 'El id de cada átomo es el que da idatomo.derivar_id (ADR 0003).',
    'R-ID-UNICO': 'No hay dos átomos con el mismo id.',
    'R-REL-EXISTE': 'Todo id de depende_de, conflictos y atomo_inverso existe en el catálogo.',
    'R-REL-PROPIO': 'Un átomo no se referencia a sí mismo en relaciones ni como inverso.',
    'R-REL-SIMETRIA': 'Si A está en conflicto con B, B está en conflicto con A.',
    'R-REL-CICLO': 'Las dependencias no forman ciclos.',
    'R-REL-DEP-CONFLICTO': 'Un átomo no depende de un átomo con el que está en conflicto.',
    'R-REL-MISMO-OBJETIVO': 'Dos átomos con la misma clave de objetivo y distinto id se declaran en conflicto.',
    'R-REL-INVERSO': 'El atomo_inverso tiene la misma clave de objetivo que el átomo.',
    'R-EFE-POLICIES': 'Un átomo de registro bajo SOFTWARE\\Policies o SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\Policies (sin distinguir mayúsculas) tiene es_directiva true.',
    'R-I18N-FALTA': 'Toda clave de texto referenciada existe en el idioma base (es).',
    'R-PROC-PROYECTO': "procedencia.proyecto es 'manual' o un id de catalogo/datos/proyectos.json.",
    'R-PROC-LINEAS': 'En procedencia.linea, desde <= hasta.',
    'R-REQ-BUILD-RANGO': 'En requisitos.build, minimo <= maximo cuando ambos son números.',
    'R-ORDEN': 'Los arreglos que son conjuntos están ordenados (relaciones, incluye, pisable_por, procedencia, filas de tablas, átomos de un lote, características).',
    'R-FORMATO': 'Los archivos del catálogo están en forma canónica (canonico.archivo): mismo contenido, mismos bytes.',
    'R-LOTE-TIPO': 'Todos los átomos de un lote son del tipo del lote.',
    'R-AGR-ID-UNICO': 'Ids de temas y de características únicos.',
    'R-AGR-REF-TEMA': 'El tema de una característica y el padre de un tema existen.',
    'R-AGR-REF-ATOMO': 'Los átomos de una característica existen en el catálogo.',
    'R-RSP-SECUENCIA': 'Las entradas de un respaldo tienen secuencia 1, 2, 3... sin huecos.',
    'R-RSP-HKU-SID': 'En un respaldo, objetivo_resuelto de registro con colmena HKU resuelta desde HKCU lleva sid igual al del usuario destino.',
    'R-EDT-UNICO': 'Cada EditionID aparece una sola vez (sin distinguir mayúsculas).',
    'R-PRY-UNICO': "Ids de proyecto únicos y distintos de 'manual'.",
    'R-PRY-LICENCIAS': 'Los ids de proyecto son exactamente los de docs/licencias/fuentes.json (sesión E).',
    'R-PROC-HONE': 'Un átomo cuya única procedencia es honectrl no entra al catálogo (reglas de licencias R8).',
    'R-TXT-DERIVADA': 'Las claves de texto se derivan del id: atomo.<id>.<campo>, atomo.<id>.riesgo, tema.<id>.<campo>, caracteristica.<id>.<campo> (RF-08).',
    'R-I18N-HUERFANA': 'Toda clave del espacio catalogo del idioma base la usa algún documento (0 claves huérfanas, RF-08).',
}

_POLICIES = re.compile(r'^(software\\policies\\|software\\microsoft\\windows\\currentversion\\policies\\)')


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
    claves = [(f['proyecto'], f['archivo'], f.get('linea', {}).get('desde', 0), f['opcion']) for f in a['procedencia']]
    if not _ordenado(claves):
        err('R-ORDEN', '/procedencia', 'no está ordenada por proyecto, archivo, línea, opción')


def claves_texto_atomo(a):
    """[(ruta, clave_declarada, clave_esperada)]"""
    claves = [('/textos/' + k, v, f'atomo.{a["id"]}.{k}') for k, v in sorted(a['textos'].items())]
    m = a['efectos']['riesgo'].get('motivo')
    if m:
        claves.append(('/efectos/riesgo/motivo', m, f'atomo.{a["id"]}.riesgo'))
    return claves


def claves_texto_agrupacion(doc):
    salida = []
    for i, t in enumerate(doc['temas']):
        salida += [(f'/temas/{i}/textos/{k}', v, f'tema.{t["id"]}.{k}') for k, v in sorted(t['textos'].items())]
    for i, c in enumerate(doc['caracteristicas']):
        salida += [(f'/caracteristicas/{i}/textos/{k}', v, f'caracteristica.{c["id"]}.{k}') for k, v in sorted(c['textos'].items())]
    return salida


def validar_atomos(atomos, textos_base, proyectos):
    """atomos: lista de (nombre, atomo). Devuelve {nombre: [(regla, ruta, mensaje)]}."""
    salida = {n: [] for n, _ in atomos}
    por_id = {}
    for n, a in atomos:
        por_id.setdefault(a['id'], []).append(n)
    claves = {}
    for n, a in atomos:
        claves.setdefault(idatomo.clave_objetivo(a), []).append(a)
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
        inv = a['reversion'].get('atomo_inverso')
        if inv:
            refs.append(('/reversion/atomo_inverso', inv))
        for ruta, x in refs:
            if x == aid:
                err('R-REL-PROPIO', ruta, f'se referencia a sí mismo ({x})')
            elif x not in por_id:
                err('R-REL-EXISTE', ruta, f'{x} no existe')
        for x in rel['conflictos']:
            if x in conf and x != aid and aid not in conf[x]:
                err('R-REL-SIMETRIA', '/relaciones/conflictos', f'{x} no declara conflicto con {aid}')
        for x in rel['depende_de']:
            if x in rel['conflictos']:
                err('R-REL-DEP-CONFLICTO', '/relaciones', f'depende de y choca con {x}')
        for otro in claves[idatomo.clave_objetivo(a)]:
            if otro['id'] != aid and otro['id'] not in rel['conflictos']:
                err('R-REL-MISMO-OBJETIVO', '/relaciones/conflictos', f'{otro["id"]} actúa sobre el mismo objetivo y no figura en conflictos')
        if inv and inv in por_id and inv != aid:
            objetivo_inv = [b for _, b in atomos if b['id'] == inv][0]
            if idatomo.clave_objetivo(objetivo_inv) != idatomo.clave_objetivo(a):
                err('R-REL-INVERSO', '/reversion/atomo_inverso', f'{inv} actúa sobre otro objetivo')
        if a['tipo'] == 'registro':
            ruta_min = canonico.minus_ascii(a['objetivo']['ruta']) + '\\'
            if _POLICIES.match(ruta_min) and not a['efectos']['directiva']['es_directiva']:
                err('R-EFE-POLICIES', '/efectos/directiva/es_directiva', 'la ruta es de directivas')
        for ruta, k, esperada in claves_texto_atomo(a):
            if k != esperada:
                err('R-TXT-DERIVADA', ruta, f'clave {k}, esperada {esperada}')
            if k not in textos_base:
                err('R-I18N-FALTA', ruta, f'clave {k} no está en el idioma base')
        if all(f['proyecto'] == 'honectrl' for f in a['procedencia']):
            err('R-PROC-HONE', '/procedencia', 'la única procedencia es honectrl')
        for i, f in enumerate(a['procedencia']):
            if f['proyecto'] != 'manual' and f['proyecto'] not in proyectos:
                err('R-PROC-PROYECTO', f'/procedencia/{i}/proyecto', f'proyecto {f["proyecto"]} desconocido')
            if 'linea' in f and f['linea']['desde'] > f['linea']['hasta']:
                err('R-PROC-LINEAS', f'/procedencia/{i}/linea', 'desde > hasta')
        b = a['requisitos']['build']
        if isinstance(b['minimo'], int) and isinstance(b['maximo'], int) and b['minimo'] > b['maximo']:
            err('R-REQ-BUILD-RANGO', '/requisitos/build', 'minimo > maximo')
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


def validar_lote(lote, textos_base, proyectos):
    salida = []
    ids = [a['id'] for a in lote['atomos']]
    if not _ordenado(ids):
        salida.append(('R-ORDEN', '/atomos', 'no están ordenados por id'))
    for i, a in enumerate(lote['atomos']):
        if a['tipo'] != lote['tipo']:
            salida.append(('R-LOTE-TIPO', f'/atomos/{i}/tipo', f'{a["tipo"]} en lote de {lote["tipo"]}'))
    res = validar_atomos([(str(i), a) for i, a in enumerate(lote['atomos'])], textos_base, proyectos)
    for i, errs in res.items():
        salida += [(r, f'/atomos/{i}{p}', m) for r, p, m in errs]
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
    for ruta, k, esperada in claves_texto_agrupacion(doc):
        if k != esperada:
            salida.append(('R-TXT-DERIVADA', ruta, f'clave {k}, esperada {esperada}'))
        if k not in textos_base:
            salida.append(('R-I18N-FALTA', ruta, f'clave {k} no está en el idioma base'))
    return sorted(set(salida))


def validar_respaldo(doc):
    salida = []
    for i, e in enumerate(doc['entradas']):
        if e['secuencia'] != i + 1:
            salida.append(('R-RSP-SECUENCIA', f'/entradas/{i}/secuencia', f'esperada {i + 1}, hay {e["secuencia"]}'))
        o = e['objetivo_resuelto']
        if e['tipo'] == 'registro' and o.get('colmena') == 'HKU' and 'sid' in o and o['sid'] != doc['usuario_destino']['sid']:
            salida.append(('R-RSP-HKU-SID', f'/entradas/{i}/objetivo_resuelto/sid', 'no es el SID del usuario destino'))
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
    salida = []
    ids = [p['id'] for p in doc['proyectos']]
    if len(set(ids)) != len(ids) or 'manual' in ids:
        salida.append(('R-PRY-UNICO', '/proyectos', "ids repetidos o 'manual'"))
    if ids_licencias is not None and set(ids) != set(ids_licencias):
        dif = sorted(set(ids) ^ set(ids_licencias))
        salida.append(('R-PRY-LICENCIAS', '/proyectos', f'difieren de docs/licencias/fuentes.json: {dif}'))
    if not _ordenado(ids):
        salida.append(('R-ORDEN', '/proyectos', 'no están ordenados por id'))
    return salida


def validar_textos(doc, referenciadas):
    """referenciadas: conjunto de claves usadas por los documentos del mismo catálogo (solo se
    comprueba en el espacio catalogo del idioma base es)."""
    salida = []
    if doc['espacio'] == 'catalogo' and doc['idioma'] == 'es' and referenciadas is not None:
        for k in sorted(set(doc['textos']) - referenciadas):
            salida.append(('R-I18N-HUERFANA', f'/textos/{k}', 'ningún documento usa esta clave'))
    return salida
